--!strict
-- Modelos das estações do terreno, feitos de blocos.
-- Cada função recebe a pasta e o CFrame da estação (já no mundo) e devolve o Model.
-- Prompts levam o atributo "Action" (tratado no servidor) ou "ClientAction" (abre UI no cliente).
--
-- Peças FUNCIONAIS (o servidor/cliente procura pelo nome) sempre existem:
--   EntregaSucata.Monte(+Contador), Portao.Placa(+SurfaceGui.Nome)/Tapete(+Curtidas),
--   BancadaDesmanche.Slot(+Status), ElevadorMontagem.AreaMaquina, PainelPartida.BotaoVermelho,
--   Prensa.Martelo/Boca/Caixa(+Valor), Vitrine.AreaExposicao, BancadaConserto.Area,
--   Esteira.Lona, Ajudante.Cabeca(+Status).
-- O resto é decoração. Se existir um modelo importado "Estacao_<id>" em ReplicatedStorage.Assets,
-- ele substitui a decoração em blocos (as peças funcionais continuam).
-- Chão do terreno: topo em Y = 0.4 (pisos das estações ficam acima disso).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocks = require(script.Parent:WaitForChild("Blocks"))
local Props = require(script.Parent:WaitForChild("Props"))
local Assets =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("Assets"))

type BlockOpts = Blocks.BlockOpts

local P = Blocks.P

local Stations = {}

type Builder = (folder: Instance, cf: CFrame, ownerName: string) -> Model

local M = Enum.Material
local builders: { [string]: Builder } = {}

local C = {
	Asfalto = Color3.fromRGB(62, 66, 76),
	Madeira = Color3.fromRGB(201, 146, 90),
	MadeiraEscura = Color3.fromRGB(150, 101, 62),
	Pegboard = Color3.fromRGB(226, 196, 148),
	Pneu = Color3.fromRGB(46, 48, 56),
	Vidro = Color3.fromRGB(156, 208, 236),
	Cromado = Color3.fromRGB(206, 212, 222),
	Concreto = Color3.fromRGB(176, 178, 182),
	Pele = Color3.fromRGB(234, 184, 146),
	Tijolo = Color3.fromRGB(196, 96, 62),
	Ouro = Color3.fromRGB(245, 194, 52),
	LuzQuente = Color3.fromRGB(255, 226, 150),
	Rosa = Color3.fromRGB(255, 92, 200),
	Ciano = Color3.fromRGB(70, 230, 255),
	Burro = Color3.fromRGB(150, 140, 132),
	BurroClaro = Color3.fromRGB(214, 206, 196),
	Preto = Color3.fromRGB(30, 30, 36),
}

-- Caixa (X, Y, Z) onde um modelo importado "Estacao_<id>" é encaixado (base no chão).
local SIZE: { [string]: Vector3 } = {
	pilha = Vector3.new(24, 6, 20),
	portao = Vector3.new(20, 16, 3),
	bancada_desmanche = Vector3.new(14, 9, 10),
	elevador = Vector3.new(16, 11, 20),
	painel_partida = Vector3.new(4, 6, 3),
	carrinho_mao = Vector3.new(3, 3, 6),
	prensa = Vector3.new(14, 19, 14),
	vitrine = Vector3.new(24, 11, 14),
	caminhao = Vector3.new(7, 8, 20),
	caminhao_bau = Vector3.new(7.4, 9, 20),
	guindaste = Vector3.new(10, 20, 10),
	conserto = Vector3.new(14, 9, 10),
	ferro_solda = Vector3.new(3, 5, 4),
	retifica = Vector3.new(8, 6, 3),
	esteira_1 = Vector3.new(6, 4, 50),
	prensa_hidraulica = Vector3.new(10, 12, 10),
	ajudante = Vector3.new(3, 6, 2),
	galpao = Vector3.new(62, 21, 42),
	dinamometro = Vector3.new(16, 8, 24),
	vitrine_grande = Vector3.new(30, 6, 4),
	oficina_neon = Vector3.new(76, 21, 3),
	pista = Vector3.new(10, 1, 100),
}

-- peça de corpo (colide, mas sem toque/query)
local function so(mat: Enum.Material?): BlockOpts
	return { deco = true, material = mat }
end
-- enfeite (não colide)
local function de(mat: Enum.Material?): BlockOpts
	return { collide = false, material = mat }
end

local function rad(d: number): number
	return math.rad(d)
end

-- peça fina ligando dois pontos (cabos, treliças)
local function beam(m: Instance, name: string, a: Vector3, b: Vector3, thick: number, color: Color3)
	Blocks.part(
		m,
		name,
		Vector3.new(thick, thick, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2, b),
		color,
		de(M.Metal)
	)
end

-- Usa o modelo importado se existir. Devolve true se usou (aí pula a decoração em blocos).
local function imported(m: Model, id: string, cf: CFrame): boolean
	local size = SIZE[id]
	if not size then
		return false
	end
	local a = Assets.get("Estacao_" .. id)
	if not a then
		return false
	end
	a.Name = "Visual"
	Assets.fit(a, cf * CFrame.new(0, size.Y / 2, 0), size)
	for _, d in a:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	a.Parent = m
	return true
end

