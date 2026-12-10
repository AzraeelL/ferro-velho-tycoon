--!strict
-- Grana, XP, nível, multiplicadores, leaderstats e sincronização do estado pro cliente.
-- Única porta pra mexer em grana/XP: assim missões e estatísticas nunca ficam de fora.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Net = require(Shared:WaitForChild("Net"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Session = require(script.Parent:WaitForChild("Session"))

local Stats = {}

-- (player, tipo, quantidade) — "dismantle" | "build" | "sell_cash" | "nota" | "press" | "repair"
Stats.Event = Signal.new() :: Signal.Signal<Player, string, number>
Stats.LevelUp = Signal.new() :: Signal.Signal<Player, number>

local dirty: { [Player]: boolean } = {}

function Stats.markDirty(player: Player)
	dirty[player] = true
end

function Stats.feedback(player: Player, kind: Types.FeedbackKind, data: { [string]: any }?)
	Net.fire("Feedback", player, kind, data or {})
end

function Stats.multiplier(player: Player): number
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile then
		return 1
	end
	local m = Economy.rebirthMult(profile.rebirths)
	if session and session.passes.grana_x15 then
		m *= Economy.GamePasses.grana_x15.mult
	end
	return m
end

function Stats.passiveRate(player: Player): number
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	local base = 0
	if profile.buttons.prensa_hidraulica then
		base = Economy.PASSIVE_HIDRAULICA
	elseif profile.buttons.esteira_1 then
		base = Economy.PASSIVE_ESTEIRA
	end
	-- vitrine também é renda passiva
	for _, d in profile.vitrine do
		local def = Items.Machines[d.machine]
		if def then
			base += def.basePrice * d.nota / 10000
		end
	end
	return base * Stats.multiplier(player)
end

function Stats.inventoryMax(player: Player): number
	local session = Session.get(player)
	local bonus = if session and session.passes.bolso_fundo then Economy.INVENTORY_PASS_BONUS else 0
	return Economy.INVENTORY_BASE + bonus
end

function Stats.carryMax(player: Player): number
	local profile = PlayerData.get(player)
	if profile and profile.buttons.carrinho_mao then
		return Economy.CARRY_CARRINHO
	end
	return Economy.CARRY_BASE
end

local function updateLeaderstats(player: Player)
	local profile = PlayerData.get(player)
	local ls = player:FindFirstChild("leaderstats")
	if not profile or not ls then
		return
	end
	local cash = ls:FindFirstChild("Grana")
	local lvl = ls:FindFirstChild("Nível")
	if cash and cash:IsA("StringValue") then
		cash.Value = Format.cash(profile.cash)
	end
	if lvl and lvl:IsA("IntValue") then
		lvl.Value = profile.level
	end
end

-- Ganho de grana (já com multiplicador aplicado por quem chamou, se for o caso)
function Stats.addCash(player: Player, amount: number, countsAsEarned: boolean)
	local profile = PlayerData.get(player)
	if not profile or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	amount = math.floor(amount)
	profile.cash += amount
	if countsAsEarned then
		profile.totalEarned += amount
	end
	Stats.markDirty(player)
end

function Stats.trySpend(player: Player, amount: number): boolean
	local profile = PlayerData.get(player)
	if not profile or amount ~= amount or amount < 0 then
		return false
	end
	if profile.cash < amount then
		return false
	end
	profile.cash -= amount
	Stats.markDirty(player)
	return true
end

function Stats.addXp(player: Player, xp: number)
	local profile = PlayerData.get(player)
	if not profile or xp <= 0 then
		return
	end
	profile.xp += math.floor(xp)
	local leveled = false
	while profile.level < Economy.MAX_LEVEL and profile.xp >= Economy.xpToNext(profile.level) do
		profile.xp -= Economy.xpToNext(profile.level)
		profile.level += 1
		leveled = true
		Stats.LevelUp:Fire(player, profile.level)
	end
	if leveled then
		Stats.feedback(player, "levelup", { level = profile.level })
	end
	Stats.markDirty(player)
end

function Stats.record(player: Player, kind: string, amount: number)
	Stats.Event:Fire(player, kind, amount)
end

function Stats.newUid(player: Player): string
	local profile = PlayerData.get(player)
	assert(profile, "sem perfil")
	local uid = `p{profile.nextUid}`
	profile.nextUid += 1
	return uid
end

local function buildClientState(player: Player): Types.ClientState?
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile or not session then
		return nil
	end
	local benchView = nil
	if session.bench then
		benchView = { scrap = session.bench.scrap, remaining = #session.bench.drops }
	end
	local Scrap = require(script.Parent:WaitForChild("Scrap")) :: any
	local pileCfg = Scrap.pileConfig(player)
	return {
		profile = profile,
		carrying = session.carrying,
		carryMax = Stats.carryMax(player),
		inventoryMax = Stats.inventoryMax(player),
		bench = benchView,
		pile = #session.pile,
		pileMax = pileCfg.max,
		passiveRate = Stats.passiveRate(player),
		multiplier = Stats.multiplier(player),
		plot = session.plot,
		offlineEarned = session.offlineEarned,
	}
end

function Stats.syncNow(player: Player)
	dirty[player] = nil
	local state = buildClientState(player)
	if state then
		Net.fire("Snapshot", player, state)
		updateLeaderstats(player)
	end
end

local function makeLeaderstats(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	do
		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local cash = Instance.new("StringValue")
		cash.Name = "Grana"
		cash.Value = "R$ 0"
		cash.Parent = ls
		local lvl = Instance.new("IntValue")
		lvl.Name = "Nível"
		lvl.Value = 1
		lvl.Parent = ls
		ls.Parent = player
	end
end

function Stats.init()
	Players.PlayerAdded:Connect(makeLeaderstats)
	for _, p in Players:GetPlayers() do
		makeLeaderstats(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		dirty[player] = nil
	end)
end

function Stats.start()
	-- envia no máximo 5 snapshots/s por jogador
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		for player in dirty do
			Stats.syncNow(player)
		end
	end)
end

return Stats
