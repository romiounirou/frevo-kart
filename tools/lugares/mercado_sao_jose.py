"""Mercado de São José: contorno do mapa (74,0 x 49,8 m, com o beiral) e fotos de rua do lado da Rua do Porão, da quina nascente e da frente de vidro.
Das fotos: módulo de ferro de uns 4 m (19 tramos no lado comprido, cinco em cada ponta de pavilhão), rodapé de pedra de 1,95 m, beiral a 7,7 m, frontão de vidro de 11,6 m no eixo, telhado de quatro águas com lanternim corrido, cores.
Estimados: o lado do poente e a ponta do nascente (repetem o que se vê nos outros dois), a altura exata do lanternim e o desenho miúdo dos arabescos.
Referencial: a frente é a ponta que dá para o pátio das comidas; o prédio vai para z negativo."""
import math, numpy as np
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import X, Y, Z, barras
from igrejas_olinda import uni, rel, bl, cornija, varre, agua, fita, curva
from marcos_olinda import lado, ret
NOME = 'Mercado de São José'
TEXTO = 'Mercado de ferro inaugurado em 1875, cheio de artesanato, ervas e comida.'
LUGAR = (-8.0683438, -34.8779930)
OLHA = 292.7
L, D, A = 49.0, 73.0, 4.2      # largura e fundo nas colunas, e a meia largura da rua coberta
W = L/2-A; N = 19; PI = math.pi
VE, VC, VT, RG, PE, TL = '#84987a', '#a0b08f', '#2f4736', '#c6c8ab', '#efe4c6', '#eebfa2'      # ferro, ferro claro, tela, réguas, pedra, telha
Y0, Y1, Y2, YF = 1.95, 3.38, 6.05, 7.33      # alto do rodapé, da tela, nascença do arco e pé da calha
def arco(w, f, y0, y1, n=10):
    """vão de verga abatida: y1 é a nascença, f a flecha"""
    R = (w*w/4+f*f)/(2*f); a = math.asin(w/2/R); return Polygon([(-w/2, y0), (w/2, y0)]+[(R*math.sin(u), y1+f-R+R*math.cos(u)) for u in np.linspace(a, -a, n)])
def persiana(m, g, z, col):
    """réguas de ferro no formato do vão; a emenda no meio tira a travessa que o material desenha"""
    x0, y0, x1, y1 = g.bounds; ym = (y0+y1)/2
    for a, b in ((y0, ym), (ym, y1)):
        t = triang(g.intersection(box(x0, a, x1, b))); q = t[:, ::-1].reshape(-1, 2); uv = np.c_[.12+(q[:, 0]-x0)/(x1-x0)*.76, .12+(b-q[:, 1])/(b-a)*1.76]; m.add('esquadria', np.c_[q, np.full(len(q), z)], np.tile([0, 0, 1.], (len(q), 1)), uv, np.array([*cor(col), .35]), np.arange(len(q)))
def tramo(m, w, porta=False):
    """um vão entre duas colunas: pedra, tela, persiana em arco e o friso de xis"""
    v = w-.34; g = arco(v, .36, Y1 if not porta else 3.3, Y2); m.quad('parede', (-w/2, 0, -.16), (w/2, 0, -.16), (w/2, 7.4, -.16), (-w/2, 7.4, -.16), '#16150f')
    if porta:
        m.add('esquadria', *_folha(g, -.08, '#a9c0a4', 6, 4)); m.caixa('tinta', (0, 3.24, .0), (v, .17, .22), VC, faces='YyZ'); m.caixa('tinta', (0, 4.82, -.03), (v, .07, .09), VC, faces='YyZ'); m.caixa('tinta', (0, 4.75, -.03), (.09, 3.1, .09), VC, faces='xXZ')
        for s in (-1, 1): barras(m, *sorted((s*v/2, s*(v/2-.95))), .06, 3.05, .02, '#5d6f5f', .13, .024, (0., .45, 1.), 'tinta')
    else:
        rodape(m, w); m.quad('tinta', (-v/2, Y0, -.10), (v/2, Y0, -.10), (v/2, Y1, -.10), (-v/2, Y1, -.10), VT)
        m.quad('tinta', (-v/2, Y1, -.13), (v/2, Y1, -.13), (v/2, Y2+.1, -.13), (-v/2, Y2+.1, -.13), '#87947e'); persiana(m, g, -.07, RG); m.caixa('tinta', (0, Y1, -.03), (v, .08, .10), VC, faces='YyZ')
        for i in range(1, 7): x = -v/2+v*i/7; y = Y2+.34*(1-(2*x/v)**2); m.caixa('tinta', (x, (Y1+y)/2, -.045), (.045, y-Y1, .05), VC, faces='xXZ')
        m.caixa('tinta', (0, (Y0+Y1)/2, -.09), (v, .03, .03), cor(VT, 1.5), faces='YZ')
    rel(m, 'tinta', g.buffer(.075, join_style='mitre').difference(g).intersection(box(-9, Y2-.1, 9, 9)), -.09, .05, VC)      # a verga em arco
    bl(m, 'tinta', -w/2, w/2, 6.52, 6.63, -.06, .06, VE, 'YyZ')
    for i in range(3):
        a, b = -w/2+w*i/3+.07, -w/2+w*(i+1)/3-.07
        for p, q in (((a, 6.64), (b, 7.28)), ((a, 7.28), (b, 6.64))): r = fita([p, q], .034); c = np.asarray(r.exterior.coords)[:4]; c = c if area2(np.r_[c, c[:1]]) > 0 else c[::-1]; m.quad('tinta', *[(x, y, .0) for x, y in c], VC)
        if i: consolo(m, a-.07, 6.60, .07, .34, VE)
