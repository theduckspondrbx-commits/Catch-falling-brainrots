--!strict
-- Server bootstrap. Initializes every service in dependency order.
-- Touch nothing here unless you're adding a new service.

local ServerScriptService = game:GetService("ServerScriptService")

local Modules = ServerScriptService:WaitForChild("Modules")

local PlayerDataService = require(Modules:WaitForChild("PlayerDataService"))
local WorldSetupService = require(Modules:WaitForChild("WorldSetupService"))
local PlotService = require(Modules:WaitForChild("PlotService"))
local BrainrotSpawnerService = require(Modules:WaitForChild("BrainrotSpawnerService"))
local PickupService = require(Modules:WaitForChild("PickupService"))
local PlacementService = require(Modules:WaitForChild("PlacementService"))
local EarningsService = require(Modules:WaitForChild("EarningsService"))

-- World must exist before plots are assigned or brainrots spawn.
WorldSetupService.Init()

-- Player-facing systems.
PlayerDataService.Init()
PlotService.Init()

-- Gameplay loops & interactions.
BrainrotSpawnerService.Init()
PickupService.Init()
PlacementService.Init({ PlotService = PlotService })
EarningsService.Init({
	PlotService = PlotService,
	PlayerDataService = PlayerDataService,
})

print("[CatchFallingBrainrots] Server initialized.")
