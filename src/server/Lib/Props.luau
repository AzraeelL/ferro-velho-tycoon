--!strict
-- Biblioteca de props de cenário (estilo "low-poly em blocos colorido").
-- Props.place("pilha_pneus", pasta, cf, { rng = rng }) monta o prop com a base no chão do cf.
-- Se existir um modelo importado "Prop_<nome>" em ReplicatedStorage.Assets, ele é usado
-- (encaixado na caixa nominal do prop); senão, o modelo em blocos daqui (fallback).
-- Toda peça de prop sai com CanTouch/CanQuery = false. CanCollide só com opts.solid = true
-- (e mesmo assim só nas peças "de corpo"; folhas, cabos e enfeites nunca colidem).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocks = require(script.Parent:WaitForChild("Blocks"))
local Assets =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("Assets"))

type BlockOpts = Blocks.BlockOpts

local P = Blocks.P
local M = Enum.Material

local Props = {}

export type PlaceOpts = {
	solid: boolean?, -- peças de corpo colidem (use só fora das áreas de passagem)
	scale: number?,
	text: string?, -- placas
	color: Color3?, -- cor principal (quando o prop aceita)
	rng: Random?, -- passe um Random com seed fixa pra variar sem ficar caótico
	name: string?,
}

type Builder = (m: Model, cf: CFrame, rng: Random, o: PlaceOpts) -> ()

-- Cores extras do cenário (a paleta principal fica em Cores.Paleta)
local C = {
	Pneu = Color3.fromRGB(46, 48, 56),
	Buraco = Color3.fromRGB(24, 25, 30),
	Madeira = Color3.fromRGB(201, 146, 90),
	MadeiraEscura = Color3.fromRGB(150, 101, 62),
	Tronco = Color3.fromRGB(124, 86, 60),
	Folhas = {
		Color3.fromRGB(92, 182, 76),
		Color3.fromRGB(66, 156, 70),
		Color3.fromRGB(124, 200, 84),
	},
	FolhaPinho = Color3.fromRGB(52, 128, 76),
	Pedra = Color3.fromRGB(156, 158, 166),
	PedraEscura = Color3.fromRGB(118, 121, 130),
	Agua = Color3.fromRGB(98, 156, 212),
	Oleo = Color3.fromRGB(40, 40, 52),
	Vidro = Color3.fromRGB(156, 208, 236),
	Ouro = Color3.fromRGB(245, 194, 52),
	OuroEscuro = Color3.fromRGB(204, 146, 34),
	Cromado = Color3.fromRGB(206, 212, 222),
	Concreto = Color3.fromRGB(176, 178, 182),
	Pele = Color3.fromRGB(234, 184, 146),
	Cachorro = Color3.fromRGB(214, 128, 62),
	CachorroEscuro = Color3.fromRGB(150, 86, 46),
	CachorroClaro = Color3.fromRGB(242, 204, 160),
	Preto = Color3.fromRGB(30, 30, 36),
	Eletro = Color3.fromRGB(232, 234, 228),
	Ferrugem2 = Color3.fromRGB(196, 88, 42),
	Terra = Color3.fromRGB(150, 104, 66),
}

local CORES_CARRO = {
	P.AzulMacacao,
	P.VermelhoPerigo,
	P.AmareloCuidado,
	Color3.fromRGB(64, 170, 160),
	P.BrancoGelo,
	P.LaranjaFerrugem,
	Color3.fromRGB(150, 110, 200),
	Color3.fromRGB(110, 170, 80),
}

local CORES_BARRIL = {
	P.VermelhoPerigo,
	P.AzulMacacao,
	P.AmareloCuidado,
	P.VerdeEscuro,
	P.LaranjaFerrugem,
}

-- Caixa nominal (X, Y, Z) de cada prop, usada pra encaixar modelos importados.
local SIZES: { [string]: Vector3 } = {
	pneu = Vector3.new(3.2, 1.1, 3.2),
	pilha_pneus = Vector3.new(5, 5.5, 4),
	barril = Vector3.new(2.6, 3.6, 2.6),
	tambores = Vector3.new(7, 3.6, 6),
	caixote = Vector3.new(3, 3, 3),
	caixotes = Vector3.new(4, 6, 4),
	pallet = Vector3.new(4, 1, 4),
	carro_amassado = Vector3.new(5, 5, 10),
	muralha_carros = Vector3.new(14, 7, 4),
	conteiner = Vector3.new(20, 8.6, 8),
	poste_luz = Vector3.new(2, 16.5, 5),
	placa = Vector3.new(9, 7.5, 1),
	placa_madeira = Vector3.new(7, 6, 1),
	arvore = Vector3.new(7, 13, 7),
	pinheiro = Vector3.new(7, 12, 7),
	arbusto = Vector3.new(3.5, 2.4, 3.5),
	pedra = Vector3.new(4, 2.4, 3.5),
	poca = Vector3.new(6, 0.1, 6),
	monte_sucata = Vector3.new(10, 4.5, 7),
	eletro = Vector3.new(3, 5, 3),
	cone = Vector3.new(1.4, 1.7, 1.4),
	cachorro = Vector3.new(2, 2, 5.5),
	casinha = Vector3.new(4.2, 4.6, 4.2),
	tigela = Vector3.new(1.2, 0.4, 1.2),
	guindaste_fundo = Vector3.new(6, 44, 48),
	banco = Vector3.new(5.6, 3.3, 2),
	arara = Vector3.new(6, 5.5, 2),
	manequim = Vector3.new(2.6, 7.2, 2),
	morro = Vector3.new(88, 28, 88),
	canteiro = Vector3.new(6, 2, 2.5),
	lixeira = Vector3.new(1.8, 2.8, 1.8),
	barreira = Vector3.new(9, 2.2, 1.4),
	engrenagem = Vector3.new(5, 5, 1),
	monumento = Vector3.new(18, 13, 18),
}

-- ===== atalhos =====

-- peça de corpo (colide se o prop for solid)
local function so(mat: Enum.Material?): BlockOpts
	return { deco = true, material = mat }
end
-- peça de enfeite (nunca colide)
local function de(mat: Enum.Material?): BlockOpts
	return { collide = false, material = mat }
end

local function pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function jitter(rng: Random, amount: number): number
	return (rng:NextNumber() * 2 - 1) * amount
end

local function rad(deg: number): number
	return math.rad(deg)
end

-- peça fina ligando dois pontos (cabos, tirantes)
local function beam(m: Model, name: string, a: Vector3, b: Vector3, thick: number, color: Color3)
	local len = (b - a).Magnitude
	Blocks.part(
		m,
		name,
		Vector3.new(thick, thick, len),
		CFrame.lookAt((a + b) / 2, b),
		color,
		de(M.Metal)
	)
end

