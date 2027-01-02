"""Forte do Brum: contorno do mapa (dois baluartes inteiros para o poente, o lado do porto reto, o pátio) e fotos de rua do poente e do sul, uma delas de frente para o portão.
Da foto do portão, com a escala tirada do mapa e das pessoas junto ao muro (erro de uns 8%): cordão a 4,3 m, parapeito a 5,7, portada de pedra de 4,8 por 8,1 m com pilastras de silharia, arco, painel e pináculos, empena da casa da entrada com 17,7 m e cume a 11, os quatro óculos, a empena do nascente com as janelinhas.
Das outras: pedra à vista no poente e cal no sul, guaritas oitavadas nas duas pontas do poente, frontão do quartel do poente, mastro.
Estimados: os lados do norte e do porto, o quartel do norte, as fachadas para o pátio, as galerias e o relevo gasto do painel, que ficou liso.
Referencial: a frente é a cortina da portada, que olha para o sul."""
import math, random, numpy as np
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import contorno as forma
from igrejas_olinda import uni, rel, bl, agua, escorrido, cantaria, varre, fita
from marcos_olinda import ret
from casa_cultura import chao, face, fora
from cinco_pontas import janela
NOME = 'Forte do Brum'
TEXTO = 'Forte começado no século 17; hoje é museu militar, com armas e canhões antigos.'
LUGAR = (-8.0531466, -34.8709004)
OLHA = 178.3
PATIO = [(11.8, 21.1), (-11.0, 21.1), (-11.3, -14.5), (14.8, -13.5), (14.7, 14.5), (11.7, 14.6)]
PI = math.pi; CAL, CL, TL, AM = '#f3f0e9', '#fbf9f4', '#edc3a8', '#cdae62'
YC, YT, YF, B = 4.3, 5.7, 4.6, .9
_t = math.radians(OLHA); _A = np.array([[-math.cos(_t), -math.sin(_t)], [math.sin(_t), -math.cos(_t)]])
def L_(p): return (np.asarray(p, float)-(-2.25, 33.9))@_A.T      # do mapa (leste, sul) para o desenho
P0 = L_([(36.0, 56.4), (36.0, -53.0), (13.0, -41.8), (12.9, -31.9), (-20.5, -33.9), (-21.7, -43.6), (-46.4, -51.8), (-40.8, -25.4), (-31.4, -23.1), (-30.4, 24.3), (-39.9, 26.7), (-45.4, 53.1), (-21.3, 45.3), (-19.1, 34.4), (14.6, 33.4), (14.3, 44.0)])
P1 = fora(P0, -B, True); P2 = fora(P1, -1.6, True); PEDRA = range(1, 11)      # lados de pedra à vista: do norte ao poente
TONS = ('#7f7260', '#6b6051', '#8c7e69', '#5f564a', '#756a5b', '#94866f', '#544c42')
def alvenaria(m, a, b, c, d, sem):
    """pedra por pedra sobre o pano inclinado: a-b no pé (y=-2), c-d no cordão"""
    rg = random.Random(sem); L = math.dist(c, d); v = (d-c)/L; o = np.array([-v[1], v[0]])*.025; y = -.9
    while y < YC-.2:
        h = min(rg.uniform(.30, .46), YC-.17-y); s = -rg.uniform(0, .5)
        while s < L:
            w = rg.uniform(.42, 1.15); s0, s1 = max(s, .0), min(s+w, L); s += w
            if s1-s0 < .12: continue
            e = [rg.uniform(.008, .05) for _ in range(4)]; Q = [(s0+e[0], y+.02), (s1-e[1], y+e[2]*.6), (s1-e[2], y+h-.02), (s0+e[3], y+h-e[1]*.5)]; p = [(a+(c-a)*t)*(1-r/L)+(b+(d-b)*t)*r/L+o for r, t in ((r, (q+2)/(YC+2)) for r, q in Q)]; alto = max(0., (y-2.9)/1.4); m.quad('pedra', *[(k[0], q, k[1]) for k, (r, q) in zip(p, Q)], cor(rg.choice(TONS), rg.uniform(.82, 1.1)*(1+.28*alto)), [(s0, -y), (s1, -y), (s1, -y-h), (s0, -y-h)])
        y += h
