#!/usr/bin/env python3
"""tools/comprime_cenas.py pasta_do_projeto : encolhe as cenas já importadas (.godot/imported/*.scn) sem mudar nada no conteúdo.
O Godot grava essas cenas em blocos de 4 KB, que comprimem mal. Aqui cada cena vira um bloco só (ou blocos de 16 MB, nas maiores), no mesmo formato, que o motor lê do mesmo jeito.
O motor reserva memória do tamanho do bloco, por isso ele acompanha o tamanho da cena.
Use só na cópia de exportação. Precisa de: pip install zstandard"""
import glob, hashlib, os, re, struct, sys
from concurrent.futures import ProcessPoolExecutor
import zstandard as Z
BLOCO = 1 << 24; PADRAO = 4096
def le(b):
    m, bs, tot = struct.unpack('<III', b[4:16])
    if m != 2: return None      # só mexe no que já está em zstd
    n = tot // bs + 1; tam = struct.unpack('<%dI' % n, b[16:16 + 4 * n]); p = 16 + 4 * n; d = Z.ZstdDecompressor(); o = []
    for i, s in enumerate(tam):
        w = bs if i < n - 1 else tot % bs
        if w: o.append(d.decompress(b[p:p + s], max_output_size=w))
        p += s
    r = b''.join(o); assert len(r) == tot; return r
def grava(r):
    n = len(r); bl = min(BLOCO, 1 << max(12, n.bit_length())); c = Z.ZstdCompressor(compression_params=Z.ZstdCompressionParameters.from_level(22, window_log=24)); n = len(r) // bl + 1; P = [c.compress(r[i * bl:(i + 1) * bl]) for i in range(n)]
    return b'RSCC' + struct.pack('<III', 2, bl, len(r)) + struct.pack('<%dI' % n, *map(len, P)) + b''.join(P) + b'RSCC'
def um(f):
    b = open(f, 'rb').read()
    if b[:4] != b'RSCC' or struct.unpack('<I', b[8:12])[0] != PADRAO: return len(b), len(b)
    r = le(b)
    if r is None: return len(b), len(b)
    q = grava(r); assert le(q[:-4]) == r
    if len(q) >= len(b): return len(b), len(b)
    open(f, 'wb').write(q); m = os.path.splitext(f)[0] + '.md5'
    if os.path.exists(m): t = open(m).read(); open(m, 'w').write(re.sub(r'dest_md5="\w+"', f'dest_md5="{hashlib.md5(q).hexdigest()}"', t))
    return len(b), len(q)
if __name__ == '__main__':
    L = [f for f in glob.glob(sys.argv[1] + '/.godot/imported/*.scn') if os.path.getsize(f) > PADRAO]
    with ProcessPoolExecutor(3) as ex: R = list(ex.map(um, L))
    print(f'{len(L)} cenas: {sum(a for a, _ in R) / 1e6:.0f} MB viraram {sum(b for _, b in R) / 1e6:.0f} MB')
