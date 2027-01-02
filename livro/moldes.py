"""Peças de página: medidas em mm numa página de 300 x 220. col()/larg() dão a grade de 12 colunas."""
import os, math, json, hashlib, struct, html
import numpy as np
from PIL import Image, ImageOps
AQ = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(AQ); ARQ = AQ + '/arquivo'; CACHE = AQ + '/.cache'; os.makedirs(CACHE, exist_ok=True)
AZUL, NOITE, OURO, BRASA, VERM, VERDE, TINTA = '#1d5fd0', '#0f1f57', '#ffd21a', '#ff7a1a', '#e4262c', '#14803a', '#0a1030'
FREVO = ['#e4262c', '#ffd21a', '#1f64d6', '#1fa34a']
col = lambda c: 16 + c * 22.75
larg = lambda n: n * 22.75 - 5
n2 = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')
usadas = set()

def acha(f):
    for p in (f, ARQ + '/' + f, RAIZ + '/' + f):
        if os.path.exists(p): return p
    raise SystemExit(f'imagem não encontrada: {f}')
def prepara(f, w, h, corte=None, foco=(.5, .5), dpi=230, q=86):
    """recorta na proporção pedida, reduz para impressão e guarda em .cache; nunca amplia"""
    p = acha(f); 
    if os.path.dirname(os.path.abspath(p)) == ARQ: usadas.add(os.path.basename(p))
    chave = hashlib.md5(f'{p}{os.path.getmtime(p)}{os.path.getsize(p)}{w}{h}{corte}{foco}{dpi}{q}'.encode()).hexdigest()[:16]
    im = None; alfa = False
    for e in ('jpg', 'png'):
        if os.path.exists(f'{CACHE}/{chave}.{e}'): return f'.cache/{chave}.{e}'
    im = Image.open(p); alfa = im.mode in ('RGBA', 'LA', 'P') and im.convert('RGBA').getextrema()[3][0] < 250; im = im.convert('RGBA' if alfa else 'RGB')
    if corte: W, H = im.size; im = im.crop((int(corte[0] * W), int(corte[1] * H), int(corte[2] * W), int(corte[3] * H)))
    if h and not alfa:
        W, H = im.size; r = w / h; cw, ch = (W, W / r) if W / H < r else (H * r, H); x = (W - cw) * foco[0]; y = (H - ch) * foco[1]; im = im.crop((round(x), round(y), round(x + cw), round(y + ch)))
    alvo = int(w / 25.4 * dpi)
    if im.width > alvo: im = im.resize((alvo, round(im.height * alvo / im.width)), Image.LANCZOS)
    e = 'png' if alfa else 'jpg'; im.save(f'{CACHE}/{chave}.{e}', **({} if alfa else dict(quality=q, optimize=True))); return f'.cache/{chave}.{e}'
def razao(f, corte=None):
    W, H = Image.open(acha(f)).size
    return W / H if not corte else W * (corte[2] - corte[0]) / (H * (corte[3] - corte[1]))
def est(x, y, w, h=None): return f'left:{n2(x)}mm;top:{n2(y)}mm;width:{n2(w)}mm' + (f';height:{n2(h)}mm' if h else '')
def f(arq, x, y, w, h=None, corte=None, foco=(.5, .5), fundo=False, inc=0, st='', q=86, alt=''):
    """fotografia; inc = inclinação das bordas laterais, em mm"""
    if h is None: h = w / razao(arq, corte)
    clip = f';clip-path:polygon({n2(inc)}mm 0,100% 0,calc(100% - {n2(inc)}mm) 100%,0 100%)' if inc else ''
    return f'<div class="f" {"data-fundo=1" if fundo else ""} style="{est(x, y, w, h)}{clip};{st}"><img src="{prepara(arq, w, h, corte, foco, q=q)}" alt="{html.escape(alt)}"></div>'
def t(x, y, w, dentro, cls='', st='', sobre=False, livre=False): return f'<div class="t {cls}" {"data-sobre=1" if sobre else ""} {"data-livre=1" if livre else ""} style="{est(x, y, w)};{st}">{dentro}</div>'
def ps(s): return ''.join(f'<p>{q.strip()}</p>' for q in s.strip().split('\n\n'))
def leg(x, y, w, s, **k): return t(x, y, w, s, 'leg', **k)
def fl(arq, x, y, w, h, legenda, **k): return f(arq, x, y, w, h, **k) + leg(x, y + (h or w / razao(arq, k.get('corte'))) + 1.8, w, legenda)
def bloco(x, y, w, h, cor, inc=0):
    clip = f';clip-path:polygon({n2(inc)}mm 0,100% 0,calc(100% - {n2(inc)}mm) 100%,0 100%)' if inc else ''
    return f'<div class="d" style="{est(x, y, w, h)};background:{cor}{clip}"></div>'