-- engrenagem com eixo no Z local do cf (de pé, de frente pra -Z)
local function gear(m: Model, cf: CFrame, dia: number, teeth: number, color: Color3)
	Blocks.cylZ(m, "Engrenagem", dia * 0.18, dia, cf, color, so(M.Metal))
	local tooth = dia * 0.2
	for i = 0, teeth - 1 do
		local a = (i / teeth) * math.pi * 2
		Blocks.part(
			m,
			"Dente",
			Vector3.new(tooth, tooth, dia * 0.16),
			cf * CFrame.Angles(0, 0, a) * CFrame.new(0, dia / 2 + tooth * 0.3, 0),
			color,
			de(M.Metal)
		)
	end
	Blocks.cylZ(m, "Eixo", dia * 0.24, dia * 0.3, cf, P.AzulNoite, de(M.Metal))
end

-- barril com a base no cf (eixo = Y local)
local function barrel(m: Model, base: CFrame, color: Color3)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.3)
	Blocks.cyl(m, "Barril", 3.4, 2.4, base * CFrame.new(0, 1.7, 0), color, so())
	for _, y in { 1.0, 2.4 } do
		Blocks.cyl(m, "Aro", 0.22, 2.52, base * CFrame.new(0, y, 0), dark, de())
	end
	Blocks.cyl(m, "Tampa", 0.06, 2.0, base * CFrame.new(0, 3.42, 0), dark, de())
end

local function tire(m: Model, cf: CFrame, standing: boolean)
	if standing then
		Blocks.cylX(m, "Pneu", 1.05, 3.2, cf, C.Pneu, so())
		Blocks.cylX(m, "Buraco", 1.08, 1.5, cf, C.Buraco, de())
	else
		Blocks.cyl(m, "Pneu", 1.05, 3.2, cf, C.Pneu, so())
		Blocks.cyl(m, "Buraco", 1.08, 1.5, cf, C.Buraco, de())
	end
end

-- carro "cubo" (prensado) — base no cf, comprido no X
local function crushedCar(m: Model, cf: CFrame, rng: Random)
	local col = pick(rng, CORES_CARRO):Lerp(Color3.fromRGB(150, 140, 130), 0.25)
	Blocks.part(m, "CarroPrensado", Vector3.new(7, 2.2, 3.6), cf * CFrame.new(0, 1.1, 0), col, so())
	Blocks.part(
		m,
		"Janelas",
		Vector3.new(4.4, 0.5, 3.66),
		cf * CFrame.new(jitter(rng, 1), 1.1 + jitter(rng, 0.5), 0),
		C.Vidro:Lerp(C.Pneu, 0.35),
		de()
	)
	if rng:NextNumber() < 0.45 then
		Blocks.part(
			m,
			"Ferrugem",
			Vector3.new(2.2, 1.2, 3.68),
			cf * CFrame.new(jitter(rng, 2.2), 1.2, 0),
			P.LaranjaFerrugem,
			de(M.CorrodedMetal)
		)
	end
end

-- ===== props =====

local builders: { [string]: Builder } = {}

builders.pneu = function(m, cf, rng)
	if rng:NextNumber() < 0.5 then
		tire(m, cf * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, rng:NextNumber() * 6, 0), false)
	else
		tire(
			m,
			cf
				* CFrame.new(0, 1.55, 0)
				* CFrame.Angles(0, rng:NextNumber() * 6, rad(jitter(rng, 12))),
			true
		)
	end
end

builders.pilha_pneus = function(m, cf, rng)
	local n = rng:NextInteger(3, 5)
	for i = 1, n do
		Blocks.cyl(
			m,
			"Pneu",
			1.05,
			3.2,
			cf * CFrame.new(jitter(rng, 0.3), 0.525 + (i - 1) * 1.05, jitter(rng, 0.3)),
			C.Pneu,
			so()
		)
	end
	Blocks.cyl(m, "Buraco", 0.06, 1.5, cf * CFrame.new(0, n * 1.05 + 0.01, 0), C.Buraco, de())
	if rng:NextNumber() < 0.6 then
		-- um pneu encostado na pilha
		tire(m, cf * CFrame.new(2.1, 1.5, 0.3) * CFrame.Angles(0, rad(90), rad(14)), true)
	end
end

builders.barril = function(m, cf, rng, o)
	barrel(m, cf, o.color or pick(rng, CORES_BARRIL))
end

builders.tambores = function(m, cf, rng)
	local spots = { Vector2.new(-1.3, -0.4), Vector2.new(1.3, -0.6), Vector2.new(0, 1.6) }
	for _, s in spots do
		if rng:NextNumber() < 0.85 then
			barrel(
				m,
				cf * CFrame.new(s.X, 0, s.Y) * CFrame.Angles(0, rng:NextNumber() * 6, 0),
				pick(rng, CORES_BARRIL)
			)
		end
	end
	-- um tombado, vazando óleo
	local yaw = rng:NextNumber() * 6
	barrel(
		m,
		cf
			* CFrame.new(-2.8, 1.2, 1.8)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(0, 0, rad(90))
			* CFrame.new(0, -1.7, 0),
		pick(rng, CORES_BARRIL)
	)
	Blocks.cyl(m, "Oleo", 0.04, 3.2, cf * CFrame.new(-3.4, 0.03, 3), C.Oleo, de())
end

local function crate(m: Model, cf: CFrame, size: number)
	Blocks.part(
		m,
		"Caixote",
		Vector3.new(size, size, size),
		cf * CFrame.new(0, size / 2, 0),
		C.Madeira,
		so(M.Wood)
	)
	for _, y in { 0.2, 0.8 } do
		Blocks.part(
			m,
			"Ripa",
			Vector3.new(size + 0.1, size * 0.14, size + 0.1),
			cf * CFrame.new(0, size * y, 0),
			C.MadeiraEscura,
			de(M.Wood)
		)
	end
end

builders.caixote = function(m, cf, rng)
	crate(m, cf * CFrame.Angles(0, rng:NextNumber() * 6, 0), 3)
end

builders.caixotes = function(m, cf, rng)
	crate(m, cf * CFrame.Angles(0, jitter(rng, 0.3), 0), 3)
	crate(m, cf * CFrame.new(0.3, 3, 0.2) * CFrame.Angles(0, jitter(rng, 0.6), 0), 2.6)
	if rng:NextNumber() < 0.5 then
		crate(m, cf * CFrame.new(3.2, 0, 0.5) * CFrame.Angles(0, jitter(rng, 0.5), 0), 2.4)
	end
end

