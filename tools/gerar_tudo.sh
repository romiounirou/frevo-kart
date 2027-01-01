#!/bin/bash
# Gera as pistas em paralelo. Uso: RAW=/pasta/raw tools/gerar_tudo.sh /pasta/de/log [pista ...]
cd "$(dirname "$0")/.."; LOG=${1:-/tmp}; shift; L=${@:-jaqueira casa_forte derby bairro_novo travessia via_mangue boa_viagem olinda pontes recife_antigo caxanga agamenon universitaria apipucos teimosa santo_amaro rosa_silva novo_cais treze_maio ilha ladeira_se}
printf '%s\n' $L | xargs -P4 -I{} sh -c "python3 -W ignore tools/02_gerar_pistas.py {} > $LOG/log_{}.txt 2>&1 || echo FALHOU {}"
python3 tools/linha.py; for p in $L; do tail -n1 $LOG/log_$p.txt; done