-- ===================================================================
-- Pilha de sucata (grátis, sempre existe): caçamba amarela + carroça com burrinho
builders.pilha = function(folder, cf)
	local m = Blocks.model(folder, "EntregaSucata", cf)
	if not imported(m, "pilha", cf) then
		Blocks.part(
			m,
			"Base",
			Vector3.new(18, 0.3, 14),
			cf * CFrame.new(0, 0.55, 0),
			C.Concreto,
			so(M.Concrete)
		)
		Blocks.stripe(m, cf * CFrame.new(0, 0.66, -7.6), 18, 0.8)
		-- caçamba estacionária
		local Y = P.AmareloCuidado
		local dark = Y:Lerp(Color3.new(0, 0, 0), 0.3)
		Blocks.part(
			m,
			"FundoCacamba",
			Vector3.new(11.6, 0.8, 9.6),
			cf * CFrame.new(0, 1.1, 0),
			dark,
			so(M.Metal)
		)
		for _, z in { -1, 1 } do
			local w = Blocks.part(
				m,
				"ParedeCacamba",
				Vector3.new(12.4, 3, 0.5),
				cf * CFrame.new(0, 2.5, 5.05 * z) * CFrame.Angles(rad(6 * z), 0, 0),
				Y,
				so(M.Metal)
			)
			if z == -1 then
				Blocks.surfaceText(w, Enum.NormalId.Front, "SUCATA", P.AzulNoite, 25)
			end
		end
		for _, x in { -1, 1 } do
			Blocks.part(
				m,
				"LateralCacamba",
				Vector3.new(0.5, 3, 10.2),
				cf * CFrame.new(6.1 * x, 2.5, 0) * CFrame.Angles(0, 0, rad(-6 * x)),
				Y,
				so(M.Metal)
			)
			Blocks.part(
				m,
				"Alca",
				Vector3.new(0.6, 1, 2),
				cf * CFrame.new(6.6 * x, 3, 0),
				dark,
				de(M.Metal)
			)
		end
		-- carroça com burrinho (fase 1)
		local k = cf * CFrame.new(-7, 0, 10.5)
		Blocks.part(
			m,
			"Carroca",
			Vector3.new(6, 0.4, 3.6),
			k * CFrame.new(0, 2, 0),
			C.Madeira,
			so(M.Wood)
		)
		for _, z in { -1.7, 1.7 } do
			Blocks.part(
				m,
				"Tabua",
				Vector3.new(6, 1, 0.25),
				k * CFrame.new(0, 2.7, z),
				C.MadeiraEscura,
				de(M.Wood)
			)
			Blocks.cylZ(
				m,
				"RodaCarroca",
				0.4,
				3,
				k * CFrame.new(0.6, 1.5, z * 1.2),
				C.MadeiraEscura,
				de(M.Wood)
			)
		end
		Blocks.part(
			m,
			"Tabua",
			Vector3.new(0.25, 1, 3.6),
			k * CFrame.new(3, 2.7, 0),
			C.MadeiraEscura,
			de(M.Wood)
		)
		for _, z in { -1.2, 1.2 } do
			Blocks.part(
				m,
				"Varal",
				Vector3.new(4, 0.25, 0.25),
				k * CFrame.new(-4.8, 2.2, z),
				C.MadeiraEscura,
				de(M.Wood)
			)
		end
		Blocks.part(
			m,
			"Carga",
			Vector3.new(3.4, 1.2, 2.4),
			k * CFrame.new(0.5, 2.8, 0),
			P.LaranjaFerrugem,
			de(M.CorrodedMetal)
		)
		-- burrinho
		local b = k * CFrame.new(-8, 0, 0)
		Blocks.part(m, "Burro", Vector3.new(3, 1.5, 1.4), b * CFrame.new(0, 2.5, 0), C.Burro, so())
		for _, x in { -1.1, 1.1 } do
			for _, z in { -0.45, 0.45 } do
				Blocks.part(
					m,
					"Perna",
					Vector3.new(0.4, 1.8, 0.4),
					b * CFrame.new(x, 0.9, z),
					C.Burro,
					de()
				)
			end
		end
		Blocks.part(
			m,
			"Pescoco",
			Vector3.new(0.8, 1.6, 0.8),
			b * CFrame.new(-1.6, 3.4, 0) * CFrame.Angles(0, 0, rad(-30)),
			C.Burro,
			de()
		)
		Blocks.part(
			m,
			"CabecaBurro",
			Vector3.new(1.7, 0.85, 0.85),
			b * CFrame.new(-2.5, 4.1, 0),
			C.Burro,
			de()
		)
		Blocks.part(
			m,
			"Focinho",
			Vector3.new(0.6, 0.7, 0.8),
			b * CFrame.new(-3.3, 4.0, 0),
			C.BurroClaro,
			de()
		)
		for _, z in { -0.25, 0.25 } do
			Blocks.part(
				m,
				"Orelha",
				Vector3.new(0.25, 1.1, 0.25),
				b * CFrame.new(-2.0, 4.9, z) * CFrame.Angles(rad(z * 60), 0, 0),
				C.Burro,
				de()
			)
		end
		Blocks.part(
			m,
			"Rabo",
			Vector3.new(0.2, 1.2, 0.2),
			b * CFrame.new(1.6, 2.3, 0),
			C.Preto,
			de()
		)
		Props.place("pilha_pneus", m, cf * CFrame.new(9, 0.4, 5.5), { rng = Random.new(11) })
		Props.place(
			"barril",
			m,
			cf * CFrame.new(9, 0.4, -4.5),
			{ rng = Random.new(12), solid = true }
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
	Blocks.prompt(monte, "PickScrap", "Pilha de Sucata", "Pegar", 0)
	return m
end

-- ===================================================================
builders.portao = function(folder, cf, ownerName)
	local m = Blocks.model(folder, "Portao", cf)
	if not imported(m, "portao", cf) then
		for _, x in { -9.5, 9.5 } do
			Blocks.part(
				m,
				"BasePilar",
				Vector3.new(3.2, 1, 3.2),
				cf * CFrame.new(x, 0.5, 0),
				C.Concreto,
				so(M.Concrete)
			)
			Blocks.part(
				m,
				"Pilar",
				Vector3.new(2.4, 12, 2.4),
				cf * CFrame.new(x, 6.5, 0),
				P.AzulMacacao,
				so(M.Metal)
			)
			Blocks.part(
				m,
				"Faixa",
				Vector3.new(2.5, 0.8, 2.5),
				cf * CFrame.new(x, 3, 0),
				P.AmareloCuidado,
				de()
			)
			Blocks.part(
				m,
				"Capitel",
				Vector3.new(3, 0.6, 3),
				cf * CFrame.new(x, 15.3, 0),
				P.AzulNoite,
				de(M.Metal)
			)
			Blocks.ball(m, "Lampiao", 1, cf * CFrame.new(x, 16.1, 0), C.LuzQuente, de(M.Neon))
		end
		Blocks.part(
			m,
			"Moldura",
			Vector3.new(21.2, 4.8, 0.8),
			cf * CFrame.new(0, 13, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		Blocks.cylZ(
			m,
			"Emblema",
			0.6,
			3.2,
			cf * CFrame.new(0, 16.2, 0),
			P.AmareloCuidado,
			de(M.Metal)
		)
		Blocks.cylZ(
			m,
			"EmblemaEixo",
			0.8,
			1.2,
			cf * CFrame.new(0, 16.2, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		for i = 0, 5 do
			Blocks.part(
				m,
				"Dente",
				Vector3.new(0.7, 0.7, 0.5),
				cf
					* CFrame.new(0, 16.2, 0)
					* CFrame.Angles(0, 0, i * math.pi / 3)
					* CFrame.new(0, 1.75, 0),
				P.AmareloCuidado,
				de(M.Metal)
			)
		end
	end
	local placa = Blocks.part(
		m,
		"Placa",
		Vector3.new(20, 4, 1),
		cf * CFrame.new(0, 13, 0),
		P.LaranjaFerrugem,
		so()
	)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(500, 100)
	sg.LightInfluence = 0.3
	local t = Instance.new("TextLabel")
	t.Name = "Nome"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = P.BrancoGelo
	t.Text = if ownerName ~= "" then `FERRO-VELHO DO {string.upper(ownerName)}` else "TERRENO LIVRE"
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = P.AzulNoite
	stroke.Parent = t
	t.Parent = sg
	sg.Parent = placa
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Back
	sg2.Parent = placa
	local base = Blocks.part(
		m,
		"Tapete",
		Vector3.new(16, 0.12, 6),
		cf * CFrame.new(0, 0.46, 0),
		P.AmareloCuidado,
		{ collide = false }
	)
	for i = -3, 3, 2 do
		Blocks.part(
			m,
			"Zebra",
			Vector3.new(1.2, 0.13, 6.4),
			cf * CFrame.new(i * 2, 0.47, 0) * CFrame.Angles(0, rad(30), 0),
			P.AzulNoite,
			de()
		)
	end
	local likes = Blocks.billboard(base, "", P.BrancoGelo, 9, 60)
	likes.Name = "Curtidas"
	local pp = Blocks.prompt(base, "Like", "Ferro-velho", "Curtir ❤", 0)
	pp:SetAttribute("OthersOnly", true)
	return m
end

-- ===================================================================
-- Bancada com tampo de madeira, painel de ferramentas, morsa e luminária
builders.bancada_desmanche = function(folder, cf)
	local m = Blocks.model(folder, "BancadaDesmanche", cf)
	if not imported(m, "bancada_desmanche", cf) then
		Blocks.part(
			m,
			"Tampo",
			Vector3.new(12, 0.6, 7),
			cf * CFrame.new(0, 3.7, 0),
			C.Madeira,
			so(M.Wood)
		)
		Blocks.part(
			m,
			"Quadro",
			Vector3.new(12.2, 0.5, 7.2),
			cf * CFrame.new(0, 3.15, 0),
			P.AzulMacacao,
			de(M.Metal)
		)
		for _, x in { -5.5, 5.5 } do
			for _, z in { -3, 3 } do
				Blocks.part(
					m,
					"Pe",
					Vector3.new(0.8, 3, 0.8),
					cf * CFrame.new(x, 1.5, z),
					P.AzulNoite,
					so(M.Metal)
				)
			end
		end
		Blocks.part(
			m,
			"Prateleira",
			Vector3.new(11, 0.3, 6),
			cf * CFrame.new(0, 1.1, 0),
			P.AzulMacacao,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"CaixaFerramenta",
			Vector3.new(3, 1.2, 1.6),
			cf * CFrame.new(-3, 1.85, 0.5),
			P.VermelhoPerigo,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Alca",
			Vector3.new(1.6, 0.25, 0.25),
			cf * CFrame.new(-3, 2.6, 0.5),
			P.AzulNoite,
			de()
		)
		-- painel de ferramentas
		local painel = cf * CFrame.new(0, 6.5, 3.75)
		Blocks.part(m, "Painel", Vector3.new(12, 5, 0.3), painel, C.Pegboard, so(M.Wood))
		local f = painel * CFrame.new(0, 0, -0.2)
		Blocks.part(
			m,
			"Chave",
			Vector3.new(0.3, 2.2, 0.1),
			f * CFrame.new(-4.5, 0, 0),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"ChaveBoca",
			Vector3.new(0.9, 0.5, 0.1),
			f * CFrame.new(-4.5, 1.1, 0),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"CaboMartelo",
			Vector3.new(0.3, 2, 0.1),
			f * CFrame.new(-2.6, -0.2, 0),
			C.MadeiraEscura,
			de()
		)
		Blocks.part(
			m,
			"Martelinho",
			Vector3.new(1.3, 0.5, 0.15),
			f * CFrame.new(-2.6, 0.9, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Serrote",
			Vector3.new(2.6, 0.9, 0.06),
			f * CFrame.new(0, 0.6, 0),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"CaboSerrote",
			Vector3.new(0.8, 0.9, 0.12),
			f * CFrame.new(1.6, 0.6, 0),
			P.VermelhoPerigo,
			de()
		)
		Blocks.part(
			m,
			"Chave2",
			Vector3.new(0.2, 1.8, 0.1),
			f * CFrame.new(3.6, -0.4, 0),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"CaboChave2",
			Vector3.new(0.45, 0.9, 0.15),
			f * CFrame.new(3.6, 0.8, 0),
			P.AmareloCuidado,
			de()
		)
		Blocks.part(
			m,
			"Alicate",
			Vector3.new(0.25, 2, 0.1),
			f * CFrame.new(5, 0, 0) * CFrame.Angles(0, 0, rad(12)),
			P.VermelhoPerigo,
			de()
		)
		-- morsa
		local mo = cf * CFrame.new(5, 4, -2.6)
		Blocks.part(
			m,
			"Torno",
			Vector3.new(1.4, 0.6, 1.8),
			mo * CFrame.new(0, 0.3, 0),
			P.AzulMacacao,
			de(M.Metal)
		)
		for _, z in { -0.5, 0.4 } do
			Blocks.part(
				m,
				"Mandibula",
				Vector3.new(1.6, 1, 0.4),
				mo * CFrame.new(0, 1, z),
				P.CinzaAco,
				de(M.Metal)
			)
		end
		Blocks.cylX(m, "Manivela", 2.2, 0.2, mo * CFrame.new(0, 1, -1.1), C.Cromado, de(M.Metal))
		-- luminária articulada
		local l1 = (painel * CFrame.new(-5.2, 2.2, -0.2)).Position
		local l2 = (cf * CFrame.new(-4.4, 8.6, 0.2)).Position
		beam(m, "BracoLuz", l1, l2, 0.2, P.AzulNoite)
		Blocks.part(
			m,
			"Cupula",
			Vector3.new(1.4, 0.7, 1.2),
			CFrame.new(l2) * CFrame.Angles(0, 0, 0),
			P.AmareloCuidado,
			de()
		)
		Blocks.part(
			m,
			"Lampada",
			Vector3.new(0.9, 0.12, 0.7),
			CFrame.new(l2 - Vector3.new(0, 0.38, 0)),
			C.LuzQuente,
			de(M.Neon)
		)
		Blocks.cyl(m, "Oleo", 1.1, 0.7, cf * CFrame.new(-5, 4.55, -2.6), P.VermelhoPerigo, de())
		Props.place("pneu", m, cf * CFrame.new(-7.6, 0.4, -1), { rng = Random.new(31) })
	end
	local slot = Blocks.part(
		m,
		"Slot",
		Vector3.new(8, 0.2, 6),
		cf * CFrame.new(0, 4.1, 0),
		P.AmareloCuidado,
		{ transparency = 0.65, collide = false }
	)
	slot:SetAttribute("BenchSlot", true)
	for _, z in { -3, 3 } do
		Blocks.part(
			m,
			"BordaSlot",
			Vector3.new(8.2, 0.22, 0.2),
			cf * CFrame.new(0, 4.11, z),
			P.AmareloCuidado,
			de()
		)
	end
	local bb = Blocks.billboard(slot, "Traga sucata aqui", P.BrancoGelo, 5, 60)
	bb.Name = "Status"
	Blocks.prompt(slot, "Dismantle", "Bancada de Desmanche", "Colocar sucata", 0.2)
	return m
end

-- ===================================================================
-- Elevador automotivo de 2 colunas com braços amarelos
builders.elevador = function(folder, cf)
	local m = Blocks.model(folder, "ElevadorMontagem", cf)
	if not imported(m, "elevador", cf) then
		Blocks.part(
			m,
			"Piso",
			Vector3.new(16, 0.6, 20),
			cf * CFrame.new(0, 0.7, 0),
			P.CinzaAco,
			so(M.DiamondPlate)
		)
		Blocks.stripe(m, cf * CFrame.new(0, 0.95, -9.6), 16, 0.8)
		for _, s in { -1, 1 } do
			local col = cf * CFrame.new(7.4 * s, 0, 0)
			Blocks.part(
				m,
				"BaseColuna",
				Vector3.new(2.6, 0.4, 2.6),
				col * CFrame.new(0, 1.2, 0),
				P.AzulNoite,
				de(M.Metal)
			)
			Blocks.part(
				m,
				"Coluna",
				Vector3.new(1.6, 10, 1.6),
				col * CFrame.new(0, 6, 0),
				P.AzulMacacao,
				so(M.Metal)
			)
			Blocks.part(
				m,
				"Carro",
				Vector3.new(1.4, 1.4, 2.4),
				col * CFrame.new(-1.3 * s, 2.2, 0),
				P.AmareloCuidado,
				de(M.Metal)
			)
			for _, z in { -1, 1 } do
				local arm = col
					* CFrame.new(-1.3 * s, 1.6, 0)
					* CFrame.Angles(0, rad(-28 * z * s), 0)
					* CFrame.new(-2.6 * s, 0, 0)
				Blocks.part(
					m,
					"Braco",
					Vector3.new(5, 0.45, 0.7),
					arm,
					P.AmareloCuidado,
					de(M.Metal)
				)
				Blocks.cyl(
					m,
					"Sapata",
					0.3,
					0.9,
					arm * CFrame.new(-2.4 * s, 0.35, 0),
					C.Preto,
					de()
				)
			end
		end
		local trave = Blocks.part(
			m,
			"Travessa",
			Vector3.new(16.4, 1.2, 1.6),
			cf * CFrame.new(0, 11.6, 0),
			P.AzulMacacao,
			so(M.Metal)
		)
		local placa = Blocks.part(
			m,
			"PlacaTrave",
			Vector3.new(8, 1.1, 0.2),
			cf * CFrame.new(0, 11.6, -0.9),
			P.AmareloCuidado,
			de()
		)
		Blocks.surfaceText(placa, Enum.NormalId.Front, "MONTAGEM", P.AzulNoite, 30)
		trave.CastShadow = true
		Blocks.part(
			m,
			"Comando",
			Vector3.new(0.8, 1.4, 0.7),
			cf * CFrame.new(-8.6, 4.5, -1),
			P.AzulNoite,
			de()
		)
		Blocks.part(
			m,
			"BotaoSobe",
			Vector3.new(0.3, 0.3, 0.1),
			cf * CFrame.new(-8.6, 4.8, -1.38),
			P.VerdeGrana,
			de(M.Neon)
		)
		-- carrinho de ferramentas
		local ct = cf * CFrame.new(10, 0, -6)
		Blocks.part(
			m,
			"CarrinhoFerramentas",
			Vector3.new(2.2, 2.6, 1.5),
			ct * CFrame.new(0, 1.8, 0),
			P.VermelhoPerigo,
			so(M.Metal)
		)
		for _, y in { 1.2, 2.0, 2.7 } do
			Blocks.part(
				m,
				"Gaveta",
				Vector3.new(2.0, 0.08, 1.52),
				ct * CFrame.new(0, y, 0),
				P.AzulNoite,
				de()
			)
		end
		Blocks.part(
			m,
			"Bandeja",
			Vector3.new(2.4, 0.2, 1.7),
			ct * CFrame.new(0, 3.2, 0),
			P.CinzaAco,
			de(M.Metal)
		)
	end
	local area = Blocks.part(
		m,
		"AreaMaquina",
		Vector3.new(12, 0.2, 14),
		cf * CFrame.new(0, 1.1, 0),
		P.AzulMacacao,
		{ transparency = 0.7, collide = false }
	)
	area:SetAttribute("MachineArea", true)
	Blocks.prompt(area, "OpenAssembly", "Elevador de Montagem", "Montar", 0, "Assembly")
	return m
end

-- ===================================================================
builders.painel_partida = function(folder, cf)
	local m = Blocks.model(folder, "PainelPartida", cf)
	if not imported(m, "painel_partida", cf) then
		Blocks.part(
			m,
			"Base",
			Vector3.new(3.6, 0.3, 2.6),
			cf * CFrame.new(0, 0.55, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Pedestal",
			Vector3.new(3, 3.2, 2),
			cf * CFrame.new(0, 2.3, 0),
			P.AzulMacacao,
			so(M.Metal)
		)
		local tela = cf * CFrame.new(0, 4.9, 0.4) * CFrame.Angles(rad(25), 0, 0)
		Blocks.part(m, "Tela", Vector3.new(3.6, 2.6, 0.4), tela, P.CinzaAco, so(M.Metal))
		Blocks.part(
			m,
			"Visor",
			Vector3.new(3.1, 2.1, 0.1),
			tela * CFrame.new(0, 0, -0.22),
			P.AzulNoite,
			de()
		)
		for _, x in { -0.8, 0.8 } do
			Blocks.cylZ(
				m,
				"Relogio",
				0.08,
				1.2,
				tela * CFrame.new(x, 0.2, -0.28),
				P.BrancoGelo,
				de()
			)
			Blocks.part(
				m,
				"Ponteiro",
				Vector3.new(0.08, 0.5, 0.05),
				tela * CFrame.new(x + 0.1, 0.3, -0.33) * CFrame.Angles(0, 0, rad(-30)),
				P.VermelhoPerigo,
				de()
			)
		end
		Blocks.part(
			m,
			"LedBarra",
			Vector3.new(2, 0.15, 0.05),
			tela * CFrame.new(0, -0.7, -0.28),
			P.VerdeGrana,
			de(M.Neon)
		)
		Blocks.cyl(m, "Protecao", 0.2, 1.5, cf * CFrame.new(0, 3.95, -0.55), P.AmareloCuidado, de())
		-- bateria com cabos
		local bt = cf * CFrame.new(2.8, 0, -0.4)
		Blocks.part(m, "Bateria", Vector3.new(1.6, 1.2, 1), bt * CFrame.new(0, 1, 0), C.Preto, de())
		Blocks.part(
			m,
			"PoloPos",
			Vector3.new(0.3, 0.3, 0.3),
			bt * CFrame.new(-0.4, 1.7, 0),
			P.VermelhoPerigo,
			de()
		)
		Blocks.part(
			m,
			"PoloNeg",
			Vector3.new(0.3, 0.3, 0.3),
			bt * CFrame.new(0.4, 1.7, 0),
			P.AzulNoite,
			de()
		)
		beam(
			m,
			"Cabo",
			(bt * CFrame.new(-0.4, 1.8, 0)).Position,
			(cf * CFrame.new(1.5, 3.2, 0)).Position,
			0.15,
			P.VermelhoPerigo
		)
	end
	local botao = Blocks.cyl(
		m,
		"BotaoVermelho",
		0.45,
		1.1,
		cf * CFrame.new(0, 4.1, -0.55),
		P.VermelhoPerigo,
		{ material = M.Neon }
	)
	Blocks.prompt(botao, "OpenAssembly", "Painel de Partida", "Ligar máquina", 0, "Assembly")
	return m
end

-- ===================================================================
builders.carrinho_mao = function(folder, cf)
	local m = Blocks.model(folder, "CarrinhoMao", cf)
	if not imported(m, "carrinho_mao", cf) then
		local R = P.VermelhoPerigo
		Blocks.part(
			m,
			"Fundo",
			Vector3.new(2.4, 0.3, 2.8),
			cf * CFrame.new(0, 1.5, -0.2),
			R,
			so(M.Metal)
		)
		for _, s in { -1, 1 } do
			Blocks.part(
				m,
				"Lateral",
				Vector3.new(0.25, 1.3, 3.2),
				cf * CFrame.new(1.4 * s, 2.1, -0.2) * CFrame.Angles(0, 0, rad(-18 * s)),
				R,
				de(M.Metal)
			)
			Blocks.part(
				m,
				"Cabo",
				Vector3.new(0.25, 0.25, 4.2),
				cf * CFrame.new(1.0 * s, 1.7, 2.2) * CFrame.Angles(rad(8), 0, 0),
				P.AzulNoite,
				de(M.Metal)
			)
			Blocks.part(
				m,
				"Punho",
				Vector3.new(0.35, 0.35, 0.9),
				cf * CFrame.new(1.0 * s, 1.95, 4.2),
				C.Preto,
				de()
			)
			Blocks.part(
				m,
				"Pe",
				Vector3.new(0.25, 1.4, 0.25),
				cf * CFrame.new(1.0 * s, 0.7, 1.2),
				P.AzulNoite,
				de()
			)
		end
		Blocks.wedge(
			m,
			"Frente",
			Vector3.new(2.6, 1.4, 1),
			cf * CFrame.new(0, 2.15, -2.1) * CFrame.Angles(0, math.pi, 0),
			R,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Traseira",
			Vector3.new(2.6, 1.3, 0.25),
			cf * CFrame.new(0, 2.1, 1.3),
			R,
			de(M.Metal)
		)
		Blocks.cylX(m, "Roda", 0.6, 1.6, cf * CFrame.new(0, 0.8, -2.4), C.Pneu, de())
		Blocks.cylX(m, "Cubo", 0.7, 0.6, cf * CFrame.new(0, 0.8, -2.4), P.AmareloCuidado, de())
		Blocks.part(
			m,
			"Sucata",
			Vector3.new(1.8, 0.8, 1.6),
			cf * CFrame.new(0, 2.0, -0.3) * CFrame.Angles(0, 0.4, 0.2),
			P.LaranjaFerrugem,
			de(M.CorrodedMetal)
		)
	end
	return m
end

-- ===================================================================
-- Prensa: 4 colunas zebradas, cabeçote com cilindro hidráulico, cofre verde do lado
builders.prensa = function(folder, cf)
	local m = Blocks.model(folder, "Prensa", cf)
	if not imported(m, "prensa", cf) then
		Blocks.part(
			m,
			"Base",
			Vector3.new(12, 2, 12),
			cf * CFrame.new(0, 1, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		for _, x in { -5.6, 5.6 } do
			for _, z in { -4.6, 4.6 } do
				Blocks.part(
					m,
					"Coluna",
					Vector3.new(1.6, 12, 1.6),
					cf * CFrame.new(x, 8, z),
					P.LaranjaFerrugem,
					so(M.Metal)
				)
				for _, y in { 4, 6.5 } do
					Blocks.part(
						m,
						"Zebra",
						Vector3.new(1.7, 0.7, 1.7),
						cf * CFrame.new(x, y, z),
						P.AmareloCuidado,
						de()
					)
				end
			end
		end
		local cab = Blocks.part(
			m,
			"Cabecote",
			Vector3.new(13, 2, 11),
			cf * CFrame.new(0, 15, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		cab.CastShadow = true
		local placa = Blocks.part(
			m,
			"PlacaPrensa",
			Vector3.new(7, 1.4, 0.2),
			cf * CFrame.new(0, 15, -5.6),
			P.AmareloCuidado,
			de()
		)
		Blocks.surfaceText(placa, Enum.NormalId.Front, "PRENSA", P.AzulNoite, 30)
		Blocks.cyl(
			m,
			"Cilindro",
			3.4,
			3.2,
			cf * CFrame.new(0, 17.7, 0),
			P.VermelhoPerigo,
			so(M.Metal)
		)
		Blocks.cyl(m, "Haste", 3.2, 1.3, cf * CFrame.new(0, 12.5, 0), C.Cromado, de(M.Metal))
		Blocks.cyl(
			m,
			"Giroflex",
			0.7,
			0.8,
			cf * CFrame.new(5.6, 16.35, -4.6),
			P.VermelhoPerigo,
			de(M.Neon)
		)
		-- painel de comando
		local pc = cf * CFrame.new(7.6, 0, -5)
		Blocks.part(
			m,
			"Comando",
			Vector3.new(1.4, 3.6, 1),
			pc * CFrame.new(0, 1.8, 0),
			P.AmareloCuidado,
			so(M.Metal)
		)
		Blocks.part(
			m,
			"BotaoVerde",
			Vector3.new(0.4, 0.4, 0.1),
			pc * CFrame.new(0, 3, -0.52),
			P.VerdeGrana,
			de(M.Neon)
		)
		Blocks.part(
			m,
			"BotaoParar",
			Vector3.new(0.4, 0.4, 0.1),
			pc * CFrame.new(0, 2.4, -0.52),
			P.VermelhoPerigo,
			de(M.Neon)
		)
		-- fardos prensados
		local cores = { P.LaranjaFerrugem, P.AzulMacacao, P.CinzaAco, P.VermelhoPerigo }
		for i, v in
			{ Vector3.new(-8.4, 1, -3), Vector3.new(-8.4, 1, -0.6), Vector3.new(-8.4, 3, -1.8) }
		do
			Blocks.part(
				m,
				"Fardo",
				Vector3.new(2.2, 2, 2.2),
				cf * CFrame.new(v) * CFrame.Angles(0, i * 0.2, 0),
				cores[i],
				de(M.CorrodedMetal)
			)
		end
	end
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
		{ transparency = 0.35, collide = false }
	)
	Blocks.prompt(boca, "Press", "Prensa", "Prensar sucata", 0.3)
	-- caixa coletor ao lado (dinheiro da renda passiva): cofre verde
	local caixa = Blocks.part(
		m,
		"Caixa",
		Vector3.new(5, 4, 5),
		cf * CFrame.new(14, 2, 6),
		P.VerdeGrana,
		{ material = M.Metal }
	)
	caixa:SetAttribute("Coletor", true)
	local bb = Blocks.billboard(caixa, "R$ 0", P.VerdeGrana, 4, 60)
	bb.Name = "Valor"
	Blocks.prompt(caixa, "Collect", "Caixa", "Coletar grana", 0)
	Blocks.part(
		m,
		"PortaCofre",
		Vector3.new(3.6, 3, 0.15),
		cf * CFrame.new(14, 2.1, 3.45),
		P.VerdeEscuro,
		de(M.Metal)
	)
	Blocks.cylZ(
		m,
		"Segredo",
		0.3,
		1.2,
		cf * CFrame.new(14.6, 2.3, 3.3),
		P.AmareloCuidado,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Fenda",
		Vector3.new(2.4, 0.12, 0.6),
		cf * CFrame.new(14, 4.02, 6),
		P.AzulNoite,
		de()
	)
	return m
end

-- ===================================================================
-- Vitrine: palco, tapete vermelho, holofotes, cordão de isolamento e letreiro com lâmpadas
builders.vitrine = function(folder, cf)
	local m = Blocks.model(folder, "Vitrine", cf)
	if not imported(m, "vitrine", cf) then
		Blocks.part(
			m,
			"Palco",
			Vector3.new(24, 1.5, 12),
			cf * CFrame.new(0, 0.75, 0),
			P.BrancoGelo,
			so()
		)
		Blocks.part(
			m,
			"Degrau",
			Vector3.new(10, 0.75, 1.6),
			cf * CFrame.new(0, 0.38, -6.8),
			P.BrancoGelo,
			so()
		)
		Blocks.part(
			m,
			"Rodape",
			Vector3.new(24.1, 0.3, 12.1),
			cf * CFrame.new(0, 1.35, 0),
			P.AzulNoite,
			de()
		)
		Blocks.part(
			m,
			"TapeteVermelho",
			Vector3.new(4, 0.08, 6),
			cf * CFrame.new(0, 0.46, -10.6),
			P.VermelhoPerigo,
			de(M.Fabric)
		)
		Blocks.part(
			m,
			"TapeteVermelho",
			Vector3.new(4, 0.08, 1.6),
			cf * CFrame.new(0, 0.8, -6.8),
			P.VermelhoPerigo,
			de(M.Fabric)
		)
		Blocks.part(
			m,
			"TapeteVermelho",
			Vector3.new(22, 0.06, 2.2),
			cf * CFrame.new(0, 1.53, -4.6),
			P.VermelhoPerigo,
			de(M.Fabric)
		)
		Blocks.part(
			m,
			"Fundo",
			Vector3.new(24, 10, 1),
			cf * CFrame.new(0, 5, 6),
			P.AzulMacacao,
			so()
		)
		for _, x in { -12, 12 } do
			Blocks.part(
				m,
				"Pilastra",
				Vector3.new(1.2, 11, 1.6),
				cf * CFrame.new(x, 5.5, 5.8),
				P.AzulNoite,
				de()
			)
		end
		-- letreiro com lâmpadas
		local letreiro = Blocks.part(
			m,
			"Letreiro",
			Vector3.new(14, 2.6, 0.5),
			cf * CFrame.new(0, 8.6, 5.3),
			P.AzulNoite,
			de()
		)
		Blocks.surfaceText(letreiro, Enum.NormalId.Front, "VITRINE", P.AmareloCuidado, 30)
		for i = 0, 6 do
			for _, y in { 7.15, 10.05 } do
				Blocks.ball(
					m,
					"Lampada",
					0.45,
					cf * CFrame.new(-6.6 + i * 2.2, y, 5.1),
					C.LuzQuente,
					de(M.Neon)
				)
			end
		end
		-- holofotes
		for _, x in { -11, 11 } do
			local h = cf * CFrame.new(x, 1.5, -4.8)
			Blocks.part(
				m,
				"PosteHolofote",
				Vector3.new(0.3, 4, 0.3),
				h * CFrame.new(0, 2, 0),
				P.AzulNoite,
				de(M.Metal)
			)
			local head = h
				* CFrame.new(0, 4.2, 0)
				* CFrame.Angles(rad(-20), rad(if x < 0 then -150 else 150), 0)
			Blocks.cylZ(m, "Holofote", 1.4, 1.3, head, P.AzulNoite, de(M.Metal))
			Blocks.cylZ(
				m,
				"Lente",
				0.1,
				1.0,
				head * CFrame.new(0, 0, -0.72),
				C.LuzQuente,
				de(M.Neon)
			)
		end
		-- cordão de isolamento (deixa o meio livre)
		local postes = { -10, -3.2, 3.2, 10 }
		for _, x in postes do
			Blocks.part(
				m,
				"Pedestal",
				Vector3.new(0.25, 2.2, 0.25),
				cf * CFrame.new(x, 2.6, -5.6),
				C.Ouro,
				de(M.Metal)
			)
			Blocks.ball(m, "Bola", 0.5, cf * CFrame.new(x, 3.75, -5.6), C.Ouro, de(M.Metal))
		end
		for _, pair in { { -10, -3.2 }, { 3.2, 10 } } do
			local a = (cf * CFrame.new(pair[1], 3.3, -5.6)).Position
			local b = (cf * CFrame.new(pair[2], 3.3, -5.6)).Position
			beam(m, "Cordao", a, b, 0.2, P.VermelhoPerigo)
		end
	end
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

-- ===================================================================
-- Caminhão com cabine detalhada (caçamba basculante ou baú)
local function truck(folder: Instance, cf: CFrame, name: string, id: string, bau: boolean): Model
	local m = Blocks.model(folder, name, cf)
	if imported(m, id, cf) then
		return m
	end
	local cor = if bau then P.VermelhoPerigo else P.AzulMacacao
	local escura = cor:Lerp(Color3.new(0, 0, 0), 0.25)
	Blocks.part(
		m,
		"Chassi",
		Vector3.new(3.6, 0.8, 16),
		cf * CFrame.new(0, 1.7, -0.5),
		C.Preto,
		so(M.Metal)
	)
	-- cabine
	Blocks.part(
		m,
		"Cabine",
		Vector3.new(6, 4.4, 4.4),
		cf * CFrame.new(0, 4.3, -5.2),
		cor,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Teto",
		Vector3.new(6.2, 0.4, 4.6),
		cf * CFrame.new(0, 6.7, -5.2),
		escura,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"GiroflexBarra",
		Vector3.new(2.4, 0.35, 0.6),
		cf * CFrame.new(0, 7.05, -6.6),
		P.AmareloCuidado,
		de(M.Neon)
	)
	Blocks.part(
		m,
		"Vidro",
		Vector3.new(5.4, 1.8, 0.15),
		cf * CFrame.new(0, 5.2, -7.45),
		C.Vidro,
		de()
	)
	for _, s in { -1, 1 } do
		Blocks.part(
			m,
			"VidroLado",
			Vector3.new(0.15, 1.6, 2.4),
			cf * CFrame.new(3.05 * s, 5.2, -5.6),
			C.Vidro,
			de()
		)
		Blocks.part(
			m,
			"Retrovisor",
			Vector3.new(0.25, 0.9, 0.5),
			cf * CFrame.new(3.5 * s, 5.2, -7.1),
			C.Preto,
			de()
		)
		Blocks.part(
			m,
			"Farol",
			Vector3.new(1, 0.7, 0.15),
			cf * CFrame.new(2.3 * s, 3.3, -9.88),
			C.LuzQuente,
			de()
		)
	end
	Blocks.part(
		m,
		"Capo",
		Vector3.new(6, 2.2, 2.6),
		cf * CFrame.new(0, 3.1, -8.6),
		cor,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Grade",
		Vector3.new(3.6, 1.4, 0.15),
		cf * CFrame.new(0, 3.1, -9.9),
		P.CinzaAco,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Parachoque",
		Vector3.new(6.6, 0.7, 0.6),
		cf * CFrame.new(0, 1.8, -10),
		P.CinzaAco,
		de(M.Metal)
	)
	Blocks.cyl(m, "Escapamento", 4.4, 0.5, cf * CFrame.new(3.3, 5, -3.1), C.Cromado, de(M.Metal))
	Blocks.cylZ(m, "Tanque", 2, 1.2, cf * CFrame.new(-2.3, 1.9, -1.8), C.Cromado, de(M.Metal))
	-- rodas (traseiro com eixo duplo)
	for _, z in { -7.6, 2.8, 5.6 } do
		for _, s in { -1, 1 } do
			Blocks.cylX(m, "Roda", 1, 2.6, cf * CFrame.new(2.9 * s, 1.3, z), C.Pneu, de())
			Blocks.cylX(
				m,
				"Calota",
				1.05,
				1.1,
				cf * CFrame.new(2.9 * s, 1.3, z),
				P.CinzaAco,
				de(M.Metal)
			)
		end
	end
	if bau then
		local b = Blocks.part(
			m,
			"Bau",
			Vector3.new(7.4, 6.4, 10.4),
			cf * CFrame.new(0, 5.4, 2.4),
			P.BrancoGelo,
			so(M.Metal)
		)
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			Blocks.surfaceText(b, face, "FERRO-VELHO\nENTREGAS", P.LaranjaFerrugem, 18)
		end
		for _, z in { -5.25, 5.25 } do
			Blocks.part(
				m,
				"Friso",
				Vector3.new(7.5, 6.5, 0.2),
				cf * CFrame.new(0, 5.4, 2.4 + z),
				P.CinzaAco,
				de(M.Metal)
			)
		end
	else
		Blocks.part(
			m,
			"Cacamba",
			Vector3.new(7, 3, 10),
			cf * CFrame.new(0, 3.6, 2.4),
			P.LaranjaFerrugem,
			so(M.Metal)
		)
		for _, s in { -1, 1 } do
			for _, z in { -2.5, 0.5, 3.5 } do
				Blocks.part(
					m,
					"Nervura",
					Vector3.new(0.2, 3, 0.4),
					cf * CFrame.new(3.55 * s, 3.6, 2.4 + z),
					escura,
					de()
				)
			end
		end
		Blocks.part(
			m,
			"Carga",
			Vector3.new(5.6, 1.2, 8),
			cf * CFrame.new(0, 5.4, 2.4) * CFrame.Angles(0, 0, rad(4)),
			P.CinzaAco,
			de(M.CorrodedMetal)
		)
		Blocks.part(
			m,
			"Carga2",
			Vector3.new(3, 1, 3),
			cf * CFrame.new(1, 6.3, 3.5) * CFrame.Angles(0.2, 0.5, 0),
			P.LaranjaFerrugem,
			de(M.CorrodedMetal)
		)
	end
	return m
end

builders.caminhao = function(folder, cf)
	return truck(folder, cf, "Caminhao", "caminhao", false)
end

builders.caminhao_bau = function(folder, cf)
	return truck(folder, cf, "CaminhaoBau", "caminhao_bau", true)
end

-- ===================================================================
-- Guindaste de esteira com lança treliçada; o ímã fica em cima da pilha de sucata
builders.guindaste = function(folder, cf)
	local m = Blocks.model(folder, "Guindaste", cf)
	if imported(m, "guindaste", cf) then
		return m
	end
	local Y = P.AmareloCuidado
	for _, x in { -2.6, 2.6 } do
		Blocks.part(m, "Esteira", Vector3.new(1.8, 2, 8), cf * CFrame.new(x, 1, 0), C.Preto, so())
	end
	Blocks.cyl(m, "Giro", 1, 5, cf * CFrame.new(0, 2.5, 0), P.AzulNoite, so(M.Metal))
	-- a pilha fica em (-38,-42) e o guindaste em (-50,-50): direção local (12, 8)
	local target = Vector2.new(12, 8)
	local u = cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.atan2(target.X, target.Y), 0)
	Blocks.part(m, "Cabine", Vector3.new(2.6, 3, 3), u * CFrame.new(-1.8, 1.5, 0.2), Y, so(M.Metal))
	Blocks.part(
		m,
		"Vidro",
		Vector3.new(2.3, 1.4, 0.1),
		u * CFrame.new(-1.8, 2.1, 1.72),
		C.Vidro,
		de()
	)
	Blocks.part(m, "Motor", Vector3.new(5, 2.4, 3), u * CFrame.new(0, 1.2, -2.4), Y, so(M.Metal))
	Blocks.part(
		m,
		"Contrapeso",
		Vector3.new(5, 2, 1.2),
		u * CFrame.new(0, 1, -4.5),
		P.AzulNoite,
		so(M.Metal)
	)
	local dist = target.Magnitude
	local tipLocal = Vector3.new(0, 16, dist)
	for _, x in { -0.6, 0.6 } do
		beam(
			m,
			"Lanca",
			(u * CFrame.new(x + 0.8, 1.5, 1.4)).Position,
			(u * CFrame.new(x * 0.4, tipLocal.Y, tipLocal.Z)).Position,
			0.45,
			Y
		)
	end
	for i = 1, 4 do
		local t = i / 5
		local a = (u * CFrame.new(0.2, 1.5 + (tipLocal.Y - 1.5) * t, 1.4 + (tipLocal.Z - 1.4) * t)).Position
		local b = (u * CFrame.new(
			0.2,
			1.5 + (tipLocal.Y - 1.5) * (t + 0.12),
			1.4 + (tipLocal.Z - 1.4) * (t + 0.12)
		)).Position
		beam(m, "Trelica", a + Vector3.new(0, 0.6, 0), b - Vector3.new(0, 0.6, 0), 0.2, P.AzulNoite)
	end
	local tip = u * CFrame.new(tipLocal)
	Blocks.cylX(m, "Roldana", 0.6, 1.2, tip, P.AzulNoite, de(M.Metal))
	local ima = 9.5
	local drop = tip.Position.Y - (cf.Position.Y + ima)
	Blocks.part(
		m,
		"Cabo",
		Vector3.new(0.2, drop, 0.2),
		tip * CFrame.new(0, -drop / 2, 0),
		P.AzulNoite,
		de()
	)
	Blocks.cyl(m, "Ima", 1, 4, tip * CFrame.new(0, -drop - 0.5, 0), P.VermelhoPerigo, de(M.Metal))
	Blocks.cyl(m, "AroIma", 0.3, 4.3, tip * CFrame.new(0, -drop - 0.9, 0), P.AzulNoite, de(M.Metal))
	return m
end

-- ===================================================================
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
	local function tela(scf: CFrame, x: number, len: number)
		Blocks.part(
			m,
			"Tela",
			Vector3.new(len, 6, 0.2),
			scf * CFrame.new(x, 3.4, 0),
			P.CinzaAco,
			{ material = M.DiamondPlate, transparency = 0.45, deco = true, shadow = false }
		)
		Blocks.cylX(m, "Corrimao", len, 0.35, scf * CFrame.new(x, 6.5, 0), P.CinzaAco, de(M.Metal))
		Blocks.part(
			m,
			"Arame",
			Vector3.new(len, 0.1, 0.1),
			scf * CFrame.new(x, 7.4, 0),
			P.AzulNoite,
			de()
		)
	end
	for i, s in sides do
		local scf = origin * s[1] * CFrame.Angles(0, math.rad(s[2]), 0)
		-- deixa o vão do portão na frente
		if i == 1 then
			for _, x in { -36, 36 } do
				tela(scf, x, 46)
			end
		else
			tela(scf, 0, 118)
		end
		for x = -56, 56, 14 do
			if not (i == 1 and math.abs(x) < 12) then
				Blocks.part(
					m,
					"Mourao",
					Vector3.new(0.8, 7.8, 0.8),
					scf * CFrame.new(x, 3.9, 0),
					P.LaranjaFerrugem,
					so()
				)
			end
		end
	end
	-- placa de aviso na frente
	local aviso = Blocks.part(
		m,
		"Aviso",
		Vector3.new(5, 2.4, 0.15),
		origin * CFrame.new(22, 4, -half - 0.2),
		P.AmareloCuidado,
		de()
	)
	Blocks.surfaceText(aviso, Enum.NormalId.Front, "CUIDADO\nCÃO BRAVO", P.AzulNoite, 30)
	return m
end

-- ===================================================================
-- Bancada de conserto: armário de gavetas, esmeril, latas de tinta, estante e luz fluorescente
builders.conserto = function(folder, cf)
	local m = Blocks.model(folder, "BancadaConserto", cf)
	if not imported(m, "conserto", cf) then
		Blocks.part(
			m,
			"Tampo",
			Vector3.new(12, 0.6, 7),
			cf * CFrame.new(0, 3.7, 0),
			P.VerdeEscuro,
			so(M.Metal)
		)
		Blocks.part(
			m,
			"Base",
			Vector3.new(11, 3.2, 6),
			cf * CFrame.new(0, 1.8, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		for _, y in { 1.2, 2.2, 3.0 } do
			Blocks.part(
				m,
				"Gaveta",
				Vector3.new(10.4, 0.1, 6.05),
				cf * CFrame.new(0, y, 0),
				P.CinzaAco,
				de()
			)
		end
		-- esmeril (lixadeira)
		local e = cf * CFrame.new(-4.2, 4, 1.4)
		Blocks.part(
			m,
			"BaseEsmeril",
			Vector3.new(1.6, 0.4, 1.2),
			e * CFrame.new(0, 0.2, 0),
			P.AzulNoite,
			de()
		)
		Blocks.cylX(
			m,
			"Lixadeira",
			1.6,
			1.2,
			e * CFrame.new(0, 1, 0),
			P.AmareloCuidado,
			de(M.Metal)
		)
		for _, x in { -1.05, 1.05 } do
			Blocks.cylX(m, "Disco", 0.25, 1.7, e * CFrame.new(x, 1, 0), P.CinzaAco, de(M.Metal))
		end
		-- latas de tinta
		local cores = { P.RoxoEspecial, P.VermelhoPerigo, P.AzulMacacao }
		for i, c in cores do
			Blocks.cyl(m, "LataTinta", 1.1, 1, cf * CFrame.new(2.4 + i * 1.15, 4.55, 2.2), c, de())
		end
		Blocks.cyl(m, "Spray", 1.4, 0.45, cf * CFrame.new(3.4, 4.7, 0.6), P.AmareloCuidado, de())
		Blocks.cyl(m, "Respingo", 0.04, 2.2, cf * CFrame.new(-6.5, 0.42, -3), P.RoxoEspecial, de())
		Blocks.cyl(m, "Respingo", 0.04, 1.4, cf * CFrame.new(5.5, 0.42, -4), P.AzulMacacao, de())
		-- estante no fundo com luz
		for _, x in { -5.6, 5.6 } do
			Blocks.part(
				m,
				"Montante",
				Vector3.new(0.4, 8.4, 0.4),
				cf * CFrame.new(x, 4.2, 4),
				P.AzulNoite,
				so(M.Metal)
			)
		end
		for _, y in { 5.6, 7.4 } do
			Blocks.part(
				m,
				"Prateleira",
				Vector3.new(11.6, 0.25, 1.2),
				cf * CFrame.new(0, y, 4),
				C.MadeiraEscura,
				de(M.Wood)
			)
		end
		for i = 0, 3 do
			Blocks.part(
				m,
				"Peca",
				Vector3.new(1.2, 1, 0.9),
				cf * CFrame.new(-4 + i * 2.6, 6.25, 4),
				cores[(i % 3) + 1]:Lerp(P.CinzaAco, 0.4),
				de(M.Metal)
			)
		end
		Blocks.part(
			m,
			"Fluorescente",
			Vector3.new(9, 0.25, 0.4),
			cf * CFrame.new(0, 8.1, 3.3),
			P.BrancoGelo,
			de(M.Neon)
		)
	end
	local area = Blocks.part(
		m,
		"Area",
		Vector3.new(6, 0.2, 5),
		cf * CFrame.new(0, 4.1, 0),
		P.VerdeGrana,
		{ transparency = 0.6, collide = false }
	)
	Blocks.prompt(area, "OpenRepair", "Bancada de Conserto", "Consertar peças", 0, "Repair")
	return m
end

-- ===================================================================
builders.ferro_solda = function(folder, cf)
	local m = Blocks.model(folder, "FerroSolda", cf)
	if imported(m, "ferro_solda", cf) then
		return m
	end
	Blocks.part(
		m,
		"Carrinho",
		Vector3.new(2.4, 0.3, 3.2),
		cf * CFrame.new(0, 0.7, 0),
		P.AzulNoite,
		so(M.Metal)
	)
	for _, s in { -1, 1 } do
		Blocks.cylX(m, "Roda", 0.4, 1, cf * CFrame.new(1.35 * s, 0.5, 1.2), C.Pneu, de())
	end
	Blocks.part(
		m,
		"Maquina",
		Vector3.new(2.2, 1.8, 1.6),
		cf * CFrame.new(0, 1.75, -0.6),
		P.AzulMacacao,
		so(M.Metal)
	)
	Blocks.cylZ(m, "Dial", 0.1, 0.8, cf * CFrame.new(0.4, 1.9, -1.42), P.BrancoGelo, de())
	Blocks.part(
		m,
		"Led",
		Vector3.new(0.3, 0.3, 0.1),
		cf * CFrame.new(-0.6, 2.2, -1.42),
		P.VermelhoPerigo,
		de(M.Neon)
	)
	for i, c in { P.VermelhoPerigo, P.VerdeEscuro } do
		local x = if i == 1 then -0.6 else 0.6
		Blocks.cyl(m, "Cilindro", 3.8, 1, cf * CFrame.new(x, 2.75, 0.9), c, so(M.Metal))
		Blocks.cyl(m, "Valvula", 0.5, 0.5, cf * CFrame.new(x, 4.9, 0.9), P.CinzaAco, de(M.Metal))
	end
	Blocks.part(
		m,
		"Mascara",
		Vector3.new(1, 1.2, 0.4),
		cf * CFrame.new(0, 3.25, -0.6) * CFrame.Angles(rad(-70), 0, 0),
		C.Preto,
		de()
	)
	Blocks.part(
		m,
		"Tocha",
		Vector3.new(0.35, 0.35, 2.4),
		cf * CFrame.new(1.5, 1.6, -1.6) * CFrame.Angles(rad(-20), 0, 0),
		P.CinzaAco,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Faisca",
		Vector3.new(0.4, 0.4, 0.4),
		cf * CFrame.new(1.5, 1.2, -2.8),
		P.AmareloCuidado,
		de(M.Neon)
	)
	return m
end

-- ===================================================================
builders.retifica = function(folder, cf)
	local m = Blocks.model(folder, "Retifica", cf)
	if imported(m, "retifica", cf) then
		return m
	end
	for _, x in { -2.6, 2.6 } do
		Blocks.part(
			m,
			"Armario",
			Vector3.new(1.8, 3, 2.2),
			cf * CFrame.new(x, 1.5, 0),
			P.AzulNoite,
			so(M.Metal)
		)
	end
	Blocks.part(
		m,
		"Barramento",
		Vector3.new(7.4, 0.8, 2),
		cf * CFrame.new(0, 3.4, 0),
		P.CinzaAco,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Corpo",
		Vector3.new(2.2, 2.4, 2.2),
		cf * CFrame.new(-2.6, 5, 0),
		P.AzulMacacao,
		so(M.Metal)
	)
	Blocks.cylX(m, "Placa", 0.6, 1.8, cf * CFrame.new(-1.2, 5, 0), P.CinzaAco, de(M.Metal))
	Blocks.cylX(m, "Peca", 2.6, 0.5, cf * CFrame.new(0.7, 5, 0), P.LaranjaFerrugem, de(M.Metal))
	Blocks.part(
		m,
		"Contraponto",
		Vector3.new(1.2, 1.5, 1.6),
		cf * CFrame.new(2.6, 4.55, 0),
		P.AzulMacacao,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Carro",
		Vector3.new(1.4, 0.6, 1.8),
		cf * CFrame.new(0.6, 4.1, -0.3),
		P.AmareloCuidado,
		de(M.Metal)
	)
	Blocks.cylX(m, "Disco", 0.5, 3, cf * CFrame.new(-4, 5, 0), P.CinzaAco, de(M.Metal))
	Blocks.part(
		m,
		"Luz",
		Vector3.new(4, 0.3, 0.3),
		cf * CFrame.new(0, 6.6, 0.9),
		P.VerdeGrana,
		de(M.Neon)
	)
	Blocks.part(
		m,
		"HasteLuz",
		Vector3.new(0.2, 2.8, 0.2),
		cf * CFrame.new(-2, 5.2, 0.9),
		P.AzulNoite,
		de()
	)
	return m
end

-- ===================================================================
-- Esteira: corpo, lona, guarda-corpos amarelos, roletes, funil e motor
builders.esteira_1 = function(folder, cf)
	local m = Blocks.model(folder, "Esteira", cf)
	if not imported(m, "esteira_1", cf) then
		Blocks.part(
			m,
			"Esteira",
			Vector3.new(5, 1.5, 50),
			cf * CFrame.new(0, 1.5, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		for _, s in { -1, 1 } do
			Blocks.part(
				m,
				"Guarda",
				Vector3.new(0.35, 0.9, 50),
				cf * CFrame.new(2.6 * s, 2.7, 0),
				P.AmareloCuidado,
				de(M.Metal)
			)
		end
		for _, z in { -25, 25 } do
			Blocks.cylX(m, "Rolete", 4.6, 1.7, cf * CFrame.new(0, 1.65, z), P.CinzaAco, de(M.Metal))
		end
		for z = -20, 20, 10 do
			Blocks.part(
				m,
				"Suporte",
				Vector3.new(4.6, 0.8, 0.6),
				cf * CFrame.new(0, 0.4, z),
				P.AmareloCuidado,
				de(M.Metal)
			)
		end
		-- funil no começo (perto da pilha)
		for _, s in { -1, 1 } do
			Blocks.wedge(
				m,
				"Funil",
				Vector3.new(5.6, 2, 1.6),
				cf
					* CFrame.new(0, 3.5, -21 + 2.2 * s)
					* CFrame.Angles(0, if s > 0 then 0 else math.pi, 0),
				P.LaranjaFerrugem,
				de(M.Metal)
			)
		end
		Blocks.part(
			m,
			"Motor",
			Vector3.new(1.6, 1.6, 2),
			cf * CFrame.new(3.4, 1.3, -24),
			P.VermelhoPerigo,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"LedMotor",
			Vector3.new(0.3, 0.3, 0.1),
			cf * CFrame.new(3.4, 1.7, -25.05),
			P.VerdeGrana,
			de(M.Neon)
		)
	end
	local lona = Blocks.part(
		m,
		"Lona",
		Vector3.new(4, 0.2, 50),
		cf * CFrame.new(0, 2.35, 0),
		P.CinzaAco,
		{ material = M.Fabric }
	)
	lona:SetAttribute("Conveyor", true)
	return m
end

-- ===================================================================
-- Prensa hidráulica: pórtico com 2 cilindros vermelhos, tanque amarelo e esteira de alimentação
builders.prensa_hidraulica = function(folder, cf)
	local m = Blocks.model(folder, "PrensaHidraulica", cf)
	if not imported(m, "prensa_hidraulica", cf) then
		local c = cf * CFrame.new(1, 0, 0)
		Blocks.part(
			m,
			"Base",
			Vector3.new(8, 1.6, 8),
			c * CFrame.new(0, 0.8, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		for _, x in { -3.6, 3.6 } do
			Blocks.part(
				m,
				"Lateral",
				Vector3.new(0.8, 9, 7),
				c * CFrame.new(x, 5.6, 0),
				P.AzulMacacao,
				so(M.Metal)
			)
		end
		Blocks.part(
			m,
			"Topo",
			Vector3.new(8.4, 1.4, 7.4),
			c * CFrame.new(0, 10.8, 0),
			P.AzulMacacao,
			so(M.Metal)
		)
		for _, x in { -1.6, 1.6 } do
			Blocks.cyl(
				m,
				"Cilindro",
				3,
				1.8,
				c * CFrame.new(x, 13, 0),
				P.VermelhoPerigo,
				so(M.Metal)
			)
			Blocks.cyl(m, "Haste", 2.6, 0.7, c * CFrame.new(x, 8.8, 0), C.Cromado, de(M.Metal))
		end
		Blocks.part(
			m,
			"Pistao",
			Vector3.new(6.2, 1, 6),
			c * CFrame.new(0, 7, 0),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.stripe(m, c * CFrame.new(0, 1.62, -3.7), 8, 0.6)
		Blocks.part(
			m,
			"Fardo",
			Vector3.new(4, 2.4, 4),
			c * CFrame.new(0, 2.8, 0),
			P.LaranjaFerrugem,
			de(M.CorrodedMetal)
		)
		-- tanque de óleo
		Blocks.part(
			m,
			"Tanque",
			Vector3.new(2.6, 3, 4),
			c * CFrame.new(5.8, 1.5, 0),
			P.AmareloCuidado,
			so(M.Metal)
		)
		beam(
			m,
			"Mangueira",
			(c * CFrame.new(5.8, 3, -1)).Position,
			(c * CFrame.new(1.6, 14.4, -0.4)).Position,
			0.3,
			C.Preto
		)
		beam(
			m,
			"Mangueira",
			(c * CFrame.new(5.8, 3, 1)).Position,
			(c * CFrame.new(-1.6, 14.4, 0.4)).Position,
			0.3,
			C.Preto
		)
		Blocks.cyl(
			m,
			"Giroflex",
			0.6,
			0.7,
			c * CFrame.new(3.6, 11.8, -3),
			P.AmareloCuidado,
			de(M.Neon)
		)
	end
	-- esteira de alimentação (paralela à Esteira 1, termina na boca da prensa)
	Blocks.part(
		m,
		"Esteira2",
		Vector3.new(4, 1.5, 28),
		cf * CFrame.new(-1, 1.5, -19),
		P.AzulNoite,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Lona2",
		Vector3.new(3.4, 0.2, 28),
		cf * CFrame.new(-1, 2.35, -19),
		P.CinzaAco,
		de(M.Fabric)
	)
	for _, s in { -1, 1 } do
		Blocks.part(
			m,
			"Guarda2",
			Vector3.new(0.3, 0.8, 28),
			cf * CFrame.new(-1 + 2.1 * s, 2.7, -19),
			P.AmareloCuidado,
			de(M.Metal)
		)
	end
	return m
end

-- ===================================================================
builders.ajudante = function(folder, cf)
	-- vira de frente pra bancada de desmanche (que fica em (-12, 0, +2) relativo)
	local look = CFrame.lookAt(cf.Position, (cf * CFrame.new(-12, 0, 2)).Position)
	local m = Blocks.model(folder, "Ajudante", look)
	local b = look
	local A = P.AzulMacacao
	if not imported(m, "ajudante", b) then
		for _, x in { -0.5, 0.5 } do
			Blocks.part(
				m,
				"Bota",
				Vector3.new(0.95, 0.5, 1.2),
				b * CFrame.new(x, 0.65, -0.1),
				C.Preto,
				de()
			)
			Blocks.part(
				m,
				"Perna",
				Vector3.new(0.9, 1.8, 0.9),
				b * CFrame.new(x, 1.8, 0),
				A,
				so(M.Fabric)
			)
		end
		Blocks.part(m, "Tronco", Vector3.new(2, 2, 1), b * CFrame.new(0, 3.7, 0), A, so(M.Fabric))
		Blocks.part(
			m,
			"Cinto",
			Vector3.new(2.05, 0.3, 1.05),
			b * CFrame.new(0, 2.85, 0),
			C.Preto,
			de()
		)
		Blocks.part(
			m,
			"Bolso",
			Vector3.new(0.7, 0.6, 0.05),
			b * CFrame.new(0.45, 4.1, -0.52),
			P.AmareloCuidado,
			de()
		)
		for _, x in { -1.45, 1.45 } do
			Blocks.part(
				m,
				"Braco",
				Vector3.new(0.85, 1.9, 0.9),
				b * CFrame.new(x, 3.7, 0),
				A,
				de(M.Fabric)
			)
			Blocks.part(
				m,
				"Luva",
				Vector3.new(0.85, 0.5, 0.9),
				b * CFrame.new(x, 2.55, 0),
				P.AmareloCuidado,
				de()
			)
		end
		Blocks.part(
			m,
			"Chave",
			Vector3.new(0.25, 0.25, 1.8),
			b * CFrame.new(1.45, 2.5, -0.9),
			P.CinzaAco,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Bigode",
			Vector3.new(0.8, 0.2, 0.1),
			b * CFrame.new(0, 4.95, -0.62),
			C.Preto,
			de()
		)
		for _, x in { -0.28, 0.28 } do
			Blocks.part(
				m,
				"Olho",
				Vector3.new(0.15, 0.22, 0.05),
				b * CFrame.new(x, 5.35, -0.61),
				C.Preto,
				de()
			)
		end
		Blocks.part(
			m,
			"Capacete",
			Vector3.new(1.45, 0.6, 1.45),
			b * CFrame.new(0, 6.05, 0),
			P.AmareloCuidado,
			de()
		)
		Blocks.part(
			m,
			"Aba",
			Vector3.new(1.6, 0.15, 1.9),
			b * CFrame.new(0, 5.8, -0.2),
			P.AmareloCuidado,
			de()
		)
	end
	local cab = Blocks.part(
		m,
		"Cabeca",
		Vector3.new(1.2, 1.2, 1.2),
		b * CFrame.new(0, 5.3, 0),
		C.Pele,
		so()
	)
	local bb = Blocks.billboard(cab, "Ajudante", P.AmareloCuidado, 2, 50)
	bb.Name = "Status"
	return m
end

-- ===================================================================
-- Galpão: piso de concreto, pilares laranja, treliças, telhado de zinco azul (duas águas),
-- ventilador de teto e letreiro pintado com o nome do dono.
builders.galpao = function(folder, cf, ownerName)
	local m = Blocks.model(folder, "Galpao", cf)
	Blocks.part(
		m,
		"Piso",
		Vector3.new(60, 0.2, 40),
		cf * CFrame.new(0, 0.48, 0),
		P.ConcretoClaro,
		{ collide = false, material = M.Concrete, shadow = false }
	)
	if imported(m, "galpao", cf) then
		return m
	end
	-- faixas de segurança no piso
	for _, z in { -19.6, 19.6 } do
		Blocks.part(
			m,
			"FaixaPiso",
			Vector3.new(60, 0.05, 0.6),
			cf * CFrame.new(0, 0.6, z),
			P.AmareloCuidado,
			de()
		)
	end
	for _, x in { -29.6, 29.6 } do
		Blocks.part(
			m,
			"FaixaPiso",
			Vector3.new(0.6, 0.05, 40),
			cf * CFrame.new(x, 0.6, 0),
			P.AmareloCuidado,
			de()
		)
	end
	-- pilares (o do meio só na esquerda, a direita tem o dinamômetro)
	local pilares = {
		Vector2.new(-29, -19),
		Vector2.new(29, -19),
		Vector2.new(-29, 19),
		Vector2.new(29, 19),
		Vector2.new(-29, 0),
	}
	for _, p in pilares do
		Blocks.part(
			m,
			"Pilar",
			Vector3.new(1.2, 16, 1.6),
			cf * CFrame.new(p.X, 8, p.Y),
			P.LaranjaFerrugem,
			so(M.Metal)
		)
		Blocks.part(
			m,
			"BasePilar",
			Vector3.new(2, 0.6, 2.4),
			cf * CFrame.new(p.X, 0.7, p.Y),
			C.Concreto,
			de(M.Concrete)
		)
	end
	for _, z in { -19, 19 } do
		Blocks.part(
			m,
			"Viga",
			Vector3.new(60, 1, 1),
			cf * CFrame.new(0, 16, z),
			P.LaranjaFerrugem,
			de(M.Metal)
		)
	end
	-- telhado duas águas (cumeeira no eixo X)
	local slope = rad(12)
	local half = 21.5
	local rise = math.tan(slope) * half
	for _, s in { -1, 1 } do
		local roof = cf
			* CFrame.new(0, 16.6 + rise / 2, s * half / 2)
			* CFrame.Angles(s * slope, 0, 0)
		Blocks.part(
			m,
			"Telhado",
			Vector3.new(63, 0.6, half / math.cos(slope) + 0.6),
			roof,
			P.AzulMacacao,
			so(M.Metal)
		)
		for k = -2, 2 do
			Blocks.part(
				m,
				"Onda",
				Vector3.new(63, 0.3, 0.8),
				roof * CFrame.new(0, 0.42, k * 4.2),
				P.AzulMacacao:Lerp(P.BrancoGelo, 0.18),
				de(M.Metal)
			)
		end
	end
	Blocks.part(
		m,
		"Cumeeira",
		Vector3.new(63.4, 0.8, 1.6),
		cf * CFrame.new(0, 17 + rise, 0),
		P.AzulNoite,
		de(M.Metal)
	)
	-- treliças nas pontas
	for _, x in { -29, 29 } do
		local base = cf * CFrame.new(x, 16, 0)
		Blocks.part(m, "Banzo", Vector3.new(0.6, 0.6, 38), base, P.LaranjaFerrugem, de(M.Metal))
		local top = (base * CFrame.new(0, rise + 0.4, 0)).Position
		Blocks.part(
			m,
			"Pendural",
			Vector3.new(0.5, rise, 0.5),
			base * CFrame.new(0, rise / 2, 0),
			P.LaranjaFerrugem,
			de(M.Metal)
		)
		for _, s in { -1, 1 } do
			beam(
				m,
				"Diagonal",
				(base * CFrame.new(0, 0, s * 10)).Position,
				top,
				0.45,
				P.LaranjaFerrugem
			)
		end
	end
	-- ventilador de teto (o cliente pode girar "Ventilador")
	local fan = cf * CFrame.new(0, 13.6, 0)
	Blocks.part(
		m,
		"HasteVentilador",
		Vector3.new(0.3, 3.4 + rise, 0.3),
		fan * CFrame.new(0, (3.4 + rise) / 2, 0),
		P.AzulNoite,
		de()
	)
	local vent = Blocks.cyl(m, "Ventilador", 0.5, 1.4, fan, P.AzulNoite, de(M.Metal))
	vent:SetAttribute("Spin", true)
	for _, a in { 0, 90 } do
		Blocks.part(
			m,
			"Pa",
			Vector3.new(9, 0.15, 1.1),
			fan * CFrame.Angles(0, rad(a + 20), 0),
			P.BrancoGelo,
			de()
		)
	end
	-- luminárias penduradas
	for _, x in { -15, 15 } do
		local l = cf * CFrame.new(x, 0, -8)
		Blocks.part(
			m,
			"Fio",
			Vector3.new(0.1, 3, 0.1),
			l * CFrame.new(0, 15 + rise * 0.6, 0),
			C.Preto,
			de()
		)
		Blocks.part(
			m,
			"Cupula",
			Vector3.new(2, 0.8, 2),
			l * CFrame.new(0, 13.2 + rise * 0.6, 0),
			P.AmareloCuidado,
			de()
		)
		Blocks.part(
			m,
			"Lampada",
			Vector3.new(1.2, 0.15, 1.2),
			l * CFrame.new(0, 12.75 + rise * 0.6, 0),
			C.LuzQuente,
			de(M.Neon)
		)
	end
	-- letreiro pintado na viga da frente
	local placa = Blocks.part(
		m,
		"Letreiro",
		Vector3.new(26, 3, 0.4),
		cf * CFrame.new(0, 14, -19.8),
		P.AzulNoite,
		de()
	)
	local nome = if ownerName ~= ""
		then `FERRO-VELHO DO {string.upper(ownerName)}`
		else "FERRO-VELHO"
	Blocks.surfaceText(placa, Enum.NormalId.Front, nome, P.AmareloCuidado, 25)
	return m
end

-- ===================================================================
-- Dinamômetro: rolos com moldura amarela, painel com mostrador e exaustor
builders.dinamometro = function(folder, cf)
	local m = Blocks.model(folder, "Dinamometro", cf)
	if not imported(m, "dinamometro", cf) then
		Blocks.part(
			m,
			"Base",
			Vector3.new(14, 0.6, 20),
			cf * CFrame.new(0, 0.7, 0),
			P.AzulNoite,
			so(M.DiamondPlate)
		)
		Blocks.stripe(m, cf * CFrame.new(0, 0.95, -9.6), 14, 0.8)
		for _, z in { -5, 5 } do
			Blocks.cylX(m, "Rolo", 10, 2, cf * CFrame.new(0, 1.1, z), P.CinzaAco, de(M.Metal))
			for _, dz in { -1.4, 1.4 } do
				Blocks.part(
					m,
					"MolduraRolo",
					Vector3.new(11, 0.3, 0.4),
					cf * CFrame.new(0, 1.1, z + dz),
					P.AmareloCuidado,
					de(M.Metal)
				)
			end
		end
		for _, x in { -3, 3 } do
			Blocks.wedge(
				m,
				"Calco",
				Vector3.new(1.4, 0.8, 1.2),
				cf * CFrame.new(x, 1.4, 7.2) * CFrame.Angles(0, math.pi, 0),
				P.AmareloCuidado,
				de()
			)
		end
		-- painel/mostrador (de frente pro carro, olhando pra -Z)
		local t = cf * CFrame.new(0, 0, 10.5)
		for _, x in { -3.4, 3.4 } do
			Blocks.part(
				m,
				"PeTela",
				Vector3.new(0.5, 3, 0.5),
				t * CFrame.new(x, 1.9, 0),
				P.CinzaAco,
				de(M.Metal)
			)
		end
		Blocks.part(
			m,
			"Bezel",
			Vector3.new(8.6, 5.6, 0.6),
			t * CFrame.new(0, 5.5, 0.1),
			P.CinzaAco,
			so(M.Metal)
		)
		Blocks.cylZ(m, "Mostrador", 0.1, 3.6, t * CFrame.new(-1.8, 5.5, -0.35), P.BrancoGelo, de())
		Blocks.part(
			m,
			"Agulha",
			Vector3.new(0.15, 1.6, 0.05),
			t * CFrame.new(-1.5, 5.9, -0.42) * CFrame.Angles(0, 0, rad(-35)),
			P.VermelhoPerigo,
			de()
		)
		for i, c in { P.VerdeGrana, P.AmareloCuidado, P.VermelhoPerigo } do
			Blocks.part(
				m,
				"Led",
				Vector3.new(0.9, 0.4, 0.05),
				t * CFrame.new(1.2 + i * 1, 6.6, -0.35),
				c,
				de(M.Neon)
			)
		end
		-- exaustor na frente
		local ex = cf * CFrame.new(-4.5, 0, -12)
		Blocks.part(
			m,
			"PeExaustor",
			Vector3.new(0.4, 2.4, 0.4),
			ex * CFrame.new(0, 1.6, 0),
			P.AzulNoite,
			de()
		)
		Blocks.cylZ(m, "Exaustor", 1, 3.4, ex * CFrame.new(0, 3.8, 0), P.CinzaAco, so(M.Metal))
		for _, a in { 0, 90 } do
			Blocks.part(
				m,
				"PaExaustor",
				Vector3.new(2.8, 0.4, 0.1),
				ex * CFrame.new(0, 3.8, -0.56) * CFrame.Angles(0, 0, rad(a + 45)),
				P.AzulNoite,
				de()
			)
		end
	end
	local tela = Blocks.part(
		m,
		"Tela",
		Vector3.new(8, 5, 0.5),
		cf * CFrame.new(0, 5.5, 10.6),
		P.AzulNoite,
		so()
	)
	Blocks.billboard(tela, "+5 NOTA", P.VerdeGrana, 4, 60)
	return m
end

-- ===================================================================
builders.vitrine_grande = function(folder, cf)
	local m = Blocks.model(folder, "VitrineGrande", cf)
	if imported(m, "vitrine_grande", cf) then
		return m
	end
	Blocks.part(
		m,
		"Extensao",
		Vector3.new(30, 1.2, 4),
		cf * CFrame.new(0, 0.6, 0),
		P.BrancoGelo,
		so()
	)
	Blocks.part(
		m,
		"Rodape",
		Vector3.new(30.1, 0.3, 4.1),
		cf * CFrame.new(0, 1.05, 0),
		P.AmareloCuidado,
		de()
	)
	Blocks.part(
		m,
		"TapeteVermelho",
		Vector3.new(4, 0.06, 4),
		cf * CFrame.new(0, 1.22, 0),
		P.VermelhoPerigo,
		de(M.Fabric)
	)
	for i, x in { -13, -6.5, 6.5, 13 } do
		local h = cf * CFrame.new(x, 1.2, -0.8)
		Blocks.part(
			m,
			"PosteHolofote",
			Vector3.new(0.3, 3, 0.3),
			h * CFrame.new(0, 1.5, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		local head = h
			* CFrame.new(0, 3.2, 0)
			* CFrame.Angles(rad(35), rad(if i <= 2 then 160 else 200), 0)
		Blocks.cylZ(m, "Holofote", 1.2, 1.1, head, P.AzulNoite, de(M.Metal))
		Blocks.cylZ(m, "Lente", 0.1, 0.85, head * CFrame.new(0, 0, -0.62), C.LuzQuente, de(M.Neon))
	end
	-- pórtico VIP
	for _, x in { -15.6, 15.6 } do
		Blocks.part(
			m,
			"Torre",
			Vector3.new(1, 8, 1),
			cf * CFrame.new(x, 4, 0),
			P.AzulNoite,
			so(M.Metal)
		)
		for y = 2, 7, 1.6 do
			Blocks.ball(m, "Lampada", 0.4, cf * CFrame.new(x, y, -0.55), C.LuzQuente, de(M.Neon))
		end
	end
	local vip = Blocks.part(
		m,
		"PlacaVip",
		Vector3.new(9, 1.8, 0.3),
		cf * CFrame.new(0, 8.6, 1.6),
		P.RoxoEspecial,
		de()
	)
	Blocks.surfaceText(vip, Enum.NormalId.Front, "★ VIP ★", P.AmareloCuidado, 30)
	for _, x in { -4, 4 } do
		Blocks.part(
			m,
			"HastePlaca",
			Vector3.new(0.3, 7.4, 0.3),
			cf * CFrame.new(x, 4.7, 1.7),
			P.AzulNoite,
			de()
		)
	end
	return m
end

-- ===================================================================
-- Oficina Neon: fachadas de tijolo com janelas, tubos de neon finos e letreiro com o nome
builders.oficina_neon = function(folder, cf, ownerName)
	local m = Blocks.model(folder, "OficinaNeon", cf)
	if imported(m, "oficina_neon", cf) then
		return m
	end
	for _, s in { -1, 1 } do
		local f = cf * CFrame.new(28 * s, 0, 0)
		Blocks.part(
			m,
			"Fachada",
			Vector3.new(20, 14, 2),
			f * CFrame.new(0, 7, 0),
			C.Tijolo,
			so(M.Brick)
		)
		Blocks.part(
			m,
			"Cornija",
			Vector3.new(20.8, 1, 2.6),
			f * CFrame.new(0, 14.3, 0),
			P.AzulNoite,
			de()
		)
		Blocks.part(
			m,
			"Rodape",
			Vector3.new(20.4, 1.2, 2.3),
			f * CFrame.new(0, 1, 0),
			C.Concreto,
			de(M.Concrete)
		)
		for _, x in { -5, 5 } do
			Blocks.part(
				m,
				"Janela",
				Vector3.new(4.4, 4.4, 2.1),
				f * CFrame.new(x, 7.5, 0),
				P.AzulNoite,
				de()
			)
			Blocks.part(
				m,
				"Vidro",
				Vector3.new(3.8, 3.8, 2.15),
				f * CFrame.new(x, 7.5, 0),
				C.Vidro,
				de()
			)
		end
		Blocks.part(
			m,
			"NeonFachada",
			Vector3.new(20, 0.3, 0.3),
			f * CFrame.new(0, 13.5, -1.15),
			if s < 0 then C.Rosa else C.Ciano,
			de(M.Neon)
		)
	end
	local open = Blocks.part(
		m,
		"Aberto",
		Vector3.new(3, 1.2, 0.1),
		cf * CFrame.new(-23, 7.5, -1.1),
		P.AzulNoite,
		de()
	)
	Blocks.surfaceText(open, Enum.NormalId.Front, "ABERTO", C.Rosa, 40)
	-- letreiro
	for _, x in { -15.5, 15.5 } do
		Blocks.part(
			m,
			"Suporte",
			Vector3.new(0.6, 20.5, 0.6),
			cf * CFrame.new(x, 10.25, 0.8),
			P.AzulNoite,
			so(M.Metal)
		)
	end
	local placa = Blocks.part(
		m,
		"Letreiro",
		Vector3.new(30, 4.6, 0.6),
		cf * CFrame.new(0, 18, 0),
		P.AzulNoite,
		de()
	)
	placa.CastShadow = true
	for _, y in { -2.4, 2.4 } do
		Blocks.part(
			m,
			"TuboNeon",
			Vector3.new(30.4, 0.3, 0.3),
			cf * CFrame.new(0, 18 + y, -0.35),
			C.Rosa,
			de(M.Neon)
		)
	end
	for _, x in { -15.1, 15.1 } do
		Blocks.part(
			m,
			"TuboNeon",
			Vector3.new(0.3, 5, 0.3),
			cf * CFrame.new(x, 18, -0.35),
			C.Rosa,
			de(M.Neon)
		)
	end
	local nome = if ownerName ~= ""
		then `★ OFICINA DO {string.upper(ownerName)} ★`
		else "★ OFICINA ★"
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local t = Blocks.surfaceText(placa, face, nome, C.Ciano, 25)
		local sg = t:FindFirstAncestorOfClass("SurfaceGui")
		if sg then
			sg.LightInfluence = 0
			sg.Brightness = 2
		end
	end
	return m
end

-- ===================================================================
-- Pista de teste: asfalto, zebras, linha de chegada quadriculada, pórtico com semáforo
-- e arquibancada pequena do lado de dentro.
builders.pista = function(folder, cf)
	local m = Blocks.model(folder, "PistaTeste", cf)
	Blocks.part(
		m,
		"Asfalto",
		Vector3.new(10, 0.2, 100),
		cf * CFrame.new(0, 0.5, 0),
		C.Asfalto,
		{ deco = true, shadow = false }
	)
	if imported(m, "pista", cf) then
		return m
	end
	for z = -40, 40, 16 do
		Blocks.part(
			m,
			"Tracejado",
			Vector3.new(0.4, 0.05, 5),
			cf * CFrame.new(0, 0.62, z),
			P.BrancoGelo,
			de()
		)
	end
	for _, s in { -1, 1 } do
		Blocks.part(
			m,
			"Zebra",
			Vector3.new(0.9, 0.1, 100),
			cf * CFrame.new(5.4 * s, 0.52, 0),
			P.VermelhoPerigo,
			de()
		)
		for z = -45, 45, 10 do
			Blocks.part(
				m,
				"ZebraBranca",
				Vector3.new(0.92, 0.12, 5),
				cf * CFrame.new(5.4 * s, 0.53, z),
				P.BrancoGelo,
				de()
			)
		end
	end
	-- chegada quadriculada
	Blocks.part(
		m,
		"Chegada",
		Vector3.new(10, 0.06, 2),
		cf * CFrame.new(0, 0.62, -46),
		P.BrancoGelo,
		de()
	)
	for i = 0, 4 do
		for j = 0, 1 do
			if (i + j) % 2 == 0 then
				Blocks.part(
					m,
					"Quadrado",
					Vector3.new(2, 0.07, 1),
					cf * CFrame.new(-4 + i * 2, 0.63, -46.5 + j),
					C.Preto,
					de()
				)
			end
		end
	end
	-- pórtico de largada
	for _, s in { -1, 1 } do
		Blocks.part(
			m,
			"PosteLargada",
			Vector3.new(0.8, 9, 0.8),
			cf * CFrame.new(6.3 * s, 4.5, -44),
			P.AzulNoite,
			so(M.Metal)
		)
	end
	local trave = Blocks.part(
		m,
		"Portico",
		Vector3.new(13.4, 1.8, 0.8),
		cf * CFrame.new(0, 9.4, -44),
		P.VermelhoPerigo,
		de()
	)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Blocks.surfaceText(trave, face, "PISTA", P.BrancoGelo, 30)
	end
	for i, c in { P.VermelhoPerigo, P.AmareloCuidado, P.VerdeGrana } do
		Blocks.ball(m, "Semaforo", 0.8, cf * CFrame.new(-2.4 + i * 1.6, 9.4, -44.5), c, de(M.Neon))
	end
	-- arquibancada (lado de dentro, olhando pra pista)
	local a = cf * CFrame.new(-11, 0, -6)
	local cores = { P.AzulMacacao, P.AmareloCuidado, P.VermelhoPerigo }
	for i = 0, 2 do
		Blocks.part(
			m,
			"Degrau",
			Vector3.new(1.6, 1 + i, 12),
			a * CFrame.new(-i * 1.6, (1 + i) / 2, 0),
			C.Concreto,
			so(M.Concrete)
		)
		Blocks.part(
			m,
			"Assento",
			Vector3.new(1.2, 0.2, 12),
			a * CFrame.new(-i * 1.6, 1.1 + i, 0),
			cores[i + 1],
			de()
		)
	end
	for _, z in { -5.8, 5.8 } do
		Blocks.part(
			m,
			"PosteCobertura",
			Vector3.new(0.4, 7, 0.4),
			a * CFrame.new(-4.4, 3.5, z),
			P.AzulNoite,
			de()
		)
	end
	Blocks.part(
		m,
		"Cobertura",
		Vector3.new(6, 0.4, 13),
		a * CFrame.new(-2, 7.2, 0) * CFrame.Angles(0, 0, rad(-8)),
		P.VermelhoPerigo,
		de()
	)
	-- barreira de pneus no fim
	for i = -2, 2 do
		Blocks.cyl(m, "PneuBarreira", 1.1, 2, cf * CFrame.new(i * 2, 0.95, 49), C.Pneu, so())
		Blocks.cyl(
			m,
			"PneuBarreira",
			1.1,
			2,
			cf * CFrame.new(i * 2 + 1, 2.05, 49),
			if i % 2 == 0 then P.VermelhoPerigo else P.BrancoGelo,
			so()
		)
	end
	for _, z in { -20, 20 } do
		Props.place("cone", m, cf * CFrame.new(-6.4, 0.4, z), {})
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
