# 01 — Mecânicas e Economia

Referências que pesquisei (só como inspiração): nos simuladores de montar PC, o que agrada é o detalhe físico de encaixar cada peça, o **ventilador girando quando aperta o botão de ligar**, o benchmark com nota (que ninguém leva a sério, mas dá prazer de ver) e **descobrir o defeito pela mensagem de erro e consertar**. Car Dealership Tycoon tem o loop comprar barato → vender com lucro → reinvestir, e cada nível de showroom libera carros mais caros. Restaurant Tycoon 2 tem funcionários que automatizam, uma nota por estrelas e tiers de qualidade (prata/ouro) que pagam mais. Daqui tiramos: encaixe com "clunk", teste com nota visível, falha que se diagnostica, tiers de máquina e funcionários.

Moeda: **Grana ($)**. Toda interação é feita por **ProximityPrompt** (no celular vira um botão de toque) e abre no máximo **um minigame de 1,5 a 3s**. Nada de arrastar no espaço 3D.

---

## 1. Loop principal

| # | Estação | Interação do jogador | Tempo |
|---|---|---|---|
| 1 | **Pilha de Sucata** | Prompt "Pegar" (segurar 0,5s). O avatar carrega 1 item (com o upgrade Carrinho de Mão, 3). O item é sorteado da tabela do tier liberado (Rádio, PC, Moto…). | 2s + caminhada |
| 2 | **Bancada de Desmanche** | Prompt "Colocar". O item aparece com as peças **contornadas**, e cada peça tem um prompt próprio. Minigame **Desparafusar**: segurar o botão por 1,5s enquanto um anel enche. A peça pula da máquina com física, gira e mostra o **estado com cor e som** (cinza Quebrada / laranja Enferrujada / verde Boa / dourado Brilhante). O sorteio do estado acontece aqui, e é o momento de surpresa. | ~2s por peça |
| 3 | **Bancada de Conserto** | Escolhe uma peça do inventário. **Lixa** (Enferrujada→Boa): tocar rápido 8 vezes em 2s. **Solda** (Quebrada→Boa): barra de timing com ponteiro indo e vindo, tocar na zona verde (3 tentativas). Acertar a faixa dourada dá Restaurada. **Pintura** (Boa→Restaurada): segurar por 2s. | 2–3s |
| 4 | **Bancada/Elevador de Montagem** | Prompt "Montar Rádio/Moto/…". Aparece a máquina-esqueleto com **slots holograma** piscando. Abre um painel inferior com cards das peças (ViewportFrame). O jogador **toca no card e depois no slot** (ou arrasta, se for PC). Só os slots compatíveis acendem. A peça voa até o slot (tween de 0,3s) e encaixa com "CLUNK", partícula e tremidinha de câmera. | ~1s por peça |
| 5 | **Tomada/Dinamômetro/Pista** | Botão grande **"DAR PARTIDA"**. Minigame de partida com o ponteiro de um medidor oscilando: tocar no verde dá +5 na nota, no amarelo dá 0, no vermelho dá −5. Depois vem a animação do resultado (3s) e a **nota aparece em placar gigante** com estrelas. | 4–5s |
| 6 | **Venda / Vitrine** | Prompt "Vender agora" paga o preço na hora. Prompt "Expor" põe na vitrine, onde um cliente NPC chega em 30–60s e paga **+25%**. Na **Placa de Pedidos** aparecem 3 pedidos rotativos (ex.: "Moto ⭐4+") que pagam **+50%**. | 1s |

As peças que sobram ficam no **Estoque** (20 espaços; a Prateleira aumenta para 50). Uma peça indesejada pode ser jogada na Prensa (vale como sucata).

---

## 2. Regras de montagem

### Máquinas (tiers)
| Máquina | Slots (peso na nota) | Preço base |
|---|---|---|
| Rádio Velho | Carcaça(1), Placa(2), Alto-falante(1) | $40 |
| PC Velho | Gabinete(1), Placa-mãe(2), Fonte(2), HD(1) | $120 |
| Moto | Quadro(1), Motor(3), Rodas(2), Bateria(1), Escapamento(1) | $400 |
| Carro Popular | Carroceria(1), Motor(3), Rodas(2), Bateria(1), Câmbio(2), Escapamento(1) | $1.500 |
| Caminhonete | igual ao Carro + Caçamba(1) | $6.000 |
| Trator Tunado | Chassi(1), Motor V8(3), Rodas Gigantes(2), Bateria(1), Câmbio(2), Turbo(2) | $25.000 |

Peças são **por tipo e por tier**: um "Motor de Moto" não entra no Carro. Uma máquina só pode ser testada com todos os slots cheios.

