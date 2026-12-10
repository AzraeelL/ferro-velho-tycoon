--!strict
-- Modelos das estações do terreno, feitos de blocos.
-- Cada função recebe a pasta e o CFrame da estação (já no mundo) e devolve o Model.
-- Prompts levam o atributo "Action" (tratado no servidor) ou "ClientAction" (abre UI no cliente).

local Blocks = require(script.Parent:WaitForChild("Blocks"))
local P = Blocks.P

local Stations = {}

type Builder = (folder: Instance, cf: CFrame, ownerName: string) -> Model

local M = Enum.Material
local builders: { [string]: Builder } = {}

-- Pilha de sucata (grátis, sempre existe)
builders.pilha = function(folder, cf)
	local m = Blocks.model(folder, "EntregaSucata", cf)
	Blocks.part(m, "Base", Vector3.new(18, 1, 14), cf * CFrame.new(0, 0.5, 0), P.TerraBatida)
	Blocks.part(m, "Moldura", Vector3.new(18, 2, 1), cf * CFrame.new(0, 1, -7), P.AmareloCuidado)
	Blocks.part(m, "Moldura2", Vector3.new(18, 2, 1), cf * CFrame.new(0, 1, 7), P.AmareloCuidado)
	-- carroça
	Blocks.part(
		m,
		"Carroca",
		Vector3.new(6, 2, 4),
		cf * CFrame.new(-6, 2.5, 10),
		P.LaranjaFerrugem,
		{ material = M.Wood }
	)
	for _, x in { -8.5, -3.5 } do
		Blocks.part(
			m,
			"RodaCarroca",
			Vector3.new(1, 3, 3),
			cf * CFrame.new(x, 1.5, 10) * CFrame.Angles(0, 0, math.rad(90)),
			P.AzulNoite,
			{ shape = Enum.PartType.Cylinder }
		)
	end
	local monte = Blocks.part(
		m,
		"Monte",
		Vector3.new(10, 3, 8),
		cf * CFrame.new(0, 2.5, 0),
		P.LaranjaFerrugem,
		{ material = M.CorrodedMetal }
	)
	monte:SetAttribute("Pile", true)
	local bb = Blocks.billboard(monte, "SUCATA 0/0", P.BrancoGelo, 5, 70)
	bb.Name = "Contador"
	Blocks.prompt(monte, "PickScrap", "Pilha de Sucata", "Pegar", 0.4)
	return m
end

builders.portao = function(folder, cf, ownerName)
	local m = Blocks.model(folder, "Portao", cf)
	Blocks.part(m, "PosteE", Vector3.new(2, 12, 2), cf * CFrame.new(-9, 6, 0), P.AzulMacacao)
	Blocks.part(m, "PosteD", Vector3.new(2, 12, 2), cf * CFrame.new(9, 6, 0), P.AzulMacacao)
	local placa =
		Blocks.part(m, "Placa", Vector3.new(20, 4, 1), cf * CFrame.new(0, 13, 0), P.LaranjaFerrugem)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(500, 100)
	local t = Instance.new("TextLabel")
	t.Name = "Nome"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = P.BrancoGelo
	t.Text = if ownerName ~= "" then `FERRO-VELHO DO {string.upper(ownerName)}` else "TERRENO LIVRE"
	t.Parent = sg
	sg.Parent = placa
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Back
	sg2.Parent = placa
	local base = Blocks.part(
		m,
		"Tapete",
		Vector3.new(16, 0.2, 6),
		cf * CFrame.new(0, 0.1, 0),
		P.AmareloCuidado,
		{ collide = false }
	)
	local likes = Blocks.billboard(base, "", P.BrancoGelo, 9, 60)
	likes.Name = "Curtidas"
	local pp = Blocks.prompt(base, "Like", "Ferro-velho", "Curtir ❤", 0)
	pp:SetAttribute("OthersOnly", true)
	return m
end

