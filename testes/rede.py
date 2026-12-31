#!/usr/bin/env python3
"""Abre várias cópias do jogo, sem tela, numa mesma sala, e confere se todas viram a mesma corrida.

    python3 testes/rede.py                         três jogos, corrida curta
    python3 testes/rede.py --modo batalha --gente 4 --atraso 80 --treme 30 --perde 3
    python3 testes/rede.py --caso cai              alguém some no meio da corrida
    python3 testes/rede.py --tudo                  a bateria inteira, de três em três (uns cinco minutos)
    python3 testes/rede.py --tudo --pronto pasta   a mesma bateria com o jogo empacotado (antes: tools/pacote_teste.sh pasta)

--atraso, --treme (ms) e --perde (%) passam o tráfego por uma rede ruim de mentira.
"""
import argparse, asyncio, json, os, random, signal, subprocess, sys, tempfile, time, bisect, math

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QUEM = ["mel", "passinho", "governo", "quackbo", "amandinha", "sahur", "ursa", "boi"]
NOME = ["Ana", "Biu", "Cida", "Duda", "Elza", "Fred", "Gil", "Hugo"]
ruim = 0
def diz(certo, o):
    global ruim; ruim += not certo; print(("ok      " if certo else "FALHOU  ") + o)

class Ruim(asyncio.DatagramProtocol):
    """Um lado do caminho: recebe dos convidados e entrega ao dono por uma porta diferente para cada um."""
    def __init__(s, alvo, a): s.alvo, s.a, s.ida, s.n, s.seg, s.t0 = alvo, a, {}, 0, {}, time.time()
    def connection_made(s, t): s.t = t
    def soma(s, b, sobe): k = int(time.time()); v = s.seg.setdefault(k, [0, 0]); v[sobe] += len(b) + 28; s.n += 1      # 28: cabeçalhos de IP e UDP, que também passam pela rede
    def talvez(s, f):
        if s.a.apaga:      # a rede some por uns segundos no meio da corrida
            q, d = map(float, s.a.apaga.split(":")); k = time.time() - s.t0
            if q <= k < q + d: return
        if random.random() * 100 < s.a.perde: return
        asyncio.get_event_loop().call_later(max(0, s.a.atraso / 2 + random.uniform(0, s.a.treme)) / 1000, f)
    def datagram_received(s, b, de):
        s.soma(b, 1)
        if de not in s.ida: s.ida[de] = None; asyncio.ensure_future(s.abre(de, b)); return
        if s.ida[de]: s.talvez(lambda: s.ida[de].sendto(b))
    async def abre(s, de, b):
        dono = s
        class Volta(asyncio.DatagramProtocol):
            def datagram_received(v, x, _): dono.soma(x, 0); dono.talvez(lambda: dono.t.sendto(x, de))
        t, _ = await asyncio.get_event_loop().create_datagram_endpoint(Volta, remote_addr=s.alvo); s.ida[de] = t; t.sendto(b)

def erro_de_posicao(D, et):
    """Onde cada aparelho desenhou o kart dos outros, comparado com onde ele estava de verdade no aparelho do dono."""
    e, ev, el = [], [], []
    for i, dono in enumerate(D):
        for k in range(8):
            v = [(f[0], q) for f in dono["fotos"] if f[2] == et for q in f[1] if q[0] == k and q[1]]
            if len(v) < 10: continue
            T = [x[0] for x in v]
            for j, outro in enumerate(D):
                if i == j: continue
                for f in outro["fotos"]:
                    if f[2] != et: continue      # cada etapa tem o seu relógio
                    for q in f[1]:
                        if q[0] != k or q[1] or f[0] < T[0] or f[0] > T[-1]: continue
                        n = min(max(bisect.bisect(T, f[0]), 1), len(T) - 1); a, b = v[n - 1], v[n]
                        if b[0] - a[0] > .2: continue
                        g = (f[0] - a[0]) / max(1e-6, b[0] - a[0]); x = a[1][2] + (b[1][2] - a[1][2]) * g; z = a[1][3] + (b[1][3] - a[1][3]) * g
                        e.append(math.hypot(q[2] - x, q[3] - z)); el.append(q[5] == a[1][5])
    return e, el

