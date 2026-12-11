--!strict
-- Mapa (praça + 8 terrenos), atribuição de terreno, estações e botões do tycoon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))

local Lib = ServerScriptService:WaitForChild("Server"):WaitForChild("Lib")
local Blocks = require(Lib:WaitForChild("Blocks"))
local Stations = require(Lib:WaitForChild("Stations"))
local Props = require(Lib:WaitForChild("Props"))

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

-- ===================================================================
-- Cenário (mapa + casca dos terrenos). Só visual: nada aqui guarda estado de jogo.
-- ===================================================================

local GRAMA = {
	Color3.fromRGB(122, 198, 92),
	Color3.fromRGB(108, 186, 84),
	Color3.fromRGB(140, 208, 100),
}
local ASFALTO = Color3.fromRGB(64, 68, 78)
local CALCADA = Color3.fromRGB(198, 200, 204)
local TERRA_ESTRADA = Color3.fromRGB(190, 142, 94)
local PISO_CREME = Color3.fromRGB(238, 226, 204)
local PISO_TERRACOTA = Color3.fromRGB(214, 128, 92)
local FERRO_BUEIRO = Color3.fromRGB(74, 78, 88)

type Rect = { x0: number, z0: number, x1: number, z1: number }

local function flat(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?
): Part
	return Blocks.part(
		parent,
		name,
		size,
		cf,
		color,
		{ collide = false, shadow = false, material = mat }
	)
end

-- Pedaços de [s0, s1] sem os buracos (centros em `gaps`, meia-largura `half`)
local function spans(s0: number, s1: number, gaps: { number }, half: number): { { number } }
	local out: { { number } } = {}
	local cur = s0
	local sorted = table.clone(gaps)
	table.sort(sorted)
	for _, g in sorted do
		local a, b = g - half, g + half
		if b > cur and a < s1 then
			if a > cur then
				table.insert(out, { cur, a })
			end
			cur = math.max(cur, b)
		end
	end
	if cur < s1 then
		table.insert(out, { cur, s1 })
	end
	return out
end

-- Faixa no eixo X (de x0 a x1, centrada em z) / no eixo Z
local function stripX(
	parent: Instance,
	name: string,
	x0: number,
	x1: number,
	z: number,
	width: number,
	top: number,
	thick: number,
	color: Color3,
	opts: Blocks.BlockOpts?
): Part
	local o: Blocks.BlockOpts = opts or { collide = false }
	o.shadow = false
	return Blocks.part(
		parent,
		name,
		Vector3.new(x1 - x0, thick, width),
		CFrame.new((x0 + x1) / 2, top - thick / 2, z),
		color,
		o
	)
end

local function stripZ(
	parent: Instance,
	name: string,
	z0: number,
	z1: number,
	x: number,
	width: number,
	top: number,
	thick: number,
	color: Color3,
	opts: Blocks.BlockOpts?
): Part
	local o: Blocks.BlockOpts = opts or { collide = false }
	o.shadow = false
	return Blocks.part(
		parent,
		name,
		Vector3.new(width, thick, z1 - z0),
		CFrame.new(x, top - thick / 2, (z0 + z1) / 2),
		color,
		o
	)
end

local function inRects(x: number, z: number, r: number, rects: { Rect }): boolean
	for _, q in rects do
		if x + r > q.x0 and x - r < q.x1 and z + r > q.z0 and z - r < q.z1 then
			return true
		end
	end
	return false
end

-- Retângulos (mundo) ocupados por terrenos + entulho de fora, praça, ruas
local function mapBusy(): { Rect }
	local rects: { Rect } = {
		{ x0 = -104, z0 = -104, x1 = 104, z1 = 104 }, -- praça
		{ x0 = -330, z0 = -178, x1 = 330, z1 = -122 }, -- rua norte
		{ x0 = -330, z0 = 122, x1 = 330, z1 = 178 }, -- rua sul
		{ x0 = -330, z0 = -178, x1 = -270, z1 = 178 }, -- rua oeste
		{ x0 = 270, z0 = -178, x1 = 330, z1 = 178 }, -- rua leste
		{ x0 = -330, z0 = -20, x1 = 330, z1 = 20 }, -- avenida leste-oeste + estradas de terra
		{ x0 = -730, z0 = -20, x1 = 730, z1 = 20 },
		{ x0 = -20, z0 = -178, x1 = 20, z1 = 178 }, -- avenida norte-sul
	}
	for _, c in PLOT_CENTERS do
		if c.Z < 0 then
			table.insert(rects, { x0 = c.X - 78, z0 = c.Z - 104, x1 = c.X + 78, z1 = c.Z + 64 })
		else
			table.insert(rects, { x0 = c.X - 78, z0 = c.Z - 64, x1 = c.X + 78, z1 = c.Z + 104 })
		end
	end
	return rects
end

local function buildGround(map: Instance, rng: Random)
	local base = Blocks.part(
		map,
		"ChaoLonge",
		Vector3.new(2000, 2, 2000),
		CFrame.new(0, -1.05, 0),
		GRAMA[2]:Lerp(Color3.fromRGB(70, 120, 70), 0.25),
		{ shadow = false, deco = true }
	)
	base.CastShadow = false
	-- grama "cortada" em faixas de 2 tons
	for i = 0, 27 do
		Blocks.part(
			map,
			"Chao",
			Vector3.new(50, 1, 1400),
			CFrame.new(-700 + 25 + i * 50, -0.5, 0),
			GRAMA[(i % 2) + 1],
			{ shadow = false }
		)
	end
	-- manchas de um terceiro tom
	for _ = 1, 40 do
		local s = rng:NextNumber(18, 50)
		flat(
			map,
			"Mancha",
			Vector3.new(s, 0.04, s * rng:NextNumber(0.6, 1)),
			CFrame.new(rng:NextNumber(-680, 680), 0.02, rng:NextNumber(-680, 680))
				* CFrame.Angles(0, rng:NextNumber() * 6, 0),
			GRAMA[3]
		)
	end
