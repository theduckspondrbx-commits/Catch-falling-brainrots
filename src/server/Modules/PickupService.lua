--!strict
-- Listens for ProximityPrompt triggers on world brainrots, removes the world
-- model, and gives the triggering player a Tool that represents the brainrot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BrainrotConfig"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PickupService = {}

-- Build a Tool from a brainrot template Model. The tool's Handle is the
-- template's PrimaryPart; all other BaseParts are welded onto the handle so
-- the tool keeps its full visual when held.
local function buildToolFromTemplate(brainrotKey: string): Tool?
	local data = Config.Brainrots[brainrotKey]
	if not data then
		return nil
	end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("BrainrotModels")
	local template = models and models:FindFirstChild(data.ModelName)
	if not template or not template:IsA("Model") then
		return nil
	end

	local clone = template:Clone()
	local primary: BasePart? = clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart")
	if not primary then
		clone:Destroy()
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = data.DisplayName
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("BrainrotKey", brainrotKey)
	tool:SetAttribute("ModelName", data.ModelName)
	tool:SetAttribute("DisplayName", data.DisplayName)
	tool:SetAttribute("EarningsPerSecond", data.EarningsPerSecond)

	-- Move primary part out of the model first so we can rename it cleanly.
	primary.Name = "Handle"
	primary.Anchored = false
	primary.CanCollide = false
	primary.Massless = true
	primary.Parent = tool

	-- Re-parent every other BasePart onto the tool, welded to the handle.
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = descendant
			weld.Parent = primary
			descendant.Parent = tool
		elseif descendant:IsA("Decal") or descendant:IsA("Texture") or descendant:IsA("SpecialMesh") then
			-- Leave these where they are; their parent BasePart is moved above.
		end
	end

	-- Clean up the leftover empty model.
	clone:Destroy()
	return tool
end

local function onPromptTriggered(prompt: ProximityPrompt, player: Player)
	local model = prompt.Parent and prompt.Parent:FindFirstAncestorOfClass("Model")
	if not model then
		return
	end
	local worldFolder = Workspace:FindFirstChild("WorldBrainrots")
	if not worldFolder or not model:IsDescendantOf(worldFolder) then
		return
	end

	local key = model:GetAttribute("BrainrotKey")
	if not key or typeof(key) ~= "string" then
		return
	end

	-- Remove world model immediately so it can't be picked up twice.
	model:Destroy()

	local tool = buildToolFromTemplate(key)
	if not tool then
		return
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		tool.Parent = backpack
	else
		tool:Destroy()
		return
	end

	local data = Config.Brainrots[key]
	if data then
		Remotes.NotifyPickup:FireClient(player, data.DisplayName, data.EarningsPerSecond)
	end
end

local function hookPrompt(instance: Instance)
	if instance:IsA("ProximityPrompt") then
		instance.Triggered:Connect(function(player)
			onPromptTriggered(instance, player)
		end)
	end
end

function PickupService.Init()
	local worldFolder = Workspace:WaitForChild("WorldBrainrots")
	worldFolder.DescendantAdded:Connect(hookPrompt)
	for _, descendant in ipairs(worldFolder:GetDescendants()) do
		hookPrompt(descendant)
	end
end

return PickupService