builders.bancada_desmanche = function(folder, cf)
	local m = Blocks.model(folder, "BancadaDesmanche", cf)
	Blocks.part(
		m,
		"Tampo",
		Vector3.new(12, 1, 8),
		cf * CFrame.new(0, 3.5, 0),
		P.AzulMacacao,
		{ material = M.Metal }
	)
	for _, v in
		{
			Vector3.new(-5, 0, -3),
			Vector3.new(5, 0, -3),
			Vector3.new(-5, 0, 3),
			Vector3.new(5, 0, 3),
		}
	do
		Blocks.part(m, "Pe", Vector3.new(1, 3, 1), cf * CFrame.new(v.X, 1.5, v.Z), P.AzulNoite)
	end
	Blocks.part(
		m,
		"Torno",
		Vector3.new(2, 1.5, 2),
		cf * CFrame.new(5, 4.75, -2.5),
		P.CinzaAco,
		{ material = M.Metal }
	)
	local slot = Blocks.part(
		m,
		"Slot",
		Vector3.new(8, 0.2, 6),
		cf * CFrame.new(0, 4.1, 0),
		P.AmareloCuidado,
		{ material = M.Neon, transparency = 0.6, collide = false }
	)
	slot:SetAttribute("BenchSlot", true)
	local bb = Blocks.billboard(slot, "Traga sucata aqui", P.BrancoGelo, 5, 60)
	bb.Name = "Status"
	Blocks.prompt(slot, "Dismantle", "Bancada de Desmanche", "Colocar sucata", 0.2)
	return m
end

builders.elevador = function(folder, cf)
	local m = Blocks.model(folder, "ElevadorMontagem", cf)
	Blocks.part(
		m,
		"Piso",
		Vector3.new(16, 1, 20),
		cf * CFrame.new(0, 0.5, 0),
		P.CinzaAco,
		{ material = M.DiamondPlate }
	)
	Blocks.part(
		m,
		"ColunaE",
		Vector3.new(1.5, 10, 1.5),
		cf * CFrame.new(-7, 5, 0),
		P.AmareloCuidado
	)
	Blocks.part(m, "ColunaD", Vector3.new(1.5, 10, 1.5), cf * CFrame.new(7, 5, 0), P.AmareloCuidado)
	Blocks.part(
		m,
		"Travessa",
		Vector3.new(15.5, 1, 1.5),
		cf * CFrame.new(0, 10, 0),
		P.AmareloCuidado
	)
	local area = Blocks.part(
		m,
		"AreaMaquina",
		Vector3.new(12, 0.2, 14),
		cf * CFrame.new(0, 1.1, 0),
		P.AzulMacacao,
		{ transparency = 0.5, collide = false }
	)
	area:SetAttribute("MachineArea", true)
	Blocks.prompt(area, "OpenAssembly", "Elevador de Montagem", "Montar", 0, "Assembly")
	return m
end

builders.painel_partida = function(folder, cf)
	local m = Blocks.model(folder, "PainelPartida", cf)
	Blocks.part(m, "Pedestal", Vector3.new(3, 4, 2), cf * CFrame.new(0, 2, 0), P.AzulNoite)
	Blocks.part(
		m,
		"Tela",
		Vector3.new(3.5, 2.5, 0.5),
		cf * CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(-20), 0, 0),
		P.CinzaAco
	)
	local botao = Blocks.part(
		m,
		"BotaoVermelho",
		Vector3.new(1.2, 0.6, 1.2),
		cf * CFrame.new(0, 4.3, -0.6),
		P.VermelhoPerigo,
		{ material = M.Neon, shape = Enum.PartType.Cylinder }
	)
	Blocks.prompt(botao, "OpenAssembly", "Painel de Partida", "Ligar máquina", 0, "Assembly")
	return m
end

builders.carrinho_mao = function(folder, cf)
	local m = Blocks.model(folder, "CarrinhoMao", cf)
	Blocks.part(
		m,
		"Cacamba",
		Vector3.new(3, 1.5, 4),
		cf * CFrame.new(0, 1.8, 0),
		P.VermelhoPerigo,
		{ material = M.Metal }
	)
	Blocks.part(
		m,
		"Roda",
		Vector3.new(0.6, 1.6, 1.6),
		cf * CFrame.new(0, 0.8, -2) * CFrame.Angles(0, 0, math.rad(90)),
		P.AzulNoite,
		{ shape = Enum.PartType.Cylinder }
	)
	Blocks.part(m, "Cabo", Vector3.new(2.6, 0.3, 3), cf * CFrame.new(0, 2.2, 3), P.CinzaAco)
	return m
end

