#!/usr/bin/env python3
"""A maratona: várias pessoas em casas diferentes correm sem parar na mesma sala, enquanto tudo dá errado à volta delas. Linux, como root (testes/internet.py).

    python3 testes/maratona.py                     # seis pessoas, dez minutos
    python3 testes/maratona.py --gente 8 --min 20 --semente 7
    python3 testes/maratona.py --so cala,rede      # só estes tropeços
    python3 testes/maratona.py --carga             # celulares lentos: os tropeços acontecem com a rua ainda montando
    python3 testes/maratona.py --varia             # e ainda os modos, os pilotos, as frases, quem sai pelo menu, quem muda o acesso, celular engasgado e lixo nas portas

A cada rodada: um a três tropeços sorteados, e depois sossego até todo mundo estar de novo na mesma sala e ver o placar de uma corrida inteira.
Se isso não acontece em --prazo segundos, a rodada falhou, e o que cada um via sai na tela. O tempo todo, três coisas não podem durar: vigia().
"""
import sys, os, json, time, random, signal, argparse, tempfile, subprocess, statistics
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, RAIZ + "/testes"); sys.dont_write_bytecode = True
from internet import Internet; from casas import Nuvem, SERVICO
NOME = ["Ana", "Biu", "Cida", "Duda", "Elza", "Fred", "Gil", "Hugo"]; QUEM = ["mel", "passinho", "governo", "quackbo", "amandinha", "sahur", "ursa", "boi"]
CASAS = [("fibra", "porta"), ("4g", "cgnat"), ("wifi_ruim", "cone"), ("cabo", "linux"), ("fibra", "simetrico"), ("4g", "cgnat"), ("fibra", "aberto"), ("cabo", "sem_udp")]
LIXO = """
import socket, random, os, time
ps = {int(l.split()[1].split(":")[1], 16) for l in open("/proc/net/udp").readlines()[1:]}; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
for i in range(6000):
    b = os.urandom(random.choice([1, 8, 20, 44, 120, 700, 1300])); b = random.choice([b"", bytes([random.randrange(240, 256), 0, 2]), b"\\x01\\x01\\x00\\x0c\\x21\\x12\\xa4\\x42", b"\\x8f\\xff", b'{"jogo": "frevokart", "id": ']) + b
    for p in ps: s.sendto(b, ("127.0.0.1", p))
    if i % 40 == 0: time.sleep(.02)
"""
OUTRAS = [("4g", "cgnat"), ("fibra", "cone"), ("wifi_ruim", "porta"), ("4g_fraco", "cgnat"), ("fibra", "linux"), ("adsl", "porta")]

