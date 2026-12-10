# 02 — Mapa e Level Design

Convenções: 1 unidade = 1 stud. Y = 0 é o topo do chão. No plot, **-Z local = frente** (portão, voltado pra praça) e **+Z local = fundos** (rua de serviço do caminhão). Preços são sugestões de ritmo; quem manda nos valores finais é o doc de economia.

## 1. Layout do servidor

```
                         N (-Z mundo)
        [P1]      [P2]      [P3]      [P4]        <- fileira norte, frente pra sul
   ======== Anel de asfalto (largura 24) ================
 RIO  ||          +-------- PRAÇA ---------+          || LIXÃO
 (-X) ||          | Loja  Ranking  Mercado |          ||  (+X)
      ||          |   [SPAWN]  Pista Com.  |          ||
   ======== Anel de asfalto ============================
        [P5]      [P6]      [P7]      [P8]        <- fileira sul, frente pra norte
                         S (+Z mundo) -> FERROVIA ABANDONADA
```

- **Plots** (120x120, centros no mundo): fileira norte Z = -230, X = -210 / -70 / 70 / 210; fileira sul Z = +230, mesmos X. Fileira sul rotacionada 180°. Vão de 20 studs entre plots (calçada + poste).
- **Praça central** (círculo raio 90 em 0,0,0):
  - `SpawnPraca`: 8 SpawnLocations em anel raio 12. No primeiro join o jogador nasce aqui e um feixe de luz aponta pro plot livre; depois de reivindicar, renasce no portão do próprio plot.
  - **Loja de Roupas "Brechó do Zé"** (-40, 0, -30): macacões, capacetes, luvas (cosmético, Robux/moeda).
  - **Painel de Ranking** (0, 0, -60): 3 telões — Mais rico, Melhor nota no dinamômetro, Mais máquinas vendidas.
  - **Mercado de Peças Raras** (40, 0, -30): estoque rotativo a cada 15 min (6 peças), compra/venda entre jogadores por cotação do servidor.
  - **Pista Comunitária** (anel interno raio 70, largura 12): qualquer máquina com nota ≥ B pode rodar; volta cronometrada vai pro ranking. Fase 2 do jogo; no lançamento é só decoração.
- **Zonas de catar sucata** (spawns de `SucataSolta`, respawn 60–120 s, máx. 25 itens por zona):
  - **Lixão Municipal** (+450, 0, 0): montanhas de lixo comum (latas, fios, PC velho). Seguro, rende pouco.
  - **Beira do Rio** (-450, 0, 0): carcaças de moto e bicicleta na margem, peças enferrujadas (+chance de bateria).
  - **Ferrovia Abandonada** (0, 0, +500): vagões tombados, trilhos; peças pesadas (motor, eixo). Raras com brilho amarelo a cada 5 min.
  - Caminho até elas: estradas de terra saindo do anel; placas "LIXÃO 300m". Carrinho de mão permite carregar 3 itens a pé.

## 2. Layout de um plot (120x120, origem no centro)

Mapa de cima (1 caractere ≈ 4 studs; `.` = caminho do jogador):

```
                 FUNDOS (Z=+60) — rua de serviço / caminhão
  +------------------------------------------------------------+
  |E [PRENSA]  [CAIXA]     [ELEVADOR]     [DINAMÔMETRO]   |P|  |
  |S (-48,40)  (-30,46)      (0,30)          (30,30)      |I|  |
  |T     .........................................        |S|  |
  |E     .                                       .        |T|  |
  |I     .   [CONSERTO]                          .        |A|  |
  |R     .    (-20,0)                            .        | |  |
  |A     .                                       .        | |  |
  |      .   [DESMANCHE]                         .        |(52,5)
  |↑     .    (-16,-28)                          .        | |  |
  |  [ENTREGA SUCATA]          [BALCÃO]    [VITRINE]      | |  |
  |    (-38,-42)                (8,-46)     (30,-42)      | |  |
  +-------------------------[PORTÃO (0,-58)]-------------------+
                 FRENTE (Z=-60) — anel / praça
```

