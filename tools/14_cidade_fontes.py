"""As três medidas que o mapa não traz, para as duas cidades inteiras: altura dos prédios, copa das árvores e terreno nu. Alimenta tools/14_cidade.py.
Uso: RAW=pasta python3 tools/14_cidade_fontes.py [alturas|copas|relevo]      sem nada, as três, nesta ordem (o relevo usa as outras duas). Precisa de rasterio, pyproj e scipy.

Fontes, todas públicas e de licença aberta:
  alturas   Google Open Buildings 2.5D Temporal, junho de 2023 (CC BY 4.0), uma estimativa por satélite de quatro em quatro metros
  copas     Meta e World Resources Institute, mapa global da altura das copas, versão 2 (CC BY 4.0), de metro em metro
  relevo    Copernicus DEM GLO-30 (© DLR e Airbus, cedido pela União Europeia e pela ESA), de trinta em trinta metros. Ele vê o alto dos telhados e das copas: aqui os dois são descontados"""
import os, sys, math, time, urllib.request, numpy as np, rasterio
from rasterio.enums import Resampling
from rasterio.windows import Window, from_bounds
RAW = os.environ.get('RAW', 'raw') + '/'; os.makedirs(RAW, exist_ok=True); T0 = time.time(); QUEM = 'open-map-data/1.0'
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif', GDAL_HTTP_USERAGENT=QUEM, GDAL_HTTP_MULTIPLEX='YES', GDAL_HTTP_MERGE_CONSECUTIVE_RANGES='YES')
for v in ('SSL_CERT_FILE', 'REQUESTS_CA_BUNDLE'):      # atrás de um intermediário com certificado próprio
    if os.environ.get(v): os.environ.setdefault('CURL_CA_BUNDLE', os.environ[v])
B = (-35.03, -8.165, -34.805, -7.92); O = (-34.92, -8.05); KX = 111320 * math.cos(math.radians(O[1])); KY = 110574.; R = 6378137.
mx = lambda lo: np.radians(lo) * R; my = lambda la: np.log(np.tan(math.pi / 4 + np.radians(la) / 2)) * R
def diz(*a): print(f'{time.time() - T0:6.1f} s', *a, flush=True)

X0, X1, Y0, Y1 = 278500., 300500., 9096000., 9124500.      # UTM 25S
def alturas():
    base = '/vsicurl/https://storage.googleapis.com/open-buildings-temporal-data/v1/geotiffs/07ab4_2023_06_30/'
    for nome, banda in (('altura', 2), ('presenca', 3)):
        out = np.zeros((int((Y1 - Y0) / 2), int((X1 - X0) / 2)), 'f4')
        for q in ('KCF0smRT3VU', 'AtJEo9LIONM', 'w7WWhDwagb8', 'pTAVbR3Dhbg', 'U7vcE6RhOFE', 'I0-3zY-Uv_k', 'llGHNE4MGzE', 'j3mXhCLZyk8', 'EFIwMw7sm3I'):
            with rasterio.open(base + f'tile_{q}.tif') as r:
                b = r.bounds; x0, x1, y0, y1 = max(X0, b.left), min(X1, b.right), max(Y0, b.bottom), min(Y1, b.top)
                if x1 - x0 < 4 or y1 - y0 < 4: continue
                sh = (int((y1 - y0) / 2), int((x1 - x0) / 2)); a = np.nan_to_num(r.read(banda, window=from_bounds(x0, y0, x1, y1, r.transform), out_shape=sh, resampling=Resampling.average), nan=0.).clip(0)
                i, j = int((Y1 - y1) / 2), int((x0 - X0) / 2); s = out[i:i + sh[0], j:j + sh[1]]; np.maximum(s, a[:s.shape[0], :s.shape[1]], out=s)
        np.save(RAW + nome + '.npy', (out.clip(0, 120) * 200).astype('u2') if nome == 'altura' else (out.clip(0, 1) * 255).astype('u1')); diz(nome, out.shape, 'máximo', float(out.max()))