def rodape(m, w):
    """murada de cantaria pintada: três fiadas de blocos desencontrados entre a soleira e o capeamento"""
    bl(m, 'moldura', -w/2, w/2, .3, Y0-.1, -.16, -.03, '#8d8165', 'Z'); bl(m, 'moldura', -w/2, w/2, -2., .42, -.1, .05, cor(PE, .90), 'YZ'); bl(m, 'moldura', -w/2, w/2, Y0-.17, Y0, -.1, .06, PE, 'YyZ'); h = (Y0-.17-.42)/3
    for i in range(3):
        X_ = [-w/2]+[x for x in np.arange(-w/2+(.72 if i % 2 else 1.36), w/2-.3, 1.36)]+[w/2]
        for j, (a, b) in enumerate(zip(X_, X_[1:])): bl(m, 'moldura', a+.009, b-.009, .42+h*i+.009, .42+h*(i+1)-.009, -.03, 0, cor(PE, (.97, .91, 1., .94, .88)[(i*2+j*3+int(w*50)) % 5]), 'Z')
def _folha(g, z, col, px, py):
    t = triang(g); q = t[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds; return np.c_[q, np.full(len(q), z)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/(x1-x0)*px, (y1-q[:, 1])/(y1-y0)*py], np.array([*cor(col), 0.]), np.arange(len(q))
def consolo(m, x, y, e, p, col):
    """mísula de ferro em S debaixo da calha"""
    h = YF+.02-y; m.perfil('tinta', Polygon([(-.05, 0), (.07, 0), (.10, h*.25), (.12, h*.5), (p*.62, h*.72), (p, h*.84), (p, h), (-.05, h)]), (x-e/2, y, 0), Z, Y, X, e, col)
def coluna(m, x, z=0.):
    """coluna de ferro fundido: pedestal, anéis, fuste oitavado e capitel"""
    bl(m, 'tinta', x-.25, x+.25, -2., 1.72, z-.2, z+.19, VE, 'xXZ'); bl(m, 'tinta', x-.29, x+.29, 1.72, 1.86, z-.2, z+.23, VC, 'xXYyZ'); bl(m, 'tinta', x-.29, x+.29, -2., .36, z-.2, z+.23, cor(VE, .92), 'xXYZ')
    m.torno('tinta', [(.24, 1.86), (.24, 1.98), (.19, 2.05), (.165, 2.2), (.155, 5.72), (.21, 5.78), (.21, 5.88), (.165, 5.94), (.175, 6.3), (.25, 6.46), (.25, 6.62)], (x, 0, z), VE, 8, a0=PI/8); consolo(m, x, 6.60, .17, .44, VC)
    G = Polygon([(-.17, 0), (.17, 0), (.20, .16), (.17, .30), (.09, .41), (0, .45), (-.09, .41), (-.17, .30), (-.20, .16)]); m.perfil('tinta', G, (x, YF+.36, z+.36), X, Y, Z, .09, VC); m.perfil('tinta', G, (x, YF+.36, z+.36), (-1, 0, 0), Y, (0, 0, -1), .01, VE)
def face(m, n, w, portas, pontas=True):
    C = n*w
    for i in range(n):
        with m.com(t=((i-(n-1)/2)*w, 0, 0)): tramo(m, w, i in portas)
    for i in range(0 if pontas else 1, n+(1 if pontas else 0)): coluna(m, i*w-C/2)
    t = triang(Point(0, 0).buffer(.062, 2)); k = int(C/.72)      # as rosetas da calha
    for i in range(k): x = (i+.5)*C/k-C/2; m.tris('tinta', np.c_[t[:, ::-1].reshape(-1, 2)+[x, YF+.20], np.full(t.shape[0]*3, .482)].reshape(-1, 3, 3), '#c9d6c4')
def pavilhao(m, s):
    """um pavilhão: três faces de ferro, a calha em volta e o telhado de quatro águas com o lanternim"""
    x0, x1 = sorted((s*A, s*L/2)); c = (x0+x1)/2
    with m.com(t=(c, 0, 0)): face(m, 5, W/5, (2,))
    with m.com(rotY(PI), (c, 0, -D)): face(m, 5, W/5, (2,))
    with lado(m, s, s*L/2, D): face(m, N, D/N, (N//2,), False)
    with lado(m, -s, s*A, D): m.quad('parede', (-D/2+.3, -1, 0), (D/2-.3, -1, 0), (D/2-.3, 7.6, 0), (-D/2+.3, 7.6, 0), '#2a2f28')
    cornija(m, 'tinta', x0, x1, -D, 0, YF, [(0, 0), (.44, 0), (.44, .05), (.475, .08), (.475, .33), (.50, .35), (.50, .38), (.38, .38), (.38, .25)], VE)
    k, e, b = .5, .42, 8.15; yb = YF+.27; yl = yb+(b+e)*k; X0, X1, Z0, Z1 = x0-e, x1+e, -D-e, e; u0, u1, v0, v1 = x0+b, x1-b, -D+b, -b      # eave, base do lanternim
    for g, p, gr in ((Polygon([(X0, Z1), (X1, Z1), (u1, v1), (u0, v1)]), (X0, yb, Z1), (0, -k)), (Polygon([(X0, Z0), (X1, Z0), (u1, v0), (u0, v0)]), (X0, yb, Z0), (0, k)), (Polygon([(X0, Z0), (X0, Z1), (u0, v1), (u0, v0)]), (X0, yb, Z1), (k, 0)), (Polygon([(X1, Z0), (X1, Z1), (u1, v1), (u1, v0)]), (X1, yb, Z1), (-k, 0))): agua(m, g, p, gr, TL)
    for a, d in (((X0, Z1), (u0, v1)), ((X1, Z1), (u1, v1)), ((X0, Z0), (u0, v0)), ((X1, Z0), (u1, v0))): m.tubo('telha', [(a[0], yb+.03, a[1]), (d[0], yl+.03, d[1])], .12, cor(TL, .92), 6)
    # lanternim: montantes claros sobre a veneziana escura, e o seu telhado com beiral largo
    h = 1.28; yt = yl+h
    for i, (q, t) in enumerate(((u1-u0, (c, 0, v1)), (v1-v0, (u1, 0, (v0+v1)/2)), (u1-u0, (c, 0, v0)), (v1-v0, (u0, 0, (v0+v1)/2)))):
        with m.com(rotY(i*PI/2), t):
            m.quad('parede', (-q/2, yl-.3, -.04), (q/2, yl-.3, -.04), (q/2, yt, -.04), (-q/2, yt, -.04), '#2b2a22'); n = max(6, round(q/1.05)); bl(m, 'tinta', -q/2, q/2, yl-.15, yl+.2, 0, .06, VE, 'YZ'); bl(m, 'tinta', -q/2, q/2, yt-.13, yt, 0, .06, VE, 'yZ'); persiana(m, ret(-q/2, yl+.2, q/2, yt-.13), -.01, '#4c5146')
            for j in range(n+1): m.caixa('tinta', (-q/2+q*j/n, (yl+yt)/2, .03), (.10, h, .08), VC, faces='xXZ')
    o, r = 1.1, .46; a0, a1, b0, b1 = u0-o, u1+o, v0-o, v1+o; f = (a1-a0)/2; ye = yt-.02; yr = ye+f*r
    for g, p, gr in ((Polygon([(a0, b1), (a1, b1), (c, b1-f)]), (a0, ye, b1), (0, -r)), (Polygon([(a0, b0), (a1, b0), (c, b0+f)]), (a0, ye, b0), (0, r)), (Polygon([(a0, b0), (a0, b1), (c, b1-f), (c, b0+f)]), (a0, ye, b1), (r, 0)), (Polygon([(a1, b0), (a1, b1), (c, b1-f), (c, b0+f)]), (a1, ye, b1), (-r, 0))): agua(m, g, p, gr, TL, '#5b3029')
    cornija(m, 'madeira', a0, a1, b0, b1, ye-.14, [(-.02, 0), (.0, 0), (.0, .15)], '#6b4433')
    for p, q in (((a0, b1), (c, b1-f)), ((a1, b1), (c, b1-f)), ((a0, b0), (c, b0+f)), ((a1, b0), (c, b0+f))): m.tubo('telha', [(p[0], ye+.03, p[1]), (q[0], yr+.03, q[1])], .11, cor(TL, .92), 6)
    m.tubo('telha', [(c, yr+.03, b0+f), (c, yr+.03, b1-f)], .13, cor(TL, .92), 6)
def espiral(x, y, r, a0, v, s=1, n=22):
    return [(x+s*r*(1-.82*t)*math.cos(a0+v*math.tau*t), y+r*(1-.82*t)*math.sin(a0+v*math.tau*t)) for t in np.linspace(0, 1, n)]
def frontao(m):
    """a ponta da rua coberta: vidros em arcos de ferradura, da borda creme ao miolo verde, sob o oitão de ferro com arabescos"""
    yc = 7.1; R = (.48, .95, 1.43, 1.9, 2.38, 2.87); VD, AZ, CR = '#93a05c', '#a7cdec', '#f0dcab'; B = Polygon([(-9, 20), (-9, 4.25-.2*9), (0, 4.25), (9, 4.25-.2*9), (9, 20)]); est = lambda r: uni(Point(0, yc).buffer(r, 10), box(-r, 0, r, yc)).intersection(B); z = .12
    F = [est(r) for r in R]; G = [F[0]]+[b.difference(a) for a, b in zip(F, F[1:])]
    for i, g in enumerate(G): rel(m, 'tinta', g, z-.05, z, (VD, AZ)[i % 2])
    ang = math.radians(11); cunha = Polygon([(0, yc)]+[(9*math.cos(a), yc+9*math.sin(a)) for a in np.linspace(ang, PI-ang, 9)]); K = Point(0, yc).buffer(3.62, 16); creme = K.difference(Point(0, yc).buffer(2.87, 12)).intersection(cunha); rel(m, 'tinta', creme, z-.05, z+.01, CR)
    # caixilhos: as linhas dos arcos, os raios e as travessas que acompanham a viga
    T = [f.exterior.buffer(.022).intersection(B.buffer(.03)) for f in F]+[Point(0, yc).buffer(3.25, 14).exterior.buffer(.02).intersection(cunha), K.exterior.buffer(.03).intersection(cunha)]
    T += [fita([(r0*math.cos(a), yc+r0*math.sin(a)), (r1*math.cos(a), yc+r1*math.sin(a))], .02) for r0, r1, q in ((.48, 2.87, [PI*i/9 for i in range(1, 9)]), (2.87, 3.62, np.linspace(ang, PI-ang, 17))) for a in q]
    T += [fita([(-2.87, yc-.02-.95*i-.57), (0, yc-.02-.95*i), (2.87, yc-.02-.95*i-.57)], .02) for i in range(0, 3)]+[fita([(0, 4.25), (0, yc)], .02)]
    for g in T: rel(m, 'tinta', g, z, z+.035, '#6d7c55')
    # oitão: a chapa verde, a moldura inclinada e os arabescos
    T = [(0, 11.63), (-5.07, 8.78), (-4.95, 8.52), (-4.62, 8.36), (-4.46, 8.10), (-4.42, 7.74)]; oi = Polygon(T+[(-x, y) for x, y in T[::-1][:-1]]).difference(K).difference(box(-3.55, 0, 3.55, 7.80)); rel(m, 'tinta', oi, .02, .16, '#77855f'); m.perfil('tinta', uni(oi, creme), (0, 0, .0), (-1, 0, 0), Y, (0, 0, -1), .01, '#4d4a3c')
    varre(m, 'tinta', [(-5.2, 8.70), (0, 11.63), (5.2, 8.70)], [(.02, -.02), (.22, .0), (.26, .05), (.60, .05), (.60, .17), (0, .17)], '#66775f')
    S = []
    for s in (-1, 1):
        S += [espiral(s*4.28, 8.62, .34, 1.9, 1.35, s), espiral(s*3.60, 9.02, .36, 2.6, 1.3, s), espiral(s*.52, 11.0, .24, -.5, 1.4, s), espiral(s*2.58, 9.86, .17, 2.4, 1.2, s), espiral(s*1.62, 10.44, .17, 2.2, 1.2, s), espiral(s*3.72, 8.10, .15, 3.4, 1.1, -s)]
        S += [curva([(s*a, b) for a, b in P], 5) for P in (((4.90, 8.72), (4.62, 8.80), (4.42, 8.96)), ((3.9, 9.16), (3.35, 9.44), (2.95, 9.52), (2.72, 9.70)), ((2.42, 9.94), (2.15, 10.02), (1.95, 10.18), (1.78, 10.30)), ((1.46, 10.54), (1.15, 10.62), (.95, 10.80), (.72, 10.92)), ((4.30, 8.28), (4.22, 8.02), (4.28, 7.80)), ((3.62, 8.66), (3.86, 8.42), (3.80, 8.22)))]
        for x, y in ((4.28, 8.62), (3.60, 9.02)): rel(m, 'tinta', uni(*[Polygon([(x, y-.05), (x+.19*math.cos(a)-.05*math.sin(a), y+.19*math.sin(a)+.05*math.cos(a)), (x+.25*math.cos(a), y+.25*math.sin(a)), (x+.19*math.cos(a)+.05*math.sin(a), y+.19*math.sin(a)-.05*math.cos(a))]) for a in np.linspace(.2, PI-.2, 5)]) if s > 0 else uni(*[Polygon([(-x, y-.05), (-x+.19*math.cos(a)-.05*math.sin(a), y+.19*math.sin(a)+.05*math.cos(a)), (-x+.25*math.cos(a), y+.25*math.sin(a)), (-x+.19*math.cos(a)+.05*math.sin(a), y+.19*math.sin(a)-.05*math.cos(a))]) for a in np.linspace(.2, PI-.2, 5)]), .15, .20, '#cfe2ea')
    for P in S: rel(m, 'tinta', fita(P, .036).simplify(.012), .15, .20, '#cfe2ea')
    # viga em ângulo, portões de grade, e o escuro lá dentro com cestos pendurados
    varre(m, 'tinta', [(-A+.15, 3.28), (0, 4.10), (A-.15, 3.28)], [(-.06, 0), (.20, 0), (.20, .15), (-.06, .15)], VC)
    for s in (-1, 1): barras(m, *sorted((s*(A-.25), s*(A-1.3))), .05, 3.3, .05, '#5d6f5f', .14, .026, (0., .5, 1.), 'tinta'); m.caixa('tinta', (s*(A-.6), 6.4, .1), (.9, .05, .05), VC, faces='YyZ')
    m.quad('parede', (-A-.4, -1, -5), (A+.4, -1, -5), (A+.4, 9.6, -5), (-A-.4, 9.6, -5), '#1b1a14')
    for i, (x, y, r) in enumerate(((-2.9, 2.95, .30), (-2.2, 3.05, .22), (-1.5, 3.25, .34), (-.75, 3.35, .26), (.05, 3.5, .36), (.85, 3.3, .24), (1.55, 3.2, .33), (2.3, 3.0, .25), (3., 2.9, .3))): m.torno('madeira', [(0, 0), (r*.7, .03), (r, r*.5), (r*.86, r*.95), (r*.3, r*1.1)], (x, y-r, -.55-.25*(i % 3)), ('#d9b26a', '#b98a48', '#e6cf98')[i % 3], 8)
def rua(m):
    """a rua coberta entre os dois pavilhões: telhado de duas águas, mais alto que as calhas"""
    k = 2.93/5.2; y = lambda x: 11.66-k*x
    for s in (-1, 1):
        agua(m, box(*sorted((0, s*5.2)), 0, 0) if False else Polygon([(0, -D-.58), (s*5.2, -D-.58), (s*5.2, .58), (0, .58)]), (s*5.2, 8.84, 0), (-s*k, 0), TL, '#6a2f26')
        with lado(m, s, s*5.2, D+1.16, .58): m.caixa('tinta', (0, 8.77, 0), (D+1.16, .15, .06), '#66775f', faces='yZz')
        with lado(m, s, s*(A+.25), D): m.quad('parede', (-D/2, 7.5, 0), (D/2, 7.5, 0), (D/2, 9.4, 0), (-D/2, 9.4, 0), '#221f19')
    m.tubo('telha', [(0, 11.87, -D-.55), (0, 11.87, .55)], .13, cor(TL, .92), 6)
def ergue(m):
    for s in (-1, 1): pavilhao(m, s)
    rua(m); frontao(m)
    with m.com(rotY(PI), (0, 0, -D)): frontao(m)
