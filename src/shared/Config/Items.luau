--!strict
-- Ferro-Velho Tycoon: catálogo de itens. Fonte: docs/design/04-itens.md
-- stats = { potencia, confiabilidade, estilo } para Comum/Boa.
-- Replicado pro cliente (só dados públicos).

export type Stats = { potencia: number, confiabilidade: number, estilo: number }
export type Rarity = { id: string, name: string, statMult: number, valueMult: number, color: string }
export type State = {
	id: string,
	name: string,
	statMult: number,
	valueMult: number,
	buildable: boolean,
}
export type Repair = {
	id: string,
	name: string,
	from: string,
	to: string,
	time: number,
	costPct: number,
	level: number?,
	benchLevel: number?,
}
export type PartDef = { name: string, baseValue: number, stats: Stats }
export type Drop = { part: string, chance: number, count: number }
export type ScrapDef = {
	name: string,
	tier: number,
	level: number,
	cost: number,
	pressValue: number,
	dismantleTime: number,
	sources: { string },
	drops: { Drop },
}
export type Slot = { part: string, count: number, required: boolean }
export type TestDef = { kind: string, name: string, weights: Stats, target: number }
export type MachineDef = {
	name: string,
	level: number,
	basePrice: number,
	buildTime: number,
	canHire: boolean?,
	slots: { Slot },
	test: TestDef,
}
export type ToolDef = { name: string, level: number, price: number, effects: { [string]: any } }

