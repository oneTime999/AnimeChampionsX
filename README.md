# Slow Hub (AnimeChampionsX)

Modular script for Anime Champions using the [PcdFnlBossUI](https://github.com/oneTime999/PcdFnlBossUI) UI (modified Fluent).

## Loader

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/main.lua"))()
```

## Structure

```
main.lua                    -- loader: downloads dist/SlowHub.lua (one request)
dist/SlowHub.lua            -- generated bundle of every module in src/
tools/build.py              -- rebuilds the bundle
src/boot.lua                -- registers features and builds the UI
src/
├── core/
│   ├── App.lua             -- feature registry, lifecycle, Unload
│   ├── Services.lua        -- cached game:GetService
│   ├── Character.lua       -- root part, teleport, distance
│   ├── Remotes.lua         -- ReplicatedStorage.Network (Get / Fire)
│   ├── Http.lua            -- executor HTTP request + JSON post
│   ├── Input.lua           -- simulated screen clicks
│   └── Places.lua          -- known PlaceIds
├── game/
│   ├── Packs.lua           -- Shared.combat.Packs wrapper, names, nearest search
│   ├── EntityResolver.lua  -- ClientID -> ServerID
│   ├── Orders.lua          -- EngagePack order dispatch
│   ├── MatchUI.lua         -- match results UI helpers
│   ├── Inventory.lua       -- inventory ItemGrid totals
│   └── Prompts.lua         -- ProximityPrompt trigger
├── features/
│   ├── farm/
│   │   ├── init.lua        -- auto farm nearest / selected (outside raids)
│   │   └── Config.lua      -- default values
│   ├── summon/
│   │   ├── init.lua        -- auto summon 10x from a banner
│   │   └── Config.lua      -- banners and defaults
│   ├── performance/
│   │   └── init.lua        -- low graphics / disable 3D rendering
│   ├── antiafk/
│   │   └── init.lua        -- always-on anti AFK (PC + mobile)
│   ├── rejoin/
│   │   └── init.lua        -- auto rejoin on kick / disconnect
│   ├── raids/
│   │   ├── init.lua        -- Start / Stop / Status
│   │   ├── Config.lua      -- default values
│   │   ├── Combat.lua      -- pack auto farm
│   │   ├── Stage.lua       -- next stage, cards, retry
│   │   └── Chest.lua       -- auto collect chest
│   └── webhook/
│       ├── init.lua        -- result watchers + send logic
│       ├── Config.lua      -- default values
│       ├── Tracker.lua     -- HUD + match results reader
│       ├── Rewards.lua     -- ResourcesGet popup interceptor
│       └── Embed.lua       -- Discord payloads
└── ui/
    ├── Window.lua          -- Fluent window + tab list
    └── tabs/
        ├── Main.lua
        ├── Summon.lua
        ├── Raids.lua
        ├── Webhook.lua
        └── Settings.lua
```

## Adding a feature

1. Create `src/features/<name>/init.lua` with `Init(app)`, `Start()`, `Stop()`.
2. Register it in `main.lua`: `App:Register("<name>", Import("src/features/<name>/init"))`.
3. Create `src/ui/tabs/<Name>.lua` with `Build(win, app, Fluent)` and add its path to `TABS` in `src/ui/Window.lua`.

Every module receives `Import` through `...`.

## Development

Edit files in `src/`, then rebuild the bundle before pushing:

```
python3 tools/build.py
```

The loader only downloads `dist/SlowHub.lua`, so changes in `src/` are not live until the bundle is rebuilt.