builders.pallet = function(m, cf, rng)
	local n = rng:NextInteger(1, 3)
	for i = 0, n - 1 do
		local c = cf * CFrame.new(0, i * 0.8, 0) * CFrame.Angles(0, jitter(rng, 0.15), 0)
		Blocks.part(
			m,
			"Tabuas",
			Vector3.new(4, 0.25, 4),
			c * CFrame.new(0, 0.68, 0),
			C.Madeira,
			so(M.Wood)
		)
		Blocks.part(
			m,
			"Tacos",
			Vector3.new(4, 0.55, 3.2),
			c * CFrame.new(0, 0.28, 0),
			C.MadeiraEscura,
			de(M.Wood)
		)
	end
end

builders.carro_amassado = function(m, cf, rng, o)
	local col = (o.color or pick(rng, CORES_CARRO)):Lerp(Color3.fromRGB(150, 140, 130), 0.2)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.18)
	local b = cf * CFrame.Angles(0, 0, rad(jitter(rng, 5)))
	Blocks.part(m, "Lataria", Vector3.new(4.4, 1.8, 9), b * CFrame.new(0, 1.6, 0), col, so())
	Blocks.part(
		m,
		"Capo",
		Vector3.new(3.6, 0.3, 2.4),
		b * CFrame.new(jitter(rng, 0.3), 2.55, -2.9) * CFrame.Angles(rad(jitter(rng, 6)), 0, 0),
		P.LaranjaFerrugem,
		de(M.CorrodedMetal)
	)
	local cab = b
		* CFrame.new(0, 3.35, 0.8)
		* CFrame.Angles(rad(jitter(rng, 4)), 0, rad(jitter(rng, 5)))
	Blocks.part(m, "Cabine", Vector3.new(4, 1.7, 3.4), cab, dark, so())
	Blocks.wedge(
		m,
		"ParaBrisa",
		Vector3.new(3.8, 1.6, 1.3),
		cab * CFrame.new(0, -0.05, -2.35),
		C.Vidro,
		de()
	)
	Blocks.wedge(
		m,
		"VidroTras",
		Vector3.new(3.8, 1.6, 1.1),
		cab * CFrame.new(0, -0.05, 2.25) * CFrame.Angles(0, math.pi, 0),
		C.Vidro,
		de()
	)
	Blocks.part(
		m,
		"Janelas",
		Vector3.new(4.06, 0.9, 2.6),
		cab * CFrame.new(0, 0.25, 0),
		C.Vidro,
		de()
	)
	local missing = rng:NextInteger(0, 5) -- às vezes falta uma roda
	local i = 0
	for _, z in { -3, 3 } do
		for _, x in { -2.1, 2.1 } do
			i += 1
			if i ~= missing then
				Blocks.cylX(m, "Roda", 0.9, 1.8, b * CFrame.new(x, 0.9, z), C.Pneu, de())
			end
		end
	end
	for _, z in { -4.6, 4.6 } do
		Blocks.part(
			m,
			"Parachoque",
			Vector3.new(4.6, 0.6, 0.5),
			b * CFrame.new(0, 1.0, z),
			P.CinzaAco,
			de(M.Metal)
		)
	end
	for _, x in { -1.5, 1.5 } do
		Blocks.part(
			m,
			"Farol",
			Vector3.new(0.9, 0.5, 0.2),
			b * CFrame.new(x, 1.95, -4.52),
			Color3.fromRGB(255, 240, 180),
			de()
		)
	end
end

builders.muralha_carros = function(m, cf, rng)
	local layers = rng:NextInteger(2, 3)
	for layer = 0, layers - 1 do
		local count = if layer == layers - 1 and rng:NextNumber() < 0.5 then 1 else 2
		for k = 1, count do
			local x = if count == 1 then jitter(rng, 2) else (k == 1 and -3.6 or 3.6)
			crushedCar(
				m,
				cf
					* CFrame.new(x + jitter(rng, 0.4), layer * 2.25, jitter(rng, 0.3))
					* CFrame.Angles(0, rad(jitter(rng, 5)), 0),
				rng
			)
		end
	end
end

builders.conteiner = function(m, cf, rng, o)
	local col = o.color
		or pick(rng, {
			P.LaranjaFerrugem,
			P.AzulMacacao,
			P.VerdeEscuro,
			P.VermelhoPerigo,
			Color3.fromRGB(64, 150, 160),
		})
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.25)
	Blocks.part(
		m,
		"Conteiner",
		Vector3.new(20, 8.6, 8),
		cf * CFrame.new(0, 4.3, 0),
		col,
		so(M.Metal)
	)
	for _, z in { -4.05, 4.05 } do
		for _, x in { -6, 0, 6 } do
			Blocks.part(
				m,
				"Nervura",
				Vector3.new(0.5, 8, 0.15),
				cf * CFrame.new(x, 4.3, z),
				dark,
				de()
			)
		end
	end
	for _, y in { 0.3, 8.35 } do
		Blocks.part(m, "Trilho", Vector3.new(20.1, 0.5, 8.1), cf * CFrame.new(0, y, 0), dark, de())
	end
	for _, z in { -1.2, 1.2 } do
		Blocks.part(
			m,
			"Trava",
			Vector3.new(0.15, 7.6, 0.3),
			cf * CFrame.new(10.06, 4.3, z),
			P.CinzaAco,
			de()
		)
	end
	Blocks.part(
		m,
		"Ferrugem",
		Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(1.5, 3), 8.12),
		cf * CFrame.new(jitter(rng, 6), rng:NextNumber(1.5, 6), 0),
		P.LaranjaFerrugem,
		de(M.CorrodedMetal)
	)
end

builders.poste_luz = function(m, cf)
	Blocks.part(
		m,
		"Base",
		Vector3.new(1.4, 0.8, 1.4),
		cf * CFrame.new(0, 0.4, 0),
		C.Concreto,
		so(M.Concrete)
	)
	Blocks.part(
		m,
		"Poste",
		Vector3.new(0.6, 16, 0.6),
		cf * CFrame.new(0, 8.4, 0),
		P.AzulNoite,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Braco",
		Vector3.new(0.4, 0.4, 4.4),
		cf * CFrame.new(0, 16.1, -2),
		P.AzulNoite,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Luminaria",
		Vector3.new(1.2, 0.6, 2),
		cf * CFrame.new(0, 15.8, -4),
		P.CinzaAco,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Lampada",
		Vector3.new(0.8, 0.2, 1.4),
		cf * CFrame.new(0, 15.45, -4),
		Color3.fromRGB(255, 226, 150),
		de(M.Neon)
	)
end