def cunhal(m, i, col, lados=(0, 1), w0=.95):
    """pedras lavradas dos dois lados de um canto"""
    n = len(P0); M = lambda k, y: P0[k % n]+(P1[k % n]-P0[k % n])*(y/YC)
    for lado in lados:
        d = P1[(i+1) % n]-P1[i % n] if not lado else P1[i % n]-P1[(i-1) % n]; v = d/np.hypot(*d); o = np.array([-v[1], v[0]])*.045
        for j in range(11):
            y0, y1 = -.9+j*(YC+.72)/11, -.9+(j+1)*(YC+.72)/11; w = w0*(1.35 if (j+lado) % 2 else .85); q0, q1 = M(i, y0)+o, M(i, y1)+o; e = v*(-.045 if not lado else .045); s = v*(w if not lado else -w); Q = [q0+e, q0+s, q1+s, q1+e] if not lado else [q0+s, q0+e, q1+e, q1+s]
            m.quad('pedra', *[(p[0], y, p[1]) for p, y in zip(Q, (y0+.008, y0+.008, y1-.008, y1-.008))], cor(col, (.92, 1.06, .98, 1.12, .88)[(j*2+lado+i) % 5]), [(0, 0), (w, 0), (w, -.45), (0, -.45)])
def guarita(m, i):
    """guarita oitavada na ponta do baluarte: mísula em anéis, corpo caiado e manchado, cúpula com pinha"""
    n = len(P1); g = P1[i]-(P1[i-1]+P1[(i+1) % n])/2; g = g/np.hypot(*g); x, z = P1[i]-g*.42; PD = '#8d8171'; a = math.atan2(g[0], g[1])
    with m.com(rotY(a), (x, YC, z)):
        m.torno('pedra', [(0, -1.55), (.22, -1.45), (.36, -1.18), (.38, -1.02), (.56, -.84), (.62, -.62), (.66, -.56), (.84, -.36), (.90, -.16), (1.06, -.10), (1.08, .08), (.92, .14)], (0, 0, 0), PD, 8, a0=PI/8, duro=30)
        q = [(.90*math.sin(t), .90*math.cos(t)) for t in np.linspace(PI/8, PI/8+math.tau, 9)]; escorrido(m, q[::-1], .12, 2.50, '#e3ddd0', '#5c564c', 60+i, 'parede', du=.34, ny=6, f=.75)
        m.torno('pedra', [(.90, 2.44), (1.02, 2.52), (1.05, 2.66), (.92, 2.74), (.93, 2.86), (.88, 3.16), (.74, 3.50), (.52, 3.76), (.24, 3.90), (.15, 3.94), (.13, 4.02), (.24, 4.12), (.22, 4.24), (.10, 4.30), (.15, 4.42), (0, 4.56)], (0, 0, 0), cor(PD, 1.08), 8, a0=PI/8, duro=40)
        for k in (-1, 0, 1):
            with m.com(rotY(k*PI/4)): r = .90*math.cos(PI/8); rel(m, 'pedra', ret(-.17, 1.15, .17, 1.95).difference(ret(-.09, 1.24, .09, 1.86)), r, r+.04, PD); m.quad('parede', (-.09, 1.24, r+.015), (.09, 1.24, r+.015), (.09, 1.86, r+.015), (-.09, 1.86, r+.015), '#15130f')
def cordao(m, perf, c1, c2):
    """perfil corrido no contorno inteiro, com a esquadria certa nos cantos agudos: c1 nos lados de pedra, c2 nos caiados"""
    A = [fora(P1, o, True) if o else P1 for o, h in perf]; n = len(P1)
    for i in range(n):
        j = (i+1) % n; L = math.dist(P1[i], P1[j])
        for p, q, (o0, h0), (o1, h1) in zip(A, A[1:], perf, perf[1:]): d = math.hypot(o1-o0, h1-h0); m.quad('pedra' if i in PEDRA else 'moldura', (p[i][0], h0, p[i][1]), (p[j][0], h0, p[j][1]), (q[j][0], h1, q[j][1]), (q[i][0], h1, q[i][1]), c1 if i in PEDRA else c2, [(0, -h0), (L, -h0), (L, -h0-d), (0, -h0-d)])
