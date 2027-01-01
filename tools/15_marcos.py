"""Tira das pistas prontas os monumentos modelados um a um, com o lugar deles no mapa, para o jogo pô-los em qualquer rua de "Corra na sua rua".
Uso: python3 tools/15_marcos.py [id…]      escreve modelos/marcos/<id>.glb e dados/marcos.json. Rode depois de gerar de novo uma pista que aparece na tabela.

Cada modelo é recentrado: x e z no meio do contorno, y no chão da pista de onde veio. O jogo encosta esse chão no do lugar (Obra)."""
import sys, os, json, math, struct
import numpy as np, shapely
from shapely.geometry import Polygon, box
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(AQUI); sys.path.insert(0, AQUI); import rotas
O = (-34.92, -8.05); KX = 111320 * math.cos(math.radians(O[1])); KY = 110574.      # a mesma origem de 14_cidade.py
# id: (pista, começo do nome dos nós, nome do lugar em J.marcos ou (nome, texto))
M = {
    # Olinda, com a altura e as fachadas medidas em fotos
    'se': ('ladeira_se', ['predio_marco_se'], 'Catedral da Sé'), 'carmo': ('ladeira_se', ['predio_marco_carmo'], 'Igreja do Carmo'), 'sao_pedro': ('ladeira_se', ['predio_marco_pedro'], 'Igreja de São Pedro'),
    'caixa_dagua': ('ladeira_se', ['predio_marco_caixa_dagua'], "Caixa d'Água da Sé"), 'museu': ('ladeira_se', ['predio_marco_museu'], 'Museu de Arte Sacra'), 'observatorio': ('ladeira_se', ['predio_marco_observatorio'], 'Observatório da Sé'),
    'misericordia': ('ladeira_se', ['predio_marco_misericordia'], 'Igreja da Misericórdia'), 'prefeitura': ('ladeira_se', ['predio_marco_prefeitura'], 'Prefeitura de Olinda'), 'sao_bento': ('ladeira_se', ['predio_marco_bento'], 'Mosteiro de São Bento'),
    'sao_sebastiao': ('ladeira_se', ['predio_marco_sebastiao'], 'Igreja de São Sebastião'), 'eufrasio': ('ladeira_se', ['predio_marco_eufrasio'], 'Mercado Eufrásio Barbosa'), 'ribeira': ('ladeira_se', ['predio_marco_ribeira'], 'Mercado da Ribeira'),
    'senado': ('ladeira_se', ['predio_marco_senado'], 'Ruínas do Senado'), 'academia': ('ladeira_se', ['predio_marco_academia'], None), 'farol': ('ladeira_se', ['marco_farol'], ('Farol de Olinda', 'No alto do morro, de olho no mar.')),
    'convento': ('olinda', ['marco_igreja1_11399'], 'Convento de São Francisco'), 'amparo': ('olinda', ['marco_igreja1_15145'], 'Igreja do Amparo'), 'graca': ('olinda', ['marco_igreja1_11441'], 'Igreja da Graça'), 'conceicao': ('olinda', ['marco_igreja1_15183'], ('Igreja da Conceição', 'Recolhida, a dois passos do Alto da Sé.')),
    # Recife, do porto ao centro
    'malakoff': ('recife_antigo', ['marco_malakoff'], 'Torre Malakoff'), 'madre_de_deus': ('recife_antigo', ['marco_igreja2'], 'Igreja Madre de Deus'), 'zero': ('recife_antigo', ['marco_zero'], 'Marco Zero'), 'cristal': ('recife_antigo', ['marco_cristal', 'marco_cristal_leve'], 'Parque das Esculturas'),
    'armazem_1': ('ilha', ['marco_porto_5157'], None), 'armazem_2': ('ilha', ['marco_porto_5150'], None), 'armazem_3': ('ilha', ['marco_porto_5144'], 'Armazéns do Porto'), 'armazem_4': ('ilha', ['marco_porto_5125'], None), 'armazem_5': ('ilha', ['marco_porto_5124'], None),
    'faixas_1': ('ilha', ['marco_faixas_4911'], None), 'faixas_2': ('ilha', ['marco_faixas_5123'], None), 'laminas': ('ilha', ['marco_laminas'], None),
    'campo_princesas': ('pontes', ['marco_palacio'], 'Palácio do Campo das Princesas'), 'teatro': ('pontes', ['marco_teatro'], 'Teatro de Santa Isabel'), 'santo_antonio': ('pontes', ['marco_igreja2_9552'], 'Matriz de Santo Antônio'), 'caranguejo': ('pontes', ['marco_caranguejo'], ('Caranguejo da Aurora', 'De olho no rio, no meio do calçadão.')),
    'cinema': ('derby', ['marco_cinema'], 'Cinema São Luiz'), 'quartel': ('derby', ['marco_quartel'], 'Quartel do Derby'),
    'camara': ('treze_maio', ['marco_palacio_12321'], 'Câmara Municipal do Recife'), 'assembleia': ('treze_maio', ['marco_palacio_9885'], 'Assembleia Legislativa'), 'ginasio': ('treze_maio', ['marco_palacio_9868'], 'Ginásio Pernambucano'), 'direito': ('treze_maio', ['marco_direito'], 'Faculdade de Direito do Recife'),
    **{f'cais_{i}': ('novo_cais', [f'torre_cais_{i}'], 'Novo Cais' if i == 3 else None) for i in range(8)},
    # bairros
    'capela_cemiterio': ('santo_amaro', ['marco_capela14'], 'Capela neogótica'), 'capunga': ('agamenon', ['marco_igreja2'], 'Igreja da Capunga'), 'capela_jaqueira': ('jaqueira', ['marco_capela'], 'Capela da Jaqueira'), 'saude': ('casa_forte', ['marco_capela'], 'Igreja de Nossa Senhora da Saúde'), 'matriz_casa_forte': ('casa_forte', ['marco_neogotica'], 'Matriz de Casa Forte'),
    'dores': ('apipucos', ['marco_igreja1'], 'Igreja de Nossa Senhora das Dores'), 'iputinga': ('caxanga', ['marco_igreja1'], 'Igreja da Iputinga'), 'holiday': ('boa_viagem', ['marco_holiday'], 'Edifício Holiday'), 'igrejinha': ('boa_viagem', ['marco_igrejinha'], 'Igrejinha de Boa Viagem'), 'shopping': ('via_mangue', ['marco_riomar'], 'Shopping do Pina'),
}
CHATO = {'zero': 11.5}      # o desenho no piso da praça não tem parede: o contorno é um círculo, com este raio
SOLTO = ('cristal',)      # em cima da água: sem contorno a respeitar nem chão para encostar
TIPO = {5120: ('i1', 1), 5121: ('u1', 1), 5122: ('<i2', 2), 5123: ('<u2', 2), 5125: ('<u4', 4), 5126: ('<f4', 4)}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
class Glb:
    def __init__(s, arq):
        b = open(arq, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20 + n]); s.b = b[20 + n + 8:]
    def le(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; t, k = TIPO[a['componentType']]; c = NC[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); pas = v.get('byteStride', k * c)
        if pas == k * c: return np.frombuffer(s.b, t, a['count'] * c, o).reshape(a['count'], c)
        q = np.frombuffer(s.b, 'u1', pas * (a['count'] - 1) + k * c, o); return np.stack([q[j * pas:j * pas + k * c] for j in range(a['count'])]).copy().view(t).reshape(a['count'], c)
    def pecas(s, nomes):
        for q in s.j['nodes']:
            if 'mesh' in q and any(q.get('name', '') == n or q.get('name', '').startswith(n + '_') and not q['name'].startswith(n + '_leve') for n in nomes):
                assert not {'translation', 'rotation', 'scale', 'matrix'} & set(q), q['name']
                yield q['name'], s.j['meshes'][q['mesh']]['primitives']
def grava(arq, pecas, g, centro):
    """as mesmas malhas, com os mesmos formatos, em torno do centro novo"""
    bin_ = bytearray(); A = []; V = []; mats = []; nodes = []; meshes = []; feitos = {}
    def poe(i, v=None):
        if v is None and i in feitos: return feitos[i]
        a = dict(g.j['accessors'][i]); d = g.le(i) if v is None else v
        if v is not None: a['min'] = [float(q) for q in d.min(0)]; a['max'] = [float(q) for q in d.max(0)]
        c = d.tobytes(); k = d.shape[1] * d.dtype.itemsize; pas = (k + 3) // 4 * 4 if a['type'] != 'SCALAR' else k
        if pas != k: c = np.pad(d.view('u1').reshape(len(d), k), ((0, 0), (0, pas - k))).tobytes()      # cada vértice começa num múltiplo de quatro bytes
        while len(bin_) % 4: bin_.append(0)
        V.append(dict(buffer=0, byteOffset=len(bin_), byteLength=len(c), **(dict(byteStride=pas) if a['type'] != 'SCALAR' else {}))); bin_.extend(c); a['bufferView'] = len(V) - 1; a.pop('byteOffset', None); A.append(a)
        if v is None: feitos[i] = len(A) - 1
        return len(A) - 1
    for nome, prims in pecas:
        ps = []
        for p in prims:
            m = g.j['materials'][p['material']]['name']
            if m not in mats: mats.append(m)
            at = {k: (poe(i, (g.le(i).astype('f8') - centro).astype('<f4')) if k == 'POSITION' else poe(i)) for k, i in p['attributes'].items()}; ps.append(dict(attributes=at, indices=poe(p['indices']), material=mats.index(m)))
        meshes.append(dict(name=nome, primitives=ps)); nodes.append(dict(name=nome if nome.startswith('predio_') else 'predio_' + nome, mesh=len(meshes) - 1))
    jm = {m['name']: m for m in g.j['materials']}; j = dict(asset=dict(version='2.0', generator='frevo-kart'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, materials=[jm[m] for m in mats], accessors=A, bufferViews=V, buffers=[dict(byteLength=len(bin_))])
    for k in ('extensionsUsed', 'extensionsRequired'):
        if k in g.j: j[k] = g.j[k]
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); bin_ += b'\0' * (-len(bin_) % 4); os.makedirs(os.path.dirname(arq), exist_ok=True)
    open(arq, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(bin_)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(bin_), b'BIN\0') + bytes(bin_))
