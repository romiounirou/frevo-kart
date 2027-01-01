#!/bin/bash
# tools/exporta_mac.sh [saida.zip] : versão para Mac (Apple Silicon e Intel).
# Os Macs com chip Apple pedem texturas ETC2/ASTC; a conversão acontece numa cópia para não pesar o projeto. As texturas de 2K e 4K vão dentro do app: pôr arquivo depois estraga a assinatura.
set -e
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; SAIDA="$(realpath -m "${1:-$RAIZ/../entrega/FrevoKart-Mac.zip}")"; COPIA="${COPIA_MAC:-/tmp/frevo-kart-mac}"
mkdir -p "$COPIA" "$(dirname "$SAIDA")"
mkdir -p "$COPIA"      # guarda o .godot da cópia: na segunda vez só converte o que mudou
(cd "$COPIA" && for x in *; do [ "$x" = "*" ] || rm -rf -- "./$x"; done)
(cd "$RAIZ" && tar cf - --exclude=./.git --exclude=./.env --exclude=./.godot --exclude=./livro --exclude=./previas --exclude=./docs .) | tar xf - -C "$COPIA"
sed -i 's|^textures/vram_compression/import_s3tc_bptc=true|&\ntextures/vram_compression/import_etc2_astc=true|' "$COPIA/project.godot"
godot --headless --path "$COPIA" --import > "$COPIA/../frevo-kart-mac-import.txt" 2>&1
python3 "$RAIZ/tools/comprime_cenas.py" "$COPIA"
godot --headless --path "$COPIA" --export-release macOS "$SAIDA"
python3 "$RAIZ/tools/confere_pacote.py" "$SAIDA"
ls -la "$SAIDA"
