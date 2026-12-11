--!strict
-- Mapa (praça + 8 terrenos), atribuição de terreno, estações e botões do tycoon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))

local Lib = ServerScriptService:WaitForChild("Server"):WaitForChild("Lib")
local Blocks = require(Lib:WaitForChild("Blocks"))
local Stations = require(Lib:WaitForChild("Stations"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Session = require(script.Parent:WaitForChild("Session"))
local Stats = require(script.Parent:WaitForChild("Stats"))

local P = Blocks.P

local Plots = {}

-- (player, stationId) disparado quando uma estação passa a existir (compra ou rebuild)
Plots.StationBuilt = Signal.new() :: Signal.Signal<Player, string>
-- (player) terreno pronto pro jogador (depois do load)
Plots.PlotReady = Signal.new() :: Signal.Signal<Player, Model>

local plotsFolder: Folder
local plotModels: { Model } = {}
local owners: { [number]: Player } = {}
local touchDebounce: { [Player]: number } = {}

local PLOT_CENTERS = {
	Vector3.new(-210, 0, -230),
	Vector3.new(-70, 0, -230),
	Vector3.new(70, 0, -230),
	Vector3.new(210, 0, -230),
	Vector3.new(-210, 0, 230),
	Vector3.new(-70, 0, 230),
	Vector3.new(70, 0, 230),
	Vector3.new(210, 0, 230),
}

local function plotOrigin(index: number): CFrame
	local c = PLOT_CENTERS[index]
	-- -Z local = frente; a frente aponta pra praça (0,0,0)
	local facing = if c.Z < 0 then math.rad(180) else 0
	return CFrame.new(c) * CFrame.Angles(0, facing, 0)
end

local function buildMap()
	local map = Instance.new("Folder")
	map.Name = "Mapa"
	map.Parent = workspace

	local chao = Blocks.part(
		map,
		"Chao",
		Vector3.new(1400, 2, 1400),
		CFrame.new(0, -1, 0),
		Color3.fromRGB(126, 200, 96)
	)
	chao.CastShadow = false
	-- anel de asfalto ligando praça e terrenos
	for _, z in { -150, 150 } do
		Blocks.part(
			map,
			"Rua",
			Vector3.new(620, 0.2, 24),
			CFrame.new(0, 0.1, z),
			Color3.fromRGB(70, 74, 82),
			{ collide = false }
		)
	end
	for _, x in { -300, 300 } do
		Blocks.part(
			map,
			"Rua",
			Vector3.new(24, 0.2, 324),
			CFrame.new(x, 0.1, 0),
			Color3.fromRGB(70, 74, 82),
			{ collide = false }
		)
	end
	-- praça central
	local praca = Blocks.part(
		map,
		"Praca",
		Vector3.new(1, 180, 180),
		CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		P.ConcretoClaro,
		{ shape = Enum.PartType.Cylinder }
	)
	praca.Size = Vector3.new(0.3, 180, 180)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local sp = Instance.new("SpawnLocation")
		sp.Name = "Spawn"
		sp.Anchored = true
		sp.Size = Vector3.new(6, 0.4, 6)
		sp.CFrame = CFrame.new(math.cos(a) * 12, 0.4, math.sin(a) * 12)
		sp.Color = P.AmareloCuidado
		sp.Material = Enum.Material.Neon
		sp.Duration = 0
		sp.TopSurface = Enum.SurfaceType.Smooth
		sp.Parent = map
	end
	-- fonte decorativa: pilha de sucata dourada
	Blocks.part(map, "Monumento", Vector3.new(8, 3, 8), CFrame.new(0, 1.5, 0), P.AzulNoite)
	local ouro = Blocks.part(
		map,
		"MotorDourado",
		Vector3.new(5, 4, 5),
		CFrame.new(0, 5, 0) * CFrame.Angles(0, math.rad(45), 0),
		P.AmareloCuidado,
		{ material = Enum.Material.Metal }
	)
	Blocks.billboard(ouro, "FERRO-VELHO TYCOON", P.AmareloCuidado, 5, 200)

	-- Brechó do Zé (loja de roupas)
	local brecho = Instance.new("Model")
	brecho.Name = "BrechoDoZe"
	brecho.Parent = map
	local bcf = CFrame.new(-45, 0, -35)
	Blocks.part(brecho, "Piso", Vector3.new(20, 1, 14), bcf * CFrame.new(0, 0.5, 0), P.RoxoEspecial)
	Blocks.part(brecho, "Balcao", Vector3.new(12, 4, 3), bcf * CFrame.new(0, 3, 2), P.AzulMacacao)
	Blocks.part(
		brecho,
		"Toldo",
		Vector3.new(20, 1, 8),
		bcf * CFrame.new(0, 10, 3),
		P.AmareloCuidado
	)
	for _, x in { -9, 9 } do
		Blocks.part(brecho, "Poste", Vector3.new(1, 10, 1), bcf * CFrame.new(x, 5, 6), P.BrancoGelo)
	end
	local balcao = brecho:FindFirstChild("Balcao") :: BasePart
	Blocks.billboard(balcao, "BRECHÓ DO ZÉ", P.AmareloCuidado, 8, 120)
	Blocks.prompt(balcao, "OpenShop", "Brechó do Zé", "Roupas e Reciclagem", 0, "Shop")
end

local function buildPlotShell(index: number): Model
	local origin = plotOrigin(index)
	local plot = Instance.new("Model")
	plot.Name = `Plot_{index}`
	plot:SetAttribute("PlotIndex", index)
	plot:SetAttribute("OwnerUserId", 0)
	local root = Instance.new("Part")
	root.Name = "Origem"
	root.Anchored = true
	root.Transparency = 1
	root.Size = Vector3.new(1, 1, 1)
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CFrame = origin
	root.Parent = plot
	plot.PrimaryPart = root

	local chao = Blocks.part(
		plot,
		"Chao",
		Vector3.new(Economy.PLOT_SIZE, 0.4, Economy.PLOT_SIZE),
		origin * CFrame.new(0, 0.2, 0),
		P.TerraBatida
	)
	chao.CastShadow = false
	-- caminho do jogador (faixa clara em volta)
	Blocks.part(
		plot,
		"Caminho",
		Vector3.new(8, 0.1, 100),
		origin * CFrame.new(-6, 0.45, -5),
		P.ConcretoClaro,
		{ collide = false }
	)

	for _, name in { "Estacoes", "Botoes", "Temp" } do
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = plot
	end
	local fixo = Instance.new("Folder")
	fixo.Name = "Fixo"
	fixo.Parent = plot
	Stations.build("portao", fixo, origin * CFrame.new(0, 0, -58), "")
	plot.Parent = plotsFolder
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return plot
end

local function setGateName(plot: Model, name: string)
	local fixo = plot:FindFirstChild("Fixo")
	local portao = fixo and fixo:FindFirstChild("Portao")
	local placa = portao and portao:FindFirstChild("Placa")
	if not placa then
		return
	end
	for _, sg in placa:GetChildren() do
		local label = sg:FindFirstChild("Nome")
		if label and label:IsA("TextLabel") then
			label.Text = if name ~= ""
				then `FERRO-VELHO DO {string.upper(name)}`
				else "TERRENO LIVRE"
		end
	end
end

function Plots.setLikes(plot: Model, likes: number)
	local fixo = plot:FindFirstChild("Fixo")
	local portao = fixo and fixo:FindFirstChild("Portao")
	local tapete = portao and portao:FindFirstChild("Tapete")
	local bb = tapete and tapete:FindFirstChild("Curtidas")
	local label = bb and bb:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = if likes > 0 then `❤ {Format.short(likes)}` else ""
	end
end

local function riseIn(model: Model)
	local target = model:GetPivot()
	model:PivotTo(target * CFrame.new(0, -8, 0))
	task.spawn(function()
		local t = 0
		while t < 0.45 do
			t += task.wait()
			local a = math.min(1, t / 0.45)
			-- Back Out
			local s = 1.70158
			local e = 1 + (s + 1) * (a - 1) ^ 3 + s * (a - 1) ^ 2
			model:PivotTo(target * CFrame.new(0, -8 * (1 - e), 0))
		end
		model:PivotTo(target)
	end)
end

local function placeStation(player: Player, plot: Model, id: string, animate: boolean)
	local def = Economy.button(id)
	if not def then
		return
	end
	local origin = (plot.PrimaryPart :: BasePart).CFrame
	local folder = plot:FindFirstChild("Estacoes") :: Folder
	local model = Stations.build(id, folder, origin * CFrame.new(def.offset), player.DisplayName)
	if model and animate then
		riseIn(model)
	end
	Plots.StationBuilt:Fire(player, id)
end

local function refreshButton(player: Player, plot: Model)
	local folder = plot:FindFirstChild("Botoes") :: Folder
	folder:ClearAllChildren()
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local nextDef = Economy.nextButton(profile.buttons)
	if not nextDef then
		return
	end
	local origin = (plot.PrimaryPart :: BasePart).CFrame
	local cf = origin * CFrame.new(nextDef.offset) * CFrame.new(0, 0, -8)
	-- o botão não pode cair fora do terreno
	local localPos = origin:PointToObjectSpace(cf.Position)
	local clamped = Vector3.new(math.clamp(localPos.X, -54, 54), 0, math.clamp(localPos.Z, -54, 54))
	cf = origin * CFrame.new(clamped)

	local m = Instance.new("Model")
	m.Name = "Botao_" .. nextDef.id
	m:SetAttribute("ButtonId", nextDef.id)
	m:SetAttribute("Price", nextDef.price)
	local pad = Blocks.part(
		m,
		"Pad",
		Vector3.new(0.6, 6, 6),
		cf * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		P.VerdeGrana,
		{ material = Enum.Material.Neon, shape = Enum.PartType.Cylinder }
	)
	pad.CanCollide = false
	pad.CanTouch = true
	local borda = Blocks.part(
		m,
		"Borda",
		Vector3.new(0.4, 7, 7),
		cf * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		P.VerdeEscuro,
		{ shape = Enum.PartType.Cylinder }
	)
	borda.CanCollide = false
	m.PrimaryPart = pad
	local bb =
		Blocks.billboard(pad, `{nextDef.name}\n{Format.cash(nextDef.price)}`, P.BrancoGelo, 4, 90)
	bb.Size = UDim2.fromOffset(240, 80)
	bb.AlwaysOnTop = true
	m.Parent = folder

	pad.Touched:Connect(function(hit)
		local character = hit.Parent
		if not character then
			return
		end
		local toucher = Players:GetPlayerFromCharacter(character)
		if toucher ~= player then
			return
		end
		local now = os.clock()
		if (touchDebounce[player] or 0) > now then
			return
		end
		touchDebounce[player] = now + 0.6
		Plots.buy(player, nextDef.id)
	end)
end

function Plots.buy(player: Player, id: string): boolean
	local profile = PlayerData.get(player)
	local session = Session.get(player)
	if not profile or not session or session.plot == 0 then
		return false
	end
	local def = Economy.button(id)
	if not def or profile.buttons[id] then
		return false
	end
	-- só o próximo da fila pode ser comprado
	local nextDef = Economy.nextButton(profile.buttons)
	if not nextDef or nextDef.id ~= id then
		return false
	end
	if def.minLevel and profile.level < def.minLevel then
		Stats.feedback(player, "error", { text = `Precisa do nível {def.minLevel}` })
		return false
	end
	if not Stats.trySpend(player, def.price) then
		Stats.feedback(player, "error", { text = `Falta {Format.cash(def.price - profile.cash)}` })
		return false
	end
	profile.buttons[id] = true
	local plot = plotModels[session.plot]
	placeStation(player, plot, id, true)
	refreshButton(player, plot)
	Stats.feedback(player, "bought", { id = id, name = def.name })
	Stats.markDirty(player)
	return true
end

function Plots.getPlot(player: Player): Model?
	local session = Session.get(player)
	if not session or session.plot == 0 then
		return nil
	end
	return plotModels[session.plot]
end

function Plots.station(player: Player, stationName: string): Model?
	local plot = Plots.getPlot(player)
	local folder = plot and plot:FindFirstChild("Estacoes")
	local m = folder and folder:FindFirstChild(stationName)
	if m and m:IsA("Model") then
		return m
	end
	local fixo = plot and plot:FindFirstChild("Fixo")
	local f = fixo and fixo:FindFirstChild(stationName)
	if f and f:IsA("Model") then
		return f
	end
	return nil
end

-- Dono do terreno onde a instância está (ou nil)
function Plots.ownerOf(inst: Instance): (Player?, Model?)
	local node: Instance? = inst
	while node and node ~= plotsFolder do
		if node.Parent == plotsFolder and node:IsA("Model") then
			local idx = node:GetAttribute("PlotIndex")
			if typeof(idx) == "number" then
				return owners[idx], node
			end
		end
		node = node.Parent
	end
	return nil, nil
end

function Plots.gateCFrame(player: Player): CFrame?
	local plot = Plots.getPlot(player)
	if not plot then
		return nil
	end
	return (plot.PrimaryPart :: BasePart).CFrame
		* CFrame.new(0, 4, -50)
		* CFrame.Angles(0, math.rad(180), 0)
end

local function clearPlot(plot: Model)
	for _, name in { "Estacoes", "Botoes", "Temp" } do
		local f = plot:FindFirstChild(name)
		if f then
			f:ClearAllChildren()
		end
	end
	-- a pilha é fixa mas pertence ao dono
	local fixo = plot:FindFirstChild("Fixo")
	local pilha = fixo and fixo:FindFirstChild("EntregaSucata")
	if pilha then
		pilha:Destroy()
	end
end

local function populate(player: Player, plot: Model)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local origin = (plot.PrimaryPart :: BasePart).CFrame
	local fixo = plot:FindFirstChild("Fixo") :: Folder
	Stations.build("pilha", fixo, origin * CFrame.new(-38, 0, -42), player.DisplayName)
	for _, def in Economy.Buttons do
		if profile.buttons[def.id] then
			placeStation(player, plot, def.id, false)
		end
	end
	refreshButton(player, plot)
end

-- Usado pela Reciclagem: limpa e remonta conforme o perfil
function Plots.rebuild(player: Player)
	local plot = Plots.getPlot(player)
	if not plot then
		return
	end
	clearPlot(plot)
	populate(player, plot)
	Plots.PlotReady:Fire(player, plot)
end

local function assign(player: Player)
	local session = Session.get(player) or Session.create(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local index = 0
	for i = 1, #plotModels do
		if not owners[i] then
			index = i
			break
		end
	end
	if index == 0 then
		player:Kick("Servidor cheio de ferro-velhos! Tenta outro servidor.")
		return
	end
	owners[index] = player
	session.plot = index
	local plot = plotModels[index]
	plot:SetAttribute("OwnerUserId", player.UserId)
	setGateName(plot, player.DisplayName)
	Plots.setLikes(plot, profile.likes)
	populate(player, plot)

	-- o próprio terreno nunca sai do streaming pro dono
	plot.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	plot:AddPersistentPlayer(player)

	local function toGate(character: Model)
		task.spawn(function()
			-- espera o corpo existir; mover antes disso é ignorado
			local root = character:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.3)
			local cf = Plots.gateCFrame(player)
			if cf and root and character.Parent then
				character:PivotTo(cf)
			end
		end)
	end
	player.CharacterAdded:Connect(toGate)
	if player.Character then
		toGate(player.Character)
	end
	Plots.PlotReady:Fire(player, plot)
	Stats.markDirty(player)
end

local function release(player: Player)
	local session = Session.get(player)
	touchDebounce[player] = nil
	if not session or session.plot == 0 then
		return
	end
	local plot = plotModels[session.plot]
	owners[session.plot] = nil
	session.plot = 0
	plot:RemovePersistentPlayer(player)
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	plot:SetAttribute("OwnerUserId", 0)
	clearPlot(plot)
	setGateName(plot, "")
	Plots.setLikes(plot, 0)
end

function Plots.init()
	plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace
	buildMap()
	for i = 1, Economy.PLOT_COUNT do
		plotModels[i] = buildPlotShell(i)
	end
	Players.PlayerAdded:Connect(function(player)
		Session.create(player)
	end)
	for _, player in Players:GetPlayers() do
		if not Session.get(player) then
			Session.create(player)
		end
	end
	PlayerData.Loaded:Connect(assign)
	PlayerData.Releasing:Connect(release)
end

return Plots
