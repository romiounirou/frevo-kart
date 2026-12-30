# Jogo pela internet: previsão

Situação em 30/12/2026. O jogo em rede local está pronto na versão 1.8. Este texto diz como levar as mesmas salas para a internet gastando o mínimo.

## Resumo

- **Recomendação:** o aparelho de um jogador continua sendo o dono da sala, como já é na rede local, e nenhum servidor de corrida é alugado. A internet entra só para apresentar os aparelhos uns aos outros (Cloudflare Workers) e para repassar os dados de quem não consegue ligação direta (TURN da Cloudflare). **Custo esperado: US$ 0 por mês** até 1.000 GB repassados, e US$ 0,05 por GB depois disso.
- **Vercel:** não serve para a corrida. Serve para o site do jogo e para uma lista de salas.
- **A sua máquina:** boa para testar com amigos e já funciona hoje, sem programar mais nada. Como serviço aberto a todos, depende de ela ficar ligada, da internet da casa e do provedor.
- **O que falta programar:** a troca do fio (`scripts/tomada.gd`), o serviço de códigos de sala e uma tela a mais. A corrida, o placar e as salas não mudam.

## O que já funciona hoje

| Situação | Como |
|---|---|
| Todos no mesmo Wi-Fi | Uma pessoa abre a sala e ela aparece sozinha para os outros |
| Sem Wi-Fi | Um celular liga o roteador (ponto de acesso) e os outros entram nele. Não gasta internet |
| Rede que não deixa procurar | Digita-se o endereço que aparece na tela do dono, como `192.168.0.12:24810` |
| Pela internet, com porta aberta | O dono libera a porta UDP 24810 no roteador da casa e passa o IP público. Os outros digitam |

No último caso o provedor precisa entregar um IP que se alcance de fora. Muitos não entregam: usam CGNAT, em que várias casas dividem um endereço só, e aí abrir a porta no roteador não adianta. O jogo também aceita nome no lugar do número (DDNS) e IPv6 entre colchetes.

## Por que não alugar um servidor de corrida

Um servidor dedicado roda o jogo inteiro, sem tela, para cada sala. Medido aqui, cada sala ocupa cerca de 800 MB de memória e um terço de um núcleo. O servidor mais barato do Brasil na lista abaixo tem 512 MB: não cabe nem uma sala.

Com o dono da sala no aparelho de um jogador, esse custo some. O preço é outro: se o dono sai, a sala acaba, e quem estiver longe dele sente a distância. Entre pessoas da mesma região, a corrida se sustenta bem. Nos testes com 80 ms de atraso, 30 ms de tremida e 3% de perda, os karts dos outros apareceram a menos de meio metro do lugar certo em 95% do tempo e o placar saiu igual em todos os aparelhos.

## As opções, lado a lado

| Opção | Serve para | Custo por mês | Limite | Principal problema |
|---|---|---|---|---|
| **Dono no aparelho, WebRTC e Cloudflare** | Tudo | US$ 0; US$ 0,05 por GB depois de 1.000 GB | Cerca de 12.600 horas de convidado repassadas | Escrever o serviço de códigos; o TURN pode pedir cartão |
| Dono no aparelho e Epic Online Services | Tudo | US$ 0 | Cotas por serviço | Depende de um componente de terceiros recente |
| AWS Lightsail, São Paulo | Repassador | US$ 5 | 512 MB de memória e 0,5 TB contados nos dois sentidos | US$ 0,15 por GB além disso; é mais uma máquina para cuidar |
| Magalu Cloud, Fortaleza | Repassador | R$ 34,99 | 1 GB de memória | Preço do tráfego pouco claro |
| Oracle, sempre grátis | Repassador | US$ 0 | 2 núcleos, 12 GB, 10 TB | Há relatos de falta de vaga; máquina parada é tomada de volta |
| Vercel, plano grátis | Lista de salas | US$ 0 | Conexão cai em 300 s | Só uso não comercial; sem UDP |
| **A sua máquina** | Testes | Energia | Só enquanto estiver ligada | CGNAT, quedas de luz e de internet, IP da casa exposto |

## Vercel

O jogo conversa por UDP, que entrega depressa e não para tudo quando um pacote se perde. Não achei página da Vercel que documente receber UDP. O caminho seria WebSocket, que ela aceita nas Functions, mas a conexão cai em 300 segundos no plano grátis (800 no Pro, de US$ 20) e todo pacote perdido segura os seguintes. Uma corrida e a espera na sala já passam desse tempo.

O plano grátis também é só para uso não comercial. Se o jogo for vendido, é preciso o Pro.

Onde ela serve: site do jogo, página de download e lista de salas abertas. O serviço de códigos descrito abaixo também caberia nela, com o Redis grátis da Upstash guardando as salas. O problema é a espera: o aparelho do dono teria de perguntar sem parar se chegou alguém e, a uma pergunta por segundo, o milhão de chamadas do plano grátis acaba em 280 horas de sala por mês. Na Cloudflare a conexão do dono fica aberta e dormindo, sem gastar.

## A sua máquina

Dá para usar de três jeitos:

1. **Como dono da sala.** Abra a porta UDP 24810 no roteador, passe o seu IP público e jogue. Funciona hoje. Quem abre a sala também corre: não há um modo servidor sem ninguém ao volante.
2. **Com um túnel.** O playit.gg tem plano grátis com 4 portas UDP e dispensa abrir a porta. Os dados dão a volta pelo servidor deles, e escolher São Paulo custa US$ 5 por mês.
3. **Com rede privada.** Tailscale (6 pessoas grátis) ou ZeroTier (10 aparelhos) põem todos numa mesma rede. Cada jogador precisa instalar o programa.

