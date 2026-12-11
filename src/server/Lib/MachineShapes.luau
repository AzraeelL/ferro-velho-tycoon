--!strict
-- Silhueta de cada máquina (chassi em blocos) + onde cada slot ("i_n" de Items.slotKeys) encaixa.
-- Espaço local: origem no centro do piso do elevador (y = 0 é o chão), frente da máquina = -Z.
-- O elevador tem área útil de ~12 x 14 studs e a travessa fica ~8,3 studs acima do piso.
--
-- Atributos que o cliente (MachineShow) usa pra animar:
--   Spin=true       gira no eixo X local da peça (rodas, ventoinhas). SpinRate = multiplicador
--   Vibrate=true    treme quando o motor liga
--   Arm="L"|"R"     braço do robô (gira no Pivot, Vector3 no espaço da peça)
--   Head=true       cabeça do robô (gira no Pivot)
--   Led=true        luz que pisca em arco-íris (PC, robô)
--   Lamp=true       farol/lanterna: acende quando liga
--   Eye=true        olho do robô (pisca)
--   Screen=true     tela do monitor (acende)
--   Exhaust=true    escapamento (sai fumaça na ponta)
--   Flame=true      bocal do foguete (chama)
-- Partes filhas (Parent = outra parte) andam junto com a mãe nas animações.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cores = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cores"))

local P = Cores.Paleta
local M = Enum.Material

export type Prim = "Block" | "Cylinder" | "Ball" | "Wedge"

export type Piece = {
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Prim?,
	transparency: number?,
	attrs: { [string]: any }?,
	parent: string?, -- nome de outra peça do chassi (anda junto com ela)
}

export type SlotPlace = {
	size: Vector3,
	cf: CFrame,
	shape: Prim?,
	attrs: { [string]: any }?,
	parent: string?, -- nome de uma peça do chassi
	-- enfeites que só aparecem com a peça instalada; cf relativo a CFrame.new(posição do slot)
	deco: { Piece }?,
}

export type Shape = {
	anim: string, -- "car" | "monster" | "moto" | "pc" | "robot" | "rocket"
	chassis: { Piece },
	slots: { [string]: SlotPlace },
	labelHeight: number,
	box: { cf: CFrame, size: Vector3 }, -- caixa do chassi (pra modelo importado Maquina_<id>)
}

-- ===== helpers de autoria =====