local Items = {

	Rarities = {
		{
			id = "comum",
			name = "Comum",
			statMult = 1.0,
			valueMult = 1,
			color = "#B0B0B0",
		},
		{
			id = "incomum",
			name = "Incomum",
			statMult = 1.3,
			valueMult = 1.6,
			color = "#4CD964",
		},
		{
			id = "rara",
			name = "Rara",
			statMult = 1.7,
			valueMult = 2.8,
			color = "#3A8DFF",
		},
		{
			id = "epica",
			name = "Épica",
			statMult = 2.3,
			valueMult = 5,
			color = "#A04BFF",
		},
		{
			id = "lendaria",
			name = "Lendária",
			statMult = 3.2,
			valueMult = 10,
			color = "#FF8C1A",
		},
		{
			id = "ouro_velho",
			name = "Ouro Velho",
			statMult = 4.5,
			valueMult = 25,
			color = "#FFD23F",
		},
	},
	-- pesos por tier, na ordem de Rarities
	RarityWeightsByTier = {
		[1] = { 70, 25, 5, 0, 0, 0 },
		[2] = { 60, 28, 10, 2, 0, 0 },
		[3] = { 50, 30, 15, 4.5, 0.5, 0 },
		[4] = { 40, 30, 20, 8, 1.9, 0.1 },
		[5] = { 30, 30, 24, 11, 4.5, 0.5 },
		[6] = { 20, 28, 27, 15, 8, 2 },
	},
	States = {
		{
			id = "quebrada",
			name = "Quebrada",
			statMult = 0,
			valueMult = 0.15,
			buildable = false,
		},
		{
			id = "enferrujada",
			name = "Enferrujada",
			statMult = 0.5,
			valueMult = 0.4,
			buildable = true,
		},
		{
			id = "usada",
			name = "Usada",
			statMult = 0.8,
			valueMult = 0.7,
			buildable = true,
		},
		{
			id = "boa",
			name = "Boa",
			statMult = 1.0,
			valueMult = 1.0,
			buildable = true,
		},
		{
			id = "nova",
			name = "Nova",
			statMult = 1.2,
			valueMult = 1.4,
			buildable = true,
		},
	},
	StateWeightsByTier = {
		[1] = { 30, 40, 22, 8, 0 },
		[2] = { 25, 38, 27, 10, 0 },
		[3] = { 20, 35, 30, 14, 1 },
		[4] = { 15, 30, 33, 19, 3 },
		[5] = { 10, 25, 35, 25, 5 },
		[6] = { 8, 20, 34, 30, 8 },
	},
	Repairs = {
		{
			id = "soldar",
			name = "Soldar",
			from = "quebrada",
			to = "enferrujada",
			time = 8,
			costPct = 0.20,
		},
		{
			id = "lixar",
			name = "Lixar",
			from = "enferrujada",
			to = "usada",
			time = 5,
			costPct = 0.10,
		},
		{
			id = "pintar",
			name = "Pintar",
			from = "usada",
			to = "boa",
			time = 6,
			costPct = 0.15,
		},
		{
			id = "retificar",
			name = "Retificar",
			from = "boa",
			to = "nova",
			time = 20,
			costPct = 0.50,
			level = 20,
			benchLevel = 3,
		},
	},

	Parts = {
		motor = {
			name = "Motor",
			baseValue = 40,
			stats = { potencia = 10, confiabilidade = 5, estilo = 2 },
		},
		roda = {
			name = "Roda",
			baseValue = 10,
			stats = { potencia = 2, confiabilidade = 4, estilo = 3 },
		},
		bateria = {
			name = "Bateria",
			baseValue = 18,
			stats = { potencia = 4, confiabilidade = 6, estilo = 1 },
		},
		carcaca = {
			name = "Carcaça",
			baseValue = 15,
			stats = { potencia = 0, confiabilidade = 5, estilo = 6 },
		},
		placa_mae = {
			name = "Placa-mãe",
			baseValue = 30,
			stats = { potencia = 8, confiabilidade = 4, estilo = 2 },
		},
		banco = {
			name = "Banco",
			baseValue = 12,
			stats = { potencia = 0, confiabilidade = 3, estilo = 6 },
		},
		escapamento = {
			name = "Escapamento",
			baseValue = 14,
			stats = { potencia = 3, confiabilidade = 2, estilo = 5 },
		},
		volante = {
			name = "Volante/Guidão",
			baseValue = 12,
			stats = { potencia = 1, confiabilidade = 3, estilo = 4 },
		},
		fiacao = {
			name = "Fiação",
			baseValue = 8,
			stats = { potencia = 2, confiabilidade = 5, estilo = 0 },
		},
		turbina = {
			name = "Turbina",
			baseValue = 90,
			stats = { potencia = 18, confiabilidade = 3, estilo = 4 },
		},
	},

	-- source: "mapa" | "caminhao" | "leilao" | "evento"; drops rolam independentes
	Scraps = {
		bicicleta_enferrujada = {
			name = "Bicicleta Enferrujada",
			tier = 1,
			level = 1,
			cost = 15,
			pressValue = 8,
			dismantleTime = 6,
			sources = { "mapa", "caminhao" },
			drops = {
				{ part = "roda", chance = 0.90, count = 2 },
				{ part = "banco", chance = 0.60, count = 1 },
				{ part = "carcaca", chance = 0.50, count = 1 },
			},
		},
		carrinho_mercado = {
			name = "Carrinho de Mercado",
			tier = 1,
			level = 1,
			cost = 20,
			pressValue = 10,
			dismantleTime = 5,
			sources = { "mapa", "caminhao" },
			drops = {
				{ part = "roda", chance = 0.80, count = 4 },
				{ part = "carcaca", chance = 0.70, count = 1 },
			},
		},
		geladeira_velha = {
			name = "Geladeira Velha",
			tier = 1,
			level = 2,
			cost = 40,
			pressValue = 20,
			dismantleTime = 8,
			sources = { "caminhao" },
			drops = {
				{ part = "carcaca", chance = 0.90, count = 1 },
				{ part = "motor", chance = 0.45, count = 1 },
				{ part = "fiacao", chance = 0.60, count = 1 },
			},
		},
		pc_velho = {
			name = "PC Velho",
			tier = 2,
			level = 3,
			cost = 80,
			pressValue = 30,
			dismantleTime = 10,
			sources = { "caminhao" },
			drops = {
				{ part = "placa_mae", chance = 0.85, count = 1 },
				{ part = "carcaca", chance = 0.80, count = 1 },
				{ part = "bateria", chance = 0.60, count = 1 },
				{ part = "fiacao", chance = 0.50, count = 1 },
			},
		},
		moto_velha = {
			name = "Moto Velha",
			tier = 2,
			level = 5,
			cost = 180,
			pressValue = 60,
			dismantleTime = 14,
			sources = { "caminhao" },
			drops = {
				{ part = "motor", chance = 0.70, count = 1 },
				{ part = "roda", chance = 0.85, count = 2 },
				{ part = "bateria", chance = 0.55, count = 1 },
				{ part = "banco", chance = 0.60, count = 1 },
				{ part = "escapamento", chance = 0.50, count = 1 },
				{ part = "carcaca", chance = 0.40, count = 1 },
			},
		},
		fusca_batido = {
			name = "Fusca Batido",
			tier = 3,
			level = 7,
			cost = 400,
			pressValue = 120,
			dismantleTime = 20,
			sources = { "caminhao" },
			drops = {
				{ part = "motor", chance = 0.75, count = 1 },
				{ part = "roda", chance = 0.70, count = 4 },
				{ part = "bateria", chance = 0.60, count = 1 },
				{ part = "banco", chance = 0.65, count = 2 },
				{ part = "carcaca", chance = 0.80, count = 1 },
				{ part = "escapamento", chance = 0.55, count = 1 },
				{ part = "volante", chance = 0.40, count = 1 },
			},
		},
		kombi_pifada = {
			name = "Kombi Pifada",
			tier = 3,
			level = 10,
			cost = 650,
			pressValue = 180,
			dismantleTime = 24,
			sources = { "caminhao" },
			drops = {
				{ part = "motor", chance = 0.70, count = 1 },
				{ part = "roda", chance = 0.70, count = 4 },
				{ part = "banco", chance = 0.70, count = 3 },
				{ part = "carcaca", chance = 0.85, count = 1 },
				{ part = "bateria", chance = 0.55, count = 1 },
				{ part = "volante", chance = 0.50, count = 1 },
				{ part = "fiacao", chance = 0.50, count = 1 },
			},
		},
		trator_encostado = {
			name = "Trator Encostado",
			tier = 4,
			level = 14,
			cost = 1200,
			pressValue = 350,
			dismantleTime = 30,
			sources = { "caminhao", "leilao" },
			drops = {
				{ part = "motor", chance = 0.85, count = 1 },
				{ part = "roda", chance = 0.75, count = 4 },
				{ part = "banco", chance = 0.50, count = 1 },
				{ part = "escapamento", chance = 0.60, count = 1 },
				{ part = "turbina", chance = 0.15, count = 1 },
				{ part = "volante", chance = 0.45, count = 1 },
			},
		},
		caminhao_bau = {
			name = "Caminhão Baú",
			tier = 4,
			level = 18,
			cost = 2000,
			pressValue = 600,
			dismantleTime = 36,
			sources = { "leilao" },
			drops = {
				{ part = "motor", chance = 0.80, count = 2 },
				{ part = "roda", chance = 0.70, count = 6 },
				{ part = "bateria", chance = 0.70, count = 2 },
				{ part = "carcaca", chance = 0.90, count = 1 },
				{ part = "escapamento", chance = 0.65, count = 1 },
				{ part = "turbina", chance = 0.20, count = 1 },
			},
		},
		helicoptero_parque = {
			name = "Helicóptero de Parque",
			tier = 5,
			level = 23,
			cost = 4000,
			pressValue = 1100,
			dismantleTime = 45,
			sources = { "leilao" },
			drops = {
				{ part = "turbina", chance = 0.40, count = 1 },
				{ part = "motor", chance = 0.60, count = 1 },
				{ part = "placa_mae", chance = 0.55, count = 1 },
				{ part = "banco", chance = 0.60, count = 1 },
				{ part = "carcaca", chance = 0.85, count = 1 },
				{ part = "fiacao", chance = 0.70, count = 2 },
			},
		},
		foguete_sucata = {
			name = "Foguete de Sucata",
			tier = 6,
			level = 30,
			cost = 9000,
			pressValue = 2500,
			dismantleTime = 60,
			sources = { "leilao", "evento" },
			drops = {
				{ part = "turbina", chance = 0.70, count = 2 },
				{ part = "placa_mae", chance = 0.65, count = 1 },
				{ part = "bateria", chance = 0.60, count = 2 },
				{ part = "carcaca", chance = 0.90, count = 2 },
				{ part = "fiacao", chance = 0.75, count = 2 },
			},
		},
	},

	-- nota = clamp(round(100 * (S.pot*wP + S.conf*wC + S.est*wE) / target), 0, 150)
	-- preco = basePrice * (0.4 + 0.012 * nota)
	Machines = {
		carrinho_rolima = {
			name = "Carrinho de Rolimã",
			level = 1,
			basePrice = 120,
			buildTime = 8,
			slots = {
				{ part = "roda", count = 4, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 1, required = false },
			},
			test = {
				kind = "ladeira",
				name = "Descida da Ladeira",
				weights = { potencia = 0.2, confiabilidade = 0.4, estilo = 0.4 },
				target = 29,
			},
		},
		pc_gamer_sucata = {
			name = "PC Gamer de Sucata",
			level = 3,
			basePrice = 350,
			buildTime = 10,
			slots = {
				{ part = "placa_mae", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "bateria", count = 1, required = true },
				{ part = "banco", count = 1, required = false },
				{ part = "placa_mae", count = 1, required = false },
			},
			test = {
				kind = "benchmark",
				name = "Benchmark",
				weights = { potencia = 0.6, confiabilidade = 0.3, estilo = 0.1 },
				target = 21,
			},
		},
		kart = {
			name = "Kart",
			level = 5,
			basePrice = 600,
			buildTime = 12,
			slots = {
				{ part = "motor", count = 1, required = true },
				{ part = "roda", count = 4, required = true },
				{ part = "banco", count = 1, required = true },
				{ part = "carcaca", count = 1, required = false },
				{ part = "escapamento", count = 1, required = false },
			},
			test = {
				kind = "pista",
				name = "Volta na Pista",
				weights = { potencia = 0.5, confiabilidade = 0.3, estilo = 0.2 },
				target = 34,
			},
		},
		moto_custom = {
			name = "Moto Custom",
			level = 8,
			basePrice = 1100,
			buildTime = 14,
			slots = {
				{ part = "motor", count = 1, required = true },
				{ part = "roda", count = 2, required = true },
				{ part = "bateria", count = 1, required = true },
				{ part = "banco", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "escapamento", count = 1, required = false },
				{ part = "volante", count = 1, required = false },
			},
			test = {
				kind = "arrancada",
				name = "Arrancada 0-100",
				weights = { potencia = 0.45, confiabilidade = 0.25, estilo = 0.3 },
				target = 35,
			},
		},
		fusca_restaurado = {
			name = "Fusca Restaurado",
			level = 12,
			basePrice = 2600,
			buildTime = 20,
			slots = {
				{ part = "motor", count = 1, required = true },
				{ part = "roda", count = 4, required = true },
				{ part = "bateria", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 2, required = true },
				{ part = "volante", count = 1, required = true },
				{ part = "escapamento", count = 1, required = false },
				{ part = "fiacao", count = 1, required = false },
			},
			test = {
				kind = "dinamometro_beleza",
				name = "Dinamômetro + Concurso de Beleza",
				weights = { potencia = 0.3, confiabilidade = 0.35, estilo = 0.35 },
				target = 57,
			},
		},
		robo_ajudante = {
			name = "Robô Ajudante",
			level = 16,
			basePrice = 4000,
			buildTime = 22,
			canHire = true,
			slots = {
				{ part = "placa_mae", count = 2, required = true },
				{ part = "bateria", count = 2, required = true },
				{ part = "motor", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "fiacao", count = 2, required = true },
				{ part = "roda", count = 2, required = false },
			},
			test = {
				kind = "tarefas",
				name = "Circuito de Tarefas",
				weights = { potencia = 0.3, confiabilidade = 0.5, estilo = 0.2 },
				target = 57,
			},
		},
		caminhonete_monstro = {
			name = "Caminhonete Monstro",
			level = 20,
			basePrice = 7000,
			buildTime = 25,
			slots = {
				{ part = "motor", count = 1, required = true },
				{ part = "roda", count = 4, required = true },
				{ part = "bateria", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 1, required = true },
				{ part = "escapamento", count = 1, required = true },
				{ part = "turbina", count = 1, required = false },
				{ part = "volante", count = 1, required = false },
			},
			test = {
				kind = "rampa",
				name = "Salto na Rampa",
				weights = { potencia = 0.5, confiabilidade = 0.3, estilo = 0.2 },
				target = 50,
			},
		},
		foguete = {
			name = "Foguete",
			level = 28,
			basePrice = 18000,
			buildTime = 40,
			slots = {
				{ part = "turbina", count = 3, required = true },
				{ part = "placa_mae", count = 1, required = true },
				{ part = "bateria", count = 2, required = true },
				{ part = "carcaca", count = 2, required = true },
				{ part = "fiacao", count = 2, required = true },
				{ part = "banco", count = 1, required = false },
			},
			test = {
				kind = "lancamento",
				name = "Lançamento",
				weights = { potencia = 0.6, confiabilidade = 0.35, estilo = 0.05 },
				target = 103,
			},
		},
	},

	-- effects: multiplicadores de tempo (<1 = mais rápido); combinam multiplicando
	Tools = {
		chave_de_boca = { name = "Chave de Boca", level = 1, price = 0, effects = {} },
		lixadeira = {
			name = "Lixadeira",
			level = 2,
			price = 350,
			effects = { lixarTime = 0.6 },
		},
		parafusadeira = {
			name = "Parafusadeira",
			level = 3,
			price = 500,
			effects = { dismantleTime = 0.7 },
		},
		ima_sucata = {
			name = "Ímã de Sucata",
			level = 4,
			price = 800,
			effects = { pickupRadius = 8 },
		},
		pistola_pintura = {
			name = "Pistola de Pintura",
			level = 5,
			price = 900,
			effects = { pintarTime = 0.6, paintStyleBonus = 0.10 },
		},
		maquina_solda = {
			name = "Máquina de Solda",
			level = 6,
			price = 1500,
			effects = { soldarTime = 0.5, soldarCost = 0.5 },
		},
		chave_torque = {
			name = "Chave de Torque",
			level = 7,
			price = 1200,
			effects = { buildTime = 0.6, scoreBonus = 5 },
		},
		macarico = {
			name = "Maçarico",
			level = 9,
			price = 2500,
			effects = { dismantleTime = 0.5, dropChanceBonus = 0.05 },
		},
		scanner_pecas = {
			name = "Scanner de Peças",
			level = 12,
			price = 4000,
			effects = { revealDrops = true },
		},
		detector_ouro = {
			name = "Detector de Ouro Velho",
			level = 25,
			price = 25000,
			effects = { lendariaWeightMult = 1.5, ouroVelhoWeightMult = 2 },
		},
	},
}

