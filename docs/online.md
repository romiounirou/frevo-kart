# Jogo pela internet

Situação em 02/01/2027, na versão 2.4. A bateria da rede local passou nela inteira: 48 situações, quatro delas em Corra na sua rua, uma numa rua sem saída. A da internet é da 2.2 (51 situações; duas delas só passaram quando repetidas com a máquina livre), e as maratonas são da 1.9: os arquivos do fio (`tomada.gd`, `tunel.gd`, `stun.gd`, `turno.gd`, `porteiro.gd`) não mudaram desde então.

## Resumo

- **Está pronto.** Sala por código, **Jogar agora** com um toque, lista de salas abertas a qualquer pessoa, volta para a corrida depois de uma queda e troca de quem cuida da sala. Tudo passou nos testes, que são de laboratório: falta a prova da rua.
- **Falta uma coisa só, que depende de uma conta sua:** publicar o serviço de salas na Cloudflare. É grátis e leva uns dez minutos: [servico/LEIA-ME.md](../servico/LEIA-ME.md).
- **Sem publicar já dá para jogar** de casas diferentes, de dois jeitos: pelo roteador de quem abre a sala ou com um comando na sua máquina.
- **Nenhum servidor de corrida é alugado.** O aparelho de uma das pessoas cuida da sala, como na rede local. Custo esperado: **US$ 0 por mês**.

## Os três jeitos de ligar as casas

| Jeito | O que precisa | O que se digita | **Jogar agora** e lista de salas |
|---|---|---|---|
| Serviço publicado | Conta grátis na Cloudflare, uma vez | Cinco letras | Sim |
| Serviço na sua máquina | `node servico/em_casa.mjs --tunel`, enquanto durar a noite | Nada: o convite leva tudo | Sim, para quem estiver nesse serviço |
| Sem serviço | O roteador de quem abre a sala aceitar abrir uma porta | Dez letras | Não |

O jogo escolhe sozinho. **Jogar em rede › Conferir a internet** testa a conexão e diz, em português, o que funciona naquela casa. O botão **Mandar o diário**, na mesma tela, copia um relato das últimas corridas em rede: demora, perdas, quedas e caminhos, sem nomes, códigos nem endereços.

## O que acontece por dentro

1. Quem abre a sala a registra no serviço e recebe um código.
2. Quem digita o código recebe o endereço de quem abriu, e o contrário também. Os dois aparelhos batem um na porta do outro ao mesmo tempo, o que abre passagem em quase todo roteador.
3. Se não abrir, os dados fazem um **desvio** por um repassador (TURN), se houver um. Se não houver, pegam **carona** no próprio serviço, que é mais lento.
4. Durante a corrida o jogo continua experimentando os outros caminhos e muda para o melhor sem que ninguém perceba.

O plano de dezembro previa WebRTC. Não foi preciso: o jogo põe o mesmo fio da rede local dentro de um envelope cifrado próprio e usa os padrões abertos STUN e TURN para achar o caminho. Assim os pacotes não crescem, os Android mais antigos continuam servindo e trocar o Wi-Fi pelo 4G no meio da corrida não derruba ninguém.

## Quando algo dá errado

Os tempos foram medidos no laboratório descrito adiante.