end

local function lamp(map: Instance, pos: Vector3, toward: Vector3, rng: Random)
	local look = Vector3.new(toward.X, pos.Y, toward.Z)
	Props.place("poste_luz", map, CFrame.lookAt(pos, look), { rng = rng, solid = true })
end

-- placa-seta: a ponta aponta pra `out` (direção no chão)
local function arrowSign(map: Instance, pos: Vector3, out: Vector3, text: string, color: Color3?)
	local right = -out.Unit
	local cf = CFrame.fromMatrix(pos, right, Vector3.yAxis)
	Props.place("placa", map, cf, { text = text, color = color, solid = true })
end

local function buildRoads(map: Instance, rng: Random)
	local roads = Instance.new("Folder")
	roads.Name = "Ruas"
	roads.Parent = map
	local solid: Blocks.BlockOpts = { deco = true }
	local plotXs = { -210, -70, 70, 210 }
	-- anel de asfalto
	for _, z in { -150, 150 } do
		stripX(roads, "Rua", -312, 312, z, 24, 0.2, 0.4, ASFALTO, table.clone(solid))
		local outer = z + (if z < 0 then -13.5 else 13.5)
		local inner = z + (if z < 0 then 13.5 else -13.5)
		for _, sp in spans(-315, 315, plotXs, 8) do
			stripX(roads, "Calcada", sp[1], sp[2], outer, 3, 0.45, 0.6, CALCADA, table.clone(solid))
		end
		for _, sp in spans(-288, 288, { 0 }, 10) do
			stripX(roads, "Calcada", sp[1], sp[2], inner, 3, 0.45, 0.6, CALCADA, table.clone(solid))
		end
		for x = -300, 300, 20 do
			if math.abs(x) > 14 and math.abs(math.abs(x) - 300) > 14 then
				stripX(roads, "Faixa", x - 4, x + 4, z, 0.6, 0.23, 0.05, P.AmareloCuidado)
			end
		end
		-- faixa de pedestre onde a avenida encontra o anel
		for i = -2, 2 do
			stripZ(roads, "Zebra", z - 9, z + 9, i * 3, 1.6, 0.24, 0.05, P.BrancoGelo)
		end
	end
	for _, x in { -300, 300 } do
		stripZ(roads, "Rua", -138, 138, x, 24, 0.2, 0.4, ASFALTO, table.clone(solid))
		for _, side in { -13.5, 13.5 } do
			for _, sp in spans(-136.5, 136.5, { 0 }, 10) do
				stripZ(
					roads,
					"Calcada",
					sp[1],
					sp[2],
					x + side,
					3,
					0.45,
					0.6,
					CALCADA,
					table.clone(solid)
				)
			end
		end
		for z = -130, 130, 20 do
			if math.abs(z) > 14 then
				stripZ(roads, "Faixa", z - 4, z + 4, x, 0.6, 0.23, 0.05, P.AmareloCuidado)
			end
		end
	end
	-- avenidas da praça até o anel
	for _, s in { -1, 1 } do
		stripZ(
			roads,
			"Avenida",
			math.min(88 * s, 138 * s),
			math.max(88 * s, 138 * s),
			0,
			16,
			0.2,
			0.4,
			ASFALTO,
			table.clone(solid)
		)
		stripX(
			roads,
			"Avenida",
			math.min(88 * s, 288 * s),
			math.max(88 * s, 288 * s),
			0,
			16,
			0.2,
			0.4,
			ASFALTO,
			table.clone(solid)
		)
		for _, side in { -9.5, 9.5 } do
			stripZ(
				roads,
				"Calcada",
				math.min(92 * s, 136.5 * s),
				math.max(92 * s, 136.5 * s),
				side,
				3,
				0.45,
				0.6,
				CALCADA,
				table.clone(solid)
			)
			stripX(
				roads,
				"Calcada",
				math.min(92 * s, 286.5 * s),
				math.max(92 * s, 286.5 * s),
				side,
				3,
				0.45,
				0.6,
				CALCADA,
				table.clone(solid)
			)
		end
		for d = 100, 280, 20 do
			stripX(roads, "Faixa", d * s - 4, d * s + 4, 0, 0.6, 0.23, 0.05, P.BrancoGelo)
		end
		stripZ(
			roads,
			"Faixa",
			math.min(104 * s, 124 * s),
			math.max(104 * s, 124 * s),
			0,
			0.6,
			0.23,
			0.05,
			P.BrancoGelo
		)
		-- estradas de terra pros lados (lixão / rio — próximas fases)
		stripX(
			roads,
			"EstradaTerra",
			math.min(312 * s, 690 * s),
			math.max(312 * s, 690 * s),
			0,
			14,
			0.12,
			0.3,
			TERRA_ESTRADA
		)
		local barrier = CFrame.new(610 * s, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		Props.place("barreira", map, barrier, { text = "EM OBRAS", solid = true })
		for _, dz in { -5.5, 5.5 } do
			Props.place("cone", map, CFrame.new(604 * s, 0, dz), {})
		end
		arrowSign(
			map,
			Vector3.new(330 * s, 0, 14),
			Vector3.new(s, 0, 0),
			if s > 0 then "LIXÃO (EM BREVE)" else "RIO (EM BREVE)",
			P.LaranjaFerrugem
		)
	end
	-- ruazinhas do anel até o portão de cada terreno
	for _, c in PLOT_CENTERS do
		local s = if c.Z < 0 then -1 else 1
		stripZ(
			roads,
			"Entrada",
			math.min(162 * s, 171 * s),
			math.max(162 * s, 171 * s),
			c.X,
			14,
			0.2,
			0.4,
			ASFALTO,
			table.clone(solid)
		)
	end

	-- postes de luz ao longo do anel (alternando os lados)
	local postes = Instance.new("Folder")
	postes.Name = "Postes"
	postes.Parent = map
	for _, z in { -150, 150 } do
		local k = 0
		for x = -288, 288, 48 do
			k += 1
			local side = if k % 2 == 0 then 13.5 else -13.5
			local near = false
			for _, px in plotXs do
				if math.abs(x - px) < 10 then
					near = true
				end
			end
			if not near and math.abs(x) > 12 then
				lamp(postes, Vector3.new(x, 0.45, z + side), Vector3.new(x, 0, z), rng)
			end
		end
	end
	for _, x in { -300, 300 } do
		local k = 0
		for z = -120, 120, 48 do
			k += 1
			if math.abs(z) > 12 then
				local side = if k % 2 == 0 then 13.5 else -13.5
				lamp(postes, Vector3.new(x + side, 0.45, z), Vector3.new(x, 0, z), rng)
			end
		end
	end
	for _, s in { -1, 1 } do
		for d = 120, 280, 40 do
			local side = if (d / 40) % 2 == 0 then 9.5 else -9.5
			lamp(postes, Vector3.new(d * s, 0.45, side), Vector3.new(d * s, 0, 0), rng)
		end
		lamp(postes, Vector3.new(9.5, 0.45, 118 * s), Vector3.new(0, 0, 118 * s), rng)
		lamp(postes, Vector3.new(-9.5, 0.45, 118 * s), Vector3.new(0, 0, 118 * s), rng)
	end
	-- poste na frente de cada vão entre terrenos
	for _, x in { -140, 0, 140 } do
		for _, z in { -166, 166 } do
			lamp(postes, Vector3.new(x, 0, z), Vector3.new(x, 0, z * 0.9), rng)
		end
	end

	-- placas: saídas da praça e cruzamentos
	local placas = Instance.new("Folder")
	placas.Name = "Placas"
	placas.Parent = map
	for _, dir in
		{ Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0) }
	do
		local perp = Vector3.new(-dir.Z, 0, dir.X)
		arrowSign(placas, dir * 98 + perp * 13, dir, "FERRO-VELHOS")
	end
	for _, z in { -150, 150 } do
		local s = if z < 0 then -1 else 1
		local a = if z < 0 then "1 · 2" else "5 · 6"
		local b = if z < 0 then "3 · 4" else "7 · 8"
		arrowSign(placas, Vector3.new(-14, 0, z - 17 * s), Vector3.new(-1, 0, 0), `TERRENOS {a}`)
		arrowSign(placas, Vector3.new(14, 0, z - 17 * s), Vector3.new(1, 0, 0), `TERRENOS {b}`)
	end
