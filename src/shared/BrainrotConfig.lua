--!strict
-- Defines every brainrot type the game knows about and the world spawn rules.
-- To add a new brainrot:
--   1. Add an entry below.
--   2. Drop a Model with the same `ModelName` into ReplicatedStorage.Assets.BrainrotModels.
--      (The Model must have a PrimaryPart, or contain at least one BasePart.)
--      If no model is found, WorldSetupService will generate a colored placeholder.

local BrainrotConfig = {}

BrainrotConfig.Brainrots = {
	TungTungTung = {
		DisplayName = "Tung Tung Tung Sahur",
		ModelName = "TungTungTung",
		EarningsPerSecond = 5,
		Rarity = "Common",
		PlaceholderColor = Color3.fromRGB(170, 120, 70),
	},
	BombardilloCrocodillo = {
		DisplayName = "Bombardillo Crocodillo",
		ModelName = "BombardilloCrocodillo",
		EarningsPerSecond = 25,
		Rarity = "Rare",
		PlaceholderColor = Color3.fromRGB(70, 160, 90),
	},
	TralaleroTralala = {
		DisplayName = "Tralalero Tralala",
		ModelName = "TralaleroTralala",
		EarningsPerSecond = 100,
		Rarity = "Epic",
		PlaceholderColor = Color3.fromRGB(60, 120, 220),
	},
	LiriliLarila = {
		DisplayName = "Lirili Larila",
		ModelName = "LiriliLarila",
		EarningsPerSecond = 250,
		Rarity = "Legendary",
		PlaceholderColor = Color3.fromRGB(230, 180, 50),
	},
}

-- Rarity weights control how often each tier rolls when a brainrot spawns.
BrainrotConfig.RarityWeights = {
	Common = 60,
	Rare = 25,
	Epic = 12,
	Legendary = 3,
}

-- World spawning behaviour.
BrainrotConfig.Spawning = {
	IntervalSeconds = 8, -- how often to attempt a spawn
	MaxInWorld = 12, -- cap on how many uncollected brainrots exist at once
	AreaCenter = Vector3.new(0, 5, 0),
	AreaSize = Vector3.new(180, 0, 180), -- X/Z extent (Y ignored, ground level used)
	GroundY = 3.5, -- Y position to drop spawned brainrots at
}

-- Plot configuration.
BrainrotConfig.Plots = {
	Count = 6, -- how many plots WorldSetupService creates if none exist
	Size = Vector3.new(40, 1, 40),
	Spacing = 60, -- distance between plot centers along the X axis
	OriginZ = -120, -- where the row of plots is placed in the world
	BaseplateColor = Color3.fromRGB(60, 60, 70),
	OwnerSignSize = Vector3.new(20, 6, 0.5),
}

return BrainrotConfig
