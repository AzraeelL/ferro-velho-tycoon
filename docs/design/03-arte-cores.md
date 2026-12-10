# 03 — Arte, Cores e Game Feel

**Direção:** "ferro-velho de desenho animado". Os blocos são limpos e saturados. A ferrugem aparece como **cor** (laranja-ferrugem), não como textura suja. Há no máximo 3 cores fortes por tela, e o resto é neutro claro.
**Referências 2025-26:** os tycoons que dão certo deixam o crescimento **visível no mapa** (cada upgrade muda o terreno) e colocam um tema novo em cima do loop clássico de dropper/esteira. Isso vem do Theme Park Tycoon 2, do Retail Tycoon 2 e dos tycoons de "montar PC". Regra: toda compra precisa **aparecer** no plot.

## 1. Paleta principal

| Nome | HEX | Color3.fromRGB | Onde usar |
|---|---|---|---|
| Terra Batida | `#D9A066` | 217,160,102 | Chão do plot (nível 1), caminhos |
| Concreto Claro | `#C8CDD2` | 200,205,210 | Chão de oficina (upgrade), calçadas |
| Azul Macacão | `#2F6FD6` | 47,111,214 | Estruturas compradas (galpão, bancadas), NPCs, painéis da UI |
| Azul Noite | `#1B2A4A` | 27,42,74 | Fundo de painéis da UI, UIStroke escuro |
| Laranja Ferrugem | `#E8692C` | 232,105,44 | Sucata bruta, pilhas, prensa, cor-tema do logo |
| Amarelo Cuidado | `#FFC629` | 255,198,41 | Faixas zebradas, guindaste, botões de AÇÃO (encaixar/ligar) |
| Verde Grana | `#3DDC5C` | 61,220,92 | Dinheiro, botão COMPRAR (com saldo), "sucesso" |
| Verde Escuro | `#1E9E3A` | 30,158,58 | Sombra/stroke do botão de compra |
| Vermelho Perigo | `#E83A3A` | 232,58,58 | Falha, fumaça, prensa ligada, "sem saldo" |
| Cinza Aço | `#8A96A3` | 138,150,163 | Peças, ferramentas, máquinas desligadas |
| Branco Gelo | `#F5F7FA` | 245,247,250 | Texto, ícones |
| Roxo Especial | `#9B4DFF` | 155,77,255 | Missões e eventos (sem relação com raridade) |

Botão **COMPRAR sem saldo**: Cinza Aço com texto em Vermelho Perigo. Nunca deixe o verde aparecer quando o jogador não pode comprar.

## 2. Raridade das peças

A peça recebe a cor de raridade num **detalhe** (faixa, parafuso, etiqueta) e numa **luz** ao redor, mas o corpo continua com a cor do material. O tamanho da partícula é fixo e a quantidade aumenta conforme a raridade.

| Raridade | HEX | Brilho | Partícula |
|---|---|---|---|
| Comum | `#B8C0C8` | nenhum | nenhuma |
| Incomum | `#4CD964` | PointLight Brightness 0.5, Range 4 | nenhuma |
| Rara | `#3BA7FF` | PointLight 1, Range 6 | 2/s de faíscas azuis, Lifetime 0.6 |
| Épica | `#B25CFF` | PointLight 1.5, Range 8 + Highlight (OutlineTransparency 0.3, FillTransparency 1) | 4/s de estrelinhas, gira em volta |
| Lendária | `#FF9F1A` | PointLight 2, Range 10 + Highlight + Beam vertical (feixe de luz de baú) | 6/s de faíscas douradas + Sparkles |
| **Ouro Velho** (especial) | `#C9A227` + detalhe `#E8692C` | PointLight 2.5 âmbar, Range 12 | 8/s de "ferrugem dourada" (flocos laranja → dourado via ColorSequence) + anel no chão pulsando a cada 1.5s |

"Ouro Velho" é a peça antiga e enferrujada que, depois de restaurada, vale muito mais. Para o programador: ela usa CorrodedMetal **dourado**, o único caso em que CorrodedMetal ganha cor forte. No celular, desligue as partículas de peças a mais de 40 studs (pelo `GetPivot` em relação à câmera, checando a cada 0.5s).

## 3. Materiais e iluminação

**Materiais**
- **SmoothPlastic**: 80% do mapa (chão, estruturas, UI 3D). É o que dá o look "em blocos" e é o mais barato.
- **Metal**: máquinas, bancadas, peças boas/consertadas.
- **CorrodedMetal**: apenas em sucata bruta e peças "enferrujadas", sempre com cor **clara** (Laranja Ferrugem, nunca marrom). No máximo 15% das partes visíveis.
- **Neon**: apenas detalhes pequenos, como LEDs de máquina ligada, faixas de raridade e a seta do botão de compra. Nada maior que 1 stud de espessura.
- **DiamondPlate**: piso do elevador e da bancada de montagem (lê como "oficina").
- Proibido: Grass/Sand realistas, Decals de sujeira, texturas fotográficas.

