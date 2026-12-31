#!/bin/bash
# tools/simula_celular.sh [pasta] : pacote do Linux que se acha um celular (marca "mobile", desenhista Mobile e os mesmos ajustes do APK), para medir e testar aqui o que só o aparelho faz.
# Não é um aparelho: a memória, o calor e o ritmo dele só se veem num de verdade. Depois: python3 testes/shaders_prontos.py pasta
# Com PRONTA=1 usa a cópia como o último exporta_android.sh a deixou, sem importar de novo.
set -e
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; SAIDA="$(realpath -m "${1:-/tmp/frevo-kart-celular}")"; COPIA="${COPIA_MAC:-/tmp/frevo-kart-mac}"; mkdir -p "$COPIA" "$SAIDA"
if [ -z "$PRONTA" ]; then
	(cd "$COPIA" && for x in *; do [ "$x" = "*" ] || rm -rf -- "./$x"; done)
	(cd "$RAIZ" && tar cf - --exclude=./.git --exclude=./.env --exclude=./.godot --exclude=./livro --exclude=./previas --exclude=./docs --exclude=./texturas/hd .) | tar xf - -C "$COPIA"
	sed -i 's|^textures/vram_compression/import_s3tc_bptc=true|&\ntextures/vram_compression/import_etc2_astc=true|' "$COPIA/project.godot"
	python3 "$RAIZ/tools/reduz_ceus.py" "$COPIA/texturas/ceus" 2048
	sed -i 's|^process/size_limit=0|process/size_limit=512|' "$COPIA"/texturas/micro_*.png.import      # o grão fino dos karts do tamanho que a tela do celular mostra: 22 MB a menos no pacote e na placa
	godot --headless --path "$COPIA" --import > "$COPIA/../frevo-kart-celular-import.txt" 2>&1
	python3 "$RAIZ/tools/comprime_cenas.py" "$COPIA"
	python3 -B "$RAIZ/tools/ajustes_celular.py" "$COPIA"
fi
cp "$COPIA/export_presets.cfg" "$COPIA/../presets_antes.cfg"
python3 - "$COPIA/export_presets.cfg" <<'PY'
import sys
t=open(sys.argv[1]).read(); i=t.index('custom_features=""',t.index('name="Linux"')); open(sys.argv[1],'w').write(t[:i]+'custom_features="mobile"'+t[i+18:])
PY
rm -rf "$COPIA/.godot/exported"
xvfb-run -a -s "-screen 0 640x360x24" godot --rendering-driver vulkan --rendering-method mobile --audio-driver Dummy --path "$COPIA" --export-release Linux "$SAIDA/FrevoKart.x86_64"
mv "$COPIA/../presets_antes.cfg" "$COPIA/export_presets.cfg"; ls -la "$SAIDA"
