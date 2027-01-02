<p align="center"><img src="docs/capa.jpg" alt="Frevo Kart" width="100%"></p>

<h1 align="center">Frevo Kart</h1>

<p align="center"><b>Corrida de kart pelas ruas de verdade do Recife e de Olinda.</b><br>
22 pistas · 18 pilotos · carreira · tela dividida · Windows, Mac, Linux e Android · Godot 4.6</p>

---

Do Marco Zero ao Alto da Sé, o traçado de cada pista sai do mapa: rua, esquina, ponte, praça e contorno de prédio. Em cima dele tem frevo, maracatu, item voando e sol de rachar.

## O que tem no jogo

- **22 pistas em ruas reais**, com quatro horários: manhã, sol a pino, pôr do sol e noite estrelada.
- **18 pilotos** com jeito próprio, do Passista ao Tung Tung Tung Sahur, cada um com o seu golpe especial.
- **Dez modos:** carreira, corrida, corra na sua rua, copa, contra o relógio, eliminação, batalha de balões, caça às moedas, passeio e mundo aberto.
- **Corra na sua rua:** procure no mapa uma rua do Recife ou de Olinda e o jogo ergue a pista ali, na hora e sem internet, sozinho ou com amigos. Contorno e altura dos prédios, árvores e ladeiras são medidos; as fachadas são inventadas. Perto dos pontos famosos aparece o monumento deles, e rua sem saída vira corrida de ponta a ponta.
- **Mundo aberto:** sem contenções e sem tela de carga, por Recife e Olinda inteiros, com mapa, destino, entregas, rachas, trânsito e 44 lugares famosos para achar. Recife Antigo e o entorno do Parque 13 de Maio estão lá dentro feitos à mão, e também sozinhos, com sombrinhas escondidas.
- **45 conquistas**, que valem sem internet e já saem prontas para Game Center, Play Games e Steam.
- **Abertura em tempo real**, "A rua é da gente", com os dezoito pilotos.
- **Carreira em dez capítulos**, com duelos, pilotos para liberar e kart para montar peça por peça.
- **Quatro motos no lugar da dificuldade:** Cinquentinha, Pipoca 100, Leque 150 e Barro 300.
- **14 itens** da terra, narração em português e trilha própria.
- **Calor que pesa:** na hora mais quente, asfalto, motor e pneu mudam o comportamento do kart.
- **Rua viva:** plateia, ambulantes, capivaras, barcos, helicópteros e gente na varanda.
- **Dois jogadores** na mesma tela, com teclado ou controle.

## As copas

| | Pistas |
|---|---|
| **Pernambuco** | Marco Zero · Pontes do Capibaribe · Via Mangue · Orla de Boa Viagem · Ladeiras de Olinda · Travessia Recife–Olinda |
| **Bairros** | Volta do Mangue · Volta da Jaqueira · Casa Forte e Poço · Boa Vista ao Derby · Bairro Novo e Casa Caiada · Ladeira da Sé |
| **Reta Grande** | Avenida Caxangá · Avenida Agamenon · Cidade Universitária · Açude de Apipucos · Brasília Teimosa |
| **Coração do Recife** | Ilha do Porto Digital · Parque 13 de Maio · Rosa e Silva · Novo Cais · Alamedas de Santo Amaro |

