# Catch Falling Brainrots

A Roblox game system where players pick up brainrot models off the ground using
ProximityPrompts, carry them as Tools, place them on their personal plot, earn
money per second from each placed brainrot, and collect everything with one
button.

The whole game is source-controlled with [Rojo](https://rojo.space/) and works
out of the box: it generates plots and placeholder brainrot models on first
run, so you can press Play in Studio with zero manual setup.

## Project structure

```
default.project.json          # Rojo project file
src/
├── shared/                   # Replicated to client and server
│   ├── BrainrotConfig.lua    # Brainrot list, rarities, spawn/plot tuning
│   └── Remotes.lua           # Centralized RemoteEvents/RemoteFunctions
├── server/                   # ServerScriptService
│   ├── Main.server.lua       # Bootstrap: requires + Init() each service
│   └── Modules/
│       ├── PlayerDataService.lua      # leaderstats Money, AddMoney
│       ├── WorldSetupService.lua      # Creates plots + placeholder models
│       ├── PlotService.lua            # Assigns 1 plot per player
│       ├── BrainrotSpawnerService.lua # Spawns world brainrots over time
│       ├── PickupService.lua          # ProximityPrompt -> Tool
│       ├── PlacementService.lua       # Tool + click -> placed brainrot
│       └── EarningsService.lua        # Per-second tick + CollectAll
└── client/                   # StarterPlayerScripts
    ├── HUDClient.client.lua          # Money UI, Collect All button, pickup toast
    └── PlacementClient.client.lua    # Ghost preview, click to place
```

## How to run it

1. Install [Rojo](https://rojo.space/docs/v7/getting-started/installation/) and
   the Rojo Roblox Studio plugin.
2. From the project root: `rojo serve`.
3. In Studio, click the Rojo plugin's **Connect** button to sync.
4. Press **Play**. The world auto-builds: 6 plots in a row south of spawn, and
   placeholder brainrots start dropping into the spawn area.

You don't need any pre-built models or GUIs — it all runs on first start.

## Gameplay loop

1. **Spawning.** `BrainrotSpawnerService` drops a random brainrot into
   `workspace.WorldBrainrots` every few seconds (capped at `MaxInWorld`).
   Each one has a `ProximityPrompt` attached.
2. **Pickup.** Player walks up and holds **E**. `PickupService` removes the
   world model and creates a `Tool` in the player's `Backpack`. The Tool
   carries `BrainrotKey`, `ModelName`, `DisplayName`, and `EarningsPerSecond`
   as attributes.
3. **Placement.** Player equips the Tool. `PlacementClient` shows a
   semi-transparent green/red ghost that follows the cursor and only turns
   green inside the player's plot. Clicking fires `PlaceBrainrot` to the
   server. `PlacementService` validates ownership, drops a fresh clone into
   `plot.PlacedBrainrots`, attaches a BillboardGui showing pending earnings,
   and consumes the Tool.
4. **Earning.** Every second, `EarningsService` adds the placed brainrot's
   `EarningsPerSecond` to its `PendingMoney` attribute. The BillboardGui
   updates automatically.
5. **Collecting.** The HUD's **Collect All** button fires `CollectAll`. The
   server sums every placed brainrot's `PendingMoney` for the requesting
   player, zeroes them, and adds the total via `PlayerDataService.AddMoney`.

## Adding a new brainrot

1. Open `src/shared/BrainrotConfig.lua` and add an entry under `Brainrots`:
   ```lua
   MyBrainrot = {
       DisplayName = "My Brainrot",
       ModelName = "MyBrainrot",
       EarningsPerSecond = 50,
       Rarity = "Rare",
       PlaceholderColor = Color3.fromRGB(255, 0, 255),
   },
   ```
2. (Optional) Drop a real `Model` named `MyBrainrot` into
   `ReplicatedStorage.Assets.BrainrotModels`. The Model must have a
   `PrimaryPart`, or at least one `BasePart` (the script will pick one).
3. If you skip step 2, `WorldSetupService` builds a colored placeholder using
   `PlaceholderColor` so the system still works.

## Tuning

All gameplay knobs are in `src/shared/BrainrotConfig.lua`:

| Field | Meaning |
|---|---|
| `Spawning.IntervalSeconds` | How often a new brainrot tries to spawn |
| `Spawning.MaxInWorld` | Cap on uncollected world brainrots |
| `Spawning.AreaCenter` / `AreaSize` | Where world brainrots spawn |
| `Spawning.GroundY` | Y height to drop spawned brainrots at |
| `RarityWeights` | Relative odds per rarity tier |
| `Plots.Count` / `Size` / `Spacing` / `OriginZ` | Auto-generated plot layout |

`EarningsService` has two constants near the top:

| Constant | Meaning |
|---|---|
| `TICK_SECONDS` | How often pending money is updated (default 1s) |
| `PENDING_CAP_MULTIPLIER` | Max pending earnings per brainrot, in seconds |

## Remotes (single source of truth)

All remotes live in `ReplicatedStorage.Remotes` and are defined in
`src/shared/Remotes.lua`. Both server and client use `require(...)` to get a
table of them; the server creates them on first require, the client waits.

| Name | Direction | Purpose |
|---|---|---|
| `PlaceBrainrot` | Client → Server | Place equipped Tool at world position |
| `CollectAll` | Client → Server | Pay out every placed brainrot's pending $ |
| `UpdateMoney` | Server → Client | Push the player's current money total |
| `NotifyPickup` | Server → Client | Toast that you picked up a brainrot |
| `GetPlotInfo` | Client → Server (function) | Returns `{ baseCFrame, size }` |

## Persistence

`PlayerDataService` uses `leaderstats.Money` (an `IntValue`) so the default
Roblox leaderboard works automatically. There is **no DataStore wired up
yet** — `Money` resets when the player leaves. Wire `DataStoreService` into
`PlayerDataService.Init()` / `setupPlayer` / on `PlayerRemoving` if you want
saving.

## Limitations / things to extend

- **No data persistence.** See above.
- **No "pick up placed brainrot" yet.** Once placed, brainrots stay until the
  plot is freed (which happens on player leave).
- **Anti-grief:** the placement client only checks plot ownership, but the
  server re-validates with `PlotService.IsPositionInPlot`, so exploiters
  can't place onto someone else's plot.
- **Spawn area** is a flat XZ rectangle around `Spawning.AreaCenter`. Replace
  it with a list of fixed spawn pads if you want hand-placed locations.
