#!/bin/bash
# tools/exporta_pc.sh windows|linux [saida.zip] : versão de computador (x86_64), em um zip com o programa, o .pck, as texturas de 2K e 4K (hd.pck) e um LEIA-ME curto.
# Usa a mesma cópia do Mac, para não importar tudo de novo; o pacote leva só as texturas de computador (S3TC).
set -e
case "$1" in windows) N=Windows; X=FrevoKart.exe;; linux) N=Linux; X=FrevoKart.x86_64;; *) echo "uso: tools/exporta_pc.sh windows|linux [saida.zip]"; exit 2;; esac
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; SAIDA="$(realpath -m "${2:-$RAIZ/../entrega/FrevoKart-$N.zip}")"; COPIA="${COPIA_MAC:-/tmp/frevo-kart-mac}"
mkdir -p "$COPIA" "$(dirname "$SAIDA")"; (cd "$COPIA" && for x in *; do [ "$x" = "*" ] || rm -rf -- "./$x"; done)
(cd "$RAIZ" && tar cf - --exclude=./.git --exclude=./.env --exclude=./.godot --exclude=./livro --exclude=./previas --exclude=./docs --exclude=./texturas/hd .) | tar xf - -C "$COPIA"
sed -i 's|^textures/vram_compression/import_s3tc_bptc=true|&\ntextures/vram_compression/import_etc2_astc=true|' "$COPIA/project.godot"
godot --headless --path "$COPIA" --import > "$COPIA/../frevo-kart-$1-import.txt" 2>&1
python3 "$RAIZ/tools/comprime_cenas.py" "$COPIA"; rm -rf "$COPIA/.godot/exported"      # o que ficou de outra exportação faz o Godot pular materiais já vistos, e os shaders deles não entram
P="$(mktemp -d)"; trap 'rm -rf "$P"' EXIT; mkdir "$P/FrevoKart"
# Com um desenhista de verdade ligado, o Godot leva os shaders prontos no pacote (shader_baker); em --headless ele pula essa parte sem avisar
xvfb-run -a -s "-screen 0 640x360x24" godot --rendering-driver vulkan --rendering-method forward_plus --audio-driver Dummy --path "$COPIA" --export-release $N "$P/FrevoKart/$X"
if [ "$1" = windows ]; then sed 's/$/\r/' "$RAIZ/tools/leia_windows.txt" > "$P/FrevoKart/LEIA-ME.txt"; else cp "$RAIZ/tools/leia_linux.txt" "$P/FrevoKart/LEIA-ME.txt"; chmod +x "$P/FrevoKart/$X"; fi
godot --headless --path "$RAIZ" --script tools/pacote_hd.gd -- "$P/FrevoKart/hd.pck" | grep "texturas no pacote"      # as qualidades Alta e Ultra usam
rm -f "$SAIDA"; (cd "$P" && zip -q -r -6 "$SAIDA" FrevoKart)
python3 "$RAIZ/tools/confere_pacote.py" "$SAIDA"
ls -la "$SAIDA"
