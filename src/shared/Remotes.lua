--!strict
-- Centralized remote event/function definitions.
-- The server creates the instances on first require; the client waits for them.
-- Both sides simply do: local Remotes = require(ReplicatedStorage.Shared.Remotes)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DEFINITIONS = {
	-- Client -> Server
	PlaceBrainrot = "RemoteEvent", -- args: worldPosition (Vector3)
	CollectAll = "RemoteEvent", -- args: none

	-- Server -> Client
	UpdateMoney = "RemoteEvent", -- args: newMoney (number)
	NotifyPickup = "RemoteEvent", -- args: displayName (string), earningsPerSecond (number)

	-- Bidirectional
	GetPlotInfo = "RemoteFunction", -- returns: { plot = Model, baseCFrame = CFrame, size = Vector3 }
}

local function getOrCreateFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild("Remotes")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Remotes"
			folder.Parent = ReplicatedStorage
		end
		return folder :: Folder
	else
		return ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
end

local folder = getOrCreateFolder()
local Remotes: { [string]: any } = {}

for name, className in pairs(DEFINITIONS) do
	local instance: Instance?
	if RunService:IsServer() then
		instance = folder:FindFirstChild(name)
		if not instance then
			instance = Instance.new(className)
			instance.Name = name
			instance.Parent = folder
		end
	else
		instance = folder:WaitForChild(name)
	end
	Remotes[name] = instance
end

return Remotes
