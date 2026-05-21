--!strict
-- Tracks each player's money and pushes updates to the client.
-- Money is exposed in `leaderstats` so it shows on the default Roblox leaderboard.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PlayerDataService = {}

type PlayerEntry = {
	Money: IntValue,
}

local entries: { [Player]: PlayerEntry } = {}

local function setupPlayer(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local money = Instance.new("IntValue")
	money.Name = "Money"
	money.Value = 0
	money.Parent = leaderstats

	entries[player] = { Money = money }
	Remotes.UpdateMoney:FireClient(player, money.Value)
end

function PlayerDataService.AddMoney(player: Player, amount: number)
	local entry = entries[player]
	if not entry then
		return
	end
	if amount <= 0 then
		return
	end
	entry.Money.Value = entry.Money.Value + math.floor(amount)
	Remotes.UpdateMoney:FireClient(player, entry.Money.Value)
end

function PlayerDataService.GetMoney(player: Player): number
	local entry = entries[player]
	return entry and entry.Money.Value or 0
end

function PlayerDataService.Init()
	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(function(player)
		entries[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
end

return PlayerDataService
