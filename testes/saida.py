#!/usr/bin/env python3
"""python3 testes/saida.py [--direto] : fecha o jogo com a fila de trabalho cheia, 12 vezes, e diz quantas ficaram presas. Tem de dizer PASSOU."""
import subprocess, sys
D=['--direto'] if '--direto' in sys.argv else []; presos=0
for lote in range(3):
    P=[subprocess.Popen(['godot','--headless','res://testes/saida.tscn','--',*D],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL) for _ in range(4)]
    for p in P:
        try: p.wait(25)
        except subprocess.TimeoutExpired: p.kill(); p.wait(); presos+=1
print(f'saídas: 12, presas: {presos}'); print('SAIDA:','PASSOU' if presos==0 else 'FALHOU')
