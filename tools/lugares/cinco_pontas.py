"""Forte das Cinco Pontas: contorno do mapa (quatro baluartes e o pátio) e fotos de rua do norte e do sul, com a câmera resolvida pelos cantos do mapa.
Das fotos: muralha inclinada branca até o cordão a 3,6 m, parapeito a 5,3 m com poucas canhoneiras, cunhais de pedra escura, bloco da porta com 28 m de frente, beiral a 8,3 m e duas janelas, portada de pedra de 4,4 m, quartel do sul com beiral a 7,6 m, latrina de três cachorros na cortina do sul; cores.
Estimados: as fachadas que dão para o pátio, a largura dos quartéis, as canhoneiras dos baluartes do poente e do nascente. Não há guaritas: nas fotos de 2021 as pontas estão sem elas.
Referencial: a frente é a cortina da porta, que olha para nor-nordeste."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, box
from malha import *
from casario import X, Y, Z, contorno as forma
from igrejas_olinda import uni, rel, bl, agua, cantaria
from marcos_olinda import ret
from casa_cultura import chao, face, fora, corre
NOME = 'Forte das Cinco Pontas'
TEXTO = 'Os holandeses o fizeram com cinco pontas; refeito em pedra, ficou com quatro e com o nome.'
LUGAR = (-8.0715401, -34.8807811)
OLHA = 22.1
PI = math.pi; CAL, CL, TL, VM = '#f4f1ea', '#fbf9f4', '#f0c6ab', '#7b3027'
YC, YT, YF, B = 3.55, 5.32, 3.95, .95      # cordão, alto do parapeito, piso da muralha e quanto a muralha recua até o cordão
_t = math.radians(OLHA); _A = np.array([[-math.cos(_t), -math.sin(_t)], [math.sin(_t), -math.cos(_t)]])
def L_(p): return (np.asarray(p, float)-(10.9, -22.1))@_A.T      # do mapa (leste, sul) para o desenho
P0 = L_([(-8.6, -30.0), (-7.5, -39.2), (-23.9, -51.0), (-26.6, -33.6), (-19.1, -28.6), (-33.3, 6.2), (-42.0, 4.7), (-53.6, 19.2), (-32.2, 21.7), (-27.1, 14.4), (11.6, 29.8), (10.7, 37.9), (24.5, 48.1), (27.6, 30.9), (21.1, 26.4), (33.7, -4.7), (41.7, -3.5), (51.5, -17.8), (34.6, -20.6), (29.8, -14.4)])
PAT = L_([(-6.1, -16.3), (-14.5, 6.0), (7.1, 14.8), (16.6, -8.4)]); P1 = fora(P0, -B, True); P2 = fora(P1, -1.5, True)
RECUO = (0, 4, 5, 9, 10, 14, 15, 19)      # cantos em que a cortina encontra o baluarte
NOTA = {1: ((6.7, 1.4), (12.9, 1.7)), 2: ((6.9, 1.4), (11.5, 1.4)), 6: ((6.5, 1.5), (12., 1.5)), 7: ((5.5, 1.5), (10.2, 1.4), (15.5, 1.5)), 11: ((2.7, 1.4), (6.1, 1.4), (11.6, 1.5)), 12: ((6., 1.5), (11.4, 1.5)), 16: ((5.8, 1.5), (11.3, 1.5)), 17: ((5.5, 1.5), (11., 1.5)), 4: ((6., 1.4), (31., 1.4)), 9: ((5.5, 1.4), (35.3, 1.4)), 14: ((6., 1.4), (27., 1.4)), **{i: ((4.4, 1.3),) for i in (0, 3, 5, 8, 10, 13, 15, 18)}}
def quatro(m, x0, x1, z0, z1, y, i, col=TL):
    """telhado de quatro águas com a cumeeira no comprimento de x"""
    w = (z1-z0)/2; zm = (z0+z1)/2; h = y+w*i
    for g, p, gr in (([(x0, z1), (x1, z1), (x1-w, zm), (x0+w, zm)], (x0, y, z1), (0, -i)), ([(x0, z0), (x1, z0), (x1-w, zm), (x0+w, zm)], (x0, y, z0), (0, i)), ([(x0, z0), (x0, z1), (x0+w, zm)], (x0, y, z0), (i, 0)), ([(x1, z0), (x1, z1), (x1-w, zm)], (x1, y, z0), (-i, 0))): agua(m, Polygon(g), p, gr, col)
    for a, b in (((x0+w, h, zm), (x1-w, h, zm)), ((x0, y, z1), (x0+w, h, zm)), ((x1, y, z1), (x1-w, h, zm)), ((x0, y, z0), (x0+w, h, zm)), ((x1, y, z0), (x1-w, h, zm))): m.tubo('telha', [np.add(a, (0, .04, 0)), np.add(b, (0, .04, 0))], .13, cor(col, .9), 6)
def janela(m, x, a, b, w, arco='r', porta=False, e=.2, fo=VM, ped='#a39178', alfa=1.):
    """vão com guarnição de pedra e folhas de madeira cor de vinho"""
    g = Polygon([(p+x, q) for p, q in forma(arco, w, a, b)]).buffer(0); an = g.buffer(e, join_style='mitre').difference(g); an = an.intersection(ret(-99, a, 99, 99)) if porta else an; rel(m, 'pedra', an, -.26, .05, ped)
    q = triang(g)[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds; m.add('esquadria', np.c_[q, np.full(len(q), -.22)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/w*2, (y1-q[:, 1])/(y1-y0)*(3 if y1-y0 > 1.8 else 2)], np.array([*cor(fo), alfa]), np.arange(len(q))); return g
def canhao(m, s):
    """canhão de ferro na canhoneira, com a boca para fora"""
    with m.com(rotX(PI/2-.07), (s, 4.72, -1.75)): m.torno('ferro', [(0, -.16), (.06, -.10), (.07, 0), (.20, .02), (.23, .14), (.20, .6), (.18, .64), (.16, 1.5), (.14, 1.95), (.18, 2.02), (.18, 2.14), (.10, 2.15), (.08, 1.9)], (0, 0, 0), '#3b3b3c', 9)
def rampa(m, a, b, c, d, L, vao):
    """pano inclinado da muralha; o da porta tem o vão recortado"""
    g = ret(0, -2, L, YC); k = (a[0]+c[0])/2; g = g.difference(ret(-1.8-k, -1, 1.8-k, 3.4)) if vao else g; q = triang(g)[:, ::-1].reshape(-1, 2); s, t = q[:, :1]/L, (q[:, 1:]+2)/(YC+2); p = (a+(b-a)*s)*(1-t)+(c+(d-c)*s)*t
    m.tris('parede', np.c_[p[:, 0], q[:, 1], p[:, 1]].reshape(-1, 3, 3), CAL, (q*[1, -1]).reshape(-1, 3, 2))
def muralha(m):
    n = len(P0); u = lambda y: y/YC; M = lambda i, y: P0[i % n]+(P1[i % n]-P0[i % n])*u(y)
    for i in range(n):
        a, b = M(i, -2.), M(i+1, -2.); c, d = P1[i], P1[(i+1) % n]; L = math.dist(c, d); rampa(m, a, b, c, d, L, i == 19)
        # cunhais de pedra escura, fiada por fiada, dos dois lados de cada ponta e no encontro da cortina
        v = (d-c)/L; o = np.array([-v[1], v[0]])*.03
        for k, lado in ((i, 0), (i+1, 1)):
            if k % n in RECUO and i not in (4, 9, 14, 19): continue
            w = 1.1 if k % n in RECUO else 1.4; q0, q1 = M(k, -1.)+o*.5, M(k, YC)+o*.5; f = v*(w if not lado else -w); Q = [q0, q0+f, q1+f, q1] if not lado else [q0+f, q0, q1, q1+f]; m.quad('pedra', *[(p[0], y, p[1]) for p, y in zip(Q, (-1, -1, YC, YC))], '#54473a', [(0, 0), (w, 0), (w, -5), (0, -5)])
            for j in range(10):
                y0, y1 = -.9+j*(YC+.9)/10, -.9+(j+1)*(YC+.9)/10; w = (1.05 if k % n in RECUO else 1.45)+(.16, -.10, .05, .22, -.16)[(j*2+k*3+lado) % 5]; q0, q1 = M(k, y0)+o, M(k, y1)+o; s = v*(w if not lado else -w); e = v*(-.03 if not lado else .03); t = cor(('#6f5c4b', '#80705d', '#5c4d40', '#756552', '#665546')[(j*3+k+lado) % 5])
                Q = [q0+e, q0+s, q1+s, q1+e] if not lado else [q0+s, q0+e, q1+e, q1+s]; m.quad('pedra', *[(p[0], y, p[1]) for p, y in zip(Q, (y0+.006, y0+.006, y1-.006, y1-.006))], t, [(0, 0), (w, 0), (w, -.4), (0, -.4)])
    corre(m, 'moldura', P1, [(0, YC-.19), (.11, YC-.17), (.19, YC-.08), (.22, YC+.02), (.18, YC+.12), (.09, YC+.19), (0, YC+.20)], CL)
    # parapeito grosso: face de fora, face de dentro, topo e as canhoneiras
    anel = Polygon(P1).difference(Polygon(P2)); cortes = []; PB = box(-14.15, -9, 14.15, 3)
    for i in range(n):
        a, b = P1[i], P1[(i+1) % n]; L = math.dist(a, b); V = [(s*1.-L/2, w) for s, w in NOTA.get(i, ())]; F, _ = face(m, a, b); g = ret(-L/2, YC+.15, L/2, YT); z = [ret(x-w/2, YT-.98, x+w/2, YT+1) for x, w in V]
        if i == 19: k = (a[0]+b[0])/2; z.append(ret(-14.15-k, 0, 14.15-k, 9))      # o bloco da porta toma o meio da cortina
        d = (b-a)/L; f = np.array([-d[1], d[0]]); mid = (a+b)/2
        with F:
            h = g.difference(uni(*z)) if z else g; chao(m, 'parede', h, 0, CAL)
            for q in partes(h.intersection(ret(-99, YT-.05, 99, YT))): bl(m, 'moldura', q.bounds[0], q.bounds[2], YT-.10, YT+.02, -.3, .05, CL, 'xXYyZ')
            for x, w in V:
                for s in (-1, 1): X0 = x+s*w/2; q = [(X0, YT-.98, 0), (X0, YT-.98, -1.5), (X0, YT, -1.5), (X0, YT, 0)]; m.quad('parede', *(q if s < 0 else q[::-1]), CL, [(0, -4.3), (1.5, -4.3), (1.5, -5.3), (0, -5.3)] if s < 0 else [(0, -5.3), (1.5, -5.3), (1.5, -4.3), (0, -4.3)])
                if i in (1, 2, 6, 7, 11, 12, 16, 17): canhao(m, x)
            with m.com(rotY(PI), (0, 0, -1.5)): chao(m, 'parede', espelha(h.intersection(ret(-L/2+1.0, YF, L/2-1.0, YT))), 0, CAL)
        for x, w in V: c0 = mid+d*x; cortes.append(Polygon([tuple(c0+d*(w/2)*p+f*r) for p, r in ((-1, .5), (1, .5), (1, -2.6), (-1, -2.6))]))
    U = uni(*cortes); m.chapa('parede', anel.difference(U).difference(PB), YT, '#e6e2d6', uv=lambda P: np.stack([P[..., 0], -P[..., 1]*0-5.], -1)); m.chapa('parede', anel.intersection(U), YT-.98, '#d9d4c6', uv=lambda P: np.stack([P[..., 0], P[..., 1]*0-5.], -1))
    m.chapa('pedra', Polygon(P2).difference(Polygon(fora(PAT, 7.9, True))).difference(box(-14.1, -12, 14.1, 0)), YF, '#b3a68e'); m.chapa('pedra', Polygon(PAT), .06, '#ab9f8a')
    # a latrina da cortina do sul: caixa caiada sobre três cachorros
    F, L = face(m, P1[9], P1[10])
    with F:
        s = 12.6-L/2; bl(m, 'parede', s-.85, s+.85, YC+.75, YT+.45, -.2, .85, CAL, 'xXZy'); bl(m, 'moldura', s-.95, s+.95, YT+.45, YT+.56, -.3, .95, CL, 'xXYyzZ')
        for x in (-.62, 0, .62): m.perfil('moldura', Polygon([(0, 0), (.2, .02), (.5, .28), (.8, .34), (.8, .50), (0, .50)]), (s+x+.11, YC+.25, 0), Z, Y, (-1, 0, 0), .22, CL); m.perfil('moldura', Polygon([(0, 0), (-.2, .02), (-.5, .28), (-.8, .34), (-.8, .50), (0, .50)]), (s+x-.11, YC+.25, 0), (0, 0, -1), Y, X, .0, CL)
def espelha(g):
    """o mesmo recorte visto por trás"""
    return shapely.transform(g, lambda c: np.c_[-c[:, 0], c[:, 1]])
def quarteis(m):
    """os quartéis em volta do pátio: uma volta inteira de duas águas; o lado da porta fica dentro do bloco mais alto"""
    yb, i = 7.6, .45; E, C, D = fora(PAT, 7.9, True), fora(PAT, 3.95, True), fora(PAT, -.45, True); S = fora(PAT, 8.35, True)
    for k in range(4):
        a, b = PAT[(k+1) % 4], PAT[k]; F, L = face(m, a, b); j = (k+1) % 4
        with F:
            n = round(L/3.05); V = []
            for q in range(n): x = (q-(n-1)/2)*L/n; V += [janela(m, x, 5.0, 6.45, 1.0)]+([janela(m, x, -.1, 2.55, 1.3, 'a', True)] if (q+k) % 2 == 0 else [janela(m, x, 1.15, 2.5, 1.0)])
            if k != 3: chao(m, 'parede', ret(-L/2, -1.5, L/2, yb).difference(uni(*V)), 0, CAL); bl(m, 'moldura', -L/2, L/2, yb-.22, yb+.02, 0, .30, CL, 'yZ')
        F, L = face(m, E[k], E[j])
        with F:
            V = [janela(m, x, 6.15, 6.95, .8, e=.16, fo='#2a211d') for x in np.arange(-L/2+4., L/2-3., 7.3)] if k != 3 else []; chao(m, 'parede', ret(-L/2, YF-.5, L/2, yb).difference(uni(*V)) if V else ret(-L/2, YF-.5, L/2, yb), 0, CAL)
        d = (E[j]-E[k])/math.dist(E[j], E[k]); o = np.array([-d[1], d[0]]); agua(m, Polygon([S[k], S[j], C[j], C[k]]), (S[k][0], yb, S[k][1]), tuple(-o*i), TL)
        if k != 3: agua(m, Polygon([D[k], D[j], C[j], C[k]]), (D[k][0], yb, D[k][1]), tuple(o*i), TL)
        h = yb+4.4*i; m.tubo('telha', [(C[k][0], h+.03, C[k][1]), (C[j][0], h+.03, C[j][1])], .14, cor(TL, .9), 6); m.tubo('telha', [(S[k][0], yb+.03, S[k][1]), (C[k][0], h+.03, C[k][1])], .13, cor(TL, .9), 6)
    corre(m, 'moldura', E, [(0, yb-.3), (.10, yb-.26), (.14, yb-.12), (.32, yb-.05), (.32, yb+.02)], CL)
def porta(m):
    """o bloco da porta: sobrado branco rente à cortina, telhado de quatro águas e a portada de pedra"""
    W, zf, zt, yb = 14.15, -B, -12.0, 8.3; ped = '#96806a'
    with m.com(t=(0, 0, zf)): V = [janela(m, x, 5.55, 7.12, .98, e=.22) for x in (-5.75, 5.75)]; chao(m, 'parede', ret(-W, YC, W, yb).difference(uni(*V)), 0, CAL)
    for s in (-1, 1):
        a, b = ((W, zf), (W, zt)) if s > 0 else ((-W, zt), (-W, zf)); F, L = face(m, a, b)
        with F: V = [janela(m, x, 5.6, 7.1, .72, e=.15, fo='#3b2a22') for x in (-3.4, -1.1, 1.2, 3.5)]; chao(m, 'parede', ret(-L/2, YF-.6, L/2, yb).difference(uni(*V)), 0, CAL)
    with m.com(rotY(PI), (0, 0, zt)):
        V = [janela(m, x, 5.15, 6.75, 1.05) for x in np.arange(-11.4, 11.5, 3.8)]+[janela(m, 0, -.1, 3.5, 2.9, 'c', True, .32, '#241d19', alfa=0.)]+[janela(m, x, -.1, 2.6, 1.3, 'a', True) for x in (-7.6, 7.6)]+[janela(m, x, 1.2, 2.6, 1.05) for x in (-11.4, -3.8, 3.8, 11.4)]; chao(m, 'parede', ret(-W, -1.5, W, yb).difference(uni(*V)), 0, CAL)
    corre(m, 'moldura', np.array([(-W, zf), (W, zf), (W, zt), (-W, zt)]), [(0, yb-.34), (.10, yb-.30), (.14, yb-.14), (.36, yb-.06), (.36, yb+.02)], CL); quatro(m, -W-.5, W+.5, zt-.5, zf+.5, yb, .36)
    # portada: dois pés-direitos de cantaria, arco, verga e cimalha
    z0, z1 = -1.5, .08
    for s in (-1, 1): cantaria(m, *sorted((s*1.22, s*2.15)), -1.2, 3.95, z0, z1, ped, .46, 5+s, .13, .12); bl(m, 'pedra', *sorted((s*1.16, s*2.24)), 2.18, 2.38, z0, z1+.07, cor(ped, 1.12), 'xXyYZ')
    g = Polygon(forma('c', 2.1, -.1, 3.2)).buffer(0); rel(m, 'pedra', ret(-1.22, -.3, 1.22, 3.95).difference(g.union(ret(-1.05, -1, 1.05, 0))), z0, z1-.12, cor(ped, .92)); q = g.buffer(.26).difference(g).intersection(ret(-9, 2.15, 9, 9)).intersection(ret(-1.22, 0, 1.22, 9)); rel(m, 'pedra', q, z1-.14, z1-.02, cor(ped, 1.08)); folha_porta(m, g)
    bl(m, 'pedra', -2.2, 2.2, 3.95, 4.22, z0, z1+.05, cor(ped, 1.05), 'xXyYZ'); bl(m, 'pedra', -2.34, 2.34, 4.22, 4.34, z0, z1+.18, cor(ped, 1.12), 'xXyYZ'); bl(m, 'pedra', -2.46, 2.46, 4.34, 4.52, z0, z1+.30, cor(ped, 1.0), 'xXyYZ'); bl(m, 'pedra', -2.3, 2.3, -.3, .12, z1, z1+.5, cor(ped, .95), 'xXYZ')
def folha_porta(m, g):
    q = triang(g)[:, ::-1].reshape(-1, 2); x0, y0, x1, y1 = g.bounds; m.add('esquadria', np.c_[q, np.full(len(q), -.55)], np.tile([0, 0, 1.], (len(q), 1)), np.c_[(q[:, 0]-x0)/(x1-x0)*2, (y1-q[:, 1])/(y1-y0)*4], np.array([*cor('#6a2b22'), 1.]), np.arange(len(q)))
def mastro(m):
    """a bandeira no baluarte do sul"""
    x, z = L_((23.6, 36.5)); m.tubo('metal', [(x, YF, z), (x, 11.6, z)], .05, '#d8d8d4', 6)
    for y0, y1, c in ((10.2, 10.85, '#f2f1ec'), (10.85, 11.5, '#27408b')): q = [(x+.05, y0, z), (x+1.9, y0-.12, z+.25), (x+1.9, y1-.12, z+.25), (x+.05, y1, z)]; m.quad('tinta', *q, c); m.quad('tinta', *q[::-1], c)
def ergue(m): muralha(m); quarteis(m); porta(m); mastro(m)