**Caminho do jogador (horário, faixa de 8 studs no chão):** Portão → Entrega (pega item) → Desmanche → Conserto → Elevador → Dinamômetro / Pista → Balcão de pedidos ou Vitrine → Portão. A Esteira corre colada na cerca esquerda levando sucata bruta da Entrega até a Prensa sem cruzar o caminho.

**Ordem dos botões de compra** (cada botão aparece no chão ao lado de onde a estação vai nascer, só depois do anterior ser comprado):

| # | Botão | Preço | Libera |
|---|---|---|---|
| 0 | (grátis) Carroça de Entrega + Bancada de Desmanche T1 | 0 | loop básico |
| 1 | Esteira 1 | 50 | sucata bruta anda sozinha |
| 2 | Prensa | 150 | renda passiva |
| 3 | Bancada de Conserto | 400 | peças "boas" |
| 4 | **Fase 2: Cerca de arame** | 900 | caminhão de entrega T2 |
| 5 | Elevador de Montagem | 1.500 | montar máquinas |
| 6 | Balcão de Pedidos | 2.000 | clientes NPC |
| 7 | **Fase 3: Galpão** | 4.000 | slots T2 nas bancadas |
| 8 | Dinamômetro | 6.000 | nota da máquina |
| 9 | Vitrine | 9.000 | exposição + bônus de visita |
| 10 | Esteira 2 (dupla) + Prensa T2 | 12.000 | 2x renda passiva |
| 11 | **Fase 4: Oficina Neon** | 25.000 | letreiro, pista curta |
| 12 | Pista Curta | 30.000 | teste de velocidade |

Funcionários (automação) aparecem como botões extras ao lado de cada estação depois do #11.

## 3. Fases de expansão do terreno

| Fase | Visual | Muda no Model `Cenario` |
|---|---|---|
| 1. Terra batida | Chão marrom com textura de terra, sem cerca, mato nas bordas, placa de madeira torta "FERRO-VELHO" pintada à mão, carroça puxada por burrinho | `Chao_Terra`, `Placa_Madeira` |
| 2. Cerca de arame | Cerca de arame com mourões a cada 12 studs, portão de correr, chão de cascalho cinza, 2 postes de luz amarela, caminhão-baú substitui a carroça | some `Placa_Madeira`; entram `Cerca`, `Postes`, troca material do chão |
| 3. Galpão | Telhado de zinco ondulado (azul) cobrindo Z de 0 a 60, piso de concreto, pilares laranja, ventilador de teto girando (cliente), letreiro pintado "Ferro-Velho do <Nome>" | `Galpao` (telhado = 1 MeshPart) |
| 4. Oficina Neon | Fachada de tijolo na frente, **letreiro neon** com nome do jogador (SurfaceGui + material Neon piscando), piso xadrez preto/amarelo no galpão, faixa de pista pintada, cones | `Fachada`, `LetreiroNeon`, `PistaCurta` |

Troca de fase: tween de 1,5 s (peças antigas afundam, novas sobem) + partículas de poeira + som. Fase fica salva no perfil (`FaseTerreno` 1–4).

## 4. Orçamento de performance

