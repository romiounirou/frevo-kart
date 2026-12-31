#!/usr/bin/env python3
"""tools/icone.py pasta [--nome a] [--pneu p] [--qual derrapa|pneu] [--prova arquivo.png] [--grava]
Monta o ícone do jogo a partir das imagens que testes/icone.tscn deixou na pasta. Com --grava, escreve icone.png e os arquivos de icones/; a outra proposta fica em icones/outra_1024.png.
O desenho cobre 108 unidades, como no ícone adaptável do Android; o que se vê são as 72 do meio."""
import argparse, json, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FREVO = [(224, 38, 44), (255, 200, 20), (31, 143, 224), (22, 160, 74)]; TINTA = (10, 18, 58); VERM = (224, 38, 44)
def mist(a, b, t): return np.asarray(a, np.float32) + (np.asarray(b, np.float32) - np.asarray(a, np.float32)) * t
def suave(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def img(a): return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
def cheio(c, m):      # uma cor só, com a máscara m (L) de transparência
    o = Image.new("RGBA", m.size, tuple(c) + (0,)); o.putalpha(m); return o
def engorda(m, r):      # aumenta uma máscara em r pixels, com a borda redonda
    from scipy.ndimage import distance_transform_edt
    e = max(1, m.width // 1100); p = np.asarray(m.resize((m.width // e, m.height // e), Image.BOX), np.float32) / 255; d = distance_transform_edt(p < .5) - np.clip(p, 0, .5); return img(np.clip(r / e - d + .5, 0, 1) * 255).resize(m.size, Image.BICUBIC)
def grade(z, c): y, x = np.mgrid[0:z, 0:z].astype(np.float32); return x - c[0] * z, y - c[1] * z

def sombrinha(z, c, R, giro, borda=(.030, .052), brilho=1.0):
    """A sombrinha de frevo vista de frente: oito gomos, varetas e a borda recortada. Devolve RGBA."""
    x, y = grade(z, c); r = np.hypot(x, y) / z; a = (np.arctan2(y, x) - giro) % (2 * math.pi) / (2 * math.pi) * 8; g = a.astype(int) % 8; f = a - np.floor(a); px = 1.2 / z
    lim = R * (1 - .10 * np.sin(f * math.pi)); cor = np.array([FREVO[i % 4] for i in range(8)], np.float32)[g]
    vira = np.cos((f - .5) * math.pi); k = r / R; luz = .74 + .34 * vira - .20 * suave(.45, 1.05, k) + .16 * (1 - suave(0, .6, k)); luz += .10 * np.cos(np.arctan2(y, x) + 2.3)
    cor = cor * (luz * brilho)[..., None]; esp = np.clip(1 - np.abs(np.minimum(f, 1 - f)) * r * (2 * math.pi / 8) / (.0045), 0, 1); cor = mist(cor, (255, 236, 190), (esp * .55)[..., None])
    b1, b2 = borda; o = np.zeros((z, z, 4), np.float32); fora = r - lim
    o[..., :3] = np.array(TINTA); m = 1 - suave(-px, px, fora - b2); o[..., 3] = m * 255
    m = (1 - suave(-px, px, fora - b1))[..., None]; o[..., :3] = o[..., :3] * (1 - m) + 255 * m
    m = (1 - suave(-px, px, fora))[..., None]; o[..., :3] = o[..., :3] * (1 - m) + cor * m; return img(o)

def fundo(z, c, dentro, fora, raios=20, forca=.10):
    x, y = grade(z, c); r = np.hypot(x, y) / z; t = suave(.02, .62, r)[..., None]; o = mist(dentro, fora, t); a = np.arctan2(y, x) / (2 * math.pi) * raios; s = suave(.42, .58, np.abs((a % 1) - .5) * 2)
    o = o * (1 + forca * (s - .5) * suave(.05, .4, r) * 2)[..., None]; return img(o).convert("RGBA")

def faiscas(z, p, ang, n, tam, semente=3, cores=((255, 232, 140), (255, 176, 40), (255, 84, 8))):
    """Faíscas saindo de p, com o clarão em volta. Devolve a luz (RGB, para somar)."""
    rn = np.random.default_rng(semente); im = Image.new("RGB", (z, z)); d = ImageDraw.Draw(im); p = np.array(p) * z
    for i in range(n):
        a = ang + rn.normal(0, .38); v = tam * z * rn.uniform(.45, 1.35); g = rn.uniform(.1, .55) * tam * z; l = rn.uniform(.0016, .0050) * z; ini = rn.uniform(.06, .5); q = 14; pts = [p + np.array([math.cos(a), math.sin(a)]) * v * (ini + (1 - ini) * k / q) + np.array([0, g * (ini + (1 - ini) * k / q) ** 2]) for k in range(q + 1)]
        for k in range(q):
            t = k / q; c = mist(cores[0], cores[1], min(1, t * 2)) if t < .5 else mist(cores[1], cores[2], (t - .5) * 2); w = l * (1 - .8 * abs(t - .35) / .65); d.line([tuple(pts[k]), tuple(pts[k + 1])], fill=tuple(int(x) for x in c), width=max(1, int(w * 2)))
    s = np.asarray(im, np.float32); b1 = np.asarray(im.filter(ImageFilter.GaussianBlur(z * .006)), np.float32); b2 = np.asarray(im.filter(ImageFilter.GaussianBlur(z * .022)), np.float32)
    x, y = grade(z, tuple(p / z)); nu = np.exp(-(np.hypot(x, y) / z / .024) ** 2)[..., None] * np.array([255, 214, 120], np.float32); L = s * 1.15 + b1 * .8 + b2 * .7 + nu * .30; return 255 * (1 - np.exp(-L / 190))

def letreiro(z, linhas, larg):
    """O nome do jogo em letras gordas, com volume. linhas: [(texto, cores ou cor, contorno, tamanho)]. Devolve RGBA recortado."""
    W = int(z * 1.3); im = Image.new("RGBA", (W, W)); y = W * .2; cam = []
    for txt, cores, cont, tam in linhas:
        f = ImageFont.truetype(f"{RAIZ}/fontes/titulo.ttf", int(tam * z)); larguras = [f.getlength(c) * .965 for c in txt]; x = (W - sum(larguras)) / 2
        for i, c in enumerate(txt): cam.append((c, x + larguras[i] / 2, y, f, cores[i % len(cores)], cont, [-4, 3, -2, 4, -3][i % 5])); x += larguras[i]
        y += tam * z * .80
    def glifo(c, f, g, st): L = int(f.size * 2); m = Image.new("L", (L, L)); ImageDraw.Draw(m).text((L / 2, L / 2), c, font=f, fill=255, anchor="mm", stroke_width=int(st), stroke_fill=255); return m.rotate(g, Image.BICUBIC)
    def camada(st, cor, dy=0.0, grad=False):
        for c, x, yy, f, k, cont, g in cam:
            m = glifo(c, f, g, st * f.size); q = k if cor == "letra" else cont if cor == "contorno" else cor; pos = (int(x - m.width / 2), int(yy + f.size * .5 - m.height / 2 + dy * f.size))
            if grad: a = np.asarray(m, np.float32); h = np.linspace(0, 1, m.height)[:, None]; t = suave(.33, .70, h); o = np.zeros((m.height, m.width, 4), np.float32); o[..., :3] = mist(np.minimum(np.array(q) * 1.0 + 62, 255), np.array(q) * .80, np.repeat(t, m.width, 1)[..., None]); o[..., 3] = a; s = img(o)
            else: s = cheio(q, m)
            im.alpha_composite(s, pos)
    for k in range(8, 0, -1): camada(.176, TINTA, .012 * k)
    camada(.176, TINTA); camada(.128, "contorno"); camada(.040, TINTA); camada(0, "letra", 0, True)
    for c, x, yy, f, k, cont, g in cam:      # um risco de luz no alto de cada letra
        m = glifo(c, f, g, 0); s = np.asarray(m, np.float32); d = np.asarray(m.transform(m.size, Image.AFFINE, (1, 0, 0, 0, 1, -f.size * .045)), np.float32); h = np.linspace(0, 1, m.height)[:, None]; im.alpha_composite(cheio((255, 255, 255), img(np.clip(s - d, 0, 255) * .75 * (h < .52))), (int(x - m.width / 2), int(yy + f.size * .5 - m.height / 2)))
    im = im.crop(im.getbbox()); return im.resize((int(larg * z), int(larg * z * im.height / im.width)), Image.LANCZOS)

def derrapa(z, pasta, n, giro=-.32 + math.pi * .75):      # com este giro, o rosto fica contra o gomo amarelo
    ab = lambda s: Image.open(f"{pasta}/{n}_{s}.png").convert("RGBA").resize((z, z), Image.LANCZOS); P = json.load(open(f"{pasta}/{n}.json")); kart, cena, chao = ab("kart"), ab("fumaca"), ab("chao"); cb = P["cabeca"]
    f = fundo(z, (cb[0], cb[1]), (70, 190, 255), (10, 52, 160)); f.alpha_composite(sombrinha(z, (cb[0] + .020, cb[1] + .004), .262, giro, (.012, .021), .96))
    frente = Image.new("RGBA", (z, z)); x, y = grade(z, (.5, .5)); base = min(P[r][3] for r in ("roda_fe", "roda_fd", "roda_te", "roda_td"))
    m = np.asarray(chao.getchannel("A"), np.float32) * suave(-.09, .03, y / z + .5 - base); c2 = chao.copy(); c2.putalpha(img(m)); frente.alpha_composite(c2)
    s = engorda(cena.getchannel("A"), z * .0065); frente.alpha_composite(cheio(TINTA, s.filter(ImageFilter.GaussianBlur(z * .0012)))); frente.alpha_composite(cena)
    a = np.asarray(frente, np.float32).copy(); L = np.zeros((z, z, 3), np.float32)
    r = "roda_te" if P["roda_te"][4] < P["roda_td"][4] else "roda_td"; p0 = (P[r][2] + .004, P[r][3] - .010); L += faiscas(z, p0, -.95, 44, .150, 5) + faiscas(z, p0, .15, 34, .130, 8)
    al = a[..., 3:] / 255; na = np.maximum(al, np.clip(L.max(2, keepdims=True) / 255, 0, 1)); rgb = np.where(na > 0, (a[..., :3] * al + L) / np.maximum(na, 1e-3), 0); frente = img(np.concatenate([np.minimum(rgb, 255), na * 255], 2)); return f, frente

def pneu(z, pasta, n):
    f = fundo(z, (.5, .42), (255, 226, 84), (250, 108, 16), 20, .12); q = int(z * .735); p = Image.open(f"{pasta}/{n}_pneu.png").convert("RGBA").resize((q, q), Image.LANCZOS); c = Image.new("RGBA", (z, z)); c.paste(p, ((z - q) // 2, int(z * .448 - q / 2))); p = c; frente = Image.new("RGBA", (z, z)); al = p.getchannel("A")
    so = cheio((90, 20, 0), al.point(lambda v: int(v * .55))).filter(ImageFilter.GaussianBlur(z * .014)); frente.alpha_composite(so, (0, int(z * .016))); frente.alpha_composite(cheio((255, 255, 255), engorda(al, z * .008))); frente.alpha_composite(p)
    t = letreiro(z, [("Frevo", [(255, 255, 255)], VERM, .175), ("Kart", [(255, 214, 32)], (20, 84, 196), .195)], .485); frente.alpha_composite(t, ((z - t.width) // 2, int(z * .796 - t.height))); return f, frente

def mascara(z, tipo):
    s = 4; m = Image.new("L", (z * s, z * s)); d = ImageDraw.Draw(m)
    if tipo == "circulo": d.ellipse((0, 0, z * s - 1, z * s - 1), fill=255)
    else: d.rounded_rectangle((0, 0, z * s - 1, z * s - 1), radius=int(z * s * .225), fill=255)
    return m.resize((z, z), Image.LANCZOS)
def visivel(f, q): t = f[0].copy(); t.alpha_composite(f[1]); z = t.width; b = z // 6; return t.crop((b, b, z - b, z - b)).resize((q, q), Image.LANCZOS)
def corta(im, tipo): o = im.copy(); o.putalpha(mascara(im.width, tipo)); return o
def uma_cor(z):
    """Versão de uma cor só, para os ícones temáticos: o pneu com a sombrinha dentro."""
    x, y = grade(z, (.5, .5)); r = np.hypot(x, y) / z; a = np.arctan2(y, x) / (2 * math.pi); px = 1.0 / z; g = (a * 8 + .5) % 1; dente = suave(.36, .44, np.abs((a * 18) % 1 - .5) * 2); R = .272
    pn = (1 - suave(-px, px, r - (R + .020 * dente))) * suave(-px, px, r - R * .74); lim = R * .62 * (1 - .10 * np.sin(g * math.pi)); vao = np.minimum(g, 1 - g) * r * (2 * math.pi / 8); som = (1 - suave(-px, px, r - lim)) * suave(.0035, .0035 + 2 * px, vao) * suave(-px, px, r - .030)
    o = np.full((z, z, 4), 255, np.float32); o[..., 3] = np.clip(pn + som, 0, 1) * 255; return img(o)
def prova(fs, arq):
    """Folha de prova: cada ícone grande, redondo e em tamanhos de celular, no claro e no escuro."""
    W = 1500; H = 560 * len(fs); o = Image.new("RGB", (W, H), (236, 238, 243)); d = ImageDraw.Draw(o); d.rectangle((1040, 0, W, H), fill=(22, 26, 38))
    for i, f in enumerate(fs):
        y = 30 + i * 560; g = visivel(f, 1024)
        for k, (t, q, x) in enumerate((("quadrado", 500, 30), ("circulo", 460, 556))): s = corta(g.resize((q, q), Image.LANCZOS), t); o.paste(s, (x, y + (500 - q) // 2), s)
        x = 1060
        for q in (144, 96, 72, 48, 36):
            for k, t in enumerate(("quadrado", "circulo")): s = corta(g.resize((q, q), Image.LANCZOS), t); o.paste(s, (x if q < 144 else 1060 + k * 170, y + 20 + k * 110 + 170 if q < 144 else y), s)
            x += q + 24 if q < 144 else 0
    o.save(arq)

def grava(f, outra):
    D = f"{RAIZ}/icones"; os.makedirs(D, exist_ok=True); g = visivel(f, 1024); g.convert("RGB").save(f"{D}/loja_1024.png", optimize=True); g.resize((512, 512), Image.LANCZOS).convert("RGB").save(f"{D}/loja_512.png", optimize=True)
    corta(g.resize((512, 512), Image.LANCZOS), "quadrado").save(f"{RAIZ}/icone.png", optimize=True)
    f[0].resize((432, 432), Image.LANCZOS).convert("RGB").save(f"{D}/android_fundo.png", optimize=True); f[1].resize((432, 432), Image.LANCZOS).save(f"{D}/android_frente.png", optimize=True); uma_cor(432).save(f"{D}/android_uma_cor.png", optimize=True); corta(visivel(f, 192), "quadrado").save(f"{D}/android_192.png", optimize=True)
    m = Image.new("RGBA", (1024, 1024)); c = corta(g.resize((824, 824), Image.LANCZOS), "quadrado"); so = Image.new("RGBA", (1024, 1024)); so.paste((0, 0, 0, 110), (100, 112), c.getchannel("A")); m.alpha_composite(so.filter(ImageFilter.GaussianBlur(14))); m.alpha_composite(c, (100, 100)); m.save(f"{D}/mac.png", optimize=True)
    if outra: visivel(outra, 1024).convert("RGB").save(f"{D}/outra_1024.png", optimize=True)

if __name__ == "__main__":
    A = argparse.ArgumentParser(); A.add_argument("pasta"); A.add_argument("--nome", default="a"); A.add_argument("--pneu", default="p"); A.add_argument("--qual", default="derrapa"); A.add_argument("--so", default=""); A.add_argument("--prova"); A.add_argument("--grava", action="store_true"); A.add_argument("--z", type=int, default=1920); a = A.parse_args()
    fs = {}
    for n in a.nome.split(","):
        if n and a.so != "pneu": fs["derrapa" + n] = derrapa(a.z, a.pasta, n)
    for n in a.pneu.split(","):
        if n and a.so != "derrapa" and os.path.exists(f"{a.pasta}/{n}_pneu.png"): fs["pneu" + n] = pneu(a.z, a.pasta, n)
    if a.prova: prova(list(fs.values()), a.prova)
    if a.grava: q = [k for k in fs if k.startswith(a.qual)][0]; o = [k for k in fs if not k.startswith(a.qual)]; grava(fs[q], fs[o[0]] if o else None)
