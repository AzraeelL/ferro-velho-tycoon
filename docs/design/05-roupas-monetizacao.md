# 05 — Roupas, cosméticos e monetização

**Princípio:** o público tem de 9 a 16 anos. Robux compra **conforto e estilo**, nunca vitória. Regras fixas:
- **Nenhum item aleatório pago.** Nada de caixa, roleta ou ovo comprado com Robux, nem com moeda que se compra com Robux. Pela [política de itens aleatórios pagos](https://create.roblox.com/docs/production/monetization/paid-random-items), isso exigiria odds em %, um caminho alternativo para usuários com `ArePaidRandomItemsRestricted` e tela de detalhes. Não vamos ter nada disso. Recompensa aleatória só quando for **ganha jogando** (ex.: drop raro no desmanche), que dispensa divulgar as odds.
- Sem troca de itens entre jogadores (dispensa a checagem `IsPaidItemTradingAllowed`).
- Tudo que se compra com Robux é cosmético ou **conveniência com teto**. Boost de renda é no máximo ×1,5 e não acumula com outros.
- Moeda: **Grana ($)**. Não existe moeda premium.

Referência de mercado: tycoons grandes vendem 2x Cash (~199 R$) e Auto Collect (~299 R$) ([War Tycoon](https://www.sportskeeda.com/roblox-news/7-best-roblox-war-tycoon-gamepasses-to-use-august-2024)), e Restaurant Tycoon 3 vende passes de construção (limite 2x, construção livre) e pacotes de dinheiro de 99 a 1.499 R$ ([RT3](https://rt3.fandom.com/wiki/Shop)). Na própria comunidade, há quem avise que [passes de renda dobrada afastam os jogadores](https://devforum.roblox.com/t/monetization-ideas-for-my-tycoon-game/3048249). Por isso o nosso teto é ×1,5.

---

## 1. Roupas do avatar (Vestiário do Ferro-Velho)

O Vestiário fica num armário no terreno. As peças são **feitas no próprio jogo**: MeshParts/Parts em `ServerStorage/Cosmeticos/Avatar`, sem asset de catálogo de terceiros.

| # | Item | Slot | Como ganha |
|---|---|---|---|
| 1 | Macacão Azul Básico | Macacão | Inicial |
| 2 | Macacão Laranja Sinalização | Macacão | $5.000 |
| 3 | Macacão Verde Militar | Macacão | Nível 10 |
| 4 | Macacão Graxa Total (manchado) | Macacão | Conquista: desmontar 100 carros |
| 5 | Macacão Cromado | Macacão | Nível 50 |
| 6 | Capacete Amarelo de Obra | Cabeça | $2.500 |
| 7 | Capacete com Lanterna (a luz funciona) | Cabeça | Conquista: montar 25 máquinas |
| 8 | Boné Virado "Sucata Boss" | Cabeça | Evento: Semana da Reciclagem |
| 9 | Óculos de Solda Clássico | Rosto | Conquista: 50 soldas na bancada |
| 10 | Máscara de Solda Chamas | Rosto | Nível 30 |
| 11 | Luvas de Couro | Mãos | $3.000 |
| 12 | Luvas Neon | Mãos | Pacote Estilo Oficina (Robux) |
| 13 | Mochila de Ferramentas | Costas | $8.000 |
| 14 | Mochila Jato de Escapamento (fumacinha) | Costas | Nível 40 |
| 15 | Mochila Ímã Gigante | Costas | Evento: Natal Enferrujado |
| 16 | Aura Faíscas de Solda | Aura | Conquista: nota S no dinamômetro |
| 17 | Aura Fumaça Preta | Aura | Pacote Estilo Oficina (Robux) |
| 18 | Aura Engrenagens Girando | Aura | Nível 75 / Rebirth 1 |
| 19 | Aura Arco-Íris de Óleo | Aura | Evento: Aniversário do jogo |

Os slots são Macacão, Cabeça, Rosto, Mãos, Costas e Aura, com um item por slot.

**Como aplicar no avatar (servidor, a cada `CharacterAdded`):**
- **Macacão:** a gente sobe nossos próprios templates `Shirt`/`Pants`, que são poucos (macacão branco com sombra e bolsos). A cor vem de `BodyColors` (Torso/Braços/Pernas = cor do macacão) e de um `Color3` aplicado nas Parts. Assim, 1 template rende N cores.
- **Acessórios:** `Accessory` criado no jogo com `Handle` + `Attachment` de nome padrão (`HatAttachment`, `FaceFrontAttachment`, `BodyBackAttachment`, `LeftGripAttachment`). Clona e chama `Humanoid:AddAccessory()`. Funciona em R15 e R6.
- **Auras:** `ParticleEmitter` (máx. 15 partículas/s, pensado para celular) preso ao `HumanoidRootPart`. Opção "Esconder auras dos outros" no menu.
- Antes de aplicar, remove os acessórios com a tag `FV_Cosmetico`, sem tocar nos itens que o jogador já usa no avatar. O toggle "Usar meu avatar" desliga o macacão.

## 2. Cosméticos do terreno

| Categoria | Opções | Como ganha |
|---|---|---|
| Cor da cerca | 12 cores (inicial: madeira crua) | $1.000 cada. A cor Neon Pulsante vem com o Pacote Estilo |
| Tipo de cerca | Madeira, Tela, Pneus Empilhados, Carcaças de Carro | Nível 5 / 20 / 35 (Carcaças no Nível 60) |
| Letreiro neon com nome | Fica no portão e mostra o `DisplayName` filtrado. 8 cores, 3 fontes, piscar on/off | Letreiro simples grátis. Neon: $15.000 ou gamepass Letreiro VIP |
| Pintura das máquinas | 16 cores sólidas + 4 padrões (chamas, listras, camuflado, ferrugem chique) | Sólidas: $500. Padrões: conquistas. A pintura não muda a nota no dinamômetro |
| Mascote: **Ferrugem**, o cachorro do ferro-velho | Vira-lata caramelo que segue o jogador e late quando chega caminhão de sucata | Grátis no tutorial (Nível 3) |
| Roupinhas do Ferrugem | Coleira de corrente, capacetinho, óculos de solda, lenço | $2.000 a $6.000 / evento |
| Raças extras | Dálmata Bombeiro, Rottweiler Segurança, Robô-Cão de Sucata | Nível 25 / conquista / gamepass |

O Ferrugem é **só visual**: não coleta nem dá bônus. O texto do letreiro passa por `TextService:FilterStringAsync` (`GetNonChatStringForBroadcastAsync`). Se o filtro falhar, mostra "Ferro-Velho do Jogador".

## 3. Gamepasses (compra única)

| Gamepass | R$ | Efeito | Por que não quebra |
|---|---|---|---|
| **Coleta Automática** | 249 | O dinheiro da prensa cai direto no saldo, sem precisar andar até o coletor | Só tira a caminhada. A renda é a mesma |
| **Bolso Fundo** | 149 | Carrega 2× mais sucata no inventário quando sai catando no mapa (20 → 40) | O gargalo continua sendo desmontar e montar |
| **Grana ×1,5** | 299 | +50% na venda de máquinas e na prensa | Teto declarado. Não acumula com eventos. O ranking mostra o progresso por "máquinas montadas", não por grana |
| **Letreiro VIP + Tag** | 99 | Letreiro neon animado, tag `[VIP]` no chat e um tom dourado exclusivo | 100% visual |
| **Pacote Estilo Oficina** | 199 | Luvas Neon, Aura Fumaça Preta, cerca Neon Pulsante e 4 cores de pintura exclusivas | 100% visual |
| **Ferrugem Robô** | 149 | Raça Robô-Cão para o mascote, com olhos de LED | 100% visual |
| **Bancada Extra** | 349 | +1 bancada de desmanche (2 em vez de 1) no terreno | Quem não compra libera a 2ª bancada no Nível 25 por $250.000. O pass só adianta |

## 4. Dev Products (consumíveis)

| Produto | R$ | Efeito | Limite |
|---|---|---|---|
| **Caminhão de Sucata Agora** | 25 | Entrega imediata de 1 carga de sucata comum (escolhida, não aleatória) | Máx. 5/dia |
| **Turbo da Prensa 15 min** | 49 | A prensa trabalha 2× mais rápido por 15 min | Não acumula. Só um ativo por vez |
| **Pacote de Grana P / M / G** | 49 / 149 / 399 | $ igual a ~10 / 35 / 100 min de renda do nível atual (`renda/min × fator`) | Escala com o nível, pra nunca pular metade do jogo |
| **Gorjeta pro Dev** | 10 | Só um obrigado e a conquista "Apoiador" | — |

Quantidades **fixas e mostradas antes da compra**. Nenhum sorteio.

## 5. O que precisa no código

**Módulos:** `MonetizacaoService` (server), `CosmeticoService` (server), `Shared/CatalogoCosmeticos.luau` (tabela de dados com `id`, `slot`, `fonte`, `preco`, `requisito`) e `Shared/Produtos.luau` (IDs de pass e produto).

**ProcessReceipt idempotente:**
```lua
MarketplaceService.ProcessReceipt = function(info)
  local perfil = Perfis:Get(info.PlayerId)          -- perfil carregado e com session lock
  if not perfil then return Enum.ProductPurchaseDecision.NotProcessedYet end
  if perfil.Data.Recibos[info.PurchaseId] then        -- já entregue
    return Enum.ProductPurchaseDecision.PurchaseGranted end
  local handler = Handlers[info.ProductId]
  if not handler or not handler(perfil, info) then
    return Enum.ProductPurchaseDecision.NotProcessedYet end
  perfil.Data.Recibos[info.PurchaseId] = os.time()   -- marca junto da entrega
  local ok = Perfis:SalvarAgora(info.PlayerId)       -- salva ANTES de confirmar
  return ok and Enum.ProductPurchaseDecision.PurchaseGranted
             or Enum.ProductPurchaseDecision.NotProcessedYet
end
```
- Uma única função `ProcessReceipt` no jogo todo. Guarda os últimos 100 `PurchaseId` (FIFO) para o perfil não crescer.
- Handlers só mexem no perfil do servidor e nunca confiam em dado do cliente. Limites diários (5 caminhões) são checados **antes** do prompt. Dentro do handler, se o limite estourar, entrega mesmo assim, porque o Robux já foi pago.

**Checagem de gamepass:**
- No `PlayerAdded`: `pcall(UserOwnsGamePassAsync)` com 3 tentativas, e o resultado vai para o cache `Passes[userId][passId]`.
- `PromptGamePassPurchaseFinished` (com `wasPurchased`) ativa o pass na hora, sem precisar reentrar.
- O efeito é lido **sempre** do cache no servidor (ex.: `Economia.multiplicador(player)` → 1,5 ou 1).
- Se a API falhar, assume que o jogador não tem e tenta de novo em 60 s.

**Cosméticos no perfil (DataStore com session lock e versão do schema):**
```lua
Cosmeticos = {
  Possuidos = { ["macacao_laranja"] = true, ... },     -- set por id
  Equipados = { Macacao="macacao_laranja", Cabeca=nil, Rosto=nil, Maos=nil, Costas=nil, Aura=nil },
  Terreno   = { CorCerca="neon_pulsante", TipoCerca="pneus", Letreiro={texto="", cor="ciano", fonte=2, pisca=true} },
  Maquinas  = { [maquinaId] = "chamas" },
  Mascote   = { raca="ferrugem", roupas={coleira=true}, equipada="coleira" },
},
Recibos = {}, LimitesDiarios = { dia=0, caminhoes=0 },
```
- Itens vindos de gamepass **não ficam salvos** em `Possuidos`: são derivados do pass no login, e um reembolso remove o item.
- O Remote `EquiparCosmetico(slot, id)` valida o tipo, o slot e a posse, com rate limit de 4/s, e depois reaplica no personagem.
- Ao comprar com $, a validação (preço, requisito, saldo) é atômica no servidor.
- O cliente recebe `Possuidos`/`Equipados` só para montar a UI do Vestiário.
