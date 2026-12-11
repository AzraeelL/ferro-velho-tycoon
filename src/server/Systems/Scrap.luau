--!strict
-- Sucata: pilha que enche sozinha → carregar → bancada de desmanche (peça por peça)
-- → estoque. Prensa, caixa coletor (renda passiva), ganho offline e Ajudante.
-- Toda interação vem de ProximityPrompt no servidor (o engine já valida distância).

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))
local Assets = require(Shared:WaitForChild("Util"):WaitForChild("Assets"))

local Blocks =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Lib"):WaitForChild("Blocks"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Session = require(script.Parent:WaitForChild("Session"))
local Stats = require(script.Parent:WaitForChild("Stats"))
local Plots = require(script.Parent:WaitForChild("Plots"))

local P = Blocks.P
local rng = Random.new()

local Scrap = {}

type PileCfg = { interval: number, max: number, maxTier: number }

function Scrap.pileConfig(player: Player): PileCfg
	local profile = PlayerData.get(player)
	local b = if profile then profile.buttons else {}
	if b.guindaste then
		return Economy.Pile.guindaste
	elseif b.caminhao_bau then
		return Economy.Pile.caminhao_bau
	elseif b.caminhao then
		return Economy.Pile.caminhao
	end
	return Economy.Pile.base
end

-- ===== sorteios =====

local function weightedIndex(weights: { number }): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local r = rng:NextNumber() * total
	for i, w in weights do
		r -= w
		if r <= 0 then
			return i
		end
	end
	return 1
end

local function rollRarity(tier: number): string
	local weights = Items.RarityWeightsByTier[math.clamp(tier, 1, 6)]
	return Items.Rarities[weightedIndex(weights)].id
end

local function rollState(tier: number): string
	local weights = Items.StateWeightsByTier[math.clamp(tier, 1, 6)]
	return Items.States[weightedIndex(weights)].id
end

type Drop = { part: string, rarity: string, state: string }

local function rollDrops(scrapId: string, tutorialStep: number?): { Drop }
	local def = Items.Scraps[scrapId]
	local out: { Drop } = {}
	if not def then
		return out
	end
	-- tutorial: garante peças boas pra montar o 1º Carrinho de Rolimã
	if tutorialStep == 1 then
		return {
			{ part = "roda", rarity = "comum", state = "usada" },
			{ part = "roda", rarity = "comum", state = "usada" },
			{ part = "carcaca", rarity = "incomum", state = "usada" },
		}
	elseif tutorialStep == 2 then
		return {
			{ part = "roda", rarity = "comum", state = "usada" },
			{ part = "roda", rarity = "incomum", state = "boa" },
			{ part = "banco", rarity = "comum", state = "enferrujada" },
		}
	end
	for _, d in def.drops do
		for _ = 1, d.count do
			if rng:NextNumber() < d.chance then
				table.insert(
					out,
					{ part = d.part, rarity = rollRarity(def.tier), state = rollState(def.tier) }
				)
			end
		end
	end
	if #out == 0 then
		table.insert(
			out,
			{ part = "carcaca", rarity = rollRarity(def.tier), state = rollState(def.tier) }
		)
	end
	return out
end

local function eligibleScraps(player: Player): { string }
	local profile = PlayerData.get(player)
	local cfg = Scrap.pileConfig(player)
	local out = {}
	if not profile then
		return out
	end
	for id, def in Items.Scraps do
		if def.level <= profile.level and def.tier <= cfg.maxTier then
			table.insert(out, id)
		end
	end
	if #out == 0 then
		table.insert(out, "bicicleta_enferrujada")
	end
	table.sort(out)
	return out
end

-- ===== visuais =====

-- Modelo 3D da sucata (Blender) encaixado numa caixa; nil se não existir
local function scrapModel(scrapId: string, cf: CFrame, size: Vector3): Model?
	local m = Assets.get("Sucata_" .. scrapId)
	if not m then
		return nil
	end
	Assets.fit(m, cf, size)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	return m
end

-- pontos em cima do monte onde as sucatas aparecem
local PILE_SPOTS = {
	CFrame.new(-2.5, 0, -1.5) * CFrame.Angles(0, math.rad(25), math.rad(8)),
	CFrame.new(2.6, 0, 1.2) * CFrame.Angles(0, math.rad(-40), math.rad(-6)),
	CFrame.new(2.2, 0, -2.2) * CFrame.Angles(math.rad(10), math.rad(80), 0),
	CFrame.new(-2.2, 0, 2.2) * CFrame.Angles(0, math.rad(140), math.rad(12)),
}

