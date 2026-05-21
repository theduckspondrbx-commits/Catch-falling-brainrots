--!strict
-- Builds the static world geometry on server startup if it doesn't already exist:
--   * A row of plots in workspace.Plots
--   * Placeholder brainrot models in ReplicatedStorage.Assets.BrainrotModels for any
--     entry in BrainrotConfig that is missing a real model.
--
-- This means the project works out of the box with zero manual setup in Studio.
-- Replace the placeholder Models with your real art whenever you're ready.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BrainrotConfig"))

local WorldSetupService = {}

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function buildPlaceholderModel(key: string, data: any): Model
	local model = Instance.new("Model")
	model.Name = data.ModelName

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 4, 2)
	body.Color = data.PlaceholderColor or Color3.fromRGB(200, 200, 200)
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = false
	body.CanCollide = true
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(2, 2, 2)
	head.Color = body.Color
	head.Material = Enum.Material.SmoothPlastic
	head.Anchored = false
	head.CanCollide = false
	head.Parent = model

	-- Weld head onto body so the model behaves as one rigid object.
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = head
	weld.Parent = body

	-- Position head above body before welding.
	head.CFrame = body.CFrame * CFrame.new(0, body.Size.Y / 2 + head.Size.Y / 2, 0)

	-- A nameplate so even placeholders are recognisable in-game.
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NamePlate"
	billboard.Size = UDim2.new(6, 0, 1.2, 0)
	billboard.StudsOffset = Vector3.new(0, 1.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = head
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0
	label.Text = data.DisplayName
	label.Parent = billboard

	model.PrimaryPart = body
	return model
end

local function ensureBrainrotModels()
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local models = ensureFolder(assets, "BrainrotModels")

	for key, data in pairs(Config.Brainrots) do
		if not models:FindFirstChild(data.ModelName) then
			local placeholder = buildPlaceholderModel(key, data)
			placeholder.Parent = models
		end
	end
end

local function buildPlot(index: number): Model
	local cfg = Config.Plots
	local plot = Instance.new("Model")
	plot.Name = "Plot_" .. index

	local baseplate = Instance.new("Part")
	baseplate.Name = "Baseplate"
	baseplate.Size = cfg.Size
	baseplate.Anchored = true
	baseplate.Color = cfg.BaseplateColor
	baseplate.Material = Enum.Material.SmoothPlastic
	baseplate.TopSurface = Enum.SurfaceType.Smooth
	baseplate.BottomSurface = Enum.SurfaceType.Smooth

	-- Lay plots out in a row.
	local x = (index - (cfg.Count + 1) / 2) * cfg.Spacing
	baseplate.CFrame = CFrame.new(x, cfg.Size.Y / 2, cfg.OriginZ)
	baseplate.Parent = plot

	-- Owner sign (back of the plot).
	local sign = Instance.new("Part")
	sign.Name = "OwnerSign"
	sign.Size = cfg.OwnerSignSize
	sign.Anchored = true
	sign.Color = Color3.fromRGB(40, 40, 50)
	sign.Material = Enum.Material.Metal
	sign.CFrame = baseplate.CFrame
		* CFrame.new(0, cfg.OwnerSignSize.Y / 2 + cfg.Size.Y / 2, -cfg.Size.Z / 2 + cfg.OwnerSignSize.Z / 2)
	sign.Parent = plot

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.LightInfluence = 0
	surfaceGui.Parent = sign

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.4
	label.Text = "Unclaimed Plot"
	label.Parent = surfaceGui

	-- Folder where placed brainrots will live.
	local placed = Instance.new("Folder")
	placed.Name = "PlacedBrainrots"
	placed.Parent = plot

	plot.PrimaryPart = baseplate
	return plot
end

local function ensurePlots()
	local plotsFolder = ensureFolder(Workspace, "Plots")
	local existing = plotsFolder:GetChildren()
	if #existing >= Config.Plots.Count then
		-- Make sure each existing plot has a PlacedBrainrots folder.
		for _, plot in ipairs(existing) do
			if plot:IsA("Model") and not plot:FindFirstChild("PlacedBrainrots") then
				local placed = Instance.new("Folder")
				placed.Name = "PlacedBrainrots"
				placed.Parent = plot
			end
		end
		return
	end

	for i = #existing + 1, Config.Plots.Count do
		local plot = buildPlot(i)
		plot.Parent = plotsFolder
	end
end

local function ensureWorldFolders()
	ensureFolder(Workspace, "WorldBrainrots")
end

function WorldSetupService.Init()
	ensureBrainrotModels()
	ensurePlots()
	ensureWorldFolders()
end

return WorldSetupService