| O que acontece | O que o jogo faz |
|---|---|
| O aparelho troca o Wi-Fi pelo 4G | Acha outro caminho sem sair da corrida. O maior vazio foi de 0,9 s |
| A rede some por menos de 7 s (elevador, túnel) | Ninguém cai. A conversa recomeça até 0,3 s depois da volta, e o que ficou atrasado (itens, voltas, chegada) se põe em dia em menos de 1 s. Numa rede que só deixa navegar, a volta demora até 2 s |
| A rede some por mais tempo | O lugar fica guardado. A máquina guia o kart e o devolve uns 3 s depois que a rede volta |
| Quem cuida da sala sai pelo menu | Outra pessoa assume, e a corrida segue |
| O jogo de quem cuida da sala fecha de repente | Os outros percebem em uns 6 s, alguém assume 4 s depois e todos se juntam em até 13 s. Enquanto isso cada um continua guiando o seu kart. Na sala de espera, alguém assume em 8 a 10 s |
| O jogo de alguém fecha | Ao abrir de novo, **Jogar em rede** mostra a sala, e dá para voltar para a mesma corrida. Quem digita o código em vez disso também recebe o lugar, o kart e os pontos de volta: a sala reconhece o aparelho |
| Alguém cai e não volta | O lugar espera até o fim daquela corrida e um pouco depois dela. Depois fica livre para outra pessoa |
| O serviço sai do ar | Quem já está na sala não percebe. Gente nova só entra quando ele volta, com o mesmo código |
| O serviço reinicia no instante em que o jogo de quem cuida da sala fecha | Outra pessoa assume quando ele volta, e a sala continua uma só |
| Alguém abre outro aplicativo no meio da corrida | A máquina guia por essa pessoa, e quem volta ao jogo volta ao kart. Se era quem cuidava da sala, outra pessoa assume, e quem saiu reencontra a corrida 3 s depois de voltar |
| Alguém abre outro aplicativo antes da largada | Aparece na sala como **Já volta**, e ninguém espera: a corrida larga, a máquina guia, e o kart é dessa pessoa quando ela voltar. Se for quem cuida da sala, com a rua carregando, outra pessoa assume e a largada sai em 11 a 15 s |
| O sistema congela o jogo de alguém, e a corrida larga nesse meio-tempo | Na volta, o aparelho percebe em 2 s que saiu da sala e entra de novo em mais 1 ou 2 s. Se a rua dele ainda está montando, a máquina continua com o kart, e o entrega onde ele estiver quando ela aparecer |
| Quem cuida da sala vai mandar o código a alguém | Ninguém cai, e quem bater na porta nesse meio-tempo espera |
| O repassador reinicia no meio da corrida | A carona segura a conversa, e cada um pede outro lugar nele em 2 a 5 s. O maior vazio foi de 1,5 s |
| A operadora troca o endereço da casa (código de dez letras) | O jogo confere a cada dois minutos e mostra o código novo na sala |
| A internet de quem cuida da sala é fraca para tanta gente | O jogo percebe a fila em meio segundo e manda menos notícias por segundo, de trinta até seis. Quando a rede folga, volta aos poucos |
| Alguém larga o controle | Depois de uns segundos a máquina guia devagar por essa pessoa, para a corrida acabar |
| Alguém manda mensagens tortas de propósito | São descartadas uma a uma. Quem cuida da sala pode tirar a pessoa, e ela não entra de novo |

## Quanto gasta de internet

Medido com oito karts na rua.

| Quem | Por segundo | Numa corrida de três minutos |
|---|---|---|
| Convidado | 18 a 21 KB | 3 a 4 MB |
| Quem cuida da sala | Uns 18 KB por convidado, 13 deles subindo | 6 MB com dois convidados, 22 MB com sete |
| Convidado, sem serviço (código de dez letras) | 16 KB | Uns 3 MB |

Com oito pessoas, quem cuida da sala precisa de uns 750 kbit/s de subida para o melhor resultado. Com menos, o jogo se ajusta. No laboratório, uma linha ADSL de 450 kbit/s hospedou oito pessoas:

| | Antes do ajuste | Agora |
|---|---|---|
| Demora de ida e volta | 1,6 s | 0,17 s, com picos de 0,3 s |
| Distância entre onde o kart aparece e onde está, metade do tempo | 4,7 m | 0,15 m |
| A mesma distância, em 95% do tempo | 23 m | 1 m |
| Ordem dos karts igual em todos os aparelhos | 59% do tempo | 98% |

## Quanto custa

