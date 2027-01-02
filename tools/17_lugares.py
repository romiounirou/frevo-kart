"""Lugares famosos feitos só para a cidade (os que não estão em nenhuma pista): cada um é um arquivo de tools/lugares/, com a posição real e a função que o ergue.
Uso: python3 tools/17_lugares.py id…            escreve modelos/marcos/<id>.glb e tools/lugares/<id>.json
     python3 tools/17_lugares.py --junta        põe todos os prontos em dados/marcos.json (as pistas entram por tools/15_marcos.py)
     python3 tools/17_lugares.py --contorno building.parquet lat lon [raio]      os prédios do mapa em volta: contorno em metros (x para leste, z para o sul), caixa girada e nome
     python3 tools/17_lugares.py --ruas lat lon [raio]                           as ruas em volta, do jogo: nome, classe, largura e pontos, no mesmo referencial

Cada arquivo de tools/lugares/ define:
  NOME, TEXTO   o que a placa do jogo mostra (sem marca, pessoa viva ou telefone)
  LUGAR         (lat, lon) da origem do desenho
  OLHA          para onde a frente olha, em graus: 0 norte, 90 leste, 180 sul, 270 oeste
  ergue(m)      desenha com tools/malha.py: origem no chão, no meio da fachada principal; x para a direita de quem olha a frente, y para cima, z para quem olha (o prédio vai para z negativo)
A primeira linha da docstring diz de onde saíram as medidas e o que é estimado. Veja com: testes/marco_lados.tscn -- --glb=/caminho/modelos/marcos/<id>.glb --saida=pasta"""
import sys, os, json, math, tempfile, importlib.util
import numpy as np, shapely
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(AQUI); sys.path[:0] = [AQUI, AQUI + '/lugares']
import malha
def _mod(arq, nome): s = importlib.util.spec_from_file_location(nome, arq); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
M15 = _mod(f'{AQUI}/15_marcos.py', 'marcos15'); O, KX, KY = M15.O, M15.KX, M15.KY
def local(lat, lon): return (lon - O[0]) * KX, -(lat - O[1]) * KY
def prontos(): return sorted(f[:-5] for f in os.listdir(f'{AQUI}/lugares') if f.endswith('.json'))
def faz(k):
    q = _mod(f'{AQUI}/lugares/{k}.py', 'lugar_' + k); m = malha.Malha(); m.no = 'marco_' + k; a = math.radians(180 - q.OLHA)
    with m.com(malha.rotY(a), (0, 0, 0)): q.ergue(m)
    with tempfile.TemporaryDirectory() as d:
        t = f'{d}/a.glb'; m.grava(t); g = M15.Glb(t); pecas = list(g.pecas(['marco_' + k])); assert pecas, 'nada desenhado'
        y0 = min(g.j['accessors'][p['attributes']['POSITION']]['min'][1] for _, ps in pecas for p in ps); ps, T = M15.contorno(g, pecas, max(y0, 0.)); x0, z0 = T[:, :, 0].min(), T[:, :, 2].min(); x1, z1 = T[:, :, 0].max(), T[:, :, 2].max(); cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        ps = getattr(q, 'contorno', lambda p: p)(ps); arq = f'{RAIZ}/modelos/marcos/{k}.glb'; M15.grava(arq, pecas, g, np.array([cx, 0., cz]))
    X, Z = local(*q.LUGAR); xs = np.arange(x0 - 8, x1 + 8.01, 4.); zs = np.arange(z0 - 8, z1 + 8.01, 4.)
    j = dict(nome=q.NOME, texto=q.TEXTO, x=round(X + cx, 2), z=round(Z + cz, 2), alto=round(float(T[:, :, 1].max()), 1), raio=round(math.hypot(x1 - x0, z1 - z0) / 2, 1), grade=[round(float(xs[0] - cx), 2), round(float(zs[0] - cz), 2), len(xs), len(zs)], chao=[0.] * (len(xs) * len(zs)), p=[[round(float(c), 2) for u in np.array(p.exterior.coords)[:-1] for c in (u[0] - cx, u[1] - cz)] for p in ps])
    json.dump(j, open(f'{AQUI}/lugares/{k}.json', 'w'), ensure_ascii=False, separators=(',', ':')); print(f"{k:16s} {len(T):6d} triângulos  {os.path.getsize(arq) / 1e3:6.0f} KB  {x1 - x0:.0f} x {z1 - z0:.0f} m, {j['alto']} de alto  contorno {[round(p.area) for p in ps][:5]}  {len(pecas[0][1])} materiais: {' '.join(g.j['materials'][p['material']]['name'] for p in pecas[0][1])}", flush=True)
def contornos(arq, lat, lon, raio=90.):
    import pyarrow.parquet as pq
    t = pq.read_table(arq, columns=['geometry', 'names', 'height', 'num_floors']); g = shapely.from_wkb(t['geometry'].to_numpy(zero_copy_only=False)); N = t['names'].to_pylist(); d = raio / KX; tr = shapely.STRtree(g); r = []
    for i in tr.query(shapely.box(lon - d, lat - d, lon + d, lat + d)):
        p = shapely.transform(g[i], lambda c: np.c_[(c[:, 0] - lon) * KX, -(c[:, 1] - lat) * KY]); r.append((p.distance(shapely.Point(0, 0)), (N[i] or {}).get('primary') or '-', p))
    for dist, n, p in sorted(r, key=lambda q: q[0])[:14]:
        for q in malha.partes(p): c = np.asarray(q.minimum_rotated_rectangle.exterior.coords); e = c[1] - c[0]; f = c[2] - c[1]; print(f"{n} | a {dist:.0f} m | {q.area:.0f} m2 | caixa {np.hypot(*e):.1f} x {np.hypot(*f):.1f} m, o primeiro lado a {math.degrees(math.atan2(e[0], -e[1])) % 180:.0f} graus do norte | contorno", [(round(float(x), 1), round(float(z), 1)) for x, z in np.asarray(q.simplify(.2).exterior.coords)[:-1]])
if __name__ == '__main__':
    a = sys.argv[1:]
    if not a: sys.exit(__doc__)
    if a[0] == '--contorno': contornos(a[1], *map(float, a[2:]))
    elif a[0] == '--ruas':
        import subprocess; X, Z = local(float(a[1]), float(a[2])); subprocess.run(['godot', '--headless', '--path', RAIZ, '-s', f'{AQUI}/lugares/ruas.gd', '--', str(X), str(Z), a[3] if len(a) > 3 else '80'])
    elif a[0] == '--junta':
        arq = f'{RAIZ}/dados/marcos.json'; J = json.load(open(arq)); J = {k: v for k, v in J.items() if k in M15.M}
        for k in prontos(): J[k] = json.load(open(f'{AQUI}/lugares/{k}.json'))
        json.dump(J, open(arq, 'w'), ensure_ascii=False, separators=(',', ':')); print(len(J), 'monumentos,', sum(1 for v in J.values() if v['nome']), 'com nome')
    else:
        for k in a: faz(k)
