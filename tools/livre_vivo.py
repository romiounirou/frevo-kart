"""Vida do mundo aberto: por onde a gente anda na calçada, onde se junta para dançar e onde ficam as rampas.
Lê dados/livre_<id>.json (feito por livre.py) e grava dados/vivo_<id>.json. Tudo sai do mapa de colisão: nada cai dentro de prédio nem fecha rua.
python3 tools/livre_vivo.py [treze_maio recife_antigo] [--ver pasta]"""
import base64, io, json, math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
IDS = [a for a in sys.argv[1:] if a in ('treze_maio', 'recife_antigo')] or ['treze_maio', 'recife_antigo']
VER = sys.argv[sys.argv.index('--ver') + 1] if '--ver' in sys.argv else None

class Mapa:
    def __init__(s, k):
        s.J = json.load(open(f'{RAIZ}/dados/livre_{k}.json')); s.P = json.load(open(f'{RAIZ}/dados/pista_{k}.json')); s.im = np.asarray(Image.open(io.BytesIO(base64.b64decode(s.J['mapa']))).convert('RGB'))
        s.D = (s.im[:, :, 0].astype(float) - 128) / 10; s.T = s.im[:, :, 1] & 15; s.A = s.im[:, :, 2] > 127
    def k(s, x, z): return min(s.im.shape[0] - 1, max(0, int((z - s.J['z0']) / s.J['res']))), min(s.im.shape[1] - 1, max(0, int((x - s.J['x0']) / s.J['res'])))
    def d(s, x, z): return s.D[s.k(x, z)]
    def t(s, x, z): return int(s.T[s.k(x, z)])
    def a(s, x, z): return bool(s.A[s.k(x, z)])
    def reta(s, a, b, f, passo=.5):
        n = max(1, int(math.dist(a, b) / passo)); return all(f(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1))

def amostras(l, passo):
    """pontos igualmente espaçados numa linha, com a direção"""
    P = []; falta = 0.
    for a, b in zip(l, l[1:]):
        c = math.dist(a, b)
        if c < .01: continue
        u = ((b[0] - a[0]) / c, (b[1] - a[1]) / c); t = falta
        while t < c: P.append((a[0] + u[0] * t, a[1] + u[1] * t, *u)); t += passo
        falta = t - c
    return P

