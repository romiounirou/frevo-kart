# Frevo Kart

Corrida de kart em 3D pelas ruas reais do Recife e de Olinda, feita em Godot 4.6. São vinte e duas pistas, dezoito pilotos, modo carreira com kart para montar, mais oito modos, qualquer rua das duas cidades como pista, catorze itens, tela dividida para dois jogadores e corrida em rede para até oito aparelhos.

## Jogar

- **Mac (chip Apple ou Intel):** extraia o zip e abra `Frevo Kart`. O programa não é assinado pela Apple: na primeira vez, vá em Ajustes do Sistema, Privacidade e Segurança, e escolha Abrir Mesmo Assim.
- **Android (arm64):** copie o APK para o aparelho, abra e permita a instalação por fonte desconhecida.
- **Windows:** extraia o zip e abra `FrevoKart.exe`. O programa não é assinado, então o Windows pode mostrar um aviso na primeira vez.
- **Linux:** extraia o zip e rode `./FrevoKart.x86_64`.
- Deixe os arquivos `.pck` na mesma pasta do executável. O jogo usa Vulkan e precisa de placa de vídeo compatível.
- **Texturas de 2K e 4K:** já vêm nas versões de computador e entram em ação nas qualidades Alta e Ultra. No Windows e no Linux ficam no arquivo `hd.pck`; no Mac, dentro do aplicativo. O celular usa as de 1K, que bastam para o tamanho da tela e poupam memória e bateria.
- **Pelo projeto:** abra `project.godot` no Godot 4.6.3 e aperte F5. A primeira abertura importa os modelos e demora um pouco.

Se o jogo engasgar, baixe os Gráficos em Opções.

### O que ainda não foi testado

O jogo é feito e conferido em um servidor Linux sem placa de vídeo: as imagens saem de desenho por software, e as corridas de teste rodam sem tela. A versão para Mac já foi aberta em um Mac de verdade, onde engasgou e mostrou falhas de luz; as correções foram medidas aqui, não lá. O APK do Android já foi jogado em um celular, que esquentou bastante; a versão 1.3.2 trata disso, mas o ganho ainda não foi medido em aparelho. **Os controles físicos ainda não foram experimentados.** **O jogo em rede foi testado com várias cópias abertas no mesmo computador**, inclusive com rede ruim simulada, e não entre aparelhos num Wi-Fi de verdade. As conquistas foram testadas com lojas de mentira: falar com Game Center, Play Games ou Steam depende de conta de desenvolvedor e dos códigos de cada loja.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Acelerar | W ou ↑ | RT ou A |
| Frear e ré | S ou ↓ | LT ou B |
| Virar | A e D, ou ← e → | Analógico esquerdo ou direcional |
| Derrapar e pular | Espaço ou Shift | RB |
| Usar item | E ou Enter | LB ou X |
| Golpe especial | F | Apertar o analógico esquerdo, ou direcional para cima |
| Olhar para trás | Q | Y |
| Trocar a câmera | C | Apertar o analógico direito |
| Trocar a música, na cidade aberta | R | Select |
| Mapa, no mundo aberto | M | Direcional para baixo |
| Pausa | Esc ou P | Start |

**Dois jogadores.** A tela se divide e o teclado também:

| Ação | Jogador 1 | Jogador 2 |
|---|---|---|
| Acelerar, frear, virar | W, S, A, D | Setas |
| Derrapar | Espaço ou Shift | , (vírgula) |
| Usar item | E | . (ponto) |
| Golpe especial | F | N |
| Olhar para trás | Q | / |
| Trocar a câmera | C | M |

O primeiro controle é do jogador 1 e o segundo, do jogador 2. Os dois não podem escolher o mesmo piloto.

**Câmera.** São quatro visões: perto, longe, rente ao chão e dentro do kart, com as mãos no volante.

**Tela de toque.** À direita ficam Derrapar, Item, Golpe e Freio; a pausa fica no alto, e o botão voltar do Android também pausa. No mundo aberto, tocar no mapinha abre o mapa; na cidade aberta, a nota musical troca a música. Em Opções, Controles, você escolhe:

| Opção | Escolhas |
|---|---|
| Acelerar | Automático, ou Manual com o velocímetro virando pedal. Vale também para teclado e controle |
| Virar | Deslizar o polegar, dois botões, ou inclinar o aparelho (acelerômetro) |
| Inclinação, Centro, Sentido | Sensibilidade, posição de descanso e inversão, no modo de inclinar |
| Ajuda | O kart aponta de leve para dentro da rua |
| Vibração | No controle ou no próprio celular |

**Controles externos.** Qualquer controle que o sistema reconheça, por cabo ou Bluetooth, funciona também no celular. Os botões da tela somem quando ele é usado e voltam no primeiro toque. Se ele desligar no meio da corrida, o jogo pausa.

**Opções na pausa.** As mesmas opções do menu abrem na pausa e valem na hora, até a qualidade dos gráficos.

## Painel da corrida

- **À frente e atrás:** duas placas no alto da tela mostram quem está logo na sua frente (azul, seta para cima) e quem vem logo atrás (vermelha, seta para baixo), com rosto, posição, nome e a diferença em segundos. A placa ganha borda acesa quando a diferença cai para menos de um segundo. Os mesmos dois aparecem com um anel azul e um vermelho no mapa. Na Batalha a placa conta balões, e na Caça às moedas, moedas.
- **Como a diferença é medida:** como na cronometragem de verdade. É o tempo desde que o kart da frente passou pelo ponto onde o de trás está agora.
- **Perfil da volta:** nas pistas de ladeira (Ladeira da Sé, Ladeiras de Olinda, Travessia e Açude de Apipucos), um desenho no alto mostra onde a rua sobe, em laranja, e onde desce, em verde. No meio da rampa aparece a placa amarela com a inclinação do momento.

## Truques

- **Ladeira:** na subida o kart perde força e o embalo conta; na descida ele dispara, até com o acelerador solto. Nas quinas da ladeira, quem vem rápido decola.

- **Turbo:** derrape até a faísca mudar de cor e solte. São três níveis, cada um mais longo e mais forte. Com o volante solto o kart segue uma curva aberta; para dentro, fecha; para fora, endireita.
- **Largada:** pise no acelerador quando o 1 aparecer.
- **Moedas:** cada kart leva até dez, e quem é atingido perde até três.
- **Vácuo:** ande colado atrás de alguém para ganhar embalo.

## Pistas

| Pista | Onde | Extensão | Horário próprio |
|---|---|---|---|
| Marco Zero | Recife Antigo: Alfredo Lisboa, Rua do Bom Jesus, Cais da Alfândega | 1,8 km, 3 voltas | Pôr do sol |
| Pontes do Capibaribe | Centro do Recife, por quatro pontes | 2,7 km, 2 voltas | Noite, chão molhado |
| Via Mangue | Do Pina a Boa Viagem, da Ponte Estaiada à Antônio Falcão | 4,9 km, ponta a ponta | Manhã |
| Orla de Boa Viagem | Avenida Boa Viagem e Conselheiro Aguiar | 2,7 km, 2 voltas | Meio-dia |
| Ladeiras de Olinda | São Francisco, Alto da Sé, Rua do Amparo | 2,0 km, 3 voltas | Manhã |
| Travessia Recife–Olinda | Do Marco Zero ao Alto da Sé | 7,9 km, ponta a ponta | Pôr do sol |
| Volta do Mangue | Via Mangue em circuito: vai por uma mão e volta pela outra, pelos dois retornos do canteiro | 1,7 km, 3 voltas | Tarde |
| Volta da Jaqueira | Em volta do Parque da Jaqueira | 2,3 km, 2 voltas | Manhã |
| Casa Forte e Poço | Casa Forte e Poço da Panela | 3,2 km, 2 voltas | Tarde |
| Boa Vista ao Derby | Do Cinema São Luiz à Praça do Derby, pela Conde da Boa Vista | 2,8 km, ponta a ponta | Manhã |
| Bairro Novo e Casa Caiada | Bairro Novo e Casa Caiada, em Olinda, por dentro do shopping | 2,9 km, 2 voltas | Meio-dia |
| Ladeira da Sé | Do Carmo ao Alto da Sé, ladeira da Misericórdia, São Bento, Prefeitura e Varadouro, em Olinda | 2,8 km, 2 voltas | Tarde |
| Avenida Caxangá | A reta da Caxangá por baixo do viaduto da BR-101, e volta pela Maurício de Nassau | 6,2 km, 1 volta | Manhã |
| Avenida Agamenon | Os dois lados do canal, do Derby à João de Barros | 3,2 km, 2 voltas | Noite |
| Cidade Universitária | Em volta do campus da UFPE, na Várzea | 3,6 km, 2 voltas | Manhã |
| Açude de Apipucos | Ponte do açude, Avenida Norte e o morro do Mandacaru | 2,6 km, 3 voltas | Pôr do sol |
| Brasília Teimosa | A orla e as ruas do bairro, entre o Pina e o mar | 3,5 km, 2 voltas | Manhã |
| Ilha do Porto Digital | Volta pela ilha do Recife: Cais do Apolo, duas pontes, armazéns do porto e Rua do Apolo | 2,8 km, 2 voltas | Tarde |
| Parque 13 de Maio | Em volta do parque e da Faculdade de Direito | 1,5 km, 2 voltas | Manhã |
| Rosa e Silva | Do Entroncamento ao Parque da Jaqueira | 2,5 km, ponta a ponta | Manhã |
| Novo Cais | Cais José Estelita já com o projeto pronto: torres, praça e parque na beira da água | 1,4 km, 3 voltas | Pôr do sol |
| Alamedas de Santo Amaro | As alamedas do cemitério, à noite | 1,1 km, 3 voltas | Noite |

