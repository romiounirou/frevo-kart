"""Casa da Cultura, antiga Casa de Detenção: contorno do mapa (cruz de quatro braços, cantos redondos) e fotos de rua do lado do poente, mais duas vistas de longe do arquivo de jornal.
Das fotos: três andares de janelinhas gradeadas a cada 3,3 m (dez em cada lado do braço e uma em cada canto), ponta com porta e dois janelões em arco, faixas azul e ocre, platibanda a 15 m, tambor a 19 m e cúpula de metal a 25,7 m, a frente do rio com frontão; cores e manchas.
Estimados (erro de meio metro): as alturas do tambor e da frente do rio, as janelas laterais dela, os pescoços entre os braços e a cúpula, e a ponta do nascente e a do sul, que repetem a do poente.
Referencial: a frente é a ponta do poente, a da porta de hoje; o cruzamento fica em z=-58,2."""
import math, numpy as np
from shapely.geometry import Polygon, Point
from malha import *
from casario import Y, Z, contorno as forma
from igrejas_olinda import uni, rel, bl, agua, escorrido
from marcos_olinda import ret
NOME = 'Casa da Cultura'
TEXTO = 'Cadeia do século 19 em forma de cruz: hoje cada cela é uma loja de artesanato.'
LUGAR = (-8.0662213, -34.8838271)
OLHA = 252.3
PI = math.pi; O = (-.2, 0, -58.2); HW, RI, RE, R = 8.7, 16.0, 58.2, 3.7      # meia largura do braço, começo e fim contados do cruzamento, raio dos cantos
CAL, SUJO, PED, GR, AZ, OC, CZ, TL = '#f3f0e8', '#55564f', '#bda98a', '#4d5668', '#477f90', '#a5673f', '#cfccc1', '#eec2a6'
YC, YP = 12.35, 15.0      # pé das faixas e alto da platibanda
LIN = (2.75, 7.15, 11.1)      # meio das janelas de cada andar
def chao(m, mat, g, z, col):
    """face plana da parede, com a textura contada do chão"""
    q = triang(g)[:, ::-1].reshape(-1, 2); m.tris(mat, np.c_[q, np.full(len(q), z)].reshape(-1, 3, 3), col, (q*[1, -1]).reshape(-1, 3, 2))
def face(m, a, b):
    """referencial de um pano de parede que vai de a até b (x,z), da esquerda para a direita de quem olha de fora"""
    d = np.subtract(b, a); return m.com(rotY(math.atan2(-d[1], d[0])), ((a[0]+b[0])/2, 0, (a[1]+b[1])/2)), float(np.hypot(*d))
def fora(P, e, fecha):
    """desloca a linha P para fora, com as quinas em esquadria"""
    P = np.asarray(P, float); u = np.diff(np.r_[P, P[:1]] if fecha else P, axis=0); u /= np.hypot(*u.T)[:, None]; n = np.c_[-u[:, 1], u[:, 0]]
    a, b = (np.roll(n, 1, 0), n) if fecha else (np.r_[n[:1], n], np.r_[n, n[-1:]]); return P+(a+b)*(e/(1+(a*b).sum(1)))[:, None]
def corre(m, mat, P, perf, col, fecha=True):
    """perfil (para fora, altura) que corre pela linha P em planta"""
    Q = []; U = []; c = 0.
    for i, (e, y) in enumerate(perf):
        q = fora(P, e, fecha); q = np.r_[q, q[:1]] if fecha else q; s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; c += math.hypot(e-perf[i-1][0], y-perf[i-1][1]) if i else 0; Q.append(np.c_[q[:, 0], np.full(len(q), y), q[:, 1]]); U.append(np.c_[s, np.full(len(q), -c)])
    for i in range(len(Q)-1): m.grade(mat, np.array(Q[i:i+2]), col, np.array(U[i:i+2]))
def coroa(m, P, fecha=True, sem=1):
    """faixa azul, cornija ocre, platibanda manchada de mofo e o seu lado de dentro"""
    corre(m, 'moldura', P, [(0, YC), (.05, YC), (.07, YC+.36), (.03, YC+.38)], AZ, fecha); corre(m, 'moldura', P, [(.03, YC+.38), (.12, YC+.45), (.28, YC+.58), (.33, YC+.68), (.33, YC+.76)], OC, fecha); corre(m, 'moldura', P, [(.33, YC+.76), (.40, YC+.79), (.40, YC+.90), (0, YC+.98)], CZ, fecha)
    escorrido(m, (np.r_[P, P[:1]] if fecha else P)[::-1], YC+.96, YP-.16, '#dedbd1', SUJO, sem, 'parede', du=.62, ny=5, f=.85); corre(m, 'moldura', P, [(0, YP-.18), (.07, YP-.14), (.07, YP-.02), (.03, YP), (-.34, YP), (-.34, YP-1.3)], '#a3a29a', fecha)
