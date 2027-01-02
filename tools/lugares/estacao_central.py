"""Estação Central do Recife (Museu do Trem): contorno do mapa (68 m de frente, 107 de fundo com as gares) e uma foto de frente calibrada por ele, mais fotos de rua dos dois lados. As alturas seguem a foto de frente; a melhor foto de rua dá 12% a menos.
Da foto de frente: torres de 5,7 m de largura e 19,6 de altura, oitão a 20,7, arco de vidro de 11 m, sobrados laterais de quatro tramos a 15,1, alas térreas a 8,7, lanternim vermelho a 26,6, janelas, painéis, marquise curva, relógio, águias e cores.
Estimados: as duas gares de ferro atrás (o mapa só dá a planta), os fundos, os telhados escondidos pela platibanda e a altura da marquise (as fotos divergem em um metro). As iniciais da ferrovia na marquise ficaram de fora.
A marquise tem 14,6 m de beiral a beiral, como na foto; no mapa o traço dela é de 11 m, 90 cm para o norte do eixo do arco, e a plataforma passa dele em até 90 cm.
Referencial: a frente olha para és-nordeste; x=0 é o eixo do arco e z=0 a borda da marquise no mapa."""
import math, numpy as np
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import X, contorno as forma, barras, rasas
from igrejas_olinda import uni, rel, bl, agua, fita, varre, costas
from marcos_olinda import ret
from marcos import telhado
from casa_cultura import chao, face, corre
from mercado_sao_jose import espiral
NOME = 'Estação Central'
TEXTO = 'Estação de trem do século 19, com águias nas torres; hoje guarda o Museu do Trem.'
LUGAR = (-8.0671746, -34.8831882)
OLHA = 70.9
PI = math.pi; CR, PN, OC, BR, PL, VM, VD, TL = '#efdcb2', '#dcc488', '#ab8c50', '#f8f6f0', '#6b443a', '#5f2a29', '#1e4740', '#eec4a8'      # creme, painel, ocre, branco, rodapé, vermelho, verde da marquise, telha
HT, ZT, ZR = 2.86, -6.8, -10.3      # meia largura da torre, frente das torres e parede do arco
def vidraca(m, g, z, px, py, col='#f2f2ee'):
    q = triang(g)[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds; m.add('esquadria', np.c_[q, np.full(len(q), z)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/(x1-x0)*px, (y1-q[:, 1])/(y1-y0)*py], np.array([*cor(col), 0.]), np.arange(len(q)))
def jan(m, x, a, b, w=1.35, arco='r', e=.27, fr=OC, trav=.78, py=4, sobre=0):
    """caixilho branco de duas folhas com bandeira, na guarnição ocre; sobre = moldura em arco por cima"""
    g = Polygon([(p+x, q) for p, q in forma(arco, w, a, b)]).buffer(0); rel(m, 'tinta', g.buffer(e, join_style='mitre').difference(g), -.20, .07, fr); rel(m, 'moldura', g.difference(g.buffer(-.075, join_style='mitre')), -.20, -.10, BR); vidraca(m, g, -.17, 2, py)
    bl(m, 'moldura', x-w/2, x+w/2, a+(b-a)*trav-.05, a+(b-a)*trav+.05, -.17, -.08, BR, 'YyZ'); bl(m, 'moldura', x-.05, x+.05, a, a+(b-a)*trav, -.17, -.07, BR, 'xXZ'); bl(m, 'tinta', x-w/2-e-.05, x+w/2+e+.05, a-e-.02, a-e+.12, 0, .14, fr, 'xXyYZ')
    if sobre: q = g.buffer(e+.16, join_style='mitre').difference(g.buffer(e, join_style='mitre')).intersection(ret(-99, b-.55, 99, 99)); rel(m, 'tinta', q, 0, .12, cor(fr, 1.06))
    return g
def painel(m, x, w, a, b, col=PN): rel(m, 'moldura', ret(x-w/2-.07, a-.07, x+w/2+.07, b+.07).difference(ret(x-w/2, a, x+w/2, b)), 0, .05, cor(CR, 1.05)); m.quad('parede', (x-w/2, a, .012), (x+w/2, a, .012), (x+w/2, b, .012), (x-w/2, b, .012), col, [(0, -a), (w, -a), (w, -b), (0, -b)])
def dentes(m, L, y0, y1, z=0., passo=.34, p=.16):
    n = max(2, round(L/passo))
    for i in range(n): x = (i+.5)*L/n-L/2; bl(m, 'moldura', x-.09, x+.09, y0, y1, z, z+p, BR, 'xXyZ')
def aguia(m, x, y, z, a, s=1.):
    """águia de bronze de asas erguidas, com a cabeça para fora"""
    c = '#77663c'
    with m.com(rotY(a)*s, (x, y, z)):
        bl(m, 'bronze', -.30, .30, 0, .12, -.36, .36, cor(c, .7), 'xXYzZ')
        with m.com(rotX(PI/2+.10), (0, .58, -.62)): m.torno('bronze', [(0, -.05), (.10, .05), (.19, .25), (.25, .52), (.22, .80), (.13, 1.0), (.10, 1.14), (.125, 1.24), (.10, 1.36), (.035, 1.50), (0, 1.58)], (0, 0, 0), c, 8, duro=60)
        m.perfil('bronze', Polygon([(-.09, 0), (.09, 0), (.24, .50), (0, .60), (-.24, .50)]), (0, .56, -.45), X, (0, -.20, -.98), (0, .98, -.20), .05, cor(c, .9))
        for t in (-1, 1):
            m.tubo('bronze', [(t*.12, .1, .06), (t*.13, .52, -.04)], .065, c, 5)
            with m.com(rotZ(-t*.42)@rotY(t*.16), (t*.14, .62, 0)): g = Polygon([(-.24, 0), (-.20, .36), (-.02, .76), (.26, 1.10), (.60, 1.40), (.60, 1.16), (.74, 1.04), (.63, .88), (.72, .70), (.56, .56), (.60, .38), (.42, .22), (.36, 0)]); asa(m, g, -.03, c)
def asa(m, g, x, c):
    """a face da asa que o perfil deixa aberta"""
    q = triang(g)[:, ::-1].reshape(-1, 2); P = np.c_[np.full(len(q), x), q[:, 1], -q[:, 0]].reshape(-1, 3, 3)
    for k, e in ((1, .06), (-1, 0.)): Q = P+[e, 0, 0]; n = np.cross(Q[:, 1]-Q[:, 0], Q[:, 2]-Q[:, 0])[:, 0]; Q = Q.copy(); i = n*k < 0; Q[i] = Q[i][:, ::-1]; m.tris('bronze', Q, cor(c, 1.1 if k > 0 else .95))
    r = np.asarray(g.exterior.coords)
    for (a, b), (d, f) in zip(r, r[1:]): m.quad('bronze', (x, b, -a), (x, f, -d), (x+.06, f, -d), (x+.06, b, -a), c); m.quad('bronze', (x+.06, b, -a), (x+.06, f, -d), (x, f, -d), (x, b, -a), c)
def torre(m, s):
    """torre do frontispício: cunhais brancos, janela geminada sob arco, painel, cornija com dentículos e quatro águias"""
    R = np.array([(-HT, 0), (HT, 0), (HT, -6.), (-HT, -6.)])
    with m.com(t=(s*(6.18+HT), 0, ZT)):
        for k in range(4):
            F, L = face(m, R[k], R[(k+1) % 4]); dentro = k == (3 if s > 0 else 1); q = -1 if k == 3 else 1      # k=1 lado direito, k=3 lado esquerdo
            with F:
                V = []
                if k == 0:
                    for x in (-.68, .68):
                        g = Polygon([(p+x, t) for p, t in forma('c', 1.14, 9.8, 13.6)]).buffer(0); V.append(g); rel(m, 'moldura', g.difference(g.buffer(-.075, join_style='mitre')), -.20, -.08, BR); vidraca(m, g.intersection(ret(-9, 0, 9, 12.98)), -.17, 2, 4); folha_escura(m, g.intersection(ret(-9, 12.98, 9, 99)), -.17, '#4a2a33'); bl(m, 'moldura', x-.57, x+.57, 12.90, 13.04, -.17, -.06, BR, 'YyZ'); bl(m, 'moldura', x-.045, x+.045, 9.8, 12.95, -.17, -.07, BR, 'xXZ')
                    rel(m, 'tinta', uni(ret(-1.5, 9.55, 1.5, 13.1), *[g.buffer(.2) for g in V]).intersection(ret(-9, 9.55, 9, 99)).difference(uni(*V)), -.20, .07, OC)
                    A = Polygon(forma('c', 3.56, 9.5, 14.95)).buffer(0); rel(m, 'tinta', A.difference(A.buffer(-.30, join_style='mitre')).intersection(ret(-9, 9.6, 9, 99)), 0, .10, OC); rel(m, 'tinta', Polygon([(-.20, 14.5), (.20, 14.5), (.30, 15.22), (-.30, 15.22)]), .0, .2, cor(OC, 1.08)); painel(m, 0, 3.0, 15.75, 17.6, '#c9ab66'); painel(m, 0, 2.9, 8.85, 9.28)
                    g = Polygon(forma('c', 2.8, 2.25, 7.0)).buffer(0); V.append(g); rel(m, 'tinta', g.buffer(.32, join_style='mitre').difference(g).intersection(ret(-9, 1.2, 9, 99)), -.20, .09, OC); rel(m, 'tinta', Polygon([(-.20, 6.95), (.20, 6.95), (.28, 7.62), (-.28, 7.62)]), 0, .2, cor(OC, 1.08)); vidraca(m, g.intersection(ret(-9, 0, 9, 5.5)), -.17, 4, 5); leque(m, 0, 5.6, 1.4, -.17)
                    for a, b, c, d in ((-1.4, 1.4, 5.42, 5.64), (-.12, .12, 2.25, 5.5)): bl(m, 'tinta', a, b, c, d, -.17, -.02, OC, 'xXyYZ')
                    for x in (-.73, .73): bl(m, 'moldura', x-.05, x+.05, 2.25, 5.45, -.17, -.06, BR, 'xXZ')
                elif k != 2 and not dentro: V = [jan(m, -q*1.0, 9.8, 13.3, 1.2, 'c', sobre=1), jan(m, -q*1.0, 2.25, 6.3, 1.2, 'a')]
                elif dentro: V = [jan(m, -q*1.15, 9.9, 13.3, .95, 'c', .2)]
                chao(m, 'parede', ret(-L/2, -2, L/2, 19.5).difference(uni(*V)) if V else ret(-L/2, -2, L/2, 19.5), 0, CR); dentes(m, L-2.1, 18.02, 18.3)
        for x in (-1, 1):
            for z in (0, 1): bl(m, 'moldura', *sorted((x*(HT-1.02), x*(HT+.09))), -2., 19.72, *((-1.05, .09) if not z else (-6.09, -4.98)), BR, 'xXzZY'); aguia(m, x*(HT-.5), 19.72, -.5 if not z else -5.5, x*PI/2-x*(.35 if not z else -.35), 1.42)
        corre(m, 'moldura', R, [(.14, -2), (.14, .90), (.0, .98)], PL); corre(m, 'moldura', R, [(.09, 7.92), (.15, 7.96), (.15, 8.12), (.30, 8.28), (.32, 8.44), (0, 8.56)], BR); corre(m, 'moldura', R, [(.09, 18.28), (.18, 18.32), (.30, 18.48), (.44, 18.56), (.46, 18.80), (0, 18.94)], BR); corre(m, 'moldura', R, [(0, 19.40), (.07, 19.43), (.07, 19.58), (-.3, 19.58), (-.3, 18.9)], BR); m.chapa('telha', box(-HT, -6, HT, 0), 18.95, '#b9a998')
def folha_escura(m, g, z, col): q = triang(g)[:, ::-1].reshape(-1, 2); m.tris('vidro_escuro', np.c_[q, np.full(len(q), z)].reshape(-1, 3, 3), col, q.reshape(-1, 3, 2))
def leque(m, x, y, r, z):
    """bandeira de meia-lua com raios"""
    folha_escura(m, Point(x, y).buffer(r, 8).intersection(ret(-99, y, 99, 99)), z, '#43464f')
    for a in np.linspace(0, PI, 8)[1:-1]: rel(m, 'tinta', fita([(x+.3*math.cos(a), y+.3*math.sin(a)), (x+r*math.cos(a), y+r*math.sin(a))], .03), z, z+.06, OC)
    rel(m, 'tinta', Point(x, y).buffer(.32, 5).intersection(ret(-99, y, 99, 99)), z, z+.07, OC)
def arco(m):
    """parede do meio: o grande arco de vidro, a cornija em duas águas, a entrada escura, a sacada com o relógio"""
    w, yc, R = 6.2, 8.95, 5.5; top = [(-w, 18.35), (-.5, 20.35), (-.5, 20.72), (.5, 20.72), (.5, 20.35), (w, 18.35)]; C = Point(0, yc).buffer(R, 20).intersection(ret(-9, 8.3, 9, 99)); E = [Polygon([(p+x, q) for p, q in forma('c', a, .5, b)]).buffer(0) for x, a, b in ((-4.1, 2.2, 5.7), (0, 3.0, 6.4), (4.1, 2.2, 5.7))]
    with m.com(t=(0, 0, ZR)):
        W = Polygon([(-w, -2), (w, -2)]+top[::-1]); chao(m, 'parede', W.difference(uni(C, *E)), 0, CR); costas(m, 'parede', W.intersection(ret(-9, 14, 9, 99)), -.4, CR)
        for g in E: rel(m, 'tinta', g.buffer(.25, join_style='mitre').difference(g).intersection(ret(-9, .5, 9, 99)), -.3, .08, OC); x0, y0, x1, y1 = g.bounds; m.quad('parede', (x0, y0, -.9), (x1, y0, -.9), (x1, y1, -.9), (x0, y1, -.9), '#1d1712')
        folha_escura(m, C, -.28, '#31384c'); rel(m, 'moldura', Point(0, yc).buffer(6.17, 20).difference(Point(0, yc).buffer(R, 20)).intersection(ret(-9, 8.3, 9, 99)), -.28, .12, '#efece3')
        for a in np.linspace(0, PI, 31)[1:-1]: rel(m, 'moldura', fita([(5.56*math.cos(a), yc+5.56*math.sin(a)), (6.13*math.cos(a), yc+6.13*math.sin(a))], .018), .12, .125, '#b9b4a6')
        fe = '#2d4038'; lim = C.buffer(.02)
        for r, e in ((.9, .05), (1.75, .03), (2.55, .03), (3.3, .05), (4.15, .03), (4.95, .05)): rel(m, 'tinta', Point(0, yc).buffer(r+e, 14).difference(Point(0, yc).buffer(r-e, 14)).intersection(lim), -.28, -.16, fe)
        for i in range(0, 25): a = PI*i/24; r0 = .9 if i % 4 == 0 else 2.55 if i % 2 == 0 else 3.3; m.tubo('tinta', [(r0*math.cos(a), yc+r0*math.sin(a), -.2), (R*math.cos(a), yc+R*math.sin(a), -.2)], .045 if i % 4 == 0 else .028, fe, 4, False)
        for i in range(12): a = PI*(i+.5)/12; c, s = math.cos(a), math.sin(a); rel(m, 'tinta', Polygon([((4.55+u)*c-v*s, yc+(4.55+u)*s+v*c) for u, v in ((-.34, 0), (0, -.16), (.34, 0), (0, .16))]), -.28, -.15, '#4f6b52')
        varre(m, 'moldura', [(-w, 16.72), (0, 19.38), (w, 16.72)], [(0, 0), (.10, .02), (.10, .22), (.28, .36), (.34, .52), (0, .58)], BR); k = math.atan2(19.38-16.72, w); L = math.hypot(w, 2.66)
        for s in (-1, 1):
            with m.com(rotZ(-s*k), (s*w/2, (16.72+19.38)/2, 0)): dentes(m, L-.3, -.26, .02)
            P = [(-w, 18.35), (-.5, 20.35)] if s < 0 else [(.5, 20.35), (w, 18.35)]; varre(m, 'moldura', P, [(0, -.14), (.08, -.12), (.08, .05), (-.42, .05)], BR)
        bl(m, 'moldura', -.58, .58, 20.66, 20.80, -.45, .10, BR, 'xXYyzZ')
    # piso da entrada, sacada, guarda-corpo e o relógio
    bl(m, 'pedra', -6.2, 6.2, -2, .5, ZR, ZT+.01, '#a99a84', 'YZ')
    bl(m, 'moldura', -6.18, 6.18, 8.02, 8.42, ZR, ZT+.05, BR, 'yYZ'); bl(m, 'moldura', -6.18, 6.18, 8.22, 8.42, ZT, ZT+.28, BR, 'yYZ')
    for a, b in ((-6.18, -1.1), (1.1, 6.18)): barras(m, a, b, 8.42, 9.42, ZT+.12, '#2d3a36', .15, .026, (0., .18, 1.), 'tinta')
    with m.com(t=(0, 8.42, ZT+.05)):
        c = '#eae5d8'; g = uni(ret(-1.05, 0, 1.05, .42), Point(0, 1.05).buffer(.78, 8), Polygon([(-.95, .4), (.95, .4), (.62, 1.5), (-.62, 1.5)]), Polygon([(-.42, 1.7), (.42, 1.7), (.52, 1.98), (.22, 2.06), (0, 2.34), (-.22, 2.06), (-.52, 1.98)])); rel(m, 'moldura', g, -.12, .16, c); costas(m, 'moldura', g, -.12, c); rel(m, 'moldura', Point(0, 1.05).buffer(.64, 8).difference(Point(0, 1.05).buffer(.50, 8)), .16, .24, cor(c, 1.05)); rel(m, 'tinta', Point(0, 1.05).buffer(.50, 8), .16, .18, '#dfe7ea')
        for i in range(12): a = math.tau*i/12; rel(m, 'tinta', fita([(.38*math.sin(a), 1.05+.38*math.cos(a)), (.46*math.sin(a), 1.05+.46*math.cos(a))], .02), .18, .19, '#22252a')
        for a, r in ((-1.05, .26), (1.05, .38)): rel(m, 'tinta', fita([(0, 1.05), (r*math.sin(a), 1.05+r*math.cos(a))], .022), .19, .20, '#22252a')
        for s in (-1, 1): rel(m, 'moldura', uni(Point(s*1.02, .55).buffer(.24, 4), Point(s*.82, 1.12).buffer(.17, 4)), .16, .22, c); rel(m, 'moldura', uni(ret(s*1.95-.09, .0, s*1.95+.09, .5), Polygon([(s*1.95-.2, .5), (s*1.95, 1.05), (s*1.95+.2, .5)]), *[Point(s*1.95+t*.28, .62).buffer(.16, 4) for t in (-1, 1)]), -.04, .06, c)
def marquise(m):
    """marquise de ferro: telhado vermelho em arco abatido, tímpano verde com volutas, colunas finas"""
    w, y0, f = 7.3, 5.5, 2.2; r = (w*w+f*f)/(2*f); A = np.linspace(-math.asin(w/r), math.asin(w/r), 17); P = np.array([(r*math.sin(a), y0+f-r+r*math.cos(a)) for a in A]); zs = (.30, ZT-.6)
    for d, inv, c in ((.10, False, VM), (-.02, True, '#472423')): G = np.array([[(x, y+d, z) for x, y in P] for z in zs]); m.grade('tinta', G, c, np.array([[(x, z) for x, y in P] for z in zs]), inv)
    g = Polygon(list(P[::-1])+[(-w, y0), (w, y0)]).buffer(0); rel(m, 'tinta', g, -.06, .02, VD); costas(m, 'tinta', g, -.06, cor(VD, .7)); varre(m, 'tinta', P, [(.02, -.10), (.34, -.08), (.34, .12), (.0, .14)], '#5a2626'); bl(m, 'tinta', -w-.06, w+.06, y0-.26, y0, -.10, .16, '#5a2626', 'xXyYZz')
    S = []
    for s in (-1, 1): S += [espiral(s*1.5, y0+1.05, .50, .4, 1.25, s, 18), espiral(s*3.1, y0+.76, .42, 2.9, 1.25, -s, 18), espiral(s*4.4, y0+.50, .27, .6, 1.2, s, 14), [(s*.35, y0+.5), (s*1.2, y0+.45), (s*2.2, y0+.95), (s*2.8, y0+.35), (s*3.9, y0+.6), (s*5.5, y0+.22)]]
    for q in S: rel(m, 'tinta', fita(q, .05).simplify(.015).intersection(g.buffer(-.05)), .02, .05, '#9cc3ab')
    rel(m, 'tinta', Point(0, y0+1.0).buffer(.42, 6).difference(Point(0, y0+1.0).buffer(.28, 6)).intersection(g), .02, .06, '#9cc3ab')
    for s in (-1, 1):
        bl(m, 'tinta', *sorted((s*w, s*(w-.16))), y0-.26, y0, ZT-.6, 0, '#5a2626', 'xXyY')
        for x, z in ((5.9, -.12), (3.05, -.12), (5.9, -3.6)):
            m.torno('tinta', [(.20, .45), (.20, .75), (.13, .85), (.095, 1.1), (.075, 4.6), (.14, 4.7), (.14, 4.8), (.085, 4.9), (.085, y0-.24)], (s*x, 0, z), '#552a2a', 8)
            for t in (-1, 1): q = [(s*x+t*.08, 4.55, z), (s*x+t*.25, 4.75, z), (s*x+t*.62, 5.0, z), (s*x+t*.75, y0-.24, z)]; m.tubo('tinta', q, .04, '#552a2a', 5)
    bl(m, 'pedra', -6.15, 6.15, -2, .5, ZT-.6, .3, '#a99a84', 'xXYZ')
def sobrado(m, s, zf, zt=-24.):
    """ala de dois andares: quatro tramos entre pilastras brancas"""
    x0, x1 = 11.9, 23.46; B = (13.24, 15.93, 18.63, 21.32)
    with m.com(t=(0, 0, zf)):
        V = []
        for x in B: V += [jan(m, s*x, 9.6, 12.4), jan(m, s*x, 2.5, 6.2, arco='a')]; painel(m, s*x, 1.85, 12.92, 13.42); painel(m, s*x, 1.85, 8.35, 8.98); painel(m, s*x, 1.85, 1.3, 1.95)
        chao(m, 'parede', ret(s*x0, -2, s*x1, 15).difference(uni(*V)), 0, CR)
        for a, b in ((14.18, 15.0), (16.87, 17.70), (19.57, 20.39), (22.28, x1+.09)): bl(m, 'moldura', *sorted((s*a, s*b)), .9, 13.6, 0, .11, BR, 'xXZ')
    R = [(s*x0, zf), (s*x1, zf), (s*x1, zt), (s*6.3, zt)] if s > 0 else [(s*6.3, zt), (s*x1, zt), (s*x1, zf), (s*x0, zf)]
    for a, b in zip(R, R[1:]):
        F, L = face(m, a, b); frente = a[1] == b[1] == zf; fundo = a[1] == b[1] == zt
        if frente: continue
        with F:
            chao(m, 'parede', ret(-L/2, 7.5, L/2, 15), 0, CR)
            if fundo: rasas(m, -L/2+.6, L/2-.6, ((9.6, 12.4),), BR, OC, 2.9, 1.35, 1., 0.)
            else:
                for i in range(4): x = (i-1.5)*3.1; painel(m, x, 2.35, 9.6, 13.0, '#dcae72'); bl(m, 'moldura', x+1.28, x+1.82, 8.7, 13.6, 0, .08, BR, 'xXZ') if i < 3 else None
                for x in (-L/2, L/2): bl(m, 'moldura', *((x, x+1.0) if x < 0 else (x-1.0, x)), 8.7, 13.6, 0, .08, BR, 'xXZ')
    R = np.array(R, float); corre(m, 'moldura', R, [(0, 13.55), (.14, 13.60), (.14, 13.72), (.34, 13.92), (.38, 14.10), (0, 14.20)], BR, False); corre(m, 'moldura', R, [(0, 14.86), (.07, 14.90), (.07, 15.10), (-.35, 15.10), (-.35, 13.9)], BR, False); F2 = R[:2] if s > 0 else R[2:]; corre(m, 'moldura', F2, [(.0, 7.45), (.13, 7.50), (.13, 7.64), (.26, 7.78), (.28, 7.94), (0, 8.04)], BR, False); corre(m, 'moldura', F2, [(.14, -2), (.14, .90), (.0, .98)], PL, False)
    telhado(m, Polygon([(s*6.3, zf-.3), (s*(x1-.35), zf-.3), (s*(x1-.35), zt+.3), (s*6.3, zt+.3)]), 14.0, TL, 0., .2)
def terreo(m, P, vaos):
    """alas térreas: P é a linha das paredes, da esquerda para a direita; vaos diz, por pano, quantas janelas (número) ou quais são portas"""
    P = np.array(P, float)
    for i, (a, b) in enumerate(zip(P, P[1:])):
        F, L = face(m, a, b); q = vaos[i]
        with F:
            V = []
            if isinstance(q, str): n = len(q); V = [jan(m, (j-(n-1)/2)*L/n, .95 if c == 'p' else 2.4, 6.3, 1.3, 'a', .16, '#d8bf8c', sobre=1) for j, c in enumerate(q)]
            elif q: rasas(m, -L/2+.8, L/2-.8, ((2.4, 6.2),), BR, '#d8bf8c', q, 1.3, 1.2, 0.)
            chao(m, 'parede', ret(-L/2, -2, L/2, 8.5).difference(uni(*V)) if V else ret(-L/2, -2, L/2, 8.5), 0, CR)
    corre(m, 'moldura', P, [(.12, -2), (.12, .90), (.0, .98)], PL, False); corre(m, 'moldura', P, [(0, 7.15), (.10, 7.20), (.10, 7.42), (.28, 7.62), (.36, 7.78), (.36, 7.94), (0, 8.04)], BR, False); corre(m, 'moldura', P, [(0, 8.46), (.07, 8.50), (.07, 8.70), (-.35, 8.70), (-.35, 7.7)], BR, False)
def salao(m):
    """o salão do meio, de duas águas atrás do oitão, e o lanternim vermelho"""
    w, y1, k, zt = 6.2, 18.7, .40, -32.6; ye = y1-(w+.3)*k
    for s in (-1, 1):
        agua(m, Polygon([(0, zt-.3), (s*(w+.3), zt-.3), (s*(w+.3), ZR-.35), (0, ZR-.35)]), (0, y1, 0), (-s*k, 0), TL); a, b = ((w, ZR), (w, zt)) if s > 0 else ((-w, zt), (-w, ZR)); F, L = face(m, a, b)
        with F: chao(m, 'parede', ret(-L/2, 7.5, L/2, ye+.15), 0, CR); bl(m, 'moldura', -L/2, L/2, ye-.35, ye+.02, 0, .22, BR, 'yZ')
    m.tubo('telha', [(0, y1+.04, zt-.3), (0, y1+.04, ZR-.35)], .14, cor(TL, .9), 6)
    with m.com(rotY(PI), (0, 0, zt)): g = Polygon(forma('c', 3.4, 11.4, 15.4)).buffer(0); chao(m, 'parede', Polygon([(-w, 7.5), (w, 7.5), (w, ye+.1), (0, y1-.05), (-w, ye+.1)]).difference(g), 0, CR); rel(m, 'tinta', g.buffer(.25).difference(g), -.2, .08, OC); vidraca(m, g, -.17, 4, 4)
    c, c2 = '#4b2423', '#592a29'
    with m.com(t=(0, 0, -15.2)):
        m.torno('tinta', [(1.95, 16.6), (1.95, 20.1), (2.05, 20.1), (2.05, 20.3), (1.7, 20.35), (1.7, 22.9)], (0, 0, 0), c, 8, a0=PI/8, duro=10)
        for i in range(8):
            with m.com(rotY(i*PI/4)): q = 1.7*math.cos(PI/8); u = ret(-.52, 20.55, .52, 22.75); m.quad('esquadria', (-.52, 20.55, q+.02), (.52, 20.55, q+.02), (.52, 22.75, q+.02), (-.52, 22.75, q+.02), '#6a3837', [(.12, 1.88), (.88, 1.88), (.88, .12), (.12, .12)]); venez(m, q+.03, '#5e2e2d')
        m.torno('tinta', [(1.6, 22.8), (2.42, 22.72), (2.42, 22.95), (1.12, 23.72), (1.08, 23.8), (1.06, 24.6), (.96, 25.0), (.74, 25.3), (.42, 25.45), (.20, 25.5), (.16, 25.62)], (0, 0, 0), c2, 8, a0=PI/8, duro=22)
        for i in range(8): a = PI/8+i*PI/4; m.tubo('tinta', [(1.08*math.cos(a), 23.8, 1.08*math.sin(a)), (1.06*math.cos(a), 24.6, 1.06*math.sin(a)), (.74*math.cos(a), 25.32, .74*math.sin(a))], .045, cor(c2, .8), 4, False)
        m.torno('bronze', [(.10, 25.6), (.10, 25.75), (.24, 25.95), (.24, 26.05), (.10, 26.3), (.12, 26.4), (.05, 26.7), (0, 27.0)], (0, 0, 0), '#8d8350', 8)
def venez(m, z, col):
    for j in range(9): y = 20.65+j*.235; m.quad('tinta', (-.5, y, z+.05), (.5, y, z+.05), (.5, y+.15, z), (-.5, y+.15, z), col)
def gare(m, x0, x1, z1, z0, yb, n, larg=.42):
    """galpão de trilhos: plataforma de pedra, colunas e tesouras de ferro, cobertura de zinco com lanternim corrido, oitão envidraçado"""
    w = (x1-x0)/2; c = (x0+x1)/2; D = z1-z0; fe, zn = '#5b6a5f', '#a9afaa'; yr = yb+w*larg; u = min(1.6, w*.2)
    with m.com(t=(c, 0, z1)):
        for s in (-1, 1): bl(m, 'pedra', *sorted((s*w, s*w*.30)), -2, .95, -D, 0, '#a59a88', 'xXYz'); bl(m, 'pedra', *sorted((s*w, s*(w-.55))), .95, 1.0, -D, 0, '#c9bea8', 'Y')
        bl(m, 'pedra', -w*.30, w*.30, -2, .25, -D, 0, '#6f665a', 'Yz')
        for x in (-.72, .72): bl(m, 'tinta', x-.04, x+.04, .25, .42, -D, 0, '#5a4a40', 'xXYz')
        for s in (-1, 1):
            q = [(s*(w+.7), yb-.7*larg, 0), (s*u, yr-u*larg, 0), (s*u, yr-u*larg, -D-.4), (s*(w+.7), yb-.7*larg, -D-.4)]; zinco(m, q if s > 0 else q[::-1], zn)
            q = [(s*(u+.45), yr-u*larg+.62, .0), (0, yr+.85, .0), (0, yr+.85, -D-.4), (s*(u+.45), yr-u*larg+.62, -D-.4)]; zinco(m, q if s > 0 else q[::-1], cor(zn, 1.05)); bl(m, 'tinta', *sorted((s*u, s*(u-.06))), yr-u*larg-.05, yr-u*larg+.78, -D, 0, '#4d5a52', 'xXz')
            bl(m, 'tinta', *sorted((s*(w+.68), s*(w+.62))), yb-.7*larg-.55, yb-.7*larg+.02, -D-.4, 0, '#5f2c2a', 'xXyzZ'); bl(m, 'tinta', *sorted((s*(w-.1), s*(w-.34))), yb-.42, yb-.08, -D, 0, fe, 'xXy')
        for i in range(n+1):
            z = -.3-(D-.6)*i/n; T = lambda a, b, r=.06, k=5: m.tubo('tinta', [(*a, z), (*b, z)], r, fe, k, False)
            for s in (-1, 1):
                m.torno('tinta', [(.24, .95), (.24, 1.5), (.13, 1.62), (.11, yb-1.1), (.19, yb-1.0), (.19, yb-.85), (.12, yb-.8), (.12, yb-.3)], (s*(w-.22), 0, z), fe, 8); T((s*w, yb-.16), (0, yr-.16), .085); m.tubo('tinta', [(s*(w-.24), yb-1.5, z), (s*(w-.5), yb-.75, z), (s*(w-1.5), yb-.22, z)], .055, fe, 5, False)
                for a, b in (((w*.5, yb-.12), (w*.5, yb+w*.5*larg-.2)), ((w*.5, yb-.12), (w*.22, yb+w*.78*larg-.25)), ((w*.76, yb-.12), (w*.5, yb+w*.5*larg-.2))): T((s*a[0], a[1]), (s*b[0], b[1]), .045, 4)
            T((-w+.2, yb-.14), (w-.2, yb-.14), .06); T((0, yb-.14), (0, yr-.2), .05, 4)
        with m.com(rotY(PI), (0, 0, -D-.15)):      # oitão do fundo
            g = Polygon([(-w, yb-.1), (w, yb-.1), (0, yr-.1)]); G = g.intersection(Point(0, yb-.1).buffer((yr-yb)*.78, 12)); rel(m, 'tinta', g.difference(G), -.06, .03, '#5f2c2a'); costas(m, 'tinta', g, -.07, '#4a2a28'); folha_escura(m, G, .0, '#4b5870')
            for a in np.linspace(0, PI, 13)[1:-1]: m.tubo('tinta', [(.4*math.cos(a), yb-.1+.4*math.sin(a), .03), ((yr-yb)*.78*math.cos(a), yb-.1+(yr-yb)*.78*math.sin(a), .03)], .035, fe, 4, False)
def zinco(m, q, col):
    """folha de zinco vista por cima e por baixo"""
    m.quad('tinta', *q[::-1], col); m.quad('tinta', *[(x, y-.05, z) for x, y, z in q], cor(col, .62))
def ergue(m):
    for s in (-1, 1): torre(m, s); sobrado(m, s, -10.2 if s > 0 else -11.2)
    arco(m); salao(m)
    with m.com(t=(.7, 0, .6)): marquise(m)
    terreo(m, [(23.46, -10.2), (33.1, -10.2), (33.1, -26.9), (15.9, -26.9), (15.9, -32.6), (-9.35, -32.6)], ('jpj', 'jjjj', 3.4, 0, 3.6)); terreo(m, [(-9.35, -32.4), (-34.8, -32.4), (-34.8, -11.2), (-23.46, -11.2)], (3.6, 'jjjjj', 'jjpj'))
    telhado(m, Polygon([(23.5, -10.5), (32.8, -10.5), (32.8, -26.6), (15.6, -26.6), (15.6, -32.3), (6.3, -32.3), (6.3, -24), (23.5, -24)]), 7.75, TL, 0., .2); telhado(m, Polygon([(-34.5, -11.5), (-23.5, -11.5), (-23.5, -24), (-6.3, -24), (-6.3, -32.1), (-34.5, -32.1)]), 7.75, TL, 0., .2)
    gare(m, -9.35, 12.15, -32.6, -106.9, 6.6, 12); gare(m, 16.0, 27.1, -26.9, -84.7, 5.4, 9)
