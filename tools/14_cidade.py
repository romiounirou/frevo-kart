"""Empacota o Recife e Olinda inteiros em dados/cidade.bin, para o modo Corra na sua rua montar qualquer rua dentro do jogo, sem internet.
Entra: RAW=pasta com os .parquet de tools/01_baixar_mapa.py --cidade e os rasters de tools/14_cidade_fontes.py.
Uso: RAW=... python3 tools/14_cidade.py [ruas|quadras|tudo]      (ruas: meio minuto; quadras: uns dois minutos)

O arquivo: 'FKCD', tamanho do índice, índice em JSON e as seções, cada uma comprimida em Brotli (o motor sabe abrir, só não sabe gravar).
Coordenadas em metros, x para leste e z para o sul, com origem em O."""
import sys, os, json, math, struct, time, collections, unicodedata, multiprocessing as mp
import numpy as np, shapely, pyarrow.parquet as pq
from shapely.geometry import box, Polygon
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from acentos import acentua
RAW = os.environ.get('RAW', 'raw'); DEST = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T0 = time.time()
O = (-34.92, -8.05); KX = 111320 * math.cos(math.radians(O[1])); KY = 110574.
TAM = 512                                 # lado de cada quadra do arquivo, em metros
def diz(*a): print(f'{time.time() - T0:5.0f} s ', *a, flush=True)
def para_local(g): return shapely.transform(g, lambda c: np.c_[(c[:, 0] - O[0]) * KX, -(c[:, 1] - O[1]) * KY])
def le(tipo, cols):
    t = pq.read_table(f'{RAW}/{tipo}.parquet', columns=cols + ['geometry']); g = para_local(shapely.from_wkb(t['geometry'].to_numpy(zero_copy_only=False))); return [t[c].to_pylist() for c in cols], g
def nome(n): return (n or {}).get('primary') or ''
def limpa(t):
    """o mesmo que Cidade.limpa(): sem acento, sem maiúscula e sem sinal"""
    t = ''.join(c for c in unicodedata.normalize('NFD', t.lower()) if not unicodedata.combining(c)); return ' '.join(''.join(c if c.isascii() and c.isalnum() else ' ' for c in t).split())
def partes(g):
    if g is None or g.is_empty: return []
    if g.geom_type == 'Polygon': return [g]
    return [p for q in getattr(g, 'geoms', []) for p in partes(q)]

# ---------------------------------------------------------------- limites e bairros
def limites():
    (st, nm), g = le('division_area', ['subtype', 'names']); g = shapely.make_valid(g); nm = [nome(q) for q in nm]
    cid = [(n, p) for s, n, p in zip(st, nm, g) if s == 'locality' and n in ('Recife', 'Olinda')]; area = shapely.union_all([p for _, p in cid])
    b = [(n, p) for s, n, p in zip(st, nm, g) if s in ('macrohood', 'neighborhood') and p.intersects(area) and not n.startswith(('Praça', 'Pátio', 'Largo', 'Rua', 'Terminal', 'Centro Comunitário', 'Camelódromo', 'Pátio'))]
    return cid, area, b

# ---------------------------------------------------------------- ruas
CLASSES = ['trunk', 'primary', 'secondary', 'tertiary', 'residential', 'living_street', 'pedestrian', 'unclassified', 'unknown', 'service', 'footway', 'steps', 'path', 'track', 'cycleway', 'promenade']      # 'promenade' não vem do mapa: ver passeios()
CORRE = 9                                 # até aqui a rua serve de pista; daqui em diante só aparece no cenário e no mapa
LARGA = [14, 12, 11, 9, 7, 6.5, 7, 7, 5]      # a largura de cada classe de rua no jogo (Obra.LR)
def passeios(E):
    """O mapa traz como rua de pedestre o calçadão da orla e os passeios no canteiro das avenidas. Colados numa rua, eles são a calçada dela, e não outra rua: viram 'promenade', que se desenha como calçada larga e em que não se corre."""
    PED = CLASSES.index('pedestrian'); ru = [(shapely.LineString(e[2]), LARGA[e[3]] / 2) for e in E if e[3] < CORRE and e[3] != PED]; tr = shapely.STRtree([g for g, _ in ru]); n = 0; m = 0.
    for e in E:
        if e[3] != PED or not (e[4] == '' or e[4].startswith(('Calçadão', 'Parque'))): continue
        g = shapely.LineString(e[2]); k = max(1, math.ceil(g.length / 4)); cola = 0
        for p in g.interpolate((np.arange(k) + .5) / k, normalized=True): cola += any(ru[j][0].distance(p) - ru[j][1] < 5.4 for j in tr.query(p.buffer(13)))
        if e[4].startswith('Calçadão') or (g.length > 20 and cola > .5 * k): e[3] = CLASSES.index('promenade'); n += 1; m += g.length
    diz('passeios colados numa rua:', n, 'com', round(m), 'm')
ACESSOS = [(-8.06592, -34.96382)]         # lugar famoso no fim de um caminho particular: o Castelo da Várzea
def acessos(E, X):
    """Há lugar famoso longe de qualquer rua, no fim de um caminho de serviço, em que o jogo não corre. O caminho mais curto que liga as ruas a ele vira rua também; fica fora da procura de ruas."""
    import heapq
    SERV = CLASSES.index('service'); viz = collections.defaultdict(list); rua = collections.defaultdict(list); R = set()
    for j, e in enumerate(E):
        if e[3] <= SERV: k = float(np.hypot(*np.diff(e[2], axis=0).T).sum()); viz[e[0]].append((e[1], j, k)); viz[e[1]].append((e[0], j, k))
        if e[3] < CORRE: rua[e[0]].append(e[1]); rua[e[1]].append(e[0])
    liga = set(); falta = set(rua)      # a maior rede de ruas ligadas entre si: há pedaços soltos no mapa
    while falta:
        ilha = {falta.pop()}; f = list(ilha)
        while f:
            for w in rua[f.pop()]:
                if w in falta: falta.discard(w); ilha.add(w); f.append(w)
        liga = max(liga, ilha, key=len)
    for lat, lon in ACESSOS:
        p = np.array([(lon - O[0]) * KX, -(lat - O[1]) * KY]); ini = min(viz, key=lambda q: np.hypot(*(np.asarray(X[q]) - p))); d = {ini: 0.}; veio = {}; f = [(0., ini)]
        while f:
            a, v = heapq.heappop(f)
            if a > d[v]: continue
            if v in liga: break
            for w, j, k in viz[v]:
                if a + k < d.get(w, 1e18): d[w] = a + k; veio[w] = (v, j); heapq.heappush(f, (a + k, w))
        else: raise SystemExit('lugar famoso sem caminho até as ruas')
        L = d[v]
        while v != ini:
            v, j = veio[v]
            if E[j][3] == SERV: E[j][3] = CLASSES.index('unclassified'); E[j].append('acesso'); R.add(E[j][4])
        diz('caminho até o lugar famoso:', round(L), 'm,', sorted(R), 'a', round(float(np.hypot(*(np.asarray(X[ini]) - p)))), 'm dele')