-- ===== índices derivados =====
local rarityById: { [string]: Rarity } = {}
local rarityIndex: { [string]: number } = {}
for i, r in Items.Rarities :: { Rarity } do
	rarityById[r.id] = r
	rarityIndex[r.id] = i
end
local stateById: { [string]: State } = {}
local stateIndex: { [string]: number } = {}
for i, s in Items.States :: { State } do
	stateById[s.id] = s
	stateIndex[s.id] = i
end
local repairByFrom: { [string]: Repair } = {}
for _, rep in Items.Repairs :: { Repair } do
	repairByFrom[rep.from] = rep
end

local M = {}
M.Rarities = Items.Rarities :: { Rarity }
M.RarityWeightsByTier = Items.RarityWeightsByTier :: { [number]: { number } }
M.States = Items.States :: { State }
M.StateWeightsByTier = Items.StateWeightsByTier :: { [number]: { number } }
M.Repairs = Items.Repairs :: { Repair }
M.Parts = Items.Parts :: { [string]: PartDef }
M.Scraps = Items.Scraps :: { [string]: ScrapDef }
M.Machines = Items.Machines :: { [string]: MachineDef }
M.Tools = Items.Tools :: { [string]: ToolDef }

M.rarity = function(id: string): Rarity?
	return rarityById[id]
