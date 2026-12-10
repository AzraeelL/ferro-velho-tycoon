--!strict
-- Economia, botões do tycoon, progressão, missões, cosméticos e monetização.
-- Fonte: docs/design/01, 02, 05, 06 e 07-DECISOES.md.
-- Replicado pro cliente: o servidor sempre recalcula preços daqui, nunca aceita do cliente.

export type ButtonDef = {
	id: string,
	name: string,
	price: number,
	desc: string,
	-- posição local no terreno (frente = -Z). Onde a estação nasce e o botão aparece.
	offset: Vector3,
	minLevel: number?,
}

local Economy = {}

Economy.START_CASH = 200
Economy.PLOT_SIZE = 120
Economy.PLOT_COUNT = 8

-- Ordem do tycoon: cada botão aparece quando o anterior é comprado.
Economy.Buttons = {
	{
		id = "bancada_desmanche",
		name = "Bancada de Desmanche",
		price = 25,
		desc = "Desmonte sucata peça por peça",
		offset = Vector3.new(-16, 0, -28),
	},
	{
		id = "elevador",
		name = "Elevador de Montagem",
		price = 60,
		desc = "Monte máquinas encaixando peças",
		offset = Vector3.new(0, 0, 30),
	},
	{
		id = "painel_partida",
		name = "Painel de Partida",
		price = 100,
		desc = "Ligue e teste suas máquinas",
		offset = Vector3.new(14, 0, 18),
	},
	{
		id = "carrinho_mao",
		name = "Carrinho de Mão",
		price = 150,
		desc = "Carregue 3 sucatas de uma vez",
		offset = Vector3.new(-26, 0, -50),
	},
	{
		id = "prensa",
		name = "Prensa Manual",
		price = 200,
		desc = "Transforme sucata em grana na hora",
		offset = Vector3.new(-48, 0, 40),
	},
	{
		id = "vitrine",
		name = "Vitrine",
		price = 300,
		desc = "Exponha 2 máquinas e ganhe sem parar",
		offset = Vector3.new(30, 0, -42),
	},
	{
		id = "caminhao",
		name = "Caminhão de Entrega",
		price = 450,
		desc = "Sucata mais rápida e de tier 2",
		offset = Vector3.new(-50, 0, -20),
	},
	{
		id = "cerca",
		name = "Cerca de Arame",
		price = 600,
		desc = "Seu ferro-velho fica oficial",
		offset = Vector3.new(0, 0, -58),
	},
	{
		id = "conserto",
		name = "Bancada de Conserto",
		price = 900,
		desc = "Lixe e pinte peças (sobem de estado)",
		offset = Vector3.new(-20, 0, 0),
	},
	{
		id = "esteira_1",
		name = "Esteira + Caixa",
		price = 1200,
		desc = "Renda passiva: sucata vira grana sozinha",
		offset = Vector3.new(-55, 0, 10),
	},
	{
		id = "ferro_solda",
		name = "Ferro de Solda",
		price = 1800,
		desc = "Conserte peças quebradas",
		offset = Vector3.new(-30, 0, 4),
	},
	{
		id = "ajudante",
		name = "Ajudante",
		price = 2500,
		desc = "Um NPC que desmonta sozinho",
		offset = Vector3.new(-4, 0, -30),
	},
	{
		id = "galpao",
		name = "Galpão",
		price = 3500,
		desc = "Telhado, piso de concreto e estilo",
		offset = Vector3.new(0, 0, 30),
	},
	{
		id = "dinamometro",
		name = "Dinamômetro",
		price = 5000,
		desc = "+5 na nota de toda máquina",
		offset = Vector3.new(30, 0, 30),
	},
	{
		id = "caminhao_bau",
		name = "Caminhão Baú",
		price = 7500,
		desc = "Sucatas de tier 3 e 4",
		offset = Vector3.new(-40, 0, 58),
	},
	{
		id = "prensa_hidraulica",
		name = "Prensa Hidráulica",
		price = 10000,
		desc = "Renda passiva 4x maior",
		offset = Vector3.new(-48, 0, 26),
	},
	{
		id = "retifica",
		name = "Retífica",
		price = 14000,
		desc = "Deixe peças Boas como Novas",
		offset = Vector3.new(-36, 0, -6),
	},
	{
		id = "vitrine_grande",
		name = "Vitrine Grande",
		price = 20000,
		desc = "4 vagas na vitrine",
		offset = Vector3.new(30, 0, -50),
	},
	{
		id = "oficina_neon",
		name = "Oficina Neon",
		price = 28000,
		desc = "Fachada com seu nome em neon",
		offset = Vector3.new(0, 0, -50),
	},
	{
		id = "pista",
		name = "Pista de Teste",
		price = 40000,
		desc = "+10 na nota de toda máquina",
		offset = Vector3.new(52, 0, 5),
	},
	{
		id = "guindaste",
		name = "Guindaste Magnético",
		price = 60000,
		desc = "Sucatas de todos os tiers",
		offset = Vector3.new(-50, 0, -50),
	},
} :: { ButtonDef }

