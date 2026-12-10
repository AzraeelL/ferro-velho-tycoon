--!strict
local Cores = {}

Cores.Paleta = {
	TerraBatida = Color3.fromRGB(217, 160, 102),
	ConcretoClaro = Color3.fromRGB(200, 205, 210),
	AzulMacacao = Color3.fromRGB(47, 111, 214),
	AzulNoite = Color3.fromRGB(27, 42, 74),
	LaranjaFerrugem = Color3.fromRGB(232, 105, 44),
	AmareloCuidado = Color3.fromRGB(255, 198, 41),
	VerdeGrana = Color3.fromRGB(61, 220, 92),
	VerdeEscuro = Color3.fromRGB(30, 158, 58),
	VermelhoPerigo = Color3.fromRGB(232, 58, 58),
	CinzaAco = Color3.fromRGB(138, 150, 163),
	BrancoGelo = Color3.fromRGB(245, 247, 250),
	RoxoEspecial = Color3.fromRGB(155, 77, 255),
}

export type Raridade = "Comum" | "Incomum" | "Rara" | "Epica" | "Lendaria" | "OuroVelho"

export type InfoRaridade = {
	Nome: string,
	Cor: Color3,
	LuzBrilho: number,
	LuzAlcance: number,
	Particulas: number, -- por segundo
	Highlight: boolean,
}

Cores.Raridade = {
	Comum = {
		Nome = "Comum",
		Cor = Color3.fromRGB(184, 192, 200),
		LuzBrilho = 0,
		LuzAlcance = 0,
		Particulas = 0,
		Highlight = false,
	},
	Incomum = {
		Nome = "Incomum",
		Cor = Color3.fromRGB(76, 217, 100),
		LuzBrilho = 0.5,
		LuzAlcance = 4,
		Particulas = 0,
		Highlight = false,
	},
	Rara = {
		Nome = "Rara",
		Cor = Color3.fromRGB(59, 167, 255),
		LuzBrilho = 1,
		LuzAlcance = 6,
		Particulas = 2,
		Highlight = false,
	},
	Epica = {
		Nome = "Épica",
		Cor = Color3.fromRGB(178, 92, 255),
		LuzBrilho = 1.5,
		LuzAlcance = 8,
		Particulas = 4,
		Highlight = true,
	},
	Lendaria = {
		Nome = "Lendária",
		Cor = Color3.fromRGB(255, 159, 26),
		LuzBrilho = 2,
		LuzAlcance = 10,
		Particulas = 6,
		Highlight = true,
	},
	OuroVelho = {
		Nome = "Ouro Velho",
		Cor = Color3.fromRGB(201, 162, 39),
		LuzBrilho = 2.5,
		LuzAlcance = 12,
		Particulas = 8,
		Highlight = true,
	},
} :: { [Raridade]: InfoRaridade }

Cores.UI = {
	Dinheiro = Cores.Paleta.VerdeGrana,
	FundoPainel = Cores.Paleta.AzulNoite,
	Contorno = Cores.Paleta.AzulNoite,
	BotaoAcao = Cores.Paleta.AmareloCuidado,
	BotaoComprar = Cores.Paleta.VerdeGrana,
	BotaoComprarSombra = Cores.Paleta.VerdeEscuro,
	BotaoSemSaldo = Cores.Paleta.CinzaAco,
	Texto = Cores.Paleta.BrancoGelo,
	Perigo = Cores.Paleta.VermelhoPerigo,
	Missao = Cores.Paleta.RoxoEspecial,
	StrokeEspessura = 3,
	BotaoMinPx = 56,
	CantoBotao = UDim.new(0.25, 0),
	CantoPainel = UDim.new(0, 12),
}

Cores.Fontes = {
	Titulo = Enum.Font.FredokaOne,
	Botao = Enum.Font.LuckiestGuy,
	Texto = Enum.Font.BuilderSansBold,
}

Cores.Tween = {
	Encaixe = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Nota = TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
	Falha = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
	Moeda = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	Contador = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Compra = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	NivelEntra = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

return table.freeze(Cores)