local function rot(x: number?, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * rot(rx, ry, rz)
end

-- CFrame de um cilindro (eixo X) indo de a até b; devolve também o comprimento
local function along(a: Vector3, b: Vector3): (CFrame, number)
	local dir = b - a
	local len = dir.Magnitude
	local mid = (a + b) / 2
	local up = if math.abs(dir.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(mid, b, up) * CFrame.Angles(0, math.pi / 2, 0), len
end

type Opts = {
	mat: Enum.Material?,
	tr: number?,
	attrs: { [string]: any }?,
	parent: string?,
}

local function box(name: string, size: Vector3, cf: CFrame, color: Color3, o: Opts?): Piece
	local opts: Opts = o or {}
	return {
		name = name,
		size = size,
		cf = cf,
		color = color,
		material = opts.mat,
		shape = "Block",
		transparency = opts.tr,
		attrs = opts.attrs,
		parent = opts.parent,
	}
end

local function wedge(name: string, size: Vector3, cf: CFrame, color: Color3, o: Opts?): Piece
	local p = box(name, size, cf, color, o)
	p.shape = "Wedge"
	return p
end

-- cilindro de eixo X: comprimento len, diâmetro d
local function cyl(name: string, len: number, d: number, cf: CFrame, color: Color3, o: Opts?): Piece
	local p = box(name, Vector3.new(len, d, d), cf, color, o)
	p.shape = "Cylinder"
	return p
end

-- cilindro em pé (eixo Y)
local function cylY(
	name: string,
	len: number,
	d: number,
	pos: Vector3,
	color: Color3,
	o: Opts?
): Piece
	return cyl(name, len, d, CFrame.new(pos) * rot(0, 0, 90), color, o)
end

-- cilindro deitado na direção Z
local function cylZ(
	name: string,
	len: number,
	d: number,
	pos: Vector3,
	color: Color3,
	o: Opts?
): Piece
	return cyl(name, len, d, CFrame.new(pos) * rot(0, 90, 0), color, o)
end

local function tube(name: string, a: Vector3, b: Vector3, d: number, color: Color3, o: Opts?): Piece
	local cf, len = along(a, b)
	return cyl(name, len, d, cf, color, o)
end

local function ball(name: string, d: number, pos: Vector3, color: Color3, o: Opts?): Piece
	local p = box(name, Vector3.new(d, d, d), CFrame.new(pos), color, o)
	p.shape = "Ball"
	return p
end

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- slots
local function slotBox(size: Vector3, cf: CFrame, extra: { [string]: any }?): SlotPlace
	local s: SlotPlace = { size = size, cf = cf, shape = "Block" }
	if extra then
		for k, val in extra do
			(s :: any)[k] = val
		end
	end
	return s
end

local function slotWheel(
	d: number,
	width: number,
	pos: Vector3,
	extra: { [string]: any }?
): SlotPlace
	local s: SlotPlace = {
		size = v(width, d, d),
		cf = CFrame.new(pos),
		shape = "Cylinder",
		attrs = { Spin = true },
		deco = {
			-- raio/calota: deixa ver a roda girando
			box("Raio", v(width + 0.06, d * 0.78, d * 0.16), CFrame.new(), P.AmareloCuidado),
			cyl("Calota", width + 0.04, d * 0.4, CFrame.new(), P.BrancoGelo, { mat = M.Metal }),
		},
	}
	if extra then
		for k, val in extra do
			(s :: any)[k] = val
		end
	end
	return s
end

local function slotCyl(len: number, d: number, cf: CFrame, extra: { [string]: any }?): SlotPlace
	local s = slotBox(v(len, d, d), cf, extra)
	s.shape = "Cylinder"
	return s
end

-- enfeites de motor (tampa + cilindros), pra não ser só um cubo
local function motorDeco(w: number, h: number): { Piece }
	return {
		box("Tampa", v(w * 0.7, 0.25, 0.6), CFrame.new(0, h / 2 + 0.12, 0), P.VermelhoPerigo),
		cylY(
			"Filtro",
			0.35,
			math.min(w, 1.2) * 0.7,
			v(0, h / 2 + 0.4, 0),
			P.CinzaAco,
			{ mat = M.Metal }
		),
	}
end

local function seatDeco(w: number, backZ: number): { Piece }
	return {
		box(
			"Encosto",
			v(w, 1.5, 0.35),
			at(0, 0.95, backZ, if backZ > 0 then 8 else -8),
			P.AzulNoite
		),
	}
end

local function bounds(
	pieces: { Piece },
	slots: { [string]: SlotPlace }
): { cf: CFrame, size: Vector3 }
	local lo = v(math.huge, math.huge, math.huge)
	local hi = -lo
	local function add(cf: CFrame, size: Vector3)
		local half = size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local p = cf * v(half.X * sx, half.Y * sy, half.Z * sz)
					lo = lo:Min(p)
					hi = hi:Max(p)
				end
			end
		end
	end
	for _, p in pieces do
		if not p.parent then
			add(p.cf, p.size)
		end
	end
	for _, s in slots do
		add(s.cf, s.size)
	end
	lo = v(lo.X, 0, lo.Z)
	return { cf = CFrame.new((lo + hi) / 2), size = hi - lo }
end

-- ===== máquinas =====

local Madeira = Color3.fromRGB(176, 122, 74)
local Preto = Color3.fromRGB(35, 38, 46)
local Cromo = Color3.fromRGB(200, 208, 218)
local Vidro = Color3.fromRGB(150, 210, 255)
local AzulFusca = Color3.fromRGB(110, 190, 230)

local defs: { [string]: () -> Shape } = {}

defs.carrinho_rolima = function()
	local chassis = {
		box("Tabua", v(3.2, 0.35, 8), CFrame.new(0, 1.35, 0), Madeira, { mat = M.WoodPlanks }),
		tube(
			"EixoFrente",
			v(-2.6, 0.9, -3.1),
			v(2.6, 0.9, -3.1),
			0.35,
			P.CinzaAco,
			{ mat = M.Metal }
		),
		tube("EixoTras", v(-2.6, 0.9, 3.1), v(2.6, 0.9, 3.1), 0.35, P.CinzaAco, { mat = M.Metal }),
		box("Calco1", v(0.5, 0.3, 0.5), CFrame.new(-1.1, 1.05, -3.1), Madeira),
		box("Calco2", v(0.5, 0.3, 0.5), CFrame.new(1.1, 1.05, -3.1), Madeira),
		box("Calco3", v(0.5, 0.3, 0.5), CFrame.new(-1.1, 1.05, 3.1), Madeira),
		box("Calco4", v(0.5, 0.3, 0.5), CFrame.new(1.1, 1.05, 3.1), Madeira),
		tube(
			"Guidao",
			v(-1.7, 1.75, -3.55),
			v(1.7, 1.75, -3.55),
			0.3,
			Madeira,
			{ mat = M.WoodPlanks }
		),
		tube("CordaE", v(-1.6, 1.75, -3.55), v(-0.6, 2.6, -1.4), 0.12, P.AmareloCuidado),
		tube("CordaD", v(1.6, 1.75, -3.55), v(0.6, 2.6, -1.4), 0.12, P.AmareloCuidado),
		box("Placa", v(1.6, 0.9, 0.15), CFrame.new(0, 1.9, -4.05), P.BrancoGelo),
		tube("Freio", v(1.6, 1.4, 1.2), v(2.0, 2.7, 0.8), 0.22, P.VermelhoPerigo),
	}
	local slots: { [string]: SlotPlace } = {
		["1_1"] = slotWheel(1.7, 0.6, v(-2.3, 0.85, -3.1)),
		["1_2"] = slotWheel(1.7, 0.6, v(2.3, 0.85, -3.1)),
		["1_3"] = slotWheel(1.7, 0.6, v(-2.3, 0.85, 3.1)),
		["1_4"] = slotWheel(1.7, 0.6, v(2.3, 0.85, 3.1)),
		-- carcaça: o bico/caixote na frente
		["2_1"] = { size = v(3.0, 1.2, 2.8), cf = CFrame.new(0, 2.1, -1.9), shape = "Wedge" },
		["3_1"] = slotBox(
			v(2.4, 0.5, 2.0),
			CFrame.new(0, 1.8, 1.7),
			{ deco = seatDeco(2.4, 0.85) }
		),
	}
	return {
		anim = "car",
		chassis = chassis,
		slots = slots,
		labelHeight = 6,
		box = bounds(chassis, slots),
	}
end

defs.kart = function()
	local tubo = P.AmareloCuidado
	local chassis = {
		tube("TrilhoE", v(-1.6, 0.8, -3.7), v(-1.6, 0.8, 3.5), 0.35, Preto, { mat = M.Metal }),
		tube("TrilhoD", v(1.6, 0.8, -3.7), v(1.6, 0.8, 3.5), 0.35, Preto, { mat = M.Metal }),
		tube("Travessa1", v(-1.6, 0.8, -3.6), v(1.6, 0.8, -3.6), 0.3, Preto, { mat = M.Metal }),
		tube("Travessa2", v(-1.6, 0.8, -0.9), v(1.6, 0.8, -0.9), 0.3, Preto, { mat = M.Metal }),
		tube("Travessa3", v(-1.6, 0.8, 1.7), v(1.6, 0.8, 1.7), 0.3, Preto, { mat = M.Metal }),
		tube("Travessa4", v(-1.6, 0.8, 3.4), v(1.6, 0.8, 3.4), 0.3, Preto, { mat = M.Metal }),
		box(
			"Assoalho",
			v(3.0, 0.15, 4.6),
			CFrame.new(0, 0.72, -0.9),
			P.AzulNoite,
			{ mat = M.DiamondPlate }
		),
		tube(
			"EixoFrente",
			v(-2.5, 0.85, -2.8),
			v(2.5, 0.85, -2.8),
			0.28,
			P.CinzaAco,
			{ mat = M.Metal }
		),
		tube("EixoTras", v(-2.6, 1.0, 2.8), v(2.6, 1.0, 2.8), 0.32, P.CinzaAco, { mat = M.Metal }),
		-- santantônio
		tube("SantoE", v(-1.1, 0.8, 1.7), v(-1.1, 3.5, 2.1), 0.3, tubo, { mat = M.Metal }),
		tube("SantoD", v(1.1, 0.8, 1.7), v(1.1, 3.5, 2.1), 0.3, tubo, { mat = M.Metal }),
		tube("SantoTopo", v(-1.1, 3.5, 2.1), v(1.1, 3.5, 2.1), 0.3, tubo, { mat = M.Metal }),
		tube("Coluna", v(0, 0.9, -2.6), v(0, 2.0, -1.4), 0.22, P.CinzaAco, { mat = M.Metal }),
		tube("Volante", v(0, 1.96, -1.45), v(0, 2.1, -1.3), 1.2, Preto),
		tube("ParaChoque", v(-1.9, 0.7, -4.1), v(1.9, 0.7, -4.1), 0.4, tubo),
		box("Numero", v(1.2, 0.8, 0.1), at(0, 1.2, -4.2, -15), P.BrancoGelo),
	}
	local slots: { [string]: SlotPlace } = {
		["1_1"] = slotBox(v(1.5, 1.3, 1.3), CFrame.new(0.9, 1.65, 2.9), {
			attrs = { Vibrate = true },
			deco = motorDeco(1.5, 1.3),
		}),
		["2_1"] = slotWheel(1.7, 1.0, v(-2.45, 0.85, -2.8)),
		["2_2"] = slotWheel(1.7, 1.0, v(2.45, 0.85, -2.8)),
		["2_3"] = slotWheel(2.0, 1.3, v(-2.6, 1.0, 2.8)),
		["2_4"] = slotWheel(2.0, 1.3, v(2.6, 1.0, 2.8)),
		["3_1"] = slotBox(
			v(1.8, 0.5, 1.6),
			CFrame.new(0, 1.1, 0.6),
			{ deco = seatDeco(1.8, 0.75) }
		),
		-- carcaça: bico/carenagem dianteira
		["4_1"] = { size = v(3.4, 0.9, 2.2), cf = CFrame.new(0, 1.25, -3.0), shape = "Wedge" },
		["5_1"] = slotCyl(1.8, 0.45, CFrame.new(-0.9, 1.6, 3.5) * rot(0, 90, 0), {
			attrs = { Exhaust = true },
		}),
	}
	return {
		anim = "car",
		chassis = chassis,
		slots = slots,
		labelHeight = 6,
		box = bounds(chassis, slots),
	}
end

defs.moto_custom = function()
	local quadro = P.VermelhoPerigo
	local chassis = {
		tube("QuadroTopo", v(0, 3.7, -2.2), v(0, 2.95, 1.6), 0.35, quadro, { mat = M.Metal }),
		tube("QuadroDiagonal", v(0, 3.6, -2.2), v(0, 1.2, 0.2), 0.42, quadro, { mat = M.Metal }),
		tube("QuadroBaixo", v(0, 1.2, 0.2), v(0, 1.4, 1.4), 0.35, quadro, { mat = M.Metal }),
		tube("BalancaE", v(-0.45, 1.4, 1.2), v(-0.45, 1.4, 3.1), 0.25, Cromo, { mat = M.Metal }),
		tube("BalancaD", v(0.45, 1.4, 1.2), v(0.45, 1.4, 3.1), 0.25, Cromo, { mat = M.Metal }),
		tube("GarfoE", v(-0.45, 4.0, -2.3), v(-0.45, 1.4, -3.3), 0.25, Cromo, { mat = M.Metal }),
		tube("GarfoD", v(0.45, 4.0, -2.3), v(0.45, 1.4, -3.3), 0.25, Cromo, { mat = M.Metal }),
		box("Mesa", v(1.2, 0.3, 0.5), CFrame.new(0, 4.0, -2.3), Cromo, { mat = M.Metal }),
		box("Tanque", v(1.3, 1.0, 2.0), at(0, 3.65, -0.9, -8), quadro, { mat = M.SmoothPlastic }),
		box("FaixaTanque", v(1.34, 0.2, 2.02), at(0, 3.75, -0.9, -8), P.AmareloCuidado),
		tube("Pedais", v(-0.9, 1.3, 0.6), v(0.9, 1.3, 0.6), 0.2, Preto),
		box("Paralama", v(0.9, 0.2, 1.6), at(0, 2.95, 2.7, -12), Preto),
		ball("Farol", 0.7, v(0, 3.5, -2.75), P.BrancoGelo, { attrs = { Lamp = true } }),
		box("Lanterna", v(0.5, 0.3, 0.15), CFrame.new(0, 2.95, 3.55), P.VermelhoPerigo, {
			attrs = { Lamp = true },
		}),
	}
	local slots: { [string]: SlotPlace } = {
		["1_1"] = slotBox(v(1.2, 1.4, 1.5), CFrame.new(0, 2.0, -0.55), {
			attrs = { Vibrate = true },
			deco = {
				tube("CilindroA", v(0, 0.4, -0.3), v(0, 1.2, -0.8), 0.55, Cromo, { mat = M.Metal }),
				tube("CilindroB", v(0, 0.4, 0.3), v(0, 1.2, 0.8), 0.55, Cromo, { mat = M.Metal }),
			},
		}),
		["2_1"] = slotWheel(2.8, 0.7, v(0, 1.4, -3.3)),
		["2_2"] = slotWheel(2.8, 0.8, v(0, 1.4, 3.1)),
		["3_1"] = slotBox(v(0.9, 0.8, 0.9), CFrame.new(0, 2.3, 0.95)),
		["4_1"] = slotBox(v(1.1, 0.45, 2.2), at(0, 3.1, 1.3, 5)),
		-- carcaça: carenagem do farol + parabrisa
		["5_1"] = slotBox(v(1.6, 1.0, 0.5), at(0, 4.3, -2.65, 20), {
			deco = {
				box(
					"Parabrisa",
					v(1.3, 0.8, 0.1),
					at(0, 0.75, 0.3, 15),
					Vidro,
					{ mat = M.Glass, tr = 0.35 }
				),
			},
		}),
		["6_1"] = slotCyl(3.0, 0.45, CFrame.new(0.75, 1.6, 2.0) * rot(0, 90, 0), {
			attrs = { Exhaust = true },
		}),
		-- guidão
		["7_1"] = slotCyl(2.6, 0.25, CFrame.new(0, 4.3, -2.3), {
			deco = {
				cyl("ManoplaE", 0.5, 0.38, CFrame.new(-1.15, 0, 0), Preto),
				cyl("ManoplaD", 0.5, 0.38, CFrame.new(1.15, 0, 0), Preto),
			},
		}),
	}
	return {
		anim = "moto",
		chassis = chassis,
		slots = slots,
		labelHeight = 6.5,
		box = bounds(chassis, slots),
	}
end

defs.fusca_restaurado = function()
	local chassis = {
		box("Assoalho", v(4.4, 0.4, 9.2), CFrame.new(0, 1.0, 0), Preto),
		box("Saia", v(4.3, 1.2, 8.3), CFrame.new(0, 1.8, -0.55), AzulFusca),
		wedge("Capo", v(4.3, 1.0, 2.6), CFrame.new(0, 2.9, -3.4), AzulFusca),
		cyl("ParalamaFE", 1.0, 2.8, CFrame.new(-2.3, 1.9, -3.0), AzulFusca),
		cyl("ParalamaFD", 1.0, 2.8, CFrame.new(2.3, 1.9, -3.0), AzulFusca),
		cyl("ParalamaTE", 1.0, 2.8, CFrame.new(-2.3, 1.9, 3.0), AzulFusca),
		cyl("ParalamaTD", 1.0, 2.8, CFrame.new(2.3, 1.9, 3.0), AzulFusca),
		tube("ParaChoqueF", v(-2.4, 1.3, -4.8), v(2.4, 1.3, -4.8), 0.35, Cromo, { mat = M.Metal }),
		tube("ParaChoqueT", v(-2.4, 1.3, 4.8), v(2.4, 1.3, 4.8), 0.35, Cromo, { mat = M.Metal }),
		ball("FarolE", 0.8, v(-2.0, 2.8, -3.95), P.BrancoGelo, { attrs = { Lamp = true } }),
		ball("FarolD", 0.8, v(2.0, 2.8, -3.95), P.BrancoGelo, { attrs = { Lamp = true } }),
		box("LanternaE", v(0.45, 0.5, 0.2), CFrame.new(-2.0, 2.4, 4.5), P.VermelhoPerigo, {
			attrs = { Lamp = true },
		}),
		box("LanternaD", v(0.45, 0.5, 0.2), CFrame.new(2.0, 2.4, 4.5), P.VermelhoPerigo, {
			attrs = { Lamp = true },
		}),
		box("Grade", v(2.4, 0.15, 0.9), CFrame.new(0, 2.45, 4.25), Preto),
	}
	local slots: { [string]: SlotPlace } = {
		-- motor traseiro, à mostra (fusca envenenado)
		["1_1"] = slotBox(v(1.9, 1.3, 1.2), CFrame.new(0, 1.85, 4.05), {
			attrs = { Vibrate = true },
			deco = motorDeco(1.9, 1.3),
		}),
		["2_1"] = slotWheel(2.2, 0.9, v(-2.45, 1.1, -3.0)),
		["2_2"] = slotWheel(2.2, 0.9, v(2.45, 1.1, -3.0)),
		["2_3"] = slotWheel(2.2, 0.9, v(-2.45, 1.1, 3.0)),
		["2_4"] = slotWheel(2.2, 0.9, v(2.45, 1.1, 3.0)),
		["3_1"] = slotBox(v(0.7, 0.8, 0.9), CFrame.new(1.35, 1.6, 4.05)),
		-- carcaça: o "casco" arredondado do fusca, com vidros
		["4_1"] = slotCyl(4.2, 5.2, CFrame.new(0, 2.9, 0.3), {
			deco = {
				box(
					"Parabrisa",
					v(3.4, 1.3, 0.1),
					at(0, 1.66, -1.98, 40),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box(
					"VidroTras",
					v(2.8, 0.9, 0.1),
					at(0, 1.66, 1.98, -40),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box(
					"JanelaE",
					v(0.1, 1.1, 2.6),
					CFrame.new(-2.12, 1.0, 0),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box(
					"JanelaD",
					v(0.1, 1.1, 2.6),
					CFrame.new(2.12, 1.0, 0),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
			},
		}),
		["5_1"] = slotBox(
			v(1.5, 0.5, 1.4),
			CFrame.new(-1.0, 2.65, -0.4),
			{ deco = seatDeco(1.5, 0.6) }
		),
		["5_2"] = slotBox(
			v(1.5, 0.5, 1.4),
			CFrame.new(1.0, 2.65, -0.4),
			{ deco = seatDeco(1.5, 0.6) }
		),
		["6_1"] = slotCyl(0.2, 1.1, CFrame.new(-1.0, 3.6, -1.6) * rot(0, 90, 0) * rot(0, 0, 25)),
		["7_1"] = slotCyl(1.6, 0.4, CFrame.new(0.8, 0.9, 4.8) * rot(0, 90, 0), {
			attrs = { Exhaust = true },
		}),
		-- fiação no cofre do motor
		["8_1"] = slotBox(v(0.7, 0.3, 0.9), CFrame.new(-1.35, 1.4, 4.05), {
			deco = {
				tube("Fio1", v(0, 0.1, 0), v(1.0, 0.7, -0.2), 0.12, P.VermelhoPerigo),
				tube("Fio2", v(0, 0.1, 0.2), v(1.0, 0.6, 0.3), 0.12, P.AmareloCuidado),
			},
		}),
	}
	return {
		anim = "car",
		chassis = chassis,
		slots = slots,
		labelHeight = 7,
		box = bounds(chassis, slots),
	}
end

defs.caminhonete_monstro = function()
	local verde = P.VerdeGrana
	local chassis = {
		box("LongarinaE", v(0.5, 0.6, 9), CFrame.new(-1.4, 2.6, 0), Preto, { mat = M.Metal }),
		box("LongarinaD", v(0.5, 0.6, 9), CFrame.new(1.4, 2.6, 0), Preto, { mat = M.Metal }),
		tube(
			"EixoFrente",
			v(-3.6, 1.9, -3.5),
			v(3.6, 1.9, -3.5),
			0.5,
			P.CinzaAco,
			{ mat = M.Metal }
		),
		tube("EixoTras", v(-3.6, 1.9, 3.5), v(3.6, 1.9, 3.5), 0.5, P.CinzaAco, { mat = M.Metal }),
		tube("Mola1", v(-2.2, 1.9, -3.5), v(-1.4, 3.3, -3.0), 0.35, P.AmareloCuidado),
		tube("Mola2", v(2.2, 1.9, -3.5), v(1.4, 3.3, -3.0), 0.35, P.AmareloCuidado),
		tube("Mola3", v(-2.2, 1.9, 3.5), v(-1.4, 3.3, 3.0), 0.35, P.AmareloCuidado),
		tube("Mola4", v(2.2, 1.9, 3.5), v(1.4, 3.3, 3.0), 0.35, P.AmareloCuidado),
		box("Capo", v(4.2, 0.8, 2.6), CFrame.new(0, 3.3, -3.5), verde),
		box("ParaChoque", v(4.6, 0.6, 0.5), CFrame.new(0, 2.8, -4.95), Preto),
		box(
			"FarolE",
			v(0.8, 0.5, 0.15),
			CFrame.new(-1.5, 3.3, -4.85),
			P.BrancoGelo,
			{ attrs = { Lamp = true } }
		),
		box(
			"FarolD",
			v(0.8, 0.5, 0.15),
			CFrame.new(1.5, 3.3, -4.85),
			P.BrancoGelo,
			{ attrs = { Lamp = true } }
		),
		-- caçamba alta
		box("CacambaPiso", v(4.6, 0.4, 3.8), CFrame.new(0, 3.1, 2.7), verde),
		box("CacambaE", v(0.3, 1.4, 3.8), CFrame.new(-2.15, 4.0, 2.7), verde),
		box("CacambaD", v(0.3, 1.4, 3.8), CFrame.new(2.15, 4.0, 2.7), verde),
		box("CacambaTampa", v(4.6, 1.4, 0.3), CFrame.new(0, 4.0, 4.55), verde),
		box("CacambaFrente", v(4.6, 1.4, 0.3), CFrame.new(0, 4.0, 0.85), verde),
		box(
			"LanternaE",
			v(0.5, 0.4, 0.1),
			CFrame.new(-1.6, 4.2, 4.72),
			P.VermelhoPerigo,
			{ attrs = { Lamp = true } }
		),
		box(
			"LanternaD",
			v(0.5, 0.4, 0.1),
			CFrame.new(1.6, 4.2, 4.72),
			P.VermelhoPerigo,
			{ attrs = { Lamp = true } }
		),
	}
	local slots: { [string]: SlotPlace } = {
		-- motor saindo do capô
		["1_1"] = slotBox(v(2.0, 1.2, 1.8), CFrame.new(0, 4.3, -3.5), {
			attrs = { Vibrate = true },
			deco = motorDeco(2.0, 1.2),
		}),
		["2_1"] = slotWheel(3.8, 1.6, v(-3.6, 1.9, -3.5)),
		["2_2"] = slotWheel(3.8, 1.6, v(3.6, 1.9, -3.5)),
		["2_3"] = slotWheel(3.8, 1.6, v(-3.6, 1.9, 3.5)),
		["2_4"] = slotWheel(3.8, 1.6, v(3.6, 1.9, 3.5)),
		["3_1"] = slotBox(v(1.0, 0.9, 1.2), CFrame.new(1.2, 3.75, 2.4)),
		-- carcaça: a cabine
		["4_1"] = slotBox(v(4.4, 2.3, 3.0), CFrame.new(0, 4.25, -0.8), {
			deco = {
				box(
					"Parabrisa",
					v(3.8, 1.2, 0.1),
					CFrame.new(0, 0.45, -1.52),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box(
					"JanelaE",
					v(0.1, 1.0, 2.0),
					CFrame.new(-2.22, 0.45, 0),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box(
					"JanelaD",
					v(0.1, 1.0, 2.0),
					CFrame.new(2.22, 0.45, 0),
					Vidro,
					{ mat = M.Glass, tr = 0.3 }
				),
				box("Giroflex", v(3.2, 0.3, 0.4), CFrame.new(0, 1.3, -0.9), P.AmareloCuidado, {
					mat = M.Neon,
					attrs = { Lamp = true },
				}),
			},
		}),
		["5_1"] = slotBox(
			v(1.6, 0.5, 1.2),
			CFrame.new(-0.9, 3.4, -0.4),
			{ deco = seatDeco(1.6, 0.5) }
		),
		-- escapamento em pé atrás da cabine
		["6_1"] = slotCyl(
			2.8,
			0.45,
			CFrame.new(1.9, 5.3, 0.9) * rot(0, 0, 90),
			{ attrs = { Exhaust = true } }
		),
		-- turbina (blower) em cima do motor
		["7_1"] = slotCyl(0.8, 1.4, CFrame.new(0, 5.3, -3.5) * rot(0, 0, 90), {
			attrs = { Spin = true, SpinRate = 3 },
			deco = { box("Pa", v(1.2, 0.1, 0.25), CFrame.new(0, 0.42, 0), P.AmareloCuidado) },
		}),
		["8_1"] = slotCyl(0.2, 1.1, CFrame.new(-0.9, 4.6, -1.7) * rot(0, 90, 0) * rot(0, 0, 25)),
	}
	return {
		anim = "monster",
		chassis = chassis,
		slots = slots,
		labelHeight = 8,
		box = bounds(chassis, slots),
	}
end

defs.pc_gamer_sucata = function()
	local mesa = P.AzulNoite
	local cx, cy, cz = 3.6, 2.7, 0.6 -- centro do gabinete
	local chassis = {
		box("Tampo", v(7, 0.4, 3.2), CFrame.new(-1.8, 3.0, 1.2), mesa),
		box("Perna1", v(0.4, 2.8, 0.4), CFrame.new(-5.0, 1.4, -0.1), mesa),
		box("Perna2", v(0.4, 2.8, 0.4), CFrame.new(-5.0, 1.4, 2.5), mesa),
		box("Perna3", v(0.4, 2.8, 0.4), CFrame.new(1.4, 1.4, -0.1), mesa),
		box("Perna4", v(0.4, 2.8, 0.4), CFrame.new(1.4, 1.4, 2.5), mesa),
		box("LedMesa", v(6.6, 0.1, 0.1), CFrame.new(-1.8, 2.75, -0.38), P.RoxoEspecial, {
			mat = M.Neon,
			attrs = { Led = true },
		}),
		box("BaseMonitor", v(1.2, 0.2, 0.8), CFrame.new(-1.8, 3.3, 2.1), Preto),
		box("Haste", v(0.3, 1.2, 0.3), CFrame.new(-1.8, 3.9, 2.25), Preto),
		box("Moldura", v(4.6, 2.8, 0.2), CFrame.new(-1.8, 5.5, 2.25), Preto),
		box("Tela", v(4.3, 2.5, 0.1), CFrame.new(-1.8, 5.5, 2.12), Color3.fromRGB(15, 20, 35), {
			attrs = { Screen = true },
		}),
		box("Teclado", v(2.8, 0.2, 0.9), CFrame.new(-2.2, 3.3, 0.4), Preto),
		box("TeclasLed", v(2.6, 0.06, 0.7), CFrame.new(-2.2, 3.42, 0.4), P.AzulMacacao, {
			mat = M.Neon,
			attrs = { Led = true },
		}),
		box("Mouse", v(0.4, 0.2, 0.6), CFrame.new(-0.4, 3.3, 0.5), Preto),
		-- gabinete com janela de vidro (frente -Z)
		box("GabBase", v(2.6, 0.3, 4.4), CFrame.new(cx, 0.25, cz), Preto),
		box("GabTopo", v(2.6, 0.3, 4.4), CFrame.new(cx, 5.15, cz), Preto),
		box("Pilar1", v(0.25, 4.6, 0.25), CFrame.new(cx - 1.18, cy, cz - 2.08), Preto),
		box("Pilar2", v(0.25, 4.6, 0.25), CFrame.new(cx + 1.18, cy, cz - 2.08), Preto),
		box("Pilar3", v(0.25, 4.6, 0.25), CFrame.new(cx - 1.18, cy, cz + 2.08), Preto),
		box("Pilar4", v(0.25, 4.6, 0.25), CFrame.new(cx + 1.18, cy, cz + 2.08), Preto),
		box(
			"Vidro",
			v(2.2, 4.5, 0.08),
			CFrame.new(cx, cy, cz - 2.12),
			Vidro,
			{ mat = M.Glass, tr = 0.7 }
		),
		box("LedGab1", v(0.12, 4.6, 0.12), CFrame.new(cx - 1.3, cy, cz - 2.22), P.AzulMacacao, {
			mat = M.Neon,
			attrs = { Led = true },
		}),
		box("LedGab2", v(0.12, 4.6, 0.12), CFrame.new(cx + 1.3, cy, cz - 2.22), P.RoxoEspecial, {
			mat = M.Neon,
			attrs = { Led = true },
		}),
		-- ventoinhas no topo
		cylY(
			"Ventoinha1",
			0.2,
			1.4,
			v(cx, 5.4, cz - 0.9),
			P.CinzaAco,
			{ attrs = { Spin = true, SpinRate = 4 } }
		),
		box(
			"Pa1",
			v(0.1, 1.25, 0.25),
			CFrame.new(cx, 5.52, cz - 0.9) * rot(0, 0, 90),
			P.BrancoGelo,
			{
				parent = "Ventoinha1",
			}
		),
		cylY(
			"Ventoinha2",
			0.2,
			1.4,
			v(cx, 5.4, cz + 0.9),
			P.CinzaAco,
			{ attrs = { Spin = true, SpinRate = 4 } }
		),
		box(
			"Pa2",
			v(0.1, 1.25, 0.25),
			CFrame.new(cx, 5.52, cz + 0.9) * rot(0, 0, 90),
			P.BrancoGelo,
			{
				parent = "Ventoinha2",
			}
		),
	}
	local slots: { [string]: SlotPlace } = {
		-- placa-mãe em pé no fundo do gabinete, com cooler e memórias
		["1_1"] = slotBox(v(2.0, 3.0, 0.2), CFrame.new(cx, 3.3, cz + 1.75), {
			deco = {
				cylZ(
					"Cooler",
					0.4,
					1.0,
					v(-0.2, 0.6, -0.3),
					P.CinzaAco,
					{ attrs = { Spin = true, SpinRate = 5 } }
				),
				box("PaCooler", v(0.85, 0.16, 0.42), CFrame.new(-0.2, 0.6, -0.3), P.BrancoGelo, {
					parent = "Cooler",
				}),
				box("Memoria1", v(0.14, 1.2, 0.25), CFrame.new(0.55, 0.5, -0.2), P.VerdeGrana, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
				box("Memoria2", v(0.14, 1.2, 0.25), CFrame.new(0.8, 0.5, -0.2), P.RoxoEspecial, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
			},
		}),
		-- carcaça: painel de trás + laterais do gabinete
		["2_1"] = slotBox(v(2.6, 4.9, 0.25), CFrame.new(cx, cy, cz + 2.1), {
			deco = {
				box("LateralE", v(0.2, 4.9, 4.1), CFrame.new(-1.2, 0, -2.05), Preto),
				box("LateralD", v(0.2, 4.9, 4.1), CFrame.new(1.2, 0, -2.05), Preto),
			},
		}),
		-- fonte (bateria) embaixo
		["3_1"] = slotBox(v(2.1, 1.0, 1.8), CFrame.new(cx, 0.95, cz + 1.0)),
		-- cadeira gamer
		["4_1"] = slotBox(v(2.2, 0.5, 2.0), CFrame.new(-1.8, 1.9, -2.3), {
			deco = {
				box("Encosto", v(2.2, 3.0, 0.4), at(0, 1.6, -0.9, -8), Preto),
				box(
					"Faixa",
					v(0.5, 2.6, 0.05),
					at(0, 1.6, -1.12, -8),
					P.VermelhoPerigo,
					{ mat = M.Neon }
				),
				box("Haste", v(0.4, 1.3, 0.4), CFrame.new(0, -0.9, 0), Preto),
				box("Pe", v(1.8, 0.2, 1.8), CFrame.new(0, -1.6, 0), Preto),
			},
		}),
		-- 2ª placa-mãe = placa de vídeo
		["5_1"] = slotBox(v(1.9, 0.5, 2.4), CFrame.new(cx, 2.2, cz + 0.4), {
			deco = {
				box("LedGPU", v(1.8, 0.12, 0.06), CFrame.new(0, 0, -1.23), P.VerdeGrana, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
				cylY(
					"FanGPU1",
					0.1,
					0.9,
					v(0, -0.3, -0.55),
					P.CinzaAco,
					{ attrs = { Spin = true, SpinRate = 5 } }
				),
				cylY(
					"FanGPU2",
					0.1,
					0.9,
					v(0, -0.3, 0.55),
					P.CinzaAco,
					{ attrs = { Spin = true, SpinRate = 5 } }
				),
			},
		}),
	}
	return {
		anim = "pc",
		chassis = chassis,
		slots = slots,
		labelHeight = 8,
		box = bounds(chassis, slots),
	}
end

defs.robo_ajudante = function()
	local amarelo = P.AmareloCuidado
	local chassis = {
		box("PeE", v(1.0, 0.7, 1.6), CFrame.new(-0.9, 0.35, -0.1), P.AzulNoite),
		box("PeD", v(1.0, 0.7, 1.6), CFrame.new(0.9, 0.35, -0.1), P.AzulNoite),
		box("Quadril", v(3.2, 1.0, 2.2), CFrame.new(0, 1.2, 0), P.AzulNoite, { mat = M.Metal }),
		box("Tronco", v(3.0, 2.8, 2.0), CFrame.new(0, 3.1, 0), amarelo),
		box("Pescoco", v(0.8, 0.5, 0.8), CFrame.new(0, 4.75, 0), P.CinzaAco, { mat = M.Metal }),
		box("Cabeca", v(2.2, 1.6, 1.8), CFrame.new(0, 5.8, 0), amarelo, {
			attrs = { Head = true, Pivot = v(0, -0.8, 0) },
		}),
		box("Visor", v(1.8, 0.7, 0.1), CFrame.new(0, 5.9, -0.92), Preto, { parent = "Cabeca" }),
		box(
			"OlhoE",
			v(0.45, 0.35, 0.1),
			CFrame.new(-0.45, 5.9, -0.98),
			Color3.fromRGB(80, 230, 255),
			{
				mat = M.Neon,
				parent = "Cabeca",
				attrs = { Eye = true },
			}
		),
		box(
			"OlhoD",
			v(0.45, 0.35, 0.1),
			CFrame.new(0.45, 5.9, -0.98),
			Color3.fromRGB(80, 230, 255),
			{
				mat = M.Neon,
				parent = "Cabeca",
				attrs = { Eye = true },
			}
		),
		tube("Antena", v(0, 6.6, 0), v(0, 7.3, 0), 0.15, P.CinzaAco, { parent = "Cabeca" }),
		ball("PontaAntena", 0.4, v(0, 7.45, 0), P.VermelhoPerigo, {
			mat = M.Neon,
			parent = "Cabeca",
			attrs = { Led = true },
		}),
		box("BracoE", v(0.7, 2.2, 0.7), CFrame.new(-1.95, 3.5, 0), P.CinzaAco, {
			mat = M.Metal,
			attrs = { Arm = "L", Pivot = v(0, 1.0, 0) },
		}),
		ball("MaoE", 0.85, v(-1.95, 2.3, 0), P.AzulNoite, { parent = "BracoE" }),
		box("BracoD", v(0.7, 2.2, 0.7), CFrame.new(1.95, 3.5, 0), P.CinzaAco, {
			mat = M.Metal,
			attrs = { Arm = "R", Pivot = v(0, 1.0, 0) },
		}),
		ball("MaoD", 0.85, v(1.95, 2.3, 0), P.AzulNoite, { parent = "BracoD" }),
	}
	local slots: { [string]: SlotPlace } = {
		-- placa-mãe 1 = "cérebro" em cima da cabeça; 2 = painel no peito
		["1_1"] = slotBox(v(1.6, 0.3, 1.2), CFrame.new(0, 6.75, 0.2), { parent = "Cabeca" }),
		["1_2"] = slotBox(v(1.3, 0.9, 0.15), CFrame.new(0, 3.6, -1.38), {
			deco = {
				box("Led1", v(0.25, 0.25, 0.05), CFrame.new(-0.35, 0.15, -0.1), P.VerdeGrana, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
				box("Led2", v(0.25, 0.25, 0.05), CFrame.new(0.35, 0.15, -0.1), P.VermelhoPerigo, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
			},
		}),
		-- baterias na mochila
		["2_1"] = slotBox(v(0.9, 1.6, 0.8), CFrame.new(-0.6, 3.3, 1.4)),
		["2_2"] = slotBox(v(0.9, 1.6, 0.8), CFrame.new(0.6, 3.3, 1.4)),
		["3_1"] = slotBox(v(1.8, 1.0, 0.9), CFrame.new(0, 1.4, 1.5), {
			attrs = { Vibrate = true },
			deco = motorDeco(1.8, 1.0),
		}),
		-- carcaça: placa do peito
		["4_1"] = slotBox(v(2.6, 2.2, 0.3), CFrame.new(0, 3.2, -1.15)),
		-- fiação = juntas dos ombros
		["5_1"] = slotCyl(0.5, 1.0, CFrame.new(-1.65, 4.3, 0)),
		["5_2"] = slotCyl(0.5, 1.0, CFrame.new(1.65, 4.3, 0)),
		["6_1"] = slotWheel(1.8, 0.6, v(-1.95, 0.9, 0.9)),
		["6_2"] = slotWheel(1.8, 0.6, v(1.95, 0.9, 0.9)),
	}
	return {
		anim = "robot",
		chassis = chassis,
		slots = slots,
		labelHeight = 9,
		box = bounds(chassis, slots),
	}
end

defs.foguete = function()
	local branco = P.BrancoGelo
	local vermelho = P.VermelhoPerigo
	local chassis: { Piece } = {
		cylY("Corpo", 4.4, 2.4, v(0, 3.7, 0), branco, { mat = M.Metal }),
		cylY("Anel", 0.15, 3.1, v(0, 3.75, 0), P.AmareloCuidado, { mat = M.Neon }),
		cylY("Bico1", 0.6, 2.4, v(0, 6.2, 0), vermelho),
		cylY("Bico2", 0.6, 1.8, v(0, 6.75, 0), vermelho),
		cylY("Bico3", 0.5, 1.1, v(0, 7.3, 0), vermelho),
		ball("Ponta", 0.7, v(0, 7.65, 0), vermelho),
		cylZ("Escotilha", 0.12, 0.9, v(0, 5.3, -1.56), Vidro, { mat = M.Glass, tr = 0.2 }),
	}
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local out = v(-math.sin(a), 0, -math.cos(a))
		local pos = out * 2.0 + v(0, 1.05, 0)
		table.insert(
			chassis,
			wedge(
				`Aleta{i + 1}`,
				v(0.25, 2.1, 1.8),
				CFrame.new(pos) * rot(0, i * 90 + 45, 0),
				vermelho
			)
		)
	end
	local function nozzle(x: number, z: number): SlotPlace
		return slotCyl(1.2, 1.1, CFrame.new(x, 0.95, z) * rot(0, 0, 90), {
			attrs = { Flame = true },
			deco = {
				cylY("Bocal", 0.15, 1.2, v(0, -0.55, 0), P.LaranjaFerrugem, { mat = M.Neon }),
			},
		})
	end
	local slots: { [string]: SlotPlace } = {
		["1_1"] = nozzle(0.7, 0),
		["1_2"] = nozzle(-0.35, 0.6),
		["1_3"] = nozzle(-0.35, -0.6),
		-- computador de bordo
		["2_1"] = slotBox(v(1.2, 1.0, 0.2), CFrame.new(0, 4.4, -1.6), {
			deco = {
				box("Led", v(0.8, 0.15, 0.05), CFrame.new(0, 0.25, -0.12), P.VerdeGrana, {
					mat = M.Neon,
					attrs = { Led = true },
				}),
			},
		}),
		-- baterias = foguetes auxiliares nas laterais
		["3_1"] = slotCyl(2.2, 0.9, CFrame.new(-1.95, 2.9, 0) * rot(0, 0, 90)),
		["3_2"] = slotCyl(2.2, 0.9, CFrame.new(1.95, 2.9, 0) * rot(0, 0, 90)),
		-- carcaça: as duas seções do casco
		["4_1"] = slotCyl(2.1, 3.0, CFrame.new(0, 2.65, 0) * rot(0, 0, 90)),
		["4_2"] = slotCyl(2.1, 3.0, CFrame.new(0, 4.85, 0) * rot(0, 0, 90)),
		-- fiação: dutos por fora, atrás
		["5_1"] = slotBox(v(0.3, 3.8, 0.3), CFrame.new(-0.5, 3.8, 1.6)),
		["5_2"] = slotBox(v(0.3, 3.8, 0.3), CFrame.new(0.5, 3.8, 1.6)),
		-- banco do piloto (na escotilha)
		["6_1"] = slotBox(
			v(0.9, 0.3, 0.7),
			CFrame.new(0, 5.0, -1.25),
			{ deco = seatDeco(0.9, 0.3) }
		),
	}
	return {
		anim = "rocket",
		chassis = chassis,
		slots = slots,
		labelHeight = 10,
		box = bounds(chassis, slots),
	}
end

-- ===== API =====

local MachineShapes = {}

local cache: { [string]: Shape } = {}

function MachineShapes.get(machineId: string): Shape?
	local s = cache[machineId]
	if s then
		return s
	end
	local def = defs[machineId]
	if not def then
		return nil
	end
	s = def()
	cache[machineId] = s
	return s
end

-- tamanho/forma padrão por tipo de peça (pra slots sem posição definida)
local FALLBACK: { [string]: { size: Vector3, shape: Prim } } = {
	motor = { size = v(2.4, 2, 2.4), shape = "Block" },
	roda = { size = v(1, 2.4, 2.4), shape = "Cylinder" },
	bateria = { size = v(1.4, 1.6, 2), shape = "Block" },
	carcaca = { size = v(4, 1.4, 5), shape = "Block" },
	placa_mae = { size = v(2.4, 0.4, 2.4), shape = "Block" },
	banco = { size = v(2, 2, 1.8), shape = "Block" },
	escapamento = { size = v(2.6, 0.7, 0.7), shape = "Cylinder" },
	volante = { size = v(0.4, 1.8, 1.8), shape = "Cylinder" },
	fiacao = { size = v(1.8, 0.5, 1.8), shape = "Block" },
	turbina = { size = v(2.2, 2.4, 2.4), shape = "Cylinder" },
}

-- Posição do slot; se a máquina/slot não estiver no catálogo de formas, põe numa fileira atrás.
function MachineShapes.slot(
	machineId: string,
	slotKey: string,
	partType: string,
	index: number
): SlotPlace
	local shape = MachineShapes.get(machineId)
	local s = shape and shape.slots[slotKey]
	if s then
		return s
	end
	local fb = FALLBACK[partType] or { size = v(1.5, 1.5, 1.5), shape = "Block" :: Prim }
	return {
		size = fb.size,
		shape = fb.shape,
		cf = CFrame.new(-3 + (index % 4) * 2, 1.5 + math.floor(index / 4) * 2.2, 6),
	}
end

MachineShapes.along = along

return MachineShapes
