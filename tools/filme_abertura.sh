#!/bin/bash
# Grava a abertura em MP4, quadro a quadro, com o som original.  Uso: tools/filme_abertura.sh saida.mp4 [pasta dos quadros]
# Pode ser interrompido: rodando de novo com a mesma pasta, continua de onde parou. Sem placa de vídeo leva umas duas horas.
set -e; cd "$(dirname "$0")/.."; SAIDA=${1:?diga o nome do mp4}; Q=${2:-$(mktemp -d)}; mkdir -p "$Q"
TELA=""; [ -z "$DISPLAY" ] && [ "$(uname)" = Linux ] && TELA="xvfb-run -a -s '-screen 0 1920x1080x24'"
FIM=$(python3 -c "import json;print(int(json.load(open('dados/abertura.json'))['planos']['fim']*30))")
while n=$(find "$Q" -name 'q_*.jpg' | wc -l) && [ "$n" -lt "$FIM" ]; do
  [ "$n" -gt 0 ] && n=$((n-1))      # o último pode ter ficado pela metade
  eval "$TELA" godot --rendering-driver vulkan --rendering-method forward_plus --resolution 1920x1080 --fixed-fps 30 --audio-driver Dummy res://testes/abertura.tscn -- --abre_teste --filme=30 --de=$n --q=3 --escala=.75 "--saida='$Q'"
done
D=$(python3 -c "print($FIM/30)"); F=$(python3 -c "print($FIM/30-1.2)")
ffmpeg -y -loglevel error -framerate 30 -i "$Q/q_%05d.jpg" -i sons/abertura.ogg -t "$D" -vf "fade=t=in:st=0:d=0.5,fade=t=out:st=$F:d=1.2,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -af "afade=t=out:st=$F:d=1.2,aresample=48000" \
  -c:v libx264 -preset slow -crf 17 -profile:v high -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -movflags +faststart "$SAIDA"
ls -la "$SAIDA"