end

local function buildBrecho(map: Instance, cf: CFrame)
	local brecho = Instance.new("Model")
	brecho.Name = "BrechoDoZe"
	brecho.Parent = map
	local rng = Random.new(77)
	local madeira = Color3.fromRGB(201, 146, 90)
	local tabua = Color3.fromRGB(176, 122, 80)
	local de: Blocks.BlockOpts = { collide = false }
	Blocks.part(
		brecho,
		"Piso",
		Vector3.new(18, 0.6, 12),
		cf * CFrame.new(0, 0.3, 0),
		madeira,
		{ material = Enum.Material.Wood }
	)
	Blocks.part(
		brecho,
		"Fundo",
		Vector3.new(18, 9, 0.5),
		cf * CFrame.new(0, 5.1, 5.75),
		tabua,
		{ material = Enum.Material.Wood }
	)
	for i = 1, 3 do
		Blocks.part(
			brecho,
			"Tabua",
			Vector3.new(18.05, 0.15, 0.55),
			cf * CFrame.new(0, 1.6 + i * 2.2, 5.75),
			madeira:Lerp(tabua, 1.5),
			de
		)
	end
	for _, x in { -8.75, 8.75 } do
		Blocks.part(
			brecho,
			"Lateral",
			Vector3.new(0.5, 4, 6),
			cf * CFrame.new(x, 2.6, 2.75),
			tabua,
			{ material = Enum.Material.Wood }
		)
		Blocks.part(
			brecho,
			"Poste",
			Vector3.new(0.6, 9.4, 0.6),
			cf * CFrame.new(x, 5.3, -5.6),
			P.BrancoGelo
		)
	end
	-- toldo listrado
	local slope = math.rad(-15)
	for i = 0, 8 do
		local x = -8 + i * 2
		local cor = if i % 2 == 0 then P.VermelhoPerigo else P.BrancoGelo
		local strip = cf * CFrame.new(x, 10.2, -1.6) * CFrame.Angles(slope, 0, 0)
		Blocks.part(
			brecho,
			"Toldo",
			Vector3.new(2, 0.3, 8.6),
			strip,
			cor,
			{ material = Enum.Material.Fabric }
		)
		Blocks.part(
			brecho,
			"Babado",
			Vector3.new(2, 0.8, 0.2),
			strip * CFrame.new(0, -0.5, -4.3),
			cor,
			de
		)
	end
	-- letreiro
	for _, x in { -5, 5 } do
		Blocks.part(
			brecho,
			"HasteLetreiro",
			Vector3.new(0.4, 3, 0.4),
			cf * CFrame.new(x, 11, 5.6),
			P.AzulNoite,
			de
		)
	end
	local sign = Blocks.part(
		brecho,
		"Letreiro",
		Vector3.new(13, 2.6, 0.4),
		cf * CFrame.new(0, 12.8, 5.6),
		P.RoxoEspecial,
		de
	)
	Blocks.surfaceText(sign, Enum.NormalId.Front, "BRECHÓ DO ZÉ", P.AmareloCuidado, 30)
	-- balcão (prompt da loja)
	local balcao = Blocks.part(
		brecho,
		"Balcao",
		Vector3.new(10, 3.2, 2.2),
		cf * CFrame.new(0, 2.2, -3),
		madeira,
		{ material = Enum.Material.Wood }
	)
	Blocks.part(
		brecho,
		"TampoBalcao",
		Vector3.new(10.4, 0.3, 2.6),
		cf * CFrame.new(0, 3.95, -3),
		P.AmareloCuidado,
		de
	)
	Blocks.part(
		brecho,
		"Caixa",
		Vector3.new(1.6, 1, 1.2),
		cf * CFrame.new(3, 4.6, -3),
		P.AzulMacacao,
		de
	)
	Blocks.part(
		brecho,
		"Gaveta",
		Vector3.new(1.4, 0.3, 0.1),
		cf * CFrame.new(3, 4.3, -3.65),
		P.VerdeGrana,
		de
	)
	Props.place("arara", brecho, cf * CFrame.new(-5, 0.6, 2.6), { rng = rng })
	Props.place("arara", brecho, cf * CFrame.new(5, 0.6, 2.6), { rng = rng })
	Props.place("manequim", brecho, cf * CFrame.new(-7.2, 0.6, -4.2), { rng = rng })
	Props.place(
		"manequim",
		brecho,
		cf * CFrame.new(7.2, 0.6, -4.2),
		{ rng = rng, color = P.LaranjaFerrugem }
	)
	-- prateleira de capacetes
	Blocks.part(
		brecho,
		"Prateleira",
		Vector3.new(6, 0.3, 1),
		cf * CFrame.new(0, 6.6, 5.1),
		P.AzulNoite,
		de
	)
	for i, c in { P.AmareloCuidado, P.VermelhoPerigo, P.AzulMacacao } do
		Blocks.part(
			brecho,
			"Capacete",
			Vector3.new(1.3, 0.7, 1.3),
			cf * CFrame.new(-4 + i * 2, 7.1, 5.1),
			c,
			de
		)
	end
	-- cavalete de promoção
	local cav = cf * CFrame.new(7.5, 0, -8.5)
	for _, s in { -1, 1 } do
		local board = Blocks.part(
			brecho,
			"Cavalete",
			Vector3.new(2.2, 2.8, 0.15),
			cav * CFrame.new(0, 1.35, 0.45 * s) * CFrame.Angles(math.rad(-12 * s), 0, 0),
			P.AzulNoite,
			de
		)
		Blocks.surfaceText(
			board,
			if s < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
			"PROMO!",
			P.BrancoGelo,
			40
		)
	end
	Blocks.billboard(balcao, "BRECHÓ DO ZÉ", P.AmareloCuidado, 9, 120)
	Blocks.prompt(balcao, "OpenShop", "Brechó do Zé", "Roupas e Reciclagem", 0, "Shop")