-- Placa em forma de seta, apontando pro -X local (a ponta fica em x = -4.6).
builders.placa = function(m, cf, _rng, o)
	local text = o.text or "FERRO-VELHOS"
	for _, x in { -2.6, 2.6 } do
		Blocks.part(
			m,
			"Poste",
			Vector3.new(0.5, 7, 0.5),
			cf * CFrame.new(x, 3.5, 0),
			C.Madeira,
			so(M.Wood)
		)
	end
	local board = Blocks.part(
		m,
		"Placa",
		Vector3.new(8, 2.4, 0.4),
		cf * CFrame.new(0.4, 6, 0),
		o.color or P.AzulMacacao,
		so()
	)
	Blocks.part(
		m,
		"Ponta",
		Vector3.new(1.7, 1.7, 0.4),
		cf * CFrame.new(-3.6, 6, 0) * CFrame.Angles(0, 0, rad(45)),
		o.color or P.AzulMacacao,
		de()
	)
	-- quem olha a face da frente vê a ponta à direita; quem olha a de trás, à esquerda
	Blocks.surfaceText(board, Enum.NormalId.Front, text .. " →", P.BrancoGelo, 30)
	Blocks.surfaceText(board, Enum.NormalId.Back, "← " .. text, P.BrancoGelo, 30)
end

-- Placa de madeira torta pintada à mão (fase 1 do terreno)
builders.placa_madeira = function(m, cf, _rng, o)
	Blocks.part(
		m,
		"Estaca",
		Vector3.new(0.6, 6, 0.6),
		cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, rad(5)),
		C.MadeiraEscura,
		so(M.Wood)
	)
	local board = Blocks.part(
		m,
		"Tabua",
		Vector3.new(7, 2.4, 0.35),
		cf * CFrame.new(0.2, 4.9, -0.4) * CFrame.Angles(0, 0, rad(-7)),
		C.Madeira,
		so(M.Wood)
	)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Blocks.surfaceText(
			board,
			face,
			o.text or "FERRO-VELHO",
			P.VermelhoPerigo,
			30,
			Enum.Font.PermanentMarker
		)
	end
end

builders.arvore = function(m, cf, rng)
	local h = rng:NextNumber(4.5, 7)
	local c1 = pick(rng, C.Folhas)
	Blocks.part(
		m,
		"Tronco",
		Vector3.new(1.3, h, 1.3),
		cf * CFrame.new(0, h / 2, 0),
		C.Tronco,
		so(M.Wood)
	)
	local yaw = rng:NextNumber() * 6
	Blocks.part(
		m,
		"Copa",
		Vector3.new(7, 4.4, 7),
		cf * CFrame.new(0, h + 1.6, 0) * CFrame.Angles(0, yaw, 0),
		c1,
		de()
	)
	Blocks.part(
		m,
		"Copa2",
		Vector3.new(4.8, 3.4, 4.8),
		cf
			* CFrame.new(jitter(rng, 0.6), h + 4.6, jitter(rng, 0.6))
			* CFrame.Angles(0, yaw + rad(45), 0),
		c1:Lerp(Color3.new(1, 1, 0.8), 0.12),
		de()
	)
end

builders.pinheiro = function(m, cf, rng)
	Blocks.part(
		m,
		"Tronco",
		Vector3.new(1.2, 3, 1.2),
		cf * CFrame.new(0, 1.5, 0),
		C.Tronco,
		so(M.Wood)
	)
	local col = C.FolhaPinho:Lerp(pick(rng, C.Folhas), rng:NextNumber() * 0.4)
	local yaw = rng:NextNumber() * 6
	local y = 3
	for i, w in { 6.6, 4.8, 2.8 } do
		local hh = 3.2 - i * 0.3
		Blocks.part(
			m,
			"Galhos",
			Vector3.new(w, hh, w),
			cf * CFrame.new(0, y + hh / 2, 0) * CFrame.Angles(0, yaw + i * rad(45), 0),
			col:Lerp(Color3.new(1, 1, 1), i * 0.05),
			de()
		)
		y += hh * 0.85
	end
end

builders.arbusto = function(m, cf, rng)
	local col = pick(rng, C.Folhas)
	local yaw = rng:NextNumber() * 6
	Blocks.part(
		m,
		"Arbusto",
		Vector3.new(3.2, 2.2, 3),
		cf * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, yaw, 0),
		col,
		de()
	)
	Blocks.part(
		m,
		"Arbusto2",
		Vector3.new(2.2, 1.8, 2.3),
		cf * CFrame.new(1.1, 1.5, 0.6) * CFrame.Angles(0, yaw + 0.7, 0),
		col:Lerp(Color3.new(1, 1, 0.8), 0.15),
		de()
	)
	if rng:NextNumber() < 0.3 then
		local flor = pick(rng, { P.VermelhoPerigo, P.AmareloCuidado, P.BrancoGelo, P.RoxoEspecial })
		Blocks.part(
			m,
			"Flor",
			Vector3.new(0.5, 0.5, 0.5),
			cf * CFrame.new(-0.6, 2.3, -0.8),
			flor,
			de()
		)
		Blocks.part(
			m,
			"Flor",
			Vector3.new(0.5, 0.5, 0.5),
			cf * CFrame.new(1.4, 2.5, 0.2),
			flor,
			de()
		)
	end
end

builders.pedra = function(m, cf, rng)
	local s = Vector3.new(rng:NextNumber(2, 4), rng:NextNumber(1.2, 2.4), rng:NextNumber(2, 3.5))
	Blocks.part(
		m,
		"Pedra",
		s,
		cf
			* CFrame.new(0, s.Y / 2 - 0.2, 0)
			* CFrame.Angles(rad(jitter(rng, 8)), rng:NextNumber() * 6, rad(jitter(rng, 8))),
		C.Pedra,
		so(M.Slate)
	)
	if rng:NextNumber() < 0.5 then
		Blocks.part(
			m,
			"Pedra2",
			s * 0.5,
			cf
				* CFrame.new(s.X * 0.6, s.Y * 0.2, s.Z * 0.3)
				* CFrame.Angles(0, rng:NextNumber() * 6, rad(12)),
			C.PedraEscura,
			de(M.Slate)
		)
	end
end

builders.poca = function(m, cf, rng)
	local d = rng:NextNumber(3, 5.5)
	Blocks.cyl(
		m,
		"Poca",
		0.05,
		d,
		cf * CFrame.new(0, 0.03, 0),
		C.Agua,
		{ collide = false, transparency = 0.15 }
	)
	Blocks.cyl(
		m,
		"Poca",
		0.05,
		d * 0.65,
		cf * CFrame.new(d * 0.45, 0.031, d * 0.2),
		C.Agua,
		{ collide = false, transparency = 0.15 }
	)
end