**Lighting** (definido no `.project.json` do Rojo, porque `Technology` não muda via script)
```
Technology = ShadowMap      -- Future pesa no celular; ShadowMap dá sombra nítida "de bloco"
ClockTime = 14.5            -- tarde ensolarada
Brightness = 2.5
Ambient = 120,120,130       OutdoorAmbient = 150,150,160
EnvironmentDiffuseScale = 0.4   EnvironmentSpecularScale = 0.3
GlobalShadows = true        ShadowSoftness = 0.15
Atmosphere: Density 0.25, Offset 0.1, Color 199,220,255, Decay 255,200,150, Glare 0.2, Haze 0.8
ColorCorrection: Saturation 0.25, Contrast 0.08, Brightness 0.02, TintColor 255,250,240
Bloom: Intensity 0.6, Size 24, Threshold 1.2    -- só o Neon brilha
SunRays: desligado (custo vs. ganho no celular)
```

## 4. UI

- **Fontes:** títulos e números de dinheiro em `Enum.Font.FredokaOne`; botões grandes em `Enum.Font.LuckiestGuy` (MAIÚSCULAS); texto corrido em `Enum.Font.BuilderSansBold`. Tamanho mínimo de texto: 18 px reais, com `TextScaled` + `UITextSizeConstraint` (MinTextSize 14, MaxTextSize 48).
- **Cantos:** `UICorner` 0.25 (Scale) em botões e 12 px em painéis.
- **Contorno:** `UIStroke` com Thickness 3, cor Azul Noite, `ApplyStrokeMode = Contextual` no texto (letra contornada fica legível sobre qualquer fundo). Nos botões, use `ApplyStrokeMode = Border` com a versão escura da própria cor (ex.: Verde Escuro).
- **Botão "3D":** um Frame-sombra 4 px abaixo com a cor escura. Ao pressionar, o botão desce 4 px.
- **Mobile:** botão mínimo de **56×56 px** (`UISizeConstraint` MinSize 56,56) e 8 px de espaço entre botões. Os cantos inferiores ficam reservados para o thumbstick e o pulo. Botões frequentes vão **ao lado do pulo**, 20 px à esquerda, com posição calculada a partir do `JumpButton`. `ScreenGui.ScreenInsets = CoreUISafeInsets`. Use `UIAspectRatioConstraint` em todo painel.
- **Layout do HUD:**
  - Topo-centro: **Dinheiro** (pílula Azul Noite, ícone de moeda, número Verde Grana com abreviação 1,2K / 3,4M).
  - Topo-esquerda (abaixo dos botões do Roblox): **Nível** (círculo Amarelo Cuidado com o número) + barra de XP fina.
  - Direita-meio: coluna vertical com **Inventário** (Azul Macacão), **Loja** (Verde Grana) e **Missões** (Roxo Especial, com badge vermelho de contagem).
  - Base-centro: botão contextual de ação (ENCAIXAR / LIGAR / VENDER) em Amarelo Cuidado, 1.3× maior que os outros. Só aparece perto da bancada (o mesmo fluxo do ProximityPrompt).
  - No celular, missões e inventário abrem em painel de 80% da tela com botão X de 56 px no canto superior direito.

## 5. Game feel ("juice")

| Evento | Visual | Tween | Partículas | Som |
|---|---|---|---|---|
| **Encaixa peça** | A peça "puxa" até o slot, passa do ponto e assenta; o slot pisca branco | Posição 0.18s `Back` Out; escala 1.15→1 0.12s `Quad` Out | 6 faíscas amarelas, burst único | "clank" metálico curto + clique de trava (pitch +5% por peça encaixada na sequência) |
| **Liga com sucesso** | A máquina treme e os LEDs Neon acendem em sequência; a nota aparece em cima da máquina (BillboardGui) | Shake ±0.1 stud por 0.4s; nota escala 0→1.2→1 em 0.35s `Elastic` Out | Fumaça branca curta + 12 estrelinhas da cor da raridade | Motor de arranque engasgando 2× e pegando, depois "ding" |
| **Falha** | Fumaça cinza-escura, a máquina dá um pulo, ícone ❌ vermelho; a tela não treme (evita irritação) | Pulo 0.5 stud 0.25s `Bounce` Out; ícone fade-out 1s | Fumaça Vermelho Perigo→cinza, 20 partículas, Lifetime 1.5 | "pfff" + "bonk" cômico (falha é engraçada, não punitiva) |
| **Vende** | Moedas voam da máquina até o contador do HUD; o contador rola o número | Moedas 0.5s `Quad` In (stagger 0.04s, máx. 10); contador NumberValue 0.6s `Quad` Out; pílula do dinheiro pulsa 1→1.12→1 | Burst de moedas Verde Grana | Caixa registradora "ka-ching" + tilintar por moeda chegando |
| **Compra upgrade** | O objeto nasce de baixo do chão ou cai do céu e quica; poeira no chão | Posição Y −6→0 em 0.45s `Back` Out; escala 0.8→1 | Anel de poeira Terra Batida + confete 2 cores | "pop" + martelada dupla |
| **Sobe de nível** | Faixa "NÍVEL X!" atravessa a tela; círculo do nível gira 360°; flash branco leve (Transparency 0.7→1) | Faixa entra 0.3s `Back` Out, fica 1.2s, sai 0.25s `Quad` In; giro 0.5s `Cubic` InOut | Confete na tela (UI) + coluna de luz Amarelo Cuidado no personagem | Fanfarra curta de 3 notas + buzina de caminhão |