local function pileVisual(player: Player)
	local session = Session.get(player)
	local pilha = Plots.station(player, "EntregaSucata")
	if not session or not pilha then
		return
	end
	local monte = pilha:FindFirstChild("Monte")
	if not monte or not monte:IsA("BasePart") then
		return
	end
	local cfg = Scrap.pileConfig(player)
	local frac = #session.pile / math.max(1, cfg.max)
	monte.Size = Vector3.new(10, 0.5 + 4 * frac, 8)
	-- mantém o pé do monte no fundo da caçamba (senão vira placa flutuando quando esvazia)
	local raiz = pilha.PrimaryPart
	if raiz then
		monte.CFrame = raiz.CFrame * CFrame.new(0, 1 + monte.Size.Y / 2, 0)
	end
	monte.Transparency = if #session.pile == 0 then 0.8 else 0
	local bb = monte:FindFirstChild("Contador")
	local label = bb and bb:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = `SUCATA {#session.pile}/{cfg.max}`
	end
	-- as últimas sucatas da pilha aparecem de verdade em cima do monte
	local shown = {}
	for i = math.max(1, #session.pile - #PILE_SPOTS + 1), #session.pile do
		table.insert(shown, session.pile[i])
	end
	local signature = table.concat(shown, ",")
	if pilha:GetAttribute("Mostrando") == signature then
		return
	end
	pilha:SetAttribute("Mostrando", signature)
	local old = pilha:FindFirstChild("Exibicao")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Model")
	folder.Name = "Exibicao"
	local top = monte.CFrame * CFrame.new(0, monte.Size.Y / 2, 0)
	for i, scrapId in shown do
		local def = Items.Scraps[scrapId]
		local s = 3.2 + (if def then def.tier * 0.35 else 0)
		local m = scrapModel(
			scrapId,
			top * PILE_SPOTS[i] * CFrame.new(0, s * 0.35, 0),
			Vector3.new(s, s * 0.7, s)
		)
		if m then
			m.Parent = folder
		end
	end
	folder.Parent = pilha
end

local function carryVisual(player: Player)
	local session = Session.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not session or not character or not root or not root:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild("Carregando")
	if old then
		old:Destroy()
	end
	if #session.carrying == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Carregando"
	local stackY = 2.6
	for _, scrapId in session.carrying do
		local def = Items.Scraps[scrapId]
		local size = 1.4 + (if def then def.tier * 0.25 else 0)
		-- modelo 3D nas mãos, acima da cabeça
		local msize = 2.4 + (if def then def.tier * 0.3 else 0)
		local mcf = root.CFrame * CFrame.new(0, stackY + msize * 0.35, -0.4)
		local m = scrapModel(scrapId, mcf, Vector3.new(msize, msize * 0.7, msize))
		if m then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = false
					d.Massless = true
					local w = Instance.new("WeldConstraint")
					w.Part0 = root
					w.Part1 = d
					w.Parent = d
				end
			end
			m.Parent = folder
			stackY += msize * 0.75
			continue
		end
		local box = Instance.new("Part")
		box.Name = scrapId
		box.Size = Vector3.new(size, size * 0.8, size)
		box.Color = P.LaranjaFerrugem
		box.Material = Enum.Material.CorrodedMetal
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.Massless = true
		box.CFrame = root.CFrame * CFrame.new(0, stackY + size * 0.4, -0.4)
		stackY += size * 0.85
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = box
		weld.Parent = box
		box.Parent = folder
	end
	folder.Parent = character
end

local function benchVisual(player: Player)
	local session = Session.get(player)
	local bancada = Plots.station(player, "BancadaDesmanche")
	if not session or not bancada then
		return
	end
	local slot = bancada:FindFirstChild("Slot")
	if not slot or not slot:IsA("BasePart") then
		return
	end
	local old = bancada:FindFirstChild("SucataNaBancada")
	if old then
		old:Destroy()
	end
	local prompt = slot:FindFirstChildOfClass("ProximityPrompt")
	local status = slot:FindFirstChild("Status")
	local label = status and status:FindFirstChildOfClass("TextLabel")
	local bench = session.bench
	if bench then
		local def = Items.Scraps[bench.scrap]
		-- a sucata vai "encolhendo" conforme as peças saem
		local total = math.max(1, bench.total or #bench.drops)
		local k = 0.55 + 0.45 * (#bench.drops / total)
		local size = Vector3.new(7, 4, 5.5) * k
		local m = scrapModel(bench.scrap, slot.CFrame * CFrame.new(0, size.Y / 2 + 0.1, 0), size)
		if m then
			m.Name = "SucataNaBancada"
			m.Parent = bancada
		else
			local box = Blocks.part(
				bancada,
				"SucataNaBancada",
				Vector3.new(5, 2 + #bench.drops * 0.3, 4),
				slot.CFrame * CFrame.new(0, 1.2, 0),
				P.LaranjaFerrugem,
				{ material = Enum.Material.CorrodedMetal }
			)
			box.CanCollide = false
		end
		if prompt then
			prompt.ActionText = `Desparafusar ({#bench.drops})`
			local per = if def then def.dismantleTime / math.max(1, #bench.drops) else 1
			prompt.HoldDuration = math.clamp(per * 0.3, 0.4, 1.2)
		end
		if label then
			label.Text = if def then def.name else "Sucata"
		end
	else
		if prompt then
			prompt.ActionText = "Colocar sucata"
			prompt.HoldDuration = 0.2
		end
		if label then
			label.Text = "Traga sucata aqui"
		end
	end
end

local function coletorVisual(player: Player)
	local profile = PlayerData.get(player)
	local prensa = Plots.station(player, "Prensa")
	if not profile or not prensa then
		return
	end
	local caixa = prensa:FindFirstChild("Caixa")
	local bb = caixa and caixa:FindFirstChild("Valor")
	local label = bb and bb:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = Format.cash(profile.coletor)
	end
end

-- ===== ações =====

local function addPart(player: Player, drop: Drop): Types.Part?
	local profile = PlayerData.get(player)
	if not profile then
		return nil
	end
	if #profile.inventory >= Stats.inventoryMax(player) then
		return nil
	end
	local part: Types.Part =
		{ uid = Stats.newUid(player), type = drop.part, rarity = drop.rarity, state = drop.state }
	table.insert(profile.inventory, part)
	return part
end

function Scrap.grantPart(player: Player, drop: Drop): Types.Part?
	return addPart(player, drop)
end

local function onPick(player: Player)
	local session = Session.get(player)
	if not session then
		return
	end
	if #session.carrying >= Stats.carryMax(player) then
		Stats.feedback(player, "error", { text = "Mãos cheias! Leve até a bancada ou a prensa." })
		return
	end
	local scrapId = table.remove(session.pile)
	if not scrapId then
		Stats.feedback(player, "error", { text = "A pilha está vazia. Já já chega mais!" })
		return
	end
	table.insert(session.carrying, scrapId)
	carryVisual(player)
	pileVisual(player)
	Stats.markDirty(player)
end

local function finishBench(player: Player, scrapId: string)
	local profile = PlayerData.get(player)
	local def = Items.Scraps[scrapId]
	if not profile then
		return
	end
	profile.stats.dismantled += 1
	if profile.tutorial < 3 then
		profile.tutorial += 1
	end
	Stats.record(player, "dismantle", 1)
	if def then
		Stats.addXp(player, 5 * def.tier * def.tier)
	end
end

local function onDismantle(player: Player)
	local session = Session.get(player)
	local profile = PlayerData.get(player)
	if not session or not profile then
		return
	end
	local bench = session.bench
	if not bench then
		local scrapId = table.remove(session.carrying, 1)
		if not scrapId then
			Stats.feedback(player, "error", { text = "Pegue uma sucata na pilha primeiro" })
			return
		end
		local tutorialStep = if profile.stats.dismantled < 2
			then profile.stats.dismantled + 1
			else nil
		local drops = rollDrops(scrapId, tutorialStep)
		session.bench = { scrap = scrapId, drops = drops, total = #drops }
		carryVisual(player)
		benchVisual(player)
		Stats.markDirty(player)
		return
	end
	-- desparafusa a próxima peça
	local drop = bench.drops[1]
	if not drop then
		session.bench = nil
		benchVisual(player)
		return
	end
	local part = addPart(player, drop)
	if not part then
		Stats.feedback(player, "error", { text = "Estoque cheio! Venda, prense ou use peças." })
		return
	end
	table.remove(bench.drops, 1)
	Stats.feedback(player, "partFound", { part = part })
	if drop.rarity == "ouro_velho" or drop.rarity == "lendaria" then
		local partName = Items.Parts[drop.part] and Items.Parts[drop.part].name or drop.part
		local r = Items.rarity(drop.rarity)
		Net.fireAll("Feedback", "broadcast", {
			text = `{player.DisplayName} achou {string.upper(partName)} {string.upper(
				r and r.name or ""
			)}!`,
		})
	end
	if #bench.drops == 0 then
		session.bench = nil
		finishBench(player, bench.scrap)
	end
	benchVisual(player)
	Stats.markDirty(player)
end

local function hammer(player: Player)
	local prensa = Plots.station(player, "Prensa")
	local martelo = prensa and prensa:FindFirstChild("Martelo")
	if not martelo or not martelo:IsA("BasePart") then
		return
	end
	local top = martelo.CFrame
	task.spawn(function()
		martelo.CFrame = top * CFrame.new(0, -6, 0)
		task.wait(0.15)
		martelo.CFrame = top
	end)
end

local function onPress(player: Player)
	local session = Session.get(player)
	local profile = PlayerData.get(player)
	if not session or not profile then
		return
	end
	if #session.carrying == 0 then
		Stats.feedback(player, "error", { text = "Traga sucata da pilha pra prensar" })
		return
	end
	local total = 0
	local n = #session.carrying
	for _, scrapId in session.carrying do
		local def = Items.Scraps[scrapId]
		total += if def then def.pressValue else 1
	end
	table.clear(session.carrying)
	total = math.floor(total * Stats.multiplier(player))
	Stats.addCash(player, total, true)
	profile.stats.pressed += n
	Stats.record(player, "press", n)
	Stats.record(player, "sell_cash", total)
	Stats.addXp(player, n * 2)
	carryVisual(player)
	hammer(player)
	Stats.feedback(player, "cash", { amount = total, text = "Prensado!" })
end

local function onCollect(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local amount = math.floor(profile.coletor)
	if amount <= 0 then
		return
	end
	profile.coletor = 0
	Stats.addCash(player, amount, true)
	coletorVisual(player)
	Stats.feedback(player, "cash", { amount = amount, text = "Caixa coletado!" })
end

-- Vender uma peça do estoque direto (botão no inventário)
local function onSellPart(player: Player, uid: unknown)
	if typeof(uid) ~= "string" or #uid > 16 then
		return
	end
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile or (session and session.repairingUid == uid) then
		return
	end
	for i, part in profile.inventory do
		if part.uid == uid then
			table.remove(profile.inventory, i)
			local value = math.floor(
				Items.partValue(part.type, part.rarity, part.state) * 0.6 * Stats.multiplier(player)
			)
			value = math.max(1, value)
			Stats.addCash(player, value, true)
			Stats.record(player, "sell_cash", value)
			Stats.feedback(player, "cash", { amount = value, text = "Peça vendida" })
			return
		end
	end
end

-- Roteia prompts do servidor por atributo "Action"
local handlers: { [string]: (Player) -> () } = {
	PickScrap = onPick,
	Dismantle = onDismantle,
	Press = onPress,
	Collect = onCollect,
}

function Scrap.init()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
		if prompt:GetAttribute("ClientAction") then
			return
		end
		local action = prompt:GetAttribute("Action")
		if typeof(action) ~= "string" then
			return
		end
		local handler = handlers[action]
		if not handler then
			return
		end
		local owner = Plots.ownerOf(prompt)
		if owner ~= player then
			return -- só o dono mexe no próprio ferro-velho
		end
		handler(player)
	end)

	Net.on("SellPart", 4, 8, onSellPart)

	Plots.PlotReady:Connect(function(player)
		local session = Session.get(player)
		local profile = PlayerData.get(player)
		if session and profile and #session.pile == 0 and profile.stats.dismantled < 2 then
			session.pile = { "bicicleta_enferrujada", "bicicleta_enferrujada" }
		end
		pileVisual(player)
		benchVisual(player)
		coletorVisual(player)
	end)

	Plots.StationBuilt:Connect(function(player, id)
		if id == "bancada_desmanche" then
			benchVisual(player)
		elseif id == "prensa" then
			coletorVisual(player)
		end
		pileVisual(player)
	end)

	PlayerData.Loaded:Connect(function(player, profile)
		-- ganho offline (renda passiva × 50%, até 4h)
		if profile.lastOnline > 0 then
			local away = math.min(os.time() - profile.lastOnline, Economy.OFFLINE_MAX_SECONDS)
			task.wait(2) -- espera passes carregarem
			local earned = math.floor(Stats.passiveRate(player) * Economy.OFFLINE_RATE * away)
			if earned > 0 and away > 60 then
				profile.coletor += earned
				local session = Session.get(player)
				if session then
					session.offlineEarned = earned
				end
				Stats.feedback(
					player,
					"toast",
					{ text = `Enquanto você estava fora: {Format.cash(earned)} no caixa!` }
				)
				coletorVisual(player)
				Stats.markDirty(player)
			end
		end
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			carryVisual(player)
		end)
	end)
end

function Scrap.start()
	local pileTimers: { [Player]: number } = {}
	local helperTimers: { [Player]: number } = {}
	while true do
		local dt = task.wait(1)
		for player, profile in PlayerData.all() do
			local session = Session.get(player)
			if not session or session.plot == 0 then
				continue
			end
			-- pilha enche sozinha
			local cfg = Scrap.pileConfig(player)
			pileTimers[player] = (pileTimers[player] or 0) + dt
			if pileTimers[player] >= cfg.interval then
				pileTimers[player] = 0
				if #session.pile < cfg.max then
					local pool = eligibleScraps(player)
					table.insert(session.pile, pool[rng:NextInteger(1, #pool)])
					pileVisual(player)
					Stats.markDirty(player)
				end
			end
			-- renda passiva no caixa
			local rate = Stats.passiveRate(player)
			if rate > 0 then
				local cap = rate * Economy.COLETOR_CAP_SECONDS
				profile.coletor =
					math.min(math.max(cap, profile.coletor), profile.coletor + rate * dt)
				if session.passes.coleta_auto and profile.coletor >= 1 then
					-- passe: o caixa se esvazia sozinho (guarda a fração pra não perder centavos)
					local whole = math.floor(profile.coletor)
					profile.coletor -= whole
					Stats.addCash(player, whole, true)
				end
				coletorVisual(player)
			end
			-- Ajudante desmonta sozinho
			if profile.buttons.ajudante then
				helperTimers[player] = (helperTimers[player] or 0) + dt
				if helperTimers[player] >= Economy.AJUDANTE_INTERVAL and #session.pile > 0 then
					helperTimers[player] = 0
					local scrapId = table.remove(session.pile, 1) :: string
					local got = 0
					for _, drop in rollDrops(scrapId, nil) do
						if addPart(player, drop) then
							got += 1
						end
					end
					finishBench(player, scrapId)
					pileVisual(player)
					local aj = Plots.station(player, "Ajudante")
					local cab = aj and aj:FindFirstChild("Cabeca")
					local bb = cab and cab:FindFirstChild("Status")
					local label = bb and bb:FindFirstChildOfClass("TextLabel")
					if label then
						label.Text = if got > 0 then `+{got} peças!` else "Estoque cheio!"
					end
					Stats.markDirty(player)
				end
			end
		end
		for player in pileTimers do
			if not player.Parent then
				pileTimers[player] = nil
				helperTimers[player] = nil
			end
		end
	end
end

-- usado por Monetization (Caminhão de Sucata)
function Scrap.fillPile(player: Player)
	local session = Session.get(player)
	if not session then
		return
	end
	local cfg = Scrap.pileConfig(player)
	local pool = eligibleScraps(player)
	while #session.pile < cfg.max do
		table.insert(session.pile, pool[rng:NextInteger(1, #pool)])
	end
	pileVisual(player)
	Stats.markDirty(player)
end

-- usado pela Reciclagem
function Scrap.resetSession(player: Player)
	local session = Session.get(player)
	if not session then
		return
	end
	table.clear(session.carrying)
	session.bench = nil
	table.clear(session.pile)
	carryVisual(player)
end

return Scrap
