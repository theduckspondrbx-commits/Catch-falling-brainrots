--!strict
-- Drives the per-second earnings tick for every placed brainrot, and handles
-- the CollectAll remote that pays accumulated cash out to the player.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local EarningsService = {}

local TICK_SECONDS = 1
local PENDING_CAP_MULTIPLIER = 60 * 60 -- a placed brainrot caps at 1 hour of earnings

local function tickPlot(plot: Model)
	local placed = plot:FindFirstChild("PlacedBrainrots")
	if not placed then
		return
	end
	for _, brainrot in ipairs(placed:GetChildren()) do
		local rate = brainrot:GetAttribute("EarningsPerSecond")
		if typeof(rate) == "number" and rate > 0 then
			local pending = brainrot:GetAttribute("PendingMoney") or 0
			local cap = rate * PENDING_CAP_MULTIPLIER
			pending = math.min(pending + rate, cap)
			brainrot:SetAttribute("PendingMoney", pending)
		end
	end
end

local function startTick()
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local plotsFolder = Workspace:FindFirstChild("Plots")
			if plotsFolder then
				for _, plot in ipairs(plotsFolder:GetChildren()) do
					if plot:IsA("Model") then
						tickPlot(plot)
					end
				end
			end
		end
	end)
end

local function collectAll(player: Player, deps)
	local PlotService = deps.PlotService
	local PlayerDataService = deps.PlayerDataService

	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local placed = plot:FindFirstChild("PlacedBrainrots")
	if not placed then
		return
	end

	local total = 0
	for _, brainrot in ipairs(placed:GetChildren()) do
		local pending = brainrot:GetAttribute("PendingMoney") or 0
		if pending > 0 then
			total = total + pending
			brainrot:SetAttribute("PendingMoney", 0)
		end
	end

	if total > 0 then
		PlayerDataService.AddMoney(player, total)
	end
end

function EarningsService.Init(deps)
	startTick()
	Remotes.CollectAll.OnServerEvent:Connect(function(player)
		local ok, err = pcall(collectAll, player, deps)
		if not ok then
			warn("[EarningsService] " .. tostring(err))
		end
	end)
end

return EarningsService
