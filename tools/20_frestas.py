"""Fecha as frestas dos monumentos: dá o outro lado às faces que se veem por trás (beiral sem forro, borda de laje, junta aberta). Da rua, no jogo, elas deixavam ver o céu através da parede.
1. xvfb-run -a godot --resolution 960x540 res://testes/avesso.tscn -- --voltas=24 --lista=/pasta/frestas.json --saida=/pasta
2. python3 tools/20_frestas.py /pasta/frestas.json [id…]
3. godot --headless --import, e o teste de novo, que tem de dizer PASSOU.
Rode depois de gerar um monumento (tools/17_lugares.py) ou de tirá-lo de uma pista (tools/15_marcos.py).
Parede preta por causa de textura espelhada (malha.desvira explica): python3 tools/20_frestas.py --espelho modelos/x.glb…      conserta modelos gerados antes de tools/malha.py cuidar disso"""
import sys, os, json, struct, importlib.util
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(AQUI)
e_ = importlib.util.spec_from_file_location('marcos15', AQUI + '/15_marcos.py'); M15 = importlib.util.module_from_spec(e_); e_.loader.exec_module(M15)
import malha
TIPOS = {'i1': 5120, 'u1': 5121, 'i2': 5122, 'u2': 5123, 'u4': 5125, 'f4': 5126}
def fecha(arq, T):
    """T: triângulos (n, 3, 3) vistos por trás; devolve quantos ganharam o outro lado"""
    g = M15.Glb(arq); j = g.j; bin_ = bytearray(); A = []; V = []; n = 0; C = T.mean(1); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); feitos = {}
    def poe(i, d=None):
        if d is None and i in feitos: return feitos[i]
        a = dict(j['accessors'][i]); novo = d is not None; d = g.le(i) if d is None else d; c = d.tobytes(); k = d.shape[1] * d.dtype.itemsize; pas = (k + 3) // 4 * 4 if a['type'] != 'SCALAR' else k
        if pas != k: c = np.pad(np.frombuffer(c, 'u1').reshape(len(d), k), ((0, 0), (0, pas - k))).tobytes()
        while len(bin_) % 4: bin_.append(0)
        a['count'] = len(d); a['componentType'] = TIPOS[d.dtype.str[1:]]
        V.append(dict(buffer=0, byteOffset=len(bin_), byteLength=len(c), **(dict(byteStride=pas) if a['type'] != 'SCALAR' else {}))); bin_.extend(c); a['bufferView'] = len(V) - 1; a.pop('byteOffset', None); A.append(a)
        if not novo: feitos[i] = len(A) - 1
        return len(A) - 1
    for m in j['meshes']:
        for p in m['primitives']:
            at = {k: g.le(i) for k, i in p['attributes'].items()}; I = g.le(p['indices']).reshape(-1, 3).astype('i8'); P = at['POSITION'].astype('f8'); c = P[I].mean(1); acha = np.zeros(len(I), bool)
            for s in range(0, len(C), 200): d = np.abs(c[:, None] - C[None, s:s + 200]).max(2); acha |= (d < .012).any(1)
            if acha.any():      # o mesmo meio e a mesma face: a colada do outro lado, se houver, não conta
                q = np.nonzero(acha)[0]; nn = np.cross(P[I[q, 1]] - P[I[q, 0]], P[I[q, 2]] - P[I[q, 0]]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); ig = np.array([(np.abs(c[a] - C).max(1) < .012)[:, None].ravel() @ (np.abs(N @ b) > .9) > 0 for a, b in zip(q, nn)]); q = q[ig]
                # já tem par? (mesmo meio, virado ao contrário)
                par = np.array([((np.abs(c - c[a]).max(1) < .004).sum() > 1) for a in q], bool) if len(q) else np.zeros(0, bool); q = q[~par]
                if len(q):
                    v = I[q][:, ::-1].ravel(); n += len(q); base = len(P)
                    for k in at:
                        x = at[k][v].copy()
                        if k == 'NORMAL': x = np.clip(-x.astype('f8'), -127 if x.dtype.itemsize == 1 else -32767 if x.dtype.kind == 'i' else -1e9, None).astype(x.dtype)
                        if k == 'COLOR_0' and x.dtype.itemsize == 1:      # o fundo escuro das janelas, visto de trás, é parede cega
                            es = x[:, :3].max(1) < 40; cl = x[~es] if (~es).any() else at[k][at[k][:, :3].max(1) >= 40]
                            if es.any() and len(cl) and j['materials'][p['material']]['name'] in malha.LISOS: x[es] = np.median(cl, axis=0).astype(x.dtype)
                        if k == 'TEXCOORD_0' and x.dtype.kind == 'f': x = malha.desvira('', P[v], x, None, np.arange(len(v)), True)[0].astype(x.dtype)
                        at[k] = np.concatenate([at[k], x])
                    I = np.concatenate([I, np.arange(base, base + len(v)).reshape(-1, 3)])
                    for k in at: p['attributes'][k] = ('novo', p['attributes'][k], at[k])
                    p['indices'] = ('novo', p['indices'], I.ravel()[:, None].astype('<u4' if len(at['POSITION']) > 65535 else '<u2'))
    f = lambda i: poe(i[1], i[2]) if isinstance(i, tuple) else poe(i)
    for m in j['meshes']:
        for p in m['primitives']: p['attributes'] = {k: f(i) for k, i in p['attributes'].items()}; p['indices'] = f(p['indices'])
    if not n: return 0
    j['accessors'] = A; j['bufferViews'] = V; j['buffers'] = [dict(byteLength=len(bin_))]; t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); bin_ += b'\0' * (-len(bin_) % 4)
    open(arq, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(bin_)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(bin_), b'BIN\0') + bytes(bin_)); return n
