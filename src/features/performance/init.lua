local Import = ...
local Services = Import("src/core/Services")

-- Client-side performance mode: no effects, shadows, textures or materials (everything plain
-- plastic). Only visual objects are touched; prompts, GUIs used by
-- the farm (HUD, cards, rewards, results) and game logic are left alone.
local Performance = {
	Name = "Performance",
	LowGraphics = false,
}

local EFFECT_CLASSES = {
	ParticleEmitter = true,
	Trail = true,
	Beam = true,
	Smoke = true,
	Fire = true,
	Sparkles = true,
	Highlight = true,
	PointLight = true,
	SpotLight = true,
	SurfaceLight = true,
}
local POST_EFFECTS = {
	BloomEffect = true,
	BlurEffect = true,
	SunRaysEffect = true,
	ColorCorrectionEffect = true,
	DepthOfFieldEffect = true,
}
local HIDDEN_GUIS = { "ScreenBillboards" }

local saved = setmetatable({}, { __mode = "k" })
local detached = {}
local lightingSaved = nil
local addedConnection = nil

local function remember(object, property, value)
	saved[object] = saved[object] or {}
	if saved[object][property] == nil then
		saved[object][property] = object[property]
	end
	object[property] = value
end

local function lowerObject(object)
	local class = object.ClassName
	if EFFECT_CLASSES[class] then
		pcall(remember, object, "Enabled", false)
	elseif class == "Decal" or class == "Texture" then
		pcall(remember, object, "Transparency", 1)
	elseif class == "SurfaceAppearance" then
		local parent = object.Parent
		if parent and pcall(function()
			object.Parent = nil
		end) then
			table.insert(detached, { Object = object, Parent = parent })
		end
	elseif class == "SpecialMesh" then
		pcall(remember, object, "TextureId", "")
	elseif object:IsA("BasePart") then
		pcall(remember, object, "CastShadow", false)
		pcall(remember, object, "Material", Enum.Material.SmoothPlastic)
		pcall(remember, object, "Reflectance", 0)
		if class == "MeshPart" then
			pcall(remember, object, "TextureID", "")
		end
	elseif class == "Explosion" then
		pcall(remember, object, "Visible", false)
	end
end

local function applyLighting()
	local Lighting = Services.Lighting
	lightingSaved = lightingSaved or {
		GlobalShadows = Lighting.GlobalShadows,
		FogEnd = Lighting.FogEnd,
	}
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 1e6
	for _, child in ipairs(Lighting:GetChildren()) do
		if POST_EFFECTS[child.ClassName] then
			pcall(remember, child, "Enabled", false)
		elseif child:IsA("Atmosphere") then
			pcall(remember, child, "Density", 0)
			pcall(remember, child, "Haze", 0)
			pcall(remember, child, "Glare", 0)
		end
	end

	local terrain = Services.Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		pcall(remember, terrain, "WaterWaveSize", 0)
		pcall(remember, terrain, "WaterWaveSpeed", 0)
		pcall(remember, terrain, "WaterReflectance", 0)
		pcall(remember, terrain, "Decoration", false)
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if clouds then
			pcall(remember, clouds, "Enabled", false)
		end
	end

	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)
end

local function setDamageNumbers(visible)
	local gui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	for _, name in ipairs(HIDDEN_GUIS) do
		local screen = gui and gui:FindFirstChild(name)
		if screen and screen:IsA("ScreenGui") then
			if visible then
				if saved[screen] and saved[screen].Enabled ~= nil then
					screen.Enabled = saved[screen].Enabled
				end
			else
				pcall(remember, screen, "Enabled", false)
			end
		end
	end
end

function Performance:SetLowGraphics(enabled)
	self.LowGraphics = enabled
	if enabled then
		pcall(applyLighting)
		setDamageNumbers(false)

		task.spawn(function()
			local descendants = Services.Workspace:GetDescendants()
			for index, object in ipairs(descendants) do
				if not self.LowGraphics then
					return
				end
				lowerObject(object)
				if index % 400 == 0 then
					task.wait()
				end
			end
		end)

		if not addedConnection then
			addedConnection = self.App:Connect(Services.Workspace.DescendantAdded, function(object)
				if self.LowGraphics then
					task.defer(lowerObject, object)
				end
			end)
		end
	else
		if addedConnection then
			addedConnection:Disconnect()
			addedConnection = nil
		end
		for object, properties in pairs(saved) do
			for property, value in pairs(properties) do
				pcall(function()
					object[property] = value
				end)
			end
		end
		table.clear(saved)
		for _, entry in ipairs(detached) do
			pcall(function()
				if entry.Parent and entry.Parent.Parent then
					entry.Object.Parent = entry.Parent
				end
			end)
		end
		table.clear(detached)
		if lightingSaved then
			pcall(function()
				Services.Lighting.GlobalShadows = lightingSaved.GlobalShadows
				Services.Lighting.FogEnd = lightingSaved.FogEnd
			end)
			lightingSaved = nil
		end
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
		end)
	end
end

function Performance:Init(app)
	self.App = app
end

function Performance:Stop()
	if self.LowGraphics then
		self:SetLowGraphics(false)
	end
end

return Performance
