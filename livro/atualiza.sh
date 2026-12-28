#!/bin/bash
# livro/atualiza.sh "título curto" "o que mudou e por quê, em 1 a 3 frases" [imagem ...]
# Imagem: caminho de um arquivo novo ou nome de um que já esteja em livro/arquivo. Guarda, registra a mudança em livro/mudancas.json e monta de novo livro/A-arte-de-Frevo-Kart.pdf.
# Sem argumentos: só monta de novo (use depois de trocar imagens ou postais).
# Precisa de Python com numpy e Pillow, e de Node com Playwright.
set -e
aqui="$(cd "$(dirname "$0")" && pwd)"
[ $# -eq 1 ] && { sed -n 2,5p "$0" | sed 's/^# //'; exit 1; }
[ $# -ge 2 ] && python3 "$aqui/registra.py" "$@"
python3 "$aqui/monta.py"
node "$aqui/imprime.js" "$aqui/livro.html" "$aqui/A-arte-de-Frevo-Kart.pdf"
ls -lh "$aqui/A-arte-de-Frevo-Kart.pdf" | awk '{print "Pronto:", $NF, $5}'
