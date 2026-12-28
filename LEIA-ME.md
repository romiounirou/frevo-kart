# Frevo Kart

Corrida de kart em 3D pelas ruas reais do Recife e de Olinda, feita em Godot 4.6. São onze pistas, dez pilotos, sete modos, catorze itens e tela dividida para dois jogadores.

## Jogar

- **Mac (chip Apple ou Intel):** extraia o zip e abra `Frevo Kart`. O programa não é assinado pela Apple: na primeira vez, vá em Ajustes do Sistema, Privacidade e Segurança, e escolha Abrir Mesmo Assim.
- **Android (arm64):** copie o APK para o aparelho, abra e permita a instalação por fonte desconhecida.
- **Windows:** extraia o zip e abra `FrevoKart.exe`. O programa não é assinado, então o Windows pode mostrar um aviso na primeira vez.
- **Linux:** extraia o zip e rode `./FrevoKart.x86_64`.
- Deixe o arquivo `.pck` na mesma pasta do executável. O jogo usa Vulkan e precisa de placa de vídeo compatível.
- **Texturas em alta definição (opcional):** ponha o arquivo `hd.pck` ao lado do executável. Ele entra em ação nas qualidades Alta e Ultra. Sem ele, o jogo roda com as texturas normais, de 1K.
- **Pelo projeto:** abra `project.godot` no Godot 4.6.3 e aperte F5. A primeira abertura importa os modelos e demora um pouco.

Se o jogo engasgar, baixe os Gráficos em Opções.

### O que ainda não foi testado

O jogo é feito e conferido em um servidor Linux sem placa de vídeo: as imagens saem de desenho por software, e as corridas de teste rodam sem tela. A versão para Mac já foi aberta em um Mac de verdade, onde engasgou e mostrou falhas de luz; as correções foram medidas aqui, não lá. **O APK do Android, os controles físicos e a tela de toque ainda não foram experimentados em aparelho nenhum.**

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

**Tela de toque.** À direita ficam Derrapar, Item, Golpe e Freio; a pausa fica no alto, e o botão voltar do Android também pausa. Em Opções, Controles, você escolhe:

| Opção | Escolhas |
|---|---|
| Acelerar | Automático, ou Manual com o velocímetro virando pedal. Vale também para teclado e controle |
| Virar | Deslizar o polegar, dois botões, ou inclinar o aparelho (acelerômetro) |
| Inclinação, Centro, Sentido | Sensibilidade, posição de descanso e inversão, no modo de inclinar |
| Ajuda | O kart aponta de leve para dentro da rua |
| Vibração | No controle ou no próprio celular |

**Controles externos.** Qualquer controle que o sistema reconheça, por cabo ou Bluetooth, funciona também no celular. Os botões da tela somem quando ele é usado e voltam no primeiro toque. Se ele desligar no meio da corrida, o jogo pausa.

**Opções na pausa.** As mesmas opções do menu abrem na pausa e valem na hora, até a qualidade dos gráficos.

## Truques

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

O traçado vem do OpenStreetMap. São **estimativas**: a largura jogável das ruas, a altura e a cor de boa parte das fachadas, o prédio usado como Quartel do Derby e todo o interior do shopping, que tem nome inventado.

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

## Comemorações

Quem termina entre os três primeiros comemora do seu jeito, com a câmera de frente; os outros chegam cabisbaixos. O braço também sobe por um instante na manobra, no acerto e ao assumir a ponta. Chegada apertada passa em câmera lenta.

## Modos

| Modo | Como funciona | Para dois |
|---|---|---|
| Corrida | Uma pista, oito karts, itens liberados | Sim |
| Copa Pernambuco | As seis pistas clássicas em sequência, somando pontos | Não |
| Copa dos Bairros | As cinco pistas novas em sequência, somando pontos | Não |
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

Gráficos (Baixa, Média, Alta, Ultra), volume da música, dos efeitos e da narração, resposta do volante (Suave, Normal, Rápida), desfoque de movimento, fluidez e tela cheia. Com a fluidez em Automática, o jogo baixa um pouco a resolução do cenário quando a cena pesa e volta a subir quando sobra folga; o painel continua nítido. Escolhas e recordes ficam guardados no computador.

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

