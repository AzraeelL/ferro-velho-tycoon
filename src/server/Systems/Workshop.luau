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

local Lib = ServerScriptService:WaitForChild("Server"):WaitForChild("Lib")
local Blocks = require(Lib:WaitForChild("Blocks"))
local MachineShapes = require(Lib:WaitForChild("MachineShapes"))
local Assets = require(Shared:WaitForChild("Util"):WaitForChild("Assets"))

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
-- Formato de cada máquina: Lib/MachineShapes. Aqui só monta as partes e põe os atributos
-- que o cliente (Controllers/MachineShow) usa pra animar. Nada aqui mexe em economia.

local STATE_COLORS: { [string]: Color3 } = {
	quebrada = Color3.fromRGB(80, 80, 88),
	enferrujada = P.LaranjaFerrugem,
	usada = P.CinzaAco,
	boa = Color3.fromRGB(210, 220, 232),
	nova = P.BrancoGelo,
}

local PRIM: { [string]: Enum.PartType } = {
	Block = Enum.PartType.Block,
	Cylinder = Enum.PartType.Cylinder,
	Ball = Enum.PartType.Ball,
}

local function newPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	shape: string?,
	material: Enum.Material?,
	transparency: number?
): BasePart
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		part.Shape = PRIM[shape or "Block"] or Enum.PartType.Block
		p = part
	end
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Transparency = transparency or 0
	-- sombra só em peças grandes (performance no celular)
	p.CastShadow = size.X >= 3 or size.Y >= 3 or size.Z >= 3
	p.Parent = parent
	return p
end

local function setAttrs(p: Instance, attrs: { [string]: any }?)
	if attrs then
		for k, val in attrs do
			p:SetAttribute(k, val)
		end
	end
end

local function makePiece(parent: Instance, frame: CFrame, pc: MachineShapes.Piece): BasePart
	local p = newPart(
		parent,
		pc.name,
		pc.size,
		frame * pc.cf,
		pc.color,
		pc.shape,
		pc.material,
		pc.transparency
	)
	setAttrs(p, pc.attrs)
	return p
end

local RARITY_KEY: { [string]: string } = {
	comum = "Comum",
	incomum = "Incomum",
	rara = "Rara",
	epica = "Epica",
	lendaria = "Lendaria",
	ouro_velho = "OuroVelho",
}

local function decoratePart(p: BasePart, rarityId: string)
	local info = (Cores.Raridade :: any)[RARITY_KEY[rarityId] or "Comum"]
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
		-- um Highlight só por máquina (o cliente desenha no máximo 31 ao mesmo tempo)
		local m = p:FindFirstAncestorWhichIsA("Model")
		if m and not m:FindFirstChild("RaridadeHL") then
			local h = Instance.new("Highlight")
			h.Name = "RaridadeHL"
			h.FillTransparency = 1
			h.OutlineTransparency = 0.3
			h.OutlineColor = info.Cor
			h.Parent = m
		end
	end
	-- faixa de raridade: anel nos cilindros, faixa embaixo nas cunhas, faixa em cima no resto
	local isCyl = p:IsA("Part") and p.Shape == Enum.PartType.Cylinder
	local isBall = p:IsA("Part") and p.Shape == Enum.PartType.Ball
	if isBall then
		return
	end
	local size: Vector3
	local cf: CFrame
	if isCyl then
		size = Vector3.new(math.min(0.25, p.Size.X * 0.5), p.Size.Y + 0.12, p.Size.Z + 0.12)
		cf = p.CFrame
	elseif p:IsA("WedgePart") then
		size = Vector3.new(p.Size.X + 0.05, 0.2, p.Size.Z + 0.05)
		cf = p.CFrame * CFrame.new(0, -p.Size.Y / 2 + 0.15, 0)
	else
		size = Vector3.new(p.Size.X + 0.05, 0.2, p.Size.Z + 0.05)
		cf = p.CFrame * CFrame.new(0, p.Size.Y / 2 - 0.15, 0)
	end
	local stripe = newPart(
		p,
		"Faixa",
		size,
		cf,
		info.Cor,
		if isCyl then "Cylinder" else "Block",
		Enum.Material.Neon
	)
	stripe.CastShadow = false
