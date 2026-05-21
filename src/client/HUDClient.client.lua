--!strict
-- Builds the in-game HUD: money display, Collect All button, and a pickup
-- notification toast that appears when the server tells us we picked something up.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function formatMoney(value: number): string
	-- Insert thousands separators: 12345 -> 12,345
	local s = tostring(math.floor(value))
	local result = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if result:sub(1, 1) == "," then
		result = result:sub(2)
	end
	return "$" .. result
end

----------------------------------------------------------------
-- Build the GUI tree
----------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BrainrotHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Money pill (top-left)
local moneyFrame = Instance.new("Frame")
moneyFrame.Name = "MoneyFrame"
moneyFrame.AnchorPoint = Vector2.new(0, 0)
moneyFrame.Position = UDim2.new(0, 24, 0, 24)
moneyFrame.Size = UDim2.new(0, 240, 0, 64)
moneyFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
moneyFrame.BackgroundTransparency = 0.1
moneyFrame.BorderSizePixel = 0
moneyFrame.Parent = screenGui

local moneyCorner = Instance.new("UICorner")
moneyCorner.CornerRadius = UDim.new(0, 14)
moneyCorner.Parent = moneyFrame

local moneyStroke = Instance.new("UIStroke")
moneyStroke.Color = Color3.fromRGB(255, 215, 0)
moneyStroke.Thickness = 2
moneyStroke.Transparency = 0.4
moneyStroke.Parent = moneyFrame

local moneyIcon = Instance.new("TextLabel")
moneyIcon.Name = "Icon"
moneyIcon.Size = UDim2.new(0, 50, 1, 0)
moneyIcon.Position = UDim2.new(0, 6, 0, 0)
moneyIcon.BackgroundTransparency = 1
moneyIcon.Text = "$"
moneyIcon.Font = Enum.Font.GothamBlack
moneyIcon.TextScaled = true
moneyIcon.TextColor3 = Color3.fromRGB(255, 215, 0)
moneyIcon.TextStrokeTransparency = 0.4
moneyIcon.Parent = moneyFrame

local moneyLabel = Instance.new("TextLabel")
moneyLabel.Name = "Amount"
moneyLabel.Size = UDim2.new(1, -64, 1, 0)
moneyLabel.Position = UDim2.new(0, 56, 0, 0)
moneyLabel.BackgroundTransparency = 1
moneyLabel.Font = Enum.Font.GothamBold
moneyLabel.TextScaled = true
moneyLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
moneyLabel.TextStrokeTransparency = 0.4
moneyLabel.TextXAlignment = Enum.TextXAlignment.Left
moneyLabel.Text = "$0"
moneyLabel.Parent = moneyFrame

-- Collect All button (under money pill)
local collectButton = Instance.new("TextButton")
collectButton.Name = "CollectAll"
collectButton.AnchorPoint = Vector2.new(0, 0)
collectButton.Position = UDim2.new(0, 24, 0, 100)
collectButton.Size = UDim2.new(0, 240, 0, 56)
collectButton.BackgroundColor3 = Color3.fromRGB(46, 184, 96)
collectButton.BorderSizePixel = 0
collectButton.AutoButtonColor = true
collectButton.Font = Enum.Font.GothamBold
collectButton.TextScaled = true
collectButton.TextColor3 = Color3.fromRGB(255, 255, 255)
collectButton.TextStrokeTransparency = 0.4
collectButton.Text = "Collect All"
collectButton.Parent = screenGui

local collectCorner = Instance.new("UICorner")
collectCorner.CornerRadius = UDim.new(0, 14)
collectCorner.Parent = collectButton

local collectPadding = Instance.new("UIPadding")
collectPadding.PaddingLeft = UDim.new(0, 12)
collectPadding.PaddingRight = UDim.new(0, 12)
collectPadding.Parent = collectButton

-- Hint text under the button (placement instructions)
local hintLabel = Instance.new("TextLabel")
hintLabel.Name = "Hint"
hintLabel.Position = UDim2.new(0, 24, 0, 168)
hintLabel.Size = UDim2.new(0, 240, 0, 60)
hintLabel.BackgroundTransparency = 1
hintLabel.Font = Enum.Font.Gotham
hintLabel.TextScaled = true
hintLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
hintLabel.TextStrokeTransparency = 0.5
hintLabel.TextWrapped = true
hintLabel.TextXAlignment = Enum.TextXAlignment.Left
hintLabel.TextYAlignment = Enum.TextYAlignment.Top
hintLabel.Text = "Hold E on a brainrot to pick it up.\nEquip it and click your plot to place."
hintLabel.Parent = screenGui

