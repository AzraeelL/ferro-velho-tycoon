# Ferro-Velho Tycoon 🔧

Tycoon de Roblox: você é dono de um ferro-velho. Cata sucata, **desmonta peça por peça**, conserta,
**monta máquinas encaixando cada peça**, **dá a partida**, tira nota e vende (ou expõe na vitrine).
O terreno cresce de terra batida até oficina neon.

Tudo é gerado por código (mapa, terrenos, estações, UI). Não precisa de nenhum asset pra rodar.

## Como rodar (primeira vez)

1. Instale o [Rokit](https://github.com/rojo-rbx/rokit) e, na pasta do projeto:
   ```
   rokit install
   ```
   (isso instala Rojo, Wally, Selene e StyLua nas versões do `rokit.toml`)
2. No Roblox Studio, instale o plugin do Rojo (Plugins → Manage Plugins, ou `rojo plugin install`).
3. Crie um place vazio (Baseplate), **apague a Baseplate** e salve.
4. Na pasta do projeto: `rojo serve`
5. No Studio: aba Plugins → Rojo → **Connect**.
6. Pra salvar progresso no Studio: Home → Game Settings → Security → **Enable Studio Access to API Services**.
   Sem isso o jogo roda normal, só não salva (aparece um aviso no Output).
7. Aperte Play.

Pra gerar um arquivo de place direto: `rojo build -o FerroVelhoTycoon.rbxl`

## Trabalhando em dupla

- Cada um faz `git pull` antes de começar e trabalha numa branch: `git checkout -b minha-feature`
- Antes de mandar: `stylua src` (formata) e `selene src` (procura erro)
- `git push` e abre um Pull Request no GitHub; o outro revisa
- O CI do GitHub roda StyLua + Selene + build automático em todo push

## Estrutura

```
src/
├── shared/            → ReplicatedStorage.Shared (cliente e servidor leem)
│   ├── Config/Items.luau     sucatas, peças, raridades, estados, máquinas, ferramentas
│   ├── Config/Economy.luau   botões do tycoon, preços, missões, roupas, gamepasses
│   ├── Cores.luau            paleta, raridades, fontes, tweens
│   ├── Types.luau            perfil salvo + estado que vai pro cliente
│   ├── Net.luau              remotes (lista única) + limite de requisições
│   └── Util/                 Signal, Format (R$ 1,2K)
├── server/            → ServerScriptService.Server
│   ├── init.server.luau      o único Script do servidor
│   ├── Lib/                  Blocks (monta peças), Stations (modelos das estações)
│   └── Systems/
│       ├── PlayerData        salvar/carregar (trava de sessão, retry, BindToClose)
│       ├── Session           estado da sessão (o que carrega, bancada, pilha)
│       ├── Stats             grana, XP, nível, multiplicadores, sincroniza com o cliente
│       ├── Plots             mapa, 8 terrenos, botões do tycoon
│       ├── Scrap             pilha → carregar → desmanche → prensa → caixa → Ajudante
│       ├── Workshop          conserto, montagem, partida/nota/falha, venda, vitrine
│       ├── Retention         prêmio diário, missões, curtidas
│       └── Shop              roupas, Reciclagem Total, gamepasses/produtos
└── client/            → StarterPlayerScripts.Client
    ├── init.client.luau      o único LocalScript
    ├── Util/                 UI (kit de botões/painéis), State (espelho do servidor)
    └── Controllers/          Hud, Feedback, Assembly, Panels, Prompts, Guide
```

**Regra de ouro:** o cliente só *pede*, o servidor *decide*. Grana, peças, nota e preço são calculados
no servidor. Toda ação do cliente passa por `Net.on` (com limite de requisições) e é validada.

## Balanceamento

Quer mudar preço, tempo ou chance? Quase tudo está em `src/shared/Config/Economy.luau` e
`src/shared/Config/Items.luau`. O design completo está em `docs/design/` (o `07-DECISOES.md` manda).

## Publicar

- No Creator Hub → Places → **Max Players = 8** (são 8 terrenos por servidor).
- Ative **Studio Access to API Services** e publique.

## Monetização

Os IDs em `Economy.GamePasses` e `Economy.DevProducts` estão em `0` (desligados).
Crie os passes/produtos no Creator Hub e cole os IDs lá. Não há item aleatório pago (política do Roblox).