end

local function buildPlaza(map: Instance, rng: Random)
	local praca = Instance.new("Folder")
	praca.Name = "Praca"
	praca.Parent = map
	local center = Vector3.zero
	Blocks.cyl(
		praca,
		"Meiofio",
		0.5,
		190,
		CFrame.new(0, 0, 0),
		Color3.fromRGB(110, 114, 122),
		{ shadow = false }
	)
	Blocks.cyl(praca, "Piso", 0.5, 184, CFrame.new(0, 0.05, 0), PISO_CREME, { shadow = false })
	-- mosaico de losangos (2 cores)
	local rot = CFrame.Angles(0, math.rad(45), 0)
	for u = -8, 8 do
		for v = -8, 8 do
			if (u + v) % 2 == 0 then
				local p = rot * Vector3.new(u * 12, 0, v * 12)
				local r = p.Magnitude
				if r > 36 and r < 82 then
					flat(
						praca,
						"Mosaico",
						Vector3.new(8.5, 0.06, 8.5),
						CFrame.new(p.X, 0.32, p.Z) * rot,
						PISO_TERRACOTA
					)
				end
			end
		end
	end
	Blocks.cyl(
		praca,
		"Anel",
		0.1,
		66,
		CFrame.new(0, 0.32, 0),
		PISO_TERRACOTA,
		{ collide = false, shadow = false }
	)
	Blocks.cyl(
		praca,
		"AnelMiolo",
		0.1,
		60,
		CFrame.new(0, 0.33, 0),
		PISO_CREME,
		{ collide = false, shadow = false }
	)
	-- chafariz + monumento
	Blocks.cyl(
		praca,
		"Borda",
		1.4,
		30,
		CFrame.new(0, 0.9, 0),
		Color3.fromRGB(176, 178, 182),
		{ material = Enum.Material.Concrete }
	)
	Blocks.cyl(
		praca,
		"Agua",
		1.2,
		27.5,
		CFrame.new(0, 1.05, 0),
		Color3.fromRGB(98, 156, 212),
		{ collide = false, transparency = 0.15, shadow = false }
	)
	Props.place("monumento", praca, CFrame.new(0, 0.3, 0), { solid = true })
	-- spawns discretos: tampas de bueiro
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		local pos = Vector3.new(math.cos(a) * 21, 0, math.sin(a) * 21)
		local sp = Instance.new("SpawnLocation")
		sp.Name = "Spawn"
		sp.Anchored = true
		sp.Size = Vector3.new(5, 0.2, 5)
		sp.CFrame = CFrame.new(pos.X, 0.42, pos.Z)
		sp.Transparency = 1
		sp.CanCollide = false
		sp.CanQuery = false
		sp.CastShadow = false
		sp.Color = FERRO_BUEIRO
		sp.Duration = 0
		sp.TopSurface = Enum.SurfaceType.Smooth
		sp.Parent = map
		Blocks.cyl(
			praca,
			"Bueiro",
			0.12,
			4.2,
			CFrame.new(pos.X, 0.36, pos.Z),
			FERRO_BUEIRO,
			{ collide = false, material = Enum.Material.Metal, shadow = false }
		)
		Blocks.cyl(
			praca,
			"BueiroMiolo",
			0.14,
			3,
			CFrame.new(pos.X, 0.37, pos.Z),
			Color3.fromRGB(98, 102, 112),
			{ collide = false, material = Enum.Material.Metal, shadow = false }
		)
		flat(
			praca,
			"Grade",
			Vector3.new(2.6, 0.16, 0.25),
			CFrame.new(pos.X, 0.38, pos.Z) * CFrame.Angles(0, a, 0),
			FERRO_BUEIRO
		)
	end
	-- 8 "raios": banco, poste e árvore (fora dos eixos das avenidas)
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local bench = dir * 44 + Vector3.new(0, 0.3, 0)
		Props.place("banco", praca, CFrame.lookAt(bench, Vector3.new(0, 0.3, 0)), { solid = true })
		lamp(praca, dir * 58 + Vector3.new(0, 0.3, 0), center, rng)
		local t = dir * 76
		Blocks.cyl(
			praca,
			"Vaso",
			1.2,
			7,
			CFrame.new(t.X, 0.9, t.Z),
			Color3.fromRGB(150, 101, 62),
			{ material = Enum.Material.Wood }
		)
		Blocks.cyl(
			praca,
			"Terra",
			0.1,
			6.2,
			CFrame.new(t.X, 1.52, t.Z),
			Color3.fromRGB(120, 84, 56),
			{ collide = false }
		)
		Props.place("arvore", praca, CFrame.new(t.X, 1.5, t.Z), { rng = rng, solid = true })
	end
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		if i ~= 2 then -- o canto do brechó fica livre
			local p = dir * 86 + Vector3.new(0, 0.3, 0)
			Props.place(
				"canteiro",
				praca,
				CFrame.lookAt(p, Vector3.new(0, 0.3, 0)),
				{ rng = rng, solid = true }
			)
		end
		local lx = dir * 34 + Vector3.new(0, 0.3, 0)
		Props.place("lixeira", praca, CFrame.new(lx), { solid = true })
	end
	-- Brechó do Zé (de frente pro centro)
	local bpos = Vector3.new(-46, 0.3, -36)
	buildBrecho(map, CFrame.lookAt(bpos, Vector3.new(0, 0.3, 0)))