def placa(s, cor=VERM, st=''): return f'<span class="pl{" o" if cor == OURO else ""}" style="--c:{cor};{st}">{s}</span>'
def svg(x, y, w, h, dentro, vb=None, st=''): return f'<svg class="d" style="{est(x, y, w, h)};{st}" viewBox="{vb or f"0 0 {n2(w)} {n2(h)}"}">{dentro}</svg>'

def sombrinha(cx, cy, r, cores=FREVO, giro=0, miolo='#fff', op=1):
    """a sombrinha do ícone do jogo: oito gomos com a borda recortada"""
    o = ''
    for k in range(8):
        a0, a1 = (math.radians(giro + k * 45 - 90 + d) for d in (0, 45)); am = (a0 + a1) / 2
        x0, y0, x1, y1 = cx + r * math.cos(a0), cy + r * math.sin(a0), cx + r * math.cos(a1), cy + r * math.sin(a1); q = r * .66
        o += f'<path d="M{n2(cx)} {n2(cy)}L{n2(x0)} {n2(y0)}Q{n2(cx + q * math.cos(am))} {n2(cy + q * math.sin(am))} {n2(x1)} {n2(y1)}Z" fill="{cores[k % len(cores)]}"/>'
    return f'<g opacity="{op}">{o}<circle cx="{n2(cx)}" cy="{n2(cy)}" r="{n2(r * .045)}" fill="{miolo}"/></g>'
def bandeirolas(x0, y0, x1, y1, queda=10, n=26, t_=5.2):
    o = ''; P = [(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + queda * 4 * u * (1 - u)) for u in np.linspace(0, 1, n * 2 + 1)]
    o += '<polyline points="' + ' '.join(f'{n2(a)},{n2(b)}' for a, b in P) + '" fill="none" stroke="#fff" stroke-width=".35"/>'
    for k in range(n): (a, b), (c, d) = P[2 * k], P[2 * k + 1]; o += f'<path d="M{n2(a)} {n2(b)}L{n2(c)} {n2(d)}L{n2((a + c) / 2)} {n2((b + d) / 2 + t_)}Z" fill="{FREVO[k % 4]}"/>'
    return o

# ------------------------------------------------------------------ mapas em vetor, dos mesmos dados que o jogo usa
def pista(k): return json.load(open(f'{RAIZ}/dados/pista_{k}.json', encoding='utf8'))
def linha(P, fx): return ' '.join(f'{n2(a)},{n2(b)}' for a, b in (fx(*p[:2]) for p in P))
def marcos_da(k): return sorted(pista(k)['marcos'], key=lambda q: q['s'])
def mapa_pista(k, x, y, w, h, traco=2.2):
    J = pista(k); X, Z = np.array(J['x']), np.array(J['z']); mg = 14; e = min((w - 2 * mg) / np.ptp(X), (h - 2 * mg) / np.ptp(Z)); cx, cz = (X.min() + X.max()) / 2, (Z.min() + Z.max()) / 2
    fx = lambda a, b: ((a - cx) * e + w / 2, (b - cz) * e + h / 2); o = f'<rect width="{w}" height="{h}" fill="#eef1f8"/>'
    for a in J['agua']: o += f'<polygon points="{linha(a, fx)}" fill="#a9cdf2"/>'
    for a in J['ilhas']: o += f'<polygon points="{linha(a, fx)}" fill="#eef1f8"/>'
    for a in J['mapa']: o += f'<polyline points="{linha(a, fx)}" fill="none" stroke="#fff" stroke-width=".9" stroke-linecap="round"/>'
    L = linha(list(zip(X, Z)) + ([(X[0], Z[0])] if J['fechado'] else []), fx)
    o += f'<polyline points="{L}" fill="none" stroke="{TINTA}" stroke-width="{traco + 1.3}" stroke-linejoin="round" stroke-linecap="round"/><polyline points="{L}" fill="none" stroke="{OURO}" stroke-width="{traco}" stroke-linejoin="round" stroke-linecap="round"/>'
    i0 = int(J['largada'] / J['passo']); a = fx(X[i0], Z[i0]); b = fx(X[i0 + 3], Z[i0 + 3]); g = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    o += f'<g transform="translate({n2(a[0])} {n2(a[1])}) rotate({n2(g)})"><path d="M-1.6 -3L4.4 0L-1.6 3Z" fill="{VERDE}" stroke="#fff" stroke-width=".6"/></g>'
    M = marcos_da(k); pos = []
    for n, q in enumerate(M):      # número do lado do marco, afastado do traçado e dos vizinhos
        i = int(q['s'] / J['passo']) % len(X); a = np.array(fx(X[i], Z[i])); p = np.array(fx(q['x'], q['z'])); i2 = (i + 2) % len(X); tg = np.array(fx(X[i2], Z[i2])) - a; nn = np.array([-tg[1], tg[0]]); nn = nn / (np.hypot(*nn) + 1e-6); sg = 1 if (p - a) @ nn >= 0 else -1; melhor = None
        for d in (6, 8.5, 11, 14):
            for s2 in (sg, -sg):
                for des in (0, 3, -3, 6, -6):
                    c = a + nn * s2 * d + tg / (np.hypot(*tg) + 1e-6) * des; dm = min([np.hypot(*(c - r)) for r in pos] or [99]); dl = min(np.hypot(*(np.array(fx(X[j], Z[j])) - c)) for j in range(0, len(X), 3))
                    if not (4 < c[0] < w - 4 and 4 < c[1] < h - 4): continue
                    nota = d + abs(des) * .7 + (0 if s2 == sg else 3) + max(0, 5.8 - dm) * 9 + max(0, 4.6 - dl) * 7
                    if melhor is None or nota < melhor[0]: melhor = (nota, c)
        c = melhor[1]; pos.append(c); o += f'<line x1="{n2(a[0])}" y1="{n2(a[1])}" x2="{n2(c[0])}" y2="{n2(c[1])}" stroke="{TINTA}" stroke-width=".35"/><circle cx="{n2(a[0])}" cy="{n2(a[1])}" r=".75" fill="{TINTA}"/><circle cx="{n2(c[0])}" cy="{n2(c[1])}" r="2.6" fill="{VERM}" stroke="#fff" stroke-width=".4"/><text x="{n2(c[0])}" y="{n2(c[1] + 1.05)}" font-size="3" fill="#fff" text-anchor="middle">{n + 1}</text>'
    m = next(v for v in (100, 200, 500, 1000, 2000) if v * e > 14); o += f'<path d="M6 {n2(h - 6)}h{n2(m * e)}M6 {n2(h - 7.2)}v2.4M{n2(6 + m * e)} {n2(h - 7.2)}v2.4" stroke="{TINTA}" stroke-width=".5"/><text x="{n2(8 + m * e)}" y="{n2(h - 4.9)}" font-size="3.2" fill="{TINTA}">{m if m < 1000 else m // 1000} {"m" if m < 1000 else "km"}</text>'
    return svg(x, y, w, h, o)
