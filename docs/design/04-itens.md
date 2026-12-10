# 04 — Itens: Sucatas, Peças, Máquinas e Ferramentas

Moeda: **R$** (dinheiro do jogo). Tempos em segundos. Tudo é dado puro: o servidor rola drops, calcula stats e preços; o cliente só exibe.

---

## 1. Sucatas (desmontáveis)

**Origem:**
- **Mapa**: o jogador cata no chão. É grátis e renasce a cada 45 s.
- **Caminhão**: entrega comprada no painel do terreno.
- **Leilão**: aparece a cada 10 min, só tem T4+ e o preço varia ±30%.
- **Evento**: drop de evento do servidor.

Cada linha de drop rola **separadamente** (chance × quantidade). Se nada sair, o servidor garante 1 Carcaça.

| # | Sucata | Tier | Nível | Origem | Custo | Prensa | Desmanche | Peças (chance, qtd) |
|---|---|---|---|---|---|---|---|---|
| 1 | Bicicleta Enferrujada | 1 | 1 | Mapa / Caminhão | 15 | 8 | 6 s | Roda 90% ×2, Banco 60%, Carcaça 50% |
| 2 | Carrinho de Mercado | 1 | 1 | Mapa / Caminhão | 20 | 10 | 5 s | Roda 80% ×4, Carcaça 70% |
| 3 | Geladeira Velha | 1 | 2 | Caminhão | 40 | 20 | 8 s | Carcaça 90%, Motor (compressor) 45%, Fiação 60% |
| 4 | PC Velho | 2 | 3 | Caminhão | 80 | 30 | 10 s | Placa-mãe 85%, Carcaça 80%, Bateria (fonte) 60%, Fiação 50% |
| 5 | Moto Velha | 2 | 5 | Caminhão | 180 | 60 | 14 s | Motor 70%, Roda 85% ×2, Bateria 55%, Banco 60%, Escapamento 50%, Carcaça 40% |
| 6 | Fusca Batido | 3 | 7 | Caminhão | 400 | 120 | 20 s | Motor 75%, Roda 70% ×4, Bateria 60%, Banco 65% ×2, Carcaça 80%, Escapamento 55%, Volante 40% |
| 7 | Kombi Pifada | 3 | 10 | Caminhão | 650 | 180 | 24 s | Motor 70%, Roda 70% ×4, Banco 70% ×3, Carcaça 85%, Bateria 55%, Volante 50%, Fiação 50% |
| 8 | Trator Encostado | 4 | 14 | Caminhão / Leilão | 1.200 | 350 | 30 s | Motor 85%, Roda 75% ×4, Banco 50%, Escapamento 60%, Turbina 15%, Volante 45% |
| 9 | Caminhão Baú | 4 | 18 | Leilão | 2.000 | 600 | 36 s | Motor 80% ×2, Roda 70% ×6, Bateria 70% ×2, Carcaça 90%, Escapamento 65%, Turbina 20% |
| 10 | Helicóptero de Parque | 5 | 23 | Leilão | 4.000 | 1.100 | 45 s | Turbina 40%, Motor 60%, Placa-mãe 55%, Banco 60%, Carcaça 85%, Fiação 70% ×2 |
| 11 | Foguete de Sucata | 6 | 30 | Leilão / Evento | 9.000 | 2.500 | 60 s | Turbina 70% ×2, Placa-mãe 65%, Bateria 60% ×2, Carcaça 90% ×2, Fiação 75% ×2 |

**XP por desmanche:** 5 × tier².

**Prensa:** vende a sucata inteira sem desmontar. Com a esteira automática, isso vira a renda passiva.

---

## 2. Peças

### Tipos (stats base: Comum, estado Boa)

| ID | Peça | Valor base | Potência | Confiab. | Estilo |
|---|---|---|---|---|---|
| motor | Motor | 40 | 10 | 5 | 2 |
| roda | Roda | 10 | 2 | 4 | 3 |
| bateria | Bateria | 18 | 4 | 6 | 1 |
| carcaca | Carcaça | 15 | 0 | 5 | 6 |
| placa_mae | Placa-mãe | 30 | 8 | 4 | 2 |
| banco | Banco | 12 | 0 | 3 | 6 |
| escapamento | Escapamento | 14 | 3 | 2 | 5 |
| volante | Volante/Guidão | 12 | 1 | 3 | 4 |
| fiacao | Fiação | 8 | 2 | 5 | 0 |
| turbina | Turbina | 90 | 18 | 3 | 4 |