def grades(m, x0, x1, y0, y1, z, nx, ny, e=.034):
    for i in range(1, nx): x = x0+(x1-x0)*i/nx; m.quad('ferro', (x-e/2, y0, z), (x+e/2, y0, z), (x+e/2, y1, z), (x-e/2, y1, z), GR)
    for i in range(1, ny): y = y0+(y1-y0)*i/ny; m.quad('ferro', (x0, y-e/2, z+.01), (x1, y-e/2, z+.01), (x1, y+e/2, z+.01), (x0, y+e/2, z+.01), GR)
def janela(m, x, y, w=1.18, h=1.3):
    """janelinha de cela: guarnição de pedra que entra na parede, fundo escuro e grade"""
    g = ret(x-w/2, y-h/2, x+w/2, y+h/2); k = .90+.16*((x*7.3+y*3.1) % 1); rel(m, 'pedra', ret(x-w/2-.20, y-h/2-.22, x+w/2+.20, y+h/2+.20).difference(g), -.30, .05, cor(PED, k)); m.quad('parede', (x-w/2, y-h/2, -.30), (x+w/2, y-h/2, -.30), (x+w/2, y+h/2, -.30), (x-w/2, y+h/2, -.30), '#1c1b1a'); grades(m, x-w/2, x+w/2, y-h/2, y+h/2, -.10, 5, 5); return g
def janelao(m, x, a, b, w=1.5, porta=False):
    """vão em arco pleno com moldura de pedra, impostas, grade e leque de ferro"""
    g = Polygon([(p+x, q) for p, q in forma('c', w, a, b)]).buffer(0); r = w/2; ys = b-r; an = g.buffer(.25, join_style='mitre').difference(g); an = an.intersection(ret(-99, a, 99, 99)) if porta else an
    rel(m, 'pedra', an, -.34, .06, PED); m.quad('parede', (x-r, a, -.34), (x+r, a, -.34), (x+r, b, -.34), (x-r, b, -.34), '#1a1918')
    for s in (-1, 1): bl(m, 'pedra', *sorted((x+s*(r-.02), x+s*(r+.33))), ys-.14, ys+.10, .0, .12, cor(PED, 1.05), 'xXyYZ')
    if not porta: bl(m, 'pedra', x-r-.33, x+r+.33, a-.26, a-.02, 0, .13, cor(PED, .96), 'xXyYZ')
    grades(m, x-r, x+r, a, ys, -.12, 6, max(5, round((ys-a)/.27))); m.quad('ferro', (x-r, ys-.03, -.11), (x+r, ys-.03, -.11), (x+r, ys+.03, -.11), (x-r, ys+.03, -.11), GR)
    for t in np.linspace(0, PI, 8)[1:-1]: c, s = math.cos(t), math.sin(t); e = .018; q = [(x+.3*r*c+e*s, ys+.3*r*s-e*c), (x+r*c+e*s, ys+r*s-e*c), (x+r*c-e*s, ys+r*s+e*c), (x+.3*r*c-e*s, ys+.3*r*s+e*c)]; m.quad('ferro', *[(*p, -.11) for p in q], GR)
    for f in (.32, .68): m.tris('ferro', np.c_[(t := triang(Point(0, 0).buffer(r*f+.02, 6).difference(Point(0, 0).buffer(r*f-.02, 6)).intersection(ret(-9, 0, 9, 9)))[:, ::-1].reshape(-1, 2)) + [x, ys], np.full(len(t), -.105)].reshape(-1, 3, 3), GR)
    return g
def rosacea(m, y, z, r):
    """medalhão em relevo da platibanda: aro, raios e miolo"""
    c = '#9d9c93'; rel(m, 'moldura', Point(0, y).buffer(r, 6).difference(Point(0, y).buffer(r*.86, 6)), z, z+.07, c); rel(m, 'moldura', Point(0, y).buffer(r*.24, 3), z, z+.09, c)
    for a in np.linspace(0, math.tau, 13)[:-1]: rel(m, 'moldura', Polygon([(0+r*.28*math.cos(a), y+r*.28*math.sin(a)), (r*.62*math.cos(a-.17), y+r*.62*math.sin(a-.17)), (r*.80*math.cos(a), y+r*.80*math.sin(a)), (r*.62*math.cos(a+.17), y+r*.62*math.sin(a+.17))]), z, z+.05, c)