### Qualidade da peça (Q)
| Estado | Q | Chance no desmanche |
|---|---|---|
| Quebrada | 0,2 | 25% |
| Enferrujada | 0,5 | 40% |
| Boa | 0,8 | 30% |
| Brilhante | 1,2 | 5% |
| Restaurada (só pelo conserto) | 1,0 | — |
| Pintada (bônus da cabine, sobre Restaurada) | 1,1 | — |

### Fórmulas
```
NotaBase = 100 × Σ(peso_i × Q_i) / Σ(peso_i)
Nota     = clamp(NotaBase + bônusPartida(−5/0/+5) + bônusEstação, 0, 130)
Estrelas: <40 ★ | 40–59 ★★ | 60–79 ★★★ | 80–94 ★★★★ | ≥95 ★★★★★
Preço    = PreçoBase × (0,3 + 0,9 × Nota/100) × MultRebirth × MultVenda
MultVenda: vender agora 1,0 | vitrine 1,25 | pedido 1,5
```
Exemplos: nota 100 dá 1,2× o preço base, nota 50 dá 0,75× e nota 130 dá 1,47×. Os bônus de estação valem a partir do Dinamômetro (+5) e da Pista de Teste (+10).

### Chance de falha (rolada no servidor ao dar partida)
- Peça **Quebrada** (Q 0,2) num slot: **falha garantida** nessa peça.
- Outra peça: `chanceFalha_i = 0,5 × (1 − Q_i)²`. Enferrujada dá 12,5%, Boa dá 2%, Restaurada ou melhor dá 0%.
- Rola por slot, e a primeira peça que falhar é "a culpada".

---

## 3. Falhas divertidas

Cada tipo de slot tem a sua animação (3s, só cosmética, sem dano ao avatar):

| Slot | Falha |
|---|---|
| Motor | Tosse, fumaça preta em nuvem e a máquina pula 3 vezes |
| Bateria | Faíscas, as luzes piscam e tudo apaga com o som "pfff" |
| Rodas | Uma roda se solta e sai rolando pelo terreno (dá pra pegar de volta) |
| Câmbio | **O carro anda de ré** devagar com buzina de caminhão de lixo |
| Escapamento | "POW!" de desenho animado, e o rosto do avatar fica com fuligem (decal de 5s) |
| Carroceria/Quadro/Gabinete | **Explosão cartoon**: as peças voam pra cima e caem de volta no lugar |
| Placa/Placa-mãe | Tela azul com "ERRO 404 PARAFUSO" |
| Alto-falante | Toca uma música chiada e engraçada |

**Como o jogador descobre a peça culpada:** ela fica **piscando em vermelho** com um ícone "!" e um balão de texto ("O motor engasgou!"). Ela **perde um nível** de estado e volta para o estoque. O resto da máquina **continua montado**, então o jogador só troca essa peça e testa de novo. Uma falha nunca custa Grana, só tempo. Upgrade tardio, a **Lanterna de Diagnóstico**: antes do teste, mostra a % de falha em cada slot.

---

## 4. Camada tycoon passiva

| Sistema | O que faz | Destrava |
|---|---|---|
| Prensa Manual | O jogador joga sucata bruta ou peças indesejadas e recebe $3 por bloco | Botão 5 |
| Esteira 1 | Leva a pilha até a prensa sozinha: 1 bloco a cada 4s, $45/min | Botão 9 |
| Caminhão de Entrega | Despeja 1 item na pilha a cada 20s | Botão 12 |
| Ajudante (NPC) | Desmancha sozinho 1 item a cada 15s e manda as peças pro estoque | Botão 13 |
| Prensa Hidráulica + Esteira 2 | $6/bloco, 1 bloco a cada 2s: $180/min | Botão 16 |
| Mecânico (NPC) | Conserta 1 peça a cada 10s (só leva até Boa) | Botão 18 |
| Vendedor (NPC) | Vende a vitrine sozinho, sem esperar o cliente | Botão 23 |
| Montador (NPC) | Monta e testa sozinho a melhor máquina possível com o estoque, com **−10 na nota** (o manual sempre vale mais) | Botão 25 |

A regra de ouro é que **o NPC nunca chega à nota máxima**, porque a nota alta vem das mãos do jogador.

---

## 5. Economia

**Dinheiro inicial: $25.** A Carroça e a Pilha de Sucata já vêm grátis.

