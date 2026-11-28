--[[
	Configuração padrão das Raids.
]]
return {
	AutoFarm = false,      -- teleporta e ataca packs inimigos
	AutoStage = false,     -- confirma próxima etapa
	AutoCard = false,      -- vota nos modificadores
	AutoRetry = false,     -- vota "retry" no fim da partida

	OrderInterval = 0.6,
	StageCycleInterval = 1.0,
	RepositionDistance = 12,
	PositionOffset = Vector3.new(0, 1.5, 3),

	CardSelections = { "killer_instinct" },
	AvailableCards = { "killer_instinct" }, -- adicione os IDs conhecidos aqui
}
