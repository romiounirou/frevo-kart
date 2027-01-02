"""Tira do próprio jogo o que a página de lançamento (docs/index.html) mostra, e põe em docs/pagina/.
Uso: python3 tools/16_pagina.py [ruas] [mapa] [logo] [perfil] [rostos] [pistas] [fotos] [voz] [sons] [livro]      sem nada, faz tudo
     python3 tools/16_pagina.py giro=pasta marcos=pasta      as folhas de girar, com as fotos de testes/giro.tscn
     python3 tools/16_pagina.py filme=abertura.mp4      a cena de abertura em 720 linhas (o arquivo sai de tools/filme_abertura.sh)

Pede Pillow, brotli, shapely, scipy, fontTools, o ffmpeg e o poppler (pdftotext e pdftoppm). Os dois arquivos orla*.jpg e os de bairros/ são fotos do jogo tiradas à mão por testes/foto_cidade.tscn: a ferramenta não mexe neles."""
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

def logo():
    """a logo do jogo (scripts/des.gd, logo()) em desenho de linhas: as letras da própria fonte, com os contornos, as cores e a sombrinha, prontas para a página animar"""
    from fontTools.ttLib import TTFont
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    f = TTFont(RAIZ + '/fontes/titulo.ttf'); G = f.getGlyphSet(); M = f.getBestCmap(); k = 142 / f['head'].unitsPerEm; L = []; cores = ['#e4262c', '#ffd21a', '#1f64d6', '#1fa34a']
    for linha, (pal, x, y, j) in enumerate([('Frevo', 58, 150, 0), ('Kart', 150, 268, 5)]):
        for i, c in enumerate(pal):
            g = G[M[ord(c)]]; p = SVGPathPen(G, lambda v: f'{v:.1f}'.rstrip('0').rstrip('.')); m = g.width * k / 2; g.draw(TransformPen(p, (k, 0, 0, -k, -m, 142 * .35)))      # cada letra gira em torno do próprio meio
            L.append([p.getCommands(), round(x + m, 1), round(y - 142 * .35, 1), cores[i % 4] if not linha else '#fff', '#fff' if not linha else '#e4262c', [-.05, .04, -.03, .05, -.04][i % 5], i + j]); x += g.width * k - 3
    R, n = 80., 96; roda_ = lambda s: 'M' + 'L'.join(f'{(R + s - 9 * abs(math.sin(a * 4))) * math.cos(a):.1f},{(R + s - 9 * abs(math.sin(a * 4))) * math.sin(a):.1f}' for a in (q * math.tau / n for q in range(n))) + 'Z'
    gomo = [['M0,0L' + 'L'.join(f'{(R - 9 * math.sin(q / 6 * math.pi)) * math.cos((i + q / 6) * math.tau / 8):.1f},{(R - 9 * math.sin(q / 6 * math.pi)) * math.sin((i + q / 6) * math.tau / 8):.1f}' for q in range(7)) + 'Z', cores[i % 4]] for i in range(8)]
    grava('logo.js', 'window.LOGO=' + json.dumps({'letras': L, 'gomos': gomo, 'fora': roda_(9), 'aro': roda_(4), 'meio': [498, 104]}, separators=(',', ':')) + ';'); print('logo', len(L), 'letras')