def muralha(m):
    n = len(P0); M = lambda i, y: P0[i % n]+(P1[i % n]-P0[i % n])*(y/YC)
    for i in range(n):
        a, b, c, d = M(i, -2.), M(i+1, -2.), P1[i], P1[(i+1) % n]; L = math.dist(c, d)
        if i in PEDRA: m.quad('pedra', (a[0], -2, a[1]), (b[0], -2, b[1]), (d[0], YC, d[1]), (c[0], YC, c[1]), '#3f382f', [(0, 2), (L, 2), (L, -YC), (0, -YC)]); alvenaria(m, a, b, c, d, i)
        else: rampa_b(m, a, b, c, d, L, i == 13)
        u = np.array([d, c]); escorrido(m, u, YC+.18, YT-.10, '#a8a294' if i in PEDRA else CAL, '#4c473f' if i in PEDRA else '#a39f94', 80+i, 'parede', du=.55 if i in PEDRA else .9, ny=5, f=.9 if i in PEDRA else .5)
    cordao(m, [(0, YC-.20), (.13, YC-.17), (.22, YC-.06), (.24, YC+.04), (.18, YC+.14), (.08, YC+.20), (0, YC+.21)], '#948a7a', CL); cordao(m, [(0, YT-.12), (.05, YT-.10), (.05, YT), (-1.6, YT+.04), (-1.6, YF-.1)], '#8f897c', '#ece8dd')
    for i in (1, 2, 5, 6, 7, 10, 11): cunhal(m, i, '#a08c70', (1,) if i == 11 else (0, 1))
    for i in (6, 11): guarita(m, i)
    casas = uni(Polygon(L_(PATIO)), *[Polygon(L_([(a+.3, c+.3), (b-.3, c+.3), (b-.3, d-.3), (a+.3, d-.3)])) for a, b, c, d in ((-26.6, -10.6, -21.4, 27.2), (14.4, 29.3, -21.4, 21.1), (-11.3, 14.8, -21.4, -14))])
    m.chapa('pedra', Polygon(P2).difference(casas), YF, '#a59a84'); m.torno('tinta', [(.16, YF), (.16, YF+.5), (.07, YF+.6), (.045, 13.2), (.09, 13.25), (0, 13.4)], (*[float(v) for v in np.insert(L_((-33.3, 31.7)), 1, 0.)],), '#e9e7e0', 7)
def rampa_b(m, a, b, c, d, L, vao):
    """pano caiado, com o vão da porta quando for a cortina da frente"""
    g = ret(0, -2, L, YC); k = (a[0]+c[0])/2; g = g.difference(ret(-2.1-k, -1, 2.1-k, 4.2)) if vao else g; q = triang(g)[:, ::-1].reshape(-1, 2); s, t = q[:, :1]/L, (q[:, 1:]+2)/(YC+2); p = (a+(b-a)*s)*(1-t)+(c+(d-c)*s)*t
    m.tris('parede', np.c_[p[:, 0], q[:, 1], p[:, 1]].reshape(-1, 3, 3), CAL, (q*[1, -1]).reshape(-1, 3, 2))
