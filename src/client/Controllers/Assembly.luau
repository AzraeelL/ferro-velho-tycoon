--!strict
-- Painel do Elevador: escolhe a máquina → toca na peça → toca no slot (encaixa)
-- → LIGAR (minigame de timing) → nota → VENDER ou EXPOR.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))

local P = UI.P

local Assembly = {}

local panel: UI.Panel
local machineRow: ScrollingFrame
local slotGrid: Frame
local invGrid: Frame
local infoLabel: TextLabel
local actionBar: Frame
local selectedUid: string? = nil
local minigame: Frame

local NAME = "Assembly"

local function rarityColor(id: string): Color3
	local r = Items.rarity(id)
	return if r then Color3.fromHex(r.color) else P.CinzaAco
end

local function estimate(profile: Types.Profile): number
	local def = Items.Machines[profile.build.machine]
	if not def then
		return 0
	end
	local s = { potencia = 0, confiabilidade = 0, estilo = 0 }
	for _, part in profile.build.slots do
		local st = Items.partStats(part.type, part.rarity, part.state)
		s.potencia += st.potencia
		s.confiabilidade += st.confiabilidade
		s.estilo += st.estilo
	end
	local w = def.test.weights
	local nota = math.round(
		100
			* (s.potencia * w.potencia + s.confiabilidade * w.confiabilidade + s.estilo * w.estilo)
			/ def.test.target
	)
	if profile.buttons.dinamometro then
		nota += Economy.NOTA_DINAMOMETRO
	end
	if profile.buttons.pista then
		nota += Economy.NOTA_PISTA
	end
	return math.clamp(nota, 0, Economy.NOTA_MAX)
end

local function partCard(parent: Instance, part: Types.Part, selected: boolean, onClick: () -> ())
	local def = Items.Parts[part.type]
	local st = Items.state(part.state)
	local color = rarityColor(part.rarity)
	local b = UI.button(
		parent,
		"",
		UDim2.fromOffset(110, 78),
		if selected then P.AmareloCuidado else Color3.fromRGB(40, 58, 96),
		onClick
	)
	local stroke = UI.stroke(b.button, color, 4, true)
	stroke.Name = "Raridade"
	local n = UI.label(
		b.button,
		if def then def.name else part.type,
		UDim2.fromScale(1, 0.5),
		UI.Fontes.Titulo,
		color
	)
	local s = UI.label(b.button, if st then st.name else "", UDim2.fromScale(1, 0.4))
	s.Position = UDim2.fromScale(0, 0.55)
	if st and not st.buildable then
		s.TextColor3 = P.VermelhoPerigo
	end
	if n then
		n.Position = UDim2.fromScale(0, 0.02)
	end
	return b
end

