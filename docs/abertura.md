# Abertura do Frevo Kart: "A rua é da gente"

**Duração:** 1 min 23 s. **Quando toca:** na primeira vez que o jogo abre, antes do menu. Depois fica em Controles, "Rever a abertura".
**Pular:** segurar qualquer botão, tecla ou o dedo na tela por meio segundo. O aviso só aparece depois do primeiro toque.
**Como é feita:** em tempo real, com os karts, os pilotos e as ruas do próprio jogo. Nada de vídeo gravado: ela roda na resolução de cada aparelho.
**Onde está:** cena em `scripts/abertura.gd`, som e tempos em `tools/12_abertura.py`, lugares em `tools/13_palcos.py`.
**Quem fala:** o narrador, a Passista e La Ursa têm vozes criadas para o jogo; o menino usa uma voz pronta; o coro soma oito. Todas são da ElevenLabs e estão em `dados/voz.json`. O "quack" é feito por código.

## A ideia

Fim de tarde no Recife. A cidade está parada de calor. Um menino acha uma chave de ignição no meio da praça do Marco Zero, em cima da rosa dos ventos, e gira. O ronco corre pelas pontes, sobe a ladeira de Olinda e acorda todo mundo que o Carnaval deixou dormindo. Em um minuto a cidade inteira está na linha de largada.

O fio da história é o **som**: começa com um motor sozinho, cada personagem que chega soma um instrumento, e quando o último entra o frevo está completo.

## Luz e cor

- O sol se põe do lado da cidade, atrás dos prédios do Recife Antigo. A luz entra baixa pelas ruas, laranja, e estica as sombras na direção do mar. O sol nunca fica no meio do quadro, para não ofuscar.
- O começo é quase sem cor: areia, ferrugem, água parada. Cada personagem traz a sua cor. No último plano estão todas juntas.
- A cena termina na hora azul, com as janelas dos prédios já acesas.

## Os planos

### 1. O calor (0:00 a 0:08)
**Lugar:** Marco Zero, rente ao chão.
**Imagem:** o ar treme em cima da pedra quente. Uma sombrinha de frevo esquecida roda devagar com o vento e para. A câmera sobe só um palmo e mostra a praça vazia, com a Torre de Cristal do outro lado da água.
**Câmera:** lente longa, quase parada.
**Som:** vento, água batendo no cais, uma gaivota. Nenhuma música.
**Narração:** "Tem dia que o Recife para. Quarenta graus, nem o vento quer trabalhar."

### 2. A chave (0:08 a 0:14)
**Imagem:** um menino de camisa listrada chega chutando uma latinha. A latinha bate num kart coberto por uma lona velha. Ele puxa a lona, vê a chave no contato e olha para os dois lados.
**Câmera:** na altura dos olhos dele; corta para a mão na chave, bem de perto.
**Som:** o tecido, o metal da chave, um segundo de silêncio.
**Fala do menino, baixinho:** "Só um pouquinho..."

### 3. O ronco (0:14 a 0:21)
**Imagem:** ele gira. O escapamento cospe uma bola de fogo e a praça inteira se arrepia: os pombos sobem de uma vez e a cor volta para a cidade.
**Câmera:** voa junto com os pombos, por cima dos telhados, em direção às pontes.
**Som:** o ronco vira a primeira batida da música, só uma caixa de frevo.

### 4. Boa Vista, Rua da Aurora (0:21 a 0:28)
**Imagem:** a barra de ensaio está na calçada. **Amandinha**, ruiva, de olhos castanhos, sobe na ponta, faz a pirueta e, quando termina de girar, já está sentada no kart.
**Câmera:** gira ao contrário dela; o corte fica escondido no giro.
**Som:** uma sineta entra na música.
**Mais adiante:** **MC Passinho** está na calçada, com a caixa de som do lado. Ele solta dois tempos do passinho do Jamal e o grave entra.

### 5. Parque da Jaqueira (0:28 a 0:32)
**Imagem:** **Mel Cabrita**, a maltês branquinha, cochila em cima do volante. Levanta a cabeça. **Capivara do Capibaribe** se sacode ao lado, molhada, sem pressa nenhuma. As duas se olham. Mel late uma vez e dispara. A Capivara espera a poeira baixar, boceja e vai atrás.
**Câmera:** de frente para o kart, na altura do volante.
**Som:** o latido cai certinho no tempo da música.