def perfil(k, x, y, w, h, cor=TINTA):
    """altura da rua ao longo do circuito; exagero vertical para caber"""
    J = pista(k); Y = np.array(J['y']); Y = Y - Y.min(); s = np.linspace(0, w, len(Y)); e = (h - 7) / Y.max(); P = ' '.join(f'{n2(a)},{n2(h - 5 - b * e)}' for a, b in zip(s[::4], Y[::4])); i = int(Y.argmax()); xi = min(max(s[i], 8), w - 8)
    return svg(x, y, w, h, f'<polygon points="0,{h - 5} {P} {w},{h - 5}" fill="{OURO}"/><polyline points="{P}" fill="none" stroke="{cor}" stroke-width=".6"/><text x="0" y="{h - .6}" font-size="3.2" fill="{cor}">Largada</text><text x="{w}" y="{h - .6}" font-size="3.2" text-anchor="end" fill="{cor}">{f"{J["comprimento"] / 1000:.1f}".replace(".", ",")} km</text><text x="{n2(xi)}" y="{h - .6}" font-size="3.2" text-anchor="middle" fill="{cor}">{Y.max():.0f} m acima do ponto mais baixo</text>' if .28 * w < xi < .72 * w else f'<polygon points="0,{h - 5} {P} {w},{h - 5}" fill="{OURO}"/><polyline points="{P}" fill="none" stroke="{cor}" stroke-width=".6"/><text x="0" y="{h - .6}" font-size="3.2" fill="{cor}">{Y.max():.0f} m entre o ponto mais baixo e o mais alto</text>')
CIRC = dict(recife_antigo=('Marco Zero', '#e4262c'), pontes=('Pontes do Capibaribe', '#8a2be2'), via_mangue=('Via Mangue', '#14803a'), boa_viagem=('Orla de Boa Viagem', '#ff7a1a'), olinda=('Ladeiras de Olinda', '#d6249a'), travessia=('Travessia', '#0f1f57'),
            retornos=('Volta do Mangue', '#0a8f8f'), jaqueira=('Volta da Jaqueira', '#5a9e1a'), casa_forte=('Casa Forte e Poço', '#a8551e'), derby=('Boa Vista ao Derby', '#c2185b'), bairro_novo=('Bairro Novo', '#1976d2'), ladeira_se=('Ladeira da Sé', '#c2410c'),
            caxanga=('Avenida Caxangá', '#b3261e'), agamenon=('Avenida Agamenon', '#4b3fb5'), universitaria=('Cidade Universitária', '#2e7d32'), apipucos=('Açude de Apipucos', '#00838f'), teimosa=('Brasília Teimosa', '#c56a00'),
            ilha=('Ilha do Porto Digital', '#b8860b'), treze_maio=('Parque 13 de Maio', '#1f8f5f'), rosa_silva=('Rosa e Silva', '#7b1fa2'), novo_cais=('Novo Cais', '#0277bd'), santo_amaro=('Alamedas de Santo Amaro', '#455a64'))
