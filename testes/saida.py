#!/usr/bin/env python3
"""python3 testes/saida.py [--direto] [--cidade [--desenha] [--so_anda]] : fecha o jogo com a fila de trabalho cheia, 12 vezes, e diz quantas ficaram presas ou tiveram de ser fechadas à força. Tem de dizer PASSOU.
Com --cidade, fecha no meio da subida da cidade inteira e dirigindo por ela, em momentos diferentes. Com --desenha, o mesmo com desenho de verdade (pelo xvfb-run): só assim aparece o impasse
em que a linha principal espera por quem está abrindo um material, e ele espera por ela. Desenhando, a cidade pronta gasta 8 GB de memória: aí vai uma de cada vez, e leva uns dez minutos."""
import subprocess, sys
D=['--direto'] if '--direto' in sys.argv else []; presos=0; forca=0; C='--cidade' in sys.argv; V='--desenha' in sys.argv
VEZ=[[f'--cidade={n}'] for n in (1,15,45,90,160,260) if not '--so_anda' in sys.argv]+[[f'--cidade={n}','--anda'] for n in ((2,20,60,120,240,400) if not V else (1,4,12))]
G=['xvfb-run','-a','-s','-screen 0 640x360x24','godot','--resolution','320x180'] if V else ['godot','--headless']; L=300 if V else 60 if C else 25
if not C: VEZ=[[]]*12
fila=[(D+v+(['--q=2'] if C else [])) for v in VEZ]; total=len(fila)
while fila:
    junto=(1 if '--anda' in fila[0] else 2) if V else 4; agora=fila[:junto]; fila=fila[junto:]
    P=[subprocess.Popen([*G,'res://testes/saida.tscn','--',*v],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True) for v in agora]
    for i,p in enumerate(P):
        try: r=p.wait(L)!=0; forca+=r; q='à força' if r else 'ok'
        except subprocess.TimeoutExpired: import os, signal; os.killpg(p.pid,signal.SIGKILL); p.wait(); presos+=1; q='PRESA'
        if C: print('  ',*agora[i],q,flush=True)
print(f'saídas: {total}, presas: {presos}, fechadas à força: {forca}'); print('SAIDA:','PASSOU' if presos+forca==0 else 'FALHOU')
