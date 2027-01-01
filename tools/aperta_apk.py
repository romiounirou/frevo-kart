#!/usr/bin/env python3
"""tools/aperta_apk.py jogo.apk : encolhe o APK sem mudar um ponto sequer das imagens.
O Godot guarda as texturas (.ctex) soltas no pacote. Aqui elas entram comprimidas, como num zip comum, e o próprio Android as abre na leitura, do jeito que já faz
com os outros arquivos do jogo. Os céus são os que mais ganham: de 57 para 9 MB. Textura que não encolhe 8% fica como estava, para não gastar processador à toa.
Com o pacote "deflate" do Python (pip install deflate) a compressão procura mais fundo e tira uns 2,5 MB a mais, no mesmo formato de sempre; sem ele, usa a comum.
A assinatura antiga deixa de valer: depois é preciso alinhar e assinar de novo, e tools/exporta_android.sh faz isso."""
import os, sys, zipfile, zlib
from concurrent.futures import ProcessPoolExecutor
A = os.path.abspath(sys.argv[1])
try:
    import deflate
    class Fundo:      # junta o arquivo inteiro e comprime de uma vez; o zip sai igual ao comum e é conferido no fim
        def __init__(s): s.b = []
        def compress(s, d): s.b.append(bytes(d)); return b''
        def flush(s): return bytes(deflate.deflate_compress(b''.join(s.b), 12))
    _comum = zipfile._get_compressor; zipfile._get_compressor = lambda t, n=None: Fundo() if t == zipfile.ZIP_DEFLATED else _comum(t, n)
except ImportError: pass
def mede(n):
    with zipfile.ZipFile(A) as z: b = z.read(n)
    c = zlib.compressobj(6, zlib.DEFLATED, -15); return n, len(c.compress(b) + c.flush()) < len(b) * .92
def assinatura(n): return n.startswith('META-INF/') and (n.endswith(('.SF', '.RSA', '.DSA', '.EC')) or n == 'META-INF/MANIFEST.MF')
if __name__ == '__main__':
    with zipfile.ZipFile(A) as z:
        T = [i.filename for i in z.infolist() if i.compress_type == 0 and i.filename.startswith('assets/') and i.filename.endswith('.ctex')]
        with ProcessPoolExecutor(3) as ex: ganha = {n for n, g in ex.map(mede, T, chunksize=4) if g}
        with zipfile.ZipFile(A + '.novo', 'w') as q:
            for i in z.infolist():
                if assinatura(i.filename): continue
                j = zipfile.ZipInfo(i.filename, i.date_time); j.external_attr = i.external_attr; j.compress_type = 8 if i.filename in ganha else i.compress_type
                q.writestr(j, z.read(i), compresslevel=9)
    with zipfile.ZipFile(A) as a, zipfile.ZipFile(A + '.novo') as b:      # o conteúdo tem de ser o mesmo, arquivo por arquivo
        x = {i.filename: (i.CRC, i.file_size) for i in a.infolist() if not assinatura(i.filename)}; y = {i.filename: (i.CRC, i.file_size) for i in b.infolist()}; assert x == y and b.testzip() is None
    t = os.path.getsize(A); os.replace(A + '.novo', A); print(f'{len(ganha)} de {len(T)} texturas comprimidas: {t / 1e6:.0f} MB viraram {os.path.getsize(A) / 1e6:.0f} MB, com o mesmo conteúdo')