RETAS = ('caxanga', 'agamenon', 'universitaria', 'apipucos', 'teimosa')
CORACAO = ('ilha', 'treze_maio', 'rosa_silva', 'novo_cais', 'santo_amaro')
NOVAS = ('retornos', 'jaqueira', 'casa_forte', 'derby', 'bairro_novo', 'ladeira_se')
def mapa_geral(x, y, w, h, desvio=0):
    J = json.load(open(RAIZ + '/dados/mapa_geral.json')); A = np.concatenate([np.array(v) for v in J['circuitos'].values()]); a0, b0 = A.min(0) - [1900, 700]; a1, b1 = A.max(0) + [1900, 700]; e = min(w / (a1 - a0), h / (b1 - b0)); cx, cy = (a0 + a1) / 2, (b0 + b1) / 2 + 220
    fx = lambda a, b: ((a - cx) * e + w / 2 + desvio, (b - cy) * e + h / 2); o = f'<rect width="{w}" height="{h}" fill="#a9cdf2"/>'
    for a in J['terra']: o += f'<polygon points="{linha(a, fx)}" fill="#fff"/>'
    for a in J['furos']: o += f'<polygon points="{linha(a, fx)}" fill="#a9cdf2"/>'
    lado = dict(recife_antigo=(1, -1), pontes=(-1, 0), via_mangue=(-1, 0), boa_viagem=(1, 0), olinda=(-1, -1), travessia=(1, 0), jaqueira=(1, -1), casa_forte=(-1, 0), derby=(-1, 0), bairro_novo=(-1, 0), ladeira_se=(1, 0), caxanga=(-1, 0), agamenon=(1, -1), universitaria=(1, 0), apipucos=(-1, -1), teimosa=(1, 0), ilha=(1, -1), treze_maio=(-1, -1), rosa_silva=(-1, 0), novo_cais=(-1, 0), santo_amaro=(1, -1))
    for k in RETAS + CORACAO + ('travessia', 'pontes', 'recife_antigo', 'via_mangue', 'boa_viagem', 'olinda', 'jaqueira', 'casa_forte', 'derby', 'bairro_novo', 'ladeira_se'):      # a Volta do Mangue corre em cima da Via Mangue
        P = J['circuitos'][k]; c = CIRC[k][1]; o += f'<polyline points="{linha(P + ([P[0]] if k not in ("travessia", "via_mangue", "derby", "rosa_silva") else []), fx)}" fill="none" stroke="{c}" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round"/>'
        Q = np.array([fx(*q) for q in P]); s, v = lado[k]; m = Q[len(Q) // 2] if k in ('travessia', 'via_mangue') else Q[Q[:, 0].argmax() if s > 0 else Q[:, 0].argmin()]; tx, ty = m[0] + s * 5.2, m[1] + (4 if k == 'recife_antigo' else -3 if v else 0)
        if k == 'casa_forte': tx, ty = Q[:, 0].mean(), Q[:, 1].min() - 4.6
        if k == 'caxanga': tx, ty = Q[:, 0].mean() - 3, Q[:, 1].max() + 3.2
        o += f'<circle cx="{n2(tx)}" cy="{n2(ty)}" r="3.7" fill="{c}" stroke="#fff" stroke-width=".7"/><text x="{n2(tx)}" y="{n2(ty + 1.55)}" font-size="4.5" font-weight="700" text-anchor="middle" fill="#fff">{list(CIRC).index(k) + 1}</text>'
    return svg(x, y, w, h, o)

# ------------------------------------------------------------------ céus HDR revelados
def le_hdr(p):
    b = open(p, 'rb').read(); i = b.index(b'\n\n') + 2; j = b.index(b'\n', i); q = b[i:j].split(); H, W = int(q[1]), int(q[3]); d = b[j + 1:]
    a = np.zeros((H, W, 4), 'f4'); p_ = 0; crua = d[:2] != b'\x02\x02'
    if crua: a[:] = np.frombuffer(d[:W * H * 4], 'u1').reshape(H, W, 4)
    else:
        for y in range(H):        # linhas comprimidas por repetição (RLE do formato Radiance)
            p_ += 4
            for c in range(4):
                x = 0
                while x < W:
                    q = d[p_]
                    if q > 128: a[y, x:x + q - 128, c] = d[p_ + 1]; x += q - 128; p_ += 2
                    else: a[y, x:x + q, c] = np.frombuffer(d, 'u1', q, p_ + 1); x += q; p_ += q + 1
    return a[..., :3] * np.exp2(a[..., 3:] - 136)
def ceu(k, x, y, w, h, el=(-1, 36)):
    p = f'{RAIZ}/texturas/ceus/{k}.hdr'; s = f'{CACHE}/ceu3_{k}_{int(os.path.getmtime(p))}_{el[0]}_{el[1]}.jpg'
    if not os.path.exists(s):
        a = le_hdr(p); H = a.shape[0]; y0, y1 = (int((90 - v) / 94 * H) for v in (el[1], el[0])); a = a[y0:y1]; lum = a @ [.2126, .7152, .0722]; a = a * (.60 / np.median(lum) if k != 'pontes' else .10 / np.median(lum)); a = a * (1 + a / 9) / (1 + a); Image.fromarray((np.clip(a, 0, 1) ** (1 / 2.2) * 255).astype('u1')).save(s, quality=90)
    return f(s, x, y, w, h)

# ------------------------------------------------------------------ itens: o próprio modelo do jogo, desenhado aqui
def item(nome, lado=560, giro=28, sobe=20):
    import struct
    p = f'{RAIZ}/modelos/item_{nome}.glb'; s = f'{CACHE}/item_{nome}_{int(os.path.getmtime(p))}_{lado}_{giro}_{sobe}.png'
    if os.path.exists(s): return s
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; J = json.loads(b[20:20 + n]); bb = b[28 + n:]; T = {5126: 'f4', 5121: 'u1', 5123: 'u2', 5125: 'u4'}; K = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)
    def ac(i): A = J['accessors'][i]; V = J['bufferViews'][A['bufferView']]; k = K[A['type']]; return np.frombuffer(bb, T[A['componentType']], A['count'] * k, V.get('byteOffset', 0) + A.get('byteOffset', 0)).reshape(-1, k)
    P, N, C, I, B, o = [], [], [], [], [], 0
    for pr in J['meshes'][0]['primitives']:
        q = pr['attributes']; v = ac(q['POSITION']); m = J['materials'][pr['material']]; P.append(v); N.append(ac(q['NORMAL'])); C.append(ac(q['COLOR_0'])[:, :3] / 255. * np.array(m['pbrMetallicRoughness'].get('baseColorFactor', [1, 1, 1, 1])[:3])); I.append(ac(pr['indices']).reshape(-1, 3).astype(int) + o); B.append(np.full(len(v), .9 if m['name'] in ('brilho', 'metal', 'ouro', 'plastico', 'pintura') else .25)); o += len(v)
    P, N, C, B, I = (np.concatenate(z) for z in (P, N, C, B, I)); g, e = math.radians(giro), math.radians(sobe); R = np.array([[1, 0, 0], [0, math.cos(e), -math.sin(e)], [0, math.sin(e), math.cos(e)]]) @ np.array([[math.cos(g), 0, math.sin(g)], [0, 1, 0], [-math.sin(g), 0, math.cos(g)]])
    P = P @ R.T; N = N @ R.T; L = lado * 2; a0, a1 = P.min(0), P.max(0); es = L * .94 / max((a1 - a0)[:2]); S = np.c_[(P[:, 0] - (a0 + a1)[0] / 2) * es + L / 2, L / 2 - (P[:, 1] - (a0 + a1)[1] / 2) * es, P[:, 2]]
    Z = np.full((L, L), -1e9, 'f4'); G = np.zeros((L, L, 7), 'f4'); A = np.c_[N, C, B]
    for tr in I:
        q = S[tr]; x0, y0 = np.floor(q[:, :2].min(0)).astype(int).clip(0, L - 1); x1, y1 = np.ceil(q[:, :2].max(0)).astype(int).clip(0, L - 1) + 1; de = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(de) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5); u = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / de; v = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / de; w = 1 - u - v
        z = u * q[0, 2] + v * q[1, 2] + w * q[2, 2]; ok = (u >= -1e-4) & (v >= -1e-4) & (w >= -1e-4) & (z > Z[y0:y1, x0:x1])
        if ok.any(): Z[y0:y1, x0:x1][ok] = z[ok]; G[y0:y1, x0:x1][ok] = (np.c_[u[ok], v[ok], w[ok]] @ A[tr])
    n_ = G[..., :3]; n_ = n_ / np.maximum(np.linalg.norm(n_, axis=2, keepdims=True), 1e-6); n_ = np.where(n_[..., 2:] < 0, -n_, n_); un = lambda *v: np.array(v) / np.linalg.norm(v); d1 = np.clip(n_ @ un(-.5, .75, .65), 0, 1); d2 = np.clip(n_ @ un(.8, .1, .4), 0, 1); h_ = np.clip(n_ @ un(-.27, .4, .9), 0, 1) ** 60; lin_ = G[..., 3:6] ** 2.2
    luz = (.30 + .22 * n_[..., 1:2] + .95 * d1[..., None] + .22 * d2[..., None]); cor = lin_ * luz + (h_ * G[..., 6] * .55)[..., None] + ((1 - n_[..., 2]) ** 4 * .10)[..., None]; im = np.dstack([np.clip(cor, 0, 1) ** (1 / 2.2), Z > -1e8]); Image.fromarray((im * 255).astype('u1'), 'RGBA').resize((lado, lado), Image.LANCZOS).save(s); return s

