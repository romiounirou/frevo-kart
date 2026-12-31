#!/bin/bash
# tools/pacote_teste.sh pasta : o jogo empacotado como vai para as pessoas (Linux), mas abrindo direto no teste de rede.
# O motor do pacote não é o de desenvolvimento: ele não perdoa erros de memória que o outro esconde. Depois:
#   python3 testes/rede.py --tudo --pronto pasta                              a bateria da rede
#   pasta/teste.x86_64 --headless --fixed-fps 30 -- --cena=placar --pista=x   qualquer outro teste de testes/
set -e
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; D="$(realpath -m "${1:?diga a pasta de saída}")"; COPIA="${COPIA_MAC:-/tmp/frevo-kart-mac}"      # a mesma cópia dos outros pacotes: não importa tudo de novo
mkdir -p "$COPIA" "$D"; (cd "$COPIA" && for x in *; do [ "$x" = "*" ] || rm -rf -- "./$x"; done)
(cd "$RAIZ" && tar cf - --exclude=./.git --exclude=./.env --exclude=./.godot --exclude=./livro --exclude=./previas --exclude=./docs --exclude=./texturas/hd .) | tar xf - -C "$COPIA"
# flush_stdout: o jogo pronto só solta o que escreve em blocos, e o laboratório lê a saída dele para saber a hora de derrubar a rede
sed -i 's|^run/main_scene=.*|run/main_scene="res://testes/rede.tscn"\nrun/flush_stdout_on_print=true|; s|^textures/vram_compression/import_s3tc_bptc=true|&\ntextures/vram_compression/import_etc2_astc=true|' "$COPIA/project.godot"
sed -i 's|testes/\*,||' "$COPIA/export_presets.cfg"
godot --headless --path "$COPIA" --import > "$COPIA/../frevo-kart-teste-import.txt" 2>&1
python3 "$RAIZ/tools/comprime_cenas.py" "$COPIA"
godot --headless --path "$COPIA" --export-release Linux "$D/teste.x86_64"
ls -la "$D"
