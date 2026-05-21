--!strict
-- When the player has a brainrot Tool equipped, this script:
--   * Shows a translucent "ghost" preview that follows the mouse on the player's plot.
--   * Tints green when the position is valid, red when it isn't.
--   * Fires PlaceBrainrot on click/tap to ask the server to place the brainrot.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = Workspace.CurrentCamera

local VALID_COLOR = Color3.fromRGB(80, 220, 110)
local INVALID_COLOR = Color3.fromRGB(230, 80, 80)

----------------------------------------------------------------
-- Plot info: cached from the server's GetPlotInfo remote function.
----------------------------------------------------------------
local plotInfo: { plotName: string, baseCFrame: CFrame, size: Vector3 }? = nil

local function refreshPlotInfo()
	local ok, result = pcall(function()
		return Remotes.GetPlotInfo:InvokeServer()
	end)
	if ok and typeof(result) == "table" then
		plotInfo = result
	end
end

-- Try to fetch immediately and on each respawn.
task.spawn(refreshPlotInfo)
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	refreshPlotInfo()
end)

local function isPositionInPlot(position: Vector3): boolean
	if not plotInfo then
		return false
	end
	local local_ = plotInfo.baseCFrame:PointToObjectSpace(position)
	return math.abs(local_.X) <= plotInfo.size.X / 2 and math.abs(local_.Z) <= plotInfo.size.Z / 2
end

local function getPlotTopY(): number?
	if not plotInfo then
		return nil
	end
	return plotInfo.baseCFrame.Position.Y + plotInfo.size.Y / 2
end

----------------------------------------------------------------
-- Ghost preview
----------------------------------------------------------------
local ghostFolder: Model? = nil

local function clearGhost()
	if ghostFolder then
		ghostFolder:Destroy()
		ghostFolder = nil
	end
end

local function tintGhost(color: Color3)
	if not ghostFolder then
		return
	end
	for _, descendant in ipairs(ghostFolder:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Color = color
		end
	end
end

local function buildGhostFromTool(tool: Tool): Model?
	local modelName = tool:GetAttribute("ModelName")
	if typeof(modelName) ~= "string" then
		return nil
	end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("BrainrotModels")
	if not models then
		return nil
	end

	local template = models:FindFirstChild(modelName)
	if template and template:IsA("Model") then
		return template:Clone()
	end
	return nil
end

local function makeGhost(tool: Tool)
	clearGhost()
	local clone = buildGhostFromTool(tool)
	if not clone then
		return
	end

	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.Transparency = 0.5
			descendant.Material = Enum.Material.ForceField
		elseif descendant:IsA("ProximityPrompt") or descendant:IsA("BillboardGui") then
			descendant:Destroy()
		end
	end
	if not clone.PrimaryPart then
		clone.PrimaryPart = clone:FindFirstChildWhichIsA("BasePart")
	end
	clone.Name = "PlacementGhost"
	clone.Parent = Workspace
	ghostFolder = clone
end

----------------------------------------------------------------
-- Mouse target -> world position on plot
----------------------------------------------------------------
local function getTargetPosition(): Vector3?
	-- Prefer raycasting from the camera through the mouse position, ignoring the
	-- player's character, so we hit the plot baseplate cleanly.
	local unitRay = camera:ScreenPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	if ghostFolder then
		table.insert(exclude, ghostFolder)
	end
	-- Don't raycast through world brainrots so we can place around them if needed.
	params.FilterDescendantsInstances = exclude

	local result = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 1000, params)
	if result then
		return result.Position
	end
	-- Fall back to mouse.Hit which always gives something.
	return mouse.Hit and mouse.Hit.Position or nil
end

----------------------------------------------------------------
-- Per-frame: keep ghost in sync with currently-equipped tool & mouse.
----------------------------------------------------------------
local function getEquippedBrainrotTool(): Tool?
	local character = player.Character
	if not character then
		return nil
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("BrainrotKey") then
		return tool
	end
	return nil
end

local lastTool: Tool? = nil

RunService.RenderStepped:Connect(function()
	local tool = getEquippedBrainrotTool()
	if tool ~= lastTool then
		lastTool = tool
		if tool then
			makeGhost(tool)
		else
			clearGhost()
		end
	end

	if not ghostFolder then
		return
	end

	local pos = getTargetPosition()
	if not pos then
		return
	end

	local valid = isPositionInPlot(pos)
	local placeY = pos.Y
	if valid then
		local topY = getPlotTopY()
		if topY then
			local _, modelSize = ghostFolder:GetBoundingBox()
			placeY = topY + modelSize.Y / 2
		end
	end

	if ghostFolder.PrimaryPart then
		ghostFolder:PivotTo(CFrame.new(Vector3.new(pos.X, placeY, pos.Z)))
	end
	tintGhost(valid and VALID_COLOR or INVALID_COLOR)
end)

----------------------------------------------------------------
-- Click / tap to place.
----------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	local tool = getEquippedBrainrotTool()
	if not tool then
		return
	end

	local pos = getTargetPosition()
	if not pos then
		return
	end

	if not isPositionInPlot(pos) then
		return
	end

	Remotes.PlaceBrainrot:FireServer(pos)
	-- The server will Destroy the tool on success; clear the ghost optimistically
	-- so it disappears immediately for the player.
	clearGhost()
end)