end

type Installed = { type: string, rarity: string, state: string }

-- Monta a máquina inteira num Model. rootCF = onde fica a "Raiz" (pivot);
-- base = origem do espaço do MachineShapes (centro do piso).
-- getInstalled(slotKey) devolve a peça instalada (ou nil → holograma).
local function buildMachine(
	machineId: string,
	base: CFrame,
	rootCF: CFrame,
	getInstalled: (string) -> Installed?,
	rarityFx: boolean
): Model?
	local def = Items.Machines[machineId]
	if not def then
		return nil
	end
	local shape = MachineShapes.get(machineId)
	local model = Instance.new("Model")
	model.Name = "Maquina"
	model:SetAttribute("MachineId", machineId)
	model:SetAttribute("Anim", if shape then shape.anim else "car")
	local root = newPart(model, "Raiz", Vector3.new(1, 1, 1), rootCF, P.BrancoGelo, nil, nil, 1)
	root.CastShadow = false
	model.PrimaryPart = root

	-- chassi: modelo importado (Maquina_<id>) ou blocos
	local named: { [string]: BasePart } = {}
	if shape then
		local asset = Assets.get("Maquina_" .. machineId)
		if asset then
			asset.Name = "Chassi"
			for _, d in asset:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
				end
			end
			Assets.fit(asset, base * shape.box.cf, shape.box.size)
			asset.Parent = model
		else
			for _, pc in shape.chassis do
				local parent: Instance = if pc.parent then named[pc.parent] or model else model
				named[pc.name] = makePiece(parent, base, pc)
			end
		end
	end

	-- slots
	for idx, s in Items.slotKeys(def) do
		local place = MachineShapes.slot(machineId, s.key, s.part, idx)
		local parent: Instance = if place.parent then named[place.parent] or model else model
		local cf = base * place.cf
		local installed = getInstalled(s.key)
		local p: BasePart
		if installed then
			local asset = Assets.get("Peca_" .. installed.type)
			if asset then
				-- âncora invisível do tamanho do slot; o modelo importado vai dentro
				p = newPart(parent, s.key, place.size, cf, P.BrancoGelo, nil, nil, 1)
				for _, d in asset:GetDescendants() do
					if d:IsA("BasePart") then
						d.CanCollide = false
						d.CanTouch = false
						d.CanQuery = false
					end
				end
				Assets.fit(asset, cf, place.size)
				asset.Parent = p
			else
				p = newPart(
					parent,
					s.key,
					place.size,
					cf,
					STATE_COLORS[installed.state] or P.CinzaAco,
					place.shape,
					if installed.state == "enferrujada"
						then Enum.Material.CorrodedMetal
						else Enum.Material.Metal
				)
				-- enfeites (raio da roda, encosto do banco, vidros do casco...)
				if place.deco then
					local frame = base * CFrame.new(place.cf.Position)
					local decoNamed: { [string]: BasePart } = {}
					for _, pc in place.deco do
						local dp: Instance = if pc.parent then decoNamed[pc.parent] or p else p
						decoNamed[pc.name] = makePiece(dp, frame, pc)
					end
				end
			end
			if rarityFx then
				decoratePart(p, installed.rarity)
			end
			p:SetAttribute("State", installed.state)
			p:SetAttribute("Rarity", installed.rarity)
		else
			-- holograma no lugar exato: azul = obrigatório, roxo = opcional (o cliente faz piscar)
			p = newPart(
				parent,
				s.key,
				place.size,
				cf,
				if s.required then P.AzulMacacao else P.RoxoEspecial,
				place.shape,
				Enum.Material.Neon,
				0.6
			)
			p.CastShadow = false
			p:SetAttribute("Holo", true)
			p:SetAttribute("Required", s.required)
		end
		setAttrs(p, place.attrs)
		p:SetAttribute("SlotKey", s.key)
		p:SetAttribute("PartType", s.part)
	end
	return model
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
	local base = area.CFrame * CFrame.new(0, area.Size.Y / 2, 0)
	local model = buildMachine(build.machine, base, base, function(key)
		return build.slots[key]
	end, true)
	if not model then
		return
	end
	model:SetAttribute("Nota", build.nota)
	local shape = MachineShapes.get(build.machine)
	local label = def.name
	if build.nota > 0 then
		label ..= `\nNota {build.nota} {string.rep("★", Economy.stars(build.nota))}`
	end
	local anchor = newPart(
		model,
		"Rotulo",
		Vector3.new(1, 1, 1),
		base * CFrame.new(0, if shape then shape.labelHeight else 9, 0),
		P.BrancoGelo,
		nil,
		nil,
		1
	)
	anchor.CastShadow = false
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

