# AnimeChampionsX

Script modular para Anime Champions usando a UI [PcdFnlBossUI](https://github.com/oneTime999/PcdFnlBossUI) (Fluent modificado).

## Como usar

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/main.lua"))()
```

## Estrutura

```
main.lua                    -- loader: Import() de módulos via GitHub raw
src/
├── core/                   -- base reutilizável por qualquer feature
│   ├── App.lua             -- registro de features, ciclo de vida, Unload
│   ├── Services.lua        -- game:GetService com cache
│   ├── Character.lua       -- root, teleporte, distância
│   └── Remotes.lua         -- ReplicatedStorage.Network (Get / Fire)
├── game/                   -- wrappers dos sistemas do jogo
│   ├── Packs.lua           -- Shared.combat.Packs (Jecs)
│   └── EntityResolver.lua  -- ClientID → ServerID
├── features/
│   └── raids/
│       ├── init.lua        -- Start / Stop / Status
│       ├── Config.lua      -- valores padrão
│       ├── Combat.lua      -- auto farm dos packs
│       └── Stage.lua       -- próxima etapa, cartas, retry
└── ui/
    ├── Window.lua          -- janela Fluent + lista de abas
    └── tabs/
        ├── Raids.lua
        └── Settings.lua
```

## Adicionando uma feature nova

1. Crie `src/features/<nome>/init.lua` com `Init(app)`, `Start()`, `Stop()`.
2. Registre em `main.lua`: `App:Register("<nome>", Import("src/features/<nome>/init"))`.
3. Crie `src/ui/tabs/<Nome>.lua` com `Build(win, app, Fluent)` e adicione o caminho em `TABS` no `src/ui/Window.lua`.

Cada módulo recebe `Import` via `...` para carregar outros módulos.
