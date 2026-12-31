"""O túnel posto à prova em casas de mentira: um dono e um convidado para cada par de roteadores, ligados pelo serviço de códigos (servico/em_casa.mjs) e,
quando nem os dois roteadores juntos deixam passar, por um repassador TURN de verdade (coturn). Como root, no Linux: testes/internet.py explica a internet de mentira.

    python3 testes/casas.py                      # todos os pares
    python3 testes/casas.py --so cone,simetrico  # só estes roteadores
    python3 testes/casas.py --sem_turn           # sem repassador: o que não passar direto vai de carona no serviço
    python3 testes/casas.py --caso muda          # o convidado troca o Wi-Fi pelo 4G no meio da conversa (muda_dono: quem troca é quem abriu a sala)
    python3 testes/casas.py --caso upnp          # roteadores que abrem a porta quando o jogo pede
    python3 testes/casas.py --caso entupido      # o roteador some e o sistema deixa de aceitar envios: a tela não pode parar
"""
import sys, os, json, time, subprocess, tempfile, argparse, shutil
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, RAIZ + "/testes"); sys.dont_write_bytecode = True
from internet import Internet, ROTEADORES
NS = ("198.51.100.10", "198.51.100.20"); SERVICO = f"http://{NS[0]}:8787"; GODOT = os.environ.get("GODOT", "godot")

class Nuvem:
    """O serviço de códigos, o STUN e o TURN, num aparelho com dois endereços públicos."""
    def __init__(self, net, turn=True, carona=True):
        self.net = net; self.ap = net.nuvem(*NS); self.ps = []; self.dir = tempfile.mkdtemp(prefix="casas_"); e = {**os.environ, "STUN": f"{NS[0]}:3478,{NS[1]}:3479", "CARONA": "sim" if carona else "nao", "IP_STUN": NS[0], "SALAS": self.dir + "/salas.json"}
        for v in ("HTTP_PROXY", "HTTPS_PROXY", "http_proxy", "https_proxy"): e.pop(v, None)
        if turn:
            e["TURN_URLS"] = f"turn:{NS[1]}:3478?transport=udp,turn:{NS[1]}:3478?transport=tcp"; e["TURN_SEGREDO"] = "frevo"
            self.poe(["turnserver", "-n", f"--listening-ip={NS[1]}", f"--relay-ip={NS[1]}", "--listening-port=3478", "--use-auth-secret", "--static-auth-secret=frevo", "--realm=casa", "--no-tls", "--no-dtls", "--no-cli", "--log-file=stdout", "--simple-log", f"--userdb={self.dir}/u.db", "--pidfile="], "turn", e)
        self.e = e; self.sobe()
        for _ in range(100):
            if "no ar" in open(self.dir + "/servico.txt").read(): return
            time.sleep(.05)
        raise SystemExit("o serviço não subiu: " + open(self.dir + "/servico.txt").read())
    def sobe(self): return self.poe(["node", RAIZ + "/servico/em_casa.mjs", "8787"], "servico", self.e)
    def cai(self, esquece=False):
        """O serviço morre de repente. esquece: e perde o caderno das salas."""
        self.ps[-1].kill(); self.ps[-1].wait()
        if esquece and os.path.exists(self.dir + "/salas.json"): os.remove(self.dir + "/salas.json")
    def poe(self, cmd, nome, e): p = subprocess.Popen(self.ap.dentro(cmd), stdout=open(f"{self.dir}/{nome}.txt", "w"), stderr=subprocess.STDOUT, env=e, cwd="/"); self.ps.append(p); return p
    def fecha(self):
        for p in self.ps: p.terminate()
        shutil.rmtree(self.dir, ignore_errors=True)

def fio(ap, nome, sala, tempo, dono=False, **k):
    """Abre o teste do fio (testes/tunel.gd) dentro de um aparelho."""
    x = [GODOT, "--headless", "--path", RAIZ, "--script", "res://testes/tunel.gd", "--", f"--nome={nome}", f"--servico={SERVICO}", f"--sala={sala}", f"--tempo={tempo}"] + (["--dono"] if dono else []) + [f"--{a}={b}" for a, b in k.items()]
    e = {**os.environ, "XDG_DATA_HOME": f"/tmp/fk_{ap.ns}"}
    for v in ("HTTP_PROXY", "HTTPS_PROXY", "http_proxy", "https_proxy"): e.pop(v, None)
    return subprocess.Popen(ap.dentro(x), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=e)
