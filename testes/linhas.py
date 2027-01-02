"""Acha duas armadilhas do GDScript escrito em linhas compactas e uma dos shaders:
1. num `if` de uma linha só com outro `if` dentro, o `elif`/`else` da linha seguinte pertence ao de dentro, e não ao de fora;
2. em `for x in l: faz(x); return r`, o `return` está dentro do laço, que acaba na primeira volta;
3. shader que soma luz (`blend_add`) sem `fog_disabled`: a névoa entra somada, e o brilho vira um retângulo claro.
    python3 testes/linhas.py            # todos os scripts do projeto"""
import re, sys, glob, os
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ruim = 0
def limpa(l):
    """Tira textos e comentários, para não confundir dois-pontos de texto com os do comando."""
    l = re.sub(r'"(?:\\.|[^"\\])*"', '""', l); l = re.sub(r"'(?:\\.|[^'\\])*'", "''", l); return l.split("#")[0].rstrip()
def ifs(l):
    """Quantos `if` abrem bloco nesta linha (os do tipo `a if b else c` não contam)."""
    n = 0; prof = 0; i = 0; pend = 0; fala = True
    for t in re.findall(r"\w+|[()\[\]{}:;]|[^\w\s]", l):
        if t in "([{": prof += 1
        elif t in ")]}": prof -= 1
        elif prof == 0:
            if fala and t in ("if", "elif", "for", "while", "else"): pend += t in ("if", "elif"); n += t in ("if", "elif"); fala = False; continue
            if t in (":", ";"): fala = True; continue
        fala = False
    return n
for f in sorted(glob.glob(RAIZ + "/scripts/*.gd") + glob.glob(RAIZ + "/testes/*.gd") + glob.glob(RAIZ + "/tools/*.gd")):
    ls = open(f).read().split("\n")
    for i, l in enumerate(ls):
        c = limpa(l); t = re.match(r"\t*", c).group()
        for m in re.finditer(r"\b(?:for \w+(?:\s*:\s*\w+)? in|while)\b", c):
            corpo = c[m.end():]; prof = 0; ini = -1
            for j, x in enumerate(corpo):
                prof += (x in "([{") - (x in ")]}")
                if prof < 0: break
                if x == ":" and prof == 0: ini = j; break
            if ini >= 0 and re.search(r";\s*(return|break)\b", corpo[ini:]) and not re.search(r"\b(if|while)\b", re.split(r";\s*(?:return|break)\b", corpo[ini:])[0]): ruim += 1; print(f"{os.path.relpath(f, RAIZ)}:{i + 1}: laço que acaba na primeira volta: {l.strip()[:150]}")
        if not re.match(r"\t*(if|elif|for|while)\b", c) or c.endswith(":"): continue
        k = i + 1
        while k < len(ls) and limpa(ls[k]).strip() == "": k += 1
        if k < len(ls) and re.match(re.escape(t) + r"(elif|else)\b", limpa(ls[k])) and ifs(c) > 1: ruim += 1; print(f"{os.path.relpath(f, RAIZ)}:{i + 1}: {l.strip()[:150]}")
# Shader que soma luz ao que há atrás (blend_add) não pode receber névoa: ela entraria somada, e o brilho viraria um retângulo claro.
for f in sorted(glob.glob(RAIZ + "/shaders/*.gdshader")):
    m = re.search(r"render_mode([^;]*);", open(f).read())
    if m and "blend_add" in m[1] and "fog_disabled" not in m[1]: ruim += 1; print(f"{os.path.relpath(f, RAIZ)}: soma luz sem fog_disabled")
print("LINHAS:", "PASSOU" if not ruim else f"{ruim} para olhar"); sys.exit(ruim > 0)
