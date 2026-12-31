#!/usr/bin/env python3
"""python3 testes/saida.py [--direto] : fecha o jogo com a fila de trabalho cheia, 12 vezes, e diz quantas ficaram presas ou tiveram de ser fechadas à força. Tem de dizer PASSOU."""
import subprocess, sys
D=['--direto'] if '--direto' in sys.argv else []; presos=0; forca=0
for lote in range(3):
    P=[subprocess.Popen(['godot','--headless','res://testes/saida.tscn','--',*D],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL) for _ in range(4)]
    for p in P:
        try: forca+=p.wait(25)!=0
        except subprocess.TimeoutExpired: p.kill(); p.wait(); presos+=1
print(f'saídas: 12, presas: {presos}, fechadas à força: {forca}'); print('SAIDA:','PASSOU' if presos+forca==0 else 'FALHOU')
