--!strict
-- Painéis menores: Estoque, Conserto, Vitrine, Missões, Diário e Brechó do Zé (roupas + Reciclagem).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local Hud = require(script.Parent:WaitForChild("Hud"))

local P = UI.P

local Panels = {}

type Entry = { panel: UI.Panel, render: (Types.ClientState) -> () }
local entries: { [string]: Entry } = {}

local function rarityColor(id: string): Color3
	local r = Items.rarity(id)
	return if r then Color3.fromHex(r.color) else P.CinzaAco
end

local function sortedInventory(profile: Types.Profile): { Types.Part }
	local list = table.clone(profile.inventory)
	table.sort(list, function(a, b)
		if a.type ~= b.type then
			return a.type < b.type
		end
		local ra, rb = Items.rarityIndex(a.rarity), Items.rarityIndex(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		return Items.stateIndex(a.state) > Items.stateIndex(b.state)
	end)
	return list
end

local function partRow(
	parent: Instance,
	part: Types.Part,
	order: number,
	actionText: string?,
	actionColor: Color3?,
	onAction: (() -> ())?
)
	local def = Items.Parts[part.type]
	local st = Items.state(part.state)
	local r = Items.rarity(part.rarity)
	local row = UI.card(parent)
	row.Size = UDim2.new(1, -10, 0, 62)
	row.LayoutOrder = order
	UI.stroke(row, rarityColor(part.rarity), 3, true)
	local name = UI.label(
		row,
		if def then def.name else part.type,
		UDim2.new(0.45, 0, 0.55, 0),
		UI.Fontes.Titulo,
		rarityColor(part.rarity)
	)
	name.Position = UDim2.fromOffset(12, 2)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local stats = Items.partStats(part.type, part.rarity, part.state)
	local sub = UI.label(
		row,
		`{if r then r.name else ""} · {if st then st.name else ""} · ⚡{stats.potencia} 🛡{stats.confiabilidade} ✨{stats.estilo}`,
		UDim2.new(0.6, 0, 0.4, 0)
	)
	sub.Position = UDim2.new(0, 12, 0.55, 0)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	if actionText and onAction then
		local b = UI.button(
			row,
			actionText,
			UDim2.new(0.34, 0, 0, 50),
			actionColor or P.VerdeGrana,
			onAction
		)
		b.frame.AnchorPoint = Vector2.new(1, 0.5)
		b.frame.Position = UDim2.new(1, -8, 0.5, 0)
	end
	return row
end

local function register(
	name: string,
	title: string,
	accent: Color3,
	render: (Types.ClientState) -> ()
)
	local entry: Entry
	local function close()
		entry.panel.root.Visible = false
		State.panelClosed(name)
	end
	entry = { panel = UI.panel(name, title, accent, close), render = render }
	UI.list(entry.panel.body, 8)
	entries[name] = entry
	State.registerPanel(name, close)
	local function open()
		if entry.panel.root.Visible then
			close()
			return
		end
		State.panelOpened(name)
		entry.panel.root.Visible = true
		UI.pop(entry.panel.root)
		if State.current then
			render(State.current)
		end
	end
	Hud.openers[name] = open
	return open
end

-- ===== Estoque =====
local function renderInventory(state: Types.ClientState)
	local body = entries.Inventory.panel.body
	UI.clear(body)
	entries.Inventory.panel.title.Text = `ESTOQUE ({#state.profile.inventory}/{state.inventoryMax})`
	local list = sortedInventory(state.profile)
	if #list == 0 then
		UI.label(
			body,
			"Vazio! Desmonte sucata na bancada pra conseguir peças.",
			UDim2.new(1, 0, 0, 40)
		).LayoutOrder =
			1
	end
	for i, part in list do
		local value = math.max(
			1,
			math.floor(Items.partValue(part.type, part.rarity, part.state) * 0.6 * state.multiplier)
		)
		partRow(body, part, i, `VENDER {Format.cash(value)}`, P.VerdeGrana, function()
			Net.request("SellPart", part.uid)
		end)
	end
end

-- ===== Conserto =====
local repairing: { [string]: number } = {}
local function renderRepair(state: Types.ClientState)
	local body = entries.Repair.panel.body
	UI.clear(body)
	local profile = state.profile
	local tip = UI.label(
		body,
		"Cada etapa sobe a peça 1 estado: Quebrada → Enferrujada → Usada → Boa → Nova",
		UDim2.new(1, 0, 0, 30)
	)
	tip.LayoutOrder = 0
	local order = 0
	for _, part in sortedInventory(profile) do
		local rep = Items.repairFrom(part.state)
		if rep then
			order += 1
			local cost = math.max(
				1,
				math.floor(Items.partValue(part.type, part.rarity, "boa") * rep.costPct)
			)
			local needs: string? = nil
			if rep.id == "soldar" and not profile.buttons.ferro_solda then
				needs = "Precisa do Ferro de Solda"
			elseif rep.id == "retificar" and not profile.buttons.retifica then
				needs = "Precisa da Retífica"
			elseif rep.id == "retificar" and profile.level < (rep.level or 0) then
				needs = `Nível {rep.level}`
			end
			local until_ = repairing[part.uid]
			local busy = until_ ~= nil and until_ > os.clock()
			local text = if busy
				then "TRABALHANDO..."
				elseif needs then needs
				else `{string.upper(rep.name)} {Format.cash(cost)}`
			local color = if needs or busy then P.CinzaAco else P.VerdeGrana
			partRow(body, part, order, text, color, function()
				if needs or busy then
					return
				end
				Net.request("RepairPart", part.uid)
			end)
		end
	end
	if order == 0 then
		UI.label(body, "Nenhuma peça pra consertar agora.", UDim2.new(1, 0, 0, 40)).LayoutOrder = 1
	end
end

-- ===== Vitrine =====
local function renderShowcase(state: Types.ClientState)
	local body = entries.Showcase.panel.body
	UI.clear(body)
	local profile = state.profile
	local max = if profile.buttons.vitrine_grande
		then Economy.VITRINE_GRANDE_SLOTS
		else Economy.VITRINE_SLOTS
	UI.label(
		body,
		`Máquinas expostas rendem grana no caixa sem parar ({#profile.vitrine}/{max}). Vender daqui paga +25%.`,
		UDim2.new(1, 0, 0, 40)
	).LayoutOrder =
		0
	for i, d in profile.vitrine do
		local def = Items.Machines[d.machine]
		local row = UI.card(body)
		row.Size = UDim2.new(1, -10, 0, 64)
		row.LayoutOrder = i
		local perSec = if def then def.basePrice * d.nota / 10000 * state.multiplier else 0
		local l = UI.label(
			row,
			`{if def then def.name else "?"} {string.rep("★", Economy.stars(d.nota))}  ·  {Format.cash(
				perSec * 60
			)}/min`,
			UDim2.new(0.6, 0, 1, -10),
			UI.Fontes.Titulo
		)
		l.Position = UDim2.fromOffset(12, 5)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local price = if def
			then math.floor(
				def.basePrice
					* (0.4 + 0.012 * d.nota)
					* Economy.VITRINE_SELL_MULT
					* state.multiplier
			)
			else 0
		local b = UI.button(
			row,
			`VENDER {Format.cash(price)}`,
			UDim2.new(0.36, 0, 0, 50),
			P.VerdeGrana,
			function()
				Net.request("SellMachine", i)
			end
		)
		b.frame.AnchorPoint = Vector2.new(1, 0.5)
		b.frame.Position = UDim2.new(1, -8, 0.5, 0)
	end
end

-- ===== Missões =====
local function missionLabel(m: Types.Mission): string
	for _, def in Economy.MissionPool do
		if def.kind == m.kind then
			return string.format(def.label, m.target)
		end
	end
	return m.kind
end

local function renderMissions(state: Types.ClientState)
	local body = entries.Missions.panel.body
	UI.clear(body)
	UI.label(body, "Missões novas todo dia à meia-noite", UDim2.new(1, 0, 0, 28)).LayoutOrder = 0
	for i, m in state.profile.missions.list do
		local row = UI.card(body)
		row.Size = UDim2.new(1, -10, 0, 80)
		row.LayoutOrder = i
		local l = UI.label(row, missionLabel(m), UDim2.new(0.6, 0, 0.45, 0), UI.Fontes.Titulo)
		l.Position = UDim2.fromOffset(12, 6)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local bar = Instance.new("Frame")
		bar.Position = UDim2.new(0, 12, 0.62, 0)
		bar.Size = UDim2.new(0.58, 0, 0, 16)
		bar.BackgroundColor3 = P.AzulNoite
		UI.corner(bar, UDim.new(1, 0))
		bar.Parent = row
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(math.clamp(m.progress / m.target, 0, 1), 1)
		fill.BackgroundColor3 = P.RoxoEspecial
		UI.corner(fill, UDim.new(1, 0))
		fill.Parent = bar
		local done = m.progress >= m.target
		local text = if m.claimed
			then "PEGO ✔"
			elseif done then `PEGAR {Format.cash(m.reward)}`
			else `{Format.short(m.progress)}/{Format.short(m.target)}`
		local b = UI.button(
			row,
			text,
			UDim2.new(0.34, 0, 0, 56),
			if done and not m.claimed then P.VerdeGrana else P.CinzaAco,
			function()
				if done and not m.claimed then
					Net.request("ClaimQuest", i)
				end
			end
		)
		b.frame.AnchorPoint = Vector2.new(1, 0.5)
		b.frame.Position = UDim2.new(1, -8, 0.5, 0)
	end
end

-- ===== Diário =====
local function renderDaily(state: Types.ClientState)
	local body = entries.Daily.panel.body
	UI.clear(body)
	local profile = state.profile
	local today = Economy.dayNumber(os.time())
	local claimed = profile.daily.lastDay == today
	local nextDay = if profile.daily.lastDay == today - 1 or claimed
		then (profile.daily.streak % #Economy.Daily) + 1
		else 1
	if claimed then
		nextDay = profile.daily.streak
	end
	UI.label(
		body,
		"Entre todo dia pra subir a sequência. No 7º dia: Capacete Dourado!",
		UDim2.new(1, 0, 0, 30)
	).LayoutOrder =
		0
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 110)
	row.BackgroundTransparency = 1
	row.LayoutOrder = 1
	UI.grid(row, UDim2.fromOffset(84, 100))
	row.Parent = body
	for d, reward in Economy.Daily do
		local isNext = d == nextDay
		local got = (claimed and d <= profile.daily.streak) or (not claimed and d < nextDay)
		local card = UI.card(
			row,
			if isNext and not claimed
				then P.AmareloCuidado
				elseif got then P.VerdeEscuro
				else Color3.fromRGB(40, 58, 96)
		)
		card.LayoutOrder = d
		UI.label(card, `DIA {d}`, UDim2.new(1, 0, 0.35, 0), UI.Fontes.Titulo)
		local cash = math.floor(reward.cash * (1 + profile.level / 5))
		local l = UI.label(
			card,
			if reward.cosmetic then "🪖 + " .. Format.cash(cash) else Format.cash(cash),
			UDim2.new(1, -6, 0.5, 0)
		)
		l.Position = UDim2.new(0, 3, 0.42, 0)
	end
	local b = UI.button(
		body,
		if claimed then "VOLTE AMANHÃ!" else "PEGAR PRÊMIO DE HOJE",
		UDim2.new(1, -10, 0, 64),
		if claimed then P.CinzaAco else P.VerdeGrana,
		function()
			if not claimed then
				Net.request("ClaimDaily")
			end
		end
	)
	b.frame.LayoutOrder = 2
end

-- ===== Brechó do Zé =====
local function renderShop(state: Types.ClientState)
	local body = entries.Shop.panel.body
	UI.clear(body)
	local profile = state.profile
	local order = 0
	for _, slot in { "macacao", "cabeca" } do
		order += 1
		UI.label(
			body,
			if slot == "macacao" then "MACACÕES" else "CABEÇA",
			UDim2.new(1, 0, 0, 28),
			UI.Fontes.Titulo,
			P.AmareloCuidado
		).LayoutOrder =
			order
		-- botão de tirar
		order += 1
		local equipped = profile.cosmetics.equipped[slot]
		if equipped then
			local tirar = UI.button(body, "TIRAR", UDim2.new(1, -10, 0, 48), P.CinzaAco, function()
				Net.request("EquipCosmetic", slot, "")
			end)
			tirar.frame.LayoutOrder = order
		end
		for _, c in Economy.Cosmetics do
			if c.slot == slot then
				order += 1
				local owned = profile.cosmetics.owned[c.id]
				local isEq = equipped == c.id
				local row = UI.card(body)
				row.Size = UDim2.new(1, -10, 0, 60)
				row.LayoutOrder = order
				local swatch = Instance.new("Frame")
				swatch.Size = UDim2.fromOffset(40, 40)
				swatch.Position = UDim2.fromOffset(10, 10)
				swatch.BackgroundColor3 = c.color
				UI.corner(swatch, UDim.new(1, 0))
				UI.stroke(swatch, P.BrancoGelo, 2, true)
				swatch.Parent = row
				local l = UI.label(row, c.name, UDim2.new(0.5, 0, 0.6, 0), UI.Fontes.Titulo)
				l.Position = UDim2.new(0, 60, 0.2, 0)
				l.TextXAlignment = Enum.TextXAlignment.Left
				local text: string
				local color: Color3
				local action: () -> ()
				if isEq then
					text, color, action = "USANDO", P.CinzaAco, function() end
				elseif owned then
					text, color, action =
						"VESTIR", P.AzulMacacao, function()
							Net.request("EquipCosmetic", slot, c.id)
						end
				elseif c.price then
					text, color =
						Format.cash(c.price),
						if profile.cash >= c.price then P.VerdeGrana else P.CinzaAco
					action = function()
						Net.request("BuyCosmetic", c.id)
					end
				elseif c.rebirth and profile.rebirths >= c.rebirth then
					text, color, action =
						"PEGAR", P.VerdeGrana, function()
							Net.request("BuyCosmetic", c.id)
						end
				else
					text, color, action = c.unlock or "🔒", P.CinzaAco, function() end
				end
				local b = UI.button(row, text, UDim2.new(0.34, 0, 0, 48), color, action)
				b.frame.AnchorPoint = Vector2.new(1, 0.5)
				b.frame.Position = UDim2.new(1, -8, 0.5, 0)
			end
		end
	end
	-- Reciclagem Total
	order += 1
	UI.label(body, "RECICLAGEM TOTAL", UDim2.new(1, 0, 0, 30), UI.Fontes.Titulo, P.RoxoEspecial).LayoutOrder =
		order
	order += 1
	local n = profile.rebirths + 1
	local cost = Economy.rebirthCost(n)
	local ready = Economy.nextButton(profile.buttons) == nil
	local info = UI.label(
		body,
		`Zera grana, botões e estoque. Mantém nível e roupas. Grana x{Economy.rebirthMult(n)} pra sempre + Macacão Dourado.`,
		UDim2.new(1, 0, 0, 44)
	)
	info.LayoutOrder = order
	order += 1
	local text = if ready
		then `RECICLAR ({Format.cash(cost)})`
		else "Compre todos os botões primeiro"
	local b = UI.button(
		body,
		text,
		UDim2.new(1, -10, 0, 60),
		if ready and profile.cash >= cost then P.RoxoEspecial else P.CinzaAco,
		function()
			if ready then
				Net.request("Rebirth")
			end
		end
	)
	b.frame.LayoutOrder = order
end

function Panels.init()
	register("Inventory", "ESTOQUE", P.AzulMacacao, renderInventory)
	register("Repair", "BANCADA DE CONSERTO", P.VerdeEscuro, renderRepair)
	register("Showcase", "VITRINE", P.AzulMacacao, renderShowcase)
	register("Missions", "MISSÕES DO DIA", P.RoxoEspecial, renderMissions)
	register("Daily", "PRÊMIO DIÁRIO", P.AmareloCuidado, renderDaily)
	register("Shop", "BRECHÓ DO ZÉ", P.LaranjaFerrugem, renderShop)
end

function Panels.start()
	State.Changed:Connect(function(state)
		for _, e in entries do
			if e.panel.root.Visible then
				e.render(state)
			end
		end
	end)
	State.Feedback:Connect(function(kind, data)
		if kind == "toast" and data.repairUid and data.duration then
			repairing[data.repairUid] = os.clock() + data.duration
			task.delay(data.duration + 0.1, function()
				repairing[data.repairUid] = nil
			end)
		elseif kind == "daily" then
			local text = `DIA {data.day}! +{Format.cash(data.amount or 0)}`
			if data.cosmetic then
				text ..= " + CAPACETE DOURADO"
			end
			local banner = UI.label(
				UI.screen(),
				text,
				UDim2.fromOffset(520, 70),
				UI.Fontes.Botao,
				P.AmareloCuidado
			)
			banner.AnchorPoint = Vector2.new(0.5, 0.5)
			banner.Position = UDim2.fromScale(0.5, 0.25)
			UI.pop(banner)
			task.delay(2.5, function()
				TweenService:Create(banner, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				task.wait(0.35)
				banner:Destroy()
			end)
		end
	end)
end

return Panels