# ------------------------------------------------------------------ mundo aberto: o mesmo mapa de meio metro que o jogo consulta
def livre(k):
    import base64, io
    J = json.load(open(f'{RAIZ}/dados/livre_{k}.json', encoding='utf8')); return J, np.array(Image.open(io.BytesIO(base64.b64decode(J['mapa']))).convert('RGB'))
CHAO_CORES = {0: '#ffffff', 1: '#ffe48a', 2: '#7cc48a', 3: '#f6c65b', 5: '#a9cdf2'}      # rua, calçada, grama, praça, água
def mapa_livre(k, amplia=1, janela=None):
    """cor por tipo de chão; o que é sólido fica escuro. janela = (x0, y0, x1, y1) em pontos do mapa"""
    p = f'{RAIZ}/dados/livre_{k}.json'; s = f'{CACHE}/livre3_{k}_{int(os.path.getmtime(p))}_{amplia}_{"_".join(map(str, janela or ()))}.png'
    if os.path.exists(s): return s
    J, M = livre(k); hx = lambda c: [int(c[i:i + 2], 16) for i in (1, 3, 5)]; tipo = M[..., 1] & 15; o = np.zeros(M.shape, 'u1')
    for v, c in CHAO_CORES.items(): o[tipo == v] = hx(c)
    o[(M[..., 0] < 128) & (tipo != 5)] = hx('#24366f'); fora = (M[..., 2] < 128) & (tipo != 5) & (M[..., 0] >= 128); o[fora] = hx('#5b6ba6')      # onde o kart não chega
    if janela: o = o[janela[1]:janela[3], janela[0]:janela[2]]
    im = Image.fromarray(o); im = im.resize((im.width * amplia, im.height * amplia), Image.NEAREST) if amplia > 1 else im; im.save(s); return s