builders.prensa = function(folder, cf)
	local m = Blocks.model(folder, "Prensa", cf)
	Blocks.part(
		m,
		"Base",
		Vector3.new(12, 2, 12),
		cf * CFrame.new(0, 1, 0),
		P.AzulNoite,
		{ material = M.Metal }
	)
	Blocks.part(m, "ColunaE", Vector3.new(2, 12, 2), cf * CFrame.new(-5, 7, 0), P.LaranjaFerrugem)
	Blocks.part(m, "ColunaD", Vector3.new(2, 12, 2), cf * CFrame.new(5, 7, 0), P.LaranjaFerrugem)
	local martelo = Blocks.part(
		m,
		"Martelo",
		Vector3.new(9, 2, 9),
		cf * CFrame.new(0, 10, 0),
		P.CinzaAco,
		{ material = M.Metal }
	)
	martelo:SetAttribute("PressHammer", true)
	local boca = Blocks.part(
		m,
		"Boca",
		Vector3.new(8, 0.3, 8),
		cf * CFrame.new(0, 2.2, 0),
		P.VermelhoPerigo,
		{ material = M.Neon, transparency = 0.4, collide = false }
	)
	Blocks.prompt(boca, "Press", "Prensa", "Prensar sucata", 0.3)
	-- caixa coletor ao lado (dinheiro da renda passiva)
	local caixa =
		Blocks.part(m, "Caixa", Vector3.new(5, 4, 5), cf * CFrame.new(14, 2, 6), P.VerdeGrana)
	caixa:SetAttribute("Coletor", true)
	local bb = Blocks.billboard(caixa, "R$ 0", P.VerdeGrana, 4, 60)
	bb.Name = "Valor"
	Blocks.prompt(caixa, "Collect", "Caixa", "Coletar grana", 0)
	return m
end

builders.vitrine = function(folder, cf)
	local m = Blocks.model(folder, "Vitrine", cf)
	Blocks.part(m, "Palco", Vector3.new(24, 1.5, 12), cf * CFrame.new(0, 0.75, 0), P.BrancoGelo)
	Blocks.part(m, "Fundo", Vector3.new(24, 10, 1), cf * CFrame.new(0, 5, 6), P.AzulMacacao)
	local letreiro = Blocks.part(
		m,
		"Letreiro",
		Vector3.new(14, 2, 0.5),
		cf * CFrame.new(0, 9, 5.4),
		P.AmareloCuidado,
		{ material = M.Neon }
	)
	Blocks.billboard(letreiro, "VITRINE", P.AmareloCuidado, 2, 80)
	local area = Blocks.part(
		m,
		"AreaExposicao",
		Vector3.new(22, 0.2, 10),
		cf * CFrame.new(0, 1.6, 0),
		P.BrancoGelo,
		{ transparency = 1, collide = false }
	)
	area:SetAttribute("Showcase", true)
	Blocks.prompt(area, "OpenShowcase", "Vitrine", "Ver vitrine", 0, "Showcase")
	return m
end

builders.caminhao = function(folder, cf)
	local m = Blocks.model(folder, "Caminhao", cf)
	Blocks.part(m, "Cabine", Vector3.new(6, 5, 5), cf * CFrame.new(0, 3.5, -6), P.AzulMacacao)
	Blocks.part(
		m,
		"Vidro",
		Vector3.new(5, 2, 0.3),
		cf * CFrame.new(0, 4.5, -8.6),
		P.BrancoGelo,
		{ material = M.Glass, transparency = 0.3 }
	)
	Blocks.part(
		m,
		"Cacamba",
		Vector3.new(7, 3, 10),
		cf * CFrame.new(0, 3, 2),
		P.LaranjaFerrugem,
		{ material = M.Metal }
	)
	for _, z in { -6, 4 } do
		for _, x in { -3.6, 3.6 } do
			Blocks.part(
				m,
				"Roda",
				Vector3.new(1, 2.4, 2.4),
				cf * CFrame.new(x, 1.2, z) * CFrame.Angles(0, 0, math.rad(90)),
				P.AzulNoite,
				{ shape = Enum.PartType.Cylinder }
			)
		end
	end
	return m
end