MVP: motor, roda, bateria, carcaca, placa_mae, banco.

### Raridades

| Raridade | Mult. stat | Mult. valor | Cor |
|---|---|---|---|
| Comum | 1,0 | 1 | cinza |
| Incomum | 1,3 | 1,6 | verde |
| Rara | 1,7 | 2,8 | azul |
| Épica | 2,3 | 5 | roxo |
| Lendária | 3,2 | 10 | laranja |
| Ouro Velho | 4,5 | 25 | dourado com brilho |

**Peso de raridade por tier da sucata** (C/I/R/É/L/OV):

| Tier | C | I | R | É | L | OV |
|---|---|---|---|---|---|---|
| 1 | 70 | 25 | 5 | 0 | 0 | 0 |
| 2 | 60 | 28 | 10 | 2 | 0 | 0 |
| 3 | 50 | 30 | 15 | 4,5 | 0,5 | 0 |
| 4 | 40 | 30 | 20 | 8 | 1,9 | 0,1 |
| 5 | 30 | 30 | 24 | 11 | 4,5 | 0,5 |
| 6 | 20 | 28 | 27 | 15 | 8 | 2 |

Quando sai uma peça Ouro Velho, todo o servidor recebe um aviso: "Fulano achou um MOTOR OURO VELHO!".

### Estados

| Estado | Mult. stat | Mult. valor | Montável? |
|---|---|---|---|
| Quebrada | 0 | 0,15 | Não |
| Enferrujada | 0,5 | 0,4 | Sim |
| Usada | 0,8 | 0,7 | Sim |
| Boa | 1,0 | 1,0 | Sim |
| Nova | 1,2 | 1,4 | Sim |

**Peso de estado por tier** (Queb/Enf/Usada/Boa/Nova): T1 30/40/22/8/0 · T2 25/38/27/10/0 · T3 20/35/30/14/1 · T4 15/30/33/19/3 · T5 10/25/35/25/5 · T6 8/20/34/30/8.

### Fórmulas

- `stat = base × multRaridade × multEstado` (arredonda para 1 casa)
- `valorVenda = valorBase × multValorRaridade × multValorEstado` (arredonda para baixo, mínimo 1)

### Conserto (bancada de conserto)

Cada etapa sobe a peça um estado:

| Etapa | De → Para | Tempo base | Custo |
|---|---|---|---|
| Soldar | Quebrada → Enferrujada | 8 s | 20% do valor base |
| Lixar | Enferrujada → Usada | 5 s | 10% |
| Pintar | Usada → Boa | 6 s | 15% |
| Retificar | Boa → Nova | 20 s | 50% (precisa de bancada N3 e nível 20) |

---

## 3. Máquinas montáveis

**Nota do teste:**
- `S = Σ(stats das peças montadas)`, somando os três stats separadamente.
- `pond = S.pot×wP + S.conf×wC + S.est×wE`
- `Nota = clamp(round(100 × pond / alvo), 0, 150)`. O alvo foi calibrado para que as peças obrigatórias em Comum/Boa deem **nota 60**.

**Falha na partida:** `chance = clamp(0,30 × (1 − S.conf / confAlvo), 0, 0,30)`, com `confAlvo = alvo × 0,6`.
- Se falhar: sai fumaça, o jogador tenta de novo em 5 s e não perde nada.
- Isso existe só para dar emoção na partida.

**Preço de venda:** `precoBase × (0,4 + 0,012 × Nota)`. Nota 50 dá 1,0×, nota 100 dá 1,6× e nota 150 dá 2,2×.

**Slots opcionais** somam stats, o que sobe a nota.

**XP por máquina:** 10 × nível de desbloqueio.

