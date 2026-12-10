# 07 — Decisões finais (o que o código segue)

Os docs 01–06 foram escritos em paralelo e divergem em alguns pontos. **Este arquivo manda.**

| Tema | Decisão |
|---|---|
| Moeda | Grana, exibida como `R$` |
| Itens, peças, raridades, estados, máquinas | Catálogo do `04-itens.md` (`src/shared/Config/Items.luau`) |
| Estados | Quebrada / Enferrujada / Usada / Boa / Nova (do 04). Quebrada não monta. |
| Conserto | Soldar → Lixar → Pintar → Retificar, uma etapa por vez (04), destravados por botões do tycoon |
| Nota | Fórmula do 04 (0–150) + partida (−5/0/+5, do 01) + Dinamômetro (+5) + Pista (+10) + Chave de Torque (+5) |
| Falha | Do 01: cada peça tem chance `0,5 × (1 − multEstado)²`; a primeira que falhar é a culpada, perde 1 estado e volta pro estoque. A 1ª partida da vida do jogador nunca falha. |
| Preço | `precoBase × (0,4 + 0,012 × nota) × multiplicadores` (04). Vitrine rende `precoBase × nota / 10.000` por segundo. |
| Botões do tycoon | Lista única em `src/shared/Config/Economy.luau` (20 botões, mistura do 01 e do 02). Posições do 02. |
| Sucata | Pilha no terreno recebe sucata sozinha (carroça → caminhão → guindaste liberam tiers maiores). Zonas do mapa (lixão, rio, ferrovia) ficam pra próxima fase. |
| Tutorial | Do 06, mas com a Bicicleta → Carrinho de Rolimã (máquina de nível 1). |
| Reciclagem Total | Do 01, custo ajustado pra 250k × 1,8^(n−1) porque a lista de botões é menor. Mantém nível e cosméticos. |
| Monetização | Do 05, sem item aleatório pago. IDs de gamepass/produto ficam em 0 até serem criados no Creator Hub. |
| Iluminação | ShadowMap (03), definida no `default.project.json`. |

## Implementado nesta primeira versão (MVP)
- 8 terrenos gerados por código, praça central, spawn
- 20 botões de tycoon com estações que surgem do chão
- Pilha de sucata → carregar → desmanche peça por peça (segurar) → estoque
- Conserto em etapas com custo e tempo
- Montagem por slots (toca na peça, toca no slot), LIGAR com minigame de timing
- Falhas com peça culpada, nota com estrelas, vender / expor na vitrine
- Prensa + esteira + caixa coletor (renda passiva) + ganho offline
- Nível/XP destravando máquinas e sucatas
- Recompensa diária (streak de 7), 3 missões diárias, curtir terreno dos outros
- Loja de macacões/capacetes, Reciclagem Total
- Gamepasses/Dev Products prontos (ProcessReceipt idempotente)

## Próximas fases
Zonas de catar sucata no mapa, Encomendas dos NPCs (Seu Zé, Dona Cida…), funcionários Mecânico/Vendedor/Montador,
ranking semanal, troca entre jogadores, eventos sazonais, álbum de coleções, efeitos de falha específicos por slot, sons.