class Pessoa:
    def __init__(s, m, i): s.m = m; s.i = i; s.nome = NOME[i]; s.casa = m.net.casa(*CASAS[i]); s.ap = m.net.aparelho(f"p{i}", s.casa); s.p = None; s.log = None; s.pos = 0; s.v = {}; s.quando = 0; s.vez = 0; s.erros = []; s.calado = False; s.mem = []; s.placares = {}; s.hist = []; s.mal = {}
    def abre(s, *mais):
        s.vez += 1; s.arq = f"{s.m.dir}/{s.nome}_{s.vez}.txt"; s.pos = 0; s.v = {}; s.quando = time.time(); s.mem = []; e = {**os.environ, "XDG_DATA_HOME": f"{s.m.dir}/casa{s.i}"}
        for v in ("HTTP_PROXY", "HTTPS_PROXY", "http_proxy", "https_proxy"): e.pop(v, None)
        cmd = ([s.m.a.pronto + "/teste.x86_64"] if s.m.a.pronto else ["godot", "--path", RAIZ, "res://testes/maratona.tscn"]) + ["--headless", "--audio-driver", "Dummy", "--"] + (["--cena=maratona"] if s.m.a.pronto else [])
        s.p = subprocess.Popen(s.ap.dentro(cmd + [f"--papel={'dono' if s.i == 0 and s.vez == 1 else 'convidado'}", f"--servico={SERVICO}", f"--codigo_em={s.m.dir}/codigo.txt", f"--quem={QUEM[s.i]}", f"--nome={s.nome}", f"--metros={s.m.a.metros}", *(["--movel"] if CASAS[s.i][0].startswith("4g") else []), *(["--varia"] if s.m.a.varia else []), *(["--carga"] if s.m.a.carga else []), *mais]), stdout=open(s.arq, "w"), stderr=subprocess.STDOUT, env=e, start_new_session=True)
    def vivo(s): return s.p is not None and s.p.poll() is None
    def le(s):
        if not s.p: return
        with open(s.arq, "rb") as f: f.seek(s.pos); b = f.read()
        k = b.rfind(b"\n") + 1; s.pos += k
        for l in b[:k].decode("utf8", "replace").splitlines():
            if l.startswith("#{"):
                try: s.v = json.loads(l[1:])
                except ValueError: continue
                s.quando = time.time(); T = s.v["T"]
                if T and s.v["fala"]: s.placares[(s.v["sala"], s.v["era"], s.v["de"], T[0])] = T[1]
            elif "ERROR" in l and not any(x in l for x in ("leaked", "still in use", "RID", "Orphan", "'tree_exited'")): s.erros.append(l); s.m.conta(f"{s.nome}: {l}")
            elif l.strip() and not l.startswith(("Godot", "   at", "WARNING", "     ")): s.hist.append((time.time() - s.m.t0, l))
    def rss(s):
        try: return int(open(f"/proc/{s.pid_jogo()}/statm").read().split()[1]) * 4 // 1024
        except (OSError, TypeError): return 0
    def pid_jogo(s):      # o jogo é filho do ip netns exec? não: o exec troca o processo, e o número é o mesmo
        return s.p.pid if s.vivo() else None

