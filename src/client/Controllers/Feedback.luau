--!strict
-- "Juice": avisos, +grana, NÍVEL X!, peça encontrada, anúncios do servidor.
-- Tudo cosmético: o servidor já confirmou antes de chegar aqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))

local P = UI.P

local Feedback = {}

local toastHolder: Frame
local partHolder: Frame

local function hexColor(hex: string): Color3
	return Color3.fromHex(hex)
end

function Feedback.toast(text: string, color: Color3?, duration: number?)
	local card = UI.card(toastHolder, color or P.AzulNoite)
	card.Size = UDim2.new(1, 0, 0, 44)
	UI.stroke(card, P.AzulNoite, 3, true)
	local l = UI.label(card, text, UDim2.new(1, -16, 1, -8))
	l.Position = UDim2.fromOffset(8, 4)
	UI.pop(card)
	task.delay(duration or 2.6, function()
		TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(l, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		task.wait(0.3)
		card:Destroy()
	end)
end

local function floatingCash(amount: number, label: string?)
	local t = UI.label(
		UI.screen(),
		`+{Format.cash(amount)}`,
		UDim2.fromOffset(260, 50),
		UI.Fontes.Titulo,
		P.VerdeGrana
	)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.06, 0.42)
	t.Rotation = math.random(-6, 6)
	t.ZIndex = 20
	if label then
		t.Text = `{label}  +{Format.cash(amount)}`
		t.Size = UDim2.fromOffset(380, 50)
	end
	-- estoura grande e assenta (quanto mais grana, maior o "soco")
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = t
	local punch = if amount >= 10000 then 1.45 elseif amount >= 1000 then 1.3 else 1.15
	TweenService:Create(
		scale,
		TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = punch }
	):Play()
	task.delay(0.18, function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
	TweenService
		:Create(
			t,
			TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35),
			{
				Position = UDim2.new(0.5, 0, 0, 30),
				TextTransparency = 0.6,
				Rotation = 0,
			}
		)
		:Play()
	task.delay(1.3, function()
		t:Destroy()
	end)
end

-- flash branco leve na tela (Transparency 0.7 → 1)
local function flash(color: Color3?)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color or P.BrancoGelo
	f.BackgroundTransparency = 0.7
	f.BorderSizePixel = 0
	f.ZIndex = 40
	f.Parent = UI.screen()
	TweenService:Create(f, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, function()
		f:Destroy()
	end)
end

-- confete de tela (UI): poucos pedaços, caem e somem
local CONFETE = { P.AmareloCuidado, P.VerdeGrana, P.AzulMacacao, P.RoxoEspecial, P.LaranjaFerrugem }
local function screenConfetti(n: number)
	local count = if UI.isMobile() then math.floor(n / 2) else n
	for i = 1, count do
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		c.BackgroundColor3 = CONFETE[(i % #CONFETE) + 1]
		c.BorderSizePixel = 0
		c.Rotation = math.random(0, 360)
		c.ZIndex = 41
		local x = math.random()
		c.Position = UDim2.new(x, 0, 0, -20)
		c.Parent = UI.screen()
		local dur = 1.2 + math.random() * 0.8
		TweenService
			:Create(c, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(x + (math.random() - 0.5) * 0.2, 0, 1, 20),
				Rotation = c.Rotation + math.random(-540, 540),
				BackgroundTransparency = 0.4,
			})
			:Play()
		task.delay(dur + 0.05, function()
			c:Destroy()
		end)
	end
end

local function levelBanner(text: string)
	local band = Instance.new("Frame")
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(-0.6, 0.35)
	band.Size = UDim2.new(1.2, 0, 0, 90)
	band.BackgroundColor3 = P.AmareloCuidado
	band.Rotation = -3
	band.BorderSizePixel = 0
	UI.stroke(band, P.AzulNoite, 4, true)
	local l = UI.label(band, text, UDim2.fromScale(1, 0.9), UI.Fontes.Botao, P.BrancoGelo)
	l.Position = UDim2.fromScale(0, 0.05)
	band.Parent = UI.screen()
	-- brilho atravessando a faixa
	local shine = Instance.new("UIGradient")
	shine.Color = ColorSequence.new(P.BrancoGelo)
	shine.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(0.55, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shine.Offset = Vector2.new(-1, 0)
	shine.Rotation = 20
	local shineFrame = Instance.new("Frame")
	shineFrame.Size = UDim2.fromScale(1, 1)
	shineFrame.BackgroundColor3 = P.BrancoGelo
	shineFrame.BackgroundTransparency = 0
	shineFrame.BorderSizePixel = 0
	shineFrame.ZIndex = 2
	shine.Parent = shineFrame
	shineFrame.Parent = band
	l.ZIndex = 3
	flash()
	screenConfetti(28)
	TweenService:Create(
		band,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.35) }
	):Play()
	TweenService:Create(
		shine,
		TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.3),
		{ Offset = Vector2.new(1, 0) }
	):Play()
	task.delay(1.5, function()
		TweenService:Create(
			band,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(1.6, 0.35) }
		):Play()
		task.wait(0.3)
		band:Destroy()
	end)
