--!strict
-- Handles placing a brainrot Tool onto the player's plot.
--   * Client equips the Tool, clicks somewhere on their plot.
--   * Client fires PlaceBrainrot remote with the world position they clicked.
--   * Server validates: tool is held, position is on the player's plot, etc.
--   * Server clones the brainrot template into the plot's PlacedBrainrots folder,
--     stamps it with EarningsPerSecond/PendingMoney/OwnerUserId attributes, and
--     adds a BillboardGui showing accumulated cash.
--   * Tool is consumed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BrainrotConfig"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PlacementService = {}

local function findHeldBrainrotTool(player: Player): Tool?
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

local function attachEarningsBillboard(model: Model)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not primary then
		return
	end

	local existing = primary:FindFirstChild("EarningsGui")
	if existing then
		existing:Destroy()
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "EarningsGui"
	billboard.Size = UDim2.new(5, 0, 1.5, 0)
	billboard.StudsOffset = Vector3.new(0, 4.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = primary
	billboard.Parent = primary

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	frame.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.Size = UDim2.new(1, -10, 1, 0)
	label.Position = UDim2.new(0, 5, 0, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.TextStrokeTransparency = 0.4
	label.Text = "$0"
	label.Parent = frame

	local function refresh()
		local pending = model:GetAttribute("PendingMoney") or 0
		label.Text = "$" .. tostring(math.floor(pending))
	end
	refresh()
	model:GetAttributeChangedSignal("PendingMoney"):Connect(refresh)
end

local function placeBrainrot(player: Player, worldPos: Vector3, deps)
	local PlotService = deps.PlotService

	local tool = findHeldBrainrotTool(player)
	if not tool then
		return
	end

	local key = tool:GetAttribute("BrainrotKey")
	if typeof(key) ~= "string" then
		return
	end
	local data = Config.Brainrots[key]
	if not data then
		return
	end

	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end

	if not PlotService.IsPositionInPlot(player, worldPos) then
		return
	end

	local placedFolder = plot:FindFirstChild("PlacedBrainrots")
	if not placedFolder then
		placedFolder = Instance.new("Folder")
		placedFolder.Name = "PlacedBrainrots"
		placedFolder.Parent = plot
	end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("BrainrotModels")
	local template = models and models:FindFirstChild(data.ModelName)
	if not template or not template:IsA("Model") then
		return
	end

	local clone = template:Clone()
	clone.Name = data.ModelName
	clone:SetAttribute("BrainrotKey", key)
	clone:SetAttribute("EarningsPerSecond", data.EarningsPerSecond)
	clone:SetAttribute("PendingMoney", 0)
	clone:SetAttribute("OwnerUserId", player.UserId)

	-- Anchor every part so placed brainrots stay put.
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = true
		end
	end

	if not clone.PrimaryPart then
		clone.PrimaryPart = clone:FindFirstChildWhichIsA("BasePart")
	end

	local base = plot:FindFirstChild("Baseplate")
	local placeY = worldPos.Y
	if base and base:IsA("BasePart") and clone.PrimaryPart then
		-- Sit the brainrot on top of the baseplate: baseTop + half the model's height.
		local baseTopY = base.Position.Y + base.Size.Y / 2
		local _, modelSize = clone:GetBoundingBox()
		placeY = baseTopY + modelSize.Y / 2
	end

	if clone.PrimaryPart then
		clone:PivotTo(CFrame.new(Vector3.new(worldPos.X, placeY, worldPos.Z)))
	end

	clone.Parent = placedFolder
	attachEarningsBillboard(clone)

	-- Consume the tool.
	tool:Destroy()
end

function PlacementService.Init(deps)
	Remotes.PlaceBrainrot.OnServerEvent:Connect(function(player, worldPos)
		if typeof(worldPos) ~= "Vector3" then
			return
		end
		local ok, err = pcall(placeBrainrot, player, worldPos, deps)
		if not ok then
			warn("[PlacementService] " .. tostring(err))
		end
	end)
end

return PlacementService