def copas():
    P = []
    for q in ('2110031320', '2110031322'):
        with rasterio.open(f'/vsicurl/https://dataforgood-fb-data.s3.amazonaws.com/forests/v2/global/dinov3_global_chm_v2_ml3/chm/{q}.tif') as r:
            a = r.transform; c0 = int((mx(B[0]) - a.c) / a.a); c1 = min(r.width, int((mx(B[2]) - a.c) / a.a)); l0 = max(0, int((my(B[3]) - a.f) / a.e)); l1 = min(r.height, int((my(B[1]) - a.f) / a.e))
            P.append(r.read(1, window=Window(c0, l0, c1 - c0, l1 - l0)))
            if len(P) == 1: ref = np.array([a.c + c0 * a.a, a.f + l0 * a.e, a.a])
    m = np.concatenate(P); np.save(RAW + 'copas.npy', m); np.save(RAW + 'copas_ref.npy', ref); diz('copas', m.shape, f'{100 * float((m > 3).mean()):.1f}% da área com árvore de mais de 3 m')

def relevo():
    import pyproj
    from scipy.ndimage import gaussian_filter, map_coordinates, percentile_filter
    xs = np.arange(-12000, 12600, 30.) + 15; zs = np.arange(-14400, 13200, 30.) + 15; X, Z = np.meshgrid(xs, zs); LO = O[0] + X / KX; LA = O[1] - Z / KY; sup = np.zeros(X.shape, 'f4')
    for la, a in (('S09', -9), ('S08', -8)):
        for lo, b in (('W036', -36), ('W035', -35)):
            n = f'Copernicus_DSM_COG_10_{la}_00_{lo}_00_DEM'; f = f'{RAW}dem_{la}_{lo}.tif'
            if not os.path.exists(f): open(f, 'wb').write(urllib.request.urlopen(urllib.request.Request(f'https://copernicus-dem-30m.s3.amazonaws.com/{n}/{n}.tif', headers={'User-Agent': QUEM}), timeout=60).read())
            with rasterio.open(f) as r: im = r.read(1).astype('f4')
            k = (LA >= a) & (LA < a + 1) & (LO >= b) & (LO < b + 1); h, w = im.shape; sup[k] = map_coordinates(im, [((a + 1) - LA[k]) * h - .5, (LO[k] - b) * w - .5], order=1, mode='nearest')
    media = lambda a, f: np.asarray(a[:a.shape[0] // f * f, :a.shape[1] // f * f], dtype='f4').reshape(a.shape[0] // f, f, a.shape[1] // f, f).mean((1, 3))
    al = media(np.load(RAW + 'altura.npy', mmap_mode='r'), 15) / 200.; ux, uy = pyproj.Transformer.from_crs(4326, 32725, always_xy=True).transform(LO.ravel(), LA.ravel())
    predio = map_coordinates(al, [((Y1 - uy) / 30 - .5).reshape(X.shape), ((ux - X0) / 30 - .5).reshape(X.shape)], order=1, mode='constant')
    cx, cy, cp = np.load(RAW + 'copas_ref.npy'); copa = map_coordinates(media(np.load(RAW + 'copas.npy', mmap_mode='r'), 25), [(cy - my(LA)) / cp / 25 - .5, (mx(LO) - cx) / cp / 25 - .5], order=1, mode='nearest')
    # na planície, onde o envelope de baixo fica a menos de 6 m, quanto da altura de prédio e de copa o radar enxerga?
    env = gaussian_filter(percentile_filter(sup, 12, size=9), 2); k = (env < 6) & (sup > -3) & (predio + copa > .5)
    v = np.linalg.lstsq(np.c_[predio[k], copa[k], np.ones(k.sum())], (sup - env)[k], rcond=None)[0]
    nu = gaussian_filter(percentile_filter(sup - np.clip(v[0], 0, 1) * predio - np.clip(v[1], 0, 1) * copa, 30, size=5), 1.6); np.save(RAW + 'nu.npy', nu)
    diz(f'relevo: o radar enxerga {v[0]:.2f} da altura dos prédios e {v[1]:.2f} da das copas; terreno de {nu.min():.0f} a {nu.max():.0f} m')

for f in sys.argv[1:] or ['alturas', 'copas', 'relevo']: {'alturas': alturas, 'copas': copas, 'relevo': relevo}[f]()
