--!strict
-- Guia: feixe de luz + dica curta apontando o próximo passo (tutorial sem textão),
-- e botão do tycoon verde/cinza conforme dá pra comprar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Config"):WaitForChild("Items"))
local Types = require(Shared:WaitForChild("Types"))

local Util = script.Parent.Parent:WaitForChild("Util")
local UI = require(Util:WaitForChild("UI"))
local State = require(Util:WaitForChild("State"))

local P = UI.P

local Guide = {}

local me = Players.LocalPlayer :: Player
local hint: TextLabel
local beam: Beam
local att0: Attachment
local att1: Attachment

local function myPlot(state: Types.ClientState): Model?
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(`Plot_{state.plot}`)
	if plot and plot:IsA("Model") then
		return plot
	end
	return nil
end

local function find(plot: Model, path: { string }): BasePart?
	local node: Instance? = plot
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("BasePart") then
		return node
	end
	return nil
end

local function nextButtonPad(plot: Model): BasePart?
	local botoes = plot:FindFirstChild("Botoes")
	local m = botoes and botoes:FindFirstChildOfClass("Model")
	local pad = m and m:FindFirstChild("Pad")
	if pad and pad:IsA("BasePart") then
		return pad
	end
	return nil
end

local function hasRolimaParts(profile: Types.Profile): boolean
	local rodas, carcaca = 0, 0
	for _, p in profile.inventory do
		if p.type == "roda" then
			rodas += 1
		elseif p.type == "carcaca" then
			carcaca += 1
		end
	end
	for _, p in profile.build.slots do
		if p.type == "roda" then
			rodas += 1
		elseif p.type == "carcaca" then
			carcaca += 1
		end
	end
	return rodas >= 4 and carcaca >= 1
end

-- Decide o próximo passo: (texto, alvo)
local function step(state: Types.ClientState, plot: Model): (string?, BasePart?)
	local profile = state.profile
	local b = profile.buttons
	local pad = nextButtonPad(plot)
	local nextDef = Economy.nextButton(b)
	local early = profile.stats.sold == 0

	if early then
		if not b.bancada_desmanche then
			return "Pise no botão verde pra comprar a Bancada", pad
		end
		if state.bench then
			return "Segure pra desparafusar as peças!",
				find(plot, { "Estacoes", "BancadaDesmanche", "Slot" })
		end
		if #state.carrying > 0 then
			return "Leve a sucata até a bancada",
				find(plot, { "Estacoes", "BancadaDesmanche", "Slot" })
		end
		if not hasRolimaParts(profile) then
			return "Pegue sucata na pilha", find(plot, { "Fixo", "EntregaSucata", "Monte" })
		end
		if not b.elevador or not b.painel_partida then
			return "Compre o próximo botão", pad
		end
		local def = Items.Machines[profile.build.machine]
		if profile.build.nota > 0 then
			return "Abra o elevador e VENDA sua máquina!",
				find(plot, { "Estacoes", "ElevadorMontagem", "AreaMaquina" })
		end
		if not def then
			return "Monte um Carrinho de Rolimã no elevador",
				find(plot, { "Estacoes", "ElevadorMontagem", "AreaMaquina" })
		end
		return "Encaixe as peças e LIGUE!",
			find(plot, { "Estacoes", "ElevadorMontagem", "AreaMaquina" })
	end

	-- depois da 1ª venda: aponta o próximo botão quando dá pra comprar
	if nextDef and profile.cash >= nextDef.price then
		return `Novo: {nextDef.name}!`, pad
	end
	if profile.coletor >= 50 and b.prensa then
		return nil, find(plot, { "Estacoes", "Prensa", "Caixa" })
	end
	return nil, nil
end

local function tintButton(state: Types.ClientState, plot: Model)
	local pad = nextButtonPad(plot)
	if not pad then
		return
	end
	local price = pad.Parent and (pad.Parent :: Instance):GetAttribute("Price")
	if typeof(price) == "number" then
		pad.Color = if state.profile.cash >= price then P.VerdeGrana else P.CinzaAco
	end
end

local function update()
	local state = State.current
	if not state then
		return
	end
	local plot = myPlot(state)
	if not plot then
		return
	end
	tintButton(state, plot)
	local text, target = step(state, plot)
	-- com painel aberto a dica atrapalha: some até fechar
	hint.Visible = text ~= nil and not State.anyOpen()
	hint.Text = text or ""
	local character = me.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if target and root and root:IsA("BasePart") then
		-- âncoras morrem junto com o personagem/alvo: recria quando mudar
		if att0.Parent ~= root then
			att0:Destroy()
			att0 = Instance.new("Attachment")
			att0.Name = "GuiaA"
			att0.Parent = root
			beam.Attachment0 = att0
		end
		if att1.Parent ~= target then
			att1:Destroy()
			att1 = Instance.new("Attachment")
			att1.Name = "GuiaB"
			att1.Position = Vector3.new(0, 2, 0)
			att1.Parent = target
			beam.Attachment1 = att1
		end
		beam.Enabled = true
	else
		beam.Enabled = false
	end
end

function Guide.init()
	hint = UI.label(UI.screen(), "", UDim2.fromOffset(460, 40), UI.Fontes.Titulo, P.AmareloCuidado)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -150)
	hint.Visible = false

	att0 = Instance.new("Attachment")
	att0.Name = "GuiaA"
	att1 = Instance.new("Attachment")
	att1.Name = "GuiaB"
	att1.Position = Vector3.new(0, 2, 0)
	beam = Instance.new("Beam")
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.Color = ColorSequence.new(P.AmareloCuidado)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Width0 = 0.6
	beam.Width1 = 0.6
	beam.FaceCamera = true
	beam.Segments = 12
	beam.CurveSize0 = 6
	beam.CurveSize1 = -6
	beam.Transparency = NumberSequence.new(0.2)
	beam.Enabled = false
	beam.Parent = workspace.Terrain
end

function Guide.start()
	State.Changed:Connect(update)
	-- alvos mudam de lugar (botão novo, peça na bancada): reavalia de tempos em tempos
	while true do
		task.wait(0.5)
		update()
	end
end

return Guide
