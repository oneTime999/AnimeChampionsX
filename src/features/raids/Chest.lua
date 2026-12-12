local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Remotes = Import("src/core/Remotes")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")
local RaidEvents = Import("src/game/RaidEvents")
local Inventory = Import("src/game/Inventory")
local PlayerData = Import("src/game/PlayerData")
local Log = Import("src/core/Log")

-- End-of-raid chests live in workspace.Maps.<map>, e.g. Maps.primary.World1Chest / World1ChestRare.
-- Each one has a ChestId attribute (new every run); the rare one is locked by LockKeyItemId.
-- The game opens a chest with OpenChest(ChestId) and answers with a popup "chest:<ChestId>".
local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local REMOTE_WAIT = 2
local PROMPT_WAIT = 3

local function isVisible(model, root)
	local hasOtherParts = false
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= root then
			hasOtherParts = true
			if part.Transparency < 0.95 then
				return true
			end
		end
	end
	return not hasOtherParts
end

local function wrap(model, cfg)
	local root = model:FindFirstChild("RootPart") or model:FindFirstChildWhichIsA("BasePart", true)
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not root or not prompt then
		return nil
	end
	local chestId = model:GetAttribute("ChestId")
	local keyId = model:GetAttribute("LockKeyItemId")
	local locked = keyId ~= nil and tostring(keyId) ~= ""
	return {
		Model = model,
		Root = root,
		Prompt = prompt,
		Name = model.Name,
		Id = chestId ~= nil and tostring(chestId) or nil,
		KeyId = locked and tostring(keyId) or nil,
		Rare = locked or model.Name == cfg.RareChestName,
	}
end

-- A chest counts as present only when it is in the map, visible and its prompt is enabled
-- (the chest objects stay in the map between runs, hidden)
function Chest.IsPresent(chest)
	return chest ~= nil
		and chest.Model:IsDescendantOf(Services.Workspace)
		and chest.Prompt.Enabled
		and chest.Root.Position.Y > -200
		and isVisible(chest.Model, chest.Root)
end

function Chest.Key(chest)
	return chest.Id or chest.Model:GetDebugId()
end

-- Present chests not handled yet: returns normal, rare
function Chest.FindNew(cfg, handled)
	local maps = Services.Workspace:FindFirstChild("Maps")
	if not maps then
		return nil, nil
	end
	local normal, rare
	for _, map in ipairs(maps:GetChildren()) do
		for _, child in ipairs(map:GetChildren()) do
			if child:GetAttribute("ChestId") ~= nil or child.Name == cfg.NormalChestName or child.Name == cfg.RareChestName then
				local chest = wrap(child, cfg)
				if chest and not handled[Chest.Key(chest)] and Chest.IsPresent(chest) then
					if chest.Rare then
						rare = rare or chest
					else
						normal = normal or chest
					end
				end
			end
		end
	end
	return normal, rare
end

-- number of keys (from the player data, or the inventory screen), or nil when neither can be read
function Chest.RaidKeys(cfg, keyId)
	if PlayerData.Get() then
		if keyId then
			return PlayerData.Item(keyId)
		end
		local total = 0
		for _, id in ipairs(cfg.RaidKeyIds) do
			total += PlayerData.Item(id)
		end
		return total
	end
	local ok, items, status = pcall(Inventory.GetItems)
	if not ok or status ~= "ok" then
		return nil
	end
	if keyId then
		local count = Inventory.Find(items, keyId)
		if count then
			return count
		end
	end
	for _, id in ipairs(cfg.RaidKeyIds) do
		local count = Inventory.Find(items, id)
		if count then
			return count
		end
	end
	return Inventory.FindContaining(items, "key") or 0
end

-- true when the player can open a locked chest (free for this user, or owns its key item)
function Chest.CanOpen(cfg, chest)
	if not chest.KeyId then
		return true
	end
	local freeIds = tostring(chest.Model:GetAttribute("LockFreeUserIds") or "")
	if string.find(freeIds, tostring(Services.LocalPlayer.UserId), 1, true) then
		return true
	end
	local count = Chest.RaidKeys(cfg, chest.KeyId)
	Log.Add("Rare chest needs %s, player has %s", chest.KeyId, tostring(count))
	return count == nil or count > 0
end

function Chest.PopupId(chest)
	return chest.Id and ("chest:" .. chest.Id) or nil
end

-- Teleports to the chest and opens it: OpenChest remote first, the prompt as fallback.
-- Returns true once the game confirms the chest was opened.
function Chest.Open(chest, raids, attempts)
	local cfg = raids.Config
	local popupId = Chest.PopupId(chest)
	local startGeneration = RewardsPopup.Generation
	local wasPresent = Chest.IsPresent(chest)

	local function isOpened()
		if popupId and RaidEvents.Popups[popupId] then
			return true
		end
		local present = Chest.IsPresent(chest)
		if present then
			wasPresent = true
		end
		return RewardsPopup.Generation > startGeneration
			or not chest.Model:IsDescendantOf(Services.Workspace)
			or (wasPresent and not present)
	end

	local function waitOpened(timeout)
		local deadline = os.clock() + timeout
		while not isOpened() and os.clock() < deadline and raids:IsRunning() do
			task.wait(0.1)
		end
		return isOpened()
	end

	for attempt = 1, attempts do
		if not raids:IsRunning() or isOpened() then
			break
		end

		Character.TeleportTo(chest.Root.Position, CHEST_OFFSET)
		local settle = os.clock() + 2
		while Character.DistanceTo(chest.Root.Position) > 10 and os.clock() < settle do
			task.wait(0.1)
		end
		local enableDeadline = os.clock() + cfg.PromptEnableWait
		while not chest.Prompt.Enabled and os.clock() < enableDeadline and not isOpened() do
			task.wait(0.1)
		end
		task.wait(0.3)

		if chest.Id then
			Log.Add("Opening %s (attempt %d, remote)", chest.Name, attempt)
			Remotes.Fire("OpenChest", chest.Id)
			if waitOpened(REMOTE_WAIT) then
				break
			end
		end

		Log.Add("Opening %s (attempt %d, prompt)", chest.Name, attempt)
		Prompts.Fire(chest.Prompt, isOpened)
		if waitOpened(PROMPT_WAIT) then
			break
		end
	end

	local opened = isOpened()
	Log.Add("%s opened: %s", chest.Name, tostring(opened))
	return opened
end

-- The dismiss loop clicks the popup away; if it is still open, tell the server directly
function Chest.EnsureDismissed(chest, timeout, isRunning)
	RewardsPopup.WaitClosed(timeout, isRunning)
	local popupId = Chest.PopupId(chest)
	if popupId and RaidEvents.Popups[popupId] and RewardsPopup.IsOpen() then
		Log.Add("Popup %s still open, dismissing by remote", popupId)
		Remotes.Fire("ResourcesGet_Dismissed", popupId)
	end
end

return Chest