end
M.rarityIndex = function(id: string): number
	return rarityIndex[id] or 1
end
M.state = function(id: string): State?
	return stateById[id]
end
M.stateIndex = function(id: string): number
	return stateIndex[id] or 1
end
M.repairFrom = function(stateId: string): Repair?
	return repairByFrom[stateId]
end

-- Chave de slot: "<índice do slot>_<n>", ex.: "1_3" = terceira roda do slot 1.
M.slotKeys = function(machine: MachineDef): { { key: string, part: string, required: boolean } }
	local out = {}
	for i, slot in machine.slots do
		for n = 1, slot.count do
			table.insert(out, { key = `{i}_{n}`, part = slot.part, required = slot.required })
		end
	end
	return out
end

-- Stats de uma peça específica
M.partStats = function(partType: string, rarityId: string, stateId: string): Stats
	local def = M.Parts[partType]
	local r = rarityById[rarityId]
	local s = stateById[stateId]
	if not def or not r or not s then
		return { potencia = 0, confiabilidade = 0, estilo = 0 }
	end
	local m = r.statMult * s.statMult
	return {
		potencia = math.round(def.stats.potencia * m * 10) / 10,
		confiabilidade = math.round(def.stats.confiabilidade * m * 10) / 10,
		estilo = math.round(def.stats.estilo * m * 10) / 10,
	}
end

M.partValue = function(partType: string, rarityId: string, stateId: string): number
	local def = M.Parts[partType]
	local r = rarityById[rarityId]
	local s = stateById[stateId]
	if not def or not r or not s then
		return 1
	end
	return math.max(1, math.floor(def.baseValue * r.valueMult * s.valueMult))
end

return table.freeze(M)
