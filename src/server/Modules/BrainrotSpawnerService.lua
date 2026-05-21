--!strict
-- Periodically spawns brainrot models into workspace.WorldBrainrots with a
-- ProximityPrompt attached. Players can walk up and pick them up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BrainrotConfig"))

local BrainrotSpawnerService = {}

local random = Random.new()

local function pickRarity(): string
	local total = 0
	for _, w in pairs(Config.RarityWeights) do
		total = total + w
	end
	local roll = random:NextNumber() * total
	local cumulative = 0
	for rarity, weight in pairs(Config.RarityWeights) do
		cumulative = cumulative + weight
		if roll <= cumulative then
			return rarity
		end
	end
	return "Common"
end

local function pickBrainrotKey(): string?
	local rarity = pickRarity()
	local candidates = {}
	for key, data in pairs(Config.Brainrots) do
		if data.Rarity == rarity then
			table.insert(candidates, key)
		end
	end
	if #candidates == 0 then
		-- Fall back to any brainrot if no candidates for this rarity.
		for key in pairs(Config.Brainrots) do
			table.insert(candidates, key)
		end
	end
	if #candidates == 0 then
		return nil
	end
	return candidates[random:NextInteger(1, #candidates)]
end

local function pickPosition(): Vector3
	local center = Config.Spawning.AreaCenter
	local size = Config.Spawning.AreaSize
	local x = center.X + (random:NextNumber() - 0.5) * size.X
	local z = center.Z + (random:NextNumber() - 0.5) * size.Z
	return Vector3.new(x, Config.Spawning.GroundY, z)
end

local function attachProximityPrompt(model: Model, displayName: string)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not primary then
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick Up"
	prompt.ObjectText = displayName
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = primary
end

local function ensurePrimaryPart(model: Model): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	local part = model:FindFirstChildWhichIsA("BasePart")
	if part then
		model.PrimaryPart = part
	end
	return model.PrimaryPart
end

local function spawnBrainrot()
	local worldFolder = Workspace:FindFirstChild("WorldBrainrots")
	if not worldFolder then
		return
	end
	if #worldFolder:GetChildren() >= Config.Spawning.MaxInWorld then
		return
	end

	local key = pickBrainrotKey()
	if not key then
		return
	end
	local data = Config.Brainrots[key]

	local templates = ReplicatedStorage:FindFirstChild("Assets")
	templates = templates and templates:FindFirstChild("BrainrotModels")
	if not templates then
		return
	end
	local template = templates:FindFirstChild(data.ModelName)
	if not template or not template:IsA("Model") then
		return
	end

	local clone = template:Clone()
	clone:SetAttribute("BrainrotKey", key)
	clone.Name = data.ModelName

	-- Make sure all parts are unanchored so the brainrot can rest on the ground.
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
		end
	end

	clone.Parent = worldFolder

	local primary = ensurePrimaryPart(clone)
	if primary then
		clone:PivotTo(CFrame.new(pickPosition()))
	end

	attachProximityPrompt(clone, data.DisplayName)
end

function BrainrotSpawnerService.Init()
	task.spawn(function()
		while true do
			task.wait(Config.Spawning.IntervalSeconds)
			local ok, err = pcall(spawnBrainrot)
			if not ok then
				warn("[BrainrotSpawner] " .. tostring(err))
			end
		end
	end)
end

return BrainrotSpawnerService