local buttonById: { [string]: ButtonDef } = {}
local buttonOrder: { [string]: number } = {}
for i, b in Economy.Buttons do
	buttonById[b.id] = b
	buttonOrder[b.id] = i
end
function Economy.button(id: string): ButtonDef?
	return buttonById[id]
end
function Economy.buttonOrder(id: string): number
	return buttonOrder[id] or math.huge
end
function Economy.nextButton(owned: { [string]: boolean }): ButtonDef?
	for _, b in Economy.Buttons do
		if not owned[b.id] then
			return b
		end
	end
	return nil
end

-- Pilha de sucata (entrega automática)
Economy.Pile = {
	base = { interval = 6, max = 6, maxTier = 1 },
	caminhao = { interval = 4, max = 10, maxTier = 2 },
	caminhao_bau = { interval = 3.5, max = 14, maxTier = 4 },
	guindaste = { interval = 3, max = 20, maxTier = 6 },
}

Economy.CARRY_BASE = 1
Economy.CARRY_CARRINHO = 3
Economy.INVENTORY_BASE = 20
Economy.INVENTORY_PASS_BONUS = 30

-- Renda passiva (R$/s) que cai no caixa coletor
Economy.PASSIVE_ESTEIRA = 0.75
Economy.PASSIVE_HIDRAULICA = 3
Economy.COLETOR_CAP_SECONDS = 600
Economy.OFFLINE_RATE = 0.5
Economy.OFFLINE_MAX_SECONDS = 4 * 3600

-- Ajudante desmonta 1 sucata da pilha a cada N s
Economy.AJUDANTE_INTERVAL = 15

-- Bônus de nota por estação/ferramenta
Economy.NOTA_DINAMOMETRO = 5
Economy.NOTA_PISTA = 10
Economy.NOTA_PARTIDA = { verde = 5, amarelo = 0, vermelho = -5 }
Economy.NOTA_MAX = 150

-- Vitrine
Economy.VITRINE_SLOTS = 2
Economy.VITRINE_GRANDE_SLOTS = 4
Economy.VITRINE_SELL_MULT = 1.25

-- Progressão
function Economy.xpToNext(level: number): number
	return math.floor(30 * level ^ 1.5)
end
Economy.MAX_LEVEL = 60

-- Reciclagem Total (rebirth)
function Economy.rebirthCost(n: number): number
	return math.floor(250000 * 1.8 ^ (n - 1))
end
function Economy.rebirthMult(rebirths: number): number
	return 1 + 0.5 * rebirths
end

-- Estrelas a partir da nota
function Economy.stars(nota: number): number
	if nota >= 120 then
		return 5
	elseif nota >= 95 then
		return 4
	elseif nota >= 70 then
		return 3
	elseif nota >= 45 then
		return 2
	end
	return 1
end

-- Recompensa diária (streak de 7). Grana = valor × (1 + nível/5)
Economy.Daily = {
	{ cash = 100 },
	{ cash = 200 },
	{ cash = 300 },
	{ cash = 500 },
	{ cash = 700 },
	{ cash = 1000 },
	{ cash = 2000, cosmetic = "capacete_dourado" },
}

