"""O túnel posto à prova em casas de mentira: um dono e um convidado para cada par de roteadores, ligados pelo serviço de códigos (servico/em_casa.mjs) e,
quando nem os dois roteadores juntos deixam passar, por um repassador TURN de verdade (coturn). Como root, no Linux: testes/internet.py explica a internet de mentira.

    python3 testes/casas.py                      # todos os pares
    python3 testes/casas.py --so cone,simetrico  # só estes roteadores
    python3 testes/casas.py --sem_turn           # sem repassador: o que não passar direto vai de carona no serviço
    python3 testes/casas.py --caso muda          # o convidado troca o Wi-Fi pelo 4G no meio da conversa (muda_dono: quem troca é quem abriu a sala)
    python3 testes/casas.py --caso upnp          # roteadores que abrem a porta quando o jogo pede
    python3 testes/casas.py --caso turno_cai     # o repassador reinicia no meio da conversa e esquece os lugares de todos
    python3 testes/casas.py --caso pisca         # a rede de um dos lados some por seis segundos e volta, com a conversa indo pelo repassador
    python3 testes/casas.py --caso tls           # quem abre a sala está numa rede que só deixa navegar, e sete pessoas falam com ele pelo repassador, dentro de um TLS
    python3 testes/casas.py --caso endereco      # a operadora troca o endereço da casa que abriu uma porta: o código de dez letras tem de ser outro
    python3 testes/casas.py --caso entupido      # o roteador some e o sistema deixa de aceitar envios: a tela não pode parar
"""
import sys, os, json, time, subprocess, tempfile, argparse, shutil
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, RAIZ + "/testes"); sys.dont_write_bytecode = True
from internet import Internet, ROTEADORES
NS = ("198.51.100.10", "198.51.100.20"); SERVICO = f"http://{NS[0]}:8787"; GODOT = os.environ.get("GODOT", "godot")