def caminhos(M):
    """uma linha por calçada, longe da parede e do meio-fio"""
    saida = []; usado = set(); chao = lambda x, z: M.t(x, z) in (1, 2, 3) and M.d(x, z) > .32
    def fecha(q):
        if len(q) >= 5: saida.append([[round(x, 2), round(z, 2)] for x, z in q])
    for _, l in M.J['ruas']:
        P = amostras(l, 3.)
        for lado in (1, -1):
            q = []; ant = None
            for x, z, ux, uz in P:
                nx, nz = -uz * lado, ux * lado; ini = next((w * .5 for w in range(2, 34) if M.t(x + nx * w * .5, z + nz * w * .5) == 1), None); melhor = None
                if ini is not None:
                    for i in range(9):
                        w = ini + .3 + i * .4; p = (x + nx * w, z + nz * w)
                        if not chao(*p): continue
                        nota = min(M.d(*p), 1.3) - abs(w - ant) * .35 if ant is not None else min(M.d(*p), 1.3) - i * .05
                        if melhor is None or nota > melhor[0]: melhor = (nota, p, w)
                cel = None if melhor is None else (int(melhor[1][0] // 2.4), int(melhor[1][1] // 2.4))
                if melhor is None or (q and not M.reta(q[-1], melhor[1], chao)) or (cel in usado and (not q or cel != (int(q[-1][0] // 2.4), int(q[-1][1] // 2.4)))):
                    fecha(q); q = []; ant = None; continue
                q.append(melhor[1]); ant = melhor[2]; usado.add(cel)
            fecha(q)
    return saida

def espalha(Q, n, perto):
    """escolhe os melhores (nota, x, z, ...) sem deixar dois próximos"""
    S = []
    for q in sorted(Q, key=lambda q: -q[0]):
        if all(math.dist(q[1:3], s[1:3]) > perto for s in S): S.append(q)
        if len(S) == n: break
    return S

def rodas(M, rampas):
    """onde cabe uma roda de gente: praça, largo ou calçada larga, sem tampar a rua"""
    rg = random.Random(3); Q = []; ent = [q for q in M.J['entregas'] + M.J['sombrinhas'] + [M.J['passagem']]]
    for _, l in M.J['ruas']:
        for x, z, ux, uz in amostras(l, 5.):
            for lado in (1, -1):
                for w in (5, 7, 9, 12, 15):
                    p = (x - uz * lado * w, z + ux * lado * w)
                    if M.t(*p) not in (1, 2, 3) or M.d(*p) < 2.3 or any(M.t(p[0] + math.cos(a) * 2.3, p[1] + math.sin(a) * 2.3) in (0, 5) for a in np.arange(0, 6.3, .4)): continue
                    if any(math.dist(p, e) < 6 for e in ent) or any(math.dist(p, r[:2]) < 22 for r in rampas): continue
                    Q.append((min(M.d(*p), 4) - w * .06 + rg.random() * 2.2, *p)); break
    return [[round(x, 2), round(z, 2), rg.randint(5, 8)] for _, x, z in espalha(Q, 16, 62)]

LARG = 1.55; MEIA = 6.5         # meia largura da rampa e meio comprimento (sobe, um palmo reto, desce)
def rampas(M, n=9):
    """rampa de madeira só onde sobra rua dos dois lados, com reta para embalar e para pousar"""
    Q = []; tr = [[(v['p'][i], v['p'][i + 1], v['lat']) for i in range(len(v['p']) - 1)] for v in M.P.get('vida', {}).get('transito', [])]; ent = M.J['entregas'] + M.J['sombrinhas'] + [M.J['passagem']]
    def longe_do_transito(x, z):
        for v in tr:
            for a, b, lat in v:
                if abs(a[0] - x) > 60 and abs(b[0] - x) > 60: continue
                dx, dz = b[0] - a[0], b[2] - a[2]; c = dx * dx + dz * dz
                if c < .01: continue
                f = min(1, max(0, ((x - a[0]) * dx + (z - a[2]) * dz) / c))
                if math.hypot(a[0] + dx * f - x, a[2] + dz * f - z) < abs(lat) + LARG + 2.0: return False
        return True
    for _, l in M.J['ruas']:
        for x, z, ux, uz in amostras(l, 4.):
            for w in (0, 2.5, -2.5, 4.5, -4.5, 7, -7, 10, -10, 13, -13):
                p = (x - uz * w, z + ux * w); L = lambda s, t: (p[0] + ux * s - uz * t, p[1] + uz * s + ux * t)
                if M.t(*p) not in (0, 3) or M.d(*p) < 4.6 or not M.a(*p): continue
                if not all(M.a(*L(s, t)) and M.d(*L(s, t)) > 1.3 and M.t(*L(s, t)) != 5 for s in range(-30, 45, 2) for t in (-LARG, 0, LARG)): continue
                if any(math.dist(p, e) < 9 for e in ent) or not longe_do_transito(*p): continue
                Q.append((min(M.d(*p), 9) + (1.5 if M.t(*p) == 3 else 0), *p, ux, uz))
    return [[round(x, 2), round(z, 2), round(math.atan2(-ux, -uz), 4)] for _, x, z, ux, uz in espalha(Q, n, 70)]

def barracas(M, G):
    """uma carrocinha ao lado de cada roda, virada para ela"""
    rg = random.Random(8); S = []; tipos = ['coco', 'queijo', 'milho', 'sorvete']
    for i, (x, z, n) in enumerate(G):
        L = [(x + math.cos(a) * 4.3, z + math.sin(a) * 4.3) for a in np.arange(0, 6.28, .3)]; L = [p for p in L if M.t(*p) in (1, 3) and M.d(*p) > 1.5 and not any(M.t(p[0] + math.cos(a) * 1.7, p[1] + math.sin(a) * 1.7) in (0, 5) for a in np.arange(0, 6.3, .5))]
        if L: p = max(L, key=lambda p: M.d(*p)); S.append([tipos[i % 4], round(p[0], 2), round(p[1], 2), round(math.atan2(x - p[0], z - p[1]), 3)])
    return S

for k in IDS:
    M = Mapa(k); R = rampas(M); G = rodas(M, R); C = caminhos(M); B = barracas(M, G)
    json.dump(dict(caminhos=C, rodas=G, rampas=R, barracas=B, larg=LARG, meia=MEIA), open(f'{RAIZ}/dados/vivo_{k}.json', 'w'), separators=(',', ':'))
    print(k, len(C), 'calçadas,', round(sum(math.dist(a, b) for q in C for a, b in zip(q, q[1:]))), 'm;', len(G), 'rodas;', len(R), 'rampas;', len(B), 'carrocinhas')
    if VER:
        cor = np.array([[70, 74, 84], [176, 170, 158], [96, 150, 84], [196, 190, 176], [0, 0, 0], [70, 130, 190]], 'u1')[np.clip(M.T, 0, 5)]; cor[M.D < 0] = [40, 34, 44]; im = Image.fromarray(cor); dr = ImageDraw.Draw(im); f = lambda x, z: ((x - M.J['x0']) / M.J['res'], (z - M.J['z0']) / M.J['res'])
        for q in C: dr.line([f(*p) for p in q], fill=(255, 210, 40), width=3)
        for x, z, n in G: a, b = f(x, z); dr.ellipse([a - 9, b - 9, a + 9, b + 9], fill=(255, 60, 160))
        for x, z, g in R:
            u = (-math.sin(g), -math.cos(g)); dr.line([f(x - u[0] * MEIA, z - u[1] * MEIA), f(x + u[0] * MEIA, z + u[1] * MEIA)], fill=(255, 60, 30), width=8)
        im.save(f'{VER}/vivo_{k}.png')