O traçado vem do OpenStreetMap. São **estimativas**: a largura jogável das ruas, a altura e a cor de boa parte das fachadas, o prédio usado como Quartel do Derby todo o interior do shopping, que tem nome inventado, e a altura e as rampas do viaduto da Caxangá.

Depois do modo vem a moto, que faz o papel da dificuldade. Quanto maior a cilindrada, mais rápida a prova e mais os rivais apertam:

| Moto | Cilindrada | Velocidade | Rivais |
|---|---|---|---|
| Cinquentinha | 50 cc | 72 km/h | Tranquilos |
| Pipoca 100 | 100 cc | 90 km/h | Atentos |
| Leque 150 | 150 cc | 108 km/h | Insistentes |
| Barro 300 | 300 cc | 126 km/h | Colados em você |

Na seleção de pista dá para trocar o horário e a moto. No pôr do sol, os trechos em que a rua real aponta para o poente ficam em contraluz.

## Calor

O horário muda o kart. As temperaturas são **estimativas** para um dia de verão no Recife, não medições.

| Horário | Relógio | Ar | Asfalto |
|---|---|---|---|
| Manhã | 8:30 | 27,5 °C | 37 °C |
| Meio-dia | 12:00 | 32 °C | 58 °C |
| Tarde | 16:00 | 30,5 °C | 47 °C |
| Pôr do sol | 17:15 | 28,5 °C | 39 °C |
| Noite | 20:30 | 26,5 °C | 29 °C |

- **Pneus:** agarram melhor entre 60 e 90 graus. Frios ou quentes demais, escorregam. Derrapar e frear forte esquentam.
- **Motor:** acima de 108 graus perde força e solta vapor. Turbo seguido e andar colado em outro kart esquentam.
- **Refresco:** sombra dos prédios, chuva, chão molhado e caldo de cana, que esfria o motor na hora.

## Pilotos

Notas de 1 a 5.

| Piloto | Velocidade | Aceleração | Manobra | Peso |
|---|---|---|---|---|
| Passista | 3 | 4 | 5 | 2 |
| Caboclo de Lança | 4 | 3 | 3 | 4 |
| Boneco Gigante | 5 | 1 | 2 | 5 |
| La Ursa | 4 | 2 | 3 | 5 |
| Galo da Madrugada | 3 | 5 | 3 | 3 |
| Tubarão | 5 | 2 | 3 | 4 |
| Caranguejo | 2 | 5 | 5 | 1 |
| Papangu | 3 | 3 | 4 | 3 |
| Quackbo | 4 | 4 | 2 | 4 |
| Tung Tung Tung Sahur | 5 | 3 | 2 | 3 |
| Amandinha | 4 | 4 | 5 | 1 |
| MC Passinho | 4 | 5 | 4 | 1 |
| Zé do Governo | 3 | 4 | 4 | 3 |
| Mel Cabrita | 3 | 5 | 4 | 1 |
| Capivara do Capibaribe (carreira) | 2 | 4 | 4 | 4 |
| Maestro (carreira) | 4 | 3 | 4 | 3 |
| Bumba Meu Boi (carreira) | 4 | 2 | 2 | 5 |
| Cangaceira (carreira) | 5 | 3 | 4 | 2 |

Os quatro marcados com “carreira” começam trancados. Cada um sai no duelo que fecha um capítulo.

## Modo carreira

Dez capítulos, com quatro etapas cada. Cada etapa vale até três estrelas, e a última é sempre um duelo contra um piloto. Vencer o duelo abre o capítulo seguinte e entrega o prêmio: um piloto, uma peça de kart ou a pintura de ouro.

O jogo começa com oito pilotos: Passista, Amandinha, Mel Cabrita, MC Passinho, Zé do Governo, Boneco, Caranguejo e Papangu. Os outros dez são os rivais da carreira, e cada um entra no elenco quando perde o duelo do seu capítulo. Alguns duelos também dão uma peça especial do kart.

As moedas juntadas em qualquer modo vão para o cofre. A cada 25 moedas sai um prêmio: uma peça para a garagem ou, de vez em quando, um piloto.

## Monte seu kart

Depois de escolher o piloto, a garagem deixa trocar carroceria, rodas, enfeite e pintura. São 6 carrocerias, 6 tipos de roda, 7 enfeites e 10 pinturas. Cada peça, menos a pintura, mexe um pouco em velocidade, aceleração, manobra e peso. Os rivais também aparecem com karts montados.

## Golpe especial

O **frevômetro** enche com derrapagem, manobra no ar, ultrapassagem, moeda, vácuo e acerto. Fazer várias coisas seguidas vale mais. Cheio, ele libera o golpe do piloto. Não vale no Contra o relógio.

| Piloto | Golpe |
|---|---|
| Passista | Passo de frevo: turbo longo com escudo |
| Caboclo de Lança | Investida da lança: arrancada que atropela |
| Boneco Gigante | Gigante de Olinda: cresce por seis segundos e derruba quem encostar |
| La Ursa | Quem não dá é pirangueiro: joga punhados de moedas nos rivais, à frente e, no fim, para trás |
| Galo da Madrugada | Canto do Galo: invencível e empurra todo mundo em volta |
| Tubarão | Ataque do tubarão: solta um tubarão atrás do líder |
| Caranguejo | Corda de caranguejo: três caranguejos de uma vez |
| Papangu | Mela-mela geral: suja a tela de quem está à frente e ganha embalo |
| Quackbo | Rajada de coco: seis cocos em sequência |
| Tung Tung Tung Sahur | Tacada: três giros do taco, que derrubam quem estiver ao alcance |
| MC Passinho | Solta o passinho: turbo e brega funk; quem está perto dança sem querer e perde velocidade |
| Zé do Governo | Gazeou a aula: toca a sineta, voa caderno, turbo longo e nada pega nele por uns segundos |
| Amandinha | Pirueta: gira na ponta, solta pétalas, empurra quem encosta e sai com turbo |
| Mel Cabrita | Latido: o susto para quem está em volta, e ela dispara |
| Capivara do Capibaribe | Chama o toró, fica protegida e acelera na água |
| Maestro | Compasso: rege a pista e faz os rivais perderem o ritmo |
| Bumba Meu Boi | Vira gigante e arranca de cabeça baixa |
| Cangaceira | Cinco cocos seguidos, para todo lado |

## Comemorações

Quem termina entre os três primeiros comemora do seu jeito, com a câmera de frente; os outros chegam cabisbaixos. O braço também sobe por um instante na manobra, no acerto e ao assumir a ponta. Chegada apertada passa em câmera lenta.

## Modos

| Modo | Como funciona | Para dois |
|---|---|---|
| Carreira | Dez capítulos com estrelas, duelos, pilotos e peças para liberar | Não |
| Corrida | Uma pista, oito karts, itens liberados | Sim |
| Corra na sua rua | Qualquer rua do Recife ou de Olinda, escolhida no mapa | Sim |
| Copa Pernambuco | As seis pistas clássicas em sequência, somando pontos | Não |
| Copa dos Bairros | Cinco pistas de bairro em sequência, somando pontos | Não |
| Copa Coração do Recife | Ilha do Porto Digital, 13 de Maio, Rosa e Silva, Novo Cais e Santo Amaro, somando pontos | Não |
| Copa Reta Grande | Caxangá, Agamenon, Cidade Universitária, Apipucos e Brasília Teimosa, somando pontos | Não |
| Contra o relógio | Só você, três caldos de cana e o fantasma do seu recorde | Não |
| Eliminação | A cada 20 segundos o último colocado sai | Sim |
| Batalha de balões | Três balões por kart, três minutos | Sim |
| Caça às moedas | Dois minutos para juntar mais moedas que os outros | Sim |
| Passeio | Sem rivais, visitando os pontos famosos | Não |
| Mundo aberto | Recife e Olinda inteiros, ou um de dois bairros feitos à mão, sem contenções | Não |