builders.monte_sucata = function(m, cf, rng)
	local yaw = cf * CFrame.Angles(0, jitter(rng, 0.4), 0)
	-- duas cunhas costas com costas = monte em "telhado"
	for _, side in { 0, math.pi } do
		Blocks.wedge(
			m,
			"Monte",
			Vector3.new(9, 3.2, 3.4),
			yaw * CFrame.Angles(0, side, 0) * CFrame.new(0, 1.6, -1.7),
			P.LaranjaFerrugem,
			so(M.CorrodedMetal)
		)
	end
	local cross = yaw * CFrame.new(rng:NextNumber(-2, 2), 0, 0) * CFrame.Angles(0, rad(90), 0)
	for _, side in { 0, math.pi } do
		Blocks.wedge(
			m,
			"Monte2",
			Vector3.new(5.5, 2.4, 2.4),
			cross * CFrame.Angles(0, side, 0) * CFrame.new(0, 1.2, -1.2),
			P.CinzaAco,
			so(M.Metal)
		)
	end
	-- pedaços espetados
	for _ = 1, 5 do
		local x = rng:NextNumber(-3.6, 3.6)
		local z = rng:NextNumber(-1.4, 1.4)
		local y = 2.6 - math.abs(z) * 1.2 + rng:NextNumber(0, 0.5)
		local c = yaw
			* CFrame.new(x, y, z)
			* CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, rng:NextNumber() * 6)
		local kind = rng:NextInteger(1, 5)
		if kind == 1 then
			Blocks.cylX(m, "Cano", rng:NextNumber(3, 5), 0.6, c, P.CinzaAco, de(M.Metal))
		elseif kind == 2 then
			Blocks.part(m, "Chapa", Vector3.new(2.8, 0.2, 2), c, pick(rng, CORES_CARRO), de())
		elseif kind == 3 then
			Blocks.cylX(m, "Pneu", 0.9, 2.6, c, C.Pneu, de())
		elseif kind == 4 then
			Blocks.cylX(m, "RodaBici", 0.15, 2.4, c, P.AzulNoite, de())
		else
			Blocks.cylX(m, "Engrenagem", 0.5, 1.6, c, P.AmareloCuidado, de(M.Metal))
		end
	end
end

builders.eletro = function(m, cf, rng)
	local tilt = cf * CFrame.Angles(rad(jitter(rng, 6)), rng:NextNumber() * 6, rad(jitter(rng, 6)))
	local kind = rng:NextInteger(1, 3)
	local col = C.Eletro:Lerp(pick(rng, { P.AmareloCuidado, P.AzulMacacao, C.Eletro }), 0.2)
	if kind == 1 then
		Blocks.part(
			m,
			"Geladeira",
			Vector3.new(2.6, 5, 2.4),
			tilt * CFrame.new(0, 2.5, 0),
			col,
			so()
		)
		Blocks.part(
			m,
			"Porta",
			Vector3.new(2.64, 0.12, 2.44),
			tilt * CFrame.new(0, 3.4, 0),
			C.PedraEscura,
			de()
		)
		Blocks.part(
			m,
			"Puxador",
			Vector3.new(0.2, 1.4, 0.2),
			tilt * CFrame.new(0.9, 2.4, -1.25),
			P.CinzaAco,
			de()
		)
	elseif kind == 2 then
		Blocks.part(
			m,
			"Lavadora",
			Vector3.new(2.6, 2.8, 2.6),
			tilt * CFrame.new(0, 1.4, 0),
			col,
			so()
		)
		Blocks.cylZ(
			m,
			"Portinha",
			0.1,
			1.8,
			tilt * CFrame.new(0, 1.3, -1.32),
			C.Vidro:Lerp(C.Pneu, 0.4),
			de()
		)
		Blocks.part(
			m,
			"Painel",
			Vector3.new(2.62, 0.5, 0.1),
			tilt * CFrame.new(0, 2.5, -1.3),
			P.AzulNoite,
			de()
		)
	else
		Blocks.part(m, "Fogao", Vector3.new(2.6, 2.6, 2.4), tilt * CFrame.new(0, 1.3, 0), col, so())
		Blocks.part(
			m,
			"Forno",
			Vector3.new(1.9, 1.2, 0.1),
			tilt * CFrame.new(0, 1.1, -1.22),
			C.Preto,
			de()
		)
		for _, x in { -0.6, 0.6 } do
			Blocks.cyl(m, "Boca", 0.12, 0.8, tilt * CFrame.new(x, 2.64, -0.4), C.Preto, de())
		end
	end
end

builders.cone = function(m, cf)
	Blocks.part(
		m,
		"Base",
		Vector3.new(1.4, 0.2, 1.4),
		cf * CFrame.new(0, 0.1, 0),
		P.LaranjaFerrugem,
		de()
	)
	Blocks.part(
		m,
		"Cone",
		Vector3.new(0.9, 0.9, 0.9),
		cf * CFrame.new(0, 0.65, 0),
		P.LaranjaFerrugem,
		de()
	)
	Blocks.part(
		m,
		"Faixa",
		Vector3.new(0.75, 0.25, 0.75),
		cf * CFrame.new(0, 1.22, 0),
		P.BrancoGelo,
		de()
	)
	Blocks.part(
		m,
		"Ponta",
		Vector3.new(0.5, 0.5, 0.5),
		cf * CFrame.new(0, 1.45, 0),
		P.LaranjaFerrugem,
		de()
	)
end

-- Ferrugem, o cachorro do ferro-velho (deitado, olhando pro -Z)
builders.cachorro = function(m, cf)
	local col, dark, light = C.Cachorro, C.CachorroEscuro, C.CachorroClaro
	Blocks.part(m, "Corpo", Vector3.new(1.8, 1.2, 3), cf * CFrame.new(0, 0.6, 0.3), col, so())
	Blocks.part(m, "Anca", Vector3.new(2, 1.3, 1.2), cf * CFrame.new(0, 0.65, 1.5), col, de())
	local head = Blocks.part(
		m,
		"Cabeca",
		Vector3.new(1.4, 1.3, 1.3),
		cf * CFrame.new(0, 1.3, -1.6),
		col,
		de()
	)
	Blocks.part(
		m,
		"Focinho",
		Vector3.new(0.8, 0.6, 0.7),
		cf * CFrame.new(0, 1.05, -2.5),
		light,
		de()
	)
	Blocks.part(
		m,
		"Nariz",
		Vector3.new(0.35, 0.25, 0.2),
		cf * CFrame.new(0, 1.3, -2.86),
		C.Preto,
		de()
	)
	for _, x in { -0.35, 0.35 } do
		Blocks.part(
			m,
			"Olho",
			Vector3.new(0.18, 0.26, 0.1),
			cf * CFrame.new(x, 1.6, -2.27),
			C.Preto,
			de()
		)
	end
	for _, x in { -1, 1 } do
		Blocks.part(
			m,
			"Orelha",
			Vector3.new(0.3, 0.9, 0.6),
			cf * CFrame.new(0.75 * x, 1.35, -1.5) * CFrame.Angles(0, 0, rad(18 * x)),
			dark,
			de()
		)
		Blocks.part(
			m,
			"Pata",
			Vector3.new(0.45, 0.4, 1.3),
			cf * CFrame.new(0.5 * x, 0.2, -2.1),
			col,
			de()
		)
	end
	Blocks.part(
		m,
		"Rabo",
		Vector3.new(0.3, 0.3, 1.4),
		cf * CFrame.new(0.5, 0.4, 2.4) * CFrame.Angles(0, rad(35), 0),
		dark,
		de()
	)
	Blocks.part(m, "Mancha", Vector3.new(1, 0.1, 1.2), cf * CFrame.new(0.25, 1.22, 0.6), dark, de())
	Blocks.part(
		m,
		"Coleira",
		Vector3.new(1.46, 0.25, 1.36),
		cf * CFrame.new(0, 0.85, -1.15),
		P.VermelhoPerigo,
		de()
	)
	local bb = Blocks.billboard(head, "Ferrugem", P.LaranjaFerrugem, 1.8, 40)
	bb.Size = UDim2.fromOffset(120, 30)
