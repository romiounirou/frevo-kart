#!/bin/bash
# tools/exporta_android.sh [saida.apk] : APK para Android (arm64).
# Precisa de JAVA_HOME, SDK_ANDROID (pasta com platform-tools/adb e build-tools/*/apksigner), CHAVE (keystore) e CHAVE_SENHA. A chave nunca entra no repositório.
set -e
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; SAIDA="$(realpath -m "${1:-$RAIZ/../entrega/FrevoKart-Android.apk}")"; COPIA="${COPIA_MAC:-/tmp/frevo-kart-mac}"      # a mesma cópia do Mac: as texturas já estão em ETC2/ASTC
: "${SDK_ANDROID:?}" "${CHAVE:?}" "${CHAVE_SENHA:?}"; JAVA="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"
mkdir -p "$COPIA" "$(dirname "$SAIDA")"; (cd "$COPIA" && for x in *; do [ "$x" = "*" ] || rm -rf -- "./$x"; done)
(cd "$RAIZ" && tar cf - --exclude=./.git --exclude=./.env --exclude=./.godot --exclude=./livro --exclude=./previas --exclude=./docs --exclude=./texturas/hd .) | tar xf - -C "$COPIA"
sed -i 's|^textures/vram_compression/import_s3tc_bptc=true|&\ntextures/vram_compression/import_etc2_astc=true|' "$COPIA/project.godot"
C="${XDG_CONFIG_HOME:-$HOME/.config}/godot"; mkdir -p "$C"; E="$C/editor_settings-4.6.tres"; [ -f "$E" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$E"
sed -i '/^export\/android\/\(java_sdk_path\|android_sdk_path\)/d' "$E"; printf 'export/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$JAVA" "$SDK_ANDROID" >> "$E"
python3 "$RAIZ/tools/reduz_ceus.py" "$COPIA/texturas/ceus" 2048      # céus na metade do tamanho; o size_limit do Godot deixa RGBE preto
sed -i 's|^process/size_limit=0|process/size_limit=512|' "$COPIA"/texturas/micro_*.png.import      # o grão fino dos karts do tamanho que a tela do celular mostra: 22 MB a menos no pacote e na placa
godot --headless --path "$COPIA" --import > "$COPIA/../frevo-kart-android-import.txt" 2>&1
python3 "$RAIZ/tools/comprime_cenas.py" "$COPIA"
python3 -B "$RAIZ/tools/ajustes_celular.py" "$COPIA"      # sem isto o aparelho não reconhece os shaders prontos e compila tudo de novo
rm -rf "$COPIA/.godot/exported"      # o que ficou de outra exportação faz o Godot pular materiais já vistos, e os shaders deles não entram
# O Godot só leva os shaders prontos no pacote (shader_baker) quando exporta com um desenhista de verdade ligado, o mesmo do aparelho: por isso não é --headless
GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$CHAVE" GODOT_ANDROID_KEYSTORE_RELEASE_USER=frevokart GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$CHAVE_SENHA" xvfb-run -a -s "-screen 0 640x360x24" godot --rendering-driver vulkan --rendering-method mobile --audio-driver Dummy --path "$COPIA" --export-release Android "$SAIDA"
python3 "$RAIZ/tools/confere_pacote.py" "$SAIDA"
ls -la "$SAIDA"