| Máquina | Nível | Obrigatórios | Opcionais | Preço base | Montagem | Teste (peso P/C/E) | Alvo |
|---|---|---|---|---|---|---|---|
| Carrinho de Rolimã | 1 | Roda ×4, Carcaça | Banco | 120 | 8 s | **Descida da ladeira**: tempo + estabilidade (0,2/0,4/0,4) | 29 |
| PC Gamer de Sucata | 3 | Placa-mãe, Carcaça, Bateria | Banco (cadeira gamer), Placa-mãe extra | 350 | 10 s | **Benchmark** (FPS na tela) (0,6/0,3/0,1) | 21 |
| Kart | 5 | Motor, Roda ×4, Banco | Carcaça, Escapamento | 600 | 12 s | **Volta na pista**, tempo de volta (0,5/0,3/0,2) | 34 |
| Moto Custom | 8 | Motor, Roda ×2, Bateria, Banco, Carcaça | Escapamento, Volante | 1.100 | 14 s | **Arrancada 0–100** + pose (0,45/0,25/0,3) | 35 |
| Fusca Restaurado | 12 | Motor, Roda ×4, Bateria, Carcaça, Banco ×2, Volante | Escapamento, Fiação | 2.600 | 20 s | **Dinamômetro + Concurso de beleza** (0,3/0,35/0,35) | 57 |
| Robô Ajudante | 16 | Placa-mãe ×2, Bateria ×2, Motor, Carcaça, Fiação ×2 | Roda ×2 | 4.000 | 22 s | **Circuito de tarefas** (carrega 10 caixas) (0,3/0,5/0,2) | 57 |
| Caminhonete Monstro | 20 | Motor, Roda ×4, Bateria, Carcaça, Banco, Escapamento | Turbina, Volante | 7.000 | 25 s | **Salto na rampa**, distância (0,5/0,3/0,2) | 50 |
| Foguete | 28 | Turbina ×3, Placa-mãe, Bateria ×2, Carcaça ×2, Fiação ×2 | Banco (cockpit) | 18.000 | 40 s | **Lançamento**, altura atingida (0,6/0,35/0,05) | 103 |

**Robô Ajudante:** em vez de vender, o jogador pode "contratar" o robô. Ele vira um funcionário que desmonta sucata T1–T2 sozinho, com velocidade de `0,5 + Nota/200` desmanches por minuto.

**Vitrine:** uma máquina exposta rende `precoBase × Nota / 10.000` por segundo, com no máximo 4 na vitrine.

---

## 4. Ferramentas e upgrades de bancada

Ferramentas são compradas uma vez e ficam permanentes. Os multiplicadores do mesmo tipo de etapa **multiplicam entre si**.

| Ferramenta | Nível | Preço | Efeito |
|---|---|---|---|
| Chave de Boca | 1 | grátis | Desmanche 1,0× (padrão) |
| Lixadeira | 2 | 350 | Lixar −40% tempo |
| Parafusadeira | 3 | 500 | Desmanche −30% tempo |
| Ímã de Sucata | 4 | 800 | Coleta no mapa: raio 2 → 8 studs, puxa sucata sozinho |
| Pistola de Pintura | 5 | 900 | Pintar −40%; peça pintada ganha +10% Estilo |
| Máquina de Solda | 6 | 1.500 | Soldar −50% tempo e custo |
| Chave de Torque | 7 | 1.200 | Montagem −40%; +5 na nota final |
| Maçarico | 9 | 2.500 | Desmanche −50%; +5% de chance (somada) em cada linha de drop |
| Scanner de Peças | 12 | 4.000 | Mostra as peças e raridades antes de desmontar ou prensar |
| Detector de Ouro Velho | 25 | 25.000 | Peso de Lendária ×1,5 e de Ouro Velho ×2 |

| Bancada | N1 | N2 | N3 | N4 |
|---|---|---|---|---|
| Desmanche | inicial: 1 sucata por vez | 1.000 (nível 5): tempo −20%, 2 sucatas na fila | 6.000 (nível 12): −40%, fila de 4 | 20.000 (nível 22): −60%, peças caem direto na esteira de triagem |
| Conserto | inicial: soldar, lixar, pintar | 1.500 (nível 6): tempo −25% | 8.000 (nível 15): libera Retificar a partir do nível 20 | — |
| Elevador de Montagem | inicial: máquinas até 6 slots | 2.000 (nível 8): até 10 slots, −20% tempo | 10.000 (nível 18): até 14 slots, −40% | — |
| Dinamômetro / Pista | inicial | 3.000 (nível 10): +10% no preço de venda | 12.000 (nível 20): +20%, teste instantâneo (pula a animação) | — |