end

builders.casinha = function(m, cf, _rng, o)
	Blocks.part(
		m,
		"Casinha",
		Vector3.new(3.6, 3, 3.6),
		cf * CFrame.new(0, 1.5, 0),
		C.Madeira,
		so(M.Wood)
	)
	for _, side in { 0, math.pi } do
		Blocks.wedge(
			m,
			"Telhado",
			Vector3.new(4.2, 1.6, 2.2),
			cf * CFrame.Angles(0, side, 0) * CFrame.new(0, 3.8, -1.1),
			P.VermelhoPerigo,
			so()
		)
	end
	Blocks.part(
		m,
		"Porta",
		Vector3.new(1.5, 1.9, 0.1),
		cf * CFrame.new(0, 0.95, -1.81),
		C.Buraco,
		de()
	)
	local plate = Blocks.part(
		m,
		"Nome",
		Vector3.new(2.2, 0.55, 0.1),
		cf * CFrame.new(0, 2.4, -1.83),
		P.BrancoGelo,
		de()
	)
	Blocks.surfaceText(plate, Enum.NormalId.Front, o.text or "FERRUGEM", P.LaranjaFerrugem, 40)
end

builders.tigela = function(m, cf)
	Blocks.cyl(m, "Tigela", 0.4, 1.2, cf * CFrame.new(0, 0.2, 0), P.AzulMacacao, de())
	Blocks.cyl(m, "Racao", 0.42, 0.9, cf * CFrame.new(0, 0.22, 0), C.Terra, de())
	Blocks.part(
		m,
		"Osso",
		Vector3.new(1, 0.25, 0.3),
		cf * CFrame.new(1.3, 0.13, 0.4) * CFrame.Angles(0, 0.6, 0),
		P.BrancoGelo,
		de()
	)
end

-- Guindaste de torre ao fundo (silhueta no horizonte)
builders.guindaste_fundo = function(m, cf, rng)
	local H = rng:NextNumber(30, 38)
	local Y = P.AmareloCuidado
	Blocks.part(
		m,
		"Base",
		Vector3.new(4.4, 1.5, 4.4),
		cf * CFrame.new(0, 0.75, 0),
		C.Concreto,
		so(M.Concrete)
	)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -1.2, 1.2 } do
			Blocks.part(
				m,
				"Mastro",
				Vector3.new(0.5, H, 0.5),
				cf * CFrame.new(x, 1.5 + H / 2, z),
				Y,
				so(M.Metal)
			)
		end
	end
	local i = 0
	for y = 6, H - 2, 6 do
		i += 1
		local rot = if i % 2 == 0 then CFrame.Angles(0, rad(90), 0) else CFrame.new()
		Blocks.part(
			m,
			"Trelica",
			Vector3.new(2.9, 0.35, 2.9),
			cf * CFrame.new(0, 1.5 + y, 0) * rot * CFrame.Angles(0, 0, rad(35)),
			Y,
			de(M.Metal)
		)
	end
	local top = cf * CFrame.new(0, 1.5 + H, 0) * CFrame.Angles(0, rng:NextNumber() * 6, 0)
	Blocks.part(
		m,
		"Cabine",
		Vector3.new(2.6, 2.2, 2.6),
		top * CFrame.new(0, 1.1, -1.4),
		Y,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Vidro",
		Vector3.new(2.4, 1, 0.1),
		top * CFrame.new(0, 1.4, -2.72),
		C.Vidro,
		de()
	)
	Blocks.part(m, "Lanca", Vector3.new(1.4, 1.4, 32), top * CFrame.new(0, 2.9, 14), Y, de(M.Metal))
	Blocks.part(
		m,
		"ContraLanca",
		Vector3.new(1.4, 1, 10),
		top * CFrame.new(0, 2.7, -7),
		Y,
		de(M.Metal)
	)
	Blocks.part(
		m,
		"Contrapeso",
		Vector3.new(3, 2.4, 3),
		top * CFrame.new(0, 1.8, -10),
		C.Concreto,
		de(M.Concrete)
	)
	Blocks.part(m, "Pico", Vector3.new(0.7, 5, 0.7), top * CFrame.new(0, 6, 0), Y, de(M.Metal))
	local peak = (top * CFrame.new(0, 8.4, 0)).Position
	beam(m, "Tirante", peak, (top * CFrame.new(0, 3.5, 26)).Position, 0.2, P.AzulNoite)
	beam(m, "Tirante", peak, (top * CFrame.new(0, 3.2, -11)).Position, 0.2, P.AzulNoite)
	local hookZ = rng:NextNumber(12, 26)
	local drop = rng:NextNumber(8, H - 6)
	Blocks.part(
		m,
		"Cabo",
		Vector3.new(0.2, drop, 0.2),
		top * CFrame.new(0, 2.2 - drop / 2, hookZ),
		P.AzulNoite,
		de()
	)
	Blocks.cyl(
		m,
		"Ima",
		0.8,
		3,
		top * CFrame.new(0, 2.2 - drop - 0.4, hookZ),
		P.VermelhoPerigo,
		de(M.Metal)
	)
end

builders.banco = function(m, cf)
	for _, x in { -2.3, 2.3 } do
		Blocks.part(
			m,
			"Pe",
			Vector3.new(0.4, 1.5, 1.8),
			cf * CFrame.new(x, 0.75, 0),
			P.AzulNoite,
			so(M.Metal)
		)
	end
	Blocks.part(
		m,
		"Assento",
		Vector3.new(5.6, 0.3, 1.8),
		cf * CFrame.new(0, 1.6, 0),
		C.Madeira,
		so(M.Wood)
	)
	Blocks.part(
		m,
		"Encosto",
		Vector3.new(5.6, 1.3, 0.25),
		cf * CFrame.new(0, 2.6, 0.85) * CFrame.Angles(rad(-10), 0, 0),
		C.Madeira,
		de(M.Wood)
	)
end