builders.caminhao_bau = function(folder, cf)
	local m = builders.caminhao(folder, cf)
	m.Name = "CaminhaoBau"
	Blocks.part(m, "Bau", Vector3.new(7.4, 6, 10), cf * CFrame.new(0, 7, 2), P.BrancoGelo)
	return m
end

builders.guindaste = function(folder, cf)
	local m = Blocks.model(folder, "Guindaste", cf)
	Blocks.part(
		m,
		"Torre",
		Vector3.new(3, 26, 3),
		cf * CFrame.new(0, 13, 0),
		P.AmareloCuidado,
		{ material = M.Metal }
	)
	Blocks.part(
		m,
		"Braco",
		Vector3.new(3, 2, 30),
		cf * CFrame.new(0, 26, 10),
		P.AmareloCuidado,
		{ material = M.Metal }
	)
	Blocks.part(
		m,
		"Cabo",
		Vector3.new(0.3, 12, 0.3),
		cf * CFrame.new(0, 19, 22),
		P.AzulNoite,
		{ collide = false }
	)
	Blocks.part(
		m,
		"Ima",
		Vector3.new(4, 1, 4),
		cf * CFrame.new(0, 12.5, 22),
		P.VermelhoPerigo,
		{ shape = Enum.PartType.Cylinder }
	)
	return m
end

builders.cerca = function(folder, cf)
	-- cf aqui é a frente do terreno; a cerca contorna os 120x120
	local m = Blocks.model(folder, "Cerca", cf)
	local origin = cf * CFrame.new(0, 0, 58)
	local half = 59
	local sides = {
		{ CFrame.new(0, 0, -half), 0 },
		{ CFrame.new(0, 0, half), 0 },
		{ CFrame.new(-half, 0, 0), 90 },
		{ CFrame.new(half, 0, 0), 90 },
	}
	for i, s in sides do
		local scf = origin * s[1] * CFrame.Angles(0, math.rad(s[2]), 0)
		-- deixa o vão do portão na frente
		if i == 1 then
			for _, x in { -36, 36 } do
				Blocks.part(
					m,
					"Tela",
					Vector3.new(46, 6, 0.3),
					scf * CFrame.new(x, 3, 0),
					P.CinzaAco,
					{ material = M.DiamondPlate, transparency = 0.35 }
				)
			end
		else
			Blocks.part(
				m,
				"Tela",
				Vector3.new(118, 6, 0.3),
				scf * CFrame.new(0, 3, 0),
				P.CinzaAco,
				{ material = M.DiamondPlate, transparency = 0.35 }
			)
		end
		for x = -56, 56, 14 do
			if not (i == 1 and math.abs(x) < 12) then
				Blocks.part(
					m,
					"Mourao",
					Vector3.new(1, 7, 1),
					scf * CFrame.new(x, 3.5, 0),
					P.LaranjaFerrugem
				)
			end
		end
	end
	return m
end

builders.conserto = function(folder, cf)
	local m = Blocks.model(folder, "BancadaConserto", cf)
	Blocks.part(
		m,
		"Tampo",
		Vector3.new(12, 1, 7),
		cf * CFrame.new(0, 3.5, 0),
		P.VerdeEscuro,
		{ material = M.Metal }
	)
	Blocks.part(m, "Base", Vector3.new(11, 3, 6), cf * CFrame.new(0, 1.5, 0), P.AzulNoite)
	Blocks.part(
		m,
		"Lixadeira",
		Vector3.new(1.5, 1.5, 1.5),
		cf * CFrame.new(-3.5, 4.75, 0),
		P.AmareloCuidado,
		{ shape = Enum.PartType.Cylinder }
	)
	Blocks.part(
		m,
		"LataTinta",
		Vector3.new(1.4, 1.6, 1.4),
		cf * CFrame.new(3.5, 4.8, 1),
		P.RoxoEspecial,
		{ shape = Enum.PartType.Cylinder }
	)
	local area = Blocks.part(
		m,
		"Area",
		Vector3.new(6, 0.2, 5),
		cf * CFrame.new(0, 4.1, 0),
		P.VerdeGrana,
		{ material = M.Neon, transparency = 0.7, collide = false }
	)
	Blocks.prompt(area, "OpenRepair", "Bancada de Conserto", "Consertar peças", 0, "Repair")
	return m
end