class Chao:
    """a altura do chão da pista em qualquer ponto, pelos triângulos das malhas chao_*, calcada_* e pista_*"""
    def __init__(s, g):
        T = []
        for q in g.j['nodes']:
            if 'mesh' in q and q['name'].startswith(('chao', 'calcada', 'pista', 'praca')):
                for p in g.j['meshes'][q['mesh']]['primitives']: v = g.le(p['attributes']['POSITION']).astype('f8'); T.append(v[g.le(p['indices']).reshape(-1, 3)])
        s.t = np.concatenate(T); s.a = s.t[:, :, (0, 2)].min(1); s.b = s.t[:, :, (0, 2)].max(1); s.tree = None
    def em(s, x, z):
        k = (s.a[:, 0] <= x) & (s.b[:, 0] >= x) & (s.a[:, 1] <= z) & (s.b[:, 1] >= z); r = []
        for a, b, c in s.t[k]:
            d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
            if abs(d) < 1e-9: continue
            u = ((b[2] - c[2]) * (x - c[0]) + (c[0] - b[0]) * (z - c[2])) / d; w = ((c[2] - a[2]) * (x - c[0]) + (a[0] - c[0]) * (z - c[2])) / d
            if u > -1e-6 and w > -1e-6 and u + w < 1 + 1e-6: r.append(u * a[1] + w * b[1] + (1 - u - w) * c[1])
        return max(r) if r else None