Na copa, o empate de pontos vai para quem venceu mais etapas e, depois, para quem chegou na frente na última. Na batalha, com o mesmo número de balões, valem os acertos.

### Corra na sua rua

Um mapa com as ruas do Recife e de Olinda, e a corrida onde você quiser. Não precisa de internet.

1. Escreva o nome da rua ou toque nela no mapa. Dá para juntar o bairro: `rua do amparo olinda`. As estrelas são os pontos famosos: toque numa delas, ou escreva o nome do lugar, e a corrida passa por ele.
2. O jogo procura as voltas que passam por ali, de uns 1.200 metros, e mostra a melhor. As setas trocam por outras.
3. Escolha o que correr (corrida, contra o relógio, eliminação, balões, moedas ou passeio), o horário e a moto, e aperte **Correr!**. A rua fica pronta enquanto a tela de carga passa.

- **Rua sem saída:** em vez de voltas, a corrida vai de ponta a ponta. Larga no fundo da rua e chega um quilômetro e meio depois, mais ou menos.
- **Pontos famosos:** quem corre perto deles encontra o monumento feito para as pistas prontas, no lugar certo: a Sé, a Misericórdia, o Marco Zero, o Teatro de Santa Isabel e dezenas de outros. A tela diz quais ficam no caminho.
- **Viadutos:** a corrida sobe a rampa, passa por cima e desce do outro lado. Quem corre na rua de baixo passa entre os pilares.
- **Ladeiras:** trinta metros antes de cada subida ou descida forte há uma placa amarela de cada lado, com a inclinação daquela rua. Nas corridas com mais de doze metros de desnível, o perfil da volta aparece no alto da tela.
- **Com amigos:** quem cuida da sala abre **Pista**, **Corra na sua rua** e escolhe no mapa. Todos montam a mesma rua, cada um no seu aparelho. Nas salas abertas a qualquer pessoa, essa opção não aparece.
- **Recorde:** cada volta guarda o seu tempo e o seu fantasma.

