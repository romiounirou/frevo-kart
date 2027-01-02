"""Mundo aberto: o que falta em volta da pista para andar sem barreiras. Chamado por 02_gerar_pistas.py nos bairros de LIVRES.
Grava modelos/livre_<id>.glb (fachadas, pintura e meio-fio das outras ruas, pontes) e dados/livre_<id>.json (onde bate, onde é água, pontos do passeio).
A corrida não carrega nada disto: ela continua só com pista_<id>.glb, em que as paredes trocadas ficam nos nós `plano_`."""
import base64, io, json, math, os, random
import numpy as np, shapely, shapely.ops
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon, box
from malha import *; from marcos import *
LIVRES = ('treze_maio', 'recife_antigo')
VIZINHO = {'treze_maio': ('recife_antigo', 'Recife Antigo'), 'recife_antigo': ('treze_maio', 'Parque 13 de Maio')}
RES = .25; SAI = .5                       # metros por ponto: no cálculo e no arquivo
FORA = 6.                                 # o mundo termina esta distância antes do fim do cenário detalhado
RAIO = dict(poste=.2, poste_colonial=.2, poste_ponte=.2, arvore=.35, mangueira=.5, coqueiro=.28, imperial=.35, castanhola=.35, ficus=.5, flamboyant=.35, baoba=1.6, banca=1.3, coco=.8, queijo=.8, milho=.8, sorvete=.8, orelhao=.5, vaso=.45, lixeira=.3, moto_0=.6, moto_1=.6, banco=.6)
ALFA = {'colonial': .85, 'ecletico': .75, 'centro': .25, 'torre': .45}

