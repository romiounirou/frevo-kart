#!/usr/bin/env python3
"""tools/confere_texturas.py [--arruma] : toda textura usada em 3D tem de estar comprimida para a placa de vídeo e ter as versões reduzidas (mipmaps).
Sem as reduzidas, o detalhe fino de longe vira granulado que cintila, e a placa lê a imagem inteira à toa, o que esquenta o celular.
Textura nova importada sem tela chega sem nada disso: rode com --arruma e depois godot --headless --import.
As de chão passam ainda por outra prova: mancha grande no meio do ladrilho vira fileira de carimbos num campo largo."""
import glob,os,re,sys
RAIZ=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(RAIZ); ARRUMA='--arruma' in sys.argv
# só na interface, lidas em código ou já tratadas no próprio shader
FORA={'reticula','part_formas','part_farinha','ruido_sh','part_fogo','part_fumaca_viva','part_fumaca'}
FINAS=re.compile(r'^(micro_|quackbo_)')      # vão no rosto e na lataria, de perto: compressão melhor (BC7 no PC, ASTC no celular)
usa=set()
for f in glob.glob('materiais/*.tres'): usa|=set(re.findall(r'res://texturas/([\w]+)\.png',open(f,encoding='utf-8').read()))
usa-=FORA; ruins=[]
def quer(n,arq):
    b=n.rsplit('_',1)[0]; ext=os.path.splitext(arq[:-7])[1]; nor=arq.replace(f'{n}{ext}',f'{b}_nor{ext}')[:-7]
    q={'compress/mode':'2','mipmaps/generate':'true','detect_3d/compress_to':'0'}
    if FINAS.match(n): q['compress/high_quality']='true'
    if n.endswith('_nor'): q['compress/normal_map']='1'
    if n.endswith(('_rug','_orm')) and os.path.exists(nor): q['roughness/mode']='2' if n.endswith('_rug') else '3'; q['roughness/src_normal']=f'"res://{nor}"'
    return q
for n in sorted(usa):
    for arq in (f'texturas/{n}.png.import',f'texturas/hd/{n}.webp.import'):
        if not os.path.exists(arq): continue
        s=open(arq,encoding='utf-8').read(); novo=s
        for k,v in quer(n,arq).items():
            m=re.search(rf'^{re.escape(k)}=(.*)$',novo,re.M)
            if m and m[1]!=v: novo=novo[:m.start()]+f'{k}={v}'+novo[m.end():]
        if novo!=s:
            ruins.append(arq)
            if ARRUMA: open(arq,'w',encoding='utf-8').write(novo)
for a in ruins: print(('arrumada: ' if ARRUMA else 'fora do padrão: ')+a)
TETO={'grama':6,'lama':13,'calcada':7,'cimento':9,'mata':20,'areia':4}      # quanto podem pesar, em %, as ondas de até cinco por ladrilho. Passou? Faça as manchas com espalha(), em tools/04_texturas.py
def onda(n):
    import numpy as np; from PIL import Image
    a=(np.asarray(Image.open(f'texturas/{n}_cor.png').convert('RGB').resize((256,256),Image.BOX),float)/255)**2.2; a/=a.mean(); k=np.hypot(np.fft.fftfreq(256)[:,None],np.fft.fftfreq(256)[None])*256
    return 100*np.stack([np.real(np.fft.ifft2(np.where((k>0)&(k<=5),np.fft.fft2(a[...,c]),0))) for c in range(3)]).std()
carimbo=[f'{n} ({onda(n):.0f} %)' for n in TETO if onda(n)>TETO[n]]
if carimbo: print('TEXTURAS: FALHOU, repetem à vista:',', '.join(carimbo)); sys.exit(1)
print('TEXTURAS:','PASSOU' if not ruins else f'{len(ruins)} arrumadas; falta importar' if ARRUMA else f'FALHOU em {len(ruins)}'); sys.exit(bool(ruins) and not ARRUMA)
