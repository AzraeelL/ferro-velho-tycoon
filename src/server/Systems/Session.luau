--!strict
-- Estado de sessão (não salvo): o que o jogador carrega, bancada, pilha, plot, passes.
-- Módulo de dados puro: sem dependências, pra qualquer sistema poder usar sem ciclo.

local Players = game:GetService("Players")

export type Bench = {
	scrap: string,
	drops: { { part: string, rarity: string, state: string } },
	total: number?,
}

export type Session = {
	plot: number,
	carrying: { string },
	bench: Bench?,
	pile: { string },
	offlineEarned: number,
	passes: { [string]: boolean },
	lastTest: number,
	busyUntil: number, -- conserto em andamento
	repairingUid: string?, -- peça travada na bancada de conserto
	partida: { token: number, issuedAt: number }?,
}

local Session = {}

local sessions: { [Player]: Session } = {}

-- Idempotente: a ordem dos eventos de PlayerAdded não é garantida, então
-- quem chegar primeiro cria e os outros recebem a MESMA sessão.
function Session.create(player: Player): Session
	local existing = sessions[player]
	if existing then
		return existing
	end
	local s: Session = {
		plot = 0,
		carrying = {},
		bench = nil,
		pile = {},
		offlineEarned = 0,
		passes = {},
		lastTest = 0,
		busyUntil = 0,
		repairingUid = nil,
		partida = nil,
	}
	sessions[player] = s
	return s
end

function Session.get(player: Player): Session?
	return sessions[player]
end

function Session.all(): { [Player]: Session }
	return sessions
end

function Session.init()
	Players.PlayerRemoving:Connect(function(player)
		-- os outros sistemas leem no Releasing; limpamos um pouco depois
		task.delay(5, function()
			sessions[player] = nil
		end)
	end)
end

return Session