class Maratona:
    def __init__(s, a):
        s.a = a; s.t0 = time.time(); s.dir = tempfile.mkdtemp(prefix="maratona_"); s.net = Internet(); s.nuv = Nuvem(s.net, not a.sem_turn); s.net.liga(); s.ruim = []; s.P = [Pessoa(s, i) for i in range(a.gente)]; s.juntas = []; s.corridas = 0; s.vistas = {}; s.fatos = []
    def conta(s, x): x = f"{time.time() - s.t0:6.1f} s  {x}"; s.fatos.append(x); print(x, flush=True)
    def olha(s):
        for p in s.P: p.le()
        for p in s.P:
            for k, T in p.placares.items(): s.vistas.setdefault(k, {}).setdefault(T, set()).add(p.nome)
        s.vigia()
    def vigia(s):
        """Correndo, com a ligação de pé e ninguém parado: a rua pronta de alguém que quem cuida da sala não conhece, um kart que a máquina não devolve e alguém que não conta onde está são defeitos, e não azar."""
        ag = time.time(); bom = lambda x: x.vivo() and not x.calado and not getattr(x, "engasga", 0) and ag - x.quando < 2.5; d = next((p for p in s.P if bom(p) and p.v.get("dono")), None)
        for p in s.P:
            v = p.v; ok = d and p is not d and bom(p) and v.get("fala") and v.get("ja") and v.get("correndo") and v.get("tj", -1) > 0 and not v.get("T") and all(v.get(k) == d.v.get(k) for k in ("sala", "era", "n"))
            for k, mal in (("tem a rua pronta, e quem cuida da sala não sabe", ok and p.nome not in d.v.get("ruas", [])), ("não recebeu o kart de volta da máquina", ok and v.get("maquina")), ("não conta aos outros onde está", ok and v.get("mudo"))):
                if not mal: p.mal.pop(k, None); continue
                if ag - p.mal.setdefault(k, ag) > 6 and ag - p.mal[k] < 1e6: p.mal[k] = -1e9; s.ruim.append(f"{p.nome} {k}"); s.conta(f"FALHOU  {p.nome} {k}, na corrida {v['n']}, com {d.nome} cuidando da sala")
    # ---- os tropeços. Cada um devolve quando acaba
    def t_rede(s):
        p = random.choice(s.P); q = random.uniform(1.5, 14); s.conta(f"{p.nome} fica {q:.1f} s sem sinal"); p.ap.corta(q); return time.time() + q
    def t_troca(s):
        p = random.choice(s.P); c = random.choice(OUTRAS); s.conta(f"{p.nome} troca de rede: {c[0]}, {c[1]}"); p.ap.muda(s.net.casa(*c)); return time.time()
    def t_cala(s):      # a tela apagou, ou outro aplicativo veio para a frente: o jogo para de rodar
        l = [p for p in s.P if p.vivo() and not p.calado];
        if not l: return time.time()
        p = random.choice(l); q = random.choice([1.2, 3, 6, 10, 20, 35]); s.conta(f"{p.nome} fica {q} s com o jogo parado"); os.kill(p.p.pid, signal.SIGSTOP); p.calado = time.time() + q; return p.calado
    def ordem(s, p, x): open(f"{s.dir}/ordem", "w").write(x); os.rename(f"{s.dir}/ordem", f"{s.dir}/codigo.txt.{p.nome}")
    def t_app(s):      # só o jogo para; a parte da rede continua viva. No celular o sistema avisa; num computador que engasga, ninguém avisa
        l = [p for p in s.P if p.vivo() and not p.calado]
        if not l: return time.time()
        p = random.choice(l); q = random.choice([2, 5, 9, 16, 30]); cel = random.random() < .7; s.conta(f"{p.nome}{', que cuida da sala,' if p.v.get('dono') else ''} {'abre outro aplicativo' if cel else 'fica com o jogo travado'} por {q} s"); s.ordem(p, f"{'pausa' if cel else 'congela'} {q}"); p.calado = time.time() + q + .3; return p.calado
    def t_mata(s):
        l = [p for p in s.P if p.vivo() and not p.calado]
        if len(l) < 3: return time.time()
        p = random.choice(l); q = random.uniform(1, 9); volta = random.random() < .7; s.conta(f"o jogo de {p.nome} fecha sozinho e {'reabre' if volta else 'começa do zero'} em {q:.1f} s"); os.killpg(p.p.pid, signal.SIGKILL); p.p.wait(); p.reabre = (time.time() + q, volta); return time.time() + q
    def t_dono(s, *_):
        p = next((p for p in s.P if p.vivo() and not p.calado and p.v.get("dono")), None)
        if p is None or sum(q.vivo() for q in s.P) < 3: return time.time()
        q = random.uniform(1, 12); s.conta(f"o jogo de {p.nome}, que cuida da sala, fecha sozinho e reabre em {q:.1f} s"); os.killpg(p.p.pid, signal.SIGKILL); p.p.wait(); p.reabre = (time.time() + q, random.random() < .7); return time.time() + q
    def t_servico(s):
        s.conta("o serviço cai e volta"); s.nuv.cai(); q = random.uniform(.5, 8); s.servico = time.time() + q; return s.servico
    # ---- só com --varia: o que as pessoas fazem de propósito, e o mundo lá fora
    def v_sai(s):
        l = [p for p in s.P if p.vivo() and not p.calado and p.v.get("fala")]
        if len(l) < 3: return time.time()
        p = random.choice(l); q = random.uniform(.5, 9); s.conta(f"{p.nome}{', que cuida da sala,' if p.v.get('dono') else ''} sai pelo menu e bate de novo em {q:.1f} s"); s.ordem(p, f"sai {q:.1f}"); return time.time() + q
    def v_acesso(s):
        p = next((p for p in s.P if p.vivo() and not p.calado and p.v.get("dono")), None); s.todos = not getattr(s, "todos", False)
        if p: s.conta(f"{p.nome} abre a sala a {'todos' if s.todos else 'quem tem o código'}"); s.ordem(p, "acesso " + ("todos" if s.todos else "codigo"))
        return time.time() + 1
    def v_engasga(s):      # um aparelho fraco, ou quente: roda aos soluços
        p = random.choice(s.P); q = random.uniform(8, 25); s.conta(f"o aparelho de {p.nome} engasga por {q:.0f} s"); p.engasga = time.time() + q; return p.engasga
    def v_lixo(s):      # alguém despeja bytes à toa em todas as portas abertas do aparelho
        p = random.choice(s.P); s.conta(f"lixo em todas as portas do aparelho de {p.nome}"); subprocess.Popen(p.ap.dentro([sys.executable, "-c", LIXO]), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); return time.time() + 4
    servico = 0
    def cuida(s):      # o que ficou marcado para depois
        ag = time.time()
        for p in s.P:
            e = getattr(p, "engasga", 0)
            if e and p.vivo() and not p.calado: p.meio = ag < e and not getattr(p, "meio", False); os.kill(p.p.pid, signal.SIGSTOP if p.meio else signal.SIGCONT); p.engasga = e if ag < e else 0
            if p.calado and ag > p.calado: p.calado = False; os.kill(p.p.pid, signal.SIGCONT)
            r = getattr(p, "reabre", None)
            if r and ag > r[0]: p.reabre = None; p.abre(*(["--volta"] if r[1] else []))
            if not p.vivo() and not getattr(p, "reabre", None) and p.p is not None: s.ruim.append(f"o jogo de {p.nome} fechou sozinho (código {p.p.returncode})"); s.conta("FALHOU  " + s.ruim[-1]); p.reabre = (ag, True)
        if s.servico and ag > s.servico: s.servico = 0; s.nuv.sobe()
    def juntos(s):
        """Todos na mesma sala, com a mesma pessoa cuidando dela?"""
        v = [p.v for p in s.P]
        if any(not p.vivo() or not p.v or p.calado or time.time() - p.quando > (9 if s.a.carga else 4) for p in s.P): return False      # com --carga, a rua às vezes prende o jogo por cinco segundos
        return len({(x["sala"], x["era"], x["de"]) for x in v}) == 1 and all(x["fala"] for x in v) and sum(x["dono"] for x in v) == 1 and all(len(x["aqui"]) == len(s.P) for x in v)
    def dorme(s, t):
        f = time.time() + t
        while time.time() < f: s.cuida(); s.olha(); time.sleep(.1)
    def espera(s, prazo):
        """Até todos juntos verem o placar de uma corrida que começou com eles juntos."""
        ini = time.time(); junto = 0; n0 = None
        while time.time() - ini < prazo:
            s.dorme(.25); ok = s.juntos()
            if not ok: junto = 0; n0 = None; continue
            if not junto: junto = time.time()
            ns = {tuple(p.v["T"]) for p in s.P}; n = max(p.v["n"] for p in s.P)
            if n0 is None: n0 = n
            if len(ns) == 1 and len(next(iter(ns))) == 2 and next(iter(ns))[0] > n0: return junto - ini, time.time() - ini
        return None
    def retrato(s):
        for p in s.P:
            v = p.v; print(f"        {p.nome:5} {'parado' if p.calado else 'vivo' if p.vivo() else 'morto'}, notícia de {time.time() - p.quando:.0f} s atrás; {v.get('faz')}, fase {v.get('fase')!r}, sala {v.get('sala')} {v.get('cod')} era {v.get('era')} de {v.get('de')}{' (cuida)' if v.get('dono') else ''}{' fala' if v.get('fala') else ' SEM LIGAÇÃO'}{' procurando' if v.get('resgate') else ''}, corrida {v.get('n')} aos {v.get('tj')} s, aqui {v.get('aqui')} longe {v.get('longe')}")
            for t, l in p.hist[-6:]: print(f"            {t:6.1f}  {l[:150]}")
    def corre(s):
        a = s.a; s.P[0].abre(); s.dorme(2.0)
        for p in s.P[1:]: p.abre(); s.dorme(.4)
        r = s.espera(90); s.conta("todos juntos e a primeira corrida inteira em %.0f s" % r[1] if r else "FALHOU  não se juntaram nem no começo")
        if not r: s.ruim.append("não se juntaram no começo"); s.retrato()
        tipos = {n[2:]: getattr(s, n) for n in dir(s) if n.startswith(("t_", "v_") if a.varia else "t_") and (not a.so or n[2:] in a.so.split(","))}; fim = s.t0 + a.min * 60; rod = 0
        while time.time() < fim:
            rod += 1; acaba = time.time(); quais = []
            for _ in range(random.choice([1, 1, 2, 3])): k = random.choice(list(tipos)); quais.append(k); acaba = max(acaba, tipos[k]() or 0); s.dorme(random.uniform(0, 5))
            s.dorme(max(0, acaba - time.time())); r = s.espera(a.prazo)
            if r: s.juntas.append(r); s.conta(f"rodada {rod} ({'+'.join(quais)}): juntos em {r[0]:.0f} s, corrida inteira em {r[1]:.0f} s")
            else: s.ruim.append(f"rodada {rod} ({'+'.join(quais)})"); s.conta(f"FALHOU  rodada {rod} ({'+'.join(quais)}): {a.prazo} s e não se juntaram"); s.retrato()
            for p in s.P: p.mem.append((p.rss(), p.v.get("mem", 0), p.v.get("nos", 0), p.v.get("obj", 0)))
        dif = {k: v for k, v in s.vistas.items() if len(v) > 1}
        for k, v in dif.items(): s.ruim.append(f"placar diferente em {k}: {v}"); s.conta("FALHOU  " + s.ruim[-1])
        erros = sum(len(p.erros) for p in s.P)
        if erros: s.ruim.append(f"{erros} erro(s) de script")
        if s.juntas: j = [x[0] for x in s.juntas]; print(f"\n{rod} rodadas; de volta à mesma sala em {statistics.median(j):.0f} s (mediana), {max(j):.0f} s no pior caso")
        print(f"{len(s.vistas)} corridas com placar, {len(dif)} com placar diferente entre os aparelhos")
        for p in s.P:
            if len(p.mem) > 1: print(f"   {p.nome:5} memória do processo {p.mem[0][0]} → {p.mem[-1][0]} MB; do motor {p.mem[0][1]} → {p.mem[-1][1]} MB; nós {p.mem[0][2]:.0f} → {p.mem[-1][2]:.0f}; objetos {p.mem[0][3]:.0f} → {p.mem[-1][3]:.0f} em {len(p.mem)} rodadas")
        print(f"MARATONA: {'PASSOU' if not s.ruim else 'FALHOU (' + str(len(s.ruim)) + ')'} em {time.time() - s.t0:.0f} s; diários em {s.dir}")
    def fecha(s):
        for p in s.P:
            if p.vivo(): os.kill(p.p.pid, signal.SIGCONT); os.killpg(p.p.pid, signal.SIGKILL); p.p.wait()
        s.nuv.fecha(); s.net.fecha()
if __name__ == "__main__":
    p = argparse.ArgumentParser(); A = p.add_argument; A("--gente", type=int, default=6); A("--min", type=float, default=10); A("--semente", type=int, default=0); A("--metros", default="250"); A("--prazo", type=float, default=0); A("--so", default=""); A("--sem_turn", action="store_true"); A("--varia", action="store_true"); A("--carga", action="store_true"); A("--pronto", default="")
    a = p.parse_args(); a.semente = a.semente or random.randrange(1, 9999); a.prazo = a.prazo or (140 if a.carga else 90); random.seed(a.semente); print(f"semente {a.semente}"); m = Maratona(a)
    try: m.corre()
    finally: m.fecha()
    sys.exit(len(m.ruim) > 0)
