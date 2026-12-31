#!/usr/bin/env python3
"""Folha com as formas redondas da interface: um disco e quatro anéis brancos, com a borda já suavizada.
A placa de vídeo desenha todas de uma vez só; antes, cada círculo virava um polígono novo a cada quadro.
Uso: python3 tools/formas.py   (escreve texturas/formas.png; as medidas estão em scripts/des.gd)"""
import numpy as np
from PIL import Image
RAZAO = [.025, .045, .07, .11]      # espessura do traço dividida pelo raio, igual a Des.ANEIS
f = np.zeros((512, 1024), np.float32)
def dist(n):
    a = np.arange(n) + .5 - n / 2; return np.hypot(a[None, :], a[:, None])
f[:, :512] = np.clip(248 - dist(512) + .5, 0, 1)
for i, r in enumerate(RAZAO):
    x, y = 512 + (i % 2) * 256, (i // 2) * 256; f[y:y + 256, x:x + 256] = np.clip(112 * r / 2 - np.abs(dist(256) - 112) + .5, 0, 1)
im = np.full((512, 1024, 4), 255, np.uint8); im[..., 3] = np.round(f * 255)
Image.fromarray(im).save('texturas/formas.png', optimize=True); print('texturas/formas.png pronta')
