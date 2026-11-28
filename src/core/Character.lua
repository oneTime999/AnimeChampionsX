--[[
	Utilitários do personagem local.
]]
local Import = ...
local Services = Import("src/core/Services")
local LocalPlayer = Services.LocalPlayer

local Character = {}

function Character.GetRoot()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

function Character.GetPosition()
	local root = Character.GetRoot()
	return root and root.Position
end

function Character.TeleportTo(position, offset)
	local root = Character.GetRoot()
	if root and typeof(position) == "Vector3" then
		root.CFrame = CFrame.new(position + (offset or Vector3.zero))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

function Character.DistanceTo(position)
	local pos = Character.GetPosition()
	if not pos or typeof(position) ~= "Vector3" then
		return math.huge
	end
	return (pos - position).Magnitude
end

return Character