-- Pickup notification toast (top-center, hidden by default)
local toast = Instance.new("Frame")
toast.Name = "PickupToast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, -80)
toast.Size = UDim2.new(0, 360, 0, 70)
toast.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
toast.BackgroundTransparency = 0.1
toast.BorderSizePixel = 0
toast.Visible = false
toast.Parent = screenGui

local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 14)
toastCorner.Parent = toast

local toastStroke = Instance.new("UIStroke")
toastStroke.Color = Color3.fromRGB(120, 200, 255)
toastStroke.Thickness = 2
toastStroke.Transparency = 0.3
toastStroke.Parent = toast

local toastTitle = Instance.new("TextLabel")
toastTitle.Size = UDim2.new(1, -16, 0.55, 0)
toastTitle.Position = UDim2.new(0, 8, 0, 4)
toastTitle.BackgroundTransparency = 1
toastTitle.Font = Enum.Font.GothamBold
toastTitle.TextScaled = true
toastTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
toastTitle.TextStrokeTransparency = 0.4
toastTitle.Text = "Picked up Brainrot!"
toastTitle.Parent = toast

local toastSubtitle = Instance.new("TextLabel")
toastSubtitle.Size = UDim2.new(1, -16, 0.45, -4)
toastSubtitle.Position = UDim2.new(0, 8, 0.55, 0)
toastSubtitle.BackgroundTransparency = 1
toastSubtitle.Font = Enum.Font.Gotham
toastSubtitle.TextScaled = true
toastSubtitle.TextColor3 = Color3.fromRGB(255, 215, 0)
toastSubtitle.TextStrokeTransparency = 0.4
toastSubtitle.Text = "$0/s"
toastSubtitle.Parent = toast

----------------------------------------------------------------
-- Behaviour
----------------------------------------------------------------
local function setMoney(value: number)
	moneyLabel.Text = formatMoney(value)
end

-- Initial value: read leaderstats if it's already there, then keep it in sync.
local function bindLeaderstats()
	local leaderstats = player:WaitForChild("leaderstats", 10)
	if not leaderstats then
		return
	end
	local money = leaderstats:WaitForChild("Money", 10)
	if not money then
		return
	end
	setMoney(money.Value)
	money:GetPropertyChangedSignal("Value"):Connect(function()
		setMoney(money.Value)
	end)
end
task.spawn(bindLeaderstats)

-- Server pushes UpdateMoney too; honour whichever fires first.
Remotes.UpdateMoney.OnClientEvent:Connect(function(value)
	if typeof(value) == "number" then
		setMoney(value)
	end
end)

-- Collect All button: pulse animation + fire remote.
local pulsing = false
local function pulse()
	if pulsing then
		return
	end
	pulsing = true
	local original = collectButton.Size
	local grow = TweenService:Create(collectButton, TweenInfo.new(0.08), {
		Size = UDim2.new(0, 252, 0, 60),
	})
	local shrink = TweenService:Create(collectButton, TweenInfo.new(0.12), {
		Size = original,
	})
	grow:Play()
	grow.Completed:Connect(function()
		shrink:Play()
		shrink.Completed:Connect(function()
			pulsing = false
		end)
	end)
end

collectButton.MouseButton1Click:Connect(function()
	pulse()
	Remotes.CollectAll:FireServer()
end)

-- Pickup toast slides down, sits, slides back up.
local toastTween: Tween? = nil
Remotes.NotifyPickup.OnClientEvent:Connect(function(displayName, earningsPerSecond)
	if typeof(displayName) ~= "string" then
		return
	end
	toastTitle.Text = "Picked up: " .. displayName
	toastSubtitle.Text = string.format("Earns $%d/s when placed", math.floor(earningsPerSecond or 0))

	if toastTween then
		toastTween:Cancel()
	end

	toast.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, -80)
	local slideIn = TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 24),
	})
	slideIn:Play()
	toastTween = slideIn

	task.delay(2.5, function()
		if not toast.Visible then
			return
		end
		local slideOut = TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -80),
		})
		slideOut:Play()
		toastTween = slideOut
		slideOut.Completed:Connect(function()
			toast.Visible = false
		end)
	end)
end)