<table>
<tr><td><img src="docs/cidade.jpg" alt="O Teatro de Santa Isabel visto de cima, com a cidade em volta"></td><td><img src="docs/cidade_mapa.jpg" alt="O mapa do mundo aberto, com um destino marcado"></td></tr>
<tr><td align="center">Mundo aberto: 3.303 km de rua, do Recife a Olinda</td><td align="center">O caminho até o destino, pela mão certa de cada rua</td></tr>
<tr><td><img src="docs/ladeira_se.jpg" alt="A subida da Ladeira da Sé"></td><td><img src="docs/misericordia.jpg" alt="O salto na ladeira da Misericórdia"></td></tr>
<tr><td align="center">Ladeira da Sé: a subida, com o mar atrás</td><td align="center">Ladeira da Sé: o salto na Misericórdia</td></tr>
<tr><td><img src="docs/travessia.jpg" alt="A Travessia chega à Sé no fim da tarde"></td><td><img src="docs/olinda.jpg" alt="Rua do Amparo, em Olinda"></td></tr>
<tr><td align="center">Travessia Recife–Olinda: a Sé no fim da tarde</td><td align="center">Ladeiras de Olinda: a Rua do Amparo</td></tr>
<tr><td><img src="docs/ilha.jpg" alt="Ilha do Porto Digital"></td><td><img src="docs/novo_cais.jpg" alt="Novo Cais"></td></tr>
<tr><td align="center">Ilha do Porto Digital</td><td align="center">Novo Cais, com o projeto já pronto</td></tr>
<tr><td><img src="docs/rosa_silva.jpg" alt="Rosa e Silva"></td><td><img src="docs/santo_amaro.jpg" alt="Alamedas de Santo Amaro"></td></tr>
<tr><td align="center">Rosa e Silva</td><td align="center">Alamedas de Santo Amaro</td></tr>
</table>

## Os pilotos

<p align="center"><img src="docs/pilotos.jpg" alt="Os dezoito pilotos" width="100%"></p>

## Jogar

Os pacotes prontos não ficam no repositório, por causa do tamanho.

- **Mac (Apple ou Intel):** extraia o zip e abra `Frevo Kart`. Na primeira vez, autorize em Ajustes do Sistema, Privacidade e Segurança.
- **Windows (10 ou 11, 64 bits):** extraia o zip e abra `FrevoKart.exe`. Se aparecer o aviso do SmartScreen, escolha Mais informações e Executar assim mesmo.
- **Linux (64 bits):** extraia o zip e rode `./FrevoKart.x86_64`.
- **Android (arm64):** instale o APK e permita a fonte desconhecida.
- **Pelo código:** abra `project.godot` no [Godot 4.6.3](https://godotengine.org/download/archive/4.6.3-stable/) e aperte F5. A primeira abertura importa os modelos e demora alguns minutos.

```bash
git clone https://github.com/romiounirou/frevo-kart
```

| Ação | Teclado | Controle | Toque |
|---|---|---|---|
| Acelerar | W ou ↑ | RT ou A | Automático |
| Frear e ré | S ou ↓ | LT ou B | Freio |
| Virar | A D ou ← → | Analógico | Polegar, botões ou inclinação |
| Derrapar | Espaço | RB | Derrapar |
| Item | E | LB ou X | Item |
| Golpe especial | F | Apertar o analógico | Golpe |
| Olhar para trás | Q | Y | |
| Pausa | Esc | Start | Pausa |

**Dica:** derrape até a faísca mudar de cor e solte para ganhar turbo.

## Real ou inventado?

Traçado, nomes de rua, rios, relevo e contorno dos prédios vêm do mapa. Fachadas, cores e boa parte das alturas são estimativa, feita com fotos de rua como referência. Na Ladeira da Sé, as fachadas foram levantadas uma a uma nessas fotos. O Novo Cais segue o que foi publicado do projeto, com torres e alturas estimadas. O [LEIA-ME](LEIA-ME.md) conta tudo em detalhe.

## Livro de arte

[**A arte de Frevo Kart**](livro/A-arte-de-Frevo-Kart.pdf) conta o desenvolvimento do começo até aqui, com estudos de personagem, mapas e o que deu errado no caminho.

## Para quem quer mexer

- [LEIA-ME.md](LEIA-ME.md): ferramentas, testes e como gerar cada pista.
- [CLAUDE.md](CLAUDE.md): as regras da direção do jogo.

## Créditos

Mapa © colaboradores do OpenStreetMap (ODbL), via Overture Maps. Referências de rua: colaboradores do Mapillary e do Wikimedia Commons. Motor: Godot Engine (MIT). Vozes: ElevenLabs. A lista completa está no [LEIA-ME](LEIA-ME.md#créditos).

Frevo Kart é um projeto independente, sem ligação com as marcas, os lugares ou as empresas que aparecem no caminho. Tung Tung Tung Sahur é um meme criado por terceiros.