Regras: nenhuma animação bloqueia o input (todas são cosméticas e o servidor já confirmou). Um mesmo evento não dispara mais de uma vez a cada 0.1s. No celular, partículas pela metade (`Rate * 0.5`).

## 6. Módulo Config (colar em `src/shared/Config/Cores.luau`)

```lua
--!strict
local Cores = {}

Cores.Paleta = {
	TerraBatida    = Color3.fromRGB(217, 160, 102),
	ConcretoClaro  = Color3.fromRGB(200, 205, 210),
	AzulMacacao    = Color3.fromRGB(47, 111, 214),
	AzulNoite      = Color3.fromRGB(27, 42, 74),
	LaranjaFerrugem= Color3.fromRGB(232, 105, 44),
	AmareloCuidado = Color3.fromRGB(255, 198, 41),
	VerdeGrana     = Color3.fromRGB(61, 220, 92),
	VerdeEscuro    = Color3.fromRGB(30, 158, 58),
	VermelhoPerigo = Color3.fromRGB(232, 58, 58),
	CinzaAco       = Color3.fromRGB(138, 150, 163),
	BrancoGelo     = Color3.fromRGB(245, 247, 250),
	RoxoEspecial   = Color3.fromRGB(155, 77, 255),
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
	Comum     = { Nome = "Comum",      Cor = Color3.fromRGB(184, 192, 200), LuzBrilho = 0,   LuzAlcance = 0,  Particulas = 0, Highlight = false },
	Incomum   = { Nome = "Incomum",    Cor = Color3.fromRGB(76, 217, 100),  LuzBrilho = 0.5, LuzAlcance = 4,  Particulas = 0, Highlight = false },
	Rara      = { Nome = "Rara",       Cor = Color3.fromRGB(59, 167, 255),  LuzBrilho = 1,   LuzAlcance = 6,  Particulas = 2, Highlight = false },
	Epica     = { Nome = "Épica",      Cor = Color3.fromRGB(178, 92, 255),  LuzBrilho = 1.5, LuzAlcance = 8,  Particulas = 4, Highlight = true },
	Lendaria  = { Nome = "Lendária",   Cor = Color3.fromRGB(255, 159, 26),  LuzBrilho = 2,   LuzAlcance = 10, Particulas = 6, Highlight = true },
	OuroVelho = { Nome = "Ouro Velho", Cor = Color3.fromRGB(201, 162, 39),  LuzBrilho = 2.5, LuzAlcance = 12, Particulas = 8, Highlight = true },
} :: { [Raridade]: InfoRaridade }

Cores.UI = {
	Dinheiro      = Cores.Paleta.VerdeGrana,
	FundoPainel   = Cores.Paleta.AzulNoite,
	Contorno      = Cores.Paleta.AzulNoite,
	BotaoAcao     = Cores.Paleta.AmareloCuidado,
	BotaoComprar  = Cores.Paleta.VerdeGrana,
	BotaoComprarSombra = Cores.Paleta.VerdeEscuro,
	BotaoSemSaldo = Cores.Paleta.CinzaAco,
	Texto         = Cores.Paleta.BrancoGelo,
	Perigo        = Cores.Paleta.VermelhoPerigo,
	Missao        = Cores.Paleta.RoxoEspecial,
	StrokeEspessura = 3,
	BotaoMinPx    = 56,
	CantoBotao    = UDim.new(0.25, 0),
	CantoPainel   = UDim.new(0, 12),
}

Cores.Fontes = {
	Titulo = Enum.Font.FredokaOne,
	Botao  = Enum.Font.LuckiestGuy,
	Texto  = Enum.Font.BuilderSansBold,
}

Cores.Tween = {
	Encaixe  = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Nota     = TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
	Falha    = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
	Moeda    = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	Contador = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Compra   = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	NivelEntra = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

return table.freeze(Cores)
```