TUDO = {
    "limpa": "--gente 3 --metros 350",
    "coladas": "--gente 4 --metros 170 --etapas 4 --limite 150",
    "ruim": "--gente 3 --metros 350 --atraso 80 --treme 30 --perde 3 --movel",
    "golpes": "--gente 2 --metros 900 --golpes --atraso 60 --treme 20 --perde 2",
    "copa": "--gente 2 --modo copa --metros 250 --etapas 2 --maquina 0",
    "eliminacao": "--gente 2 --modo eliminacao --vez 2.5",
    "batalha": "--gente 2 --modo batalha --vez 22 --golpes",
    "moedas": "--gente 2 --modo moedas --vez 16",
    "cai": "--gente 3 --metros 350 --caso cai",
    "some": "--gente 2 --metros 250 --caso some",      # com dois é que o pacote antigo fechava sozinho
    "larga": "--gente 3 --metros 350 --caso larga",
    "dono_cai": "--gente 2 --metros 900 --caso dono_cai",
    "fecha": "--gente 2 --metros 900 --caso fecha",
    "atrasado": "--gente 2 --metros 350 --caso atrasado",
    "versao": "--gente 2 --metros 250 --caso versao",
    "trava": "--gente 3 --metros 300 --trava 18",
    "apagao": "--gente 2 --metros 500 --atraso 30 --apaga 13:5",
    "procura": "--gente 2 --metros 250 --caso procura",
    "menu": "--gente 3 --metros 250 --caso menu --etapas 2 --limite 100",
}
SOME = ("cai", "larga", "some")      # casos em que o último convidado vai embora: na corrida, pelo menu ou enquanto a rua dele ainda carrega
def bateria(so, extra):
    """Três salas por vez: mais do que isso disputa o processador e estraga a medida."""
    fila = [n for n in TUDO if not so or n in so]; anda = {}; mal = []; porta = 24810; t0 = time.time()
    while fila or anda:
        while fila and len(anda) < 3:
            n = fila.pop(0); f = tempfile.NamedTemporaryFile("w+", suffix=f"_{n}.txt", delete=False); anda[n] = (subprocess.Popen([sys.executable, os.path.abspath(__file__), *TUDO[n].split(), *extra, "--porta", str(porta)], stdout=f, stderr=subprocess.STDOUT), f); porta += 1000
        for n, (p, f) in list(anda.items()):
            if p.poll() is None: continue
            f.seek(0); txt = f.read(); del anda[n]; print(f"== {n}: {txt.strip().splitlines()[-1]}", flush=True)
            for l in txt.splitlines():
                if l.startswith("FALHOU") or "erro de posição" in l: print("     " + l.strip(), flush=True)
            if p.returncode: mal.append(n); print(f"     tudo em {f.name}", flush=True)
        time.sleep(.2)
    print("BATERIA DA REDE:", "PASSOU" if not mal else "FALHOU em " + ", ".join(mal), f"em {time.time() - t0:.0f} s"); sys.exit(len(mal) > 0)