class Livre:
    def __init__(s, G):
        s.G = G; s.E = []; s.TO = []; s.gb = None; s.nd = 0
    def _prepara(s):
        G = s.G; s.gb = G['gb']; s.T = STRtree(s.gb)
        s.ru = [g for r, g in zip(G['rs'], G['gs']) if r['subtype'] == 'road' and r['class'] in G['LR']]; s.TR = STRtree(s.ru)
    def ve(s, a, b, p):
        """a parede é vista por quem anda na rua? -> distância até a rua mais próxima, ou None"""
        l = math.hypot(*(b - a)); mi = (a + b) / 2; n = np.array([-(b - a)[1], (b - a)[0]]) / l
        if l < 1.3: return None
        rua = s.ru[s.TR.nearest(Point(mi))]; ds = float(shapely.distance(rua, Point(mi)))
        if ds > 32: return None
        outro = lambda v: all(s.gb[i].intersects(p) and shapely.area(shapely.intersection(s.gb[i], p)) > .5 * shapely.area(p) for i in s.T.query(v, 'intersects'))
        z = np.asarray(rua.interpolate(rua.project(Point(mi))).coords[0][:2]); livre = False
        if (z - mi) @ n > .15 * max(ds, .1) and outro(LineString([mi + n * .5, z])): livre = True      # a rua mais próxima enxerga a parede
        elif ds < 14: livre = sum(outro(LineString([q + n * .5, q + n * 6.5])) for q in (a + (b - a) * f for f in (.25, .5, .75))) > 1
        return ds if livre else None
    def paredes(s, m, no, p, pares, yb, y, H, nf, est, cp, cd, por, id_):
        """desenha a parede simples de sempre; a que dá para a rua vai para um nó à parte e ganha uma irmã detalhada"""
        if s.gb is None: s._prepara()
        for a, b in pares:
            l = math.hypot(*(b - a)); ds = s.ve(a, b, p); m.no = no if ds is None else no.replace('predio', 'plano')
            m.quad('fachada', (a[0], yb, a[1]), (b[0], yb, b[1]), (b[0], y + H, b[1]), (a[0], y + H, a[1]), (*cor(cp), ALFA[est]), [(0, 0), (l, 0), (l, -(y + H - yb)), (0, -(y + H - yb))])
            if ds is not None: s.E.append((a, b, y, H, nf, est, cp, cd, por, yb, ds, f'{id_}{len(s.E)}'))
        m.no = no
    # ------------------------------------------------------------------
    def grava(s):
        G = s.G; k, m0, BASE, reg, corr, agua, terra = [G[q] for q in ('k', 'm', 'BASE', 'reg', 'corr', 'agua', 'terra')]; m = Malha(); inst = []; rg = random.Random(77); s.m = m; s.inst = inst
        import time; t0 = time.time(); rel = lambda q: print('   ', q, round(time.time() - t0), 's', flush=True)
        for q in (G['RU'], corr, terra, agua, G['ruas'], G['GR']): shapely.prepare(q)
        if s.gb is None: s._prepara()
        for a, b, y, H, nf, est, cp, cd, por, yb, ds, sem in s.E:
            c = (a + b) / 2; m.no = f'fach_{int(c[0] // 90)}_{int(c[1] // 90)}'; y = BASE + .14
            l = math.hypot(*(b - a)); m.no = m.no.replace('fach', 'lisa'); m.quad('fachada', (a[0], yb, a[1]), (b[0], yb, b[1]), (b[0], y + H, b[1]), (a[0], y + H, a[1]), (*cor(cp), ALFA[est]), [(0, 0), (l, 0), (l, -(y + H - yb)), (0, -(y + H - yb))]); m.no = m.no.replace('lisa', 'fach')      # a versão de longe
            with na_aresta(m, a, b, y): fachada(m, math.hypot(*(b - a)), H, nf, est, cp, cd, por, random.Random(sem), yb - y, det=ds < 8.5)
        rel('fachadas'); s._ruas(); rel('ruas'); s._pontes(); s._enfeita(); rel('enfeites')
        nt = m.grava(f"{G['DEST']}/modelos/livre_{k}.glb"); s._mapa(); rel('mapa')
        print(k, 'mundo aberto:', len(s.E), 'fachadas', nt, 'triângulos', round(os.path.getsize(f"{G['DEST']}/modelos/livre_{k}.glb") / 1e6, 1), 'MB', len(inst), 'instâncias', flush=True)
    def _cel(s, pre, c): s.m.no = f'{pre}_{int(c[0] // 120)}_{int(c[1] // 120)}'
    def _ruas(s):
        """meio-fio, eixo pintado e faixas de pedestre das ruas em que a corrida não passa"""
        G = s.G; m = s.m; Y = G['BASE']; RU, corr, reg, terra, LR, rotas = [G[q] for q in ('RU', 'corr', 'reg', 'terra', 'LR', 'rotas')]; s.vias = []
        bd = RU.boundary.difference(corr.buffer(.35)).difference(reg.boundary.buffer(1.)).difference(G['agua'].buffer(1.2)).simplify(.12)
        for ln in partes_l(bd):
            c = np.asarray(ln.coords)[:, :2]
            for a, b in zip(c, c[1:]):
                l = math.hypot(*(b - a))
                if l < .15: continue
                e = (b - a) / l; q = np.array([-e[1], e[0]]); mi = (a + b) / 2
                if RU.contains(Point(mi + q * .3)): q = -q; a, b = b, a
                self_ = s._cel('meiofio', mi); a_, b_ = a + q * .24, b + q * .24
                P = lambda v, h: (v[0], Y + h, v[1]); topo = [P(a, .125), P(b, .125), P(b_, .125), P(a_, .125)]; lado = [P(a, -.02), P(b, -.02), P(b, .125), P(a, .125)]
                for quad, alvo in ((topo, np.array([0, 1., 0])), (lado, np.array([-q[0], 0, -q[1]]))):
                    n_ = np.cross(np.subtract(quad[1], quad[0]), np.subtract(quad[3], quad[0])); m.quad('concreto', *(quad if n_ @ alvo > 0 else [quad[1], quad[0], quad[3], quad[2]]), '#bdb7ab')
        viz = []
        for r, g in zip(G['rs'], G['gs']):
            if r['subtype'] != 'road' or r['class'] not in LR or g.geom_type != 'LineString' or not g.intersects(reg): continue
            viz.append((r, g.intersection(reg), LR[r['class']]))
        T = STRtree([g for _, g, _ in viz]); cont = 0
        for i, (r, g, w) in enumerate(viz):
            if r['class'] in ('service', 'unknown', 'pedestrian', 'living_street'):
                s.vias.append((r, g, w)); continue
            s.vias.append((r, g, w)); f = g.difference(corr.buffer(1.5))
            cruz = [viz[j] for j in T.query(g.buffer(1), 'intersects') if j != i and viz[j][0]['class'] not in ('service', 'unknown')]
            nome = G['nome'](r)
            for ln in partes_l(f):
                if ln.length < 14: continue
                pts = []      # onde outra rua chega: ali a pintura para e, nas ruas maiores, entra a faixa de pedestre
                for r2, g2, w2 in cruz:
                    for e in (g2.coords if g2.geom_type == 'LineString' else [g2.representative_point().coords[0]] if not g2.is_empty else []):
                        q = Point(e)
                        if ln.distance(q) < .6 and G['nome'](r2) != nome: pts.append((ln.project(q), w2))
                    if g.crosses(g2):
                        x = g.intersection(g2)
                        for q in getattr(x, 'geoms', [x]):
                            if q.geom_type == 'Point': pts.append((ln.project(q), w2))
                    for e in (ln.coords[0], ln.coords[-1]):
                        if g2.distance(Point(e)) < .6 and G['nome'](r2) != nome: pts.append((ln.project(Point(e)), w2))
                limpo = lambda t: all(abs(t - a) > b / 2 + 2.6 for a, b in pts)
                d = lambda t: (np.asarray(ln.interpolate(min(t + .5, ln.length)).coords[0][:2]) - np.asarray(ln.interpolate(max(t - .5, 0)).coords[0][:2]))
                def risca(t, comp, larg, lat, col):
                    c = np.asarray(ln.interpolate(t).coords[0][:2]); u = d(t); u = u / max(1e-6, math.hypot(*u)); v = np.array([-u[1], u[0]]); c = c + v * lat; s._cel('pintura', c)
                    if corr.contains(Point(c)) or not RU.contains(Point(c)): return
                    q = [c - u * comp / 2 - v * larg / 2, c + u * comp / 2 - v * larg / 2, c + u * comp / 2 + v * larg / 2, c - u * comp / 2 + v * larg / 2]; q = [(x, Y + .022, z) for x, z in q]
                    if np.cross(np.subtract(q[1], q[0]), np.subtract(q[3], q[0]))[1] < 0: q = q[::-1]
                    m.quad('tinta', *q, col)
                um = rotas.mao_unica(r); faixas = [0.] if w < 13 else [-w / 6, w / 6]
                for t in np.arange(3, ln.length - 2, 6.):
                    if limpo(t):
                        for la in faixas: risca(t, 2.6, .12, la, '#e9e6dc' if um else '#e3b23a')
                feitas = []
                for a, b in pts:
                    if w < 8.5: break
                    for sg in (-1, 1):
                        t = a + sg * (b / 2 + 2.4)
                        if 2 < t < ln.length - 2 and not any(abs(t - x) < 5 for x in feitas) and all(abs(t - a2) > b2 / 2 + .6 for a2, b2 in pts):
                            feitas.append(t); cont += 1
                            for la in np.arange(-w / 2 + .7, w / 2 - .4, .95): risca(t, 3., .48, la, '#efece3')

        print('  faixas de pedestre', cont, flush=True)
    def _pontes(s):
        """as pontes vizinhas, agora no nível da rua, com guarda-corpo"""
        G = s.G; m = s.m; Y = G['BASE']; reg, agua, terra, corr = [G[q] for q in ('reg', 'agua', 'terra', 'corr')]
        bw = shapely.union_all([g.buffer(w, cap_style='flat') for g, w, _ in G['decks']] or [Polygon()]).intersection(agua.buffer(3)).difference(corr.buffer(.05)); s.deck = bw; m.no = 'pontes_livre'
        for p in partes(bw):
            if p.area < 60: continue
            m.extrude('concreto', p.simplify(.3), Y - 1.2, Y + .012, '#d6cfc0', mt='asfalto_rua', fundo=True); bd = p.boundary.difference(terra.buffer(1.)).difference(corr.buffer(1.))
            for l in partes_l(bd):
                if l.length < 8: continue
                c = np.asarray(l.simplify(.5).segmentize(6).coords)[:, :2]
                for a, b in zip(c, c[1:]):
                    an = math.atan2(-(b - a)[1], (b - a)[0]); mi = (a + b) / 2; ln = math.hypot(*(b - a)); m.caixa('concreto', (mi[0], Y + 1., mi[1]), (ln, .16, .3), '#e4dccb', an); m.caixa('concreto', (a[0], Y + .5, a[1]), (.4, 1.1, .4), '#e4dccb', an); m.caixa('concreto', (mi[0], Y + .08, mi[1]), (ln, .2, .34), '#e4dccb', an)
                    for t in np.arange(.5, ln, .9): q = a + (b - a) * t / ln; m.caixa('concreto', (q[0], Y + .52, q[1]), (.14, .84, .14), '#e4dccb', an, faces='xXzZ')
                for t in np.arange(12, l.length - 6, 26): q = l.interpolate(t); m.caixa('pedra', (q.x, -1, q.y), (2.4, 4.0, 2.4), '#bfb8a6')
    def _enfeita(s):
        """postes, árvores de calçada, bancos e carros parados nas outras ruas"""
        G = s.G; Y = G['BASE']; rg = random.Random(5); livre, terra, ruas, corr, agua, GR = [G[q] for q in ('livre', 'terra', 'ruas', 'corr', 'agua', 'GR')]; antes = np.array([[q[1], q[2]] for q in G['inst']]); T = cKDTree(antes); novos = []
        pode = lambda p, r: livre(p, r) and T.query(p)[0] > r + 1.2 and all(math.hypot(p[0] - a, p[1] - b) > r + c for a, b, c in novos[-400:]) and terra.contains(Point(p)) and agua.distance(Point(p)) > 1. and corr.distance(Point(p)) > 1.2
        bota = lambda t, p, r, an, y=.1, e=1.: (novos.append((p[0], p[1], r)), s.inst.append([t, float(p[0]), float(p[1]), Y + y, e, an]))
        trans = [LineString([(q[0], q[2]) for q in v['p']]) for v in G['vida']['transito'] if len(v['p']) > 1]; trans = shapely.union_all(trans) if trans else Polygon()
        for r, g, w in s.vias:
            if r['class'] in ('service', 'unknown') or G['rotas'].eh_ponte(r): continue
            for ln in partes_l(g.difference(corr.buffer(3))):
                if ln.length < 16: continue
                at = lambda t: (np.asarray(ln.interpolate(t).coords[0][:2]), (lambda u: u / max(1e-6, math.hypot(*u)))(np.asarray(ln.interpolate(min(t + 1, ln.length)).coords[0][:2]) - np.asarray(ln.interpolate(max(t - 1, 0)).coords[0][:2])))
                sg = 1
                for t in np.arange(8, ln.length - 4, 27.):
                    c, u = at(t); v = np.array([-u[1], u[0]]) * sg; p = c + v * (w / 2 + .5); sg = -sg
                    if not ruas.contains(Point(p)) and pode(p, .3): bota('poste_colonial' if k_ant(G) else 'poste', p, .5, math.atan2(v[1], -v[0]))
                for t in np.arange(5, ln.length - 5, 7.):
                    for q in (1, -1):
                        if rg.random() > .42: continue
                        tt = t + rg.uniform(-1.5, 1.5); c, u = at(tt); v = np.array([-u[1], u[0]]) * q; x = rg.random()
                        if x < .5:
                            p = c + v * (w / 2 + rg.uniform(.9, 1.3))
                            if not ruas.contains(Point(p)) and pode(p, 1.0): bota(rg.choice(['arvore', 'arvore', 'mangueira', 'coqueiro']) if not k_ant(G) else 'arvore', p, 3., rg.uniform(0, 6.28), .1, rg.uniform(.7, .98))
                        elif x < .62:
                            p = c + v * (w / 2 + 1.0)
                            if not ruas.contains(Point(p)) and pode(p, .8): bota(rg.choice(['lixeira', 'banco', 'vaso', 'orelhao', 'banca', 'coco', 'queijo']), p, 1., math.atan2(-v[0], -v[1]))
                        elif w >= 6.5 and r['class'] in ('residential', 'unclassified', 'tertiary') and trans.distance(Point(c)) > w:
                            p = c + v * (w / 2 - 1.02)
                            if pode(p, 1.3) and ruas.contains(Point(p)): bota(f'carro_{rg.randint(0, 5)}', p, 3.2, math.atan2(-u[0], -u[1]) + (math.pi if q > 0 else 0), .02)
    # ------------------------------------------------------------------
    def _mapa(s):
        G = s.G; k, BASE, reg, corr, agua, terra = [G[q] for q in ('k', 'BASE', 'reg', 'corr', 'agua', 'terra')]; x0, z0, x1, z1 = reg.bounds; x0 = math.floor(x0) - 4; z0 = math.floor(z0) - 4; W = int((x1 + 4 - x0) / RES) // 4 * 4 + 4; A = int((z1 + 4 - z0) / RES) // 4 * 4 + 4
        im = Image.new('L', (W, A), 0); dr = ImageDraw.Draw(im); ia = Image.new('L', (W, A), 0); da = ImageDraw.Draw(ia); ip = Image.new('L', (W, A), 0); dp = ImageDraw.Draw(ip); f = lambda c: [((x - x0) / RES, (z - z0) / RES) for x, z in np.asarray(c)[:, :2]]
        lo, hi = BASE + .36, BASE + 1.9
        for M in (G['m'], s.m):
            for (no, mat), b in M.b.items():
                if no.split('_')[0] in ('barreira', 'portico', 'fios', 'plano', 'lisa', 'placa', 'longe', 'pontes', 'cais') and no != 'pontes_livre': continue
                P = np.concatenate(b[0]); I = np.concatenate(b[4]).reshape(-1, 3); t = P[I]; ok = (t[:, :, 1].max(1) > lo) & (t[:, :, 1].min(1) < hi); t = t[ok]
                if no.split('_')[0] != 'gradeado':      # o que tampa a câmera
                    for q in ((t[(t[:, :, 1].max(1) > BASE + 1.8)][:, :, [0, 2]] - [x0, z0]) / RES): da.polygon([tuple(v) for v in q], fill=16, outline=16)
                for q in ((t[:, :, [0, 2]] - [x0, z0]) / RES): (dp if no == 'pontes_livre' else dr).polygon([tuple(v) for v in q], fill=255, outline=255)
        def pinta(d, geo, v):
            for p in partes(geo):
                d.polygon(f(p.exterior.coords), fill=v)
        for p in G['gb'][G['STRtree'](G['gb']).query(reg, 'intersects')]:
            q = p if not corr.intersects(p) else p.difference(corr.buffer(.1)); pinta(dr, q, 255); pinta(da, q, 16)
        im2 = Image.new('L', (W, A), 0); dr2 = ImageDraw.Draw(im2); s.tira = []; RB = shapely.boundary(G['RU'])
        for q in G['inst'] + s.inst:
            t, x, z = q[0], q[1], q[2]
            if t.startswith('carro') or t.startswith('onibus'):
                meio = G['RU'].contains(Point(x, z)) and RB.distance(Point(x, z)) > 1.75      # parado no meio da rua, para fechar uma esquina da corrida: na cidade inteira ele sai
                if meio: s.tira.append([round(float(x), 2), round(float(z), 2)])
                l, w = (2.15, .88) if t.startswith('carro') else (5.6, 1.25); u = np.array([-math.sin(q[5]), -math.cos(q[5])]); v = np.array([-u[1], u[0]]); c = np.array([x, z]); (dr2 if meio else dr).polygon(f([c + u * l + v * w, c + u * l - v * w, c - u * l - v * w, c - u * l + v * w]), fill=255)
            elif t in RAIO: r = RAIO[t] * (q[4] if t in ('mangueira', 'baoba', 'ficus') else 1); dr.ellipse([(x - r - x0) / RES, (z - r - z0) / RES, (x + r - x0) / RES, (z + r - z0) / RES], fill=255)
        solto = np.asarray(im) > 0; B = solto | (np.asarray(im2) > 0) | (np.asarray(ip) > 0)      # solto: sem as pontes e sem o fecho da borda, para o bairro entrar na cidade inteira
        dent = Image.new('L', (W, A), 0); pinta(ImageDraw.Draw(dent), reg.buffer(-FORA), 1); dent = np.asarray(dent) > 0; B = B | ~dent
        # chão: 0 rua, 1 calçada, 2 grama, 3 praça de cimento, 5 água
        ti = Image.new('L', (W, A), 5); dt = ImageDraw.Draw(ti)
        def camada(geo, v):
            g = Image.new('L', (W, A), 0); d = ImageDraw.Draw(g)
            for p in partes(geo):
                d.polygon(f(p.exterior.coords), fill=1)
                for r in p.interiors: d.polygon(f(r.coords), fill=0)
            ti.paste(v, mask=g.point(lambda q: q * 255))
        camada(terra, 3); camada(G['GR'], 2); camada(G['CA'], 1); camada(G['RU'], 0);
        if not G['ALA'].is_empty: camada(G['ALA'], 1)
        antes = ti.copy(); camada(s.deck, 0); C, NR, hw, n = [G[q] for q in ('C', 'NR', 'hw', 'n')]
        pista_ = shapely.union_all([Polygon([C[i] - NR[i] * hw[i], C[i] + NR[i] * hw[i], C[(i + 1) % n] + NR[(i + 1) % n] * hw[(i + 1) % n], C[(i + 1) % n] - NR[(i + 1) % n] * hw[(i + 1) % n]]).buffer(.02) for i in range(n)]); camada(corr, 1); camada(pista_, 0); ti, antes = antes, ti; camada(corr, 1); camada(pista_, 0); ti, antes = np.asarray(antes), np.asarray(ti)
        d = np.where(B, -nd.distance_transform_edt(B), nd.distance_transform_edt(~B)) * RES; p = int(SAI / RES)
        alc = nd.label(d > 1.05)[0]; ini = C[4]; r_ = alc[int((ini[1] - z0) / RES), int((ini[0] - x0) / RES)]; anda = (alc == r_) & (ti != 5); print('  dá para andar em', round(anda.sum() * RES * RES / 1e4, 1), 'hectares de', round(dent.sum() * RES * RES / 1e4, 1), flush=True)
        mini = lambda M, f=np.mean: f(M[:A // p * p, :W // p * p].reshape(A // p, p, W // p, p), axis=(1, 3))
        D = np.clip(mini(d) * 10 + 128, 0, 255).astype('u1'); TI = ti[p // 2::p, p // 2::p][:D.shape[0], :D.shape[1]]; TA = mini(np.asarray(ia), np.max).astype('u1'); bio = io.BytesIO(); Image.merge('RGB', [Image.fromarray(q) for q in (D, TI | TA, (mini(anda, np.max) * 255).astype('u1'))]).save(bio, 'PNG', optimize=True)
        if os.environ.get('VER'): Image.merge('RGB', [Image.fromarray(q) for q in ((TI * 40).astype('u1'), D, (mini(anda, np.max) * 255).astype('u1'))]).save(f"{os.environ['VER']}/livre_{k}.png")
        s._enxerto(k, reg, BASE, x0, z0, solto, antes, TA, mini, p)
        # pontos do passeio: sombrinhas escondidas bem espalhadas, fileiras de moedas no meio das ruas, entregas e a passagem para o bairro vizinho
        rg = random.Random(9); zz, xx = np.nonzero(anda & (d > 1.7)); es = np.random.default_rng(4).choice(len(xx), 6000, replace=False); P = np.c_[xx[es] * RES + x0, zz[es] * RES + z0]; tp = ti[zz[es], xx[es]]
        def espalha(Q, n_, ini_):
            S = [np.asarray(ini_)]; dm = np.hypot(*(Q - S[0]).T)
            for _ in range(n_): i = int(dm.argmax()); S.append(Q[i]); dm = np.minimum(dm, np.hypot(*(Q - Q[i]).T))
            return S[1:]
        fora_rua = P[tp != 0]; somb = espalha(fora_rua, 20, ini); moe = []
        for r, g, w in s.vias:
            for ln in partes_l(g):
                for t in np.arange(20, ln.length - 16, 62.):
                    L = [np.asarray(ln.interpolate(t + i * 2.6).coords[0][:2]) for i in range(5)]
                    if all(0 <= int((q[1] - z0) / RES) < A and 0 <= int((q[0] - x0) / RES) < W and anda[int((q[1] - z0) / RES), int((q[0] - x0) / RES)] and d[int((q[1] - z0) / RES), int((q[0] - x0) / RES)] > 1.3 for q in L): moe += L
        rua = P[tp == 0]; ent = espalha(rua, 12, ini); viz = VIZINHO[k]; O2 = G['rotas'].PISTAS[viz[0]]['origem']; alvo = G['loc'](*O2); passa = rua[int(np.hypot(*(rua - alvo).T).argmin())]
        ar = lambda L: [[round(float(v), 2) for v in q] for q in L]; nomes = []
        for r, g, w in s.vias:
            nn = G['nome'](r)
            if nn and r['class'] not in ('service',): nomes.append([nn, [[round(float(v), 1) for v in q] for q in np.asarray(g.simplify(1.5).coords)[:, :2]]]) if g.geom_type == 'LineString' else None
        J = dict(id=k, x0=x0, z0=z0, res=SAI, larg=D.shape[1], alt=D.shape[0], base=round(BASE + .02, 3), mapa=base64.b64encode(bio.getvalue()).decode(), inst=[[q[0]] + [round(float(v), 2) for v in q[1:]] for q in s.inst], sombrinhas=ar(somb), moedas=ar(moe), entregas=ar(ent), passagem=ar([passa])[0], vizinho=viz[0], vizinho_nome=viz[1], ruas=nomes)
        json.dump(J, open(f"{G['DEST']}/dados/livre_{k}.json", 'w'), ensure_ascii=False, separators=(',', ':')); print('  mapa', D.shape, len(bio.getvalue()) // 1024, 'KB', len(moe), 'moedas', flush=True)

    def _enxerto(s, k, reg, BASE, x0, z0, solto, ti, TA, mini, p):
        """o mesmo bairro visto pela cidade inteira (scripts/enxerto.gd): onde ele começa e acaba, onde bate e que chão é; 15 é o lado de fora, que fica por conta da cidade"""
        A, W = solto.shape; dent = Image.new('L', (W, A), 0); ImageDraw.Draw(dent).polygon([((x - x0) / RES, (z - z0) / RES) for x, z in reg.exterior.coords], fill=1); ti = np.where(np.asarray(dent) > 0, ti, 15)
        d = np.where(solto, -nd.distance_transform_edt(solto), nd.distance_transform_edt(~solto)) * RES; D = np.clip(mini(d) * 10 + 128, 0, 255).astype('u1'); TI = ti[p // 2::p, p // 2::p][:D.shape[0], :D.shape[1]].astype('u1'); bio = io.BytesIO()
        Image.merge('RGB', [Image.fromarray(q) for q in (D, TI | TA, np.zeros_like(D))]).save(bio, 'PNG', optimize=True); O = s.G['rotas'].PISTAS[k]['origem']
        J = dict(id=k, origem=[round((O[0] + 34.92) * 111320 * math.cos(math.radians(-8.05)), 2), round(-(O[1] + 8.05) * 110574, 2)], x0=x0, z0=z0, res=SAI, larg=D.shape[1], alt=D.shape[0], base=round(BASE, 3), reg=[[round(float(v), 2) for v in q] for q in reg.exterior.coords[:-1]], tira=s.tira, mapa=base64.b64encode(bio.getvalue()).decode())
        json.dump(J, open(f"{s.G['DEST']}/dados/enxerto_{k}.json", 'w'), separators=(',', ':')); print('  enxerto', D.shape, len(bio.getvalue()) // 1024, 'KB', len(s.tira), 'carros fora', flush=True)

def k_ant(G): return G['k'] == 'recife_antigo'
def partes_l(g):
    if g.is_empty: return []
    if g.geom_type == 'LineString': return [g]
    g = shapely.ops.linemerge([q for q in getattr(g, 'geoms', []) if q.geom_type == 'LineString']) if any(q.geom_type == 'LineString' for q in getattr(g, 'geoms', [])) else None
    return [] if g is None else [g] if g.geom_type == 'LineString' else [q for q in g.geoms if q.geom_type == 'LineString']
