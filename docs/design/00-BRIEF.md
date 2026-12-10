# Ferro-Velho Tycoon — Brief do jogo

## Pitch
Tycoon de Roblox, público brasileiro (PT-BR), 9 a 16 anos principalmente. O jogador é dono de um ferro-velho
que começa como um terreno de terra com uma carroça e cresce até virar uma oficina/megaferro-velho.

## Gancho principal (inspirado nos tycoons de "montar PC")
Nos tycoons de PC que fazem sucesso, o jogador **fisicamente** compra peças, encaixa cada uma no gabinete,
liga, testa e vê o resultado. Queremos essa sensação tátil, adaptada ao ferro-velho:

1. **Coletar sucata** – chega lixo no terreno (caminhão de entrega, esteira, ou o jogador sai catando no mapa).
2. **Desmontar** – na bancada de desmanche o jogador tira peça por peça de um carro batido, geladeira, PC velho, moto…
3. **Triar / consertar** – peças saem com estado (enferrujada, quebrada, boa). Bancada de conserto: lixar, soldar, pintar.
4. **Montar** – no elevador/bancada de montagem, encaixa as peças nos slots (motor, rodas, bateria, carcaça…) de uma máquina.
5. **Ligar e testar** – dá partida, a máquina liga (ou falha, solta fumaça) e vai pro dinamômetro / pista de teste, gerando uma nota.
6. **Vender ou expor** – vende pra clientes NPC (pedidos) ou expõe na vitrine do terreno.
7. **Reinvestir** – compra ferramentas, bancadas, esteiras, funcionários (automação), expande o terreno.

Sucata bruta também pode ir pra **prensa** e virar dinheiro passivo (camada tycoon clássica de dropper/esteira).

## Restrições técnicas
- Rojo + VS Code, Luau `--!strict`, servidor autoritativo (cliente nunca decide dinheiro/peças).
- Tudo em módulos; um Script de servidor e um LocalScript de cliente.
- Precisa rodar bem em celular (maioria do público). Poucas partes por plot, StreamingEnabled.
- Visual: estilo em blocos, colorido e chamativo (mesma pegada de um canal de TikTok "Mundo em Blocos").
- Servidor com ~6 a 8 plots (um por jogador).

## Formato de entrega dos agentes
Cada agente escreve UM arquivo markdown em `docs/design/` com conteúdo concreto e implementável:
nomes em PT-BR, números (preços, tempos, multiplicadores), listas, e o que precisa existir no código.
Nada de texto genérico. Pense como um designer de jogo que vai entregar pra um programador amanhã.