local function render(state: Types.ClientState)
	if not panel.root.Visible then
		return
	end
	local profile = state.profile
	local build = profile.build
	local def = Items.Machines[build.machine]

	-- máquinas
	UI.clear(machineRow)
	local ids = {}
	for id in Items.Machines do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Items.Machines[a].level < Items.Machines[b].level
	end)
	for i, id in ids do
		local m = Items.Machines[id]
		local locked = profile.level < m.level
		local color = if id == build.machine
			then P.AmareloCuidado
			elseif locked then P.CinzaAco
			else P.AzulMacacao
		local text = if locked
			then `{m.name}\n🔒 Nível {m.level}`
			else `{m.name}\n{Format.cash(m.basePrice)}`
		local b = UI.button(machineRow, text, UDim2.fromOffset(140, 64), color, function()
			if not locked then
				selectedUid = nil
				Net.request("SelectMachine", id)
			end
		end)
		b.frame.LayoutOrder = i
	end

	-- slots
	UI.clear(slotGrid)
	if not def then
		infoLabel.Text = "Escolha uma máquina pra montar"
	else
		local selectedPart: Types.Part? = nil
		for _, part in profile.inventory do
			if part.uid == selectedUid then
				selectedPart = part
			end
		end
		for i, s in Items.slotKeys(def) do
			local installed = build.slots[s.key]
			local partDef = Items.Parts[s.part]
			local compatible = selectedPart ~= nil and selectedPart.type == s.part
			local base = if installed
				then rarityColor(installed.rarity)
				elseif s.required then P.AzulMacacao
				else P.RoxoEspecial
			local color = if compatible then P.VerdeGrana else base
			local label = if installed
				then `{partDef and partDef.name or s.part}\n{(Items.state(installed.state) :: any).name}`
				else `{partDef and partDef.name or s.part}\n{if s.required
					then "obrigatório"
					else "opcional"}`
			local b = UI.button(slotGrid, label, UDim2.fromOffset(110, 70), color, function()
				if selectedUid and compatible then
					Net.request("InstallPart", selectedUid, s.key)
					selectedUid = nil
				elseif installed and not selectedUid and build.nota == 0 then
					Net.request("UninstallPart", s.key)
				end
			end)
			b.frame.LayoutOrder = i
			if not installed then
				b.button.BackgroundTransparency = 0.35
			end
		end
		local missing = 0
		for _, s in Items.slotKeys(def) do
			if s.required and not build.slots[s.key] then
				missing += 1
			end
		end
		if build.nota > 0 then
			infoLabel.Text =
				`<b>{def.name}</b> testada! Nota <font color="#FFC629">{build.nota} {string.rep(
					"★",
					Economy.stars(build.nota)
				)}</font>`
		elseif missing > 0 then
			infoLabel.Text =
				`<b>{def.name}</b> · faltam {missing} peças obrigatórias · teste: {def.test.name}`
		else
			infoLabel.Text =
				`<b>{def.name}</b> pronta! Nota estimada ~{estimate(profile)} · aperte LIGAR`
		end
	end

	-- estoque filtrado pras peças que essa máquina usa
	UI.clear(invGrid)
	local useful: { [string]: boolean } = {}
	if def then
		for _, s in def.slots do
			useful[s.part] = true
		end
	end
	local order = 0
	local list = table.clone(profile.inventory)
	table.sort(list, function(a, b)
		local ra, rb = Items.rarityIndex(a.rarity), Items.rarityIndex(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		return Items.stateIndex(a.state) > Items.stateIndex(b.state)
	end)
	for _, part in list do
		if not def or useful[part.type] then
			order += 1
			local b = partCard(invGrid, part, part.uid == selectedUid, function()
				local st = Items.state(part.state)
				if st and not st.buildable then
					return
				end
				selectedUid = if selectedUid == part.uid then nil else part.uid
				render(State.current :: Types.ClientState)
			end)
			b.frame.LayoutOrder = order
		end
	end
	if order == 0 then
		local l = UI.label(
			invGrid,
			"Sem peças úteis. Desmonte sucata na bancada!",
			UDim2.fromOffset(340, 40)
		)
		l.LayoutOrder = 1
	end

	-- ações
	UI.clear(actionBar)
	UI.list(actionBar, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	if def and build.nota > 0 then
		local price = math.floor(def.basePrice * (0.4 + 0.012 * build.nota) * state.multiplier)
		UI.button(
			actionBar,
			`VENDER {Format.cash(price)}`,
			UDim2.fromOffset(220, 60),
			P.VerdeGrana,
			function()
				Net.request("SellMachine", "build")
			end
		)
		if profile.buttons.vitrine then
			UI.button(
				actionBar,
				"EXPOR NA VITRINE",
				UDim2.fromOffset(220, 60),
				P.AzulMacacao,
				function()
					Net.request("DisplayMachine")
				end
			)
		end
	elseif def then
		local b = UI.button(
			actionBar,
			"LIGAR!",
			UDim2.fromOffset(240, 64),
			P.AmareloCuidado,
			function()
				Assembly.startMinigame()
			end
		)
		if not profile.buttons.painel_partida then
			b.setText("LIGAR (compre o Painel)")
			b.setColor(P.CinzaAco)
		end
	end
end

-- ===== minigame de partida =====
-- Ponteiro vai e volta; toque pra parar. Verde +5, amarelo 0, vermelho −5.

local running = false

function Assembly.startMinigame()
	if running then
		return
	end
	running = true
	minigame.Visible = true
	Net.request("BeginStart")
	local barra = minigame:FindFirstChild("Barra") :: Frame
	local needle = barra:FindFirstChild("Ponteiro") :: Frame
	local t = 0
	local speed = 1.3
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt * speed
		local x = (math.sin(t * math.pi) + 1) / 2
		needle.Position = UDim2.fromScale(x, 0.5)
	end)
	local stop = minigame:FindFirstChild("Parar") :: Frame
	local btn = stop:FindFirstChild("Botao") :: TextButton
	local done: RBXScriptConnection
	done = btn.Activated:Connect(function()
		done:Disconnect()
		conn:Disconnect()
		local x = needle.Position.X.Scale
		local zone = if math.abs(x - 0.5) < 0.1
			then "verde"
			elseif math.abs(x - 0.5) < 0.25 then "amarelo"
			else "vermelho"
		Net.request("StartMachine", zone)
		task.delay(0.4, function()
			minigame.Visible = false
			running = false
		end)
	end)
end

local function buildMinigame()
	minigame = Instance.new("Frame")
	minigame.Name = "Partida"
	minigame.AnchorPoint = Vector2.new(0.5, 0.5)
	minigame.Position = UDim2.fromScale(0.5, 0.55)
	minigame.Size = UDim2.fromOffset(420, 200)
	minigame.BackgroundColor3 = P.AzulNoite
	minigame.Visible = false
	minigame.ZIndex = 10
	UI.corner(minigame)
	UI.stroke(minigame, P.AmareloCuidado, 4, true)
	local title = UI.label(
		minigame,
		"DÊ A PARTIDA NO VERDE!",
		UDim2.new(1, -20, 0, 40),
		UI.Fontes.Botao,
		P.AmareloCuidado
	)
	title.Position = UDim2.fromOffset(10, 8)
	local bar = Instance.new("Frame")
	bar.Name = "Barra"
	bar.Position = UDim2.fromOffset(20, 60)
	bar.Size = UDim2.new(1, -40, 0, 36)
	bar.BackgroundColor3 = P.VermelhoPerigo
	UI.corner(bar, UDim.new(0, 8))
	bar.Parent = minigame
	local yellow = Instance.new("Frame")
	yellow.AnchorPoint = Vector2.new(0.5, 0)
	yellow.Position = UDim2.fromScale(0.5, 0)
	yellow.Size = UDim2.fromScale(0.5, 1)
	yellow.BackgroundColor3 = P.AmareloCuidado
	yellow.BorderSizePixel = 0
	yellow.Parent = bar
	local green = Instance.new("Frame")
	green.AnchorPoint = Vector2.new(0.5, 0)
	green.Position = UDim2.fromScale(0.5, 0)
	green.Size = UDim2.fromScale(0.2, 1)
	green.BackgroundColor3 = P.VerdeGrana
	green.BorderSizePixel = 0
	green.Parent = bar
	local needle = Instance.new("Frame")
	needle.Name = "Ponteiro"
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Size = UDim2.new(0, 8, 1.6, 0)
	needle.BackgroundColor3 = P.BrancoGelo
	needle.ZIndex = 3
	UI.stroke(needle, P.AzulNoite, 2, true)
	needle.Parent = bar
	local stop = UI.button(
		minigame,
		"PARTIDA!",
		UDim2.fromOffset(220, 64),
		P.VerdeGrana,
		function() end
	)
	stop.frame.Name = "Parar"
	stop.frame.AnchorPoint = Vector2.new(0.5, 1)
	stop.frame.Position = UDim2.new(0.5, 0, 1, -12)
	minigame.Parent = UI.screen()
end

-- ===== resultado =====

local function showResult(ok: boolean, data: { [string]: any })
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.3)
	card.Size = UDim2.fromOffset(380, 150)
	card.BackgroundColor3 = if ok then P.AzulNoite else P.VermelhoPerigo
	card.ZIndex = 20
	UI.corner(card)
	UI.stroke(card, if ok then P.AmareloCuidado else P.AzulNoite, 5, true)
	if ok then
		local t = UI.label(
			card,
			`NOTA {data.nota}`,
			UDim2.new(1, 0, 0.45, 0),
			UI.Fontes.Botao,
			P.AmareloCuidado
		)
		t.Position = UDim2.fromScale(0, 0.05)
		UI.label(
			card,
			string.rep("★", data.stars or 1) .. string.rep("☆", 5 - (data.stars or 1)),
			UDim2.new(1, 0, 0.3, 0),
			UI.Fontes.Titulo,
			P.AmareloCuidado
		).Position =
			UDim2.fromScale(0, 0.48)
		UI.label(
			card,
			`{data.test} · vale {Format.cash(data.price or 0)}`,
			UDim2.new(1, -20, 0.2, 0)
		).Position =
			UDim2.new(0, 10, 0.78, 0)
	else
		local t = UI.label(
			card,
			`O {string.upper(data.name or "?")} FALHOU!`,
			UDim2.new(1, -20, 0.45, 0),
			UI.Fontes.Botao,
			P.BrancoGelo
		)
		t.Position = UDim2.new(0, 10, 0.08, 0)
		UI.label(
			card,
			"Fumaça pra todo lado! A peça perdeu 1 estado e voltou pro estoque. Troque ou conserte e tente de novo.",
			UDim2.new(1, -20, 0.42, 0)
		).Position =
			UDim2.new(0, 10, 0.52, 0)
	end
	card.Parent = UI.screen()
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = card
	TweenService:Create(
		scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	if not ok then
		-- pulinho cômico
		TweenService:Create(
			card,
			TweenInfo.new(0.25, Enum.EasingStyle.Bounce),
			{ Position = UDim2.fromScale(0.5, 0.32) }
		):Play()
	end
	task.delay(2.6, function()
		TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 }):Play()
		task.wait(0.25)
		card:Destroy()
	end)
