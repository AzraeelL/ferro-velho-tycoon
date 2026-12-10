--!strict
-- HUD: grana (topo-centro), nível + XP (topo-esquerda), coluna de botões (direita),
-- indicador do que está carregando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))

local P = UI.P

local Hud = {}

local cashLabel: TextLabel
local cashPill: Frame
local levelLabel: TextLabel
local xpFill: Frame
local carryLabel: TextLabel
local missionBadge: TextLabel
local dailyBadge: TextLabel
local shownCash = 0
local cashValue: NumberValue

-- painéis registram aqui pra serem abertos pelos botões
Hud.openers = {} :: { [string]: () -> () }

local function badge(parent: Instance): TextLabel
	local b = Instance.new("TextLabel")
	b.Name = "Badge"
	b.Size = UDim2.fromOffset(24, 24)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -4, 0, 4)
	b.BackgroundColor3 = P.VermelhoPerigo
	b.TextColor3 = P.BrancoGelo
	b.Font = UI.Fontes.Titulo
	b.TextScaled = true
	b.Visible = false
	b.ZIndex = 5
	UI.corner(b, UDim.new(1, 0))
	b.Parent = parent
	return b
end

local function render(state: Types.ClientState)
	local profile = state.profile
	-- contador rola até o valor novo
	if math.abs(profile.cash - shownCash) > 0 then
		TweenService:Create(
			cashValue,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Value = profile.cash }
		):Play()
		if profile.cash > shownCash then
			local scale = cashPill:FindFirstChildOfClass("UIScale") :: UIScale
			scale.Scale = 1.12
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 })
				:Play()
		end
		shownCash = profile.cash
	end
	levelLabel.Text = tostring(profile.level)
	local need = Economy.xpToNext(profile.level)
	TweenService:Create(
		xpFill,
		TweenInfo.new(0.3),
		{ Size = UDim2.fromScale(math.clamp(profile.xp / need, 0, 1), 1) }
	):Play()

	if #state.carrying > 0 then
		carryLabel.Visible = true
		carryLabel.Text = `Carregando {#state.carrying}/{state.carryMax}`
	else
		carryLabel.Visible = false
	end

	local ready = 0
	for _, m in profile.missions.list do
		if not m.claimed and m.progress >= m.target then
			ready += 1
		end
	end
	missionBadge.Visible = ready > 0
	missionBadge.Text = tostring(ready)
	local today = Economy.dayNumber(os.time())
	dailyBadge.Visible = profile.daily.lastDay ~= today
	dailyBadge.Text = "!"
end

function Hud.init()
	local screen = UI.screen()

	-- grana
	cashPill = Instance.new("Frame")
	cashPill.Name = "Grana"
	cashPill.AnchorPoint = Vector2.new(0.5, 0)
	cashPill.Position = UDim2.new(0.5, 0, 0, 8)
	cashPill.Size = UDim2.fromOffset(240, 54)
	cashPill.BackgroundColor3 = P.AzulNoite
	UI.corner(cashPill, UDim.new(1, 0))
	UI.stroke(cashPill, P.VerdeEscuro, 3, true)
	Instance.new("UIScale").Parent = cashPill
	local coin = Instance.new("TextLabel")
	coin.Size = UDim2.fromOffset(42, 42)
	coin.Position = UDim2.fromOffset(6, 6)
	coin.BackgroundColor3 = P.AmareloCuidado
	coin.Text = "$"
	coin.Font = UI.Fontes.Titulo
	coin.TextScaled = true
	coin.TextColor3 = P.AzulNoite
	UI.corner(coin, UDim.new(1, 0))
	coin.Parent = cashPill
	cashLabel = UI.label(cashPill, "R$ 0", UDim2.new(1, -60, 1, -8), UI.Fontes.Titulo, P.VerdeGrana)
	cashLabel.Position = UDim2.fromOffset(54, 4)
	cashPill.Parent = screen
	cashValue = Instance.new("NumberValue")
	cashValue.Changed:Connect(function(v)
		cashLabel.Text = Format.cash(v)
	end)

	-- nível
	local lvl = Instance.new("Frame")
	lvl.Name = "Nivel"
	lvl.Position = UDim2.fromOffset(12, 60)
	lvl.Size = UDim2.fromOffset(190, 56)
	lvl.BackgroundTransparency = 1
	local circle = Instance.new("Frame")
	circle.Size = UDim2.fromOffset(56, 56)
	circle.BackgroundColor3 = P.AmareloCuidado
	UI.corner(circle, UDim.new(1, 0))
	UI.stroke(circle, P.AzulNoite, 3, true)
	circle.Parent = lvl
	levelLabel = UI.label(circle, "1", UDim2.fromScale(0.8, 0.8), UI.Fontes.Titulo, P.AzulNoite)
	levelLabel.Position = UDim2.fromScale(0.1, 0.1)
	levelLabel.TextColor3 = P.AzulNoite
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(62, 20)
	bar.Size = UDim2.fromOffset(120, 16)
	bar.BackgroundColor3 = P.AzulNoite
	UI.corner(bar, UDim.new(1, 0))
	bar.Parent = lvl
	xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = P.AmareloCuidado
	UI.corner(xpFill, UDim.new(1, 0))
	xpFill.Parent = bar
	lvl.Parent = screen

	-- coluna direita
	local col = Instance.new("Frame")
	col.Name = "Coluna"
	col.AnchorPoint = Vector2.new(1, 0.5)
	col.Position = UDim2.new(1, -10, 0.45, 0)
	col.Size = UDim2.fromOffset(84, 280)
	col.BackgroundTransparency = 1
	UI.list(col, 10)
	col.Parent = screen
	local function sideButton(text: string, color: Color3, key: string, order: number): Frame
		local b = UI.button(col, text, UDim2.fromOffset(84, 64), color, function()
			local open = Hud.openers[key]
			if open then
				open()
			end
		end)
		b.frame.LayoutOrder = order
		return b.frame
	end
	sideButton("ESTOQUE", P.AzulMacacao, "Inventory", 1)
	local mis = sideButton("MISSÕES", P.RoxoEspecial, "Missions", 2)
	missionBadge = badge(mis)
	local dia = sideButton("DIÁRIO", P.AmareloCuidado, "Daily", 3)
	dailyBadge = badge(dia)
	sideButton("ROUPAS", P.LaranjaFerrugem, "Shop", 4)

	-- carregando
	carryLabel = UI.label(screen, "", UDim2.fromOffset(260, 34), UI.Fontes.Titulo, P.AmareloCuidado)
	carryLabel.AnchorPoint = Vector2.new(0.5, 1)
	carryLabel.Position = UDim2.new(0.5, 0, 1, -110)
	carryLabel.Visible = false
end

function Hud.start()
	State.observe(render)
end

return Hud