def ruas(cid, area, bairros):
    cols = ['names', 'class', 'subtype', 'road_flags', 'connectors', 'access_restrictions', 'level_rules']; (nm, cl, st, fl, cn, ar, lr), g = le('segment', cols)
    perto = shapely.intersects(g, area.buffer(250)); shapely.prepare(area)
    no = {}; X = []; E = []; Z = []      # Z: que pedaços de cada trecho passam por cima ou por baixo do chão
    def vertice(cid_, p):
        if cid_ not in no: no[cid_] = len(X); X.append(p)
        return no[cid_]
    for i in np.nonzero(perto)[0]:
        if st[i] != 'road' or cl[i] not in CLASSES: continue
        v = set(); [v.update(q['values']) for q in (fl[i] or [])]
        if v & {'is_tunnel', 'is_indoor', 'is_under_construction', 'is_abandoned'}: continue
        m = 0
        for q in ar[i] or []:
            h = (q.get('when') or {}).get('heading')
            if q.get('access_type') == 'denied' and h == 'backward': m |= 1
            if q.get('access_type') == 'denied' and h == 'forward': m |= 2
        c = shapely.get_coordinates(g[i]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; L = s[-1]
        if L < .5: continue
        ks = sorted({(min(1., max(0., q['at'])), q['connector_id']) for q in cn[i] or []}); ks = ks or [(0., f'a{i}'), (1., f'b{i}')]
        if ks[0][0] > 1e-6: ks.insert(0, (0., f'a{i}'))
        if ks[-1][0] < 1 - 1e-6: ks.append((1., f'b{i}'))
        for (a, ia), (b, ib) in zip(ks, ks[1:]):
            sa, sb = a * L, b * L
            if sb - sa < .2: continue
            k = (s > sa + .05) & (s < sb - .05); P = np.r_[[[np.interp(sa, s, c[:, 0]), np.interp(sa, s, c[:, 1])]], c[k], [[np.interp(sb, s, c[:, 0]), np.interp(sb, s, c[:, 1])]]]
            E.append([vertice(ia, P[0]), vertice(ib, P[-1]), P, CLASSES.index(cl[i]), nome(nm[i]), m | (4 if 'is_bridge' in v else 0)]); Z.append(niveis(lr[i], fl[i], a, b))
    diz('trechos', len(E), 'nós', len(X))
    # junta trechos seguidos da mesma rua quando o nó no meio não é esquina
    viz = collections.defaultdict(list)
    for j, e in enumerate(E): viz[e[0]].append(j); viz[e[1]].append(j)
    vivo = [True] * len(E); n_ = 0
    for v in list(viz):
        l = [j for j in viz[v] if vivo[j]]
        if len(l) != 2 or l[0] == l[1]: continue
        a, b = E[l[0]], E[l[1]]
        if a[3] != b[3] or a[4] != b[4] or (a[5] & 4) != (b[5] & 4) or a[0] == a[1] or b[0] == b[1]: continue
        vira = lambda e: [e[1], e[0], e[2][::-1], e[3], e[4], (e[5] & 4) | (1 if e[5] & 2 else 0) | (2 if e[5] & 1 else 0)]
        za, zb = Z[l[0]], Z[l[1]]
        if a[1] != v: a = vira(a); za = avesso(za)
        if b[0] != v: b = vira(b); zb = avesso(zb)
        if a[5] != b[5]: continue
        novo = [a[0], b[1], np.r_[a[2], b[2][1:]], a[3], a[4], a[5]]
        if len(novo[2]) > 400: continue
        E[l[0]] = novo; Z[l[0]] = emenda(za, zb, comprido(a[2]), comprido(b[2])); vivo[l[1]] = False; viz[b[1]] = [l[0] if q == l[1] else q for q in viz[b[1]]]; viz[v] = []; n_ += 1
    Z = [z for z, v in zip(Z, vivo) if v]; E = [e for e, v in zip(E, vivo) if v]; diz('depois de juntar', len(E), '(', n_, 'emendas )')
    for e in E:      # alisa o desenho sem mexer nas pontas
        if len(e[2]) > 3: q = np.asarray(shapely.simplify(shapely.LineString(e[2]), .35).coords); e[2] = q if len(q) > 1 else e[2]
    passeios(E); acessos(E, X)
    # renumera os nós usados, em ordem de lugar: fica perto na memória o que é perto na rua
    us = sorted({e[0] for e in E} | {e[1] for e in E}, key=lambda q: (int(X[q][0] // 256), int(X[q][1] // 256))); idx = {q: i for i, q in enumerate(us)}; N = np.array([X[q] for q in us]); o = sorted(range(len(E)), key=lambda j: idx[E[j][0]]); E = [E[j] for j in o]; Z = [Z[j] for j in o]
    # bairro de cada trecho: o menor contorno que contém o meio dele
    bn = sorted({n for n, _ in bairros}); bi = {n: i + 1 for i, n in enumerate(bn)}; bp = [p for _, p in bairros]; bt = shapely.STRtree(bp); ar_ = [p.area for p in bp]
    meio = np.array([shapely.LineString(e[2]).interpolate(.5, normalized=True).coords[0] for e in E]); a, b = bt.query(shapely.points(meio), 'within'); eb = np.zeros(len(E), int); m_ = np.full(len(E), np.inf)
    for i, j in zip(a, b):
        if ar_[j] < m_[i]: m_[i] = ar_[j]; eb[i] = bi[bairros[j][0]]
    dentro = shapely.contains_xy(area, meio[:, 0], meio[:, 1]); ol = next(p for n, p in cid if n == 'Olinda'); olinda = shapely.contains_xy(ol, meio[:, 0], meio[:, 1])
    nomes = sorted({e[4] for e in E if e[4]}); ni = {n: i + 1 for i, n in enumerate(nomes)}
    tri = [(g[i], cl[i], niveis(lr[i], fl[i], 0., 1.)) for i in np.nonzero(perto)[0] if st[i] == 'rail' and g[i].geom_type == 'LineString']; (ib, tg), gi = le('infrastructure', ['subtype', 'source_tags']); tg = [dict(q or []) for q in tg]
    return dict(Z=Z, trilhos=tri, pontes=[(p, int(q['lanes'])) for s, q, p in zip(ib, tg, gi) if s == 'bridge' and p.geom_type == 'LineString' and q.get('lanes', '').isdigit()], N=N, E=E, idx=idx, eb=eb, dentro=dentro, olinda=olinda, nomes=nomes, ni=ni, bairros=bn, meio=meio)

def ramos(a, b, serve):
    """Trechos que não fazem parte de volta nenhuma: tirando um deles, um pedaço da cidade se solta do resto. Busca em profundidade, sem recursão."""
    viz = collections.defaultdict(list); r = np.zeros(len(a), bool)
    for j in np.flatnonzero(serve):
        if a[j] != b[j]: viz[a[j]].append((b[j], j)); viz[b[j]].append((a[j], j))
    ordem = {}; baixo = {}
    for ini in list(viz):
        if ini in ordem: continue
        ordem[ini] = baixo[ini] = len(ordem); pilha = [(ini, -1, iter(viz[ini]))]
        while pilha:
            v, veio, it = pilha[-1]; w = next(it, None)
            if w is None:
                pilha.pop()
                if pilha:
                    u = pilha[-1][0]; baixo[u] = min(baixo[u], baixo[v])
                    if baixo[v] > ordem[u]: r[veio] = True
            elif w[1] != veio:
                if w[0] in ordem: baixo[v] = min(baixo[v], ordem[w[0]])
                else: ordem[w[0]] = baixo[w[0]] = len(ordem); pilha.append((w[0], w[1], iter(viz[w[0]])))
    return r

# ---------------------------------------------------------------- viadutos: a altura de cada tabuleiro, pelo que passa embaixo dele
# O mapa diz que trecho é ponte e em que nível ele está, mas não a altura. Ela sai daqui: o vão livre que a rua ou o trilho de baixo pede, mais a grossura do tabuleiro, e
# rampas que descem dali até a primeira esquina no chão. É estimativa; o que é do mapa é por onde o viaduto passa, onde começa, onde acaba e o que cruza.
TABULEIRO = 1.4                           # da face de cima do tabuleiro até a face de baixo da viga, em metros
def vao_rua(c): return 5.5 if c < CORRE else 4.5 if CLASSES[c] in ('service', 'track') else 2.9
def vao_trilho(c): return 5.8 if c == 'light_rail' else 6.8      # o metrô tem fio por cima
MEIA = [7, 6, 5.5, 4.5, 3.5, 3.25, 3.5, 3.5, 2.5, 2., 1., 1., 1., 1.5, 1.25, 1.5]      # meia largura de cada classe
def comprido(p): return float(np.hypot(*np.diff(np.asarray(p), axis=0).T).sum())
def niveis(lr, fl, a, b):
    """os pedaços de um trecho que o mapa põe acima ou abaixo do chão: [início, fim, nível, é ponte], em partes do comprimento dele"""
    R = [(*(q['between'] or (0., 1.)), q['value']) for q in lr or [] if q['value']]; P = [tuple(q['between'] or (0., 1.)) for q in fl or [] if 'is_bridge' in q['values']]
    c = sorted({a, b} | {x for r in R for x in r[:2] if a < x < b} | {x for r in P for x in r if a < x < b}); S = []
    for u, v in zip(c, c[1:]):
        m = (u + v) / 2; n = next((r[2] for r in R if r[0] <= m <= r[1]), 0); p = any(x <= m <= y for x, y in P); n = 1 if p and n == 0 else n
        if n and v - u > 1e-9: S.append(((u - a) / (b - a), (v - a) / (b - a), n, p))
    return S
def avesso(z): return [(1 - v, 1 - u, n, p) for u, v, n, p in reversed(z)]
def emenda(za, zb, la, lb):
    t = la + lb; S = [(u * la / t, v * la / t, n, p) for u, v, n, p in za]
    for u, v, n, p in zb:
        u, v = (la + u * lb) / t, (la + v * lb) / t
        if S and S[-1][2:] == (n, p) and u - S[-1][1] < 1e-6: S[-1] = (S[-1][0], v, n, p)
        else: S.append((u, v, n, p))
    return S
def nivel_em(z, u): return next((n for a, b, n, _ in z if a - 1e-9 <= u <= b + 1e-9), 0)
def _pontos(g):
    if g.is_empty: return []
    if g.geom_type == 'Point': return [g]
    if g.geom_type == 'LineString': return [g.interpolate(.5, normalized=True)]
    return [p for q in g.geoms for p in _pontos(q)]
def _rumo(l, s): a = l.interpolate(max(0, s - 2)); b = l.interpolate(min(l.length, s + 2)); d = max(1e-6, math.hypot(b.x - a.x, b.y - a.y)); return (b.x - a.x) / d, (b.y - a.y) / d
class Rede:
    """Um punhado de linhas ligadas por nós (ruas, trilhos ou passarelas) e a conta das alturas delas. base: linha -> [[onde, altura mínima, meia extensão, linha de baixo ou None, onde nela]...]"""
    def __init__(s, ln, A, B, Z, usa, anda, rampa, esquina, entre, alcance, passo=4.):
        s.ln, s.A, s.B, s.Z = ln, A, B, Z; s.comp = shapely.length(ln); s.usa = usa; s.anda = anda; s.rampa, s.esq, s.entre, s.alcance, s.passo = rampa, esquina, entre, alcance, passo; s.viz = collections.defaultdict(list)
        for j in np.flatnonzero(usa): s.viz[A[j]].append(j); s.viz[B[j]].append(j)
        s.alta = [j for j in np.flatnonzero(usa) if any(n > 0 for _, _, n, _ in Z[j])]; s._obras()
    def _obras(s):      # o tamanho de cada obra: os pedaços altos que se emendam
        pai = {}
        def raiz(x):
            while pai.setdefault(x, x) != x: pai[x] = pai[pai[x]]; x = pai[x]
            return x
        s._pta = lambda j, u, fim: ('n', s.B[j] if fim else s.A[j]) if (u > 1 - 1e-6 if fim else u < 1e-6) else ('p', j, round(u, 6)); s._raiz = raiz; s.obra = collections.Counter()
        P = [(j, a, b) for j in s.alta for a, b, n, _ in s.Z[j] if n > 0]
        for j, a, b in P: pai[raiz(s._pta(j, a, False))] = raiz(s._pta(j, b, True))
        for j, a, b in P: s.obra[raiz(s._pta(j, a, False))] += (b - a) * s.comp[j]
    def obra_em(s, j, x): return next((s.obra[s._raiz(s._pta(j, a, False))] for a, b, n, _ in s.Z[j] if n > 0 and a * s.comp[j] - .5 <= x <= b * s.comp[j] + .5), 0.)
    def resolve(s, base, duros=()):
        from scipy.sparse import csr_matrix, coo_matrix
        from scipy.sparse.linalg import spsolve
        from scipy.sparse.csgraph import dijkstra
        import heapq
        ini = sorted(j for j in base if base[j]); D = {j: 0. for j in ini}; nd = {}; f = [(0., int(v)) for j in ini for v in (s.A[j], s.B[j])]; heapq.heapify(f)      # quem entra na conta: as altas e tudo o que se liga a elas
        while f:
            d, v = heapq.heappop(f)
            if d >= nd.get(v, 1e9): continue
            nd[v] = d
            for j in s.viz[v]:
                if not s.anda[j] and j not in D: continue
                D.setdefault(j, d); e = d + (0 if any(n > 0 for _, _, n, _ in s.Z[j]) else s.comp[j])
                if e < s.alcance: heapq.heappush(f, (e, int(s.B[j] if s.A[j] == v else s.A[j])))
        s.V = sorted(D); X = []; De = []; Ss = []; idn = {}; s.am = {}; ei = []; ej = []; el = []
        def no(v, p):
            if v not in idn: idn[v] = len(X); X.append(p); De.append(-1); Ss.append(0.)
            return idn[v]
        for j in s.V:
            L = s.comp[j]; n = max(2, math.ceil(L / s.passo) + 1); c = s.ln[j].coords; i = [no(s.A[j], c[0][:2])]
            for q in range(1, n - 1): p = s.ln[j].interpolate(L * q / (n - 1)); i.append(len(X)); X.append((p.x, p.y)); De.append(j); Ss.append(L * q / (n - 1))
            i.append(no(s.B[j], c[-1][:2])); s.am[j] = np.array(i); ei += i[:-1]; ej += i[1:]; el += [max(.05, L / (n - 1))] * (n - 1)
        ns = len(X); X = s.X = np.array(X); s.De = De = np.array(De); ei, ej, el = map(np.array, (ei, ej, el)); ni = s.ni = np.zeros(ns, int)
        for j in s.V:
            n = len(s.am[j]) - 1
            for i in range(1, n): ni[s.am[j][i]] = nivel_em(s.Z[j], i / n)
        for v, a in idn.items():      # um nó é alto quando tudo o que sai dele sai alto
            q = [nivel_em(s.Z[j], .5 / (len(s.am[j]) - 1) if s.A[j] == v else 1 - .5 / (len(s.am[j]) - 1)) for j in s.viz[v] if j in s.am and s.anda[j]]; ni[a] = min(q) if q else 0
        grau = np.zeros(ns, int)
        for v, a in idn.items(): grau[a] = sum(1 for j in s.viz[v] if s.anda[j])
        # bocas: perto de onde duas linhas se separam, o meio de uma passa a menos de três metros do meio da outra, e ali elas andam na mesma altura
        de = collections.defaultdict(set)
        for v, a in idn.items(): de[a].update(s.viz[v])
        for i, j in enumerate(De):
            if j >= 0: de[i].add(j)
        t = shapely.STRtree(shapely.points(X)); a, b = t.query(shapely.points(X), 'dwithin', 3.2); k = a < b; bo = []
        pt = lambda i: {s.A[j] for j in de[i]} | {s.B[j] for j in de[i]}; di = lambda i: None if De[i] < 0 else _rumo(s.ln[De[i]], Ss[i])
        for x, y in zip(a[k], b[k]):
            if De[x] == De[y] and de[x] & de[y]: continue
            c = [X[idn[v]] for v in pt(x) & pt(y) if v in idn]
            if not c or min(math.hypot(*(X[x] - q)) for q in c) >= 70: continue
            u, v = di(x), di(y)
            if u and v and abs(u[0] * v[1] - u[1] * v[0]) > .5: continue      # cruza, não acompanha
            bo.append((x, y, max(.3, math.hypot(*(X[x] - X[y])))))
        bi, bj, bl = (np.array([q[i] for q in bo]) for i in range(3)) if bo else (np.zeros(0, int), np.zeros(0, int), np.zeros(0))
        I = np.r_[ei, ej, bi, bj].astype(int); J = np.r_[ej, ei, bj, bi].astype(int); W = np.r_[el, el, bl, bl]; o = np.lexsort((W, J, I)); i, j, w = I[o], J[o], W[o]; k = np.r_[True, (i[1:] != i[:-1]) | (j[1:] != j[:-1])]; G = csr_matrix((w[k], (i[k], j[k])), shape=(ns, ns))
        dB = dijkstra(G, indices=np.flatnonzero(ni > 0), min_only=True, limit=400.); h = np.zeros(ns)
        at = lambda j, x: min(len(s.am[j]) - 1, max(0, x / s.comp[j] * (len(s.am[j]) - 1)))
        duro = np.zeros(ns, bool)
        for k, x, e in list(duros) + [(b_[3], b_[4], 9) for j in ini for b_ in base[j] if b_[3] is not None]:      # quem passa embaixo, no chão, fica no chão
            if k in s.am and nivel_em(s.Z[k], x / s.comp[k]) <= 0:
                for i in s.am[k][int(at(k, x - e)):math.ceil(at(k, x + e)) + 1]: duro[i] = ni[i] <= 0
        def alt(k, x):
            if k is None or k not in s.am: return 0.
            q = at(k, x); i = min(len(s.am[k]) - 2, int(q)); q -= i; return h[s.am[k][i]] * (1 - q) + h[s.am[k][i + 1]] * q
        for volta in range(6):      # quem passa por cima de um viaduto depende da altura dele: a conta se repete até parar de mudar
            ex = collections.defaultdict(float); ce = {}
            for j in ini:
                for x, v, w, k, q in base[j]:
                    H = v + alt(k, q); i = s.am[j][int(round(at(j, x)))]; ce[i] = max(ce.get(i, 0.), H)
                    for i in s.am[j][int(at(j, x - w)):math.ceil(at(j, x + w)) + 1]: ex[i] = max(ex[i], H)
            cc = np.array(sorted(ce)); Hm = np.array([ce[x] for x in cc]); cs = np.array(sorted(ex)); Hc = np.array([ex[x] for x in cs]); M = dijkstra(G, indices=cc, limit=420.).astype('f4'); z = lambda m: np.where(np.isfinite(m), m, 1e9)
            H2 = np.max(Hm[:, None] - s.entre * z(M[:, cc]), axis=0); Hc = np.maximum(Hc, np.max(H2[:, None] - s.entre * z(M[:, cs]), axis=0)); Hm = H2      # entre um cruzamento e o seguinte, rampa suave
            pede = np.max(Hm[:, None] / np.maximum(M, .5), axis=0); pe = (ni <= 0) & (duro | ((pede <= s.rampa) & (dB >= 20)) | ((grau >= 3) & (pede <= s.esq)) | ((pede <= s.esq) & (dB >= 60)))      # onde a rampa pode tocar o chão: numa esquina, ou depois de um aterro curto
            livre = np.zeros(ns, bool); livre[cs] = True; p = list(cs)      # o que só se alcança passando por um pé também fica no chão
            while p:
                x = p.pop()
                for y in G.indices[G.indptr[x]:G.indptr[x + 1]]:
                    if not livre[y] and not pe[y]: livre[y] = True; p.append(y)
            pe = ~livre; bor = np.array([x for x in np.flatnonzero(pe) if livre[G.indices[G.indptr[x]:G.indptr[x + 1]]].any()], int); gp = np.clip(np.max(Hm[:, None] / np.maximum(M[:, bor], .5), axis=0), .05, .6); U = np.full(ns, np.inf)
            for a in range(0, len(bor), 400): U = np.minimum(U, np.min(dijkstra(G, indices=bor[a:a + 400], limit=400.) * gp[a:a + 400, None], axis=0))
            li = np.flatnonzero(livre); ix = -np.ones(ns, int); ix[li] = np.arange(len(li)); k = livre[I] & livre[J]; w = 1 / W[k]; a, b = ix[I[k]], ix[J[k]]; m = len(li); d = np.full(m, 1e-7); d[ix[cs]] = 1e6; r = np.zeros(m); r[ix[cs]] = 1e6 * Hc
            teto = np.zeros(ns); teto[li] = spsolve((coo_matrix((np.r_[-w, w], (np.r_[a, a], np.r_[b, a])), shape=(m, m)).tocsr() + csr_matrix((d, (range(m), range(m))), shape=(m, m))).tocsc(), r)      # entre dois cruzamentos, em linha reta; depois do último, na altura dele
            novo = np.where(livre, np.minimum(teto, U), 0.); mudou = np.abs(novo - h).max(); h = novo
            if mudou < .05: break
        s.pede = pede; s.Ss = np.array(Ss); piso = np.zeros(ns); piso[cs] = Hc; s.h0, s.piso, s.pe, s.I, s.J, s.w, s.ei, s.ej, s.el = h, piso, pe, I, J, 1 / np.maximum(W, .5), ei, ej, el
        s.dir = np.zeros((ns, 2))
        for j in s.V: d = np.gradient(X[s.am[j]], axis=0); s.dir[s.am[j]] = d / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        s.h = h; s.duro = duro; return s
    def alisa(s, a=(), b=(), boca=None, vezes=26):
        """curva no topo e no pé das rampas; a e b: pontos de duas pistas lado a lado, que andam na mesma altura; boca: [a, b, peso] de duas que ainda dividem o mesmo asfalto"""
        ns = len(s.h); a = np.asarray(a, int); b = np.asarray(b, int); so = np.zeros(ns); np.add.at(so, s.I, s.w); h = s.h0.copy(); k = np.minimum(h[a], h[b]) > .8; a, b = a[k], b[k]; p = np.clip(1.6 - np.abs(h[a] - h[b]), 0, 1)
        if boca is not None: a, b, p = np.r_[a, boca[0]].astype(int), np.r_[b, boca[1]].astype(int), np.r_[p, 3 * boca[2]]
        qt = np.zeros(ns); np.add.at(qt, a, p); np.add.at(qt, b, p)
        espalha = lambda h: h + .5 * (np.bincount(s.I, s.w * h[s.J], ns) / np.maximum(so, 1e-9) - h)
        for _ in range(vezes):
            g = espalha(h); g = g * (1 - .5 * np.minimum(qt, 1)) + .5 * np.minimum(qt, 1) * (np.bincount(a, p * g[b], ns) + np.bincount(b, p * g[a], ns)) / np.maximum(qt, 1e-9); g[s.pe] = 0; h = np.maximum(g, np.minimum(s.piso, s.h0) - .10)
        for _ in range(5): g = espalha(h); g[s.duro] = 0; h = np.maximum(g, np.minimum(s.piso, s.h0) - .10)      # a curva do pé entra um pouco pela rua que está no chão
        s.h = h = np.where(h < .03, 0, h); d = 100 * np.abs(h[s.ei] - h[s.ej]) / s.el; k = (h[s.ei] > .2) | (h[s.ej] > .2); return np.round(np.percentile(d[k], [50, 90, 99, 100]), 1)
def vizinhos(X, D, De, quem, raio):
    """pares de pontos lado a lado em linhas diferentes: [a, b, distância entre as duas linhas, quanto se cruzam]"""
    a, b = shapely.STRtree(shapely.points(X)).query(shapely.points(X[quem]), 'dwithin', raio); a = quem[a]; k = (De[a] >= 0) & (De[b] >= 0) & (De[a] != De[b]); a, b = a[k], b[k]; d = X[b] - X[a]
    l = np.abs(D[b, 0] * d[:, 1] - D[b, 1] * d[:, 0]); k = (np.abs((D[b] * d).sum(1)) < 2.1); return a[k], b[k], l[k], np.abs(D[a, 0] * D[b, 1] - D[a, 1] * D[b, 0])[k]
def viadutos(R):
    """a altura e a largura de tudo o que sai do chão, e das ruas que uma rampa aperta"""
    E, Z, idx = R['E'], R['Z'], R['idx']; ln = np.array([shapely.LineString(e[2]) for e in E]); cl = np.array([e[3] for e in E]); A = np.array([idx[e[0]] for e in E]); B = np.array([idx[e[1]] for e in E]); comp = shapely.length(ln); nm = np.array([e[4] for e in E])
    TR = R['trilhos']; tl = np.array([t[0] for t in TR]); tr = shapely.STRtree(ln); tt = shapely.STRtree(tl); SERV = CLASSES.index('service')
    def embaixo(l, z, eu, pontas):      # o que uma linha alta cruza por cima: [onde, número da de baixo (trilho: negativo), onde nela, vão, meia extensão do cruzamento]
        for k in tr.query(l, 'intersects'):
            if k == eu: continue
            for p in _pontos(l.intersection(ln[k])):
                x = l.project(p); q = ln[k].project(p)
                if nivel_em(z, x / l.length) <= nivel_em(Z[k], q / comp[k]) or any(math.hypot(p.x - v[0], p.y - v[1]) < .6 for v in pontas & {ln[k].coords[0], ln[k].coords[-1]}): continue
                u, v = _rumo(l, x), _rumo(ln[k], q); yield x, k, q, vao_rua(cl[k]) + TABULEIRO, (MEIA[cl[k]] + 1.5) / max(.35, abs(u[0] * v[1] - u[1] * v[0]))
        for k in tt.query(l, 'intersects'):
            for p in _pontos(l.intersection(tl[k])):
                x = l.project(p); q = tl[k].project(p)
                if nivel_em(z, x / l.length) <= nivel_em(TR[k][2], q / tl[k].length): continue
                u, v = _rumo(l, x), _rumo(tl[k], q); yield x, -1 - k, q, vao_trilho(TR[k][1]) + TABULEIRO, 4.5 / max(.35, abs(u[0] * v[1] - u[1] * v[0]))
    # ---- as ruas
    pts = lambda j: {ln[j].coords[0], ln[j].coords[-1]}; usa = cl <= SERV; r = Rede(ln, A, B, Z, usa, cl < SERV, .07, .11, .035, 170.); g = collections.defaultdict(list)
    for j in r.alta:
        for a, _, n, _ in Z[j]:
            if n > 0: g[r._raiz(r._pta(j, a, False))].append(j)
    for l in g.values():      # laje de estacionamento, em cima de um prédio: um enxame de pistas de serviço, que no jogo fica no chão
        if len(l) > 6 and (cl[l] == SERV).all():
            for j in l: Z[j] = []
    def junta(r):      # os pontos da conta e, depois deles, os das ruas do chão que passam rente a uma rampa sem se ligar a ela
        s = np.flatnonzero(r.h0 > .3); k = np.unique(tr.query(shapely.points(r.X[s]), 'dwithin', 13.)[1]); X = [r.X]; De = [r.De]; D = [r.dir]; ja = set(r.V) | fora
        for j in k:
            if j in ja or not usa[j] or comp[j] < 9: continue
            n = max(3, math.ceil(comp[j] / 4.) + 1); p = np.array([[q.x, q.y] for q in (ln[j].interpolate(comp[j] * i / (n - 1)) for i in range(n))]); d = np.gradient(p, axis=0); X.append(p); De.append(np.full(n, j)); D.append(d / np.maximum(np.hypot(*d.T), 1e-6)[:, None])
        return np.concatenate(X), np.concatenate(De), np.concatenate(D)
    fora = set()
    for _ in range(3):
        r = Rede(ln, A, B, Z, usa, cl < SERV, .07, .11, .035, 170.); base = collections.defaultdict(list)
        for j in r.alta:
            for x, k, q, v, w in embaixo(ln[j], Z[j], j, pts(j)):
                ob = r.obra_em(j, x)
                if k in fora or ob < 22 or ob < 75 and k >= 0 and cl[k] >= SERV: continue      # ponte pequena: é a calçada da margem, e não uma passagem por baixo
                base[j].append([x, v, w, k if k >= 0 else None, q])
            for a, b, n, _ in Z[j]:      # ponte comprida sem nada conhecido embaixo (a Via Mangue em cima do mangue): vai a dois metros do chão
                a, b = a * comp[j], b * comp[j]
                if n > 0 and b - a >= 90 and not any(a - 1 <= c[0] <= b + 1 for c in base[j]): m = max(1, round((b - a - 70) / 40)); base[j] += [[a + 35 + (b - a - 70) * i / m, 2.2, 4., None, 0.] for i in range(m + 1)]
        duros = []
        for _ in range(4):      # onde a rampa e a rua do chão ainda dividem o mesmo asfalto, a rampa não começou
            r.resolve(base, duros); X, De, D = junta(r); a, b, l, c = vizinhos(X, D, De, np.flatnonzero(r.h0 > .3), 5.); h = np.r_[r.h0, np.zeros(len(X) - len(r.h0))]; k = (c < .45) & (l < 4.4) & (h[b] < .12) & (r.ni[a] <= 0) & (r.pede[a] < .145) & ~r.duro[a]
            pin = {(int(De[i]), round(float(r.Ss[i]), 1), 2.1) for i in set(a[k])} - set(duros)
            if not pin: break
            duros += sorted(pin)
        novo = {j for j in r.V if not Z[j] and comp[j] < 70 and np.abs(np.diff(r.h0[r.am[j]])).max() / (comp[j] / (len(r.am[j]) - 1)) > .3}      # um toco que o mapa pendura no viaduto e não tem como descer: não existe no jogo
        if not novo: break
        fora |= novo; usa = usa & ~np.isin(np.arange(len(E)), list(fora))
    X, De, D = r.X, r.De, r.dir; al = np.flatnonzero((r.h0 > .05) | (r.ni > 0)); a, b, l, c = vizinhos(X, D, De, al, 16.); me = np.array([MEIA[cl[j]] if j >= 0 else 0 for j in De]); W = .9 * np.maximum(me[a] + me[b], 1e-6); k = (c < .45) & (l < W) & (np.abs(r.h0[a] - r.h0[b]) < 1.7); q = np.unique(np.c_[np.minimum(a, b), np.maximum(a, b)][k], axis=0, return_index=True); boca = [q[0][:, 0], q[0][:, 1], np.clip((W - l)[k][q[1]] / (.5 * W[k][q[1]]), 0, 1)]
    k = (a < b) & (c < .25) & (l > 2.5) & (nm[De[a]] == nm[De[b]]) & (np.abs(r.h0[a] - r.h0[b]) < 3) & ((r.ni[a] > 0) == (r.ni[b] > 0)) & ((r.h0[b] > .05) | (r.ni[b] > 0))
    dec = r.alisa(a[k], b[k], boca); diz('viadutos:', sum(1 for j in base if base[j]), 'trechos com o que vencer,', int((r.h[[q for v in r.am.values() for q in v]] > .3).sum() * 4 / 1000), 'km no alto, o mais alto a', round(float(r.h.max()), 1), 'm; rampas em % (metade, 90%, 99%, máxima)', dec)
    # ---- a largura de cada tabuleiro, pelas faixas que o mapa conta, sem uma pista entrar na outra
    fx = {}; ft = shapely.STRtree([g for g, _ in R['pontes']])
    for j in r.V:
        for u, v, n, _ in Z[j]:
            m = ln[j].interpolate((u + v) / 2 * comp[j]); q = [(R['pontes'][k][0].distance(m), R['pontes'][k][1]) for k in ft.query(m.buffer(2.))]; q = [x for x in q if x[0] < 1.2]
            if n > 0 and q: fx[j] = max(fx.get(j, 0), min(q)[1])
    X, De, D = junta(r); hw = np.array([MEIA[cl[j]] if j >= 0 else 99. for j in De]); hw[:len(r.h)] = 99.; lar = lambda j: min(MEIA[cl[j]], max(2.6, .7 + 1.65 * fx.get(j, 2 if E[j][5] & 3 or cl[j] > 2 else 4)))
    for j in r.V:
        for i in r.am[j][1:-1]: hw[i] = lar(j) if r.h[i] > .05 or r.ni[i] > 0 else MEIA[cl[j]]
    h = np.r_[r.h, np.zeros(len(X) - len(r.h))]; a, b, l, c = vizinhos(X, D, De, np.flatnonzero(h > .3), 15.); dh = np.abs(h[a] - h[b]); k = (c < .6) & (l > 1.2) & (dh < 4.6) & ((dh > .3) | ((h[b] > .6) & (l > 5.))); a, b, l = a[k], b[k], l[k]
    for _ in range(4):
        so = hw[a] + hw[b] + .8 - l; k = so > .01; fa, fb = np.maximum(hw[a] - 1.9, 0), np.maximum(hw[b] - 1.9, 0); t = np.minimum(1., so / np.maximum(fa + fb, 1e-6)); na, nb = hw.copy(), hw.copy(); np.minimum.at(na, a[k], (hw[a] - fa * t)[k]); np.minimum.at(nb, b[k], (hw[b] - fb * t)[k]); hw = np.minimum(na, nb)
    k = (l < hw[a] + hw[b] + .3) & (np.abs(h[a] - h[b]) > .12); q = np.abs(h[a] - h[b])[k]; diz('   leitos que ainda se encostam com degrau: de 12 a 30 cm', int((q <= .3).sum()), 'pontos; mais que isso', int((q > .3).sum()), 'de', len(a))
    T = []; ini = [0]; U = []; H = []; W = []; am = dict(r.am)
    for i, j in enumerate(De[len(r.h):]): am.setdefault(int(j), []).append(len(r.h) + i)
    for j in sorted(am):
        q = np.asarray(am[j]); n = len(q); w = hw[q].copy(); w[0], w[-1] = w[1] if n > 2 else 99, w[-2] if n > 2 else 99; w = np.minimum(w, np.minimum(np.r_[w[1:], 99], np.r_[99, w[:-1]])); w = np.where(w > MEIA[cl[j]] - .05, 0, w); y = h[q]; u = np.arange(n) / (n - 1); po = np.array([nivel_em(Z[j], min(max(x, .25 / (n - 1)), 1 - .25 / (n - 1))) > 0 for x in u])
        if y.max() < .05 and not w.any(): continue
        fica = [0]      # guarda só os pontos em que a linha muda
        for i in range(1, n - 1):
            a = fica[-1]; z = np.arange(a + 1, i + 1); t = (z - a) / (i + 1 - a)
            if (po[a:i + 2] != po[a]).any() or np.abs(y[a] + (y[i + 1] - y[a]) * t - y[z]).max() > .03 or np.abs(w[a] + (w[i + 1] - w[a]) * t - w[z]).max() > .1 or (w[a:i + 2] > 0).any() != (w[a:i + 2] > 0).all(): fica.append(i)
        fica.append(n - 1); T.append(j); U += [round(65535 * u[i]) for i in fica]; H += [round(100 * y[i]) | (32768 if po[i] else 0) for i in fica]; W += [round(10 * w[i]) for i in fica]; ini.append(len(U))
    diz('   guardados', len(T), 'trechos,', len(U), 'pontos; sem como descer:', sorted(map(int, fora))); R['rede'] = r
    return dict(alto_fora=np.array(sorted(fora), '<i4').tobytes(), alto_t=np.array(T, '<i4').tobytes(), alto_ini=np.array(ini, '<i4').tobytes(), alto_u=np.array(U, '<u2').tobytes(), alto_h=np.array(H, '<u2').tobytes(), alto_w=np.array(W, 'u1').tobytes())

def grava_ruas(R):
    N, E, idx = R['N'], R['E'], R['idx']; q = lambda a: np.round(np.asarray(a) * 8) / 8      # oitavos de metro: o bastante, e comprime bem
    ini = np.r_[0, np.cumsum([len(e[2]) for e in E])]; V = np.concatenate([e[2] for e in E])
    cls = np.array([e[3] for e in E], 'u1'); flg = np.array([e[5] | (8 if d else 0) | (16 if o else 0) for e, d, o in zip(E, R['dentro'], R['olinda'])], 'u1')
    ra = ramos([idx[e[0]] for e in E], [idx[e[1]] for e in E], (cls < CORRE)); flg = flg | (ra * 32).astype('u1'); diz('trechos fora de qualquer volta:', int((ra & R['dentro']).sum()), 'de', int(((cls < CORRE) & R['dentro']).sum()))
    S = {'nos': q(N).astype('<f4').tobytes(), 'vertices': q(V).astype('<f4').tobytes(), 'trecho_ini': ini.astype('<i4').tobytes(), 'trecho_a': np.array([idx[e[0]] for e in E], '<i4').tobytes(), 'trecho_b': np.array([idx[e[1]] for e in E], '<i4').tobytes(),
         'trecho_nome': np.array([R['ni'].get(e[4], 0) for e in E], '<i4').tobytes(), 'trecho_bairro': R['eb'].astype('u1').tobytes(), 'trecho_classe': cls.tobytes(), 'trecho_marca': flg.tobytes()}
    # procura: uma linha por rua e bairro, com o trecho mais comprido dela como porta de entrada; numa avenida de quilômetros, o que está no meio dela
    def entrada(js):
        if comp[js].sum() < 1500: return max(js, key=lambda j: comp[j])
        m = np.average(R['meio'][js], axis=0, weights=comp[js]); return min(js, key=lambda j: np.hypot(*(R['meio'][j] - m)) - .5 * comp[j])
    g = collections.defaultdict(list)
    for j, e in enumerate(E):
        if e[4] and e[3] < CORRE and R['dentro'][j] and len(e) == 6: g[(e[4], int(R['eb'][j]))].append(j)      # o sétimo valor marca os caminhos de acessos()
    comp = np.array([np.hypot(*np.diff(e[2], axis=0).T).sum() for e in E]); L = []
    for (n, b), js in sorted(g.items(), key=lambda t: (t[0][0], t[0][1])): L.append((R['ni'][n], b, entrada(js), 1 if R['olinda'][js[0]] else 0, int(comp[js].sum())))
    S['procura'] = np.array(L, '<i4').tobytes(); S['textos'] = json.dumps(dict(nomes=[''] + [acentua(n) for n in R['nomes']], bairros=[''] + R['bairros'], chaves=[''] + [limpa(n) for n in R['nomes']], classes=CLASSES), ensure_ascii=False).encode()
    S.update(viadutos(R))
    c = {}      # onde escrever o nome de cada bairro no mapa: o meio das ruas dele
    for b in range(1, len(R['bairros']) + 1):
        k = (R['eb'] == b) & R['dentro'] & (cls < CORRE)
        if k.sum() > 3: m = np.average(R['meio'][k], axis=0, weights=comp[k]); c[b] = [round(float(m[0])), round(float(m[1])), round(float(comp[k].sum()))]
    S['rotulos'] = json.dumps(c).encode(); diz('ruas:', len(E), 'trechos,', len(V), 'vértices,', len(R['nomes']), 'nomes,', len(L), 'linhas de procura,', len(c), 'bairros'); return S

# ---------------------------------------------------------------- quadras: prédios, árvores, chão e relevo
def sem_furos(p):
    """polígonos simples, sem buraco: corta pelo meio de cada furo"""
    out = []; pil = [p]
    while pil:
        q = pil.pop()
        if q.is_empty or q.area < 1.: continue
        if not q.interiors: out.append(q); continue
        x = Polygon(q.interiors[0]).centroid.x; a, b, c, d = q.bounds
        for w in (box(a - 1, b - 1, x, d + 1), box(x, b - 1, c + 1, d + 1)): pil += partes(shapely.intersection(q, w))
    return out
CHAO = ['agua', 'campo', 'praca', 'mangue', 'areia', 'verde', 'cemiterio']      # do que manda mais para o que manda menos
def chao(area):
    rg = area.buffer(1500); shapely.prepare(rg); G = {k: [] for k in CHAO}
    def poe(k, g): G[k] += [p for p in partes(shapely.make_valid(g)) if p.area > 12]
    (cl,), g = le('water', ['class'])
    for c, q in zip(cl, g):
        if not q.intersects(rg) or c in ('swimming_pool', 'fountain', 'wastewater', 'basin'): continue
        if q.geom_type in ('Polygon', 'MultiPolygon'): poe('agua', q)
        elif q.geom_type == 'LineString' and c in ('canal', 'river'): poe('agua', q.buffer(4.5 if c == 'canal' else 5.5, cap_style='flat', quad_segs=2))
    DE = dict(beach='areia', sand='areia', wetland='mangue', wood='verde', forest='verde', scrub='verde', grass='verde', grassland='verde', heath='verde', park='verde', village_green='verde', garden='verde', meadow='verde', orchard='verde', farmland='verde', recreation_ground='verde', dog_park='verde', fairway='verde', green='verde', flowerbed='verde', nature_reserve='verde', pitch='campo', track='campo', plaza='praca', pedestrian='praca', cemetery='cemiterio')
    for t in ('land', 'land_use'):
        (cl,), g = le(t, ['class'])
        for c, q in zip(cl, g):
            if c in DE and q.geom_type in ('Polygon', 'MultiPolygon') and q.intersects(rg): poe(DE[c], q)
    U = {}; antes = Polygon()
    for k in CHAO:
        u = shapely.union_all([p.simplify(.5) for p in G[k]] or [Polygon()]).buffer(0)
        if k != 'agua': u = u.difference(antes)
        U[k] = u; antes = shapely.union_all([antes, u]); diz('chão', k, len(partes(u)), 'pedaços', round(u.area / 1e6, 2), 'km2')
    return U
def _ajusta(t):
    """em cada ponto, um plano (ou uma superfície curva) que passa pelo chão em volta: o que fica acima dele, telhado ou árvore, pesa pouco"""
    V, M, r, peso, tau, esc, curvo, vezes, passo, i0, i1 = t; yy, xx = np.mgrid[-r:r + 1, -r:r + 1]; xx = xx.ravel(); yy = yy.ravel(); w0 = np.exp(-(xx ** 2 + yy ** 2) / (2 * peso ** 2))
    A = np.stack([np.ones(xx.size), xx, yy] + ([xx ** 2, xx * yy, yy ** 2] if curvo else []), 1).astype('f8'); reg = np.diag([1e-4, .02, .02] + ([.02] * 3 if curvo else []))
    I, J = np.meshgrid(np.arange(i0, i1, passo) + r, np.arange(0, V.shape[1] - 2 * r, passo) + r, indexing='ij'); fo = I.shape; I = I.ravel()[:, None] + yy; J = J.ravel()[:, None] + xx
    v = V[I, J].astype('f8'); m = M[I, J] * w0; w = m; med = (v * m).sum(1) / np.maximum(m.sum(1), 1e-9); v = v - med[:, None]
    for _ in range(vezes):
        N = np.einsum('ni,ia,ib->nab', w, A, A, optimize=True) + reg; c = np.linalg.solve(N, np.einsum('ni,ia,ni->na', w, A, v, optimize=True)[..., None])[..., 0]; e = v - c @ A.T; w = m * np.where(e > 0, tau / (1 + np.maximum(e, 0) / esc), 1.)
    return (c[:, 0] + med).reshape(fo)
def medido(h, x0, z0, rs):
    """a altura da rua medida nas fotos de Olinda (tools/ladeira_se.py) manda no terreno: a diferença se desfaz entre 90 e 420 m da rua"""
    J = json.load(open(f'{DEST}/dados/pista_ladeira_se.json')); lo, la = -34.8510, -8.0165      # origem da pista, em tools/rotas.py
    P = np.c_[((lo + np.array(J['x']) / (111320 * math.cos(math.radians(la)))) - O[0]) * KX, -((la - np.array(J['z']) / 110574) - O[1]) * KY]; y = np.array(J['y']); from scipy.ndimage import map_coordinates
    am = lambda a: map_coordinates(a, [(P[:, 1] - z0) / rs - .5, (P[:, 0] - x0) / rs - .5], order=1, mode='nearest'); antes = am(h) - y
    i0, i1, j0, j1 = [int(v) for v in ((P[:, 1].min() - 450 - z0) / rs, (P[:, 1].max() + 450 - z0) / rs, (P[:, 0].min() - 450 - x0) / rs, (P[:, 0].max() + 450 - x0) / rs)]; X, Z = np.meshgrid(x0 + (np.arange(j0, j1) + .5) * rs, z0 + (np.arange(i0, i1) + .5) * rs)
    d2 = (X[..., None] - P[::3, 0]) ** 2 + (Z[..., None] - P[::3, 1]) ** 2; w = 1 / (d2 + 15. ** 2) ** 1.6; t = np.clip((np.sqrt(d2.min(-1)) - 90) / 330, 0, 1)
    for _ in range(4): h[i0:i1, j0:j1] += (w * (y - am(h))[::3]).sum(-1) / w.sum(-1) * (1 - t * t * (3 - 2 * t))
    d = am(h) - y; diz(f'altura contra a medida em Olinda: {np.sqrt((antes ** 2).mean()):.1f} m de desvio antes, {np.sqrt((d ** 2).mean()):.1f} m depois'); return h
def lagos(h, agua, x0, z0, rs):
    """Água parada não tem ladeira: o satélite não enxerga o chão debaixo dela, e o terreno passava torto por cima do lago. Cada lago fica num nível só, o da beira mais baixa; rio largo desce com o vale, mas plano de uma margem à outra. Em volta, a terra encontra a água em 75 m."""
    from scipy.ndimage import map_coordinates, minimum_filter, gaussian_filter
    am = lambda q: map_coordinates(h, [(q[:, 1] - z0) / rs - .5, (q[:, 0] - x0) / rs - .5], order=1, mode='nearest'); g = np.array([p for p in partes(agua) if p.area > 350]); T = []; N = []; G = 600
    for p in [q for c in shapely.intersection(g, shapely.buffer(shapely.buffer(g, -9, quad_segs=2), 9.5, quad_segs=2)) for q in partes(c) if q.area > 350]:
        y = am(shapely.get_coordinates(shapely.segmentize(p.exterior, 8.)))
        if np.percentile(y, 98) < 3.1 or np.ptp(y) < .2: continue
        a, b, c, d = p.bounds; rio = max(c - a, d - b) > 900 and 4 * math.pi * p.area / p.length ** 2 < .2; n = np.nan if rio else np.percentile(y, 15)
        for i in range(int(a // G), int(c // G) + 1):      # em ladrilhos: procurar o mais próximo num contorno de milhares de pontos levaria minutos
            for j in range(int(b // G), int(d // G) + 1): q = shapely.clip_by_rect(p, i * G, j * G, i * G + G, j * G + G); T += [q] * (not q.is_empty); N += [n] * (not q.is_empty)
    xs = x0 + (np.arange(h.shape[1]) + .5) * rs; zs = z0 + (np.arange(h.shape[0]) + .5) * rs; X, Z = np.meshgrid(xs, zs); pts = shapely.points(X.ravel(), Z.ravel()); (i, k), d = shapely.STRtree(T).query_nearest(pts, max_distance=75., return_distance=True, all_matches=False)
    N = np.array(N); nv = N[k]; rio = np.isnan(nv); w = np.clip((75 - d) / 50, 0, 1); w = w * w * (3 - 2 * w); m = np.zeros(h.size, bool); m[i[rio & (d < 45)]] = True; m = m.reshape(h.shape)      # a 25 m da água já vale o nível dela: é o que basta para a superfície sair plana
    if m.any(): v = np.where(m, minimum_filter(np.where(m, h, 1e6), size=7), 0); v = gaussian_filter(v, 3) / np.maximum(gaussian_filter(m.astype('f8'), 3), 1e-6); nv = np.where(rio, v.ravel()[i], nv)
    r = h.ravel().copy(); r[i] = r[i] * (1 - w) + nv * w; diz('lagos nivelados', len(set(N[~np.isnan(N)])), 'mudança média na água', np.abs(r[i] - h.ravel()[i])[d == 0].mean().round(1), 'm'); return r.reshape(h.shape)
def relevo(agua):
    """O terreno, a partir da superfície sem casas nem copas (nu.npy). No morro, a superfície curva que melhor acompanha o chão, para a ladeira não perder altura nem inclinação; na planície, onde o radar se confunde com os prédios, uma média larga."""
    from scipy.ndimage import gaussian_filter, percentile_filter, distance_transform_edt
    sm = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1)); nu = np.load(f'{RAW}/nu.npy').astype('f4'); x0, z0, rs = -12000, -14400, 30.
    xs = x0 + (np.arange(nu.shape[1]) + .5) * rs; zs = z0 + (np.arange(nu.shape[0]) + .5) * rs; X, Z = np.meshgrid(xs, zs); g = shapely.union_all([p for p in partes(agua) if p.area > 1500]); shapely.prepare(g); m = shapely.contains_xy(g, X, Z)
    r = 2; V = np.pad(nu, r, mode='edge'); M = np.maximum(np.pad((~m).astype('f4'), r, mode='edge'), 1e-4)
    with mp.Pool(4) as P: morro = np.concatenate(P.map(_ajusta, [(V, M, r, 1.2, .2, 1.2, True, 10, 1, i, min(i + 24, nu.shape[0])) for i in range(0, nu.shape[0], 24)], chunksize=2))
    baixo = gaussian_filter(percentile_filter(nu, 30, size=5), 1.6); w = sm(6, 15, gaussian_filter(percentile_filter(baixo, 92, size=13) - percentile_filter(baixo, 8, size=13), 3)); u = (1 - w) * ~m + 1e-3; plano = gaussian_filter(baixo * u, 4) / gaussian_filter(u, 4); h = plano * (1 - w) + morro * w
    # perto do mar e dos rios da planície a terra baixa até a margem; no morro a água corre na altura em que está o vale
    d, (pi, pj) = distance_transform_edt(~m, return_indices=True); nv = gaussian_filter(baixo, 1.5)[pi, pj]; t = sm(4.5, 9, nv); h = np.minimum(h, 2.2 + (nv + .5 - 2.2) * t + (.085 + .4 * t) * np.maximum(d * rs - 25, 0)); h = np.maximum(gaussian_filter(h, .45), 2.2)
    h = np.maximum(medido(lagos(h, agua, x0, z0, rs), x0, z0, rs), 2.2); diz('relevo', h.shape, 'percentis', np.percentile(h, [10, 50, 90, 99]).round(1)); return h.astype('f4'), (x0, z0, rs)

TIPO = dict(church=1, chapel=1, cathedral=1, religious=1, temple=1, school=2, university=2, college=2, kindergarten=2, warehouse=3, industrial=3, hangar=3, factory=3, hospital=4, clinic=4, public=4, government=4, civic=4, stadium=5, grandstand=5, roof=6, carport=6)
def _prepara(a):
    global AL, PR, CP, CREF, U_, M_, A_, G_, H_, K_, AGP
    import pyproj
    AL = np.load(f'{RAW}/altura.npy', mmap_mode='r'); PR = np.load(f'{RAW}/presenca.npy', mmap_mode='r'); CP = np.load(f'{RAW}/copas.npy', mmap_mode='r'); CREF = np.load(f'{RAW}/copas_ref.npy')
    U_ = pyproj.Transformer.from_crs(4326, 32725, always_xy=True); M_ = pyproj.Transformer.from_crs(4326, 3857, always_xy=True)
def geo(x, z): return O[0] + np.asarray(x) / KX, O[1] - np.asarray(z) / KY
def px_altura(x, z): lo, la = geo(x, z); ux, uy = U_.transform(lo, la); return ((9124500. - uy) / 2).astype(int), ((ux - 278500.) / 2).astype(int)
def px_copa(x, z): lo, la = geo(x, z); mx, my = M_.transform(lo, la); return ((CREF[1] - my) / CREF[2]).astype(int), ((mx - CREF[0]) / CREF[2]).astype(int)
def _casas(t):
    """um punhado de prédios: devolve (x, z, altura, tipo, retângulo ou contorno)"""
    g, alt, and_, cls = t; g = shapely.from_wkb(g); out = []
    for p, hh, nf, c in zip(g, alt, and_, cls):
        p = max(partes(p), key=lambda q: q.area, default=None)
        if p is None or p.area < 12: continue
        p = Polygon(p.exterior); q = p.simplify(.35); q = q if q.geom_type == 'Polygon' and q.is_valid and len(q.exterior.coords) > 3 else p; a = p.area; x0, z0, x1, z1 = p.bounds
        xs, zs = np.arange(x0 + .9, x1, 1.8), np.arange(z0 + .9, z1, 1.8); H = 0.; pres = 0.
        if len(xs) and len(zs):
            X, Z = np.meshgrid(xs, zs); d = p.buffer(-min(.9, .12 * math.sqrt(a))); d = d if not d.is_empty else p; k = shapely.contains_xy(d, X, Z); X, Z = (X[k], Z[k]) if k.sum() > 1 else (np.array([p.centroid.x]), np.array([p.centroid.y])); i, j = px_altura(X, Z); i = np.clip(i, 0, AL.shape[0] - 1); j = np.clip(j, 0, AL.shape[1] - 1); v = AL[i, j] / 200.; H = float(np.percentile(v, 82)); pres = float((PR[i, j] / 255.).mean())
        if pres < .12 or H < 2.4: H = 3.4
        if nf: H = max(1, nf) * 3.2 + .8
        elif hh and hh > 2.5 and abs(hh - H) > 6: H = float(hh)
        r = p.minimum_rotated_rectangle; tp = TIPO.get(c, 0); ct = p.centroid
        if r.geom_type == 'Polygon' and a / max(r.area, .1) > .90 and r.area < 3600:
            c4 = np.asarray(r.exterior.coords)[:4]; e, f = c4[1] - c4[0], c4[2] - c4[1]; w, l = math.hypot(*e), math.hypot(*f); k = math.sqrt(a / (w * l)); m = c4.mean(0); an = math.atan2(e[1], e[0]) % math.pi
            if an >= math.pi / 2: an -= math.pi / 2; w, l = l, w
            if w < 63 and l < 63: out.append((ct.x, ct.y, H, tp, (m[0], m[1], w * k, l * k, an))); continue
        out.append((ct.x, ct.y, H, tp, np.asarray(q.exterior.coords)[:-1]))
    return out
def _quadra(t):
    """árvores e chão de um quadrado de TAM metros"""
    from scipy.ndimage import gaussian_filter, maximum_filter, uniform_filter
    ix, iz, cas, peds = t; x0, z0 = ix * TAM, iz * TAM; n = 430; u = (np.arange(n) + .5) * TAM / n; X, Z = np.meshgrid(x0 + u, z0 + u); i, j = px_copa(X, Z); ok = (i >= 0) & (j >= 0) & (i < CP.shape[0]) & (j < CP.shape[1]); C = np.where(ok, CP[np.clip(i, 0, CP.shape[0] - 1), np.clip(j, 0, CP.shape[1] - 1)], 0).astype('f4')
    s = gaussian_filter(C, 1.1); mx = maximum_filter(s, 5); m9 = maximum_filter(s, 9); pico = (s >= 2.6) & (s == np.where(s > 11, m9, mx)); ch = uniform_filter((C > .45 * np.maximum(s, 1)).astype('f4'), 7); a, b = np.nonzero(pico); arv = []
    if len(a):
        px, pz = X[a, b], Z[a, b]; alt = np.maximum(C[a, b], s[a, b]); ra = np.clip((1.0 + .19 * alt) * (.55 + .65 * ch[a, b]), 1.2, 6.5); k = np.ones(len(a), bool)
        if cas: tr = shapely.STRtree(cas); q, _ = tr.query(shapely.points(px, pz), 'within'); k[q] = False
        arv = np.c_[px, pz, alt, ra][k]
    q = []; bx = box(x0, z0, x0 + TAM, z0 + TAM)
    for cl, g in peds:
        for p in partes(shapely.intersection(shapely.from_wkb(g), bx)):
            for r in sem_furos(p):
                c = np.asarray(r.simplify(.3).exterior.coords)[:-1]
                if len(c) > 2: q.append((cl, c))
    return ix, iz, arv, q
def quadras(area):
    import pyproj
    U = chao(area); h, ref = relevo(U['agua']); t = pq.read_table(f'{RAW}/building.parquet', columns=['height', 'num_floors', 'class', 'subtype', 'geometry']); g = para_local(shapely.from_wkb(t['geometry'].to_numpy(zero_copy_only=False))); rg = area.buffer(300); shapely.prepare(rg); c = shapely.get_coordinates(shapely.centroid(g)); k = np.nonzero(shapely.contains_xy(rg, c[:, 0], c[:, 1]) & (shapely.area(g) >= 12))[0]; diz('prédios na área', len(k))
    hh, nf = t['height'].to_pylist(), t['num_floors'].to_pylist(); cl = [a or b for a, b in zip(t['class'].to_pylist(), t['subtype'].to_pylist())]; k = k[np.lexsort((c[k, 0] // TAM, c[k, 1] // TAM))]; w = shapely.to_wkb(g[k]); L = []
    for a in range(0, len(k), 4000): b = k[a:a + 4000]; L.append((w[a:a + 4000], [hh[i] for i in b], [nf[i] for i in b], [cl[i] for i in b]))
    del t, g
    with mp.Pool(4, _prepara, (0,)) as P: casas = [q for r in P.imap(_casas, L) for q in r]
    diz('prédios medidos', len(casas), 'retângulos', round(100 * np.mean([isinstance(q[4], tuple) for q in casas])), '%', 'altura', np.percentile([q[2] for q in casas], [10, 50, 90, 99]).round(1))
    por = collections.defaultdict(list)
    for q in casas: por[(math.floor(q[0] / TAM), math.floor(q[1] / TAM))].append(q)
    ped = [(CHAO.index(k_), p) for k_ in CHAO for p in partes(U[k_])]; tr = shapely.STRtree([p for _, p in ped]); a, b, c_, d = area.buffer(600).bounds; lista = []; viz = area.buffer(600); shapely.prepare(viz)
    def rt(q): x, z, w_, l_, an = q; e = np.array([math.cos(an), math.sin(an)]); f = np.array([-e[1], e[0]]); o = np.array([x, z]); return Polygon([o - e * w_ / 2 - f * l_ / 2, o + e * w_ / 2 - f * l_ / 2, o + e * w_ / 2 + f * l_ / 2, o - e * w_ / 2 + f * l_ / 2])
    for iz in range(math.floor(b / TAM), math.floor(d / TAM) + 1):
        for ix in range(math.floor(a / TAM), math.floor(c_ / TAM) + 1):
            bx = box(ix * TAM, iz * TAM, (ix + 1) * TAM, (iz + 1) * TAM)
            if not viz.intersects(bx): continue
            lista.append((ix, iz, [rt(q[4]) if isinstance(q[4], tuple) else Polygon(q[4]) for q in por.get((ix, iz), [])], [(ped[j][0], shapely.to_wkb(shapely.intersection(ped[j][1], bx))) for j in tr.query(bx, 'intersects')]))
    diz('quadras', len(lista))
    with mp.Pool(4, _prepara, (0,)) as P: Q = P.map(_quadra, lista, chunksize=8)
    Q.sort(key=lambda q: (q[1], q[0])); IND = []; R_ = []; RA = []; RH = []; PN = []; PH = []; PV = []; AX = []; AH = []; CN = []; CC = []; CV = []; esc = lambda v, f, lim: np.clip(np.round(np.asarray(v) * f), 0, lim)
    for ix, iz, arv, chs in Q:
        cs = sorted(por.get((ix, iz), []), key=lambda q: (int((q[1] - iz * TAM) // 32), q[0])); o = np.array([ix, iz]) * TAM; r0, p0, v0, a0, c0, w0 = len(RA), len(PN), len(PV), len(AH), len(CN), len(CV)
        for x, z, H, tp, f in cs:
            hb = int(np.clip(round(H * 2), 1, 255))
            if isinstance(f, tuple): R_.append((*np.clip(np.round((np.array(f[:2]) - o + 64) * 32), 0, 65535), esc(f[2], 4, 255), esc(f[3], 4, 255))); RA.append(int(round(f[4] / (math.pi / 2) * 255)) % 256); RH.append((hb, tp))
            else: PN.append(len(f)); PH.append((hb, tp)); PV += [tuple(q) for q in np.clip(np.round((f - o + 512) * 32), 0, 65535)]
        if len(arv): arv = arv[np.lexsort((arv[:, 0], arv[:, 1] // 32))]; AX += [tuple(q) for q in np.clip(np.round((arv[:, :2] - o) * 16), 0, 65535)]; AH += [tuple(q) for q in np.c_[esc(arv[:, 2], 4, 255), esc(arv[:, 3], 10, 255)]]
        for k_, v in chs: CC.append(k_); CN.append(len(v)); CV += [tuple(q) for q in np.clip(np.round((v - o) * 16), 0, 65535)]
        IND.append((ix, iz, r0, len(RA) - r0, p0, len(PN) - p0, v0, a0, len(AH) - a0, c0, len(CN) - c0, w0))
    u2 = lambda a, c=2: np.array(a, '<u2').reshape(-1, c); R_ = np.array(R_); HX, HZ, RS = ref
    hi = np.round(h * 10).astype('<i2'); hd = np.diff(hi, axis=1, prepend=0).astype('<i2')
    S = dict(indice=np.array(IND, '<i4').tobytes(), ret_x=R_[:, 0].astype('<u2').tobytes(), ret_z=R_[:, 1].astype('<u2').tobytes(), ret_w=R_[:, 2].astype('u1').tobytes(), ret_l=R_[:, 3].astype('u1').tobytes(), ret_ang=np.array(RA, 'u1').tobytes(), ret_alt=np.array(RH, 'u1')[:, 0].tobytes(), ret_tipo=np.array(RH, 'u1')[:, 1].tobytes(),
             pol_n=np.array(PN, '<u2').tobytes(), pol_alt=np.array(PH, 'u1')[:, 0].tobytes(), pol_tipo=np.array(PH, 'u1')[:, 1].tobytes(), pol_v=u2(PV).tobytes(), arv_v=u2(AX).tobytes(), arv_alt=np.array(AH, 'u1')[:, 0].tobytes(), arv_raio=np.array(AH, 'u1')[:, 1].tobytes(),
             chao_classe=np.array(CC, 'u1').tobytes(), chao_n=np.array(CN, '<u2').tobytes(), chao_v=u2(CV).tobytes(), relevo=hd.tobytes())
    # desenho simples da cidade, para o mapa visto de longe: triângulos prontos
    T = {}; fora = box(*area.buffer(2600).bounds)
    for k_, tol, mi in (('agua', 7., 900), ('verde', 14., 9000), ('mangue', 14., 9000), ('areia', 5., 1500)):
        v = []
        for p in partes(U[k_].intersection(fora).simplify(tol).buffer(0)):
            if p.area > mi: v.append(shapely.get_coordinates(shapely.constrained_delaunay_triangles(p)).reshape(-1, 4, 2)[:, :3].reshape(-1, 2))
        T[k_] = np.concatenate(v) if v else np.zeros((0, 2)); S['mapa_' + k_] = np.round(T[k_]).astype('<f4').tobytes()
    lim = [np.round(np.asarray(q.exterior.coords)).astype(int).tolist() for q in partes(area.simplify(18))]; S['limite'] = json.dumps(lim).encode()
    diz('retângulos', len(RA), 'contornos', len(PN), 'árvores', len(AH), 'chão', len(CN), 'triângulos do mapa', {k_: len(v) // 3 for k_, v in T.items()}); return S, dict(relevo=[HX, HZ, RS, h.shape[1], h.shape[0]], chao=CHAO)

def aperta(t):
    import brotli; k, b = t; return k, brotli.compress(b, quality=11, lgwin=24), len(b)
def grava(S, meta, arq):
    with mp.Pool(4) as P: R = P.map(aperta, S.items(), chunksize=1)
    sec = {}; corpo = b''
    for k, c, n in R: sec[k] = [len(corpo), len(c), n]; corpo += c
    meta = dict(meta, secoes=sec); j = json.dumps(meta, ensure_ascii=False, separators=(',', ':')).encode()
    with open(arq, 'wb') as f: f.write(b'FKCD' + struct.pack('<I', len(j)) + j + corpo)
    for k, c, n in sorted(R, key=lambda t: -len(t[1]))[:14]: print(f'   {k:16s} {n / 1e3:9.0f} KB -> {len(c) / 1e3:8.0f} KB')
    diz(arq, round(os.path.getsize(arq) / 1e6, 2), 'MB')

if __name__ == '__main__':
    oque = sys.argv[1] if len(sys.argv) > 1 else 'tudo'; cid, area, bai = limites(); diz('limites', [n for n, _ in cid], len(bai), 'bairros'); S = {}; meta = dict(versao=1, origem=O, kx=KX, ky=KY, tam=TAM)
    if oque in ('ruas', 'tudo'): S.update(grava_ruas(ruas(cid, area, bai)))
    if oque in ('quadras', 'tudo'): q, m = quadras(area); S.update(q); meta.update(m)
    grava(S, meta, f'{DEST}/dados/cidade.bin' if oque == 'tudo' else f'{RAW}/teste_{oque}.bin')