builders.arara = function(m, cf, rng)
	for _, x in { -2.6, 2.6 } do
		Blocks.part(
			m,
			"Pe",
			Vector3.new(0.3, 0.2, 2),
			cf * CFrame.new(x, 0.1, 0),
			P.AzulNoite,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Haste",
			Vector3.new(0.25, 5, 0.25),
			cf * CFrame.new(x, 2.6, 0),
			P.CinzaAco,
			de(M.Metal)
		)
	end
	Blocks.cylX(m, "Barra", 5.6, 0.22, cf * CFrame.new(0, 5, 0), P.CinzaAco, de(M.Metal))
	local cores = {
		P.AzulMacacao,
		P.LaranjaFerrugem,
		P.VerdeEscuro,
		P.RoxoEspecial,
		P.VermelhoPerigo,
		P.AmareloCuidado,
	}
	for i = 0, 3 do
		Blocks.part(
			m,
			"Macacao",
			Vector3.new(0.9, 2.8, 0.45),
			cf * CFrame.new(-1.8 + i * 1.2, 3.5, 0) * CFrame.Angles(0, rad(70 + jitter(rng, 15)), 0),
			pick(rng, cores),
			de(M.Fabric)
		)
	end
end

builders.manequim = function(m, cf, _rng, o)
	local roupa = o.color or P.AzulMacacao
	Blocks.cyl(m, "Base", 0.3, 2, cf * CFrame.new(0, 0.15, 0), P.AzulNoite, de())
	Blocks.part(
		m,
		"Haste",
		Vector3.new(0.25, 1.2, 0.25),
		cf * CFrame.new(0, 0.9, 0),
		P.CinzaAco,
		de()
	)
	Blocks.part(
		m,
		"Pernas",
		Vector3.new(1.6, 2.2, 0.9),
		cf * CFrame.new(0, 2.6, 0),
		roupa,
		so(M.Fabric)
	)
	Blocks.part(
		m,
		"Tronco",
		Vector3.new(1.8, 2, 1),
		cf * CFrame.new(0, 4.7, 0),
		roupa,
		de(M.Fabric)
	)
	Blocks.part(
		m,
		"Bolso",
		Vector3.new(0.7, 0.6, 0.05),
		cf * CFrame.new(0.35, 5, -0.52),
		P.AmareloCuidado,
		de()
	)
	for _, x in { -1.25, 1.25 } do
		Blocks.part(
			m,
			"Braco",
			Vector3.new(0.6, 2, 0.7),
			cf * CFrame.new(x, 4.6, 0),
			roupa,
			de(M.Fabric)
		)
	end
	Blocks.part(
		m,
		"Cabeca",
		Vector3.new(1.1, 1.1, 1.1),
		cf * CFrame.new(0, 6.3, 0),
		Color3.fromRGB(236, 230, 220),
		de()
	)
	Blocks.part(
		m,
		"Capacete",
		Vector3.new(1.35, 0.55, 1.35),
		cf * CFrame.new(0, 7.05, 0),
		P.AmareloCuidado,
		de()
	)
	Blocks.part(
		m,
		"Aba",
		Vector3.new(1.6, 0.15, 1.8),
		cf * CFrame.new(0, 6.82, -0.15),
		P.AmareloCuidado,
		de()
	)
end

-- Morro low-poly (tamanho base 88 x 28; use opts.scale)
builders.morro = function(m, cf, rng, o)
	local base = o.color or C.Folhas[2]:Lerp(Color3.fromRGB(60, 110, 70), rng:NextNumber(0.1, 0.4))
	local top = base:Lerp(Color3.new(1, 1, 0.75), 0.12)
	local c = cf * CFrame.Angles(0, rng:NextNumber() * 6, 0)
	Blocks.part(m, "Morro", Vector3.new(60, 10, 60), c * CFrame.new(0, 5, 0), base, so())
	for i = 0, 3 do
		Blocks.wedge(
			m,
			"Encosta",
			Vector3.new(60, 10, 14),
			c * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 5, -37),
			base,
			de()
		)
	end
	local yaw2 = rng:NextNumber(0.2, 0.6)
	Blocks.part(
		m,
		"Topo",
		Vector3.new(38, 10, 38),
		c * CFrame.new(jitter(rng, 6), 14, jitter(rng, 6)) * CFrame.Angles(0, yaw2, 0),
		base,
		de()
	)
	Blocks.part(
		m,
		"Pico",
		Vector3.new(20, 8, 20),
		c * CFrame.new(jitter(rng, 8), 22, jitter(rng, 8)) * CFrame.Angles(0, yaw2 + 0.5, 0),
		top,
		de()
	)
end

builders.canteiro = function(m, cf, rng)
	Blocks.part(
		m,
		"Canteiro",
		Vector3.new(6, 1.2, 2.5),
		cf * CFrame.new(0, 0.6, 0),
		C.Madeira,
		so(M.Wood)
	)
	Blocks.part(m, "Terra", Vector3.new(5.6, 0.1, 2.1), cf * CFrame.new(0, 1.22, 0), C.Terra, de())
	for i = -1, 1 do
		Blocks.part(
			m,
			"Flor",
			Vector3.new(0.9, 0.9, 0.9),
			cf
				* CFrame.new(i * 1.8, 1.7, jitter(rng, 0.3))
				* CFrame.Angles(0, rng:NextNumber() * 6, 0),
			pick(rng, { P.VermelhoPerigo, P.AmareloCuidado, P.RoxoEspecial, P.BrancoGelo }),
			de()
		)
	end
end

builders.lixeira = function(m, cf)
	Blocks.cyl(m, "Lixeira", 2.6, 1.6, cf * CFrame.new(0, 1.3, 0), P.VerdeEscuro, so())
	Blocks.cyl(m, "Tampa", 0.25, 1.8, cf * CFrame.new(0, 2.7, 0), P.AzulNoite, de())
end

builders.barreira = function(m, cf, _rng, o)
	for _, x in { -3.4, 3.4 } do
		Blocks.part(
			m,
			"Pe",
			Vector3.new(0.3, 2.2, 1.2),
			cf * CFrame.new(x, 1.1, 0),
			P.BrancoGelo,
			so()
		)
	end
	local board = Blocks.part(
		m,
		"Barreira",
		Vector3.new(8, 1, 0.3),
		cf * CFrame.new(0, 1.7, 0),
		P.VermelhoPerigo,
		so()
	)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Blocks.surfaceText(board, face, o.text or "EM OBRAS", P.BrancoGelo, 30)
	end
end

builders.engrenagem = function(m, cf, rng, o)
	local c = cf
		* CFrame.new(0, 2.3, 0)
		* CFrame.Angles(rad(jitter(rng, 15)), rng:NextNumber() * 6, 0)
	gear(m, c, 4, 8, o.color or P.AmareloCuidado)
end

