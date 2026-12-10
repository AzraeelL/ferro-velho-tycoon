# 06 — Retenção (Ferro-Velho Tycoon)

**Pesquisa:** o Creator Hub pede diversão "em 5 minutos ou menos", tutorial curto e um momento satisfatório ao fechar o 1º loop (D1). Para o D7, pede metas curtas e longas, variedade e social. A RoWatcher sugere: dominar o loop no D1, uma descoberta no D2-3, social no D4, streak no D5-6 e título visível no D7.
Fontes: create.roblox.com/docs/production/analytics/retention, /production/game-design/onboarding, rowatcher.com ("Day-by-Day…").

---

## 1. Primeiros 5 minutos (FTUE), sem texto
Regra: no máximo 6 palavras por balão. Quem guia é uma **seta 3D amarela pulsando** + **brilho (Highlight)** no objeto + uma trilha de pegadas no chão. Cada passo gera o evento `FTUE_Step` para medir onde o jogador desiste.

| Tempo | O que acontece |
|---|---|
| 0-5 s | Spawn no plot. A câmera faz um pan de 3 s mostrando o terreno de terra, a carroça e um **Fusca batido brilhando**. Balão: "Bora, patrão!" |
| 5-20 s | A seta aponta pro Fusca. Ao chegar perto, aparece o prompt **[E] / toque: Desmontar**. |
| 20-45 s | Desmanche guiado: só 3 peças brilham (Motor, Roda, Bateria). Cada toque tira a peça com som de "clank" e confete de ferrugem. A peça voa pro inventário com +1 na tela. |
| 45-70 s | A seta leva à **Bancada de Montagem** (já vem de graça). Os 3 slots brilham na silhueta do **Kart**. O jogador arrasta ou toca a peça e ela encaixa com "tchk". A bateria vem enferrujada: um ícone de lixa brilha e 2 toques bastam para consertar. |
| 70-100 s | **Botão gigante LIGAR** pulsando. A 1ª partida **sempre funciona** (é roteirizada): o motor ronca, sai fumaça colorida e a câmera dá um shake. |
| 100-120 s | O Kart vai sozinho pro teste e recebe a **nota 7,2/10** com estrelas animadas. **Meta: máquina ligada antes de 2 min.** |
| 2:00-2:40 | Chega o **MC Kartinho**, o primeiro NPC, e diz: "Quero esse kart!". Botão VENDER. Chove moeda: **+R$ 150** (o normal dessa máquina seria R$ 60). |
| 2:40-3:30 | A seta vai pro botão de compra no chão do tycoon: **Esteira de Sucata (R$ 100)**. A esteira começa a trazer lixo e liga a **prensa**, que dá renda passiva de R$ 2/s. |
| 3:30-4:30 | 1º upgrade: **Chave de Fenda → Parafusadeira (R$ 120)**, que desmonta 2× mais rápido. A seta aponta para a 2ª sucata (geladeira) para o jogador sentir a diferença na hora. |
| 4:30-5:00 | Abrem 3 coisas: o painel **Encomendas** (com 1 pedido do Seu Zé), as **Missões diárias** e uma **prévia bloqueada** da Oficina Nível 2 ("Falta R$ 2.000"). Fim do FTUE, com o título "Catador Novato". |

Quem já tem save pula o FTUE. Se o jogador ficar 20 s parado, a seta pisca mais forte e toca uma buzina.

## 2. Missões

### Diárias (3 por dia, sorteadas de um pool de ~20, reset 00:00 BRT)
- Fácil: "Desmonte 10 sucatas" → R$ 500 + 20 XP
- Média: "Venda 3 máquinas com nota ≥ 6" → R$ 1.500 + 1 Caixa de Peças Comum
- Difícil: "Monte uma moto com nota ≥ 8" → R$ 4.000 + 1 Caixa Rara
- Completar as 3 dá o bônus **Parafuso Dourado ×1** (moeda premium soft). Cada diária tem 1 reroll grátis por dia.