builders.ferro_solda = function(folder, cf)
	local m = Blocks.model(folder, "FerroSolda", cf)
	Blocks.part(
		m,
		"Maquina",
		Vector3.new(3, 3, 3),
		cf * CFrame.new(0, 1.5, 0),
		P.VermelhoPerigo,
		{ material = M.Metal }
	)
	Blocks.part(m, "Tocha", Vector3.new(0.4, 0.4, 3), cf * CFrame.new(0, 3.3, -1), P.CinzaAco)
	Blocks.part(
		m,
		"Faisca",
		Vector3.new(0.4, 0.4, 0.4),
		cf * CFrame.new(0, 3.3, -2.6),
		P.AmareloCuidado,
		{ material = M.Neon, collide = false }
	)
	return m
end

builders.retifica = function(folder, cf)
	local m = Blocks.model(folder, "Retifica", cf)
	Blocks.part(
		m,
		"Corpo",
		Vector3.new(5, 5, 4),
		cf * CFrame.new(0, 2.5, 0),
		P.AzulMacacao,
		{ material = M.Metal }
	)
	Blocks.part(
		m,
		"Disco",
		Vector3.new(0.5, 3, 3),
		cf * CFrame.new(2.8, 4, 0) * CFrame.Angles(0, 0, 0),
		P.CinzaAco,
		{ shape = Enum.PartType.Cylinder, material = M.Metal }
	)
	Blocks.part(
		m,
		"Luz",
		Vector3.new(4, 0.4, 0.4),
		cf * CFrame.new(0, 5.2, -2),
		P.VerdeGrana,
		{ material = M.Neon }
	)
	return m
end

builders.esteira_1 = function(folder, cf)
	local m = Blocks.model(folder, "Esteira", cf)
	Blocks.part(m, "Esteira", Vector3.new(5, 1.5, 50), cf * CFrame.new(0, 1.5, 0), P.AzulNoite)
	Blocks.part(
		m,
		"Lona",
		Vector3.new(4, 0.2, 50),
		cf * CFrame.new(0, 2.35, 0),
		P.CinzaAco,
		{ material = M.Fabric }
	)
	for z = -24, 24, 8 do
		Blocks.part(
			m,
			"Suporte",
			Vector3.new(5.4, 0.6, 0.6),
			cf * CFrame.new(0, 0.3, z),
			P.AmareloCuidado
		)
	end
	local lona = m:FindFirstChild("Lona")
	if lona then
		lona:SetAttribute("Conveyor", true)
	end
	return m
end

builders.prensa_hidraulica = function(folder, cf)
	local m = Blocks.model(folder, "PrensaHidraulica", cf)
	Blocks.part(
		m,
		"Cilindro",
		Vector3.new(4, 8, 4),
		cf * CFrame.new(0, 4, 0),
		P.VermelhoPerigo,
		{ material = M.Metal, shape = Enum.PartType.Cylinder }
	)
	Blocks.part(
		m,
		"Tanque",
		Vector3.new(6, 3, 4),
		cf * CFrame.new(5, 1.5, 0),
		P.AmareloCuidado,
		{ material = M.Metal }
	)
	Blocks.part(m, "Esteira2", Vector3.new(4, 1.5, 30), cf * CFrame.new(-4, 1.5, -18), P.AzulNoite)
	return m
end

builders.ajudante = function(folder, cf)
	local m = Blocks.model(folder, "Ajudante", cf)
	-- boneco de blocos (NPC visual; o trabalho é um loop no servidor)
	Blocks.part(m, "Pernas", Vector3.new(2, 2, 1), cf * CFrame.new(0, 1, 0), P.AzulMacacao)
	Blocks.part(m, "Tronco", Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), P.AzulMacacao)
	Blocks.part(
		m,
		"Cabeca",
		Vector3.new(1.2, 1.2, 1.2),
		cf * CFrame.new(0, 4.6, 0),
		Color3.fromRGB(234, 184, 146)
	)
	Blocks.part(
		m,
		"Capacete",
		Vector3.new(1.5, 0.5, 1.5),
		cf * CFrame.new(0, 5.4, 0),
		P.AmareloCuidado
	)
	local cab = m:FindFirstChild("Cabeca") :: BasePart
	local bb = Blocks.billboard(cab, "Ajudante", P.AmareloCuidado, 2, 50)
	bb.Name = "Status"
	return m
