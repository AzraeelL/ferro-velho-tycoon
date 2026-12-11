--!strict
-- Tabela de sons do jogo: nome → id.
-- "rbxasset://..." = som que já vem dentro do Roblox (sempre funciona).
-- "rbxassetid://N" = som da biblioteca oficial do Roblox (Loja de Criadores, enviado pela conta Roblox).
--   Os ids 911xxxxxxx/912xxxxxxx com "(SFX)" no nome são da parceria Roblox + Pro Sound Effects (2022).
--   Os ids 18xxxxxxxx são da biblioteca de música APM que a Roblox publicou (os docs oficiais usam essa faixa).
-- Um id "" faz o som simplesmente não tocar (sem erro).
-- maxTime: corta o som depois de N segundos (pra efeitos longos que só queremos o começo).
-- Pra trocar um som: Creator Store → Audio → copie o id → cole aqui. Teste no Studio.

export type SoundDef = { id: string, volume: number, pitch: number?, maxTime: number? }

local Sounds: { [string]: SoundDef } = {
	-- interface
	click = { id = "rbxassetid://9117981543", volume = 0.35, pitch = 1.15, maxTime = 0.35 }, -- Push Buttons 6 (SFX)
	error = { id = "rbxassetid://9113086365", volume = 0.25, pitch = 1.2, maxTime = 0.3 }, -- Alarm Buzzer 1 (SFX)
	whoosh = { id = "rbxassetid://9114323612", volume = 0.35, maxTime = 1.2 }, -- Energy Cloud Whooshing By Very Fast 1 (SFX)
	coin_tick = { id = "rbxasset://sounds/volume_slider.ogg", volume = 0.35, pitch = 1.4 },

	-- grana
	cash = { id = "rbxassetid://9117152867", volume = 0.6, pitch = 1.1, maxTime = 1.4 }, -- Old Pay Phone Inserting Coins In Slot 2 (SFX)
	collect = { id = "rbxassetid://9117152867", volume = 0.55, pitch = 1.25, maxTime = 1.2 },
	buy = { id = "rbxassetid://9113263649", volume = 0.6 }, -- Balloon Pop 3 (SFX)

	-- progresso
	levelup = { id = "rbxassetid://1844604574", volume = 0.6, maxTime = 4 }, -- Trumpet Fanfare (APM/Roblox)
	daily = { id = "rbxassetid://1844604574", volume = 0.5, pitch = 1.1, maxTime = 3 },

	-- desmanche
	unscrew = { id = "rbxassetid://9119019622", volume = 0.45, pitch = 1.3 }, -- Servo Short Bursts Whir Various Speeds 1 (SFX)
	part_common = { id = "rbxassetid://9116673068", volume = 0.5, maxTime = 1 }, -- Metal Impact Dropping Clanky Piece 12 (SFX)
	part_rare = { id = "rbxassetid://9116420445", volume = 0.5, maxTime = 1.5 }, -- Magic Tone Tonal Shimmer Shaking Rattle 1 (SFX)
	part_legendary = { id = "rbxassetid://9125986205", volume = 0.7, maxTime = 2.5 }, -- Sparkle Tone Constant High End Shimmer Spark (SFX)
	pickup = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.5 },
	land = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.6 },

	-- montagem / partida
	install = { id = "rbxassetid://9116669896", volume = 0.55, maxTime = 0.8 }, -- Metal Impact 3 (SFX)
	engine_start = { id = "", volume = 0.8 }, -- sem id oficial confirmado
	engine_loop = { id = "", volume = 0.5 }, -- sem id oficial confirmado
	start_ok = { id = "rbxassetid://1844604574", volume = 0.45, pitch = 1.2, maxTime = 2.5 },
	fail = { id = "rbxassetid://9117895914", volume = 0.5, maxTime = 1.2 }, -- Pressure Blast 2 (SFX) = "pfff"
	explosion = { id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.35, pitch = 1.3 },

	-- prensa
	press = { id = "rbxassetid://9116675065", volume = 0.6, maxTime = 1.2 }, -- Metal Impact Railroad Hammer 6 (SFX)
	press_hiss = { id = "rbxassetid://9117895914", volume = 0.35, pitch = 0.8, maxTime = 0.9 }, -- Pressure Blast 2 (SFX)

	-- música ambiente (faixa usada no tutorial oficial "add-2D-audio" da Roblox)
	music = { id = "rbxassetid://1841461968", volume = 0.12 },
}

return Sounds