def le(p):
    s = p.communicate()[0]
    for l in reversed(s.splitlines()):
        if l.startswith("#{"): d = json.loads(l[1:]); d["log"] = s; return d
    return {"entrou": 0, "por": "", "erro": "não terminou", "log": s, "vai": [], "vieram": 0, "faltam": 0, "certos": 0, "rtt": 0, "saiu": 0, "buraco": 0, "mandou": 0}

def espera(a, b, turn, carona):
    """O que tem de acontecer com este par de roteadores."""
    mau = {"simetrico", "cgnat_mau"}; duro = mau | {"porta", "linux", "cgnat"}
    if "sem_udp" in (a, b) or (a in mau and b in duro) or (b in mau and a in duro): return "turno" if turn else "posto" if carona else ""
    return "direta"
def pares(a):
    rs = a.so.split(",") if a.so else list(ROTEADORES); ruim = 0; tab = {}
    lotes = [rs[i:i + a.lote] for i in range(0, len(rs), a.lote)]
    for lote in lotes:
        net = Internet(); nuv = Nuvem(net, not a.sem_turn, not a.sem_carona); net.liga(); ps = []
        try:
            for i, d in enumerate(lote):
                sala = f"{nuv.dir}/{d}.txt"; ps.append((d, None, fio(net.aparelho(f"d{i}", net.casa(a.acesso, d)), d, sala, a.tempo + 2, True)))
                for j, c in enumerate(rs): ps.append((d, c, fio(net.aparelho(f"c{i}_{j}", net.casa(a.acesso, c)), c, sala, a.tempo)))
            for d, c, p in ps:
                r = le(p)
                if c is None: continue
                q = espera(d, c, not a.sem_turn, not a.sem_carona); perda = 100 * r["faltam"] / max(1, r["vieram"] + r["faltam"]); ok = (r["por"] == q or r["por"] == "direta") and (q == "" or r["entrou"] > 0 and r["vieram"] > 60 and r["saiu"] == 0); ruim += not ok; tab[d, c] = r
                if not ok or a.diz: print("ok    " if ok else "FALHOU", f"dono {d:10} convidado {c:10} esperado {q or 'nada':7} veio {r['por'] or 'nada':7} em {r['entrou']:5} ms, volta {r['rtt']:5.0f} ms, perda {perda:.1f}%, maior buraco {r['buraco']} ms, trocas {r['vai']}, {r.get('erro', '')}", flush=True)
                if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
        finally: nuv.fecha(); net.fecha()
    print("\n" + " " * 11 + "".join(f"{c[:9]:>11}" for c in rs))
    for d in rs: print(f"{d:11}" + "".join(f"{(tab[d, c]['por'] or '-')[:6] + ' ' + str(round(tab[d, c]['entrou'] / 1000, 1)):>11}" for c in rs))
    return ruim