end

builders.galpao = function(folder, cf)
	local m = Blocks.model(folder, "Galpao", cf)
	Blocks.part(
		m,
		"Piso",
		Vector3.new(60, 0.2, 40),
		cf * CFrame.new(0, 0.05, 0),
		P.ConcretoClaro,
		{ collide = false }
	)
	for _, x in { -29, 29 } do
		for _, z in { -19, 19 } do
			Blocks.part(
				m,
				"Pilar",
				Vector3.new(1.5, 16, 1.5),
				cf * CFrame.new(x, 8, z),
				P.LaranjaFerrugem
			)
		end
	end
	Blocks.part(
		m,
		"Telhado",
		Vector3.new(62, 1, 42),
		cf * CFrame.new(0, 16.5, 0),
		P.AzulMacacao,
		{ material = M.CorrodedMetal }
	)
	return m
end

builders.dinamometro = function(folder, cf)
	local m = Blocks.model(folder, "Dinamometro", cf)
	Blocks.part(
		m,
		"Base",
		Vector3.new(14, 1, 20),
		cf * CFrame.new(0, 0.5, 0),
		P.AzulNoite,
		{ material = M.DiamondPlate }
	)
	for _, z in { -5, 5 } do
		Blocks.part(
			m,
			"Rolo",
			Vector3.new(10, 2, 2),
			cf * CFrame.new(0, 1.2, z),
			P.CinzaAco,
			{ shape = Enum.PartType.Cylinder, material = M.Metal }
		)
	end
	local tela =
		Blocks.part(m, "Tela", Vector3.new(8, 5, 0.5), cf * CFrame.new(0, 5, 10), P.AzulNoite)
	Blocks.billboard(tela, "+5 NOTA", P.VerdeGrana, 4, 60)
	return m
end

builders.vitrine_grande = function(folder, cf)
	local m = Blocks.model(folder, "VitrineGrande", cf)
	Blocks.part(m, "Extensao", Vector3.new(30, 1, 4), cf * CFrame.new(0, 0.5, 0), P.AmareloCuidado)
	for x = -12, 12, 8 do
		Blocks.part(
			m,
			"Holofote",
			Vector3.new(1, 1, 1),
			cf * CFrame.new(x, 1.5, 0),
			P.BrancoGelo,
			{ material = M.Neon }
		)
	end
	return m
end

builders.oficina_neon = function(folder, cf, ownerName)
	local m = Blocks.model(folder, "OficinaNeon", cf)
	Blocks.part(
		m,
		"FachadaE",
		Vector3.new(20, 14, 2),
		cf * CFrame.new(-28, 7, 0),
		P.LaranjaFerrugem,
		{ material = M.Brick }
	)
	Blocks.part(
		m,
		"FachadaD",
		Vector3.new(20, 14, 2),
		cf * CFrame.new(28, 7, 0),
		P.LaranjaFerrugem,
		{ material = M.Brick }
	)
	local neon = Blocks.part(
		m,
		"Letreiro",
		Vector3.new(30, 4, 0.5),
		cf * CFrame.new(0, 18, 0),
		P.RoxoEspecial,
		{ material = M.Neon }
	)
	Blocks.billboard(neon, `★ {string.upper(ownerName)} ★`, P.AmareloCuidado, 3, 150)
	return m
end

builders.pista = function(folder, cf)
	local m = Blocks.model(folder, "PistaTeste", cf)
	Blocks.part(m, "Asfalto", Vector3.new(10, 0.3, 100), cf * CFrame.new(0, 0.15, 0), P.AzulNoite)
	Blocks.stripe(m, cf * CFrame.new(0, 0.3, -48) * CFrame.Angles(0, math.rad(90), 0), 2, 10)
	for z = -40, 40, 20 do
		Blocks.part(m, "Cone", Vector3.new(1, 2, 1), cf * CFrame.new(6, 1, z), P.LaranjaFerrugem)
	end
	return m
end

function Stations.build(id: string, folder: Instance, cf: CFrame, ownerName: string): Model?
	local b = builders[id]
	if not b then
		return nil
	end
	local model = b(folder, cf, ownerName)
	model:SetAttribute("StationType", id)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

return Stations