Como serviço para o público, não recomendo: a sala de todo mundo cai quando faltar luz ou internet na sua casa, e o endereço dela fica à vista.

## Como vai funcionar

1. O dono abre a sala e recebe um código curto.
2. O convidado digita o código. O serviço troca os endereços dos dois e sai da conversa.
3. Os aparelhos tentam se ligar direto. Um estudo de 2026 mediu 70% de sucesso; o resto passa pelo repassador.
4. Daí em diante é a mesma sala da rede local: mesmas mensagens, mesmo placar.

No código, `scripts/tomada.gd` é a única peça que sabe o que é um endereço de rede. A versão da internet é outra classe com as mesmas funções (`serve`, `bate`, `paciencia`, `mudo`, `demora`, `volta`, `dif`, `adeus`), feita sobre o WebRTC do Godot, que também tem dono e convidados. `scripts/rede.gd` passa a escolher entre as duas, e o resto do jogo não percebe a diferença.

## Quanto custaria

Conta minha. Na rede local, com oito karts na rua, medi 15 KB/s por convidado: 12 descendo e 3 subindo. Pela internet o WebRTC embrulha cada pacote em mais camadas, então a conta usa 22 KB/s. Também supõe salas cheias, com sete convidados para cada dono, e 40% deles passando pelo repassador, mais do que o estudo encontrou.

| Pessoas por dia, uma hora cada | GB repassados por mês | Custo |
|---|---|---|
| 100 | 83 | US$ 0 |
| 1.000 | 830 | US$ 0 |
| 1.200 | 1.000 | US$ 0, no limite |
| 5.000 | 4.160 | US$ 158 |

O serviço de códigos cabe no plano grátis do Workers (100 mil pedidos por dia): cada sala usa algumas dezenas.

## Etapas

| Etapa | O que sai dela | Depende de |
|---|---|---|
| 1. Serviço de códigos | Worker com Durable Object: cria a sala, junta os aparelhos, entrega a senha temporária do repassador | Conta na Cloudflare |
| 2. Fio da internet | Classe irmã da `Tomada` sobre WebRTC, com o componente oficial `webrtc-native` nos quatro pacotes | Etapa 1 |
| 3. Telas | "Sala pela internet" e campo para o código, em Jogar em rede | Etapa 2 |
| 4. Testes | A bateria de `testes/rede.py` passando pelo caminho novo, com e sem repassador | Etapas 1 a 3 |
| 5. Rua | Teste com gente em casas e operadoras diferentes, para medir a demora de verdade | Pessoas e aparelhos |

As etapas 1 a 4 são de programação e, juntas, têm tamanho parecido com o do modo local. A 5 depende de reunir gente.

Cada pacote cresce de 3 a 5 MB com o componente. Ele só existe para 64 bits, e o Android 7 e o 8 talvez fiquem sem a parte online, porque ele é montado para o Android 9.

## O que seria preciso de você

- Uma conta na Cloudflare. A página do produto diz que o TURN grátis não pede cartão, mas há relatos do contrário.
- Dizer se o jogo vai ser vendido. Isso muda os planos grátis que se pode usar.
- Dois ou três amigos em outras casas para a etapa 5.

## O que não foi confirmado

- Se o TURN grátis pede cartão e se o plano grátis da Cloudflare aceita uso comercial.
- Onde ficam os repassadores da Epic.
- Todas as demoras publicadas. Dois jogadores do Recife que passem por São Paulo devem ver entre 68 e 104 ms de ida e volta, pelos números de terceiros. A Cloudflare tem um ponto no Recife, o que pode baixar isso; só medindo.
- Os preços mudam. A Fly.io, por exemplo, fecha a região de São Paulo até março de 2027 e por isso ficou de fora.

## Fontes

Consultadas em 30/12/2026. As da Cloudflare, da AWS, da Fly.io e do Godot foram lidas na origem; as da Vercel, da Oracle e das outras hospedagens, por resumo de busca.

- Cloudflare: [TURN](https://developers.cloudflare.com/realtime/turn/faq/), [produto](https://www.cloudflare.com/products/turn-sfu/), [Workers](https://developers.cloudflare.com/workers/platform/limits/), [Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- Vercel: [WebSocket](https://vercel.com/docs/functions/websockets), [limites](https://vercel.com/docs/functions/limitations), [plano grátis](https://vercel.com/docs/plans/hobby), [termos](https://vercel.com/legal/terms), [Pro](https://vercel.com/docs/plans/pro-plan)
- Servidores: [Lightsail](https://aws.amazon.com/lightsail/pricing/), [Magalu Cloud](https://docs.magalu.cloud/docs/finops/bss/price/price-list), [Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), [Fly.io](https://fly.io/changelog/2027-region-consolidation/)
- Máquina própria: [playit.gg](https://playit.gg/pricing), [Tailscale](https://tailscale.com/pricing), [ZeroTier](https://www.zerotier.com/pricing/), [NAT nos provedores brasileiros](https://cetic.br/pt/tics/provedores/2020/geral/F3/)
- Epic: [perguntas](https://onlineservices.epicgames.com/faq), [componente para Godot](https://github.com/3ddelano/epic-online-services-godot)
- WebRTC no Godot: [manual](https://docs.godotengine.org/en/4.6/tutorials/networking/webrtc.html), [componente](https://github.com/godotengine/webrtc-native), [exemplo de apresentação](https://github.com/godotengine/godot-demo-projects/tree/master/networking/webrtc_signaling)
- Ligação direta: [estudo de 2026](https://arxiv.org/abs/2604.12484), [uso de repassador em 2015 e 2016](https://webrtchacks.com/usage-stats/). Se um dia fizer falta um repassador próprio que mantenha o fio atual: [noray](https://github.com/foxssake/noray)