def muda_dono(a): return muda(a, True)
def muda(a, dono=False):
    """Quem está no Wi-Fi sai de casa no meio da conversa: o endereço muda, e a conversa tem de seguir. Com dono=True, quem sai é quem abriu a sala."""
    net = Internet(); nuv = Nuvem(net, not a.sem_turn); net.liga(); ruim = 0
    try:
        sala = nuv.dir + "/s.txt"; casa = net.aparelho("d", net.casa("fibra", "porta")); d = fio(casa, "dono", sala, 34, True, paciencia=12000); L = []
        for i, (de, para) in enumerate([("porta", "cgnat"), ("cone", "simetrico"), ("porta", "sem_udp"), ("cgnat", "porta")]): ap = net.aparelho(f"c{i}", net.casa("fibra", de)); L.append((de, para, ap, fio(ap, de, sala, 30, paciencia=12000)))
        time.sleep(11)
        if dono: casa.muda(net.casa("4g", "cgnat"))
        else:
            for de, para, ap, p in L: ap.muda(net.casa("4g", para))
        for de, para, ap, p in L:
            r = le(p); ok = r["saiu"] == 0 and r["vieram"] > 500 and r["buraco"] < 3500 and r["certos"] > 60; ruim += not ok; print("ok    " if ok else "FALHOU", f"{'dono sai; ' + de if dono else de + ' → ' + para}: maior buraco {r['buraco']} ms, {r['certos']} recados garantidos em ordem, quedas {r['saiu']}, caminhos {r['vai']}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
        le(d)
    finally: nuv.fecha(); net.fecha()
    return ruim
def upnp(a):
    """O roteador que abre a porta a pedido (UPnP) faz passar direto o que sem ele daria a volta; o que recusa, ou que está atrás de uma operadora, não atrapalha."""
    net = Internet(); nuv = Nuvem(net, True); net.liga(); ruim = 0; T = [("porta+upnp", "simetrico", "direta"), ("simetrico+upnp", "cgnat", "direta"), ("simetrico", "porta+upnp", "direta"), ("porta+nega", "simetrico", "turno"), ("cgnat+upnp", "cgnat_mau", "turno")]; L = []
    try:
        for i, (d, c, q) in enumerate(T):
            sala = f"{nuv.dir}/u{i}.txt"; cd = net.casa("fibra", d); cc = net.casa("fibra", c); L.append((d, c, q, cd, cc, fio(net.aparelho(f"d{i}", cd), "dono", sala, a.tempo + 4, True), fio(net.aparelho(f"c{i}", cc), "convidado", sala, a.tempo + 1)))
        for d, c, q, cd, cc, pd, pc in L:
            r = le(pc); le(pd); f = [x for x in (cd, cc) if hasattr(x, "pedidos")]; ped = [y for x in f for y in x.pedidos[1:]]; abriu = sum(y.startswith("abre") for y in ped); fechou = sum(y.startswith("fecha") for y in ped); ok = r["por"] == q and r["saiu"] == 0 and r["vieram"] > 60 and abriu == fechou and (abriu > 0) == (q == "direta"); ruim += not ok
            print("ok    " if ok else "FALHOU", f"dono {d:15} convidado {c:12} esperado {q:7} veio {r['por'] or 'nada':7} caminhos {r['vai']}; no roteador: {'; '.join(ped) or 'nenhum pedido'}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
    finally: nuv.fecha(); net.fecha()
    return ruim
def entupido(a):
    """O roteador sumiu (reiniciando, ou o Wi-Fi no limite do alcance): os pacotes se acumulam no sistema, que para de aceitar envios. A tela do jogo não pode esperar por isso."""
    n = f"fkm{os.getpid() % 10000}"; ip = lambda *c: subprocess.run(["ip", *c], check=True); ns = [n + "a", n + "b"]
    for x in ns: ip("netns", "add", x)
    try:
        ip("-n", ns[0], "link", "add", "v0", "type", "veth", "peer", "name", "v1", "netns", ns[1])
        for x, v in zip(ns, ("v0", "v1")): ip("-n", x, "link", "set", v, "up"); ip("-n", x, "link", "set", "lo", "up")
        ip("-n", ns[0], "addr", "add", "10.200.0.2/24", "dev", "v0"); ip("-n", ns[0], "route", "add", "default", "via", "10.200.0.1")
        s = subprocess.run(["ip", "netns", "exec", ns[0], GODOT, "--headless", "--path", RAIZ, "--script", "res://testes/fio.gd", "--", "--entupido"], capture_output=True, text=True, timeout=60, env={**os.environ, "XDG_DATA_HOME": f"/tmp/fk_{n}"}); l = [x for x in s.stdout.splitlines() if "ENTUPIDO" in x]; print("\n".join(l or s.stdout.splitlines()[-9:])); return int(s.returncode != 0 or not l)
    finally:
        for x in ns: subprocess.run(["ip", "netns", "del", x])
if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--so", default=""); p.add_argument("--caso", default="pares"); p.add_argument("--acesso", default="fibra"); p.add_argument("--tempo", type=float, default=9); p.add_argument("--lote", type=int, default=2); p.add_argument("--sem_turn", action="store_true"); p.add_argument("--sem_carona", action="store_true"); p.add_argument("--diz", action="store_true"); p.add_argument("--log", action="store_true"); a = p.parse_args()
    t = time.time(); r = {"pares": pares, "muda": muda, "muda_dono": muda_dono, "upnp": upnp, "entupido": entupido}[a.caso](a); print(f"TÚNEL ({a.caso}): {'PASSOU' if not r else f'FALHOU ({r})'} em {time.time() - t:.0f} s"); sys.exit(r > 0)
