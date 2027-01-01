#!/usr/bin/env python3
"""tools/comprime_cenas.py pasta_do_projeto : encolhe as cenas já importadas (.godot/imported/*.scn) sem mudar nada no conteúdo.
O Godot grava essas cenas em blocos de 4 KB, que comprimem mal. Aqui cada cena vira um bloco só (ou blocos de 16 MB, nas maiores), no mesmo formato, que o motor lê do mesmo jeito.
O motor reserva memória do tamanho do bloco, por isso ele acompanha o tamanho da cena.
Pistas, itens e objetos abrem atrás da tela de carga e vão em Brotli, que ocupa uns 17% menos e demora um pouco mais para abrir. Pilotos, motos e peças, que os menus abrem a um toque, vão em zstd.
Brotli no nível máximo é lento para gravar: uns quinze minutos na primeira vez, com quatro núcleos. O que já foi feito fica na cópia e não se repete.
Use só na cópia de exportação. Precisa de: pip install zstandard brotli (sem o segundo, tudo vai em zstd)"""
import glob, hashlib, os, re, struct, sys
from concurrent.futures import ProcessPoolExecutor
import zstandard as Z
try: import brotli
except ImportError: brotli = None
BLOCO = 1 << 24; PADRAO = 4096; ZSTD, BROTLI = 2, 4      # os números são os de Compression::Mode, no motor
MENUS = ('kart_', 'traje_', 'sombra_', 'moto_', 'corpo_', 'asa_', 'roda_')
def modo(f): return ZSTD if brotli is None or os.path.basename(f).startswith(MENUS) else BROTLI
def abre(m, b, w): return Z.ZstdDecompressor().decompress(b, max_output_size=w) if m == ZSTD else brotli.decompress(b)
def cabeca(b): return struct.unpack('<III', b[4:16]) if b[:4] == b'RSCC' else (None, 0, 0)
def le(b):
    m, bs, tot = cabeca(b); n = tot // bs + 1; tam = struct.unpack('<%dI' % n, b[16:16 + 4 * n]); p = 16 + 4 * n; o = []
    for i, s in enumerate(tam):
        w = bs if i < n - 1 else tot % bs
        if w: o.append(abre(m, b[p:p + s], w))
        p += s
    r = b''.join(o); assert len(r) == tot; return r
def aperta(a):
    f, i, m = a; r = le(open(f, 'rb').read()); bl = bloco(len(r)); r = r[i * bl:(i + 1) * bl]
    if m == BROTLI: q = brotli.compress(r, quality=11, lgwin=24)
    else: q = Z.ZstdCompressor(compression_params=Z.ZstdCompressionParameters.from_level(22, window_log=24)).compress(r)
    assert not r or abre(m, q, len(r)) == r; return q
def bloco(n): return min(BLOCO, 1 << max(12, n.bit_length()))
def grava(f, m, n, P):
    a = open(f, 'rb').read(); q = b'RSCC' + struct.pack('<III', m, bloco(n), n) + struct.pack('<%dI' % len(P), *map(len, P)) + b''.join(P) + b'RSCC'
    if len(q) >= len(a): return len(a)
    assert le(q) == le(a); open(f + '.novo', 'wb').write(q); os.replace(f + '.novo', f); t = os.path.splitext(f)[0] + '.md5'      # troca inteira: uma queda no meio não deixa cena pela metade
    if os.path.exists(t): x = open(t).read(); open(t, 'w').write(re.sub(r'dest_md5="\w+"', f'dest_md5="{hashlib.md5(q).hexdigest()}"', x))
    return len(q)
if __name__ == '__main__':
    so = sys.argv[2].split(',') if len(sys.argv) > 2 else ['']; L = []; antes = depois = 0
    for f in sorted(glob.glob(sys.argv[1] + '/.godot/imported/*.scn'), key=os.path.getsize, reverse=True):
        t = os.path.getsize(f); antes += t; m, bs, n = cabeca(open(f, 'rb').read(16))
        if t <= PADRAO or m not in (ZSTD, BROTLI) or (m == BROTLI and brotli is None) or (bs != PADRAO and m == modo(f)) or not os.path.basename(f).startswith(tuple(so)): depois += t
        else: L.append((f, modo(f), n))
    with ProcessPoolExecutor(int(os.environ.get('NUCLEOS', os.cpu_count()))) as ex:
        R = [(f, m, n, [ex.submit(aperta, (f, i, m)) for i in range(n // bloco(n) + 1)]) for f, m, n in L]
        for f, m, n, P in R: depois += grava(f, m, n, [p.result() for p in P])
    print(f'{len(L)} cenas refeitas: {antes / 1e6:.0f} MB viraram {depois / 1e6:.0f} MB')
