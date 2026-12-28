# Frevo Kart

Corrida de kart em 3D pelas ruas reais de Recife e Olinda, feita em Godot 4.6.

## Jogar

- **Windows:** extraia o zip e abra `FrevoKart.exe`. O programa não é assinado, então o Windows pode mostrar um aviso na primeira vez.
- **Linux:** extraia o zip e rode `./FrevoKart.x86_64`.
- Mantenha o arquivo `.pck` na mesma pasta do executável. É preciso ter placa de vídeo com Vulkan.
- **Pelo projeto:** abra `project.godot` no Godot 4.6.3 ou mais novo. A primeira abertura importa os modelos e demora um pouco. Depois aperte F5.

Se o jogo engasgar, baixe a qualidade gráfica em Opções. As texturas em alta definição entram em Alta e Ultra.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Acelerar | W ou seta para cima | RT ou A |
| Frear e ré | S ou seta para baixo | LT ou B |
| Virar | A e D ou setas | Analógico esquerdo |
| Derrapar e pular | Espaço ou Shift | RB |
| Usar item | E ou Ctrl | LB ou X |
| Olhar para trás | Q | Y |
| Trocar a câmera | C | Botão do analógico direito |
| Pausa | Esc ou P | Start |

## Pistas

| Pista | Percurso | Extensão |
|---|---|---|
| Marco Zero | Alfredo Lisboa, Bom Jesus, Cais da Alfândega | 1,8 km, 3 voltas |
| Pontes do Capibaribe | Guararapes, Primeiro de Março, Rua da Aurora | 2,7 km, 2 voltas |
| Via Mangue | Pista Oeste, da Ponte Paulo Guerra a Boa Viagem | 4,9 km, ponta a ponta |
| Orla de Boa Viagem | Avenida Boa Viagem e Conselheiro Aguiar | 2,7 km, 2 voltas |
| Ladeiras de Olinda | São Francisco, Alto da Sé, Amparo, Prudente de Morais | 2,0 km, 3 voltas |
| Travessia Recife-Olinda | Marco Zero ao Alto da Sé | 7,9 km, ponta a ponta |

## O que é real e o que é estimado

**Vem do mapa:** traçado e nome das ruas, contorno dos prédios, rios, mar, pontes, relevo e a altura dos prédios que têm esse dado.

**É estimativa:** a altura dos demais prédios, as fachadas, as cores do casario e o desenho dos monumentos, modelados sem fotos. O mastro em A da Ponte Estaiada é uma interpretação: não encontrei fonte para a forma e a altura exatas.

**É do jogo:** público, bandeirinhas, muretas, itens e a largura das ruas mais estreitas.

## Refazer as pistas

Os scripts em `tools/` geram tudo a partir dos dados abertos (Python com numpy, scipy, shapely, networkx, pyarrow e pillow):

```bash
python3 tools/01_baixar_mapa.py /pasta/dos/dados
RAW=/pasta/dos/dados tools/gerar_tudo.sh /tmp
```

As rotas ficam em `tools/rotas.py` e os monumentos em `tools/marcos.py`.

## Testes

```bash
godot --headless --fixed-fps 60 res://testes/volta.tscn -- --ver=olinda
godot --headless --fixed-fps 60 res://testes/jogador.tscn
godot --headless --fixed-fps 60 res://testes/derrapagem.tscn
```

## Créditos dos dados

Mapa: © OpenStreetMap contributors e Overture Maps Foundation. Relevo: AWS Terrain Tiles. As fontes de letra estão em `fontes/`.