def ala(m, L, w, yb, yr, n, portas=(), fundo=False, pontas=(1, 1), y0=-1.5, alto=(4.3, 5.5)):
    """casa de duas águas com a cumeeira no comprimento: a frente em z=0, com janelas em cima e portas embaixo; fundo = janelas também atrás"""
    k = (yr-yb)/(w/2); fr = AM; V = []
    for j in range(n):
        x = (j-(n-1)/2)*L/n; V.append(janela(m, x, *alto, 1.0, e=.16, ped=fr, fo='#4f6a72', alfa=.35))
        V.append(janela(m, x, -.1, 2.5, 1.25, 'a', True, .16, '#5b3c2b', fr) if j in portas else janela(m, x, 1.15, 2.5, 1.0, e=.16, ped=fr, fo='#4f6a72', alfa=.35))
    chao(m, 'parede', ret(-L/2, y0, L/2, yb).difference(uni(*V)), 0, CAL); bl(m, 'moldura', -L/2, L/2, yb-.26, yb+.02, 0, .28, CL, 'yZ')
    with m.com(rotY(PI), (0, 0, -w)):
        V = [janela(m, (j-(n-1)/2)*L/n, *alto, 1.0, e=.16, ped=fr, fo='#4f6a72', alfa=.35) for j in range(n)] if fundo else []; chao(m, 'parede', ret(-L/2, y0, L/2, yb).difference(uni(*V)) if V else ret(-L/2, y0, L/2, yb), 0, CAL); bl(m, 'moldura', -L/2, L/2, yb-.26, yb+.02, 0, .28, CL, 'yZ')
    for s in (-1, 1):
        with m.com(rotY(s*PI/2), (s*L/2, 0, -w/2)): g = Polygon([(-w/2, y0), (w/2, y0), (w/2, yb), (w/2, yb+.22), (0, yr+.30), (-w/2, yb+.22), (-w/2, yb)]); chao(m, 'parede', g, 0, CAL); costas_(m, g.intersection(ret(-99, yb-.6, 99, 99)), -.3); [m.quad('moldura', *(q if t > 0 else q[::-1]), CL) for t in (-1, 1) for q in ([(t*w/2, yb+.22, .06), (0, yr+.30, .06), (0, yr+.30, -.34), (t*w/2, yb+.22, -.34)],)]
    for g, p, gr in ((box(-L/2, -w/2, L/2, .42), (0, yr, -w/2), (0, -k)), (box(-L/2, -w-.42, L/2, -w/2), (0, yr, -w/2), (0, k))): agua(m, g, p, gr, TL)
    m.tubo('telha', [(-L/2+.25, yr+.03, -w/2), (L/2-.25, yr+.03, -w/2)], .13, cor(TL, .9), 6)
