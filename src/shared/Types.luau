--!strict
-- Tipos que cruzam cliente/servidor + schema do perfil salvo.

export type Part = {
	uid: string,
	type: string, -- id em Items.Parts
	rarity: string, -- id em Items.Rarities
	state: string, -- id em Items.States
}

export type Build = {
	machine: string, -- "" = nenhuma máquina selecionada
	slots: { [string]: Part }, -- chave "i_n" (ver Items.slotKeys)
	nota: number, -- 0 = ainda não testada
}

export type Displayed = { machine: string, nota: number }

export type Mission = {
	kind: string,
	target: number,
	progress: number,
	reward: number,
	claimed: boolean,
}

export type Profile = {
	version: number,
	cash: number,
	totalEarned: number,
	level: number,
	xp: number,
	rebirths: number,
	buttons: { [string]: boolean },
	inventory: { Part },
	nextUid: number,
	build: Build,
	vitrine: { Displayed },
	coletor: number,
	cosmetics: { owned: { [string]: boolean }, equipped: { [string]: string } },
	daily: { lastDay: number, streak: number },
	missions: { day: number, list: { Mission } },
	stats: {
		dismantled: number,
		built: number,
		sold: number,
		tests: number,
		bestNota: number,
		pressed: number,
	},
	likes: number,
	likesGiven: { day: number, ids: { [string]: boolean } },
	tutorial: number,
	lastOnline: number,
	receipts: { [string]: number },
}

-- Visão que o cliente recebe (o próprio perfil + dados de sessão).
export type ClientState = {
	profile: Profile,
	carrying: { string },
	carryMax: number,
	inventoryMax: number,
	bench: { scrap: string, remaining: number }?,
	pile: number,
	pileMax: number,
	passiveRate: number,
	multiplier: number,
	plot: number,
	offlineEarned: number,
}

export type FeedbackKind =
	"toast"
	| "error"
	| "cash"
	| "levelup"
	| "partFound"
	| "install"
	| "testOk"
	| "testFail"
	| "sold"
	| "bought"
	| "daily"
	| "broadcast"

local Types = {}

Types.PROFILE_VERSION = 1

function Types.defaultProfile(): Profile
	return {
		version = Types.PROFILE_VERSION,
		cash = 200,
		totalEarned = 0,
		level = 1,
		xp = 0,
		rebirths = 0,
		buttons = {},
		inventory = {},
		nextUid = 1,
		build = { machine = "", slots = {}, nota = 0 },
		vitrine = {},
		coletor = 0,
		cosmetics = { owned = { macacao_azul = true }, equipped = {} },
		daily = { lastDay = 0, streak = 0 },
		missions = { day = 0, list = {} },
		stats = { dismantled = 0, built = 0, sold = 0, tests = 0, bestNota = 0, pressed = 0 },
		likes = 0,
		likesGiven = { day = 0, ids = {} },
		tutorial = 0,
		lastOnline = 0,
		receipts = {},
	}
end

return Types