end

-- MachineShow chama isso depois do show de falha (o sucesso tem a nota animada própria)
Assembly.showResult = showResult

function Assembly.open()
	State.panelOpened(NAME)
	panel.root.Visible = true
	UI.pop(panel.root)
	if State.current then
		render(State.current)
	end
end

function Assembly.close()
	panel.root.Visible = false
	selectedUid = nil
	State.panelClosed(NAME)
end

function Assembly.init()
	panel = UI.panel("Montagem", "ELEVADOR DE MONTAGEM", P.AmareloCuidado, Assembly.close)
	panel.body.Size = UDim2.new(1, -24, 1, -158)
	UI.list(panel.body, 10)

	machineRow = Instance.new("ScrollingFrame")
	machineRow.Name = "Maquinas"
	machineRow.Size = UDim2.new(1, 0, 0, 80)
	machineRow.BackgroundTransparency = 1
	machineRow.ScrollingDirection = Enum.ScrollingDirection.X
	machineRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	machineRow.CanvasSize = UDim2.new()
	machineRow.ScrollBarThickness = 6
	machineRow.LayoutOrder = 1
	UI.list(machineRow, 8, true)
	machineRow.Parent = panel.body

	infoLabel = UI.label(panel.body, "", UDim2.new(1, 0, 0, 34))
	infoLabel.LayoutOrder = 2

	slotGrid = Instance.new("Frame")
	slotGrid.Name = "Slots"
	slotGrid.Size = UDim2.new(1, 0, 0, 0)
	slotGrid.AutomaticSize = Enum.AutomaticSize.Y
	slotGrid.BackgroundTransparency = 1
	slotGrid.LayoutOrder = 3
	UI.grid(slotGrid, UDim2.fromOffset(110, 70))
	slotGrid.Parent = panel.body

	local estoque = UI.label(
		panel.body,
		"SUAS PEÇAS (toque numa e depois no slot verde)",
		UDim2.new(1, 0, 0, 26),
		UI.Fontes.Titulo,
		P.AmareloCuidado
	)
	estoque.LayoutOrder = 4

	invGrid = Instance.new("Frame")
	invGrid.Name = "Estoque"
	invGrid.Size = UDim2.new(1, 0, 0, 0)
	invGrid.AutomaticSize = Enum.AutomaticSize.Y
	invGrid.BackgroundTransparency = 1
	invGrid.LayoutOrder = 5
	UI.grid(invGrid, UDim2.fromOffset(110, 78))
	invGrid.Parent = panel.body

	actionBar = Instance.new("Frame")
	actionBar.Name = "Acoes"
	actionBar.AnchorPoint = Vector2.new(0.5, 1)
	actionBar.Position = UDim2.new(0.5, 0, 1, -10)
	actionBar.Size = UDim2.new(1, -20, 0, 70)
	actionBar.BackgroundTransparency = 1
	actionBar.Parent = panel.root

	buildMinigame()
	State.registerPanel(NAME, Assembly.close)
end

function Assembly.start()
	State.Changed:Connect(render)
	-- testOk/testFail: quem mostra é o MachineShow (anima a máquina e depois reabre este painel)
end

return Assembly