Para Android, além do modelo de exportação, são precisos o Java, um SDK com `adb`, `apksigner` e `zipalign`, e uma chave de assinatura sua. A chave não entra no repositório, e uma atualização só instala por cima se usar a mesma chave:

```bash
SDK_ANDROID=/pasta/sdk CHAVE=/pasta/chave.keystore CHAVE_SENHA=senha tools/exporta_android.sh
```

No celular o jogo usa o modo Mobile do Godot. A folhagem é própria (`shaders/folha_leve.gdshader`) e, em Baixa e Média, rua, paredes e água usam os shaders `*_leve`, com bem menos leituras por pixel. A resolução do 3D vai de 540 linhas (Baixa) a 1200 (Ultra), e a simulação roda a 60 passos por segundo, metade do computador. Trânsito, pedestres, aves, pipas e barcos são calculados noutro núcleo (`scripts/vida.gd`).

O desenho em núcleo separado do Godot (`--render-thread separate`) foi testado e deixado de fora: o jogo trava ao fechar. Em Opções, Vídeo, o Medidor mostra quadros por segundo e onde o tempo é gasto.

O `pacote_hd.gd` monta o pacote opcional de texturas em alta.

## Refazer o conteúdo

Tudo é gerado por código, em `tools/`. Depois de rodar qualquer um destes, importe de novo com `godot --headless --import`.

| Arquivo | O que faz |
|---|---|
| `01_baixar_mapa.py` | Baixa ruas, prédios, água e verde do Overture Maps |
| `02_gerar_pistas.py` | Monta uma pista a partir do mapa. `gerar_tudo.sh` faz todas e a linha de corrida |
| `retornos.py`, `bairros.py`, `ruas_vivas.py`, `objetos.py` | Usados pelo anterior: a volta fechada da Via Mangue, os marcos dos bairros, a vida das ruas e seus objetos |
| `03_modelos.py` | Karts, pilotos, itens, árvores e mobiliário urbano |
| `04_texturas.py` | Texturas de 1K. Com `hd`, as de 2K e 4K |
| `05_sons.py` | Músicas e efeitos |
| `06_materiais.py` | Materiais |
| `07_ceus.py` | Céus HDR |
| `08_mapa_geral.py` | Mapa das duas cidades na seleção de pistas |
| `09_narracao.py` | Falas do narrador, com o Kokoro |
| `10_sombras.py` | Modelos leves dos karts, usados só para a sombra |
| `comprime_cenas.py` | Encolhe as pistas na exportação, sem perda. Precisa de `pip install zstandard` |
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
godot --headless --fixed-fps 60 res://testes/especiais.tscn
```

```bash
godot --headless --fixed-fps 60 res://testes/volta.tscn -- --ver=olinda
```

| Teste | O que confere |
|---|---|
| `interface` | Percorre os menus por teclado e mouse, abre uma corrida, volta e escolhe dois jogadores. Termina em PASSOU ou FALHOU |
| `jogador` | Joga a primeira etapa da copa só por teclas, com pausa e itens, e passa à segunda |
| `derrapagem` | Mede os três níveis de turbo, quanto o kart escorrega de lado e o controle só com toques de tecla |
| `controles` | Toque, pausa, opções no meio da corrida, controle externo, inclinação e os quatro níveis de qualidade. Rode com `--rendering-method mobile` e `-- --toque` |
| `especiais` | Solta os dez golpes e confere o efeito de cada um. Termina em PASSOU ou FALHOU |
| `volta` | Oito rivais correm uma prova inteira na pista de `--ver` |

`foto`, `vitrine`, `gestos` e `retratos` não são testes: servem para fotografar pistas, modelos e comemorações. `desempenho` mede o custo de desenho de uma pista (precisa de tela).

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
- **Narração:** voz sintética Kokoro (modelo aberto, licença Apache 2.0), gerada por `tools/09_narracao.py`.
- **Motor:** Godot Engine, licença MIT.
