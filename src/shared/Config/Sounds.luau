--!strict
-- Tabela de sons do jogo: nome → id.
-- "rbxasset://..." = som que já vem dentro do Roblox (sempre funciona).
-- "rbxassetid://N" = som da biblioteca oficial do Roblox (Loja de Criadores, autor Roblox).
-- Um id "" faz o som simplesmente não tocar (sem erro).

export type SoundDef = { id: string, volume: number, pitch: number? }

local Sounds: { [string]: SoundDef } = {
	click = { id = "", volume = 0.5 },
	buy = { id = "", volume = 0.7 },
	cash = { id = "", volume = 0.6 },
	levelup = { id = "", volume = 0.8 },
	unscrew = { id = "", volume = 0.6 },
	part_common = { id = "", volume = 0.6 },
	part_rare = { id = "", volume = 0.7 },
	part_legendary = { id = "", volume = 0.9 },
	install = { id = "", volume = 0.7 },
	engine_start = { id = "", volume = 0.8 },
	engine_loop = { id = "", volume = 0.5 },
	start_ok = { id = "", volume = 0.8 },
	fail = { id = "", volume = 0.8 },
	explosion = { id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.5 },
	error = { id = "", volume = 0.5 },
	daily = { id = "", volume = 0.8 },
	press = { id = "", volume = 0.8 },
	collect = { id = "", volume = 0.6 },
	whoosh = { id = "", volume = 0.5 },
	pickup = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.5 },
	land = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.6 },
	music = { id = "", volume = 0.25 },
}

return Sounds