LETRAS = ''.join(chr(c) for c in range(33, 127) if chr(c) not in '"\\')      # 92 sinais que cabem num texto de JavaScript: cada um guarda um número de 0 a 91
def risca(V, passo, antes=''):
    """uma linha em letras: quantos pontos, o primeiro inteiro (duas letras por eixo) e cada passo seguinte em uma letra por eixo"""
    q = np.round(np.asarray(V) / passo).astype(int); r = [q[0]]
    for v in q[1:]:
        d = v - r[-1]; n = max(1, math.ceil(np.abs(d).max() / 45))
        for i in range(1, n + 1): w = v if i == n else r[-1] + np.round((v - r[-1]) / (n - i + 1)).astype(int); r += [w] if (w != r[-1]).any() else []
    s = ''
    for i in range(0, max(1, len(r) - 1), 90):      # no máximo 91 pontos por pedaço
        p = r[i:i + 91]; s += antes + LETRAS[len(p)] + ''.join(LETRAS[k // 92] + LETRAS[k % 92] for k in p[0]) + ''.join(LETRAS[k + 45] for a, b in zip(p, p[1:]) for k in b - a)
    return s

MAQUETES = ['carmo_recife', 'estacao_central', 'justica', 'penha', 'se', 'teatro', 'mercado_sao_jose', 'pedro_clerigos']      # os monumentos que a página gira, na ordem dos botões
def mapa():
    """as ruas em linhas, na ordem de ruas.js, com água, verde, relevo, as pistas e os lugares famosos: a página desenha tudo isso e deixa andar por cima"""
    import brotli, shapely
    from shapely.geometry import Polygon
    sys.path.insert(0, RAIZ + '/tools'); import rotas
    b = open(RAIZ + '/dados/cidade.bin', 'rb').read(); n = struct.unpack('<I', b[4:8])[0]; M = json.loads(b[8:8 + n]); X0, Z0 = -12000., -14400.; PX = 4.
    def S(k, d): i, t = int(M['secoes'][k][0]), int(M['secoes'][k][1]); return np.frombuffer(brotli.decompress(b[8 + n + i:8 + n + i + t]), d)
    V = S('vertices', '<f4').reshape(-1, 2).astype(float) - (X0, Z0); I = S('trecho_ini', '<i4'); A, B, N = (S('trecho_' + k, '<i4') for k in ('a', 'b', 'nome')); BA, CL, MA = (S('trecho_' + k, 'u1') for k in ('bairro', 'classe', 'marca')); P = S('procura', '<i4').reshape(-1, 5)
    dono = {(int(p[0]), int(p[1]), int(p[3])): i for i, p in enumerate(P)}; G = [[] for _ in range(len(P) + 1)]
    for t in range(len(A)):
        if CL[t] < 9 or CL[t] == 15: G[dono.get((int(N[t]), int(BA[t]), int(MA[t] >> 4 & 1)), len(P)) if CL[t] < 9 else len(P)].append(t)
    def correntes(ts):      # junta os trechos de uma rua em linhas compridas, seguindo sempre a continuação mais reta
        viz = {}; livre = set(ts); r = []
        for t in ts: viz.setdefault(int(A[t]), []).append(t); viz.setdefault(int(B[t]), []).append(t)
        pontas = sorted(viz, key=lambda q: (len(viz[q]) % 2 == 0, q))
        for no in pontas:
            while True:
                t = next((q for q in viz[no] if q in livre), None)
                if t is None: break
                L = []; k = no; classe = CL[t]
                while t is not None:
                    livre.discard(t); v = V[I[t]:I[t + 1]]; v = v if A[t] == k else v[::-1]; L = L + list(v[1:] if L else v); k = int(B[t] if A[t] == k else A[t]); d = L[-1] - L[-2]; d /= np.hypot(*d) + 1e-9
                    def reta(q): w = V[I[q]:I[q + 1]]; w = w if A[q] == k else w[::-1]; e = w[1] - w[0]; return float(e @ d / (np.hypot(*e) + 1e-9))
                    c = [(reta(q), q) for q in viz[k] if q in livre and CL[q] == classe]; t = max(c)[1] if c and max(c)[0] > -.3 else None
                r.append((int(classe), shapely.simplify(shapely.LineString(L), 2.6).coords[:]))
        return r
    linhas = []; pts = 0
    for g in G:
        c = correntes(g); s = ''
        for cl, L in c: s += risca(L, PX, LETRAS[cl]); pts += len(L)
        linhas.append(s)
    f = S('chao_classe', 'u1'); cn = S('chao_n', '<u2').astype(int); cv = S('chao_v', '<u2').reshape(-1, 2) / 16.; ind = S('indice', '<i4').reshape(-1, 12); tam = M['tam']; C = {'agua': [], 'mangue': [], 'areia': [], 'verde': []}; ultima = {}
    for q in ind:
        v = int(q[11]); seco = tam * tam
        for i in range(q[9], q[9] + q[10]):
            p = Polygon(cv[v:v + cn[i]] + (q[0] * tam, q[1] * tam)); v += int(cn[i]); k = M['chao'][f[i]]; p = p if p.is_valid else p.buffer(0); C[k if k in C else 'verde'].append(p); seco -= p.area if k == 'agua' else 0
        if seco > tam * tam * .03: ultima[int(q[1])] = max(ultima.get(int(q[1]), -99), int(q[0]))
    for z, x in ultima.items(): C['agua'].append(shapely.box((x + 1) * tam, z * tam, 16000, (z + 1) * tam))      # o Atlântico segue para leste, mesmo onde os dados já acabaram
    R = {}
    for k, l in C.items():
        u = shapely.unary_union([p.buffer(.6, join_style='mitre') for p in l]); s = ''
        for p in getattr(u, 'geoms', [u]):
            if p.area < (2500 if k in ('agua', 'mangue') else 5000): continue
            for a in [p.exterior, *[h for h in p.interiors if Polygon(h).area > 2500]]: s += risca(np.array(shapely.simplify(shapely.LineString(a.coords), 7).coords).clip((X0, Z0), (16000, 13200)) - (X0, Z0), PX) + ' '
        R[k] = s.strip()
    rx, rz, rp, rw, rh = M['relevo']; d = np.cumsum(S('relevo', '<i2').reshape(rh, rw).astype(int), 1) * .1; nx, nz, g = 410, 460, 60.; u = ((np.arange(nx) + .5) * g + X0 - rx) / rp - .5; w = ((np.arange(nz) + .5) * g + Z0 - rz) / rp - .5; r = ''
    from scipy.ndimage import map_coordinates
    al = np.round(map_coordinates(d, np.meshgrid(w, u, indexing='ij'), order=1, mode='nearest') * 2).astype(int).clip(0); ant = zero = 0
    for v in al.ravel():      # diferença para o vizinho, em meios metros; sequência sem mudança vira um sinal só
        q = int(v) - ant; q = max(-22, min(22, q)); ant += q
        if q == 0 and zero < 46: zero += 1; continue
        if zero: r += LETRAS[45 + zero]; zero = 0
        if q == 0: zero = 1
        else: r += LETRAS[q + 22]
    r += LETRAS[45 + zero] if zero else ''
    T = {}
    for a in sorted(os.listdir(RAIZ + '/dados')):
        if not (a.startswith('pista_') and a.endswith('.json')): continue
        J = json.load(open(f'{RAIZ}/dados/{a}')); i = a[6:-5]
        lo, la = rotas.PISTAS['via_mangue' if i == 'retornos' else i]['origem']; kx = 111320 * math.cos(math.radians(la)); x = (lo + np.array(J['x']) / kx - M['origem'][0]) * M['kx']; z = -(la - np.array(J['z']) / 110574 - M['origem'][1]) * M['ky']; L = np.stack([x, z], 1); L = np.vstack([L, L[:1]]) if J['fechado'] else L
        T[i] = risca(np.array(shapely.simplify(shapely.LineString(L), 2).coords) - (X0, Z0), PX)
    m = json.load(open(RAIZ + '/dados/marcos.json')); lug = [[k, v['nome'], v['texto'], round(v['x']), round(v['z'])] for k, v in m.items() if v['nome']]; rot = json.loads(S('rotulos', 'u1').tobytes().decode())
    D = dict(letras=LETRAS, passo=PX, x0=X0, z0=Z0, ruas=' '.join(linhas), chao=R, relevo=dict(passo=g, nx=nx, nz=nz, v=r), pistas=T, lugares=lug, rotulos=rot)
    gira = [i for i in MAQUETES if os.path.exists(f'{SAI}/marcos/{i}.webp')]; grava('mapa.js', 'window.MAPA=' + json.dumps(D, ensure_ascii=False, separators=(',', ':')) + ';window.MARCOS_GIRO=' + json.dumps(gira) + ';'); print('mapa', len(linhas) - 1, 'ruas,', pts, 'pontos,', len(T), 'pistas,', len(lug), 'lugares;', {k: len(v) for k, v in D.items() if isinstance(v, str)}, {k: len(v) for k, v in R.items()}, 'relevo', len(r), 'de', al.min() / 2, 'a', al.max() / 2)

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

def le(arq, hz=44100):
    return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', arq, '-ac', '1', '-ar', str(hz), '-f', 's16le', '-'], check=True, capture_output=True).stdout, '<i2')

def sons():
    """falas dos pilotos e das pistas, uma por arquivo; as dos bairros e dos lugares, em fitas de vinte; sons de lugar e do kart; e as barras do rádio, já medidas. As músicas saem de tools/18_radio.py"""
    sys.path.insert(0, RAIZ + '/tools'); import falas_cidade as F
    os.makedirs(SAI + '/sons', exist_ok=True); N = RAIZ + '/sons/narra/'; hz = 44100; D = {'letras': LETRAS, 'radio': {}}; mp3 = lambda *a: ['-c:a', 'libmp3lame', *a]
    for a in sorted(os.listdir(N)):
        if a.endswith('.ogg') and (a.startswith('piloto_') and a != 'piloto_novo.ogg' or a.startswith('pista_') and a != 'pista_cidade.ogg'): roda('-i', N + a, '-ac', '1', *mp3('-q:a', '4'), f'{SAI}/sons/{a[:-4]}.mp3')
    M = json.load(open(RAIZ + '/dados/marcos.json')); nos = [(F.chave(b), 'bairro_' + F.chave(b), v, b) for b, v in F.BAIRROS.items()]; lug = [(k, 'lugar_' + k, v, M[k]['nome']) for k, v in F.LUGARES.items() if k in M and os.path.exists(f'{N}lugar_{k}.ogg')]
    for lista, fita in [(nos, 'bairros'), (lug, 'lugares')]:
        D[fita] = {}
        for f in range(0, len(lista), 21):
            buf = []; s = 0.; nome = f'{fita}_{f // 21 + 1}'
            for k, a, v, n in lista[f:f + 21]: q = le(f'{N}{a}.ogg', hz); D[fita][k] = [nome, round(s, 2), round(s + len(q) / hz + .12, 2), v if isinstance(v, str) else v[0], n]; buf += [q, np.zeros(int(hz * .6), '<i2')]; s += len(q) / hz + .6
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(hz), '-ac', '1', '-i', '-', *mp3('-b:a', '64k'), f'{SAI}/sons/{nome}.mp3'], input=np.concatenate(buf).tobytes(), check=True)
    for a in ('mar', 'rio', 'mangue', 'aves', 'feira', 'torcida', 'rua', 'grilos'): roda('-i', f'{RAIZ}/sons/amb_{a}.ogg', '-t', '22', '-af', 'afade=t=in:d=1,afade=t=out:st=20.6:d=1.4', *mp3('-b:a', '80k'), f'{SAI}/sons/amb_{a}.mp3')
    for a in ('sino', 'navio', 'aviao', 'trem', 'coruja', 'galo', 'latido', 'buzina', 'turbo', 'pneu', 'moeda', 'rojao', 'sineta'): roda('-i', f'{RAIZ}/sons/{a}.ogg', *mp3('-b:a', '96k'), f'{SAI}/sons/{a}.mp3')
    roda('-stream_loop', '4', '-i', RAIZ + '/sons/motor.ogg', *mp3('-b:a', '96k'), SAI + '/sons/motor.mp3')      # a volta do motor tem um segundo: com cinco delas, a página emenda no meio, longe das pontas
    for a in sorted(os.listdir(SAI + '/sons')):
        if not a.startswith('radio_'): continue
        q = le(f'{SAI}/sons/{a}', 24000) / 32768.; n = 1600; c = (np.arange(int(len(q) / 24000 * 12)) * 2000).astype(int); q = np.pad(q, n); W = np.stack([q[i + n // 2:i + n // 2 + n] for i in c]) * np.hanning(n); P = np.abs(np.fft.rfft(W, axis=1)) ** 2; f = np.fft.rfftfreq(n, 1 / 24000); b = np.geomspace(45, 9500, 25)
        E = np.stack([P[:, (f >= b[i]) & (f < max(b[i + 1], b[i] + 16))].mean(1) for i in range(24)], 1); d = 10 * np.log10(E + 1e-9) + np.linspace(0, 20, 24); d = (d - np.percentile(d, 96) + 34) / 38; D['radio'][a[6:-4]] = ''.join(LETRAS[int(v)] for v in (d.clip(0, 1) * 91).ravel())
    D['naipes'] = 50.5263 if all(os.path.exists(f'{SAI}/sons/mix_{a}.mp3') for a in ('metais', 'palhetas', 'tuba', 'caixa', 'pratos')) else 0      # segundos de uma volta do frevo: o MP3 traz um resto de silêncio no fim
    grava('sons.js', 'window.SONS=' + json.dumps(D, ensure_ascii=False, separators=(',', ':')) + ';'); print('sons', {k: len(v) if hasattr(v, '__len__') else v for k, v in D.items()})

LIVRO = ['', 'Vinte e dois circuitos, um mapa', 48, 'Um paralelepípedo por dentro', 'Amandinha Entra', 'A bancada de peças', 'Toda rua é caminho', 'Régua em Estes catorze', 'Cada bairro com o seu som', 'Oito vozes, uma frase']      # o começo do texto de cada página do livro de arte que aparece na página (ou o número dela)
def livro():
    """páginas do livro de arte, achadas pelo começo do texto: o número muda quando o livro cresce"""
    pdf = RAIZ + '/livro/A-arte-de-Frevo-Kart.pdf'; P = [' '.join(p.split()) for p in subprocess.run(['pdftotext', '-layout', pdf, '-'], check=True, capture_output=True, text=True).stdout.split('\f')]; os.makedirs(SAI + '/livro', exist_ok=True); r = []
    for k, q in enumerate(LIVRO):
        n = 1 if q == '' else q if isinstance(q, int) else next(i for i, p in enumerate(P, 1) if p.startswith(q)); r.append(n); png = f'{SAI}/livro/_{k + 1}'
        subprocess.run(['pdftoppm', '-r', '102', '-f', str(n), '-l', str(n), '-singlefile', '-png', pdf, png], check=True); im = Image.open(png + '.png').convert('RGB'); im.save(f'{SAI}/livro/{k + 1}.jpg', quality=84, optimize=True, progressive=True); os.remove(png + '.png')
    print('livro: páginas', r, im.size)
def filme(de):
    """a abertura em 1280×720, com o índice no começo do arquivo para tocar antes de baixar tudo"""
    roda('-i', de, '-vf', 'scale=1280:-2:flags=lanczos', '-c:v', 'libx264', '-preset', 'slow', '-crf', '31', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '128k', '-movflags', '+faststart', SAI + '/abertura.mp4')

def giro(pasta, sai):
    """24 vistas de cada piloto ou monumento (testes/giro.tscn) numa folha só, em seis colunas"""
    os.makedirs(f'{SAI}/{sai}', exist_ok=True)
    for i in sorted({a[:-7] for a in os.listdir(pasta) if a.endswith('_23.png')}):
        q = [Image.open(f'{pasta}/{i}_{k:02d}.png').convert('RGBA') for k in range(24)]; w, h = q[0].size; f = Image.new('RGBA', (w * 6, h * 4))
        for k, im in enumerate(q): f.paste(im, (k % 6 * w, k // 6 * h))
        f.save(f'{SAI}/{sai}/{i}.webp', quality=80, method=6); print(sai, i, os.path.getsize(f'{SAI}/{sai}/{i}.webp') // 1024, 'KB')

pede = sys.argv[1:]; os.makedirs(SAI, exist_ok=True)
for q in [p for p in pede if p.startswith('filme=')]: filme(q[6:]); pede.remove(q); pede = pede or ['-']
for q in [p for p in pede if p.startswith(('giro=', 'marcos='))]: giro(q.split('=')[1], q.split('=')[0]); pede.remove(q); pede = pede or ['-']
for nome, faz in [('ruas', ruas), ('mapa', mapa), ('logo', logo), ('perfil', perfil), ('rostos', rostos), ('pistas', pistas), ('fotos', fotos), ('voz', voz), ('sons', sons), ('livro', livro)]:
    if quer(nome): faz()
