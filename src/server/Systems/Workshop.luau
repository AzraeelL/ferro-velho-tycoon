--!strict
-- Oficina: conserto, montagem por slots, partida (nota + falha com peça culpada),
-- venda e vitrine. O servidor sorteia falha, calcula nota e preço; o cliente só pede.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Cores = require(Shared:WaitForChild("Cores"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))

local Blocks =
	require(ServerScriptService:WaitForChild("Server"):WaitForChild("Lib"):WaitForChild("Blocks"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Session = require(script.Parent:WaitForChild("Session"))
local Stats = require(script.Parent:WaitForChild("Stats"))
local Plots = require(script.Parent:WaitForChild("Plots"))

local P = Blocks.P
local rng = Random.new()

local Workshop = {}

-- ===== helpers =====

local function findPart(profile: Types.Profile, uid: string): (Types.Part?, number?)
	for i, part in profile.inventory do
		if part.uid == uid then
			return part, i
		end
	end
	return nil, nil
end

local function slotInfo(
	machineId: string,
	slotKey: string
): { key: string, part: string, required: boolean }?
	local def = Items.Machines[machineId]
	if not def then
		return nil
	end
	for _, s in Items.slotKeys(def) do
		if s.key == slotKey then
			return s
		end
	end
	return nil
end

local function returnAllToInventory(profile: Types.Profile)
	for _, part in profile.build.slots do
		table.insert(profile.inventory, part)
	end
	profile.build.slots = {}
	profile.build.nota = 0
end

local function stationBonus(profile: Types.Profile): number
	local b = 0
	if profile.buttons.dinamometro then
		b += Economy.NOTA_DINAMOMETRO
	end
	if profile.buttons.pista then
		b += Economy.NOTA_PISTA
	end
	return b
end

function Workshop.computeNota(profile: Types.Profile, partidaBonus: number): number
	local def = Items.Machines[profile.build.machine]
	if not def then
		return 0
	end
	local sum = { potencia = 0, confiabilidade = 0, estilo = 0 }
	for _, part in profile.build.slots do
		local st = Items.partStats(part.type, part.rarity, part.state)
		sum.potencia += st.potencia
		sum.confiabilidade += st.confiabilidade
		sum.estilo += st.estilo
	end
	local w = def.test.weights
	local pond = sum.potencia * w.potencia
		+ sum.confiabilidade * w.confiabilidade
		+ sum.estilo * w.estilo
	local nota = math.round(100 * pond / def.test.target) + partidaBonus + stationBonus(profile)
	return math.clamp(nota, 0, Economy.NOTA_MAX)
end

function Workshop.price(player: Player, machineId: string, nota: number, mult: number): number
	local def = Items.Machines[machineId]
	if not def then
		return 0
	end
	return math.floor(def.basePrice * (0.4 + 0.012 * nota) * mult * Stats.multiplier(player))
end

-- ===== visuais =====

local SHAPES: { [string]: { size: Vector3, cyl: boolean } } = {
	motor = { size = Vector3.new(3, 2.5, 3), cyl = false },
	roda = { size = Vector3.new(1, 2.6, 2.6), cyl = true },
	bateria = { size = Vector3.new(1.6, 1.8, 2.4), cyl = false },
	carcaca = { size = Vector3.new(5, 1.6, 7), cyl = false },
	placa_mae = { size = Vector3.new(3, 0.4, 3), cyl = false },
	banco = { size = Vector3.new(2.4, 2.4, 2), cyl = false },
	escapamento = { size = Vector3.new(3, 0.8, 0.8), cyl = true },
	volante = { size = Vector3.new(0.4, 2, 2), cyl = true },
	fiacao = { size = Vector3.new(2, 0.5, 2), cyl = false },
	turbina = { size = Vector3.new(2.4, 2.6, 2.6), cyl = true },
}

local STATE_COLORS: { [string]: Color3 } = {
	quebrada = Color3.fromRGB(80, 80, 88),
	enferrujada = P.LaranjaFerrugem,
	usada = P.CinzaAco,
	boa = Color3.fromRGB(210, 220, 232),
	nova = P.BrancoGelo,
}

-- posição de cada slot em cima do elevador (espaço local da área da máquina)
local function slotPosition(
	partType: string,
	n: number,
	totalOfType: number,
	extraIndex: number
): Vector3
	if partType == "carcaca" then
		return Vector3.new(0, 1.8 + (n - 1) * 1.8, 0)
	elseif partType == "roda" then
		local corners = {
			Vector3.new(-3.2, 1.3, -3.5),
			Vector3.new(3.2, 1.3, -3.5),
			Vector3.new(-3.2, 1.3, 3.5),
			Vector3.new(3.2, 1.3, 3.5),
			Vector3.new(-3.2, 1.3, 0),
			Vector3.new(3.2, 1.3, 0),
		}
		if totalOfType == 2 then
			corners = { Vector3.new(0, 1.3, -4), Vector3.new(0, 1.3, 4) }
		end
		return corners[math.clamp(n, 1, #corners)]
	elseif partType == "motor" then
		return Vector3.new(0, 4, 2.2)
	elseif partType == "banco" then
		return Vector3.new((n - 1) * 2.6 - (totalOfType - 1) * 1.3, 4, -1.5)
	end
	-- o resto em fileira atrás
	return Vector3.new(-3 + (extraIndex % 4) * 2, 4.2 + math.floor(extraIndex / 4) * 1.6, 5.5)
end

local function decoratePart(p: BasePart, rarityId: string)
	local key = ({
		comum = "Comum",
		incomum = "Incomum",
		rara = "Rara",
		epica = "Epica",
		lendaria = "Lendaria",
		ouro_velho = "OuroVelho",
	})[rarityId] or "Comum"
	local info = (Cores.Raridade :: any)[key]
	if not info then
		return
	end
	if info.LuzBrilho > 0 then
		local light = Instance.new("PointLight")
		light.Color = info.Cor
		light.Brightness = info.LuzBrilho
		light.Range = info.LuzAlcance
		light.Parent = p
	end
	if info.Highlight then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineTransparency = 0.3
		h.OutlineColor = info.Cor
		h.Parent = p
	end
	-- faixa de raridade
	local stripe = Instance.new("Part")
	stripe.Name = "Faixa"
	stripe.Anchored = true
	stripe.CanCollide = false
	stripe.CanQuery = false
	stripe.CanTouch = false
	stripe.Material = Enum.Material.Neon
	stripe.Color = info.Cor
	stripe.Size = Vector3.new(p.Size.X + 0.05, 0.2, p.Size.Z + 0.05)
	stripe.CFrame = p.CFrame * CFrame.new(0, p.Size.Y / 2 - 0.15, 0)
	stripe.CastShadow = false
	stripe.Parent = p
end

function Workshop.renderMachine(player: Player)
	local profile = PlayerData.get(player)
	local elevador = Plots.station(player, "ElevadorMontagem")
	if not profile or not elevador then
		return
	end
	local area = elevador:FindFirstChild("AreaMaquina")
	if not area or not area:IsA("BasePart") then
		return
	end
	local old = elevador:FindFirstChild("Maquina")
	if old then
		old:Destroy()
	end
	local build = profile.build
	local def = Items.Machines[build.machine]
	if not def then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Maquina"
	local base = area.CFrame * CFrame.new(0, 0.1, 0)
	local keys = Items.slotKeys(def)
	local counts: { [string]: number } = {}
	for _, s in keys do
		counts[s.part] = (counts[s.part] or 0) + 1
	end
	local seen: { [string]: number } = {}
	local extra = 0
	for _, s in keys do
		seen[s.part] = (seen[s.part] or 0) + 1
		local shape = SHAPES[s.part] or { size = Vector3.new(1.5, 1.5, 1.5), cyl = false }
		local pos = slotPosition(s.part, seen[s.part], counts[s.part], extra)
		if s.part ~= "carcaca" and s.part ~= "roda" and s.part ~= "motor" and s.part ~= "banco" then
			extra += 1
		end
		local cf = base * CFrame.new(pos)
		local installed = build.slots[s.key]
		local p: Part
		if installed then
			p = Blocks.part(
				model,
				s.key,
				shape.size,
				cf,
				STATE_COLORS[installed.state] or P.CinzaAco,
				{
					material = if installed.state == "enferrujada"
						then Enum.Material.CorrodedMetal
						else Enum.Material.Metal,
					shape = if shape.cyl then Enum.PartType.Cylinder else nil,
					collide = false,
				}
			)
			decoratePart(p, installed.rarity)
		else
			p = Blocks.part(
				model,
				s.key,
				shape.size,
				cf,
				if s.required then P.AzulMacacao else P.RoxoEspecial,
				{
					material = Enum.Material.Neon,
					shape = if shape.cyl then Enum.PartType.Cylinder else nil,
					transparency = 0.75,
					collide = false,
				}
			)
		end
		p:SetAttribute("SlotKey", s.key)
	end
	local label = def.name
	if build.nota > 0 then
		label ..= `\nNota {build.nota} {string.rep("★", Economy.stars(build.nota))}`
	end
	local anchor = Blocks.part(
		model,
		"Rotulo",
		Vector3.new(1, 1, 1),
		base * CFrame.new(0, 9, 0),
		P.BrancoGelo,
		{ transparency = 1, collide = false }
	)
	local bb = Blocks.billboard(
		anchor,
		label,
		if build.nota > 0 then P.AmareloCuidado else P.BrancoGelo,
		0,
		70
	)
	bb.Size = UDim2.fromOffset(260, 70)
	model.Parent = elevador
end

function Workshop.renderShowcase(player: Player)
	local profile = PlayerData.get(player)
	local vitrine = Plots.station(player, "Vitrine")
	if not profile or not vitrine then
		return
	end
	local area = vitrine:FindFirstChild("AreaExposicao")
	if not area or not area:IsA("BasePart") then
		return
	end
	local old = vitrine:FindFirstChild("Expostas")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Model")
	folder.Name = "Expostas"
	for i, d in profile.vitrine do
		local def = Items.Machines[d.machine]
		local x = -8.25 + (i - 1) * 5.5
		local cf = area.CFrame * CFrame.new(x, 1.6, 0)
		local body = Blocks.part(
			folder,
			"Maquina",
			Vector3.new(4, 2.5, 5),
			cf,
			P.AmareloCuidado,
			{ material = Enum.Material.Metal }
		)
		Blocks.part(
			folder,
			"Pedestal",
			Vector3.new(4.6, 0.4, 5.6),
			cf * CFrame.new(0, -1.45, 0),
			P.AzulNoite
		)
		local bb = Blocks.billboard(
			body,
			`{if def then def.name else "?"}\n{string.rep("★", Economy.stars(d.nota))}`,
			P.AmareloCuidado,
			3,
			60
		)
		bb.Size = UDim2.fromOffset(180, 60)
	end
	folder.Parent = vitrine
end

-- ===== remotes =====

local function onRepair(player: Player, uid: unknown)
	if typeof(uid) ~= "string" or #uid > 16 then
		return
	end
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile or not session then
		return
	end
	if not profile.buttons.conserto then
		return
	end
	local now = os.clock()
	if session.busyUntil > now then
		Stats.feedback(player, "error", { text = "A bancada ainda está trabalhando" })
		return
	end
	local part = findPart(profile, uid)
	if not part then
		return
	end
	local rep = Items.repairFrom(part.state)
	if not rep then
		Stats.feedback(player, "error", { text = "Essa peça já está no máximo" })
		return
	end
	if rep.id == "soldar" and not profile.buttons.ferro_solda then
		Stats.feedback(
			player,
			"error",
			{ text = "Compre o Ferro de Solda pra consertar peças quebradas" }
		)
		return
	end
	if rep.id == "retificar" then
		if not profile.buttons.retifica then
			Stats.feedback(player, "error", { text = "Compre a Retífica pra deixar peças Novas" })
			return
		end
		if profile.level < (rep.level or 0) then
			Stats.feedback(player, "error", { text = `Retificar precisa do nível {rep.level}` })
			return
		end
	end
	local cost =
		math.max(1, math.floor(Items.partValue(part.type, part.rarity, "boa") * rep.costPct))
	if not Stats.trySpend(player, cost) then
		Stats.feedback(player, "error", { text = `{rep.name} custa {Format.cash(cost)}` })
		return
	end
	local duration = rep.time
	session.busyUntil = now + duration
	session.repairingUid = uid
	Net.fire(
		"Feedback",
		player,
		"toast",
		{ text = `{rep.name}...`, repairUid = uid, duration = duration }
	)
	task.delay(duration, function()
		local s2 = Session.get(player)
		if s2 and s2.repairingUid == uid then
			s2.repairingUid = nil
		end
		local p2 = PlayerData.get(player)
		if not p2 then
			return
		end
		local still = findPart(p2, uid)
		if still and still.state == rep.from then
			still.state = rep.to
			Stats.record(player, "repair", 1)
			Stats.addXp(player, 3)
			Stats.feedback(
				player,
				"toast",
				{ text = `Peça ficou {(Items.state(rep.to) :: any).name}!`, good = true }
			)
			Stats.markDirty(player)
		end
	end)
end

local function onSelectMachine(player: Player, machineId: unknown)
	if not Net.isId(machineId) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile or not profile.buttons.elevador then
		return
	end
	local id = machineId :: string
	local def = Items.Machines[id]
	if not def then
		return
	end
	if profile.level < def.level then
		Stats.feedback(player, "error", { text = `{def.name} libera no nível {def.level}` })
		return
	end
	if profile.build.machine == id then
		return
	end
	returnAllToInventory(profile)
	profile.build.machine = id
	Workshop.renderMachine(player)
	Stats.markDirty(player)
end

local function onInstall(player: Player, uid: unknown, slotKey: unknown)
	if typeof(uid) ~= "string" or #uid > 16 or typeof(slotKey) ~= "string" or #slotKey > 8 then
		return
	end
	local profile = PlayerData.get(player)
	if not profile or profile.build.machine == "" then
		return
	end
	local session = Session.get(player)
	if session and session.repairingUid == uid then
		Stats.feedback(player, "error", { text = "Essa peça está no conserto" })
		return
	end
	local slot = slotInfo(profile.build.machine, slotKey)
	local part, index = findPart(profile, uid)
	if not slot or not part or not index then
		return
	end
	if part.type ~= slot.part then
		Stats.feedback(player, "error", { text = "Essa peça não encaixa aí" })
		return
	end
	local st = Items.state(part.state)
	if not st or not st.buildable then
		Stats.feedback(player, "error", { text = "Peça quebrada não encaixa. Conserte antes!" })
		return
	end
	table.remove(profile.inventory, index)
	local previous = profile.build.slots[slotKey]
	if previous then
		table.insert(profile.inventory, previous)
	end
	profile.build.slots[slotKey] = part
	profile.build.nota = 0
	Workshop.renderMachine(player)
	Stats.feedback(player, "install", { slotKey = slotKey, rarity = part.rarity })
	Stats.markDirty(player)
end

local function onUninstall(player: Player, slotKey: unknown)
	if typeof(slotKey) ~= "string" or #slotKey > 8 then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local part = profile.build.slots[slotKey]
	if not part then
		return
	end
	if #profile.inventory >= Stats.inventoryMax(player) then
		Stats.feedback(player, "error", { text = "Estoque cheio" })
		return
	end
	profile.build.slots[slotKey] = nil
	profile.build.nota = 0
	table.insert(profile.inventory, part)
	Workshop.renderMachine(player)
	Stats.markDirty(player)
end

local NEEDLE_SPEED = 1.3 -- igual ao cliente (Assembly.luau)

local function needleZone(elapsed: number): string
	local x = (math.sin(elapsed * NEEDLE_SPEED * math.pi) + 1) / 2
	local d = math.abs(x - 0.5)
	return if d < 0.1 then "verde" elseif d < 0.25 then "amarelo" else "vermelho"
end

-- O cliente avisa que o ponteiro começou; o servidor marca o tempo.
local function onBeginStart(player: Player)
	local session = Session.get(player)
	if session then
		session.partida = { token = 0, issuedAt = os.clock() }
	end
end

local function onStart(player: Player, claimed: unknown)
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile or not session or not profile.buttons.painel_partida then
		if profile and not profile.buttons.painel_partida then
			Stats.feedback(
				player,
				"error",
				{ text = "Compre o Painel de Partida pra ligar máquinas" }
			)
		end
		return
	end
	-- a zona é calculada no servidor pelo tempo desde o BeginStart.
	-- Aceita a zona que o cliente viu se ela aparece em ±0,1s (compensa oscilação da rede).
	local partida = session.partida
	session.partida = nil
	if not partida then
		return
	end
	local elapsed = os.clock() - partida.issuedAt
	if elapsed > 20 then
		return
	end
	local zone = needleZone(elapsed)
	if typeof(claimed) == "string" then
		for _, dt in { -0.1, 0, 0.1 } do
			if needleZone(math.max(0, elapsed + dt)) == claimed then
				zone = claimed
			end
		end
	end
	local bonus = (Economy.NOTA_PARTIDA :: any)[zone] :: number
	local now = os.clock()
	if now - session.lastTest < 2.5 then
		return
	end
	session.lastTest = now
	local def = Items.Machines[profile.build.machine]
	if not def then
		return
	end
	if profile.build.nota > 0 then
		return -- já testada: venda ou exponha
	end
	local keys = Items.slotKeys(def)
	for _, s in keys do
		if s.required and not profile.build.slots[s.key] then
			Stats.feedback(player, "error", { text = "Faltam peças obrigatórias (azuis)" })
			return
		end
	end
	profile.stats.tests += 1
	-- falha: a primeira peça sorteada é a culpada (a 1ª partida da vida nunca falha)
	if profile.stats.tests > 1 then
		for _, s in keys do
			local part = profile.build.slots[s.key]
			if part then
				local st = Items.state(part.state)
				local m = if st then st.statMult else 1
				local chance = 0.5 * math.max(0, 1 - m) ^ 2
				if rng:NextNumber() < chance then
					local idx = math.max(1, Items.stateIndex(part.state) - 1)
					part.state = Items.States[idx].id
					profile.build.slots[s.key] = nil
					table.insert(profile.inventory, part)
					Workshop.renderMachine(player)
					Stats.feedback(
						player,
						"testFail",
						{ slotKey = s.key, part = part.type, name = Items.Parts[part.type].name }
					)
					Stats.markDirty(player)
					return
				end
			end
		end
	end
	local nota = Workshop.computeNota(profile, bonus)
	nota = math.max(1, nota)
	profile.build.nota = nota
	profile.stats.built += 1
	if nota > profile.stats.bestNota then
		profile.stats.bestNota = nota
	end
	Stats.record(player, "build", 1)
	Stats.record(player, "nota", nota)
	Stats.addXp(player, 10 * def.level + 5)
	Workshop.renderMachine(player)
	Stats.feedback(player, "testOk", {
		nota = nota,
		stars = Economy.stars(nota),
		price = Workshop.price(player, profile.build.machine, nota, 1),
		test = def.test.name,
	})
	Stats.markDirty(player)
end

local function sellAmount(player: Player, amount: number, machineLevel: number)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	Stats.addCash(player, amount, true)
	profile.stats.sold += 1
	Stats.record(player, "sell_cash", amount)
	Stats.addXp(player, 5 * machineLevel)
	Stats.feedback(player, "sold", { amount = amount })
end

local function onSell(player: Player, source: unknown)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	if source == "build" then
		local def = Items.Machines[profile.build.machine]
		if not def or profile.build.nota <= 0 then
			return
		end
		local amount = Workshop.price(player, profile.build.machine, profile.build.nota, 1)
		profile.build.slots = {}
		profile.build.nota = 0
		Workshop.renderMachine(player)
		sellAmount(player, amount, def.level)
	elseif Net.isInt(source, 1, Economy.VITRINE_GRANDE_SLOTS) then
		local idx = source :: number
		local d = profile.vitrine[idx]
		if not d then
			return
		end
		table.remove(profile.vitrine, idx)
		local def = Items.Machines[d.machine]
		local amount = Workshop.price(player, d.machine, d.nota, Economy.VITRINE_SELL_MULT)
		Workshop.renderShowcase(player)
		sellAmount(player, amount, if def then def.level else 1)
	end
	Stats.markDirty(player)
end

local function onDisplay(player: Player)
	local profile = PlayerData.get(player)
	if not profile or not profile.buttons.vitrine then
		if profile then
			Stats.feedback(player, "error", { text = "Compre a Vitrine primeiro" })
		end
		return
	end
	if profile.build.nota <= 0 then
		return
	end
	local max = if profile.buttons.vitrine_grande
		then Economy.VITRINE_GRANDE_SLOTS
		else Economy.VITRINE_SLOTS
	if #profile.vitrine >= max then
		Stats.feedback(player, "error", { text = "Vitrine cheia! Venda uma máquina de lá." })
		return
	end
	table.insert(profile.vitrine, { machine = profile.build.machine, nota = profile.build.nota })
	profile.build.slots = {}
	profile.build.nota = 0
	Workshop.renderMachine(player)
	Workshop.renderShowcase(player)
	Stats.feedback(
		player,
		"toast",
		{ text = "Exposta! Ela rende grana no caixa sem parar.", good = true }
	)
	Stats.markDirty(player)
end

function Workshop.init()
	Net.on("RepairPart", 3, 5, onRepair)
	Net.on("SelectMachine", 3, 5, onSelectMachine)
	Net.on("InstallPart", 10, 15, onInstall)
	Net.on("UninstallPart", 10, 15, onUninstall)
	Net.on("BeginStart", 1, 2, onBeginStart)
	Net.on("StartMachine", 1, 2, onStart)
	Net.on("SellMachine", 2, 4, onSell)
	Net.on("DisplayMachine", 2, 3, onDisplay)

	Plots.PlotReady:Connect(function(player)
		Workshop.renderMachine(player)
		Workshop.renderShowcase(player)
	end)
	Plots.StationBuilt:Connect(function(player, id)
		if id == "elevador" then
			Workshop.renderMachine(player)
		elseif id == "vitrine" then
			Workshop.renderShowcase(player)
		end
	end)
end

return Workshop