def contorno(g, pecas, y0):
    """a sombra do monumento no chão, sem os fiapos: o que se vê de cima, de um metro para o alto"""
    T = []
    for _, prims in pecas:
        for p in prims: v = g.le(p['attributes']['POSITION']).astype('f8'); T.append(v[g.le(p['indices']).reshape(-1, 3)])
    t = np.concatenate(T); n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); k = (np.abs(n[:, 1]) > .02) & (t[:, :, 1].max(1) > y0 + .6); q = t[k][:, :, (0, 2)]; u = shapely.union_all(shapely.polygons(np.concatenate([q, q[:, :1]], 1)), grid_size=.01)
    u = u.buffer(.6, join_style='mitre').buffer(-.9, join_style='mitre').buffer(.3, join_style='mitre'); ps = [p for p in (u.geoms if hasattr(u, 'geoms') else [u]) if p.area > 6]; u = shapely.union_all([Polygon(p.exterior) for p in ps]).simplify(.35)
    return sorted([p for p in (u.geoms if hasattr(u, 'geoms') else [u])], key=lambda p: -p.area), t
if __name__ == '__main__':
    quais = sys.argv[1:] or list(M); arq = f'{RAIZ}/dados/marcos.json'; J = json.load(open(arq)) if os.path.exists(arq) and sys.argv[1:] else {}; G = {}; total = 0
    for k in quais:
        pista, nomes, oque = M[k]
        if pista not in G: g = Glb(f'{RAIZ}/modelos/pista_{pista}.glb'); G[pista] = (g, Chao(g), json.load(open(f'{RAIZ}/dados/pista_{pista}.json')))
        g, chao, P = G[pista]; pecas = list(g.pecas(nomes)); assert pecas, k; y0 = min(g.j['accessors'][p['attributes']['POSITION']]['min'][1] for _, ps in pecas for p in ps)
        ps, t = contorno(g, pecas, y0); x0, z0 = t[:, :, 0].min(), t[:, :, 2].min(); x1, z1 = t[:, :, 0].max(), t[:, :, 2].max(); cx, cz = (x0 + x1) / 2, (z0 + z1) / 2; d = {}
        # o chão em volta, de quatro em quatro metros: no jogo, o terreno do lugar acompanha esta malha
        if k not in SOLTO:
            xs = np.arange(x0 - 8, x1 + 8.01, 4.); zs = np.arange(z0 - 8, z1 + 8.01, 4.); H = [[chao.em(x, z) for x in xs] for z in zs]; H = np.array([[np.nan if v is None else v for v in l] for l in H], float); ok = np.isfinite(H); yc = float(np.median(H[ok])) if ok.any() else 2.2
            if ok.any() and not ok.all(): from scipy.ndimage import distance_transform_edt; H = H[tuple(distance_transform_edt(~ok, return_distances=False, return_indices=True))]      # onde a pista não tinha chão vale o mais próximo
            if not ok.any(): H[:] = yc
            if k in CHATO: from shapely.geometry import Point; ps = [Point((x0 + x1) / 2, (z0 + z1) / 2).buffer(CHATO[k], quad_segs=4)]
            d = dict(grade=[round(float(xs[0] - cx), 2), round(float(zs[0] - cz), 2), len(xs), len(zs)], chao=[round(float(v) - yc, 2) for v in H.ravel()], p=[[round(float(c), 2) for q in np.array(p.exterior.coords)[:-1] for c in (q[0] - cx, q[1] - cz)] for p in ps])
        else: yc = 0.
        kx = 111320 * math.cos(math.radians(rotas.PISTAS[pista]['origem'][1])); lo, la = rotas.PISTAS[pista]['origem']; X = ((lo + cx / kx) - O[0]) * KX; Z = -((la - cz / KY) - O[1]) * KY
        nt = (None, None) if oque is None else oque if isinstance(oque, tuple) else next((m['nome'], m['texto']) for m in P['marcos'] if m['nome'] == oque)
        grava(f'{RAIZ}/modelos/marcos/{k}.glb', pecas, g, np.array([cx, yc, cz])); kb = os.path.getsize(f'{RAIZ}/modelos/marcos/{k}.glb') / 1e3; total += kb; tri = len(t)
        J[k] = dict(nome=nt[0], texto=nt[1], x=round(X, 2), z=round(Z, 2), alto=round(float(t[:, :, 1].max() - yc), 1), raio=round(math.hypot(x1 - x0, z1 - z0) / 2, 1), **d)
        print(f"{k:18s} {pista:14s} {tri:6d} tri {kb:7.0f} KB  {x1 - x0:5.0f} x {z1 - z0:4.0f} m, {J[k]['alto']:5.1f} de alto, chão a {yc:5.1f}  contorno {[round(p.area) for p in ps][:4]}  lat {la - cz / KY:.5f} lon {lo + cx / kx:.5f}  {nt[0] or '-'}", flush=True)
    json.dump({k: J[k] for k in M if k in J}, open(arq, 'w'), ensure_ascii=False, separators=(',', ':')); print('total', round(total / 1e3, 1), 'MB;', len(J), 'marcos;', round(os.path.getsize(arq) / 1e3), 'KB de dados')