# ------------------------------------------------------------------ a cidade inteira: as ruas do arquivo que o próprio jogo consulta
CID = (-34.92, -8.05); CID_K = (111320 * math.cos(math.radians(CID[1])), 110574.)      # a mesma origem de tools/14_cidade.py
def na_cidade(k):
    """o traçado de uma pista em metros do mapa da cidade"""
    import sys; sys.path.insert(0, RAIZ + '/tools') if RAIZ + '/tools' not in sys.path else None
    import rotas
    lo, la = rotas.PISTAS[k]['origem']; kx = 111320 * math.cos(math.radians(la)); G = pista(k); return [(((lo + x / kx) - CID[0]) * CID_K[0], -((la - z / CID_K[1]) - CID[1]) * CID_K[1]) for x, z in zip(G['x'], G['z'])]
def mapa_ruas(cx, cz, alto_m, W, H, nome='mapa_das_ruas.jpg'):
    """Todas as ruas do Recife e de Olinda, lidas de dados/cidade.bin; (cx, cz) é o meio do quadro e alto_m a altura dele, em metros. Desenhado uma vez (pede brotli) e guardado em livro/arquivo: apague o arquivo para refazer."""
    if os.path.exists(f'{ARQ}/{nome}'): return nome
    import brotli
    from PIL import ImageDraw
    b = open(RAIZ + '/dados/cidade.bin', 'rb').read(); n = struct.unpack('<I', b[4:8])[0]; M = json.loads(b[8:8 + n]); S = lambda k, d: np.frombuffer(brotli.decompress(b[8 + n + int(M['secoes'][k][0]):8 + n + int(M['secoes'][k][0]) + int(M['secoes'][k][1])]), d)
    V = S('vertices', '<f4').reshape(-1, 2); I = S('trecho_ini', '<i4'); C = S('trecho_classe', 'u1'); K = S('trecho_marca', 'u1'); Q = S('indice', '<i4').reshape(-1, 12); cc, cn, cv = S('chao_classe', 'u1'), S('chao_n', '<u2'), S('chao_v', '<u2').reshape(-1, 2)
    e = H * 2 / alto_m; fx = lambda p: [tuple(q) for q in (p - np.array([cx, cz])) * e + np.array([W, H])]; im = Image.new('RGB', (W * 2, H * 2), NOITE); d = ImageDraw.Draw(im); T = M['tam']; COR = {'agua': '#2f74d8', 'mangue': '#1d5a55', 'areia': '#d9c690', 'verde': '#1a4560', 'praca': '#1f6a55', 'campo': '#1a4560', 'cemiterio': '#1a4560'}; mar = {}
    for L in Q:
        v = L[11]; a = 0.
        for i in range(L[9], L[9] + L[10]):
            p = cv[v:v + cn[i]] / 16. + np.array([L[0], L[1]]) * T; v += cn[i]; k = M['chao'][cc[i]]
            if k == 'agua': a += abs(np.dot(p[:, 0] - p[0, 0], np.roll(p[:, 1], 1)) - np.dot(p[:, 1], np.roll(p[:, 0] - p[0, 0], 1))) / 2
            if len(p) > 2: d.polygon(fx(p), fill=COR[k])
        mar.setdefault(int(L[1]), {})[int(L[0])] = a > .97 * T * T
    for z, q in mar.items():      # o mapa acaba no mar aberto: a cor segue até a margem da página
        x = max(q)
        if q[x]:
            while q.get(x - 1): x -= 1
            (x0, y0), (_, y1) = fx(np.array([[x, z], [x, z + 1]]) * T); d.rectangle((min(x0, W * 2) - 1, y0 - 1, W * 2, y1 + 1), fill=COR['agua'])
    for de, ate, larg_, cor in ((6, 9, 1, '#7f93d6'), (4, 6, 2, '#b9c7f2'), (3, 4, 3, '#ffffff'), (0, 3, 5, OURO)):
        for i in np.nonzero((C >= de) & (C < ate) & (K & 8 > 0))[0]: d.line(fx(V[I[i]:I[i + 1]]), fill=cor, width=larg_, joint='curve')
    im.resize((W, H), Image.LANCZOS).save(f'{ARQ}/{nome}', quality=88, optimize=True); return nome