Elevador por número total de slots: N1 dá para Rolimã, PC, Kart e Moto; N2 adiciona Fusca, Robô e Caminhonete; N3 adiciona o Foguete. Os slots opcionais contam no total.

---

## 5. Tabela Luau (`src/shared/Config/Items.luau`)

```lua
--!strict
-- Ferro-Velho Tycoon: dados de itens. Gerado de docs/design/04-itens.md
-- stats = { potencia, confiabilidade, estilo } para Comum/Boa

return {
	Rarities = {
		{ id = "comum",      name = "Comum",      statMult = 1.0, valueMult = 1,   color = "#B0B0B0" },
		{ id = "incomum",    name = "Incomum",    statMult = 1.3, valueMult = 1.6, color = "#4CD964" },
		{ id = "rara",       name = "Rara",       statMult = 1.7, valueMult = 2.8, color = "#3A8DFF" },
		{ id = "epica",      name = "Épica",      statMult = 2.3, valueMult = 5,   color = "#A04BFF" },
		{ id = "lendaria",   name = "Lendária",   statMult = 3.2, valueMult = 10,  color = "#FF8C1A" },
		{ id = "ouro_velho", name = "Ouro Velho", statMult = 4.5, valueMult = 25,  color = "#FFD23F" },
	},
	-- pesos por tier, na ordem de Rarities
	RarityWeightsByTier = {
		[1] = { 70, 25, 5, 0, 0, 0 },
		[2] = { 60, 28, 10, 2, 0, 0 },
		[3] = { 50, 30, 15, 4.5, 0.5, 0 },
		[4] = { 40, 30, 20, 8, 1.9, 0.1 },
		[5] = { 30, 30, 24, 11, 4.5, 0.5 },
		[6] = { 20, 28, 27, 15, 8, 2 },
	},
	States = {
		{ id = "quebrada",    name = "Quebrada",    statMult = 0,   valueMult = 0.15, buildable = false },
		{ id = "enferrujada", name = "Enferrujada", statMult = 0.5, valueMult = 0.4,  buildable = true },
		{ id = "usada",       name = "Usada",       statMult = 0.8, valueMult = 0.7,  buildable = true },
		{ id = "boa",         name = "Boa",         statMult = 1.0, valueMult = 1.0,  buildable = true },
		{ id = "nova",        name = "Nova",        statMult = 1.2, valueMult = 1.4,  buildable = true },
	},
	StateWeightsByTier = {
		[1] = { 30, 40, 22, 8, 0 },
		[2] = { 25, 38, 27, 10, 0 },
		[3] = { 20, 35, 30, 14, 1 },
		[4] = { 15, 30, 33, 19, 3 },
		[5] = { 10, 25, 35, 25, 5 },
		[6] = { 8, 20, 34, 30, 8 },
	},
	Repairs = {
		{ id = "soldar",    name = "Soldar",    from = "quebrada",    to = "enferrujada", time = 8,  costPct = 0.20 },
		{ id = "lixar",     name = "Lixar",     from = "enferrujada", to = "usada",       time = 5,  costPct = 0.10 },
		{ id = "pintar",    name = "Pintar",    from = "usada",       to = "boa",         time = 6,  costPct = 0.15 },
		{ id = "retificar", name = "Retificar", from = "boa",         to = "nova",        time = 20, costPct = 0.50, level = 20, benchLevel = 3 },
	},

	Parts = {
		motor       = { name = "Motor",          baseValue = 40, stats = { potencia = 10, confiabilidade = 5, estilo = 2 } },
		roda        = { name = "Roda",           baseValue = 10, stats = { potencia = 2,  confiabilidade = 4, estilo = 3 } },
		bateria     = { name = "Bateria",        baseValue = 18, stats = { potencia = 4,  confiabilidade = 6, estilo = 1 } },
		carcaca     = { name = "Carcaça",        baseValue = 15, stats = { potencia = 0,  confiabilidade = 5, estilo = 6 } },
		placa_mae   = { name = "Placa-mãe",      baseValue = 30, stats = { potencia = 8,  confiabilidade = 4, estilo = 2 } },
		banco       = { name = "Banco",          baseValue = 12, stats = { potencia = 0,  confiabilidade = 3, estilo = 6 } },
		escapamento = { name = "Escapamento",    baseValue = 14, stats = { potencia = 3,  confiabilidade = 2, estilo = 5 } },
		volante     = { name = "Volante/Guidão", baseValue = 12, stats = { potencia = 1,  confiabilidade = 3, estilo = 4 } },
		fiacao      = { name = "Fiação",         baseValue = 8,  stats = { potencia = 2,  confiabilidade = 5, estilo = 0 } },
		turbina     = { name = "Turbina",        baseValue = 90, stats = { potencia = 18, confiabilidade = 3, estilo = 4 } },
	},

	-- source: "mapa" | "caminhao" | "leilao" | "evento"; drops rolam independentes
	Scraps = {
		bicicleta_enferrujada = { name = "Bicicleta Enferrujada", tier = 1, level = 1, cost = 15, pressValue = 8, dismantleTime = 6,
			sources = { "mapa", "caminhao" }, drops = {
				{ part = "roda", chance = 0.90, count = 2 }, { part = "banco", chance = 0.60, count = 1 },
				{ part = "carcaca", chance = 0.50, count = 1 } } },
		carrinho_mercado = { name = "Carrinho de Mercado", tier = 1, level = 1, cost = 20, pressValue = 10, dismantleTime = 5,
			sources = { "mapa", "caminhao" }, drops = {
				{ part = "roda", chance = 0.80, count = 4 }, { part = "carcaca", chance = 0.70, count = 1 } } },
		geladeira_velha = { name = "Geladeira Velha", tier = 1, level = 2, cost = 40, pressValue = 20, dismantleTime = 8,
			sources = { "caminhao" }, drops = {
				{ part = "carcaca", chance = 0.90, count = 1 }, { part = "motor", chance = 0.45, count = 1 },
				{ part = "fiacao", chance = 0.60, count = 1 } } },
		pc_velho = { name = "PC Velho", tier = 2, level = 3, cost = 80, pressValue = 30, dismantleTime = 10,
			sources = { "caminhao" }, drops = {
				{ part = "placa_mae", chance = 0.85, count = 1 }, { part = "carcaca", chance = 0.80, count = 1 },
				{ part = "bateria", chance = 0.60, count = 1 }, { part = "fiacao", chance = 0.50, count = 1 } } },
		moto_velha = { name = "Moto Velha", tier = 2, level = 5, cost = 180, pressValue = 60, dismantleTime = 14,
			sources = { "caminhao" }, drops = {
				{ part = "motor", chance = 0.70, count = 1 }, { part = "roda", chance = 0.85, count = 2 },
				{ part = "bateria", chance = 0.55, count = 1 }, { part = "banco", chance = 0.60, count = 1 },
				{ part = "escapamento", chance = 0.50, count = 1 }, { part = "carcaca", chance = 0.40, count = 1 } } },
		fusca_batido = { name = "Fusca Batido", tier = 3, level = 7, cost = 400, pressValue = 120, dismantleTime = 20,
			sources = { "caminhao" }, drops = {
				{ part = "motor", chance = 0.75, count = 1 }, { part = "roda", chance = 0.70, count = 4 },
				{ part = "bateria", chance = 0.60, count = 1 }, { part = "banco", chance = 0.65, count = 2 },
				{ part = "carcaca", chance = 0.80, count = 1 }, { part = "escapamento", chance = 0.55, count = 1 },
				{ part = "volante", chance = 0.40, count = 1 } } },
		kombi_pifada = { name = "Kombi Pifada", tier = 3, level = 10, cost = 650, pressValue = 180, dismantleTime = 24,
			sources = { "caminhao" }, drops = {
				{ part = "motor", chance = 0.70, count = 1 }, { part = "roda", chance = 0.70, count = 4 },
				{ part = "banco", chance = 0.70, count = 3 }, { part = "carcaca", chance = 0.85, count = 1 },
				{ part = "bateria", chance = 0.55, count = 1 }, { part = "volante", chance = 0.50, count = 1 },
				{ part = "fiacao", chance = 0.50, count = 1 } } },
		trator_encostado = { name = "Trator Encostado", tier = 4, level = 14, cost = 1200, pressValue = 350, dismantleTime = 30,
			sources = { "caminhao", "leilao" }, drops = {
				{ part = "motor", chance = 0.85, count = 1 }, { part = "roda", chance = 0.75, count = 4 },
				{ part = "banco", chance = 0.50, count = 1 }, { part = "escapamento", chance = 0.60, count = 1 },
				{ part = "turbina", chance = 0.15, count = 1 }, { part = "volante", chance = 0.45, count = 1 } } },
		caminhao_bau = { name = "Caminhão Baú", tier = 4, level = 18, cost = 2000, pressValue = 600, dismantleTime = 36,
			sources = { "leilao" }, drops = {
				{ part = "motor", chance = 0.80, count = 2 }, { part = "roda", chance = 0.70, count = 6 },
				{ part = "bateria", chance = 0.70, count = 2 }, { part = "carcaca", chance = 0.90, count = 1 },
				{ part = "escapamento", chance = 0.65, count = 1 }, { part = "turbina", chance = 0.20, count = 1 } } },
		helicoptero_parque = { name = "Helicóptero de Parque", tier = 5, level = 23, cost = 4000, pressValue = 1100, dismantleTime = 45,
			sources = { "leilao" }, drops = {
				{ part = "turbina", chance = 0.40, count = 1 }, { part = "motor", chance = 0.60, count = 1 },
				{ part = "placa_mae", chance = 0.55, count = 1 }, { part = "banco", chance = 0.60, count = 1 },
				{ part = "carcaca", chance = 0.85, count = 1 }, { part = "fiacao", chance = 0.70, count = 2 } } },
		foguete_sucata = { name = "Foguete de Sucata", tier = 6, level = 30, cost = 9000, pressValue = 2500, dismantleTime = 60,
			sources = { "leilao", "evento" }, drops = {
				{ part = "turbina", chance = 0.70, count = 2 }, { part = "placa_mae", chance = 0.65, count = 1 },
				{ part = "bateria", chance = 0.60, count = 2 }, { part = "carcaca", chance = 0.90, count = 2 },
				{ part = "fiacao", chance = 0.75, count = 2 } } },
	},

	-- nota = clamp(round(100 * (S.pot*wP + S.conf*wC + S.est*wE) / target), 0, 150)
	-- preco = basePrice * (0.4 + 0.012 * nota)
	Machines = {
		carrinho_rolima = { name = "Carrinho de Rolimã", level = 1, basePrice = 120, buildTime = 8,
			slots = { { part = "roda", count = 4, required = true }, { part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 1, required = false } },
			test = { kind = "ladeira", name = "Descida da Ladeira", weights = { potencia = 0.2, confiabilidade = 0.4, estilo = 0.4 }, target = 29 } },
		pc_gamer_sucata = { name = "PC Gamer de Sucata", level = 3, basePrice = 350, buildTime = 10,
			slots = { { part = "placa_mae", count = 1, required = true }, { part = "carcaca", count = 1, required = true },
				{ part = "bateria", count = 1, required = true }, { part = "banco", count = 1, required = false },
				{ part = "placa_mae", count = 1, required = false } },
			test = { kind = "benchmark", name = "Benchmark", weights = { potencia = 0.6, confiabilidade = 0.3, estilo = 0.1 }, target = 21 } },
		kart = { name = "Kart", level = 5, basePrice = 600, buildTime = 12,
			slots = { { part = "motor", count = 1, required = true }, { part = "roda", count = 4, required = true },
				{ part = "banco", count = 1, required = true }, { part = "carcaca", count = 1, required = false },
				{ part = "escapamento", count = 1, required = false } },
			test = { kind = "pista", name = "Volta na Pista", weights = { potencia = 0.5, confiabilidade = 0.3, estilo = 0.2 }, target = 34 } },
		moto_custom = { name = "Moto Custom", level = 8, basePrice = 1100, buildTime = 14,
			slots = { { part = "motor", count = 1, required = true }, { part = "roda", count = 2, required = true },
				{ part = "bateria", count = 1, required = true }, { part = "banco", count = 1, required = true },
				{ part = "carcaca", count = 1, required = true }, { part = "escapamento", count = 1, required = false },
				{ part = "volante", count = 1, required = false } },
			test = { kind = "arrancada", name = "Arrancada 0-100", weights = { potencia = 0.45, confiabilidade = 0.25, estilo = 0.3 }, target = 35 } },
		fusca_restaurado = { name = "Fusca Restaurado", level = 12, basePrice = 2600, buildTime = 20,
			slots = { { part = "motor", count = 1, required = true }, { part = "roda", count = 4, required = true },
				{ part = "bateria", count = 1, required = true }, { part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 2, required = true }, { part = "volante", count = 1, required = true },
				{ part = "escapamento", count = 1, required = false }, { part = "fiacao", count = 1, required = false } },
			test = { kind = "dinamometro_beleza", name = "Dinamômetro + Concurso de Beleza", weights = { potencia = 0.3, confiabilidade = 0.35, estilo = 0.35 }, target = 57 } },
		robo_ajudante = { name = "Robô Ajudante", level = 16, basePrice = 4000, buildTime = 22, canHire = true,
			slots = { { part = "placa_mae", count = 2, required = true }, { part = "bateria", count = 2, required = true },
				{ part = "motor", count = 1, required = true }, { part = "carcaca", count = 1, required = true },
				{ part = "fiacao", count = 2, required = true }, { part = "roda", count = 2, required = false } },
			test = { kind = "tarefas", name = "Circuito de Tarefas", weights = { potencia = 0.3, confiabilidade = 0.5, estilo = 0.2 }, target = 57 } },
		caminhonete_monstro = { name = "Caminhonete Monstro", level = 20, basePrice = 7000, buildTime = 25,
			slots = { { part = "motor", count = 1, required = true }, { part = "roda", count = 4, required = true },
				{ part = "bateria", count = 1, required = true }, { part = "carcaca", count = 1, required = true },
				{ part = "banco", count = 1, required = true }, { part = "escapamento", count = 1, required = true },
				{ part = "turbina", count = 1, required = false }, { part = "volante", count = 1, required = false } },
			test = { kind = "rampa", name = "Salto na Rampa", weights = { potencia = 0.5, confiabilidade = 0.3, estilo = 0.2 }, target = 50 } },
		foguete = { name = "Foguete", level = 28, basePrice = 18000, buildTime = 40,
			slots = { { part = "turbina", count = 3, required = true }, { part = "placa_mae", count = 1, required = true },
				{ part = "bateria", count = 2, required = true }, { part = "carcaca", count = 2, required = true },
				{ part = "fiacao", count = 2, required = true }, { part = "banco", count = 1, required = false } },
			test = { kind = "lancamento", name = "Lançamento", weights = { potencia = 0.6, confiabilidade = 0.35, estilo = 0.05 }, target = 103 } },
	},

	-- effects: multiplicadores de tempo (<1 = mais rápido); combinam multiplicando
	Tools = {
		chave_de_boca     = { name = "Chave de Boca",          level = 1,  price = 0,     effects = {} },
		lixadeira         = { name = "Lixadeira",              level = 2,  price = 350,   effects = { lixarTime = 0.6 } },
		parafusadeira     = { name = "Parafusadeira",          level = 3,  price = 500,   effects = { dismantleTime = 0.7 } },
		ima_sucata        = { name = "Ímã de Sucata",          level = 4,  price = 800,   effects = { pickupRadius = 8 } },
		pistola_pintura   = { name = "Pistola de Pintura",     level = 5,  price = 900,   effects = { pintarTime = 0.6, paintStyleBonus = 0.10 } },
		maquina_solda     = { name = "Máquina de Solda",       level = 6,  price = 1500,  effects = { soldarTime = 0.5, soldarCost = 0.5 } },
		chave_torque      = { name = "Chave de Torque",        level = 7,  price = 1200,  effects = { buildTime = 0.6, scoreBonus = 5 } },
		macarico          = { name = "Maçarico",               level = 9,  price = 2500,  effects = { dismantleTime = 0.5, dropChanceBonus = 0.05 } },
		scanner_pecas     = { name = "Scanner de Peças",       level = 12, price = 4000,  effects = { revealDrops = true } },
		detector_ouro     = { name = "Detector de Ouro Velho", level = 25, price = 25000, effects = { lendariaWeightMult = 1.5, ouroVelhoWeightMult = 2 } },
	},
}
```

**MVP mínimo:**
- Sucatas: bicicleta_enferrujada, geladeira_velha, pc_velho, moto_velha, fusca_batido.
- Peças: motor, roda, bateria, carcaca, placa_mae, banco.
- Máquinas: carrinho_rolima, pc_gamer_sucata, kart, moto_custom.

As máquinas do MVP só usam peças do MVP. Os slots opcionais escapamento e volante só aparecem quando as sucatas que os dropam são liberadas.