- **Máx. 1.200 BaseParts por plot totalmente expandido** (alvo real: ~900). Mapa fixo (praça + zonas + estradas) ≤ 6.000. Total do servidor ≤ 16.000.
- Por estação: ≤ 60 parts; preferir 1–3 MeshParts (CollisionFidelity = Box, `CanTouch=false` onde não precisa).
- Itens soltos: ≤ 40 objetos de sucata/peças físicas por plot (pool reutilizado; excedente vira "pilha" visual de 1 MeshPart com contador). Esteira usa itens ancorados movidos via CFrame no cliente, servidor só conta.
- Caminho, faixas e logos = Texture/Decal, nunca parts.
- Sombras: `CastShadow=false` em tudo menor que 4 studs.
- **StreamingEnabled = true**, `StreamingTargetRadius = 320`, `StreamingMinRadius = 96`, `StreamOutBehavior = Opportunistic`.
  - Cada estação: `ModelStreamingMode = Atomic` (aparece inteira, sem botões flutuando sem bancada).
  - Model âncora do plot do dono: `ModelStreamingMode = PersistentPerPlayer` + `AddPersistentPlayer(dono)`, pra o próprio plot nunca sumir.
  - Zonas de sucata e plots vizinhos podem sair de stream; o cliente sempre usa `WaitForChild` com timeout.
- **Model âncora** = Model `Plot_N` com PrimaryPart `Origem` (part invisível 1x1x1, Anchored, CanCollide/CanQuery/CanTouch false) no centro do plot, Y = 0. Todas as estações são posicionadas por `Origem.CFrame * CFrame.new(offset)` via `PivotTo`. Cada estação também tem PrimaryPart `Raiz` (mesmas propriedades) no centro do chão dela.

## 5. Tabela pro programador

Offset = posição do pivot (`Raiz`) relativa a `Origem` do plot, em espaço local. Atributos comuns a todas: `StationType` (string), `Tier` (number, começa 1), `Comprado` (bool), `OrdemCompra` (number).

| Estação | Model | Offset (Vector3) | Tamanho (X×Y×Z) | Atributos extras |
|---|---|---|---|---|
| Portão / spawn do plot | `Portao` | (0, 0, -58) | 16×12×2 | `StationType="Portao"`, `DonoUserId` |
| Entrega de sucata | `EntregaSucata` | (-38, 0, -42) | 24×6×20 | `"Entrega"`, `IntervaloEntrega=20`, `CapacidadePilha=12` |
| Bancada de desmanche | `BancadaDesmanche` | (-16, 0, -28) | 14×5×10 | `"Desmanche"`, `TempoPorPeca=1.5` |
| Bancada de conserto | `BancadaConserto` | (-20, 0, 0) | 14×5×10 | `"Conserto"`, `ChanceSucesso=0.8` |
| Elevador de montagem | `ElevadorMontagem` | (0, 0, 30) | 16×10×20 | `"Montagem"`, `SlotsMax=6` |
| Dinamômetro | `Dinamometro` | (30, 0, 30) | 16×6×24 | `"Dinamometro"`, `TempoTeste=8` |
| Pista curta | `PistaCurta` | (52, 0, 5) | 10×1×100 | `"Pista"`, `FaseMin=4` |
| Balcão de pedidos | `BalcaoPedidos` | (8, 0, -46) | 12×6×6 | `"Pedidos"`, `PedidosSimultaneos=3` |
| Vitrine | `Vitrine` | (30, 0, -42) | 24×10×14 | `"Vitrine"`, `Slots=3` |
| Esteira 1 | `Esteira_1` | (-55, 0, -2) | 6×2×64 | `"Esteira"`, `Velocidade=6` |
| Prensa | `Prensa` | (-48, 0, 40) | 14×12×14 | `"Prensa"`, `ValorPorKg=1` |
| Caixa coletor (dinheiro da prensa) | `CaixaColetor` | (-30, 0, 46) | 6×5×6 | `"Coletor"` |
| Cenário da fase | `Cenario` | (0, 0, 0) | 120×—×120 | `FaseTerreno` (1–4) |

Botões: Model `Botao_<NomeDoModel>` com atributos `Alvo` (nome do Model), `Preco`, `OrdemCompra`, posicionado a 6 studs à frente (lado -Z) do offset do alvo. Pasta no Workspace: `Plots/Plot_1 … Plot_8`, cada um com `Origem`, `Estacoes/`, `Botoes/`, `Cenario`.