async def main():
    p = argparse.ArgumentParser(); A = p.add_argument
    A("--gente", type=int, default=3); A("--modo", default="rapida"); A("--pista", default="santo_amaro"); A("--metros", default="450"); A("--atraso", type=float, default=0); A("--treme", type=float, default=0); A("--perde", type=float, default=0)
    A("--etapas", type=int, default=1); A("--caso", default=""); A("--porta", type=int, default=24810); A("--limite", type=int, default=85); A("--vez", default="4"); A("--maquina", default="1"); A("--golpes", action="store_true"); A("--mudo", action="store_true"); A("--pronto"); A("--movel", action="store_true"); A("--fotos"); A("--apaga", default=""); A("--trava", default=""); A("--so"); A("--meus", type=int, default=0); A("--qual", default="1"); A("--tudo", nargs="*")
    a = p.parse_args()
    if a.tudo is not None: bateria(a.tudo, ["--pronto", os.path.abspath(a.pronto)] if a.pronto else [])
    pasta = tempfile.mkdtemp(prefix="rede_"); P = []; pr = None; t0 = time.time(); porta = a.porta
    if a.atraso or a.treme or a.perde or a.apaga: porta = a.porta + 500; _, pr = await asyncio.get_event_loop().create_datagram_endpoint(lambda: Ruim(("127.0.0.1", a.porta), a), local_addr=("127.0.0.1", porta))
    def abre(i, *mais):
        u = [f"--papel={'convidado' if i else 'dono'}", f"--porta={porta if i else a.porta}", f"--modo={a.modo}", f"--corre={a.pista}", f"--quantos={a.gente}", f"--metros={a.metros}", f"--quem={QUEM[i]}", f"--nome={NOME[i]}", f"--etapas={a.etapas}", f"--maquina={a.maquina}", f"--diario={pasta}/{i}.json", *mais]
        if a.modo not in ("rapida", "copa"): u.append(f"--vez={a.vez}")
        u.append(f"--procura_em={a.porta + 1}")      # cada sala de teste com a sua porta de procura
        if a.caso == "menu": u.append("--menu")
        if a.golpes: u.append("--golpes")
        if a.movel and i: u.append("--movel")      # os convidados simulam a 60 passos por segundo, como no celular
        tela = ["--headless"]
        if a.fotos and i == 0: os.makedirs(a.fotos, exist_ok=True); u += [f"--fotos={os.path.abspath(a.fotos)}", f"--metros={a.meus or a.metros}", f"--qual={a.qual}"] + ([f"--so={a.so}"] if a.so else []); tela = ["--rendering-driver", "vulkan", "--resolution", "1280x720"]      # o dono termina antes, para se ver a plateia
        f = open(f"{pasta}/{i}.txt", "w"); P.append(subprocess.Popen((["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] if a.fotos and i == 0 else []) + ([os.path.join(a.pronto, "teste.x86_64")] if a.pronto else ["godot", "--path", AQUI, "res://testes/rede.tscn"]) + [*tela, "--audio-driver", "Dummy", "--", *u], stdout=f, stderr=subprocess.STDOUT, start_new_session=True, env={**os.environ, **({} if a.fotos and i == 0 else {"XDG_DATA_HOME": f"{pasta}/casa{i}"})}))      # cada aparelho com o seu progresso guardado
    abre(0, *(["--cai=5"] if a.caso == "dono_cai" else ["--larga=5"] if a.caso == "fecha" else ["--anuncia"] if a.caso == "procura" else [])); await asyncio.sleep(.5)
    for i in range(1, a.gente): abre(i, *([f"--trava={a.trava}"] if a.trava and i == a.gente - 1 else []), *([f"--{a.caso}=5"] if a.caso in SOME and i == a.gente - 1 else ["--procura"] if a.caso == "procura" else []))
    if a.caso == "atrasado": abre(a.gente, "--chega=14")
    if a.caso == "versao": abre(a.gente, "--versao=0.1")
    while any(q.poll() is None for q in P) and time.time() - t0 < a.limite: await asyncio.sleep(.25)
    for i, q in enumerate(P):
        if q.poll() is None: diz(False, f"{NOME[i]} não terminou em {a.limite} s"); os.killpg(q.pid, signal.SIGKILL)      # com tela, o jogo é filho do xvfb-run: cai a família inteira
    for i, q in enumerate(P):
        if q.returncode and not (a.caso in ("cai", "some") and i == a.gente - 1 or a.caso == "dono_cai" and i == 0): diz(q.returncode == -signal.SIGKILL, f"{NOME[i]} quebrou (código {q.returncode})")      # os que o próprio teste desliga não contam
    D = []
    for i in range(len(P)):
        txt = open(f"{pasta}/{i}.txt").read(); erros = [l for l in txt.splitlines() if "SCRIPT ERROR" in l or "USER ERROR" in l or l.startswith("ERROR")]
        if not a.mudo: print("\n".join("   " + l for l in txt.splitlines() if l.startswith(NOME[i] + " ")))
        erros = [l for l in erros if "leaked" not in l and "still in use" not in l and "RID" not in l and "Orphan" not in l]
        if a.pronto: erros = [l for l in erros if not ("'tree_exited'" in l and "callable" in l)]      # o motor 4.6.3 empacotado diz isto ao fechar e reabrir uma sala até num projeto vazio; a ligação que sobra é a mesma e segue valendo
        diz(not erros, f"{NOME[i]}: sem erro de script" + ("" if not erros else f" ({len(erros)}: {erros[0][:150]})"))
        D.append(json.load(open(f"{pasta}/{i}.json")) if os.path.exists(f"{pasta}/{i}.json") else None)
    vivos = [i for i in range(a.gente) if D[i] and not (a.caso in SOME and i == a.gente - 1)]
    if a.caso in ("dono_cai", "fecha"):      # quem fechou a sala se despede; quem perdeu a rede, não: o recado é outro
        for i in range(1, a.gente): diz(D[i] and any("caiu:" in e[1] and ("Quem abriu" if a.caso == "fecha" else "conexão") in e[1] for e in D[i]["eventos"]), f"{NOME[i]} foi avisado do que houve com a sala")
    elif a.caso == "versao":
        diz(any("versão" in e[1] for e in (D[-1] or {"eventos": []})["eventos"]), "a versão diferente foi recusada com explicação")
    if a.caso == "menu": av = [x for i in vivos for x in D[i]["avisos"]]; diz(not av, "o caminho pelos botões funcionou do título ao resultado" + (": " + "; ".join(av) if av else ""))
    if a.caso not in ("dono_cai", "fecha"):
        diz(len(vivos) == a.gente - (a.caso in SOME) and all(len(D[i]["placares"]) == a.etapas for i in vivos), f"todos viram {a.etapas} placar(es)")
        if vivos and all(D[i]["placares"] for i in vivos):
            for n in range(a.etapas):
                T = [D[i]["placares"][n] for i in vivos if len(D[i]["placares"]) > n]; diz(all(t == T[0] for t in T), f"o placar {n + 1} é o mesmo nos {len(T)} aparelhos"); tm = [q[1] for q in T[0]]
                if a.modo in ("rapida", "copa"): diz(all(x <= y for x, y in zip(tm, tm[1:])), "os tempos crescem do primeiro ao último")
            if a.modo == "copa": diz(all(D[i]["pontos"] == D[vivos[0]]["pontos"] for i in vivos), "os pontos da copa são os mesmos")
        e, el = [], []
        for n in range(a.etapas): x, y = erro_de_posicao([D[i] for i in vivos], n); e += x; el += y
        e.sort(); lug = sum(el) / len(el) if el else 1
        if e: print(f"        erro de posição: mediana {e[len(e) // 2]:.2f} m, 95% abaixo de {e[int(len(e) * .95)]:.2f} m, 99% de {e[int(len(e) * .99)]:.2f} m, pior {e[-1]:.2f} m; ordem igual em {lug * 100:.0f}% das vezes; saltos {[D[i].get('saltos') for i in vivos]}"); diz(e[len(e) // 2] < .6 and e[int(len(e) * .95)] < 3.0, "os karts dos outros andam no lugar certo")
    if pr:      # os dez segundos mais cheios são a corrida; o resto é sala e carga
        g = sorted(pr.seg.values(), key=sum)[-10:]; n = max(1, a.gente - 1); m = [sum(x[i] for x in g) / len(g) / 1024 for i in (0, 1)]; print(f"        tráfego na corrida: o dono manda {m[0]:.1f} KB/s e recebe {m[1]:.1f} KB/s; por convidado, {m[0] / n:.1f} descendo e {m[1] / n:.1f} subindo")
    print("REDE:", "PASSOU" if ruim == 0 else f"FALHOU ({ruim})", f"em {time.time() - t0:.0f} s; diários em {pasta}"); sys.exit(ruim > 0)
asyncio.run(main())