end

local function buildHorizon(map: Instance, rng: Random)
	local folder = Instance.new("Folder")
	folder.Name = "Horizonte"
	folder.Parent = map
	local busy = mapBusy()
	-- cerca de árvores em volta do mapa (2 fileiras desencontradas)
	for row, d in { 575, 548 } do
		for side = 0, 3 do
			for t = -d, d, 26 do
				if row == 1 or rng:NextNumber() < 0.45 then
					local x, z
					if side == 0 then
						x, z = t, -d
					elseif side == 1 then
						x, z = t, d
					elseif side == 2 then
						x, z = -d, t
					else
						x, z = d, t
					end
					x += rng:NextNumber(-8, 8)
					z += rng:NextNumber(-8, 8)
					if not inRects(x, z, 4, busy) then
						local kind = if rng:NextNumber() < 0.7 then "arvore" else "pinheiro"
						Props.place(
							kind,
							folder,
							CFrame.new(x, 0, z),
							{ rng = rng, scale = rng:NextNumber(1.1, 1.7) }
						)
					end
				end
			end
		end
	end
	-- morros low-poly no fundo
	for side = 0, 3 do
		for t = -760, 760, 130 do
			local d = rng:NextNumber(690, 760)
			local tt = t + rng:NextNumber(-30, 30)
			local x, z
			if side == 0 then
				x, z = tt, -d
			elseif side == 1 then
				x, z = tt, d
			elseif side == 2 then
				x, z = -d, tt
			else
				x, z = d, tt
			end
			local sc = rng:NextNumber(1.2, 2.6)
			if not inRects(x, z, 44 * sc, busy) then
				Props.place("morro", folder, CFrame.new(x, -0.05, z), { rng = rng, scale = sc })
			end
		end
	end
	-- árvores, arbustos e pedras soltas no gramado
	for x = -530, 530, 36 do
		for z = -530, 530, 36 do
			local px = x + rng:NextNumber(-12, 12)
			local pz = z + rng:NextNumber(-12, 12)
			if not inRects(px, pz, 5, busy) then
				local roll = rng:NextNumber()
				local cf = CFrame.new(px, 0, pz)
				if roll < 0.1 then
					Props.place(
						if rng:NextNumber() < 0.75 then "arvore" else "pinheiro",
						folder,
						cf,
						{ rng = rng, scale = rng:NextNumber(0.9, 1.4) }
					)
				elseif roll < 0.17 then
					Props.place("arbusto", folder, cf, { rng = rng })
				elseif roll < 0.21 then
					Props.place("pedra", folder, cf, { rng = rng, solid = true })
				end
			end
		end
	end
end

local function countParts(root: Instance): number
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function buildMap()
	local map = Instance.new("Folder")
	map.Name = "Mapa"
	map.Parent = workspace
	local rng = Random.new(20261211)
	buildGround(map, rng)
	buildRoads(map, rng)
	buildPlaza(map, rng)
	buildHorizon(map, rng)
	if RunService:IsStudio() then
		print(`[Mapa] {countParts(map)} parts no mapa fixo`)
	end