-- Monumento da praça: motor V8 dourado gigante num pedestal com engrenagens.
builders.monumento = function(m, cf)
	-- pedestal octogonal (2 quadrados, um girado 45°)
	for _, a in { 0, 45 } do
		local r = cf * CFrame.Angles(0, rad(a), 0)
		Blocks.part(
			m,
			"Degrau",
			Vector3.new(16, 1, 16),
			r * CFrame.new(0, 0.5, 0),
			C.Concreto,
			so(M.Concrete)
		)
		Blocks.part(
			m,
			"Pedestal",
			Vector3.new(12, 4, 12),
			r * CFrame.new(0, 3, 0),
			P.AzulNoite,
			so()
		)
		Blocks.part(
			m,
			"Friso",
			Vector3.new(12.2, 0.4, 12.2),
			r * CFrame.new(0, 4.4, 0),
			C.Ouro,
			de(M.Metal)
		)
		Blocks.part(
			m,
			"Laje",
			Vector3.new(13, 0.6, 13),
			r * CFrame.new(0, 5.3, 0),
			C.Concreto,
			so(M.Concrete)
		)
	end
	local e = cf * CFrame.new(0, 5.6, 0)
	local motor = Blocks.part(
		m,
		"MotorDourado",
		Vector3.new(7, 4, 5),
		e * CFrame.new(0, 2.6, 0),
		C.Ouro,
		so(M.Metal)
	)
	Blocks.part(
		m,
		"Carter",
		Vector3.new(6, 1, 4),
		e * CFrame.new(0, 0.5, 0),
		C.OuroEscuro,
		de(M.Metal)
	)
	for _, s in { -1, 1 } do
		local head = e * CFrame.new(0, 5, 1.6 * s) * CFrame.Angles(rad(30 * s), 0, 0)
		Blocks.part(m, "Cabecote", Vector3.new(7, 1.4, 2.4), head, C.Ouro, de(M.Metal))
		Blocks.part(
			m,
			"Tampa",
			Vector3.new(6.4, 0.6, 1.8),
			head * CFrame.new(0, 0.95, 0),
			P.VermelhoPerigo,
			de(M.Metal)
		)
		for i = -1, 1 do
			Blocks.cylZ(
				m,
				"Escape",
				1.2,
				0.6,
				head * CFrame.new(i * 2, -0.2, 1.6 * s),
				C.Cromado,
				de(M.Metal)
			)
		end
	end
	Blocks.part(
		m,
		"Coletor",
		Vector3.new(5, 1, 1.6),
		e * CFrame.new(0, 5.6, 0),
		C.Cromado,
		de(M.Metal)
	)
	Blocks.cyl(m, "Filtro", 0.8, 3, e * CFrame.new(0, 6.5, 0), C.Cromado, de(M.Metal))
	Blocks.cylX(m, "Polia", 0.6, 2.8, e * CFrame.new(-3.8, 2.4, 0), P.AzulNoite, de(M.Metal))
	Blocks.cylX(m, "Polia2", 0.6, 1.5, e * CFrame.new(-3.8, 4.4, 0.6), P.AzulNoite, de(M.Metal))
	-- engrenagens dos lados
	gear(m, e * CFrame.new(-1.5, 4.2, -5.1), 6, 10, C.OuroEscuro)
	gear(m, e * CFrame.new(2.6, 2.8, 5.1), 4.4, 8, C.OuroEscuro)
	local bb = Blocks.billboard(motor, "FERRO-VELHO TYCOON", P.AmareloCuidado, 7, 220)
	bb.Size = UDim2.fromOffset(300, 60)
end

-- Nome do modelo importado quando foge da convenção "Prop_<kind>"
local ASSET: { [string]: string } = {
	cachorro = "Prop_cachorro_ferrugem",
	poste_luz = "Prop_poste",
}

-- Sucatas importadas usadas como entulho decorativo ("sucata_<id>" → Assets "Sucata_<id>").
-- Sem o modelo importado, cai num prop parecido feito em blocos.
local SUCATAS: { [string]: { fallback: string, size: Vector3 } } = {
	fusca_batido = { fallback = "carro_amassado", size = Vector3.new(6, 5, 11) },
	kombi_pifada = { fallback = "carro_amassado", size = Vector3.new(6, 7, 12) },
	trator_encostado = { fallback = "monte_sucata", size = Vector3.new(8, 8, 10) },
	caminhao_bau = { fallback = "conteiner", size = Vector3.new(8, 10, 20) },
	geladeira_velha = { fallback = "eletro", size = Vector3.new(3, 5, 3) },
	moto_velha = { fallback = "pneu", size = Vector3.new(2.4, 3.6, 5.5) },
	carrinho_mercado = { fallback = "caixote", size = Vector3.new(2.6, 3.4, 4) },
	bicicleta_enferrujada = { fallback = "pneu", size = Vector3.new(1.6, 3.2, 5.5) },
	pc_velho = { fallback = "caixote", size = Vector3.new(2.2, 2.6, 2.2) },
	helicoptero_parque = { fallback = "monte_sucata", size = Vector3.new(10, 9, 22) },
	foguete_sucata = { fallback = "monte_sucata", size = Vector3.new(5, 16, 5) },
}
for id, info in SUCATAS do
	local kind = "sucata_" .. id
	builders[kind] = builders[info.fallback]
	SIZES[kind] = info.size
	ASSET[kind] = "Sucata_" .. id
end

-- ===== API =====

function Props.has(kind: string): boolean
	return builders[kind] ~= nil
end

function Props.size(kind: string): Vector3
	return SIZES[kind] or Vector3.new(4, 4, 4)
end

-- Monta o prop `kind` com a base no chão de `cf`. Devolve o Model (ou nil se não existir).
function Props.place(kind: string, parent: Instance, cf: CFrame, opts: PlaceOpts?): Model?
	local o: PlaceOpts = opts or {}
	local b = builders[kind]
	if not b then
		warn(`[Props] prop desconhecido: {kind}`)
		return nil
	end
	local rng = o.rng or Random.new()
	local m = Blocks.group(parent, o.name or kind, cf)
	local imported = Assets.get(ASSET[kind] or ("Prop_" .. kind))
	if imported then
		local box = Props.size(kind) * (o.scale or 1)
		Assets.fit(imported, cf * CFrame.new(0, box.Y / 2, 0), box)
		imported.Parent = m
	else
		b(m, cf, rng, o)
		if o.scale and o.scale ~= 1 and o.scale > 0 then
			m.WorldPivot = cf -- garante que escala a partir do pé do prop
			m:ScaleTo(o.scale)
		end
	end
	local solid = o.solid == true
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanTouch = false
			d.CanQuery = false
			if not solid then
				d.CanCollide = false
			end
			if imported then
				local s = d.Size
				d.CastShadow = s.X >= 4 or s.Y >= 4 or s.Z >= 4
			end
		end
	end
	return m
end

return Props