### Semanais (5 por semana, reset segunda 00:00)
Ex.: "Prense 500 kg", "Visite 3 amigos", "Complete 10 encomendas". Cada uma vale 3 Parafusos Dourados. Fazer as 5 dá uma **Caixa Épica + um cosmético da semana**.

### Árvore de Encomendas (NPCs)
Cada NPC tem uma **trilha de 5 a 8 pedidos** com exigências crescentes. Bater a nota pedida aumenta a **amizade (♥ 0-5)**. Com ♥5, o NPC destrava uma recompensa permanente.

| NPC | Personalidade | Pedidos (exemplos) | Recompensa ♥5 |
|---|---|---|---|
| **Seu Zé do Fusca** | Aposentado, conta causo, "no meu tempo…" | Fusca nota 5 → Fusca com rodas cromadas → Fusca nota 9 | Elevador hidráulico (+1 slot de montagem) |
| **Dona Cida da Geladeira** | Fofoqueira, dá bolo de fubá | Geladeira que gela → Freezer → Geladeira retrô azul | +10% em vendas de eletrodomésticos |
| **MC Kartinho** | Funkeiro, fala em rima | Kart nota 7 → Kart turbo → Kart com caixa de som | Pista de kart no plot (+nota nos testes) |
| **Tia Neide do Bazar** | Revendedora, pechincha | Lote de 20 peças boas → Ventiladores | Desconto de 15% na loja de peças |
| **Juninho Gamer** | Moleque de 12 anos | PC velho que liga → PC "gamer" com RGB | Bancada de Eletrônicos |

A trilha seguinte abre no ♥3 da anterior.

## 3. Recompensas por voltar

### Login diário (streak de 7 dias)
D1 R$ 1.000 · D2 Caixa Comum · D3 R$ 3.000 · D4 2 Parafusos Dourados · D5 Caixa Rara · D6 Boost 2× dinheiro (15 min) · **D7 Caixa Épica + peça exclusiva da semana**.
Se o jogador perder 1 dia, pode recuperar o streak com o **"Remendo"** (5 Parafusos Dourados, uma vez por ciclo), para ninguém perder tudo de uma vez. Depois do D7 volta ao D1, e o contador total aparece no perfil.

### Tempo na sessão
Uma barra no HUD dá presentes aos **5, 15, 30, 45 e 60 min**: R$, Caixa Comum, Boost 2× de 5 min, Caixa Rara, 1 Parafuso Dourado. Reseta a cada sessão e o jogador toca na caixinha para pegar.

### Ganho offline
- Prensa e funcionários geram **50% da renda passiva/s** enquanto o jogador está fora.
- Limite de **4 h**, que sobe para **8 h** com o upgrade "Vigia Noturno" (R$ 50.000) ou com o gamepass.
- Ao voltar, aparece o popup "Enquanto você dormia…" com o valor e o botão **Dobrar** (assistir ad do Rewarded Video, ou 1 Parafuso Dourado).
- O cálculo é feito no servidor com `os.time()` salvo no DataStore. O delta é limitado ao teto e nunca pode ser negativo.

## 4. Social
- **Visitar ferro-velho:** botão "Visitar" na lista do servidor. O visitante anda pelo plot só olhando (teleporte para amigo em outro servidor fica para a fase 2).
- **Curtir vitrine:** 1 curtida por visitante por plot por dia. Cada curtida dá +R$ 200 pro dono e +R$ 50 pra quem curtiu. Quem passa de 100 curtidas ganha o título "Vitrine Famosa".
- **Ranking semanal "Máquina Nota 10":** usa OrderedDataStore com a maior nota da semana, sem misturar categorias. Os top 3 ganham uma **estátua de ouro** no lobby e um título. Os top 100 ganham uma Caixa Épica. Reset na segunda.
- **Troca/presente de peças:**
  - Só entre amigos do Roblox ou jogadores com 2+ horas de jogo e conta com 7+ dias.
  - A tela de troca mostra os dois lados. **Qualquer mudança zera os dois "Aceitar"** e começa uma contagem de 5 s antes de confirmar.
  - Aviso "valor muito desigual" se um lado vale menos de 30% do outro.
  - Peças premium (de gamepass ou de evento recém-lançado) ficam **intransferíveis por 72 h**. Limite de 10 trocas e 20 presentes por dia.
  - Transação atômica no servidor (revalida posse, tira, dá, salva) com log.
  - Nada de troca com R$ (evita o "te pago depois").