def canto(cx, cz, t0):
    """os quebras de um canto redondo: um pano mais largo no meio, para a janela"""
    return [(cx+R*math.sin(math.radians(t0+t)), cz+R*math.cos(math.radians(t0+t))) for t in (0, 15, 30, 60, 75, 90)]
PRATOS = ((2.58, 5.2), (3.5, 5.5), (1.98, 4.7), (2.8, 4.5), (3.45, 4.9), (4.3, 5.3), (5.15, 5.2), (2.9, 3.5), (2.15, 3.8), (3.5, 4.1), (4.25, 3.85), (5.15, 4.0), (4.9, 3.35), (1.75, 3.1), (3.15, 2.75), (3.8, 3.2), (4.4, 2.65), (5.15, 2.35), (4.75, 4.55), (2.35, 4.2), (3.95, 4.55), (5.4, 3.0))
def braco(m, k):
    """um braço da cruz: origem no cruzamento, a ponta em z=RE"""
    c = HW-R; C = [canto(c, RE-R, 0), canto(c, RI+R, 90), canto(-c, RI+R, 180), canto(-c, RE-R, 270)]; P = [p for q in C for p in q]; n = len(P); JX = [RI+1.05+4.9+3.3*i for i in range(10)]
    for i in range(n):
        a, b = P[i], P[(i+1) % n]; j = i % 6; F, L = face(m, a, b)
        with F:
            g = ret(-L/2, -2., L/2, YC+.05); V = []
            if j == 2: V = [janela(m, 0, y) for y in LIN]      # o pano do meio do canto
            elif j == 5 and i in (5, 17):      # lados compridos
                for z in JX: s = (a[1]-z if i == 5 else z-a[1])-L/2; V += [janela(m, s, y) for y in LIN]
            elif j == 5 and i == 23:      # a ponta
                V = [janelao(m, 0, -.1, 3.25, porta=True), janelao(m, 0, 4.45, 7.3), janelao(m, 0, 8.3, 11.25)]; rosacea(m, 14.05, 0., .78)
                if k == 0:
                    for q, (x, y) in enumerate(PRATOS): prato(m, x, y, ('#5f4436', '#7d4c36', '#433f3f', '#93613f', '#4b5d70')[q % 5])
            chao(m, 'parede', g.difference(uni(*V)) if V else g, 0, CAL)
    coroa(m, np.array(P), True, k+3)
    # telhado de quatro águas atrás da platibanda, aparado nos cantos redondos, com as caixas de luz na cumeeira
    w = HW-.3; r0, r1 = RI+.3, RE-.3; yb = YP-1.05; i = .48; G = Polygon(fora(P, -.3, True)); cu = yb+w*i
    for g, p, gr in ((Polygon([(-w, r1), (w, r1), (0, r1-w)]), (0, yb, r1), (0, -i)), (Polygon([(-w, r0), (w, r0), (0, r0+w)]), (0, yb, r0), (0, i)), (Polygon([(-w, r0), (-w, r1), (0, r1-w), (0, r0+w)]), (-w, yb, 0), (i, 0)), (Polygon([(w, r0), (w, r1), (0, r1-w), (0, r0+w)]), (w, yb, 0), (-i, 0))): agua(m, g.intersection(G), p, gr, TL)
    m.tubo('telha', [(0, cu+.03, r0+w), (0, cu+.03, r1-w)], .15, cor(TL, .9), 6)
    for s in (-1, 1):
        for a, b in ((r1, r1-w), (r0, r0+w)): d = 1.1; m.tubo('telha', [(s*(w-d), yb+d*i+.03, a+(b-a)*d/w), (0, cu+.03, b)], .13, cor(TL, .9), 6)
    for z in (8.2, 15.6, 23.8, 31.6): bl(m, 'moldura', -1.0, 1.0, cu-.9, cu+.62, RI+z-.7, RI+z+.7, '#c9c6bb', 'xXzZ'); bl(m, 'moldura', -1.2, 1.2, cu+.62, cu+.74, RI+z-.9, RI+z+.9, '#a9a79e', 'xXyYzZ'); [m.quad('esquadria', *(((s*1.005, cu-.3, RI+z+s*.55), (s*1.005, cu-.3, RI+z-s*.55), (s*1.005, cu+.5, RI+z-s*.55), (s*1.005, cu+.5, RI+z+s*.55))), '#2a2c2e') for s in (-1, 1)]
