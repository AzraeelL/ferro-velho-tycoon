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
	t.Position = UDim2.fromScale(0.5, 0.42)
	if label then
		t.Text = `{label}  +{Format.cash(amount)}`
		t.Size = UDim2.fromOffset(380, 50)
	end
	UI.pop(t)
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(0.5, 0, 0, 30),
		TextTransparency = 0.6,
	}):Play()
	task.delay(0.95, function()
		t:Destroy()
	end)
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
	TweenService:Create(
		band,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.35) }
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
	UI.pop(card)
	task.delay(2.2, function()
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
