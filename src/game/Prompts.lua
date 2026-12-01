local Prompts = {}

local function prepare(prompt)
	pcall(function()
		prompt.RequiresLineOfSight = false
		if prompt.MaxActivationDistance < 30 then
			prompt.MaxActivationDistance = 30
		end
	end)
end

local function hold(prompt)
	return pcall(function()
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.15)
		prompt:InputHoldEnd()
	end)
end

-- isDone: optional function; when given, the hold method is also tried if the first one had no effect
function Prompts.Fire(prompt, isDone)
	if typeof(prompt) ~= "Instance" or not prompt:IsA("ProximityPrompt") then
		return false
	end
	prepare(prompt)

	local fired = false
	if type(fireproximityprompt) == "function" then
		fired = pcall(fireproximityprompt, prompt)
	end

	if fired and isDone then
		local deadline = os.clock() + 1.5
		while not isDone() and os.clock() < deadline do
			task.wait(0.1)
		end
		if isDone() then
			return true
		end
	elseif fired then
		return true
	end

	return hold(prompt)
end

return Prompts