def prato(m, x, y, c):
    """um dos pratos de barro espalhados na parede da entrada"""
    a = [(x+.15*math.cos(t), y+.15*math.sin(t)) for t in np.linspace(0, math.tau, 8)[:-1]]; rel(m, 'tinta', Polygon(a), 0, .06, c); rel(m, 'tinta', Point(x, y).buffer(.08, 1), .06, .075, cor(c, 1.7))
def pescoco(m, h, r0, r1, sem):
    """ligação estreita entre o braço e o cruzamento, sem janela"""
    for P in ([(h, r1), (h, r0)], [(-h, r0), (-h, r1)]):
        F, L = face(m, *P)
        with F: chao(m, 'parede', ret(-L/2, -2, L/2, YC+.05), 0, CAL)
        coroa(m, np.array(P, float), False, sem)
    for s in (-1, 1): agua(m, Polygon([(0, r0), (s*(h-.3), r0), (s*(h-.3), r1), (0, r1)]), (s*(h-.3), YP-1.05, 0), (-s*.48, 0), TL)
def miolo(m):
    """corpo do cruzamento, tambor comprido de oito faces e a cúpula de metal em gomos"""
    P = [(-5.6, 8.2), (2.6, 8.2), (7.9, 3.3), (7.9, -3.3), (2.6, -8.2), (-5.6, -8.2)]
    for a, b in zip(P, P[1:]):
        F, L = face(m, a, b)
        with F: chao(m, 'parede', ret(-L/2, -2, L/2, YC+.05), 0, CAL)
    coroa(m, np.array(P, float), False, 11); m.chapa('moldura', Polygon(P), YP-1.1, '#a9a79e')
    T = np.array([(-2.6, 7.65), (2.6, 7.65), (5.4, 3.9), (5.4, -3.9), (2.6, -7.65), (-2.6, -7.65), (-5.4, -3.9), (-5.4, 3.9)]); yt = 19.2
    escorrido(m, np.r_[T, T[:1]][::-1], YP-1.2, yt-.5, CAL, '#77776f', 21, 'parede', du=.8, ny=5, f=.6); corre(m, 'moldura', T, [(0, yt-.55), (.08, yt-.52), (.08, yt-.40), (.22, yt-.30), (.30, yt-.16), (.30, yt), (-.5, yt+.05)], '#e9e6dc')
    B = T*[.915, .92]; h = 6.45; A = np.linspace(0, 1.40, 11); f = lambda t: math.cos(t)**.86
    for a, b in zip(B, np.roll(B, -1, 0)):
        L = np.hypot(*(b-a)); k = max(2, round(L/.95)); S = np.linspace(0, 1, k+1)
        m.grade('tinta', np.array([[(*(p := (a+(b-a)*s)*f(t)), yt+.05+h*math.sin(t)) for s in (0, 1)] for t in A])[:, :, [0, 2, 1]], '#aeb4b0', np.array([[(s*L, -t*h) for s in (0, 1)] for t in A]))
        for s in S[:-1]: q = a+(b-a)*s; u = (b-a)/L*(.055 if s else .10); o = np.array([-(b-a)[1], (b-a)[0]])/L*.05; m.grade('tinta', np.array([[(*(q*f(t)+v*max(f(t), .3)+w), yt+.06+(h+.03)*math.sin(t)) for v, w in ((-u, 0*o), (0*u, o), (u, 0*o))] for t in A])[:, :, [0, 2, 1]], '#929995' if s else '#838a86')
    m.torno('tinta', [(1.35, 0), (1.42, .05), (1.42, .18), (.9, .45), (.42, .85), (.18, 1.1), (.20, 1.22), (.07, 1.4), (.05, 1.75), (0, 1.8)], (0, yt+h*math.sin(1.40)-.1, 0), '#c3c7c3', 12, duro=40)
