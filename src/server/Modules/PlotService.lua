--!strict
-- Assigns one plot per player on join, releases it on leave, and exposes lookups.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PlotService = {}

local plotsByPlayer: { [Player]: Model } = {}
local playerByPlot: { [Model]: Player } = {}

local function setSignText(plot: Model, text: string)
	local sign = plot:FindFirstChild("OwnerSign")
	if not sign then
		return
	end
	local surface = sign:FindFirstChildOfClass("SurfaceGui")
	if not surface then
		return
	end
	local label = surface:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = text
	end
end

local function clearPlot(plot: Model)
	local placed = plot:FindFirstChild("PlacedBrainrots")
	if placed then
		placed:ClearAllChildren()
	end
end

local function assignPlot(player: Player): Model?
	local plotsFolder = Workspace:FindFirstChild("Plots")
	if not plotsFolder then
		warn("[PlotService] workspace.Plots is missing")
		return nil
	end

	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:IsA("Model") and not playerByPlot[plot] then
			plotsByPlayer[player] = plot
			playerByPlot[plot] = player
			plot:SetAttribute("OwnerUserId", player.UserId)
			setSignText(plot, player.DisplayName .. "'s Plot")
			return plot
		end
	end

	warn("[PlotService] No free plot for " .. player.Name)
	return nil
end

local function releasePlot(player: Player)
	local plot = plotsByPlayer[player]
	if not plot then
		return
	end
	plotsByPlayer[player] = nil
	playerByPlot[plot] = nil
	plot:SetAttribute("OwnerUserId", 0)
	setSignText(plot, "Unclaimed Plot")
	clearPlot(plot)
end

function PlotService.GetPlot(player: Player): Model?
	return plotsByPlayer[player]
end

function PlotService.GetOwner(plot: Model): Player?
	return playerByPlot[plot]
end

-- Returns true if the world position lies above the player's plot baseplate.
function PlotService.IsPositionInPlot(player: Player, position: Vector3): boolean
	local plot = plotsByPlayer[player]
	if not plot then
		return false
	end
	local base = plot:FindFirstChild("Baseplate")
	if not base or not base:IsA("BasePart") then
		return false
	end
	local localPos = base.CFrame:PointToObjectSpace(position)
	return math.abs(localPos.X) <= base.Size.X / 2 and math.abs(localPos.Z) <= base.Size.Z / 2
end

function PlotService.Init()
	Players.PlayerAdded:Connect(assignPlot)
	Players.PlayerRemoving:Connect(releasePlot)
	for _, player in ipairs(Players:GetPlayers()) do
		assignPlot(player)
	end

	Remotes.GetPlotInfo.OnServerInvoke = function(player: Player)
		local plot = plotsByPlayer[player]
		if not plot then
			return nil
		end
		local base = plot:FindFirstChild("Baseplate")
		if not base or not base:IsA("BasePart") then
			return nil
		end
		return {
			plotName = plot.Name,
			baseCFrame = base.CFrame,
			size = base.Size,
		}
	end
end

return PlotService