end

-- ===== casca do terreno =====

-- Áreas livres (espaço local do terreno): estações, botões e caminhos. Nada de entulho aqui.
local PLOT_CLEAR: { Rect } = {
	{ x0 = -12, z0 = -61, x1 = 12, z1 = -50 }, -- portão
	{ x0 = -6, z0 = -61, x1 = 6, z1 = 2 }, -- caminho portão → centro
	{ x0 = -57, z0 = -50, x1 = -27, z1 = -28 }, -- pilha + carroça
	{ x0 = -25, z0 = -36, x1 = -7, z1 = -22 }, -- desmanche
	{ x0 = -11, z0 = 18, x1 = 12, z1 = 42 }, -- elevador
	{ x0 = 10, z0 = 14, x1 = 19, z1 = 22 }, -- painel de partida
	{ x0 = -29, z0 = -54, x1 = -23, z1 = -45 }, -- carrinho de mão
	{ x0 = -59, z0 = 33, x1 = -31, z1 = 49 }, -- prensa + caixa
	{ x0 = 17, z0 = -56, x1 = 43, z1 = -35 }, -- vitrine
	{ x0 = -55, z0 = -31, x1 = -45, z1 = -11 }, -- caminhão
	{ x0 = -27, z0 = -6, x1 = -13, z1 = 5 }, -- conserto
	{ x0 = -59, z0 = -16, x1 = -50, z1 = 36 }, -- esteira
	{ x0 = -33, z0 = 0, x1 = -27, z1 = 7 }, -- ferro de solda
	{ x0 = -6, z0 = -32, x1 = -2, z1 = -28 }, -- ajudante
	{ x0 = -31, z0 = 9, x1 = 31, z1 = 51 }, -- galpão
	{ x0 = 22, z0 = 16, x1 = 38, z1 = 42 }, -- dinamômetro
	{ x0 = -45, z0 = 46, x1 = -35, z1 = 67 }, -- caminhão baú
	{ x0 = -52, z0 = 21, x1 = -39, z1 = 31 }, -- prensa hidráulica
	{ x0 = -52, z0 = -8, x1 = -46, z1 = 21 }, -- esteira 2
	{ x0 = -41, z0 = -9, x1 = -31, z1 = -3 }, -- retífica
	{ x0 = 14, z0 = -53, x1 = 46, z1 = -47 }, -- vitrine grande
	{ x0 = -39, z0 = -52, x1 = 39, z1 = -48 }, -- oficina neon
	{ x0 = 45, z0 = -47, x1 = 59, z1 = 56 }, -- pista
	{ x0 = 36, z0 = -8, x1 = 45, z1 = 6 }, -- arquibancada
	{ x0 = -56, z0 = -56, x1 = -44, z1 = -44 }, -- guindaste
}
do
	-- botões de compra (aparecem 8 studs à frente da estação)
	for _, b in Economy.Buttons do
		local x = math.clamp(b.offset.X, -54, 54)
		local z = math.clamp(b.offset.Z - 8, -54, 54)
		table.insert(PLOT_CLEAR, { x0 = x - 4.5, z0 = z - 4.5, x1 = x + 4.5, z1 = z + 4.5 })
	end
end

type JunkKind = { kind: string, r: number, w: number, solid: boolean, along: boolean }

-- entulho de dentro (perto da cerca): baixo, não atrapalha
local INNER_JUNK: { JunkKind } = {
	{ kind = "pilha_pneus", r = 2.6, w = 5, solid = false, along = false },
	{ kind = "tambores", r = 3.4, w = 7, solid = false, along = false },
	{ kind = "caixotes", r = 2.6, w = 5, solid = false, along = false },
	{ kind = "monte_sucata", r = 4.6, w = 10, solid = true, along = true },
	{ kind = "sucata_geladeira_velha", r = 2, w = 4, solid = false, along = false },
	{ kind = "pallet", r = 2.6, w = 5, solid = false, along = false },
	{ kind = "sucata_moto_velha", r = 2.8, w = 5, solid = false, along = true },
	{ kind = "sucata_bicicleta_enferrujada", r = 2.8, w = 5, solid = false, along = true },
	{ kind = "sucata_carrinho_mercado", r = 2.2, w = 4, solid = false, along = false },
	{ kind = "sucata_pc_velho", r = 1.6, w = 3, solid = false, along = false },
	{ kind = "barril", r = 1.6, w = 3, solid = false, along = false },
	{ kind = "pneu", r = 1.8, w = 3, solid = false, along = false },
}

-- muralha de fora (atrás da cerca): alta, colide
local OUTER_JUNK: { JunkKind } = {
	{ kind = "muralha_carros", r = 7, w = 14, solid = true, along = true },
	{ kind = "muralha_carros", r = 7, w = 14, solid = true, along = true },
	{ kind = "conteiner", r = 10, w = 20, solid = true, along = true },
	{ kind = "sucata_fusca_batido", r = 5.5, w = 11, solid = true, along = true },
	{ kind = "sucata_kombi_pifada", r = 6, w = 12, solid = true, along = true },
	{ kind = "pilha_pneus", r = 2.6, w = 5, solid = true, along = false },
	{ kind = "monte_sucata", r = 5, w = 10, solid = true, along = true },
	{ kind = "tambores", r = 3.4, w = 7, solid = true, along = false },
	{ kind = "carro_amassado", r = 5, w = 10, solid = true, along = true },
	{ kind = "sucata_trator_encostado", r = 5, w = 10, solid = true, along = true },
}