-- Missões diárias. alvo = base + porNivel × nível; recompensa = 80 × nível + 100
Economy.MissionPool = {
	{ kind = "dismantle", label = "Desmonte %d sucatas", base = 4, perLevel = 0.5 },
	{ kind = "build", label = "Monte e ligue %d máquinas", base = 2, perLevel = 0.2 },
	{ kind = "sell_cash", label = "Ganhe R$ %d vendendo", base = 300, perLevel = 150 },
	{ kind = "nota", label = "Tire nota %d ou mais", base = 60, perLevel = 1 },
	{ kind = "press", label = "Prense %d sucatas", base = 4, perLevel = 0.3 },
	{ kind = "repair", label = "Conserte %d peças", base = 3, perLevel = 0.3 },
}
Economy.MISSIONS_PER_DAY = 3

-- Fuso do Brasil (UTC-3) pro reset diário
function Economy.dayNumber(t: number): number
	return math.floor((t - 3 * 3600) / 86400)
end

-- Cosméticos (feitos no próprio jogo, sem asset de catálogo)
export type CosmeticDef = {
	id: string,
	name: string,
	slot: "macacao" | "cabeca",
	color: Color3,
	price: number?, -- grana; nil = não vende
	unlock: string?, -- texto de como ganhar quando não vende
	rebirth: number?,
}

Economy.Cosmetics = {
	{
		id = "macacao_azul",
		name = "Macacão Azul",
		slot = "macacao",
		color = Color3.fromRGB(47, 111, 214),
		unlock = "Inicial",
	},
	{
		id = "macacao_laranja",
		name = "Macacão Laranja",
		slot = "macacao",
		color = Color3.fromRGB(232, 105, 44),
		price = 500,
	},
	{
		id = "macacao_verde",
		name = "Macacão Verde",
		slot = "macacao",
		color = Color3.fromRGB(61, 220, 92),
		price = 800,
	},
	{
		id = "macacao_rosa",
		name = "Macacão Rosa",
		slot = "macacao",
		color = Color3.fromRGB(255, 105, 180),
		price = 1200,
	},
	{
		id = "macacao_preto",
		name = "Macacão Preto",
		slot = "macacao",
		color = Color3.fromRGB(35, 35, 40),
		price = 3000,
	},
	{
		id = "macacao_dourado",
		name = "Macacão Dourado",
		slot = "macacao",
		color = Color3.fromRGB(201, 162, 39),
		unlock = "1ª Reciclagem",
		rebirth = 1,
	},
	{
		id = "capacete_amarelo",
		name = "Capacete Amarelo",
		slot = "cabeca",
		color = Color3.fromRGB(255, 198, 41),
		price = 400,
	},
	{
		id = "bone_aba_reta",
		name = "Boné Aba Reta",
		slot = "cabeca",
		color = Color3.fromRGB(232, 58, 58),
		price = 700,
	},
	{
		id = "capacete_vermelho",
		name = "Capacete Vermelho",
		slot = "cabeca",
		color = Color3.fromRGB(232, 58, 58),
		price = 900,
	},
	{
		id = "oculos_solda",
		name = "Máscara de Solda",
		slot = "cabeca",
		color = Color3.fromRGB(27, 42, 74),
		price = 1500,
	},
	{
		id = "capacete_dourado",
		name = "Capacete Dourado",
		slot = "cabeca",
		color = Color3.fromRGB(201, 162, 39),
		unlock = "7º dia seguido",
	},
} :: { CosmeticDef }

local cosmeticById: { [string]: CosmeticDef } = {}
for _, c in Economy.Cosmetics do
	cosmeticById[c.id] = c
end
function Economy.cosmetic(id: string): CosmeticDef?
	return cosmeticById[id]
end

-- Monetização. IDs = 0 até você criar no Creator Hub (Monetização → Passes / Developer Products).
-- Nada de item aleatório pago (política do Roblox + público jovem).
Economy.GamePasses = {
	grana_x15 = { id = 0, name = "Grana x1,5", mult = 1.5 },
	bolso_fundo = { id = 0, name = "Bolso Fundo (+30 no estoque)" },
	coleta_auto = { id = 0, name = "Coleta Automática do Caixa" },
}
Economy.DevProducts = {
	caminhao_sucata = { id = 0, name = "Caminhão de Sucata (enche a pilha)" },
	pacote_grana = { id = 0, name = "Pacote de Grana (15 min de renda)" },
}

return table.freeze(Economy)