class Nuvem:
    """O serviço de códigos, o STUN e o TURN, num aparelho com dois endereços públicos."""
    def __init__(self, net, turn=True, carona=True, tls=False):
        self.net = net; self.ap = net.nuvem(*NS); self.ps = []; self.dir = tempfile.mkdtemp(prefix="casas_"); e = {**os.environ, "STUN": f"{NS[0]}:3478,{NS[1]}:3478", "CARONA": "sim" if carona else "nao", "IP_STUN": NS[0], "SALAS": self.dir + "/salas.json"}
        for v in ("HTTP_PROXY", "HTTPS_PROXY", "http_proxy", "https_proxy"): e.pop(v, None)
        if turn:
            e["TURN_URLS"] = f"turn:{NS[1]}:3478?transport=udp,turn:{NS[1]}:3478?transport=tcp"; e["TURN_SEGREDO"] = "frevo"
            seguro = ["--no-tls"]; self.raiz = self.dir + "/c.pem"
            if tls: subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", self.dir + "/k.pem", "-out", self.raiz, "-days", "2", "-subj", f"/CN={NS[1]}"], check=True, capture_output=True); os.chmod(self.dir, 0o755); os.chmod(self.dir + "/k.pem", 0o644); e["TURN_URLS"] = f"turns:{NS[1]}:443?transport=tcp"; seguro = [f"--cert={self.raiz}", f"--pkey={self.dir}/k.pem", "--tls-listening-port=443"]
            self.turno = (["turnserver", "-n", f"--listening-ip={NS[1]}", f"--relay-ip={NS[1]}", "--listening-port=3478", "--use-auth-secret", "--static-auth-secret=frevo", "--realm=casa", *seguro, "--no-dtls", "--no-cli", "--log-file=stdout", "--simple-log", f"--userdb={self.dir}/u.db", "--pidfile="], "turn", e); self.do_turno = self.poe(*self.turno)
        self.e = e; self.sobe()
        for _ in range(100):
            if "no ar" in open(self.dir + "/servico.txt").read(): return
            time.sleep(.05)
        raise SystemExit("o serviço não subiu: " + open(self.dir + "/servico.txt").read())
    def sobe(self): self.do_servico = self.poe(["node", RAIZ + "/servico/em_casa.mjs", "8787"], "servico", self.e); return self.do_servico
    def cai(self, esquece=False):
        """O serviço morre de repente. esquece: e perde o caderno das salas."""
        self.do_servico.kill(); self.do_servico.wait()
        if esquece and os.path.exists(self.dir + "/salas.json"): os.remove(self.dir + "/salas.json")
    def turno_reinicia(self, fora=.5):
        """O repassador morre e volta sem lembrar de ninguém."""
        self.do_turno.kill(); self.do_turno.wait(); time.sleep(fora); self.do_turno = self.poe(*self.turno)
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
def turno_cai(a):
    """O repassador reinicia no meio da conversa e perde os lugares de todos. Ninguém pode cair: a carona segura a conversa, e logo cada um pede outro lugar."""
    net = Internet(); nuv = Nuvem(net); net.liga(); ruim = 0; L = []
    try:
        for i, (d, c) in enumerate([("simetrico", "cgnat_mau"), ("porta", "simetrico"), ("cgnat_mau", "sem_udp")]): sala = f"{nuv.dir}/t{i}.txt"; L.append((d, c, fio(net.aparelho(f"d{i}", net.casa("fibra", d)), "dono", sala, 34, True), fio(net.aparelho(f"c{i}", net.casa("fibra", c)), "convidado", sala, 31)))
        time.sleep(13); nuv.turno_reinicia()
        for d, c, pd, pc in L:
            r = le(pc); le(pd); vai = [x[1].split(" ")[0] for x in r["vai"]]; ok = r["saiu"] == 0 and r["vieram"] > 500 and r["buraco"] < 2500 and r["por"] == "turno"; ruim += not ok; print("ok    " if ok else "FALHOU", f"dono {d:10} convidado {c:10} maior buraco {r['buraco']} ms, {r['certos']} recados garantidos em ordem, quedas {r['saiu']}, terminou por {r['por'] or 'nada'}, caminhos {r['vai']}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
    finally: nuv.fecha(); net.fecha()
    return ruim
def pisca(a):
    """Um elevador, um túnel: a rede some por seis segundos e volta igual. O lugar no repassador ainda está lá, e a conversa tem de recomeçar logo, sem ninguém cair."""
    net = Internet(); nuv = Nuvem(net); net.liga(); ruim = 0; L = []
    try:
        for i, (d, c, q) in enumerate([("simetrico", "cgnat_mau", "c"), ("simetrico", "cgnat_mau", "d"), ("porta", "simetrico", "c"), ("cgnat_mau", "sem_udp", "c"), ("cgnat_mau", "sem_udp", "d")]): sala = f"{nuv.dir}/p{i}.txt"; ad = net.aparelho(f"d{i}", net.casa("4g", d)); ac = net.aparelho(f"c{i}", net.casa("fibra", c)); L.append((d, c, q, ac if q == "c" else ad, fio(ad, "dono", sala, 27, True), fio(ac, "convidado", sala, 24)))
        time.sleep(11)
        for x in L: x[3].corta(6)
        for d, c, q, _, pd, pc in L:
            r = le(pc); le(pd); ok = r["saiu"] == 0 and r["vieram"] > 250 and r["buraco"] < (9500 if "sem_udp" in (d, c) else 6900) and r["tarde"] < 1200 and r["certos"] > 50; ruim += not ok; print("ok    " if ok else "FALHOU", f"dono {d:10} convidado {c:10} some {'o convidado' if q == 'c' else 'o dono':11} maior buraco {r['buraco']} ms, {r['certos']} recados garantidos em ordem, os atrasados em dia {r['tarde']} ms depois da volta, quedas {r['saiu']}, caminhos {r['vai']}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
    finally: nuv.fecha(); net.fecha()
    return ruim
def tls(a):
    """Quem abre a sala está numa rede que só deixa navegar (escola, hotel): tudo passa por um repassador, dentro de um TLS. Com sete pessoas falando, a fila não pode crescer."""
    net = Internet(); nuv = Nuvem(net, tls=True); net.liga(); ruim = 0
    try:
        sala = nuv.dir + "/s.txt"; d = fio(net.aparelho("d", net.casa("fibra", "sem_udp")), "dono", sala, 24, True, raiz=nuv.raiz); L = [(c, fio(net.aparelho(f"c{i}", net.casa("fibra", c)), c, sala, 21, raiz=nuv.raiz)) for i, c in enumerate(["porta", "cgnat", "cone", "simetrico", "linux", "aberto", "cgnat_mau"])]
        for c, p in L:
            r = le(p); ok = r["saiu"] == 0 and r["vieram"] > 400 and r["por"] == "turno" and r["rtt"] < 160; ruim += not ok; print("ok    " if ok else "FALHOU", f"convidado {c:10} por {r['por'] or 'nada'}, volta {r['rtt']:.0f} ms, {r['vieram']} pacotes, maior buraco {r['buraco']} ms, caminhos {r['vai']} {r.get('erro', '')}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
        le(d)
    finally: nuv.fecha(); net.fecha()
    return ruim
def upnp(a):
    """O roteador que abre a porta a pedido (UPnP) faz passar direto o que sem ele daria a volta; o que recusa, ou que está atrás de uma operadora, não atrapalha."""
    net = Internet(); nuv = Nuvem(net, True); net.liga(); ruim = 0; T = [("porta+upnp", "simetrico", "direta"), ("simetrico+upnp", "cgnat", "direta"), ("simetrico", "porta+upnp", "direta"), ("porta", "simetrico+upnp", "direta"), ("simetrico+upnp", "simetrico", "direta"), ("porta+nega", "simetrico", "turno"), ("cgnat+upnp", "cgnat_mau", "turno")]; L = []
    try:
        for i, (d, c, q) in enumerate(T):
            sala = f"{nuv.dir}/u{i}.txt"; cd = net.casa("fibra", d); cc = net.casa("fibra", c); L.append((d, c, q, cd, cc, fio(net.aparelho(f"d{i}", cd), "dono", sala, a.tempo + 4, True), fio(net.aparelho(f"c{i}", cc), "convidado", sala, a.tempo + 1)))
        for d, c, q, cd, cc, pd, pc in L:
            r = le(pc); le(pd); f = [x for x in (cd, cc) if hasattr(x, "pedidos")]; ped = [y for x in f for y in x.pedidos[1:]]; abriu = sum(y.startswith("abre") for y in ped); fechou = sum(y.startswith("fecha") for y in ped); ok = r["por"] == q and r["saiu"] == 0 and r["vieram"] > 60 and abriu == fechou and (abriu > 0) == (q == "direta"); ruim += not ok
            print("ok    " if ok else "FALHOU", f"dono {d:15} convidado {c:12} esperado {q:7} veio {r['por'] or 'nada':7} caminhos {r['vai']}; no roteador: {'; '.join(ped) or 'nenhum pedido'}", flush=True)
            if not ok and a.log: print("\n".join(r["log"].splitlines()[-25:]))
    finally: nuv.fecha(); net.fecha()
    return ruim
def endereco(a):
    """Sem serviço, o código de dez letras leva dentro o endereço da casa. Se a operadora o troca, o jogo abre a porta de novo e mostra outro código."""
    net = Internet(); c = net.casa("fibra", "porta+upnp"); ap = net.aparelho("d", c); net.liga(); velho = c.nats[0].fora
    try:
        p = subprocess.Popen(ap.dentro(["godot", "--headless", "--path", RAIZ, "--script", "res://testes/portao.gd", "--", "--tempo=13"]), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True); time.sleep(6); novo = net.outro_endereco(c); time.sleep(5); pode = bool(c.nats[0].fixas); s = p.communicate()[0]
    finally: net.fecha()
    v = [x.split() for x in s.splitlines() if x.startswith("abriu")]; ok = [x[1] for x in v] == [velho, novo] and v[0][3] != v[1][3] and pode and sum(x.startswith("abre") for x in c.pedidos) == 2; print("ok    " if ok else "FALHOU", f"{velho} virou {novo}; o jogo mostrou {v}; o roteador ouviu {c.pedidos[1:]}")
    if not ok: print(s[-1500:])
    return int(not ok)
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
    t = time.time(); r = {"pares": pares, "muda": muda, "muda_dono": muda_dono, "upnp": upnp, "entupido": entupido, "endereco": endereco, "turno_cai": turno_cai, "pisca": pisca, "tls": tls}[a.caso](a); print(f"TÚNEL ({a.caso}): {'PASSOU' if not r else f'FALHOU ({r})'} em {time.time() - t:.0f} s"); sys.exit(r > 0)