-- Entulho em linha: anda de `from` até `to` ao longo de `axis` ("x" ou "z") colocando props.
local function junkLine(
	folder: Instance,
	origin: CFrame,
	rng: Random,
	pool: { JunkKind },
	axis: string,
	from: number,
	to: number,
	fixed: number,
	jitterFixed: number,
	placed: { Vector3 }
)
	local cur = from
	while cur < to do
		local j = pool[rng:NextInteger(1, #pool)]
		if cur + j.w > to + 2 then
			j = pool[1]
			if cur + j.w > to + 2 then
				break
			end
		end
		local t = cur + j.w / 2
		local f = fixed + rng:NextNumber(-jitterFixed, jitterFixed)
		local x = if axis == "x" then t else f
		local z = if axis == "x" then f else t
		if not inRects(x, z, j.r * 0.8, PLOT_CLEAR) then
			local ok = true
			for _, p in placed do
				if
					(Vector3.new(x, 0, z) - Vector3.new(p.X, 0, p.Z)).Magnitude
					< p.Y + j.r * 0.7
				then
					ok = false
					break
				end
			end
			if ok then
				-- o comprimento dos props fica no X; "along" alinha ao eixo da linha
				local yaw = if j.along
					then (if axis == "x" then 0 else math.rad(90)) + math.rad(rng:NextNumber(-6, 6))
					else rng:NextNumber() * math.pi * 2
				if
					j.along
					and (j.kind == "carro_amassado" or string.sub(j.kind, 1, 7) == "sucata_")
				then
					yaw += math.rad(90) -- carros ficam compridos no Z
				end
				Props.place(
					j.kind,
					folder,
					origin * CFrame.new(x, 0.4, z) * CFrame.Angles(0, yaw, 0),
					{ rng = rng, solid = j.solid }
				)
				table.insert(placed, Vector3.new(x, j.r, z))
			end
		end
		cur += j.w + rng:NextNumber(0.5, 2.5)
	end
end

local function buildPlotDecor(plot: Model, origin: CFrame, index: number)
	-- o cenário não guarda estado: fica fora do Model do terreno pra não entrar
	-- tudo de uma vez no streaming (o terreno é Atomic/PersistentPerPlayer)
	local _ = plot
	local mapa = workspace:FindFirstChild("Mapa") or workspace
	local terrenos = mapa:FindFirstChild("Terrenos")
	if not terrenos then
		terrenos = Instance.new("Folder")
		terrenos.Name = "Terrenos"
		terrenos.Parent = mapa
	end
	local cen = Instance.new("Model")
	cen.Name = `Cenario_{index}`
	cen.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
	cen.Parent = terrenos
	local rng = Random.new(1000 + index * 7919)
	local placed: { Vector3 } = {} -- (x, raio, z)
	local dirt = P.TerraBatida
	local escura = dirt:Lerp(Color3.fromRGB(120, 80, 50), 0.3)

	-- chão: borda escura, manchas, cascalho
	for _, s in { -1, 1 } do
		flat(
			cen,
			"Borda",
			Vector3.new(120, 0.04, 3),
			origin * CFrame.new(0, 0.41, 58.5 * s),
			escura
		)
		flat(
			cen,
			"Borda",
			Vector3.new(3, 0.04, 114),
			origin * CFrame.new(58.5 * s, 0.41, 0),
			escura
		)
	end
	local tons = { escura, dirt:Lerp(Color3.new(1, 0.95, 0.85), 0.2), Color3.fromRGB(205, 140, 92) }
	for i = 1, 12 do
		local s = rng:NextNumber(6, 16)
		flat(
			cen,
			"Mancha",
			Vector3.new(s, 0.04, s * rng:NextNumber(0.5, 1)),
			origin
				* CFrame.new(rng:NextNumber(-52, 52), 0.405 + i * 0.002, rng:NextNumber(-52, 52))
				* CFrame.Angles(0, rng:NextNumber() * 6, 0),
			tons[rng:NextInteger(1, #tons)]
		)
	end
	local cascalho = Color3.fromRGB(172, 162, 150)
	for _ = 1, 6 do
		local cx, cz = rng:NextNumber(-50, 50), rng:NextNumber(-50, 50)
		local s = rng:NextNumber(7, 13)
		flat(
			cen,
			"Cascalho",
			Vector3.new(s, 0.04, s * 0.7),
			origin * CFrame.new(cx, 0.43, cz) * CFrame.Angles(0, rng:NextNumber() * 6, 0),
			cascalho,
			Enum.Material.Concrete
		)
		for _ = 1, 4 do
			local p = rng:NextNumber(0.5, 1.1)
			flat(
				cen,
				"Pedrinha",
				Vector3.new(p, p * 0.6, p),
				origin
					* CFrame.new(
						cx + rng:NextNumber(-s / 2, s / 2),
						0.45,
						cz + rng:NextNumber(-s / 3, s / 3)
					)
					* CFrame.Angles(rng:NextNumber(), rng:NextNumber() * 6, rng:NextNumber()),
				cascalho:Lerp(Color3.fromRGB(110, 110, 118), rng:NextNumber())
			)
		end
	end
	-- caminho do portão até o pátio do meio (terra batida clara com marcas de pneu)
	local claro = Color3.fromRGB(236, 202, 154)
	flat(cen, "Caminho", Vector3.new(8, 0.05, 52), origin * CFrame.new(0, 0.44, -32), claro)
	for _, x in { -2, 2 } do
		flat(
			cen,
			"MarcaPneu",
			Vector3.new(0.7, 0.05, 52),
			origin * CFrame.new(x, 0.45, -32),
			escura
		)
	end
	Blocks.cyl(
		cen,
		"Patio",
		0.05,
		16,
		origin * CFrame.new(0, 0.44, -3),
		claro,
		{ collide = false, shadow = false }
	)

	-- Ferrugem, o cachorro, com a casinha no canto da frente-direita
	Props.place(
		"casinha",
		cen,
		CFrame.lookAt(
			(origin * CFrame.new(54, 0.4, -54)).Position,
			(origin * CFrame.new(40, 0.4, -54)).Position
		),
		{ solid = true }
	)
	Props.place(
		"cachorro",
		cen,
		CFrame.lookAt(
			(origin * CFrame.new(49, 0.4, -55.5)).Position,
			(origin * CFrame.new(20, 0.4, -50)).Position
		),
		{ solid = false }
	)
	Props.place("tigela", cen, origin * CFrame.new(49.5, 0.4, -51.5), {})
	table.insert(placed, Vector3.new(52, 5, -54))
	-- placa de madeira torta "FERRO-VELHO" (fase 1)
	Props.place("placa_madeira", cen, origin * CFrame.new(-18, 0.4, -57), { solid = false })
	table.insert(placed, Vector3.new(-18, 3.5, -57))

	-- entulho de dentro, colado na cerca
	junkLine(cen, origin, rng, INNER_JUNK, "x", -56, 56, 54.5, 1, placed) -- fundos
	junkLine(cen, origin, rng, INNER_JUNK, "x", -56, 56, -55, 1, placed) -- frente
	junkLine(cen, origin, rng, INNER_JUNK, "z", -50, 52, -55, 1, placed) -- esquerda
	junkLine(cen, origin, rng, INNER_JUNK, "z", -50, 52, 55, 1, placed) -- direita
	-- um bolsão de sucata entre a esteira e o galpão, e coisinhas soltas no pátio
	for _ = 1, 30 do
		local x, z = rng:NextNumber(-50, 50), rng:NextNumber(-50, 50)
		local smalls = { "pneu", "barril", "cone", "caixote", "poca", "pallet", "engrenagem" }
		local kind = smalls[rng:NextInteger(1, #smalls)]
		if not inRects(x, z, 4.5, PLOT_CLEAR) then
			local ok = true
			for _, p in placed do
				if (Vector3.new(x, 0, z) - Vector3.new(p.X, 0, p.Z)).Magnitude < p.Y + 4 then
					ok = false
					break
				end
			end
			if ok then
				Props.place(
					kind,
					cen,
					origin * CFrame.new(x, 0.4, z) * CFrame.Angles(0, rng:NextNumber() * 6, 0),
					{ rng = rng }
				)
				table.insert(placed, Vector3.new(x, 2, z))
			end
		end
		if #placed > 70 then
			break
		end
	end

	-- ===== fora da cerca =====
	-- rua de serviço nos fundos
	local estrada = Color3.fromRGB(176, 128, 84)
	Blocks.part(
		cen,
		"RuaServico",
		Vector3.new(124, 0.2, 10),
		origin * CFrame.new(0, 0.1, 66),
		estrada,
		{ collide = false, shadow = false }
	)
	for _, z in { 63.5, 68.5 } do
		flat(cen, "MarcaPneu", Vector3.new(124, 0.05, 0.8), origin * CFrame.new(0, 0.22, z), escura)
	end
	-- muralha de entulho nos fundos e nas laterais
	local outerPlaced: { Vector3 } = {}
	junkLine(cen, origin, rng, OUTER_JUNK, "x", -70, 70, 78, 1.5, outerPlaced)
	-- laterais: cada vão entre terrenos vizinhos ganha UMA muralha (não duas coladas);
	-- só os terrenos das pontas fecham o outro lado também
	junkLine(cen, origin, rng, OUTER_JUNK, "z", -46, 86, 65, 1, outerPlaced)
	if index == 4 or index == 5 then
		junkLine(cen, origin, rng, OUTER_JUNK, "z", -46, 86, -65, 1, outerPlaced)
	end
	-- contêiner empilhado de vez em quando + marcos (helicóptero / foguete) e guindaste ao fundo
	local marcos = { "sucata_helicoptero_parque", "sucata_foguete_sucata", "sucata_caminhao_bau" }
	Props.place(
		marcos[(index - 1) % #marcos + 1],
		cen,
		origin
			* CFrame.new(rng:NextNumber(-40, 40), 0, 92)
			* CFrame.Angles(0, rng:NextNumber() * 6, 0),
		{ rng = rng, solid = true }
	)
	Props.place(
		"guindaste_fundo",
		cen,
		origin
			* CFrame.new(rng:NextNumber(-50, 50), 0, 100)
			* CFrame.Angles(0, rng:NextNumber() * 6, 0),
		{ rng = rng, solid = true }
	)
	for _ = 1, 4 do
		Props.place(
			if rng:NextNumber() < 0.6 then "arvore" else "pinheiro",
			cen,
			origin * CFrame.new(rng:NextNumber(-60, 60), 0, rng:NextNumber(88, 100)),
			{ rng = rng, solid = true, scale = rng:NextNumber(1, 1.4) }
		)
	end
	-- árvore + arbusto nos cantos da frente
	for _, s in { -1, 1 } do
		Props.place("arvore", cen, origin * CFrame.new(66 * s, 0, -54), { rng = rng, solid = true })
		Props.place("arbusto", cen, origin * CFrame.new(64 * s, 0, -59), { rng = rng })
	end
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

	for _, name in { "Estacoes", "Botoes", "Temp" } do
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = plot
	end
	local fixo = Instance.new("Folder")
	fixo.Name = "Fixo"
	fixo.Parent = plot
	Stations.build("portao", fixo, origin * CFrame.new(0, 0, -58), "")
	buildPlotDecor(plot, origin, index)
	plot.Parent = plotsFolder
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if RunService:IsStudio() and index == 1 then
		print(`[Mapa] terreno 1: {countParts(plot)} parts (casca + cenário)`)
	end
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