O repassador é a única peça que pode vir a custar. O da Cloudflare dá 1.000 GB por mês e cobra US$ 0,05 por GB depois disso. A conta abaixo é minha: supõe salas cheias, 20 KB/s por convidado e 40% deles passando pelo repassador, mais do que os 30% de um [estudo de 2026](https://arxiv.org/abs/2604.12484).

| Pessoas por dia, uma hora cada | GB repassados por mês | Custo |
|---|---|---|
| 100 | 76 | US$ 0 |
| 1.000 | 756 | US$ 0 |
| 1.300 | 1.000 | US$ 0, no limite |
| 5.000 | 3.780 | US$ 139 |

O serviço de salas cabe no plano grátis (100 mil pedidos por dia) com folga até uns poucos milhares de pessoas por dia. Sem repassador, a carona conta nessa cota: por isso quem corre de carona troca quinze notícias por segundo, em vez de trinta, e mesmo assim uma pessoa gasta a cota do dia em umas 16 horas de corrida (conta minha). Se o jogo for vendido, vale confirmar com a Cloudflare se o plano grátis serve.

## Por que não alugar um servidor de corrida

Um servidor dedicado roda o jogo inteiro, sem tela, para cada sala. Medido aqui, cada sala ocupa cerca de 800 MB de memória e um terço de um núcleo. O servidor mais barato do Brasil na lista abaixo tem 512 MB: não cabe nem uma.

Com a sala no aparelho de uma das pessoas, esse custo some. O preço é outro: quem estiver longe dela sente a distância. Entre pessoas da mesma região a corrida se sustenta bem. No laboratório, com fibra, 4G e Wi-Fi ruim na mesma sala, os karts dos outros apareceram a menos de meio metro do lugar certo em 95% do tempo, e o placar saiu igual em todos os aparelhos.

## As opções, lado a lado

| Opção | Serve para | Custo por mês | Principal problema |
|---|---|---|---|
| **Sala no aparelho de alguém, serviço na Cloudflare** (a escolhida) | Tudo | US$ 0; US$ 0,05 por GB repassado depois de 1.000 GB | O repassador pode pedir cartão |
| **A sua máquina** | Uma noite com os amigos | Energia | Só enquanto estiver ligada |
| Vercel | Site do jogo e página de download | US$ 0 no plano grátis | Não recebe UDP, e a conexão cai em 300 s |
| Epic Online Services | Tudo | US$ 0 | Depende de um componente de terceiros recente |
| AWS Lightsail, São Paulo | Repassador | US$ 5 | 0,5 TB contados nos dois sentidos; é mais uma máquina para cuidar |
| Magalu Cloud, Fortaleza | Repassador | R$ 34,99 | Preço do tráfego pouco claro |
| Oracle, sempre grátis | Repassador | US$ 0 | Há relatos de falta de vaga; máquina parada é tomada de volta |

### Vercel

Não serve para a corrida. O jogo conversa por UDP, que entrega depressa e não para tudo quando um pacote se perde, e não achei página da Vercel que documente receber UDP. O caminho seria WebSocket, mas a conexão cai em 300 segundos no plano grátis (800 no Pro, de US$ 20), e o plano grátis é só para uso não comercial.

O serviço de salas até caberia nela, com um banco ao lado, mas o aparelho de quem abre a sala teria de perguntar sem parar se chegou alguém. Na Cloudflare a conexão fica aberta e dormindo, sem gastar.

### A sua máquina

Boa para jogar com os amigos: um comando sobe o serviço e dá a ele um endereço na internet, sem conta e sem mexer no roteador ([como fazer](../servico/LEIA-ME.md#na-sua-própria-máquina)). Só o serviço passa por ela. A corrida continua indo direto de uma casa à outra.

Como serviço aberto ao público, não recomendo: ninguém acha sala quando faltar luz ou internet na sua casa.

## Quem vê o quê

- Na **rede local** e no **código de dez letras**, a conversa não é cifrada. O código de dez letras leva dentro o endereço da internet de quem abriu a sala: é para mandar só a quem se conhece, e o jogo avisa antes de criá-lo.
- Se um convidado aceitar que o próprio roteador abra uma porta, para a sala continuar caso quem a abriu saia, o endereço dele fica conhecido das pessoas da sala. O jogo pergunta antes.
- Pelo **serviço**, a corrida vai cifrada. O que ele enxerga está em [servico/LEIA-ME.md](../servico/LEIA-ME.md#o-que-o-serviço-enxerga).
- Na **sala aberta a qualquer pessoa**, os nomes digitados somem e a conversa é só com frases prontas. Quem entra recebe o endereço da internet de quem a abriu, como em qualquer jogo em que os aparelhos se falam direto.
- Quem é tirado de uma sala não volta: ela guarda um número embaralhado do aparelho, que só serve para aquela sala e some com ela.

## O que foi testado e o que falta

**Testado, em simulação.** Uma internet de mentira dentro de um computador, com uma casa para cada jogo, oito tipos de roteador e nenhum, fibra, cabo, 4G, 3G e Wi-Fi ruim: atraso, tremida, até um pacote perdido em cada seis, fila cheia, troca de rede no meio da corrida, serviço fora do ar e jogos fechando. Os 81 pares se ligaram. São 43 situações na rede local e 51 pela internet, além de horas de azar sorteado, também com celulares lentos, em que tudo acontece com a rua ainda montando. À parte, foram simulados o repassador que reinicia ou só fala TLS, o roteador que abre porta a pedido, a linha entupida e a operadora que troca o endereço da casa. Cem pessoas de mentira também tocaram em **Jogar agora** dentro de dez segundos: metade teve companhia em 2 s e a última, em 8 s. Como rodar: [LEIA-ME.md](../LEIA-ME.md).

**Ainda não testado:**

- gente de verdade, em casas e operadoras de verdade, com celulares de verdade;
- o serviço publicado na Cloudflare: ele passou no ambiente de testes dela, mas não na rede dela;
- o cloudflared de verdade, em que se apoia o comando `--tunel`: aqui entrou um programa de mentira no lugar;
- IPv6;
- a demora real. Dois jogadores do Recife que passem por São Paulo devem ver entre 68 e 104 ms de ida e volta, pelos números de terceiros;
- se o repassador grátis pede cartão, e se o plano grátis aceita uso comercial.

Dois ou três amigos em outras casas, numa noite, respondem quase tudo isso. Com o **Medidor** ligado (Opções, Vídeo), uma foto da tela mostra por onde a corrida foi, a demora e o tráfego.

### Roteiro para a primeira noite

1. Todos instalam a mesma versão e abrem **Jogar em rede › Conferir a internet**. A tela diz o que funciona em cada casa.
2. Quem tem a melhor internet escolhe **Abrir uma sala** e manda o convite. Três corridas normais, com o Medidor ligado.
3. No meio de uma corrida, alguém desliga o Wi-Fi do celular. O jogo deve seguir pelo 4G, com um vazio de até um segundo.
4. Antes de uma largada, alguém passa vinte segundos em outro aplicativo. A corrida sai sem esperar, e o kart é dessa pessoa quando ela voltar.
5. No meio de outra, quem abriu a sala fecha o jogo. Em uns dez segundos outra pessoa cuida dela, e quem saiu volta por **Jogar em rede**.
6. No fim, cada um toca em **Mandar o diário** e cola o texto numa conversa só. Com isso se acha quase qualquer defeito.

Um detalhe conhecido: se o jogo fechar de repente num roteador que só aceita abrir portas para sempre, a porta fica aberta até o roteador ser reiniciado. Ela não leva a nada enquanto o jogo estiver fechado.

## Fontes

Consultadas em 30 e 31/12/2026. As da Cloudflare, da AWS, da Fly.io e do Godot foram lidas na origem; as da Vercel, da Oracle e das outras hospedagens, por resumo de busca. Os preços mudam.

- Cloudflare: [TURN](https://developers.cloudflare.com/realtime/turn/faq/), [produto](https://www.cloudflare.com/products/turn-sfu/), [Workers](https://developers.cloudflare.com/workers/platform/limits/), [Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing/), [túnel sem conta](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/)
- Vercel: [WebSocket](https://vercel.com/docs/functions/websockets), [limites](https://vercel.com/docs/functions/limitations), [plano grátis](https://vercel.com/docs/plans/hobby), [termos](https://vercel.com/legal/terms), [Pro](https://vercel.com/docs/plans/pro-plan)
- Servidores: [Lightsail](https://aws.amazon.com/lightsail/pricing/), [Magalu Cloud](https://docs.magalu.cloud/docs/finops/bss/price/price-list), [Oracle](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), [Fly.io](https://fly.io/changelog/2027-region-consolidation/), que fecha a região de São Paulo até março de 2027 e por isso ficou de fora
- Outros caminhos para a máquina própria: [playit.gg](https://playit.gg/pricing), [Tailscale](https://tailscale.com/pricing), [ZeroTier](https://www.zerotier.com/pricing/), [NAT nos provedores brasileiros](https://cetic.br/pt/tics/provedores/2020/geral/F3/)
- Epic: [perguntas](https://onlineservices.epicgames.com/faq), [componente para Godot](https://github.com/3ddelano/epic-online-services-godot)
- Ligação direta: [estudo de 2026](https://arxiv.org/abs/2604.12484), [uso de repassador em 2015 e 2016](https://webrtchacks.com/usage-stats/)
