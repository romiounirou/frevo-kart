"""Tira do próprio jogo o que a página de lançamento (docs/index.html) mostra, e põe em docs/pagina/.
Uso: python3 tools/16_pagina.py [ruas] [perfil] [rostos] [pistas] [fotos] [voz] [sons]      sem nada, faz tudo
     python3 tools/16_pagina.py filme=abertura.mp4      a cena de abertura em 720 linhas (o arquivo sai de tools/filme_abertura.sh)

Pede Pillow, brotli e o ffmpeg. Os dois arquivos orla*.jpg são fotos do jogo tiradas à mão por testes/foto_cidade.tscn: a ferramenta não mexe neles."""
import sys, os, json, math, struct, subprocess
import numpy as np
from PIL import Image
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SAI = RAIZ + '/docs/pagina'; ARQ = RAIZ + '/livro/arquivo'
quer = lambda q: not pede or q in pede
def grava(nome, texto): open(f'{SAI}/{nome}', 'w', encoding='utf8').write(texto)
def roda(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *a], check=True)

def ruas():
    """nome, bairro, cidade, metros e lugar (em metros, x para leste e z para o sul) de cada rua que a busca do jogo acha"""
    import brotli
    b = open(RAIZ + '/dados/cidade.bin', 'rb').read(); n = struct.unpack('<I', b[4:8])[0]; M = json.loads(b[8:8 + n])
    def S(k, d): i, t = int(M['secoes'][k][0]), int(M['secoes'][k][1]); return np.frombuffer(brotli.decompress(b[8 + n + i:8 + n + i + t]), d)
    T = json.loads(S('textos', 'u1').tobytes().decode()); P = S('procura', '<i4').reshape(-1, 5); V = S('vertices', '<f4').reshape(-1, 2); I = S('trecho_ini', '<i4')
    us = sorted({int(q) for q in P[:, 0]}); ord_ = {q: i for i, q in enumerate(us)}; L = []
    for nm, ba, t, ol, m in P.tolist(): v = V[I[t]:I[t + 1]]; c = v[len(v) // 2]; L += [ord_[nm], ba * 2 + ol, m, round(float(c[0])), round(float(c[1]))]
    grava('ruas.js', 'window.RUAS=' + json.dumps({'nomes': [T['nomes'][q] for q in us], 'bairros': T['bairros'], 'ruas': L}, ensure_ascii=False, separators=(',', ':')) + ';'); print('ruas', len(P))

def perfil():
    """altura do chão da pista Ladeira da Sé, de 20 em 20 metros"""
    J = json.load(open(RAIZ + '/dados/pista_ladeira_se.json')); x, y, z = (np.array(J[k]) for k in 'xyz'); x, y, z = (np.append(v, v[0]) for v in (x, y, z))
    s = np.append(0, np.cumsum(np.hypot(np.diff(x), np.diff(z)))); q = np.linspace(0, s[-1], round(s[-1] / 20) + 1)
    grava('perfil.js', 'window.PERFIL=' + json.dumps([round(float(v), 1) for v in np.interp(q, s, y)], separators=(',', ':')) + ';'); print('perfil', len(q), 'pontos,', round(s[-1]), 'm')

def rostos():
    os.makedirs(SAI + '/pilotos', exist_ok=True)
    for a in sorted(os.listdir(RAIZ + '/texturas/retratos')):
        if a.endswith('.png'): Image.open(f'{RAIZ}/texturas/retratos/{a}').resize((380, 380), Image.LANCZOS).save(f'{SAI}/pilotos/{a[:-4]}.webp', quality=84, method=6)

def pistas():
    os.makedirs(SAI + '/pistas', exist_ok=True)
    for a in sorted(os.listdir(RAIZ + '/texturas/postais')):
        if a.endswith('.jpg') and os.path.exists(f'{RAIZ}/dados/pista_{a[:-4]}.json'): Image.open(f'{RAIZ}/texturas/postais/{a}').resize((720, 405), Image.LANCZOS).save(f'{SAI}/pistas/{a}', quality=80, optimize=True, progressive=True)

def fotos():
    """a La Ursa nas três versões, o mapa das ruas, o ícone e o quadro parado da abertura"""
    for i, (a, x, y, l) in enumerate([('antes_ursa_sahur.png', 812, 140, 660), ('novo_ursa_sahur_primeira_escultura.png', 812, 140, 660), ('novo_kart_ursa.png', 0, 76, 640)]):
        Image.open(f'{ARQ}/{a}').convert('RGB').crop((x, y, x + l, y + l * 3 // 4)).resize((840, 630), Image.LANCZOS).save(f'{SAI}/ursa_{i + 1}.jpg', quality=86, optimize=True, progressive=True)
    Image.open(ARQ + '/mapa_das_ruas.jpg').convert('RGB').save(SAI + '/mapa.webp', quality=70, method=6)
    Image.open(RAIZ + '/icones/loja_1024.png').convert('RGB').resize((192, 192), Image.LANCZOS).save(SAI + '/icone.png', optimize=True)

def voz(fala='pista_ladeira_se', teto=8000.):
    """desenho do som de uma fala: o tempo corre para a direita, os agudos ficam no alto e o dourado é o som forte"""
    hz = 24000; b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{RAIZ}/sons/narra/{fala}.ogg', '-ac', '1', '-ar', str(hz), '-f', 's16le', '-'], check=True, capture_output=True).stdout
    a = np.frombuffer(b, '<i2') / 32768.; L, A, N = 1800, 520, 720; c = np.linspace(0, len(a), L, endpoint=False).astype(int); a = np.pad(a, N); q = np.stack([a[i + N // 2:i + N // 2 + N] for i in c]) * np.hanning(N)
    F = np.abs(np.fft.rfft(q, 4096, axis=1)); f = np.linspace(teto, 0, A) / hz * 4096; i = f.astype(int).clip(0, F.shape[1] - 2); m = f - i; d = 20 * np.log10(F[:, i] * (1 - m) + F[:, i + 1] * m + 1e-6).T; d += np.linspace(14, 0, A)[:, None]
    t = ((d - d.max() + 62) / 56).clip(0, 1); p = [0, .42, .72, 1]; cor = np.array([(15, 31, 87), (29, 95, 208), (255, 196, 26), (255, 250, 226)], float)
    Image.fromarray(np.stack([np.interp(t, p, cor[:, k]) for k in range(3)], -1).astype('u1')).save(SAI + '/voz.jpg', quality=82, optimize=True, progressive=True); print('voz', round(len(b) / 2 / hz, 2), 's')

def sons():
    os.makedirs(SAI + '/sons', exist_ok=True)
    for a in sorted(os.listdir(RAIZ + '/sons/narra')):
        if a.endswith('.ogg') and (a.startswith('piloto_') and a != 'piloto_novo.ogg' or a.startswith('pista_')): roda('-i', f'{RAIZ}/sons/narra/{a}', '-ac', '1', '-c:a', 'libmp3lame', '-q:a', '4', f'{SAI}/sons/{a[:-4]}.mp3')

def filme(de):
    """a abertura em 1280×720, com o índice no começo do arquivo para tocar antes de baixar tudo"""
    roda('-i', de, '-vf', 'scale=1280:-2:flags=lanczos', '-c:v', 'libx264', '-preset', 'slow', '-crf', '31', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '128k', '-movflags', '+faststart', SAI + '/abertura.mp4')

pede = sys.argv[1:]; os.makedirs(SAI, exist_ok=True)
for q in [p for p in pede if p.startswith('filme=')]: filme(q[6:]); pede.remove(q); pede = pede or ['-']
for nome, faz in [('ruas', ruas), ('perfil', perfil), ('rostos', rostos), ('pistas', pistas), ('fotos', fotos), ('voz', voz), ('sons', sons)]:
    if quer(nome): faz()
