# Frevo Kart

Corrida de kart em 3D pelas ruas reais do Recife e de Olinda, feita em Godot 4.6. São seis pistas, dez pilotos, sete modos, catorze itens e tela dividida para dois jogadores.

## Jogar

- **Windows:** extraia o zip e abra `FrevoKart.exe`. O programa não é assinado, então o Windows pode mostrar um aviso na primeira vez.
- **Linux:** extraia o zip e rode `./FrevoKart.x86_64`.
- Deixe o arquivo `.pck` na mesma pasta do executável. O jogo usa Vulkan e precisa de placa de vídeo compatível.
- **Texturas em alta definição (opcional):** ponha o arquivo `hd.pck` ao lado do executável. Ele entra em ação nas qualidades Alta e Ultra. Sem ele, o jogo roda com as texturas normais, de 1K.
- **Pelo projeto:** abra `project.godot` no Godot 4.6.3 e aperte F5. A primeira abertura importa os modelos e demora um pouco.

Se o jogo engasgar, baixe os Gráficos em Opções.

### O que ainda não foi testado

O jogo foi feito e conferido em um servidor Linux sem placa de vídeo: as imagens saíram de desenho por software, e as corridas de teste rodaram sem tela. **Ninguém o rodou ainda em uma placa de vídeo de verdade nem em um computador com Windows.** A fluidez, portanto, é desconhecida. Controles físicos e tela de toque estão programados, mas também não foram experimentados.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Acelerar | W ou ↑ | RT ou A |
| Frear e ré | S ou ↓ | LT ou B |
| Virar | A e D, ou ← e → | Analógico esquerdo ou direcional |
| Derrapar e pular | Espaço ou Shift | RB |
| Usar item | E ou Enter | LB ou X |
| Olhar para trás | Q | Y |
| Trocar a câmera | C | Apertar o analógico direito |
| Pausa | Esc ou P | Start |

**Dois jogadores.** A tela se divide e o teclado também:

| Ação | Jogador 1 | Jogador 2 |
|---|---|---|
| Acelerar, frear, virar | W, S, A, D | Setas |
| Derrapar | Espaço ou Shift | , (vírgula) |
| Usar item | E | . (ponto) |
| Olhar para trás | Q | / |
| Trocar a câmera | C | M |

O primeiro controle é do jogador 1 e o segundo, do jogador 2. Os dois não podem escolher o mesmo piloto.

**Câmera.** São quatro visões: perto, longe, rente ao chão e dentro do kart, com as mãos no volante.

**Tela de toque.** O kart acelera sozinho. Arraste o dedo na metade esquerda para virar e use os botões da direita.

## Truques

- **Turbo:** derrape até a faísca mudar de cor e solte. São três níveis, cada um mais longo e mais forte.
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

Na seleção de pista dá para trocar o horário e o ritmo: Passeio, Folia ou Arrastão, do mais lento ao mais rápido. No pôr do sol, os trechos em que a rua real aponta para o poente ficam em contraluz.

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

## Modos

| Modo | Como funciona | Para dois |
|---|---|---|
| Corrida | Uma pista, oito karts, itens liberados | Sim |
| Copa Pernambuco | As seis pistas em sequência, somando pontos | Não |
| Contra o relógio | Só você, três caldos de cana e o fantasma do seu recorde | Não |
| Eliminação | A cada 20 segundos o último colocado sai | Sim |
| Batalha de balões | Três balões por kart, três minutos | Sim |
| Caça às moedas | Dois minutos para juntar mais moedas que os outros | Sim |
| Passeio | Sem rivais, visitando os pontos famosos | Não |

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

Gráficos (Baixa, Média, Alta, Ultra), volume da música e dos efeitos, resposta do volante (Suave, Normal, Rápida), desfoque de movimento e tela cheia. Escolhas e recordes ficam guardados no computador.

## O que é real e o que é estimado

**Vem do mapa:** traçado e nome das ruas, contorno dos prédios, rios, mar, pontes, relevo e a altura dos prédios que têm esse dado.