- **Bônus de amigo:** +10% de renda por amigo no mesmo servidor (máximo de +30%). Convidar um amigo que entra pela 1ª vez dá a **Peça "Parceria" + R$ 5.000** para quem convidou. O convite usa SocialService:PromptGameInvite.

## 5. Eventos
**Semanais rotativos** (ciclo de 4 semanas, começam no sábado, quando o público está online):
1. **Semana do Motor**: motores valem 2× e a encomenda especial é de motor.
2. **Feirão de Sucata**: o caminhão traz 2× sucata e aparece sucata rara 3× mais.
3. **Corrida no Pátio**: ranking de tempo na pista com karts montados.
4. **Faxina Geral**: prensa 2× e missões semanais em dobro.

**Sazonais brasileiros:**
- **Arraiá do Ferro-Velho (junho):** peças decoradas com bandeirinhas, máquina-evento "Barraca de Pescaria Motorizada", **quadrilha de robôs** montados por jogadores e NPC "Compadre Tião". A moeda do evento é o Milho de Lata, trocado em loja temporária.
- **Carnaval da Sucata (fev):** montar **carro alegórico** de sucata com nota por "brilho" e votação de visitantes.
- **Natal da Reciclagem (dez):** trenó de geladeira e "Papai Noel do Lixão", que entrega presentes no login. Tem calendário do advento com 24 caixas.

## 6. Coleções e conquistas
- **Álbum de Peças** com 12 coleções de 6 a 10 peças (ex.: "Fusca Original", "Linha Branca Anos 80", "PC dos Anos 2000", "Moto Bolinha"). A versão **Rara** de uma peça pinta a figurinha de dourado.
- Completar uma coleção dá **bônus permanente**: +5% venda da categoria, +1 slot de inventário ou +3% de chance de peça rara. A coleção dourada dobra o bônus.
- **Conquistas** (com badge do Roblox nas principais): "Primeira Partida", "100 Máquinas", "Nota 10", "Amigo de Todo Mundo" (todos os NPCs com ♥5), "Magnata do Lixo" (R$ 1 milhão), "Fiel" (30 dias de streak). Cada uma libera um **título** visível em cima da cabeça, que funciona como marca de identidade pro D7.

## 7. O que precisa no código (por prioridade)
1. **DataStore do jogador**: `ftueStep`, `lastLogin`, `streak`, `lastOnline`, `missions`, `npcHearts`, `album`, `achievements`, `titles`, com session lock.
2. **FTUEController/FTUEService**: seta, Highlight e pegadas, passos validados no servidor, 1ª partida roteirizada, funil `FTUE_Step` no AnalyticsService.
3. **MissionService**: pool de diárias e semanais, sorteio com seed por dia, reset em BRT, progresso por eventos (`OnPartRemoved`, `OnMachineSold`…).
4. **RewardService**: streak de 7 dias com Remendo, presentes por tempo de sessão, ganho offline com teto e Dobrar.
5. **OrderService** (Encomendas): dados dos NPCs em módulo de config, corações, árvore de desbloqueio e diálogos curtos.
6. **AlbumService + AchievementService**: bônus permanentes aplicados no cálculo de venda (servidor), badges e títulos (BillboardGui).
7. **SocialService (interno)**: visitar plot, curtidas com limite diário, bônus de amigo, PromptGameInvite e bônus de convite.
8. **LeaderboardService**: OrderedDataStore semanal com chave `semana-AAAA-WW` e estátuas no lobby.
9. **TradeService**: requisitos, tela dupla, reset do aceite, contagem de 5 s, trava de 72 h, transação atômica, limites diários e log.
10. **EventService**: calendário em UTC-3, multiplicadores plugáveis, moeda e loja de evento, tudo por config.