def costas_(m, g, z): q = triang(g).reshape(-1, 2); m.tris('parede', np.c_[q, np.full(len(q), z)].reshape(-1, 3, 3), CAL, (q*[-1, -1]).reshape(-1, 3, 2))
def portada(m):
    """portada de pedra: pilastras de silharia, arco de aduelas, painel liso com cornija, pináculos de pirâmide e a pinha do alto"""
    c, e = '#958a78', '#665e53'; z0, z1 = -1.5, .22
    for s in (-1, 1):
        cantaria(m, *sorted((s*1.22, s*2.38)), -1.2, 4.74, z0, z1, c, .62, 9+s, .16, .25); bl(m, 'pedra', *sorted((s*1.16, s*2.48)), -1.2, .42, z1, z1+.10, cor(c, .9), 'xXYZ')
        for a, b, x0, x1, q in ((4.74, 4.84, 1.16, 2.46, .10), (4.84, 4.98, 1.08, 2.56, .20), (4.98, 5.82, 1.34, 2.28, -.06), (5.82, 5.90, 1.28, 2.34, .02), (5.90, 6.02, 1.22, 2.42, .10)): bl(m, 'pedra', *sorted((s*x0, s*x1)), a, b, z0+.3, z1+q, cor(e, 1.05 if q > 0 else 1.18), 'xXyYZz')
        m.torno('pedra', [(.40, 0), (.40, .10), (.20, .16), (.20, .24), (.34, .32), (.34, .40), (.05, 1.42), (0, 1.48)], (s*1.81, 6.02, z1-.42), e, 4, a0=PI/4, duro=12)
    R, yc = 1.2, 2.25; g = Polygon(forma('c', 2*R, -.1, yc+R)).buffer(0); rel(m, 'pedra', ret(-1.22, yc, 1.22, 4.84).difference(Point(0, yc).buffer(R+.02, 12)), z0, z1-.09, cor(e, 1.12)); [bl(m, 'pedra', *sorted((s*R, s*1.24)), -1.2, yc, z0, z1-.04, c, 'xXZ') for s in (-1, 1)]
    for i in range(11):
        t = [PI*(i+k)/11+v for k, v in ((0, .012), (1, -.012))]; r1 = 1.92 if i != 5 else 2.12; q = Polygon([(r*math.cos(a), yc+r*math.sin(a)) for r, a in ((R, t[0]), (r1, t[0]), (r1, t[1]), (R, t[1]))]).intersection(ret(-1.24, 0, 1.24, 9)); rel(m, 'pedra', q, -.38, z1+(.03 if i != 5 else .12), cor(c, (1.06, .9, 1., 1.12, .94)[i % 5]))
    q = triang(g)[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds; m.add('esquadria', np.c_[q, np.full(len(q), -.34)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/(x1-x0)*2, (y1-q[:, 1])/(y1-y0)*4], np.array([*cor('#2f5543'), 1.]), np.arange(len(q)))
    bl(m, 'pedra', -1.24, 1.24, 4.84, 7.0, z0+.4, z1-.04, e, 'xXZz'); rel(m, 'pedra', ret(-1.14, 5.02, 1.14, 6.9).difference(ret(-.94, 5.2, .94, 6.72)), z1-.04, z1+.07, cor(e, 1.15)); rel(m, 'pedra', uni(Point(0, 6.0).buffer(.50, 7), Polygon([(-.62, 6.5), (.62, 6.5), (.40, 5.4), (-.40, 5.4)])), z1-.04, z1+.05, cor(e, .9))
    for a, b, h, q in ((7.0, 7.10, 1.32, .06), (7.10, 7.24, 1.44, .18)): bl(m, 'pedra', -h, h, a, b, z0+.3, z1+q, cor(e, 1.1), 'xXyYZz')
    rel(m, 'pedra', Polygon([(-.62, 7.24), (.62, 7.24), (.50, 7.42), (.26, 7.46), (.22, 7.62), (-.22, 7.62), (-.26, 7.46), (-.50, 7.42)]), z1-.75, z1-.15, e); m.torno('pedra', [(.12, 0), (.12, .06), (.24, .16), (.27, .30), (.20, .46), (.10, .60), (.03, .74), (0, .78)], (0, 7.60, z1-.45), e, 8, duro=45); bl(m, 'pedra', -2.5, 2.5, -.6, .12, z1+.10, z1+.75, '#8c8272', 'xXYZ')
def meia(m, L, w, y0, y1, n, a, b, galeria=False):
    """corpo de uma água encostado na casa: parede com janelas, ou galeria de pilares para o pátio; a frente em z=0 e a casa em z=-w"""
    agua(m, box(-L/2, -w, L/2, .35), (0, y1, -w), (0, -(y1-y0)/w), TL); bl(m, 'moldura', -L/2, L/2, y0-.42, y0-.02, -.30, .05, CL, 'yZz')
    for s in (-1, 1):
        with m.com(rotY(s*PI/2), (s*L/2, 0, -w/2)): g = Polygon([(-w/2, -1.5), (w/2, -1.5), (w/2, y1 if s > 0 else y0), (-w/2, y0 if s > 0 else y1)]); g = g if not galeria else g.difference(ret(-w/2+.6, 0, w/2-.6, 2.9)).difference(ret(-w/2+.6, 4.2, w/2-.6, 6.1)); chao(m, 'parede', g, 0, CAL)
    if not galeria: V = [janela(m, (j-(n-1)/2)*L/n, a, b, 1.0, e=.16, ped=AM, fo='#4f6a72', alfa=.35) for j in range(n)]; chao(m, 'parede', ret(-L/2, -1.5, L/2, y0).difference(uni(*V)), 0, CAL); return
    for j in range(n+1): x = -L/2+.24+j*(L-.48)/n; bl(m, 'parede', x-.24, x+.24, -1.5, y0-.4, -.48, 0, CAL, 'xXZz')
    bl(m, 'moldura', -L/2, L/2, 3.35, 3.62, -w, .06, CL, 'yYZ'); bl(m, 'madeira', -L/2, L/2, 4.50, 4.60, -.30, -.18, '#5b3c2b', 'yYZz')
    for j in range(n*6): x = -L/2+(j+.5)*L/(n*6); bl(m, 'madeira', x-.035, x+.035, 3.62, 4.5, -.27, -.21, '#5b3c2b', 'xXZz')
def ergue(m):
    muralha(m); portada(m); c = lambda x, z: (lambda p: (p[0], 0, p[1]))(L_((x, z)))
    with m.com(rotY(-PI/2), (-8.95, 0, -7.1)): ala(m, 11.7, 17.7, 7.6, 10.75, 4, (), True, alto=(5.75, 7.0))      # casa da entrada: a empena dá para a rua
    with m.com(t=(-.1, 0, -1.25)):
        for x in (-8.1, -4.5, 3.9, 7.7): rel(m, 'moldura', Point(x, 6.85).buffer(.34, 4).difference(Point(x, 6.85).buffer(.20, 4)), 0, .05, AM); q = triang(Point(x, 6.85).buffer(.21, 4))[:, ::-1].reshape(-1, 2); m.tris('parede', np.c_[q, np.full(len(q), .012)].reshape(-1, 3, 3), '#1a1712')
        g = Polygon([(-2.0, 5.5), (2.0, 5.5), (2.0, 9.55), (0, 10.2), (-2.0, 9.55)]); rel(m, 'parede', g, 0, .32, CAL)
        rel(m, 'moldura', uni(ret(-.05, 11.0, .05, 11.95), ret(-.30, 11.55, .30, 11.65)), -.28, -.18, '#8d8578')
    m.chapa('pedra', Polygon(L_(PATIO)), .07, '#a89c86')
    with m.com(rotY(PI/2), c(-15.8, 2.9)):
        ala(m, 48.6, 8.5, 8.2, 10.2, 13, (1, 4, 6, 8, 11), alto=(4.5, 6.1))
        with m.com(t=(0, 0, 4.8)): meia(m, 48.6, 4.8, 6.9, 7.9, 13, 0, 0, True)
        with m.com(rotY(PI), (0, 0, -8.5)):
            with m.com(t=(0, 0, 2.3)): meia(m, 48.6, 2.3, 7.5, 8.05, 13, 5.95, 7.0)
        with m.com(rotY(-PI/2), (-24.3, 0, -4.25)):      # frontão do sul, com os canhões cruzados
            for s in (-1, 1): varre(m, 'moldura', [(-4.35, 8.42), (0, 10.5)] if s < 0 else [(0, 10.5), (4.35, 8.42)], [(0, -.34), (.10, -.30), (.10, -.14), (.24, -.02), (0, .04)], CL); rel(m, 'tinta', fita([(-.55*s, 8.95), (.55*s, 9.65)], .075), 0, .07, '#3a3d3f')
            bl(m, 'moldura', -4.35, 4.35, 8.0, 8.28, 0, .20, CL, 'xXyYZ')
    with m.com(rotY(-PI/2), c(14.8, -3.4)): ala(m, 36., 14.5, 6.5, 9.3, 9, (1, 4, 7), True, alto=(4.3, 5.7))
    with m.com(rotY(-PI/2), c(11.7, 17.9)): ala(m, 6.5, 17.6, 6.9, 9.8, 2, (1,), True, alto=(4.3, 5.7))
    with m.com(t=c(20.5, 21.15)):
        for x in (-4.9, -3.35, -2.0, .8): rel(m, 'moldura', ret(x-.34, 6.75, x+.34, 7.43).difference(ret(x-.24, 6.85, x+.24, 7.33)), 0, .05, CL); m.quad('parede', (x-.24, 6.85, .012), (x+.24, 6.85, .012), (x+.24, 7.33, .012), (x-.24, 7.33, .012), '#1d1b17')
    with m.com(t=c(1.85, -14.2)): ala(m, 25.4, 7.2, 5.7, 7.2, 7, (1, 3, 5))
    F, L = face(m, L_((11.8, 21.1)), L_((6.2, 21.1)))      # arrimo do terrapleno entre a casa da entrada e o quartel do nascente
    with F: chao(m, 'parede', ret(-L/2, -1.5, L/2, YF+.05), 0, CAL); bl(m, 'moldura', -L/2, L/2, YF-.1, YF+.9, -.35, 0, CL, 'YZz')