### Botões de tycoon (em ordem, cada um aparece quando o anterior é comprado)
| # | Botão | Preço |
|---|---|---|
| 1 | Bancada de Desmanche | $25 |
| 2 | Bancada de Montagem (Rádio) | $60 |
| 3 | Tomada de Teste | $100 |
| 4 | Carrinho de Mão (carrega 3) | $150 |
| 5 | Prensa Manual | $150 |
| 6 | Cerca + Portão | $200 |
| 7 | Vitrine Pequena (2 vagas) | $300 |
| 8 | Bancada de Conserto: Lixa | $400 |
| 9 | Esteira 1 | $600 |
| 10 | Planta: PC Velho | $900 |
| 11 | Ferro de Solda | $1.200 |
| 12 | Caminhão de Entrega | $1.800 |
| 13 | Ajudante | $2.500 |
| 14 | Elevador de Moto (libera Moto) | $3.500 |
| 15 | Dinamômetro (+5 na nota) | $5.000 |
| 16 | Prensa Hidráulica + Esteira 2 | $7.500 |
| 17 | Cabine de Pintura | $10.000 |
| 18 | Mecânico | $14.000 |
| 19 | Expansão do Terreno 1 | $20.000 |
| 20 | Vitrine Grande (6 vagas) + Placa de Pedidos | $28.000 |
| 21 | Elevador Automotivo (libera Carro) | $40.000 |
| 22 | Pista de Teste (+10 na nota) | $55.000 |
| 23 | Vendedor | $75.000 |
| 24 | Guindaste Magnético (caminhão traz 2×) | $100.000 |
| 25 | Montador | $140.000 |
| 26+ | Prateleira $160k · Caminhonete $200k · Lanterna de Diagnóstico $250k · Expansão 2 $350k · Trator $600k | — |

Os 25 primeiros somam cerca de **$506k**.

### Renda-alvo (para balanceamento, com o jogador ativo)
| Tempo de jogo | Situação | Renda |
|---|---|---|
| 5 min | Rádio manual, botões 1–6 | ~$60/min |
| 30 min | PC + Esteira + Caminhão, botões ~12–13 | ~$400/min |
| 2 h | Moto automatizada + Carro manual, botões ~20–21 | ~$2.500/min |
| 10 h | 3ª–4ª Reciclagem, Caminhonete/Trator | ~$35.000/min |

Quando estiver AFK, a renda é a da prensa + funcionários, o que dá **~30–40% da renda ativa**.

### Rebirth: "Reciclagem Total"
- Requisito: ter o botão 25 e pagar `Custo(n) = $500.000 × 1,8^(n−1)` (n = número desta reciclagem).
- Zera Grana, botões e estoque. Mantém a Reciclagem, os gamepasses e os cosméticos.
- `MultRebirth = 1 + 0,5 × n`, aplicado em toda venda e na prensa.
- Também dá **1 Parafuso de Ouro** por reciclagem, para uma árvore de perks permanentes (ex.: começar com $1.000, +5% de chance de Brilhante, Ajudante 20% mais rápido).
- Ritmo esperado: R1 por volta de 3h, R2 por volta de 5h, R3 por volta de 7,5h, R4 por volta de 10h. Os botões têm sempre o mesmo preço, então cada nova corrida até o botão 25 é mais rápida.

---

## 6. O que o programador precisa implementar (por prioridade)

**MVP (jogável com o Rádio)**
1. `PlotService`: atribuir um dos 8 plots a cada jogador e criar a pasta do terreno. StreamingEnabled ligado.
2. `DataService`: Grana, botões comprados, estoque, Reciclagem e Parafusos (com session lock e autosave).
3. `TycoonButtonService`: botões em sequência a partir de uma tabela de config com os preços acima. Compra validada no servidor.
4. `ItemConfig` (módulo compartilhado): máquinas, slots, pesos, preços base, Q dos estados e chances de sorteio.
5. `ScrapService`: pilha, "Pegar" e carregar (servidor rastreia o que o jogador carrega).
6. `DisassemblyService`: sorteio de estado **no servidor**. O cliente só toca o minigame e confirma.
7. `AssemblyService`: encaixe em slot com validação de compatibilidade. UI de cards "toque no card → toque no slot".
8. `TestService`: cálculo da nota, rolagem de falha e escolha da culpada no servidor. O cliente toca as animações.
9. `SellService`: vender agora / expor. Fórmula de preço no servidor.
10. Minigames no cliente (segurar, tocar rápido, timing). O servidor aceita só o **resultado** (sucesso / perfeito), com rate limit e um tempo mínimo plausível.

**Fase 2**
11. Prensa + Esteiras (dropper clássico, sem física pesada: bloco com tween).
12. Conserto (Lixa, Solda, Pintura).
13. Tiers PC → Moto → Carro e os slots novos.
14. Animações de falha por tipo de slot (8 efeitos reaproveitáveis).
15. Vitrine com cliente NPC + Placa de Pedidos.

**Fase 3**
16. NPCs: Ajudante, Mecânico, Vendedor, Montador (loops de servidor com timer, NPC só visual).
17. Caminhão de Entrega e Guindaste.
18. Reciclagem Total + árvore de Parafusos de Ouro.
19. Botões 26+, Lanterna de Diagnóstico, gamepasses (Carrinho 2×, Auto-coletar).