# ------------------------------------------------------------------ um piloto esculpido, desenhado aqui a partir do modelo do jogo
def escultura(arq, partes=None, giro=180, sobe=8, lado=1000, enq=None):
    """partes = nomes dos nós que entram; enq = (cx, cy, altura) do quadro, em metros, já girado. Luz de cima à esquerda, com sombra própria"""
    p = f'{RAIZ}/modelos/{arq}.glb'; s = f'{CACHE}/esc3_{arq}_{int(os.path.getmtime(p))}_{hashlib.md5(repr((partes, giro, sobe, lado, enq)).encode()).hexdigest()[:10]}.png'
    if os.path.exists(s): return s
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; J = json.loads(b[20:20 + n]); bb = b[28 + n:]; T = {5120: 'i1', 5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; K = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)
    def ac(i):
        A = J['accessors'][i]; V = J['bufferViews'][A['bufferView']]; k = K[A['type']]; dt = np.dtype(T[A['componentType']]); tam = dt.itemsize * k; ps_ = V.get('byteStride') or tam; o = V.get('byteOffset', 0) + A.get('byteOffset', 0)
        return np.lib.stride_tricks.as_strided(np.frombuffer(bb, 'u1', ps_ * (A['count'] - 1) + tam, o), (A['count'], tam), (ps_, 1)).copy().view(dt).reshape(-1, k)
    P, N, C, B, I, o = [], [], [], [], [], 0; LUS = dict(lataria=.7, metal=.8, olho=1., brilho=.8, farol=.8, lanterna=.6, pele=.16, borracha=.12, couro=.2, plastico=.4)
    for nd in J['nodes']:
        if partes and nd['name'] not in partes: continue
        for pr in J['meshes'][nd['mesh']]['primitives']:
            q = pr['attributes']; v = ac(q['POSITION']) + np.array(nd.get('translation', (0, 0, 0))); P.append(v); N.append(ac(q['NORMAL']) / 127.); C.append(ac(q['COLOR_0'])[:, :3] / 255.); B.append(np.full(len(v), LUS.get(J['materials'][pr['material']]['name'], .05))); I.append(ac(pr['indices']).reshape(-1, 3).astype(int) + o); o += len(v)
    P, N, C, B, I = (np.concatenate(z) for z in (P, N, C, B, I)); g, e = math.radians(giro), math.radians(sobe)
    R = np.array([[1, 0, 0], [0, math.cos(e), -math.sin(e)], [0, math.sin(e), math.cos(e)]]) @ np.array([[math.cos(g), 0, math.sin(g)], [0, 1, 0], [-math.sin(g), 0, math.cos(g)]]); P = P @ R.T; N = N @ R.T
    if enq is None: a0, a1 = P.min(0), P.max(0); enq = ((a0 + a1)[0] / 2, (a0 + a1)[1] / 2, max((a1 - a0)[:2]) * 1.06)
    def varre(Q, L, es, cx, cy, attr=None):
        S = np.c_[(Q[:, 0] - cx) * es + L / 2, L / 2 - (Q[:, 1] - cy) * es, Q[:, 2]]; Z = np.full((L, L), -1e9, 'f4'); G = np.zeros((L, L, attr.shape[1]), 'f4') if attr is not None else None
        for tr in I:
            q = S[tr]; x0, y0 = np.maximum(np.floor(q[:, :2].min(0)).astype(int), 0); x1, y1 = np.minimum(np.ceil(q[:, :2].max(0)).astype(int) + 1, L)
            if x1 <= x0 or y1 <= y0: continue
            de = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
            if abs(de) < 1e-9: continue
            X = np.arange(x0, x1) + .5; Y = (np.arange(y0, y1) + .5)[:, None]; u = ((q[1, 1] - q[2, 1]) * (X - q[2, 0]) + (q[2, 0] - q[1, 0]) * (Y - q[2, 1])) / de; v = ((q[2, 1] - q[0, 1]) * (X - q[2, 0]) + (q[0, 0] - q[2, 0]) * (Y - q[2, 1])) / de; w = 1 - u - v
            z = u * q[0, 2] + v * q[1, 2] + w * q[2, 2]; ok = (u >= -1e-4) & (v >= -1e-4) & (w >= -1e-4) & (z > Z[y0:y1, x0:x1])
            if ok.any():
                Z[y0:y1, x0:x1][ok] = z[ok]
                if G is not None: G[y0:y1, x0:x1][ok] = np.c_[u[ok], v[ok], w[ok]] @ attr[tr]
        return Z, G
    L = lado * 2; es = L / enq[2]; Z, G = varre(P, L, es, enq[0], enq[1], np.c_[N, C, B, P]); M = Z > -1e8; un = lambda *v: np.array(v) / np.linalg.norm(v); n_ = G[..., :3]; n_ = n_ / np.maximum(np.linalg.norm(n_, axis=2, keepdims=True), 1e-6); n_ = np.where(n_[..., 2:] < 0, -n_, n_)
    l1 = un(-.55, .72, .62); ax = un(*np.cross([0, 1, 0], l1)); ay = np.cross(l1, ax); RL = np.array([ax, ay, l1]); PL = P @ RL.T; a0, a1 = PL.min(0), PL.max(0); LS = 1400; eS = LS / (max((a1 - a0)[:2]) * 1.05); cS = (a0 + a1) / 2; ZS, _ = varre(PL, LS, eS, cS[0], cS[1])
    W = (G[..., 7:10] + n_ * .006) @ RL.T; u0 = ((W[..., 0] - cS[0]) * eS + LS / 2); v0 = (LS / 2 - (W[..., 1] - cS[1]) * eS); som_ = np.zeros((L, L)); passos = [(a, c) for a in (-6, -3, 0, 3, 6) for c in (-6, -3, 0, 3, 6)]      # sombra de borda macia
    for a, c in passos: som_ += ZS[np.clip(v0 + c, 0, LS - 1).astype(int), np.clip(u0 + a, 0, LS - 1).astype(int)] < W[..., 2] + .012
    som_ /= len(passos); Zc = np.where(M, Z, -9); oc = np.zeros((L, L)); rr = [(r, k * math.pi / 6 + r) for r in (.010, .022, .045, .08) for k in range(12)]      # frestas: vizinho mais perto da câmera tampa a luz do céu
    for r, k in rr: d = np.roll(Zc, (int(r * es * math.sin(k)), int(r * es * math.cos(k))), (0, 1)) - Zc; oc += np.clip(d / r - .15, 0, 1) * (d < r * 4)
    oc = 1 - .85 * oc / len(rr); d1 = np.clip(n_ @ l1, 0, 1) * som_; d2 = np.clip(n_ @ un(.85, .25, .3), 0, 1); h_ = np.clip(n_ @ un(*(l1 + [0, 0, 1])), 0, 1) ** 50 * som_; lin_ = G[..., 3:6] ** 2.2
    ceu_ = (.34 + .20 * n_[..., 1]) * oc; cor = lin_ * (ceu_[..., None] * [.92, .98, 1.12] + d1[..., None] * [1.42, 1.32, 1.14] + (d2 * .30 * oc)[..., None]) + (h_ * G[..., 6] * .6)[..., None] + ((1 - n_[..., 2]) ** 3 * .07 * oc)[..., None]
    im = np.dstack([np.clip(cor, 0, 1) ** (1 / 2.2) * M[..., None], M]); Image.fromarray((im * 255).astype('u1'), 'RGBA').resize((lado, lado), Image.LANCZOS).save(s); return s