### 6. Olinda, Rua do Amparo (0:32 a 0:42)
**Imagem:** o **Boneco Gigante** está dormindo encostado num sobrado; a **Passista** bate com a sombrinha no pé dele. Ele acorda de um pulo e desce a ladeira arrastando as bandeirinhas da rua. **Papangu**, **Bumba Meu Boi** e **Maestro** vêm atrás, um de cada vez.
**Câmera:** desce a ladeira de costas, na frente deles, quase sendo atropelada.
**Som:** os metais entram um por um. O Maestro rege de dentro do kart.
**Fala da Passista:** "Simbora, que hoje a ladeira é nossa!"

### 7. As pontes e o mangue (0:42 a 0:51)
**Imagem:** cortes rápidos, dois segundos cada um:
- o **Caranguejo** sai da lama do mangue já buzinando;
- o **Tubarão** aparece só como barbatana no mar de Boa Viagem, e a onda larga o kart na areia;
- o **Caboclo de Lança** e a **Cangaceira** se emparelham na ponte, se medem e aceleram juntos;
- o **Zé do Governo** ainda está na fila do pão, com a camisa da bandeira. Olha o relógio e corre.

**Câmera:** cada corte continua o movimento do anterior, sempre da esquerda para a direita.
**Som:** o ritmo dobra.

### 8. O pedágio (0:51 a 1:01)
**Lugar:** a entrada do Marco Zero.
**Imagem:** todos freiam. No meio da rua está a **La Ursa**, de braços cruzados, com o chapéu virado para cima no chão. Ninguém passa sem pagar. Cada um joga uma moeda. O **Quackbo** chega por último, encosta, olha para o chapéu, olha para ela e não paga.
**Câmera:** a mesma altura dos olhos da La Ursa, parada; os karts é que entram e saem do quadro.
**Som:** a música some. Fica um triângulo e o barulho de cada moeda.
**Fala da La Ursa:** "A La Ursa quer dinheiro."
**Quackbo, sem piscar:** "Quack."
**Coro da praça inteira:** "PIRANGUEIRO!"

### 9. O taco (1:01 a 1:09)
**Imagem:** uma sombra comprida cobre o grid. Três batidas: tung, tung, tung. A cada uma, as moedas pulam no chapéu. O **Tung Tung Tung Sahur** vem andando contra a luz, com o taco na mão. Ele para, encara a câmera, levanta o taco... e acerta com carinho um sino de largada.
**Câmera:** de baixo para cima, chegando perto a cada batida.
**Som:** só as três batidas e, depois do sino, silêncio.
**Lá do alto:** o **Galo da Madrugada** abre as asas em cima da ponte, enorme, e canta.

### 10. A largada (1:09 a 1:17)
**Imagem:** o canto do Galo é o sinal. Dezoito karts arrancam ao mesmo tempo. Fogo no escapamento, faísca na pedra, confete, moeda voando. Passam pela câmera, atravessam a ponte e somem na direção do sol. O menino do começo fica para trás, dando pulos, com a lona nas costas como se fosse capa.
**Câmera:** começa no chão, deixa os karts passarem por cima e sobe até ver a ponte e o Recife por cima dos telhados.
**Som:** o frevo inteiro, com todos os instrumentos que foram chegando.
**Narração:** "Só que no Recife ninguém fica parado por muito tempo."

### 11. O título (1:17 a 1:23)
**Imagem:** o rastro de luz dos karts nas ruas desenha uma sombrinha aberta, vista do alto. Ela gira uma vez, vira o logotipo **FREVO KART** e as janelas da cidade se acendem em volta.
**Som:** a última nota dos metais e um único latido da Mel.
**Texto na tela:** "Aperte para começar". O menu nasce em cima dessa mesma imagem, sem tela preta.

## No celular

A abertura usa a qualidade escolhida nas opções. No celular, o pedágio tem seis karts em vez de onze e a largada, dez em vez de dezoito. A história não muda.