def espelho(arq, grava=True):
    """troca o lado das texturas espelhadas, no próprio arquivo: só mudam números de lugar já existente"""
    b = bytearray(open(arq, 'rb').read()); g = M15.Glb(arq); ini = 20 + struct.unpack('<I', b[12:16])[0] + 8; m2 = {}
    for m in g.j['meshes']:
        for p in m['primitives']:
            at = p['attributes']; mat = g.j['materials'][p['material']]['name'] if 'material' in p else ''; i = at.get('TEXCOORD_0')
            if i is None: continue
            a = g.j['accessors'][i]; v = g.j['bufferViews'][a['bufferView']]; assert a['componentType'] == 5126 and v.get('byteStride', 8) == 8, (arq, 'UV em outro formato')
            U, s = malha.desvira(mat, g.le(at['POSITION']), g.le(i), None, g.le(p['indices']))
            if s: m2[mat] = m2.get(mat, 0) + s; o = ini + v.get('byteOffset', 0) + a.get('byteOffset', 0); c = np.asarray(U, '<f4').tobytes(); b[o:o + len(c)] = c
    if m2 and grava: open(arq, 'wb').write(b)
    return m2
if __name__ == '__main__':
    if sys.argv[1] == '--espelho':
        for arq in sys.argv[2:]: m2 = espelho(arq, os.environ.get('SO_OLHA') != '1'); print(f"{os.path.basename(arq):28s} {sum(m2.values()):8.1f} m2 trocados  ", ' '.join(f'{k} {v:.1f}' for k, v in sorted(m2.items(), key=lambda x: -x[1])))
        sys.exit()
    L = json.load(open(sys.argv[1])); so = sys.argv[2:]
    for k, t in L.items():
        if so and k not in so or not t: continue
        arq = f'{RAIZ}/modelos/marcos/{k}.glb'; a = os.path.getsize(arq); n = fecha(arq, np.array(t, float).reshape(-1, 3, 3)); print(f'{k:24s} {len(t):5d} vistos por trás, {n:5d} ganharam o outro lado   {a / 1e3:.0f} -> {os.path.getsize(arq) / 1e3:.0f} KB')