-- Vitrine: cada máquina exposta com a silhueta real (menor), num pedestal.
-- As partes ficam soldadas numa Raiz ancorada (atributo Giro): o cliente gira a Raiz devagar.
local SHOWCASE_CELL = 5.5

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
		local x = -8.25 + (i - 1) * SHOWCASE_CELL
		local top = area.CFrame * CFrame.new(x, -area.Size.Y / 2, 0)
		local pedestal = newPart(
			folder,
			"Pedestal",
			Vector3.new(0.5, 5.2, 5.2),
			top * CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
			P.AzulNoite,
			"Cylinder",
			Enum.Material.Metal
		)
		local ring = newPart(
			folder,
			"Aro",
			Vector3.new(0.1, 5.4, 5.4),
			top * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90)),
			P.AmareloCuidado,
			"Cylinder",
			Enum.Material.Neon
		)
		ring.CastShadow = false
		local shape = MachineShapes.get(d.machine)
		local height = 3
		if def and shape then
			local bx = shape.box
			-- monta em tamanho real na origem, encolhe e leva pro pedestal
			local center = CFrame.new(bx.cf.Position.X, 0, bx.cf.Position.Z)
			local m = buildMachine(d.machine, CFrame.new(), center, function(key)
				for _, s in Items.slotKeys(def) do
					if s.key == key then
						return { type = s.part, rarity = "comum", state = "nova" }
					end
				end
				return nil
			end, false)
			if m then
				local diag = math.sqrt(bx.size.X ^ 2 + bx.size.Z ^ 2)
				local scale = math.min(5 / diag, 5.5 / bx.size.Y, 1)
				m.Name = `Expo_{i}`
				m:ScaleTo(scale)
				m:PivotTo(top * CFrame.new(0, 0.5, 0))
				height = bx.size.Y * scale + 0.5
				local root = m.PrimaryPart :: BasePart
				root:SetAttribute("Giro", true)
				for _, part in m:GetDescendants() do
					if part:IsA("BasePart") and part ~= root then
						local w = Instance.new("Weld")
						w.Part0 = root
						w.Part1 = part
						w.C0 = root.CFrame:ToObjectSpace(part.CFrame)
						w.Parent = part
						part.Massless = true
						part.Anchored = false
					end
				end
				m.Parent = folder
			end
		end
		local bb = Blocks.billboard(
			pedestal,
			`{if def then def.name else "?"}\n{string.rep("★", Economy.stars(d.nota))}`,
			P.AmareloCuidado,
			height + 1.2,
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
	Stats.feedback(player, "install", {
		slotKey = slotKey,
		rarity = part.rarity,
		part = part.type,
		machine = profile.build.machine,
	})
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
					Stats.feedback(player, "testFail", {
						slotKey = s.key,
						part = part.type,
						name = Items.Parts[part.type].name,
						machine = profile.build.machine,
						rarity = part.rarity,
						state = part.state,
					})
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
		machine = profile.build.machine,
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
	-- aviso pra quem mexer no catálogo: toda máquina/slot precisa de lugar no MachineShapes
	for id, def in Items.Machines do
		local shape = MachineShapes.get(id)
		if not shape then
			warn(`[Workshop] MachineShapes não tem formato pra "{id}" (usando fileira genérica)`)
		else
			for _, s in Items.slotKeys(def) do
				if not shape.slots[s.key] then
					warn(`[Workshop] MachineShapes.{id} sem posição pro slot {s.key} ({s.part})`)
				end
			end
		end
	end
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