**É estimativa:** a altura dos demais prédios, as fachadas, as cores do casario e o desenho dos monumentos, modelados sem fotos. O mastro em A da Ponte Estaiada é uma interpretação: não encontramos fonte para a forma e a altura exatas.

**É do jogo:** público, bandeirinhas, muretas, itens e a largura das ruas mais estreitas.

## Exportar

Com os modelos de exportação do Godot 4.6.3 instalados:

```bash
mkdir -p ../entrega/FrevoKart-Windows ../entrega/FrevoKart-Linux
```

```bash
godot --headless --export-release Windows
```

```bash
godot --headless --export-release Linux
```

```bash
godot --headless --script tools/pacote_hd.gd -- /pasta/hd.pck
```

Os dois primeiros gravam em `../entrega/`. Para Mac (Apple Silicon e Intel):

```bash
tools/exporta_mac.sh
```

Ele converte as texturas para o formato dos chips da Apple numa cópia do projeto e grava `../entrega/FrevoKart-Mac.zip`, sem a assinatura paga da Apple. A primeira vez demora mais.

O `pacote_hd.gd` monta o pacote opcional de texturas em alta.

## Refazer o conteúdo

Tudo é gerado por código, em `tools/`. Depois de rodar qualquer um destes, importe de novo com `godot --headless --import`.

| Arquivo | O que faz |
|---|---|
| `01_baixar_mapa.py` | Baixa ruas, prédios, água e verde do Overture Maps |
| `02_gerar_pistas.py` | Monta uma pista a partir do mapa. `gerar_tudo.sh` faz as seis e a linha de corrida |
| `03_modelos.py` | Karts, pilotos, itens, árvores e mobiliário urbano |
| `04_texturas.py` | Texturas de 1K. Com `hd`, as de 2K e 4K |
| `05_sons.py` | Músicas e efeitos |
| `06_materiais.py` | Materiais |
| `07_ceus.py` | Céus HDR |
| `08_mapa_geral.py` | Mapa das duas cidades na seleção de pistas |
| `pacote_hd.gd` | Junta as texturas em alta em `hd.pck` |
| `rotas.py`, `marcos.py`, `linha.py` | Percursos, monumentos e linha de corrida dos rivais |
| `esculpe.py`, `pilotos.py` | Escultura dos nove pilotos (todos, menos o Quackbo) |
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

## Testes

Todos rodam sem tela, dentro da pasta do projeto:

```bash
godot --headless --fixed-fps 60 res://testes/interface.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/jogador.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/derrapagem.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/volta.tscn -- --ver=olinda
```

| Teste | O que confere |
|---|---|
| `interface` | Percorre os menus por teclado e mouse, abre uma corrida, volta e escolhe dois jogadores. Termina em PASSOU ou FALHOU |
| `jogador` | Joga a primeira etapa da copa só por teclas, com pausa e itens, e passa à segunda |
| `derrapagem` | Mede os três níveis de turbo |
| `volta` | Oito rivais correm uma prova inteira na pista de `--ver` |

`foto`, `vitrine` e `retratos` não são testes: servem para fotografar pistas e modelos.

## Livro de arte

O livro que conta o desenvolvimento fica em `livro/` e é atualizado a cada mudança que se vê ou se sente no jogo:

```bash
livro/atualiza.sh "título curto" "o que mudou e por quê, em 1 a 3 frases"
```

Dá para acrescentar imagens no fim do comando.

## Créditos

- **Mapa:** © OpenStreetMap contributors (licença ODbL), via Overture Maps Foundation.
- **Relevo:** AWS Terrain Tiles (Mapzen/Tilezen).
- **Letras:** Lilita One e Barlow Semi Condensed, licença SIL OFL, em `fontes/OFL.txt`.
- **Quackbo:** personagem original do autor do jogo, com modelo 3D feito em Gemini Nano Banana e Hyper3D.
- **Tung Tung Tung Sahur:** personagem de um meme da internet, criado por terceiros. **Verifique os direitos antes de vender ou publicar o jogo comercialmente**, ou retire o personagem.
- **Demais modelos, texturas, sons e músicas:** criados para este jogo.
- **Motor:** Godot Engine, licença MIT.