def rio(m):
    """a frente antiga, virada para o rio: duas águas, frontão com medalhão, três janelas em arco e o portão"""
    W, zf, zt, ye, yt = 7.87, 23.6, 5.0, 10.0, 15.55; k = (yt-ye)/W; fr = '#e8e4d8'
    with m.com(t=(0, 0, zf)):
        V = [arco(m, x, 6.6, 8.55, 1.25) for x in (-4.47, 0, 4.47)]+[arco(m, x, 1.25, 3.6, 1.3) for x in (-4.47, 4.47)]+[janelao(m, 0, -.1, 3.9, 1.7, True)]; chao(m, 'parede', Polygon([(-W, -2), (W, -2), (W, ye), (0, yt), (-W, ye)]).difference(uni(*V)), 0, CAL)
        for a, b, c in ((5.35, 5.62, .10), (.0, .62, .07)): bl(m, 'moldura', -W, W, a if a else -2, b, 0, c, fr if a else '#cfcabd', 'YyZ')
        with m.com(t=(0, .1, 0)):
            m.perfil('moldura', Polygon([(0, 0), (.10, .0), (.14, .18), (.32, .30), (.36, .46), (.36, .52), (0, .56)]), (-W-.3, ye-.55, 0), Z, Y, (-1, 0, 0), 0, fr)
            for s in (-1, 1): P = [(s*(W+.36), ye-.02), (0, yt+.24)]; inclina(m, P, fr)
        bl(m, 'moldura', -W-.3, W+.3, ye-.50, ye-.38, 0, .14, fr, 'xXYyZ'); bl(m, 'moldura', -W-.34, W+.34, ye-.38, ye-.18, 0, .32, fr, 'xXYyZ'); bl(m, 'moldura', -W-.36, W+.36, ye-.18, ye-.06, 0, .38, fr, 'xXYyZ')
        rel(m, 'moldura', Point(0, 12.0).buffer(.82, 6).difference(Point(0, 12.0).buffer(.66, 6)), 0, .09, '#b9b5a8'); rel(m, 'moldura', Point(0, 12.0).buffer(.66, 6), 0, .03, '#d5d0c2'); rel(m, 'moldura', Polygon([(-.36, 12.36), (.36, 12.36), (.36, 11.9), (0, 11.48), (-.36, 11.9)]), .03, .10, '#a9a598')
    for s in (-1, 1):
        a, b = ((W, zf), (W, zt)) if s > 0 else ((-W, zt), (-W, zf)); F, L = face(m, a, b)
        with F: V = [arco(m, -s*(L/2-d), *q) for d in (3.0, 7.4, 11.8) for q in ((1.25, 3.6, 1.3), (6.6, 8.55, 1.25))]; chao(m, 'parede', ret(-L/2, -2, L/2, ye).difference(uni(*V)), 0, CAL); bl(m, 'moldura', -L/2, L/2, ye-.38, ye-.1, 0, .22, fr, 'YyZ'); bl(m, 'moldura', -L/2, L/2, 5.35, 5.62, 0, .10, fr, 'YyZ'); bl(m, 'moldura', -L/2, L/2, -2, .62, 0, .07, '#cfcabd', 'YZ')
        agua(m, Polygon([(0, zt), (s*(W+.4), zt), (s*(W+.4), zf+.30), (0, zf+.30)]), (0, yt+.30, 0), (-s*k, 0), TL)
    m.tubo('telha', [(0, yt+.32, zt), (0, yt+.32, zf+.28)], .15, cor(TL, .9), 6)
def inclina(m, P, col):
    """cornija inclinada do frontão do rio"""
    (x0, y0), (x1, y1) = P; d = np.array([x1-x0, y1-y0]); d = d/np.hypot(*d); n = np.array([-d[1], d[0]])*(1 if d[0] > 0 else -1)
    F = [(.0, -.62), (.12, -.60), (.14, -.40), (.34, -.24), (.38, -.04), (0, -.0)]
    for (z0, h0), (z1, h1) in zip(F, F[1:]): q = [(x0+n[0]*h0, y0+n[1]*h0, z0), (x1, y1+h0/abs(n[1]), z0), (x1, y1+h1/abs(n[1]), z1), (x0+n[0]*h1, y0+n[1]*h1, z1)]; m.quad('moldura', *(q if x0 < x1 else q[::-1]), col)
def arco(m, x, a, b, w):
    """janela em arco da casa do rio: moldura caiada, vidraça clara e peitoril"""
    g = Polygon([(p+x, q) for p, q in forma('c', w, a, b)]).buffer(0); rel(m, 'moldura', g.buffer(.20, join_style='mitre').difference(g), -.28, .06, '#ddd8ca'); q = triang(g)[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds
    m.add('esquadria', np.c_[q, np.full(len(q), -.26)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/w*2, (y1-q[:, 1])/(y1-y0)*3], np.array([*cor('#e6e2d6'), 0.]), np.arange(len(q))); bl(m, 'moldura', x-w/2-.28, x+w/2+.28, a-.24, a-.02, 0, .14, '#ddd8ca', 'xXyYZ'); return g
def ergue(m):
    with m.com(t=O):
        for k in range(3):
            with m.com(rotY(k*PI/2)): braco(m, k); pescoco(m, 3.6 if k == 1 else 2.7, 7.4, 16.6, 31+k)
        miolo(m)
        with m.com(rotY(-PI/2)): rio(m)