end

local function partCard(part: { [string]: any })
	local def = Items.Parts[part.type]
	local rarity = Items.rarity(part.rarity)
	local state = Items.state(part.state)
	local color = if rarity then hexColor(rarity.color) else P.CinzaAco
	local card = UI.card(partHolder, P.AzulNoite)
	card.Size = UDim2.new(1, 0, 0, 64)
	UI.stroke(card, color, 4, true)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 10, 1, 0)
	stripe.BackgroundColor3 = color
	stripe.BorderSizePixel = 0
	stripe.Parent = card
	local name = UI.label(
		card,
		if def then def.name else part.type,
		UDim2.new(1, -24, 0.55, 0),
		UI.Fontes.Titulo,
		color
	)
	name.Position = UDim2.fromOffset(18, 2)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local sub = UI.label(
		card,
		`{if rarity then rarity.name else ""} · {if state then state.name else ""}`,
		UDim2.new(1, -24, 0.4, 0)
	)
	sub.Position = UDim2.new(0, 18, 0.55, 0)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	-- entra com "pop"; raras+ ganham brilho correndo e borda pulsando; lendária+ pisca a tela
	local tier = 1
	for i, r in Items.Rarities do
		if r.id == part.rarity then
			tier = i
		end
	end
	local scale = Instance.new("UIScale")
	scale.Scale = if tier >= 5 then 0.6 else 0.85
	scale.Parent = card
	TweenService:Create(
		scale,
		TweenInfo.new(
			if tier >= 5 then 0.45 else 0.25,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		),
		{ Scale = 1 }
	):Play()
	if tier >= 3 then
		local shineFrame = Instance.new("Frame")
		shineFrame.Size = UDim2.fromScale(1, 1)
		shineFrame.BackgroundColor3 = P.BrancoGelo
		shineFrame.BorderSizePixel = 0
		shineFrame.ZIndex = 2
		UI.corner(shineFrame, UDim.new(0, 10))
		local glow = Instance.new("UIGradient")
		glow.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		glow.Rotation = 15
		glow.Offset = Vector2.new(-1, 0)
		glow.Parent = shineFrame
		shineFrame.Parent = card
		TweenService:Create(
			glow,
			TweenInfo.new(
				0.8,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.InOut,
				if tier >= 5 then 2 else 0
			),
			{ Offset = Vector2.new(1, 0) }
		):Play()
		local border = card:FindFirstChildOfClass("UIStroke")
		if border then
			TweenService:Create(
				border,
				TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
				{ Thickness = 7 }
			):Play()
		end
	end
	if tier >= 5 then
		flash(color)
	end
	task.delay(if tier >= 5 then 3.2 else 2.2, function()
		card:Destroy()
	end)
end

function Feedback.init()
	local screen = UI.screen()
	toastHolder = Instance.new("Frame")
	toastHolder.Name = "Avisos"
	toastHolder.AnchorPoint = Vector2.new(0.5, 0)
	toastHolder.Position = UDim2.new(0.5, 0, 0, 70)
	toastHolder.Size = UDim2.fromOffset(420, 200)
	toastHolder.BackgroundTransparency = 1
	UI.list(toastHolder, 6)
	toastHolder.Parent = screen

	partHolder = Instance.new("Frame")
	partHolder.Name = "Pecas"
	partHolder.AnchorPoint = Vector2.new(0, 1)
	partHolder.Position = UDim2.new(0, 12, 1, -120)
	partHolder.Size = UDim2.fromOffset(240, 220)
	partHolder.BackgroundTransparency = 1
	local l = UI.list(partHolder, 6)
	l.VerticalAlignment = Enum.VerticalAlignment.Bottom
	partHolder.Parent = screen
end

function Feedback.start()
	State.Feedback:Connect(function(kind, data)
		if kind == "toast" then
			Feedback.toast(data.text or "", if data.good then P.VerdeEscuro else nil, data.duration)
		elseif kind == "error" then
			Feedback.toast(data.text or "", P.VermelhoPerigo)
		elseif kind == "cash" or kind == "sold" then
			floatingCash(data.amount or 0, data.text)
		elseif kind == "levelup" then
			levelBanner(data.text or `NÍVEL {data.level}!`)
		elseif kind == "partFound" and data.part then
			partCard(data.part)
		elseif kind == "bought" then
			Feedback.toast(`{data.name} construído!`, P.VerdeEscuro)
		elseif kind == "broadcast" then
			Feedback.toast(`⭐ {data.text}`, P.RoxoEspecial, 4)
		end
	end)
end

return Feedback