O que é medido e o que é inventado está em [O que é real e o que é estimado](#o-que-é-real-e-o-que-é-estimado).

### Mundo aberto

Abre ao vencer o duelo do capítulo 7 da carreira, Coração do Recife. São três lugares para escolher.

#### A cidade inteira

Recife e Olinda ligados pelas ruas de verdade: 126 bairros, do cais ao morro. As quadras aparecem à frente e somem atrás de quem dirige, sem tela de carga no caminho.

- **De onde sair:** onde você parou da última vez, um dos lugares conhecidos ou qualquer rua, tocando no mapa.
- **Mapa e caminho:** tecla **M**, direcional para baixo no controle, ou pela pausa. Toque numa rua e escolha **Marcar destino**: uma linha dourada mostra o caminho pelas ruas, respeitando a mão de cada uma, e a seta no alto diz quanto falta. Aos lugares que você já visitou dá para ir direto, em **Ir até lá**.
- **Para achar:** 58 lugares famosos, com o monumento no lugar certo, e os 126 bairros. Quem acha tudo ganha duzentas moedas.
- **Pelo caminho:** entregas, rachas com os conhecidos, moedas, trânsito que anda pela mão certa e freia para você, e gente na calçada. Nas ruas de pedestre do centro passa o kart, mas nenhum carro.
- **Viadutos em dois andares:** dá para subir a rampa e cruzar por cima ou seguir por baixo, entre os pilares, com trânsito nos dois níveis. São 187 ruas que saem do chão, com 162 cruzamentos.
- **Narrador:** diz o nome do bairro na primeira vez que você entra nele, apresenta cada lugar famoso quando você chega à porta e dá o recado das entregas e dos rachas.
- **Som de cada lugar:** mar na orla, rio nas pontes, sapo no mangue, passarinho nos parques, vozes perto dos mercados, torcida nos estádios, sino perto das igrejas, metrô nas estações, navio no porto e avião perto do aeroporto. De noite entram os grilos e a coruja.
- **Rádio:** a música acompanha o bairro: frevo no centro, ciranda na orla, maracatu no Alto José do Pinho, coco em Amaro Branco, brega em Casa Amarela, mangue no Cabanga e choro em Casa Forte. De noite, choro em quase toda a cidade. **R**, Select, a nota musical ou a pausa trocam a estação; a última opção é "Só a cidade", sem música.

Contorno e altura das casas, árvores, postes e ladeiras vêm dos mesmos mapas de Corra na sua rua, e as fachadas são inventadas do mesmo jeito. **Recife Antigo e o entorno do Parque 13 de Maio aparecem ali na versão feita à mão**, prédio por prédio: quem vem de fora entra neles pelas pontes, sem perceber a troca.

#### Os dois bairros feitos à mão

Os mesmos dois, sozinhos, para um passeio mais curto: **Recife Antigo** (16 hectares de rua, calçada e praça) e **Parque 13 de Maio, Santo Amaro e Boa Vista** (30 hectares), ligados por uma passagem marcada com luz rosa.

- **Sombrinhas:** vinte escondidas em cada bairro. Cada uma vale cinco moedas.
- **Entregas:** passe por uma luz azul, siga a seta e chegue ao destino antes do tempo acabar. Vale oito moedas.
- **Lugares famosos:** chegar perto de um marco conta na sua lista.
- **Rampas:** nove por bairro. Pegue embalo e salte: cada uma conta uma vez.
- **Rodas de frevo:** dezesseis por bairro. Derrape perto da roda para ela contar.
- **Rachas:** alguns pilotos conhecidos passeiam pelas ruas. Encoste em um deles e aperte Item: os dois correm até um ponto do bairro, cada um pelo caminho que quiser. Ganhar vale quinze moedas.
- **Moedas** pelas ruas, gente na calçada e trânsito que freia para você.
- **Mapa do bairro:** tecla **M**, direcional para baixo no controle, ou pela pausa. Mostra o que falta e a linha até o destino, e leva você de volta aos lugares famosos que já visitou.
- Caiu no rio? O kart volta para a rua. Ficou preso? Pause e escolha **Voltar para a rua**.

O que você achou fica guardado, e a escolha do bairro mostra quanto já completou. Os 100% de um bairro valem cinquenta moedas.

## Jogar em rede

Até oito aparelhos na mesma corrida, misturando celular, Mac, Windows e Linux. Todos precisam do jogo instalado, **na mesma versão**.

### No mesmo Wi-Fi

1. Uma pessoa toca em **Jogar em rede**, **Abrir uma sala**. Ela cuida da sala: escolhe modo, pista, hora, moto, se os lugares vazios ficam com rivais da máquina e quem pode entrar.
2. As outras entram em **Jogar em rede** e tocam na sala, que aparece sozinha na lista.
3. Cada uma escolhe o piloto, monta o kart e aperta **Tudo pronto!**. Quem cuida da sala aperta **Começar!**.

| Situação | O que fazer |
|---|---|
| Não há Wi-Fi | Ligue o roteador (ponto de acesso) de um celular e entrem todos nele. Não gasta internet |
| A sala não aparece na lista | **Digitar o endereço** que está na tela de quem a abriu, como `192.168.0.12:24810`. Algumas redes de escola, hotel e empresa não deixam um aparelho falar com o outro: use o roteador do celular |
| O celular avisa que o Wi-Fi está sem internet | Escolha continuar conectado. Se mesmo assim não achar a sala, desligue os dados móveis dele: alguns aparelhos mandam tudo por ali |
| Windows pergunta sobre o firewall | Permita em redes privadas, no computador de quem abriu a sala. Se recusou, libere o Frevo Kart no Firewall do Windows |
| Mac pergunta sobre a rede local | Permita. Se recusou: Ajustes do Sistema, Privacidade e Segurança, Rede Local |

### De casas diferentes

Na sala, ponha **Entra** em **Quem tiver o código** e mande o convite. Quem recebe abre **Entrar com código** e digita, ou copia a mensagem inteira e toca em **Colar**.

| Caminho | O que precisa |
|---|---|
| **Código de dez letras** | Só o jogo. Ele pede ao roteador de quem abre a sala que deixe os amigos entrarem, e fecha a porta no fim. Depende do roteador e da operadora |
| **Código de cinco letras** | O [serviço de salas](servico/LEIA-ME.md) publicado: grátis na Cloudflare, ou com um comando no seu computador. Atravessa quase todas as redes sem mexer no roteador |
| **Jogar agora** | O mesmo serviço. Um toque leva a uma sala aberta a qualquer pessoa; se não houver nenhuma, o jogo abre uma e a corrida começa sozinha quando chegar gente |

**Conferir a internet**, em **Jogar em rede**, testa a sua conexão e diz qual destes caminhos funciona aí. Se uma corrida for mal, **Mandar o diário**, na mesma tela, copia um relato curto da ligação para enviar a quem faz o jogo, sem nomes, códigos nem endereços. Quanto gasta e o que acontece por dentro está em [docs/online.md](docs/online.md).

### Durante o jogo

- **Modos em rede:** Corrida, as quatro copas, Eliminação, Batalha de balões e Caça às moedas. Dois jogadores não podem usar o mesmo piloto.
- **Placar:** quem cuida da sala é o juiz. A ordem, os tempos e os pontos são os mesmos em todas as telas.
- **Na corrida, o menu não para o jogo.** Quem chega primeiro assiste aos outros, que têm 45 segundos para terminar.
- **Falar com a sala:** oito frases prontas, na voz do seu piloto. **G** ou de **1** a **8** no teclado, direcional para baixo no controle, o balão na tela de toque.
- **Alguém saiu?** A máquina assume o kart e a corrida segue. Se foi quem cuidava da sala, outra pessoa passa a cuidar dela.
- **Foi a outro aplicativo antes da largada?** A sala mostra **Já volta**, e a corrida começa sem esperar. A máquina guia no seu lugar até você voltar.
- **A rede caiu, ou o jogo fechou?** Ele procura a sala sozinho. Se fechou, **Jogar em rede** mostra a sala de onde você saiu, e dá para voltar para a mesma corrida.
- **Largou o controle?** Depois de vinte segundos sem nenhum comando, a máquina guia devagar por você até alguém mexer.
- **Taças:** o número ao lado do nome, na sala, é quantas corridas a pessoa já ganhou ali.
- **Sala aberta a qualquer pessoa:** ninguém vê o nome que você digitou, só o piloto, e ninguém escreve nada. Cada pessoa pede uma pista, o jogo sorteia entre os pedidos e a corrida começa sozinha quando chega gente.
- **Navegador:** não há versão para jogar pelo navegador.

A partida usa a porta **UDP 24810**, ou uma das seguintes se ela estiver ocupada; a procura por salas, a **UDP 24811**.

## Conquistas

São 45, em **Conquistas**, na primeira tela. Contam em qualquer aparelho, sem internet e sem conta. Para ligar no Game Center, no Play Games ou na Steam, siga [docs/lojas.md](docs/lojas.md).

## Abertura

"A rua é da gente" toca na primeira vez que o jogo abre. Segure qualquer botão, tecla ou o dedo na tela para pular. Para rever: **Controles**, **Rever a abertura**. O roteiro está em [docs/abertura.md](docs/abertura.md).

## Itens

| Item | Efeito |
|---|---|
| Caldo de cana | Turbo e motor frio |
| Moedas | Mais três moedas |
| Sombrinha | Apara um ataque |
| Bolo de rolo | Fica na rua, atrás de você |
| Tapioca | Fica na rua e gruda quem pisa |
| Coco verde | Vai em linha reta e quica nos muros |
| Mangas | Três: giram em volta do kart e podem ser lançadas uma a uma |
| Caranguejo | Persegue o próximo kart à frente |
| Tubarão | Vai atrás do primeiro colocado |
| Clarim de frevo | Empurra quem está perto e limpa a rua |
| Mela-mela | Suja a tela de quem está à frente |
| Toró | Chuva: todos os outros perdem velocidade e aderência |
| Rojão | Arrancada curta e muito rápida, que atropela |
| Galo | Alguns segundos invencível e mais veloz |

Quem está atrás recebe os itens mais fortes. Tubarão, Galo, Toró e Rojão não saem nos primeiros 20 segundos.

## Opções

Gráficos (Baixa, Média, Alta, Ultra), volume da música, dos efeitos e da narração, resposta do volante (Suave, Normal, Rápida), desfoque de movimento, fluidez e tela cheia. Com a fluidez em Automática, o jogo baixa um pouco a resolução do cenário quando a cena pesa e volta a subir quando sobra folga; o painel continua nítido. Escolhas e recordes ficam guardados no computador.

**Teste do aparelho.** Em Vídeo, "Testar agora" põe a máquina para correr sozinha por um minuto, mede os quadros em cada nível, sempre no mesmo trecho, e deixa o jogo no maior que o aparelho segura. No fim dá para mandar um relatório para quem faz o jogo: ele leva o modelo do aparelho e os números, sem nome, conta ou lugar. O teste não mexe na carreira nem nos recordes.

## Ruas vivas

Cadeiras de bar, cones, cocos, caixas e bolas ficam soltos na rua e voam quando um kart bate neles. Pombos levantam voo, o vira-lata caramelo corre atrás de quem passa, tainhas saltam perto da ponte e capivaras e guaiamuns olham da beira. No meio da prova podem vir uma bola na rua, fogos, papel picado, cocos caindo e uma rajada de vento, sempre em ordem diferente. Nada disso muda o resultado.

Helicópteros cruzam o céu ao longe, lanchas navegam na Bacia do Pina e no Capibaribe, e moradores acompanham a corrida das varandas. À noite, cada prédio acende parte das janelas, em tons diferentes.

As árvores são de oito tipos: oitizeiro, mangueira, fícus, castanhola, flamboyant, coqueiro, palmeira-imperial e baobá, com canteiros no pé das que ficam perto da pista. De longe, e no celular, entra uma versão mais leve de cada uma.

## O que é real e o que é estimado

**Vem do mapa:** traçado e nome das ruas, contorno dos prédios, rios, mar, pontes, relevo e a altura dos prédios que têm esse dado.

**Céu da noite:** as estrelas estão onde aparecem no Recife às 20h30 de uma terça de Carnaval (17/02/2026), mais brilhantes do que a cidade deixa ver. A Lua foi posta onde o jogo precisa de luz, não na posição do dia.

**É estimativa:** a altura dos demais prédios, as fachadas, as cores do casario e o desenho dos monumentos. Nas cinco pistas da Copa Coração do Recife, cores e formas dos prédios mais visíveis foram conferidas em fotos de rua abertas.

**Ladeira da Sé:** a volta segue as ruas do mapa, e as fachadas foram levantadas uma a uma em fotos de rua abertas: lugar e largura de cada casa, portas, janelas, cores e platibandas, em mais de 500 casas e muros. A altura da rua também foi medida nessas fotos no Carmo, no Alto da Sé, na Misericórdia (28 m de queda em 160) e na Quinze de Novembro. O tom do asfalto da avenida segue o das fotos.

São estimativa, nessa pista:

- a forma da subida, do pé da ladeira ao largo da Sé: vem do relevo de satélite, preso às alturas medidas nas duas pontas;
- o vale dos Quatro Cantos, lido numa foto só, com margem de 1,5 m;
- as frentes de dois trechos da subida, logo depois do pé da ladeira e entre o cruzamento da Rua do Bonfim e o largo da Sé, que só aparecem numa vista aérea antiga (de lá vêm telhados, muros, cores e volumes);
- as pinturas de parede: o lugar, o tamanho e o assunto são os das fotos, mas os desenhos são próprios;
- os fundos, os lados e os telhados das igrejas e dos palácios, a encosta atrás do mirante e a mata atrás do museu;
- a ruína do Senado da Câmara, na Ribeira: só encontramos foto da placa com a estrela.

As ruas mais estreitas ganharam largura para a corrida. De fachada a fachada, a São Bento tem uns 8 m e a Misericórdia uns 11; no jogo, as duas têm de 12 a 13, e por isso alguns prédios recuaram de 1 a 4,5 m.

**Ladeiras de Olinda e Travessia:** as duas passam pelo Alto da Sé e usam os mesmos modelos da Ladeira da Sé. São comuns às duas a Sé, a Caixa d'Água, o Museu de Arte Sacra, o Observatório e o Carmo; nas Ladeiras entram também São Pedro, a Misericórdia e a Academia, e na Travessia, o Mercado Eufrásio Barbosa. Para a rua alargada caber, saíram do lugar a Misericórdia (6,8 m), a Caixa d'Água (5,4), o Museu e a Academia (4,4), o Eufrásio (2,6) e a Sé (2,5). Onde a rua é a mesma, o casario, os muros, as barracas e o mirante também são os medidos nas fotos: 328 m no Alto da Sé e 198 m na Avenida Liberdade, nas Ladeiras; 154 m no Alto da Sé e 724 m na Avenida Sigismundo Gonçalves, na Travessia. No resto dessas duas pistas, o casario segue o contorno do mapa, com fachadas e cores estimadas.

**Corra na sua rua e a cidade aberta:** vêm de mapas e de satélites abertos as ruas com nome e mão, o contorno dos prédios, a água, as praças, as árvores (lugar e altura) e o relevo. A altura dos prédios é a do mapa quando existe e, nos outros, uma estimativa por satélite, de quatro em quatro metros. São **inventados** as fachadas, as cores, os muros, os postes, os carros e as pessoas, sorteados conforme o bairro: sobrado colorido no sítio histórico, prédio na orla, casa com muro no subúrbio. Os monumentos das pistas prontas entram com o modelo deles, no ponto do mapa em que ficam; igreja ou mercado que não está em nenhuma pista sai inventado. As ladeiras vêm do relevo por satélite, acertado no sítio histórico de Olinda pelas alturas medidas em fotos. A rua ganha largura quando é estreita demais para os karts. **Dos viadutos**, o mapa traz o traçado, onde começam e terminam e o que passa embaixo; a altura, as rampas e os pilares são **calculados** para caber essa passagem, não medidos. Onde o mapa não tem casa na beira da calçada, o jogo sorteia muro com pilares e portão, mureta com grade, cobogó, cerca, estacionamento ou terreno aberto, na mistura que se vê em fotos de rua do Recife. Na cidade aberta, Recife Antigo e 13 de Maio são os bairros feitos à mão, com a fidelidade descrita acima.

**Torre de Cristal, de Francisco Brennand:** a forma, as cores, os azulejos e as aberturas seguem duas fotos de licença livre, uma do lado norte e outra do lado oeste, e a altura de 32 metros é a [publicada](https://pt.wikipedia.org/wiki/Parque_das_Esculturas_Francisco_Brennand). São estimativa o lado que dá para o mar aberto, as portas do sul e do leste, a beirada da coroa, o tamanho e o lugar das esculturas em volta e as pedras do molhe, uma a uma.

**Novo Cais:** o projeto ainda não existe na rua. As duas avenidas, a praça cívica no eixo da Dantas Barreto, o Parque da Orla e o térreo aberto seguem o que foi publicado; o número de torres, as alturas, as posições e as cores são estimativa. Uma torre aparece em obras por escolha do jogo.

**Cemitério de Santo Amaro:** as alamedas, a capela central e os contornos vêm do mapa; os túmulos são inventados e não têm nome.

 O mastro em A da Ponte Estaiada é uma interpretação: não encontramos fonte para a forma e a altura exatas.

**É do jogo:** público, bandeirinhas, muretas, itens e a largura das ruas mais estreitas.

## Exportar

Com os modelos de exportação do Godot 4.6.3 instalados:

```bash
tools/exporta_pc.sh windows
```

```bash
tools/exporta_pc.sh linux
```

Eles gravam `FrevoKart-Windows.zip` e `FrevoKart-Linux.zip` em `../entrega/`, com as texturas de 2K e 4K em `hd.pck`, ao lado do jogo. O tamanho do pacote não limita a qualidade. Para Mac (Apple Silicon e Intel):

```bash
tools/exporta_mac.sh
```

Ele converte as texturas para o formato dos chips da Apple numa cópia do projeto e grava `../entrega/FrevoKart-Mac.zip`, sem a assinatura paga da Apple. A primeira vez demora mais.

Para Android, além do modelo de exportação, são precisos o Java, um SDK com `adb`, `apksigner` e `zipalign`, e uma chave de assinatura sua. A chave não entra no repositório, e uma atualização só instala por cima se usar a mesma chave:

```bash
SDK_ANDROID=/pasta/sdk CHAVE=/pasta/chave.keystore CHAVE_SENHA=senha tools/exporta_android.sh
```

O Godot deixa céus e texturas soltos dentro do APK. O roteiro os comprime sem perder nada (`tools/aperta_apk.py`), alinha e assina de novo. Na versão 2.4, 492 MB viraram 418 MB; outros 42 MB já tinham saído antes, com as pistas em Brotli (`tools/comprime_cenas.py`).

Windows, Linux e Android levam os shaders já montados no pacote (o "shader baker" do Godot): sem isso, a primeira corrida parava para montar um por um, e num celular a carga podia congelar. Por isso a exportação precisa de uma placa de vídeo com Vulkan, ou do `xvfb-run` com a de mentira do Mesa, que os roteiros já chamam. Três cuidados:

- O motor só leva prontos os shaders dos materiais que encontra em arquivo. Material novo, ainda mais se nasce em código? Rode os dois comandos de `materiais` da seção Testes e faça commit de `materiais/codigo/`.
- O nome de cada shader depende de ajustes que no celular têm outro valor. `tools/ajustes_celular.py` põe esses valores na cópia que vira APK; sem ele, o aparelho procura outros nomes e monta tudo de novo.
- Confira com `tools/simula_celular.sh pasta`, que faz um pacote de Linux que pensa ser um celular, e `python3 testes/shaders_prontos.py pasta`: nenhum shader pode ser montado na hora.

O Mac não aceita shaders montados fora de um Mac. Lá, na primeira abertura de cada versão, o jogo os monta antes do menu, com as pistas passando na tela e uma barra (`Jogo.monta_shaders()`). Todos os núcleos trabalham juntos, e os de celular (`cel_*`) ficam de fora. O tempo gasto sai no registro do jogo. O motor do Mac ainda compilaria todas as versões de cada shader, mesmo as que nunca aparecem: a variável `GODOT_MTL_SHADER_LOAD_STRATEGY=lazy`, que vai no `Info.plist` do aplicativo (`export_presets.cfg`), deixa só as usadas.

O jogo em rede pede duas permissões no Android (internet e receber difusão no Wi-Fi) e, no Mac, o texto que explica o uso da rede local. As três estão em `export_presets.cfg`.

No celular o jogo usa o modo Mobile do Godot. A folhagem é própria (`shaders/folha_leve.gdshader`) e, em Baixa e Média, rua, paredes e água usam os shaders `*_leve`, com bem menos leituras por pixel. A resolução do 3D vai de 540 linhas (Baixa) a 1080 (Ultra), e a simulação roda a 60 passos por segundo, metade do computador. Trânsito, pedestres, aves, pipas e barcos são calculados noutro núcleo (`scripts/vida.gd`).

**Peso.** Na importação de cada pista, `tools/importa_pista.gd` separa dos prédios o que de longe não se vê: frisos, grades e caixilhos, aparelhos e guarda-corpos, letreiros. Eram de 41% a 71% dos triângulos dos prédios, desenhados até meio quilômetro à frente e outra vez na sombra. Agora cada grupo some na distância em que teria um ponto na tela (`Pista._alcances()`). O que sobra, paredes e telhados, vai em pedaços de 85 m, e a placa só recebe os que a câmera vê. Na Baixa do celular, contando a sombra, o Recife Antigo caiu de 893 para 604 mil triângulos por quadro, e a Orla de Boa Viagem, de 476 para 207 mil. No pacote do Android, o grão fino dos karts (`micro_*`) vai em 512 pontos: 22 MB a menos, sem diferença que se veja na tela.

**Calor.** Em Quadros, o Equilibrado (padrão) corre a 60 enquanto o aparelho está frio e passa a uma fração exata da tela quando ele amorna: 40 quadros em telas de 120 Hz, 45 nas de 90 Hz e 30 nas de 60 Hz. Se o Android não informar a temperatura, fica na fração desde o começo. O Livre não tem limite: pede confirmação antes de ligar, e o calor só mexe na imagem, nunca nos quadros; se o aparelho esquentar, a corrida mostra um aviso. Na pausa e no menu parado o jogo cai para 30. Com a Fluidez em Automática ele lê a folga de temperatura do Android a cada 10 segundos e alivia em três degraus: menos nitidez e sombra mais curta, menos quadros e, por fim, o mínimo. A imagem volta inteira quando o aparelho esfria. O Medidor mostra essa folga: 100% é quando o Android começa a frear.

**Sombra e granulado.** O motor amacia a beira da sombra lendo pontos sorteados, outros a cada pixel. Com poucos pontos ou borrão largo, a beira vira granulado; com um ponto só, que era a Baixa, é granulado puro e custa mais que a sombra seca. A tabela `Jogo.SOMBRA` só usa os dois extremos: sombra seca, ou bastante ponto num borrão curto. Pelo mesmo motivo a penumbra variável do sol (`light_angular_distance`) fica desligada.

O desenho em núcleo separado do Godot (`--render-thread separate`) foi testado e deixado de fora: o jogo trava ao fechar. Em Opções, Vídeo, o Medidor mostra quadros por segundo e onde o tempo é gasto; em rede, também a demora, o caminho e o tráfego.

O `pacote_hd.gd` monta o pacote opcional de texturas em alta.

## Refazer o conteúdo

Tudo é gerado por código, em `tools/`. Depois de rodar qualquer um destes, importe de novo com `godot --headless --import`.

| Arquivo | O que faz |
|---|---|
| `01_baixar_mapa.py` | Baixa ruas, prédios, água e verde do Overture Maps |
| `14_cidade.py` | As duas cidades inteiras num arquivo só, `dados/cidade.bin`, para o Corra na sua rua e o mundo aberto. Calcula a altura de cada viaduto pelo que passa embaixo, põe cada lago num nível só e acerta os nomes que o mapa traz sem acento (`acentos.py`). Antes dele: `01_baixar_mapa.py pasta --cidade` e `14_cidade_fontes.py` (alturas, copas e relevo; precisa de rasterio, pyproj e scipy) |
| `17_lugares.py` e a pasta `lugares/` | Lugares famosos que não estão em nenhuma pista, um arquivo para cada: o modelo, o contorno no mapa, o que o narrador e a placa dizem. `17_lugares.py id` refaz um; `--junta` põe todos em `dados/marcos.json`. Depois: importar, olhar com `testes/marco_lados.tscn` e rodar os testes da cidade |
| `18_radio.py` | As músicas da cidade aberta, nota por nota: maracatu, coco, brega e choro. Para a página, os trechos do rádio e o frevo separado por naipe |
| `19_ambiente.py` | Os sons de lugar da cidade aberta: mar, rio, mangue, aves, rua, feira, torcida, grilos, sino, navio, avião, trem e coruja |
| `15_marcos.py` | Tira os monumentos das pistas prontas para o Corra na sua rua: um modelo de cada em `modelos/marcos/`, e o lugar, o contorno e o chão em volta em `dados/marcos.json`. Mudou um monumento numa pista? Rode de novo |
| `20_frestas.py` | Fecha as frestas dos monumentos: lê a lista de paredes vistas por trás, escrita por `testes/avesso.tscn`, e dá a elas o outro lado. Com `--espelho`, acerta a textura espelhada, que fazia a parede sair preta (o porquê está em `malha.desvira`) |
| `16_pagina.py` | Tira do próprio jogo a logo, o mapa das ruas, as fotos e os sons da página de lançamento (`docs/index.html`) e os põe em `docs/pagina/`. Mudou a cidade, um piloto, um postal, uma música ou uma fala do narrador? Rode de novo. Os pilotos e monumentos de girar vêm de `testes/giro.tscn`; o filme da capa, de `testes/filme.tscn`; as etapas da construção, de `testes/etapas.tscn` |
| `02_gerar_pistas.py` | Monta uma pista a partir do mapa. `gerar_tudo.sh` faz todas e a linha de corrida |
| `retornos.py`, `bairros.py`, `ruas_vivas.py`, `objetos.py` | Usados pelo anterior: a volta fechada da Via Mangue, os marcos dos bairros, a vida das ruas e seus objetos |
| `ladeira_se.py`, `casario.py`, `murais.py`, `alto_da_se.py`, `igrejas_olinda.py`, `marcos_olinda.py`, `ribeira_olinda.py`, `barracas.py` | Usados pelo gerador na Ladeira da Sé: a altura da rua, as casas uma a uma (descritas em `fontes/ladeira_se_casas.txt`, com o formato explicado no alto do `casario.py`), as pinturas de parede, os marcos e as barracas |
| `livre.py` | Usado pelo gerador no Recife Antigo e no 13 de Maio: o bairro inteiro do mundo aberto e o mapa de colisão. Depois rode `linha.py` com o nome da pista |
| `livre_vivo.py` | Depois do `livre.py`: calçadas por onde se anda, rodas de frevo, rampas e barracas do mundo aberto |
| `12_abertura.py` | Trilha, falas e tempos da abertura |
| `filme_abertura.sh` | Grava a abertura em MP4, quadro a quadro, com o som |
| `13_palcos.py` | Pedaços curtos de cinco pistas, usados pela abertura |
| `03_modelos.py` | Karts, pilotos, árvores e mobiliário urbano |
| `04_texturas.py` | Texturas de 1K. Com `hd`, as de 2K e 4K |
| `05_sons.py` | Músicas e efeitos |
| `06_materiais.py` | Materiais |
| `07_ceus.py` | Céus HDR |
| `10_estrelas.py` | Estrelas e Via Láctea nas posições reais, vistas do Recife, e a Lua |
| `itens.py` | Os itens da corrida |
| `pecas.py` | Carrocerias, rodas e enfeites da garagem |
| `soltos.py` | Objetos que os karts derrubam e bichos das ruas |
| `torre.py` | A Torre de Cristal, as esculturas e o molhe de pedra. Usado pelo gerador de pistas |
| `formas.py` | Folha de discos e anéis dos painéis (`texturas/formas.png`). A de itens vem de `testes/icones_itens.tscn` |
| `08_mapa_geral.py` | Mapa das duas cidades na seleção de pistas |
| `09_narracao.py` | Falas do narrador e frases rápidas dos pilotos, com as vozes da ElevenLabs anotadas em `dados/voz.json` (ou com o Kokoro, de graça) |
| `falas_cidade.py` | O que o narrador diz na cidade aberta: 126 bairros, cada lugar famoso, entregas e rachas. Usado pelo anterior |
| `sotaque.py` | O sotaque do Recife para o Kokoro: S chiado, T e D secos em "noite" e "dia", R soprado, "ou" e "ei" curtos |
| `10_sombras.py` | Modelos leves dos karts, usados só para a sombra |
| `comprime_cenas.py` | Encolhe as pistas e os outros modelos na exportação, sem perda. Precisa de `pip install zstandard brotli`. Na primeira vez leva uns quinze minutos; depois, só refaz o que mudou |
| `importa_pista.gd` | Roda sozinho ao importar uma pista: separa frisos, grades e letreiros dos prédios em pedaços, que somem de longe |
| `ajustes_celular.py` | Roda na exportação para Android: grava no pacote os ajustes de imagem do celular, para os shaders prontos servirem |
| `aperta_apk.py` | Roda na exportação para Android: comprime céus e texturas dentro do APK, sem mudar a imagem. Com `pip install deflate`, encolhe uns 2,5 MB a mais |
| `simula_celular.sh` | Pacote do Linux com os ajustes do celular, para medir aqui o que o APK faz |
| `confere_texturas.py` | Diz se alguma textura ficou sem versões menores ou sem compressão, e se alguma de chão repete à vista |
| `confere_soltos.py` | Procura o que flutua: tudo o que está esculpido na pista tem de encostar em algo que toca o chão |
| `elenco.py` | Monta a foto do elenco deste arquivo (`docs/pilotos.jpg`) com os retratos da interface |
| `voz.py` | Procura, cria e prova vozes da ElevenLabs para a narração, em dois modos: a voz direta, ou só o timbre dela sobre a fala com sotaque do Recife |
| `pacote_hd.gd` | Junta as texturas de 2K e 4K em `hd.pck`, que os pacotes de Windows e Linux levam |
| `rotas.py`, `marcos.py`, `linha.py` | Percursos, monumentos e linha de corrida dos rivais |
| `esculpe.py`, `pilotos.py` | Escultura dos pilotos (todos, menos o Quackbo) e do fraque que o Boneco só mostra em pé (`modelos/traje_boneco.glb`) |
| `gigantes.py` | Os bonecos gigantes que atravessam a rua em Olinda, o de fraque e a moça de saia rodada (`python3 tools/03_modelos.py so=gigantes`) |
| `malha.py` | Grava os modelos em `.glb` |

O que instalar (além do `ffmpeg`, usado pelos sons):

```bash
pip install numpy scipy shapely networkx pyarrow pillow numba scikit-image meshoptimizer
```

**Pistas.** O relevo não vem no `01_baixar_mapa.py`. Ele usa os blocos "terrarium" do AWS Terrain Tiles, zoom 14, salvos em `dem/X_Y.png` dentro da pasta de dados.

```bash
python3 tools/01_baixar_mapa.py /pasta/dos/dados
```

```bash
RAW=/pasta/dos/dados tools/gerar_tudo.sh /tmp
```

```bash
RAW=/pasta/dos/dados python3 tools/08_mapa_geral.py
```

**Pilotos.** Diga quais refazer. Com `--rascunho` sai mais rápido e com menos detalhe.

```bash
python3 tools/03_modelos.py ursa sahur
```

Mudou a aparência de um piloto? Refaça também os retratos da interface (este comando precisa de tela):

```bash
godot res://testes/retratos.tscn -- --saida="$PWD/texturas/retratos"
```

E a foto do elenco, que sai deles:

```bash
python3 tools/elenco.py
```

**Ícone.** O primeiro comando fotografa a Passista na derrapada, o segundo fotografa o pneu, e o terceiro monta e grava o ícone de cada sistema (os dois primeiros precisam de tela). Para usar a proposta com o nome do jogo e o pneu, acrescente `--qual pneu` ao terceiro.

```bash
mkdir -p /tmp/icone && godot res://testes/icone.tscn -- --cena=derrapa --saida=/tmp/icone
```

```bash
godot res://testes/icone.tscn -- --cena=pneu --saida=/tmp/icone
```

```bash
python3 tools/icone.py /tmp/icone --grava
```

## Testes

Todos rodam sem tela, dentro da pasta do projeto:

```bash
godot --headless --fixed-fps 60 res://testes/interface.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/jogador.tscn
godot --headless res://testes/placar.tscn          # chegadas coladas, empate na copa, pausa no fim; repita com -- --dois
```

```bash
godot --headless --fixed-fps 60 res://testes/derrapagem.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/especiais.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/volta.tscn -- --ver=olinda
godot --headless --fixed-fps 60 res://testes/livre.tscn -- --bairro=treze_maio   # mundo aberto; também recife_antigo
godot --headless --fixed-fps 60 res://testes/vivo.tscn -- --bairro=treze_maio    # rachas, rotas, rampas, rodas e gente; também recife_antigo
godot --headless --fixed-fps 60 res://testes/conquistas.tscn                       # lista, contagem e lojas de mentira
godot --headless res://testes/abertura.tscn                                        # percorre a abertura inteira
godot --headless --fixed-fps 60 res://testes/sumico.tscn -- --ver=olinda      # alguém some ou pisca?
godot --headless res://testes/ceu_mar.tscn -- --ver=novo_cais                 # helicópteros, lanchas e varandas
python3 tools/confere_rua.py                                                  # nada pode estar no meio da rua
python3 tools/confere_soltos.py                                               # nada pode estar solto no ar; de dez a trinta segundos por pista
godot --headless res://testes/aparelho.tscn                                   # o teste do aparelho mede, escolhe e devolve tudo como estava
godot --headless res://testes/projeta.tscn                                    # a conta rápida do lugar do kart na rua dá o mesmo que a completa, em todas as pistas
python3 testes/saida.py                                                       # fechar o jogo em qualquer momento, também no meio de uma carga, encerra o programa
python3 tools/confere_texturas.py                                             # toda textura do mundo com compressão da placa e versões menores
python3 testes/linhas.py                                                      # armadilhas do GDScript numa linha só; um segundo
godot --headless res://testes/compila.tscn                                    # todo script abre? dois segundos
godot --headless --script res://testes/ceu_borrao.gd                          # o desfoque de movimento deixa o céu quieto quando a câmera anda; dois segundos
python3 testes/rede.py --tudo                                                 # corridas em rede com várias cópias do jogo; uns onze minutos
godot --headless res://testes/telas_rede.tscn                                 # as telas do jogo em rede, por teclado, toque e controle
godot --headless --script res://testes/cidade.gd                              # o mapa das cidades, a busca por nome e sessenta voltas sorteadas
godot --headless res://testes/mapa.tscn                                       # a tela do mapa: toque, arrasto, busca, teclado e controle
godot --headless res://testes/rua.tscn -- --lote=5 --semente=4 --iguais       # ergue ruas sorteadas e confere se saem iguais no computador e no celular
godot --headless --fixed-fps 60 res://testes/quadras.tscn                      # cidade aberta: as quadras se encontram sem degrau, e as paredes olham para fora
godot --headless --fixed-fps 60 res://testes/caminho_livre.tscn                # cidade aberta: nenhuma rua tapada, em lugares sorteados
godot --headless --fixed-fps 60 res://testes/caminho_livre.tscn -- --viadutos --parte=0/3   # o mesmo em cima e embaixo de todos os viadutos, em três partes (0, 1 e 2)
godot --headless --fixed-fps 60 res://testes/viadutos.tscn                     # cidade aberta: todo viaduto sobe e desce sem degrau, e por baixo dele se passa
godot --headless res://testes/rua.tscn -- --viadutos --lote=8 --semente=1      # Corra na sua rua: corridas que passam por cima e por baixo de viadutos, sem nada no caminho
godot --headless --fixed-fps 60 res://testes/marco_rua.tscn                    # cidade aberta: nenhum monumento por cima de rua
xvfb-run -a godot --resolution 640x360 res://testes/avesso.tscn -- --q=0 --cru --voltas=24 --saida=/tmp/av  # os monumentos: nenhuma fresta nem parede faltando
godot --headless --fixed-fps 60 res://testes/caminhos.tscn -- --n=40           # cidade aberta: toda rota sorteada tem de ter caminho
godot --headless --fixed-fps 60 res://testes/presas.tscn                       # cidade aberta: ruas dos dois bairros feitos à mão com peça na faixa; com -- --grava, refaz a lista
python3 testes/saida.py --cidade                                              # fecha o jogo com a cidade subindo e andando por ela; com --desenha, com desenho de verdade
godot --headless --fixed-fps 60 res://testes/sons_cidade.tscn                  # cidade aberta: cada lugar com o som dele, o narrador e o rádio
godot --headless --fixed-fps 60 res://testes/telas_cidade.tscn                 # cidade aberta: o mapa e a escolha de onde sair
godot --headless --fixed-fps 60 res://testes/porta_cidade.tscn                 # cidade aberta: entra pelo menu, passa pela tela de carga e volta, várias vezes, sem deixar nada na memória
godot --headless --fixed-fps 60 res://testes/parado.tscn                       # mundo aberto: para o kart na frente de um carro e confere que o trânsito não sobe na câmera
godot --headless res://testes/anda_cidade.tscn -- "--de=rua da aurora" "--ate=avenida caxanga"   # dirige sozinho pela cidade, em tempo real
```

Estes precisam de tela, mesmo que seja a do `xvfb-run`:

```bash
godot --headless --rendering-method forward_plus res://testes/materiais.tscn -- --do_zero              # refaz materiais/codigo; rode sempre os dois, nesta ordem
godot --headless --rendering-method mobile res://testes/materiais.tscn -- --movel --toque
```

```bash
xvfb-run godot --rendering-driver vulkan --rendering-method mobile res://testes/engasgos.tscn -- --movel --ver=olinda    # shaders e peças que o jogo ainda monta durante a corrida
xvfb-run godot --rendering-driver vulkan --rendering-method mobile res://testes/painel.tscn -- --toque --saida=pasta     # fotos do painel da corrida, sem o 3D
xvfb-run godot --rendering-driver vulkan res://testes/granulado.tscn -- --ver=olinda --q=3 --saida=pasta                 # um quadro congelado, com um efeito desligado por vez; testes/granulado.py mede o ruído
xvfb-run godot --rendering-driver vulkan --rendering-method mobile res://testes/desempenho.tscn -- --movel --q=0 --grupos --ver=recife_antigo   # triângulos e desenhos por família de peças
```

```bash
godot --headless res://testes/desempenho.tscn -- --passo --movel --toque --q=0 --ver=olinda      # custo do código por segundo de jogo; não precisa de tela
```

Para a internet há um laboratório: casas, roteadores, operadoras e quedas de mentira, montados com os espaços de rede do Linux. Precisa ser root e ter o `coturn` instalado.

```bash
python3 testes/rede.py --internet                                             # corridas inteiras, cada jogo na sua casa; uns quinze minutos
python3 testes/casas.py                                                       # só o fio, entre todos os pares de roteadores
python3 testes/maratona.py --gente 6 --min 10                                 # horas de azar em dez minutos: rede, serviço e jogos caindo sem parar
node servico/teste.mjs                                                        # o serviço de salas
node servico/multidao.mjs 100 10                                              # cem pessoas de mentira tocam em Jogar agora em dez segundos
```

O jogo que vai para as pessoas usa outro motor, sem as ferramentas de desenvolvimento, e ele não perdoa erros de memória que o de casa esconde. Por isso os testes também rodam empacotados (uns 25 segundos para montar):

```bash
tools/pacote_teste.sh /tmp/teste
```

```bash
python3 testes/rede.py --tudo --pronto /tmp/teste
```

```bash
/tmp/teste/teste.x86_64 --headless --fixed-fps 60 -- --cena=volta --ver=olinda
```

| Teste | O que confere |
|---|---|
| `interface` | Percorre os menus por teclado e mouse, abre uma corrida, volta e escolhe dois jogadores. Termina em PASSOU ou FALHOU |
| `jogador` | Joga a primeira etapa da copa só por teclas, com pausa e itens, e passa à segunda |
| `derrapagem` | Mede os três níveis de turbo, quanto o kart escorrega de lado e o controle só com toques de tecla |
| `controles` | Toque, pausa, opções no meio da corrida, controle externo, inclinação e os quatro níveis de qualidade. Rode com `--rendering-method mobile` e `-- --toque` |
| `especiais` | Solta o golpe de cada piloto e confere o efeito de cada um. Termina em PASSOU ou FALHOU |
| `carreira` | Capítulos, estrelas, moedas, cadeados e montagem de cada peça. Termina em PASSOU ou FALHOU |
| `fala` | Toda fala pedida tem som, a contagem da largada sai inteira, e as falas importantes esperam a vez em vez de sumir. Termina em PASSOU ou FALHOU |
| `rede.py` | Abre de duas a quatro cópias numa sala e compara o que cada uma viu: posição dos karts, ordem, placar e pontos. Inclui rede ruim, apagão, aparelho travado, quem cai na corrida ou durante a carga, quem sai, quem chega atrasado, quem volta com a rua ainda montando, quem manda mensagens tortas e o caminho inteiro pelos botões. Na tela de quem ficou, nenhum kart pode pular |
| `rede.py --internet` | O mesmo com cada aparelho numa casa: roteadores de oito tipos, 4G, Wi-Fi ruim, troca de rede no meio da corrida, celular que sai da tela, queda do serviço e de quem cuida da sala |
| `casas.py` | Um dono e um convidado para cada par de roteadores: por qual caminho a conversa passa, e se nada se perde. Com `--caso`: troca de rede, rede que some por seis segundos, porta aberta no roteador, repassador que reinicia ou só fala TLS, linha entupida e operadora que troca o endereço da casa |
| `maratona.py` | Várias pessoas correndo sem parar enquanto tudo falha em volta; a cada rodada, todos têm de estar de novo na mesma sala. Com `--carga`, a rua demora como num celular lento |
| `lixo` e `fio` | Milhares de mensagens tortas contra a sala e contra o fio: nada pode quebrar, nem fazer o motor reclamar |
| `telas_rede` | Sala, lista, endereço, código, convite, frases, apelido, escolha de piloto e pista |
| `cidade`, `mapa`, `rua` | Corra na sua rua: a busca, a tela e a montagem. `rua` mede o tempo, conta os triângulos, procura degraus na pista e compara a mesma rua erguida em aparelhos diferentes; monumento em cima da rua ou ladeira de mais de 25% é erro. Com tela, `--s=marcos` fotografa cada monumento do caminho e `--s=ladeiras`, cada placa de ladeira. Com `--ver=rua --rua="rua do futuro"`, o teste `volta` corre a prova inteira |
| `todas_ruas` | Cada rua da busca, uma por uma, tem de render uma corrida, em volta ou de ponta a ponta. Os comandos estão no alto de `testes/todas_ruas.gd` |
| `volta` | Oito rivais correm uma prova inteira na pista de `--ver` |

`foto`, `vitrine`, `gestos`, `retratos`, `miniaturas` e `itens` não são testes: servem para fotografar pistas, modelos e comemorações. `desempenho` mede o custo de desenho de uma pista (precisa de tela).

## Livro de arte

O livro que conta o desenvolvimento fica em `livro/` e é atualizado a cada mudança que se vê ou se sente no jogo:

```bash
livro/atualiza.sh "título curto" "o que mudou e por quê, em 1 a 3 frases"
```

Dá para acrescentar imagens no fim do comando.

## Créditos

- **Mapa:** © OpenStreetMap contributors (licença ODbL), via Overture Maps Foundation.
- **Fotos de rua usadas como referência (nenhuma está no jogo):** colaboradores do Mapillary (CC BY-SA 4.0) e do Wikimedia Commons, nas páginas do Parque 13 de Maio, da Faculdade de Direito, da Avenida Rosa e Silva, do Cemitério de Santo Amaro e de Olinda (Carmo, São Pedro, Alto da Sé, Misericórdia, Ribeira, São Bento, Prefeitura e Mercado Eufrásio Barbosa). Os catorze lugares novos da cidade aberta (`tools/lugares/`) também foram medidos em fotos do Mapillary, menos o Castelo da Várzea, que nenhuma mostra. No Mapillary, a maior parte das fotos de Olinda é de kaart_4, Kaart_Local, jpguimas11, raphaelmirc, raphaelmirc2022, gweber e janvanbekkum.
- **Mercado da Ribeira:** além das fotos, a descrição publicada pelo [Diario de Pernambuco](https://www.diariodepernambuco.com.br/vida-urbana/2026/04/11712870-mpf-investiga-risco-de-desabamento-no-mercado-da-ribeira-em-olinda-laudos-de-iphan-e-defesa-civil-apontam-irregularidades-ha-anos.html) e pela [Folha de Pernambuco](https://www.folhape.com.br/noticias/olinda-lanca-edital-para-restauracao-do-mercado-da-ribeira/486162/).
- **Torre de Cristal:** fotos usadas como referência, nenhuma está no jogo: "Torre de Cristal - Parque de Esculturas Francisco Brennand", de A. Júnior (CC BY 2.0), e "Crystal column sculture in Recife, Brazil" (CC0), as duas do Wikimedia Commons.
- **Relevo:** AWS Terrain Tiles (Mapzen/Tilezen).
- **Cidade aberta e Corra na sua rua:** além do mapa acima, altura de prédios do [Open Buildings 2.5D Temporal](https://developers.google.com/earth-engine/datasets/catalog/GOOGLE_Research_open-buildings-temporal_v1), do Google (CC BY 4.0), e copas de árvores do [Canopy Height Maps v2](https://registry.opendata.aws/dataforgood-fb-forestsv2/), da Meta e do World Resources Institute (CC BY 4.0), as duas convertidas para o formato do jogo. O relevo foi produzido com o Copernicus WorldDEM-30 © DLR e.V. 2010-2014 e © Airbus Defence and Space GmbH 2014-2018, cedido no programa COPERNICUS pela União Europeia e pela ESA; todos os direitos reservados.
- **Céu da noite:** posições das estrelas do catálogo do d3-celestial (© Olaf Frohn, licença BSD de 3 cláusulas); Via Láctea a partir do panorama de ESO/S. Brunier (CC BY 4.0, recortado, projetado e recolorido); Lua da NASA/GSFC/Arizona State University (domínio público).
- **Letras:** Lilita One e Barlow Semi Condensed, licença SIL OFL, em `fontes/OFL.txt`.
- **Quackbo:** personagem original do autor do jogo, com modelo 3D feito em Gemini Nano Banana e Hyper3D.
- **Tung Tung Tung Sahur:** personagem de um meme da internet, criado por terceiros. **Verifique os direitos antes de vender ou publicar o jogo comercialmente**, ou retire o personagem.
- **Demais modelos, texturas, sons e músicas:** criados para este jogo. Parte dos sons de lugar da cidade aberta foi gerada com a ElevenLabs, em plano pago; o resto, as músicas incluídas, sai dos programas em `tools/`.
- **Vozes:** sintéticas, da ElevenLabs, geradas em plano pago por `tools/09_narracao.py` e `tools/12_abertura.py`. O narrador, a Passista e a La Ursa têm vozes criadas para este jogo, com sotaque do Recife. O menino usa uma voz pronta do serviço. No coro do "Pirangueiro!", metade das vozes foi criada para o jogo e metade vem da biblioteca da ElevenLabs. Até a versão 2.0 a narração era do Kokoro (modelo aberto, licença Apache 2.0), que continua como alternativa gratuita nas ferramentas.
- **Motor:** Godot Engine, licença MIT.
