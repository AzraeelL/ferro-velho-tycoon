--!strict
-- Retenção: recompensa diária (streak de 7), 3 missões diárias e curtidas no terreno.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Stats = require(script.Parent:WaitForChild("Stats"))
local Plots = require(script.Parent:WaitForChild("Plots"))

local Retention = {}

local function today(): number
	return Economy.dayNumber(os.time())
end

local function rollMissions(profile: Types.Profile)
	local day = today()
	if profile.missions.day == day and #profile.missions.list > 0 then
		return
	end
	local rng = Random.new(day * 7919 + profile.level)
	local pool = table.clone(Economy.MissionPool)
	local list: { Types.Mission } = {}
	for _ = 1, Economy.MISSIONS_PER_DAY do
		local def = table.remove(pool, rng:NextInteger(1, #pool))
		if not def then
			break
		end
		local target = math.floor(def.base + def.perLevel * profile.level)
		if def.kind == "nota" then
			target = math.min(target, 120)
		end
		table.insert(list, {
			kind = def.kind,
			target = target,
			progress = 0,
			reward = 80 * profile.level + 100,
			claimed = false,
		})
	end
	profile.missions = { day = day, list = list }
end

local function onEvent(player: Player, kind: string, amount: number)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	rollMissions(profile)
	local changed = false
	for _, m in profile.missions.list do
		if m.kind == kind and not m.claimed and m.progress < m.target then
			if kind == "nota" then
				-- "tire nota X ou mais": conta como completa de uma vez
				if amount >= m.target then
					m.progress = m.target
					changed = true
				end
			else
				m.progress = math.min(m.target, m.progress + amount)
				changed = true
			end
		end
	end
	if changed then
		Stats.markDirty(player)
	end
end

local function onClaimQuest(player: Player, index: unknown)
	if not Net.isInt(index, 1, Economy.MISSIONS_PER_DAY) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	rollMissions(profile)
	local m = profile.missions.list[index :: number]
	if not m or m.claimed or m.progress < m.target then
		return
	end
	m.claimed = true
	Stats.addCash(player, m.reward, true)
	Stats.addXp(player, 20)
	Stats.feedback(player, "cash", { amount = m.reward, text = "Missão completa!" })
end

local function onClaimDaily(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local day = today()
	if profile.daily.lastDay == day then
		return
	end
	if profile.daily.lastDay == day - 1 then
		profile.daily.streak = (profile.daily.streak % #Economy.Daily) + 1
	else
		profile.daily.streak = 1
	end
	profile.daily.lastDay = day
	local reward = Economy.Daily[profile.daily.streak]
	local cash = math.floor(reward.cash * (1 + profile.level / 5))
	Stats.addCash(player, cash, true)
	if reward.cosmetic then
		profile.cosmetics.owned[reward.cosmetic] = true
	end
	Stats.feedback(
		player,
		"daily",
		{ day = profile.daily.streak, amount = cash, cosmetic = reward.cosmetic }
	)
end

local function onLike(prompt: ProximityPrompt, player: Player)
	if prompt:GetAttribute("Action") ~= "Like" then
		return
	end
	local owner, plot = Plots.ownerOf(prompt)
	if not owner or not plot or owner == player then
		return
	end
	local liker = PlayerData.get(player)
	local target = PlayerData.get(owner)
	if not liker or not target then
		return
	end
	local day = today()
	if liker.likesGiven.day ~= day then
		liker.likesGiven = { day = day, ids = {} }
	end
	local key = tostring(owner.UserId)
	if liker.likesGiven.ids[key] then
		Stats.feedback(player, "error", { text = "Você já curtiu esse ferro-velho hoje" })
		return
	end
	liker.likesGiven.ids[key] = true
	target.likes += 1
	Plots.setLikes(plot, target.likes)
	-- os dois ganham um trocado (incentiva visitar)
	local bonus = 25 * target.level
	Stats.addCash(owner, bonus, true)
	Stats.addCash(player, 10 * liker.level, true)
	Stats.feedback(
		owner,
		"toast",
		{ text = `{player.DisplayName} curtiu seu ferro-velho! +{Format.cash(bonus)}`, good = true }
	)
	Stats.feedback(player, "toast", { text = "Curtida enviada! ❤", good = true })
	Stats.markDirty(owner)
end

function Retention.init()
	Stats.Event:Connect(onEvent)
	Net.on("ClaimQuest", 2, 4, onClaimQuest)
	Net.on("ClaimDaily", 1, 2, onClaimDaily)
	ProximityPromptService.PromptTriggered:Connect(onLike)
	PlayerData.Loaded:Connect(function(player, profile)
		rollMissions(profile)
		Stats.markDirty(player)
	end)
end

function Retention.start()
	-- vira o dia com o jogador online: novas missões
	while true do
		task.wait(60)
		for player, profile in PlayerData.all() do
			if profile.missions.day ~= today() then
				rollMissions(profile)
				Stats.markDirty(player)
			end
		end
	end
end

return Retention
