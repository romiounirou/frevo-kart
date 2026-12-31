"""Uma internet de mentira, numa máquina só, para testar o jogo pela internet sem sair do lugar (Linux, como root; precisa do comando ip).
Cada aparelho mora numa rede separada (netns) e só enxerga a própria placa (TUN). Este programa faz o papel de todo o resto: o Wi-Fi da casa,
o roteador com NAT, a operadora que divide um endereço entre várias casas (CGNAT) e o caminho até a nuvem, com atraso, tremida, perda, engasgo e banda.

    net = Internet(); nuvem = net.nuvem("198.51.100.10", "198.51.100.20")
    casa = net.casa("fibra", "cone"); mel = net.aparelho("mel", casa)
    subprocess.Popen(mel.dentro(["ping", "198.51.100.10"]))
    net.liga(); ...; mel.muda(net.casa("4g", "cgnat")); ...; net.fecha()

Sozinho ele confere a si mesmo: python3 testes/internet.py
"""
import os, sys, atexit, fcntl, struct, socket, select, heapq, time, random, threading, subprocess, itertools

# ---------------------------------------------------------------- os caminhos: ida e volta de cada tipo de acesso, em ms, %, kbit/s
# atraso: só de ida; treme: quanto varia; perde: % de pacotes; rajada: quantos somem juntos; engasgo: (de quantos em quantos segundos, por quantos ms) tudo para e depois chega de uma vez
ACESSOS = {
    "cabo":      dict(atraso=4,   treme=.3, perde=0,   banda=100000),
    "fibra":     dict(atraso=9,   treme=1,  perde=.05, banda=50000),
    "wifi_ruim": dict(atraso=14,  treme=14, perde=1.2, rajada=2, banda=8000),
    "4g":        dict(atraso=32,  treme=10, perde=.4,  rajada=2, banda=12000, engasgo=(25, 250), mtu=1420),
    "4g_fraco":  dict(atraso=60,  treme=35, perde=2.5, rajada=3, banda=1500,  engasgo=(12, 500), mtu=1420),
    "3g":        dict(atraso=110, treme=45, perde=3,   rajada=3, banda=600,   engasgo=(15, 700), mtu=1400),
    "adsl":      dict(atraso=16,  treme=3,  perde=.1,  banda=5000,  sobe=450, fila=1500),      # a linha antiga: baixa bem, sobe pouco, e o modem guarda um segundo e meio de fila
    "chuva":     dict(atraso=22,  treme=9,  perde=16,  banda=20000),      # um Wi-Fi no limite do alcance: folga na linha, mas um pacote em cada seis se perde, para lá e para cá
    "longe":     dict(atraso=95,  treme=6,  perde=.3,  banda=30000),      # quem está em outro continente
}
# ---------------------------------------------------------------- os roteadores: como dão porta para fora e quem deixam entrar (RFC 4787)
# mapa: "eim" a mesma porta para todo destino, "apdm" uma porta para cada destino (o simétrico); filtro: "eif" qualquer um entra, "adf" só quem já foi procurado (por endereço), "apdf" (por endereço e porta)
ROTEADORES = {
    "aberto":    dict(nats=[dict(mapa="eim", filtro="eif")]),
    "cone":      dict(nats=[dict(mapa="eim", filtro="adf")]),
    "porta":     dict(nats=[dict(mapa="eim", filtro="apdf")]),
    "linux":     dict(nats=[dict(mapa="apdm", filtro="apdf", portas="preserva")]),      # o roteador comum de casa: troca a porta só quando ela já está em uso
    "simetrico": dict(nats=[dict(mapa="apdm", filtro="apdf", portas="sorteio")]),
    "cgnat":     dict(nats=[dict(mapa="eim", filtro="apdf"), dict(mapa="eim", filtro="apdf", portas="sorteio", prazo=40)]),      # dois roteadores em fila: o da casa e o da operadora
    "cgnat_mau": dict(nats=[dict(mapa="eim", filtro="apdf"), dict(mapa="apdm", filtro="apdf", portas="sorteio", prazo=25)]),
    "sem_udp":   dict(nats=[dict(mapa="eim", filtro="apdf")], udp=False),      # escola, hotel, empresa: só passa TCP
    "rua":       dict(nats=[]),      # endereço público direto na placa
}

def _troca(c, velho, novo):
    """Acerta a soma de verificação depois de trocar um pedaço do pacote (RFC 1624)."""
    s = ~c & 0xffff
    for i in range(0, len(velho), 2): s += (~(velho[i] << 8 | velho[i + 1]) & 0xffff) + (novo[i] << 8 | novo[i + 1])
    while s >> 16: s = (s & 0xffff) + (s >> 16)
    return ~s & 0xffff
def _reescreve(p, src=None, sport=None, dst=None, dport=None):
    """Troca endereço e porta de um pacote IPv4 com UDP ou TCP."""
    ihl = (p[0] & 15) * 4; proto = p[9]; velho = bytes(p[12:20]) + bytes(p[ihl:ihl + 4])
    if src: p[12:16] = socket.inet_aton(src)
    if dst: p[16:20] = socket.inet_aton(dst)
    if sport is not None: p[ihl:ihl + 2] = struct.pack("!H", sport)
    if dport is not None: p[ihl + 2:ihl + 4] = struct.pack("!H", dport)
    novo = bytes(p[12:20]) + bytes(p[ihl:ihl + 4]); p[10:12] = struct.pack("!H", _troca(p[10] << 8 | p[11], velho[:8], novo[:8]))
    k = ihl + (6 if proto == 17 else 16); c = p[k] << 8 | p[k + 1]
    if proto == 17 and c == 0: return      # UDP sem verificação
    c = _troca(c, velho, novo); p[k:k + 2] = struct.pack("!H", c or 0xffff if proto == 17 else c)

class Nat:
    """Um roteador: troca o endereço de dentro pelo de fora e lembra a quem devolver."""
    def __init__(self, fora, mapa="eim", filtro="apdf", portas="preserva", prazo=60, volta=True):
        self.fora = fora; self.mapa = mapa; self.filtro = filtro; self.portas = portas; self.prazo = prazo; self.volta = volta      # volta: dois aparelhos de dentro se falam pelo endereço de fora?
        self.sai = {}; self.entra = {}; self.prox = random.randrange(20000, 40000); self.fixas = {}
    def _livre(self, proto, quer, dst):
        def boa(x):
            e = self.entra.get((proto, x)); return e is None or (self.mapa == "apdm" and self.portas == "preserva" and dst not in [d["dst"] for d in e] and len(e) < 60)
        if self.portas == "preserva" and quer >= 1024 and boa(quer): return quer
        while True:
            if self.portas == "sorteio" or self.portas == "preserva": x = random.randrange(1024, 65536)
            else: self.prox = self.prox + 1 if self.prox < 65000 else 20000; x = self.prox
            if boa(x): return x
    def _vale(self, e, ag): return ag - e["t"] < (self.prazo if e["proto"] == 17 else 900)
    def ida(self, proto, sip, sport, dip, dport, ag):
        k = (proto, sip, sport) + ((dip, dport) if self.mapa == "apdm" else ()); e = self.sai.get(k)
        if e is not None and not self._vale(e, ag): self._some(k, e); e = None
        if e is None:
            for (pr, x), f in self.fixas.items():
                if pr == proto and f == (sip, sport): m = x; break
            else: m = self._livre(proto, sport, (dip, dport))
            e = {"proto": proto, "dentro": (sip, sport), "porta": m, "dst": (dip, dport), "quem": {}, "t": ag}; self.sai[k] = e; self.entra.setdefault((proto, m), []).append(e)
        e["t"] = ag; e["quem"][(dip, dport)] = ag; return e["porta"]
    def _some(self, k, e):
        self.sai.pop(k, None); l = self.entra.get((e["proto"], e["porta"]), [])
        if e in l: l.remove(e)
        if not l: self.entra.pop((e["proto"], e["porta"]), None)
    def vem(self, proto, porta, rip, rport, ag):
        if (proto, porta) in self.fixas: return self.fixas[(proto, porta)]      # porta aberta no roteador
        for e in self.entra.get((proto, porta), []):
            if not self._vale(e, ag): continue
            if self.mapa == "apdm" and e["dst"] != (rip, rport): continue
            if self.filtro == "eif" or (self.filtro == "adf" and any(q[0] == rip for q in e["quem"])) or (rip, rport) in e["quem"]: return e["dentro"]
        return None

class Enlace:
    """Um sentido de um caminho."""
    def __init__(self, atraso=0, treme=0, perde=0, rajada=1, banda=None, engasgo=None, mtu=1500, fila=400):
        self.a = atraso / 1000; self.j = treme / 1000; self.p = perde / 100; self.r = max(1, rajada); self.b = banda; self.g = engasgo; self.mtu = mtu; self.fila = fila / 1000
        self.livre = 0.0; self.ult = 0.0; self.mal = False; self.parado = 0.0; self.prox = time.monotonic() + (random.uniform(.4, 1.2) * engasgo[0] if engasgo else 0); self.n = self.foram = self.perdidos = self.bytes = 0
    def quando(self, ag, tam):
        """A hora em que o pacote chega ao outro lado, ou None se ele se perde."""
        self.n += 1
        if tam > self.mtu: self.perdidos += 1; return None
        if self.p:      # perda em rajadas: some um grupo, depois passa um bom tempo sem sumir nada
            if self.mal: self.mal = random.random() > 1 / self.r
            else: self.mal = random.random() < self.p / self.r / (1 - min(.9, self.p))
            if self.mal: self.perdidos += 1; return None
        t = ag
        if self.b:
            t = max(ag, self.livre)
            if t - ag > self.fila: self.perdidos += 1; return None
            t += tam * 8 / (self.b * 1000); self.livre = t
        if self.g:
            if ag > self.prox: self.parado = ag + self.g[1] / 1000 * random.uniform(.5, 1.3); self.prox = ag + self.g[0] * random.uniform(.6, 1.4)
            if ag < self.parado: t = max(t, self.parado)
        t += self.a + (min(abs(random.gauss(0, self.j)), self.j * 4) if self.j else 0)
        if t < self.ult and random.random() > .01: t = self.ult      # quase sempre na ordem
        self.ult = max(self.ult, t); self.foram += 1; self.bytes += tam; return t

class Casa:
    def __init__(self, net, n, acesso, roteador, publico, isolada=False):
        R = ROTEADORES[roteador] if isinstance(roteador, str) else roteador; A = dict(ACESSOS[acesso] if isinstance(acesso, str) else acesso); B = {**A, "banda": A.get("sobe", A.get("banda"))}; A.pop("sobe", None); B.pop("sobe", None)
        self.net = net; self.n = n; self.acesso = acesso; self.roteador = roteador; self.udp = R.get("udp", True); self.gente = {}; self.isolada = isolada; self.cortada = 0.0; self.sobe = Enlace(**B); self.desce = Enlace(**A)
        self.rede = f"192.168.{n}" if len(R["nats"]) else publico.rsplit(".", 1)[0]; self.nats = []
        for i, q in enumerate(R["nats"]): self.nats.append(Nat(publico if i == len(R["nats"]) - 1 else f"100.64.{n}.2", **q))      # de dentro para fora
        self.publico = publico
    def fecha_porta(self, proto, de_fora): self.nats[0].fixas.pop((proto, de_fora), None)
    def abre_porta(self, proto, de_fora, ip, porta):
        """A porta aberta na mão (ou por UPnP) no roteador da casa. Com a operadora no meio, não adianta."""
        self.nats[0].fixas[(proto, de_fora)] = (ip, porta)

class Aparelho:
    def __init__(self, net, nome, casa=None, ips=(), k=0):
        self.net = net; self.nome = nome; self.ns = f"fk{net.id}_{nome}"; self.casa = None; self.ip = ""; self.ips = list(ips); self.cortado = 0.0
        subprocess.run(["ip", "netns", "add", self.ns], check=True); self.fd = self._tun()
        for c in (["link", "set", "lo", "up"], ["link", "set", "placa", "up"]): subprocess.run(["ip", "-n", self.ns, *c], check=True)
        if casa: self.muda(casa, k)
        for x in self.ips: subprocess.run(["ip", "-n", self.ns, "addr", "add", x + "/32", "dev", "placa"], check=True)
        if self.ips: subprocess.run(["ip", "-n", self.ns, "route", "add", "default", "dev", "placa"], check=True)
    def _tun(self):
        eu = os.open("/proc/self/ns/net", os.O_RDONLY); la = os.open("/run/netns/" + self.ns, os.O_RDONLY); os.setns(la, os.CLONE_NEWNET)
        try: f = os.open("/dev/net/tun", os.O_RDWR | os.O_NONBLOCK | os.O_CLOEXEC); fcntl.ioctl(f, 0x400454ca, struct.pack("16sH22x", b"placa", 0x0001 | 0x1000)); return f
        finally: os.setns(eu, os.CLONE_NEWNET); os.close(eu); os.close(la)
    def muda(self, casa, k=0):
        """Sai de uma rede e entra em outra, como o celular que perde o Wi-Fi e passa para o 4G: o endereço muda e o que estava aberto fica para trás."""
        with self.net.trava:
            if self.casa: self.casa.gente.pop(self.ip, None)
            self.casa = casa; k = k or 10 + len(casa.gente)
            while f"{casa.rede}.{k}" in casa.gente: k += 1
            self.ip = casa.publico if not casa.nats else f"{casa.rede}.{k}"; casa.gente[self.ip] = self
        i = ["ip", "-n", self.ns]; subprocess.run([*i, "addr", "flush", "dev", "placa"], check=True)
        subprocess.run([*i, "addr", "add", self.ip + "/24", "brd", "+", "dev", "placa"], check=True); subprocess.run([*i, "link", "set", "placa", "multicast", "on", "mtu", str(casa.sobe.mtu)], check=True); subprocess.run([*i, "route", "replace", "default", "dev", "placa"], check=True)
    def corta(self, s): self.cortado = time.monotonic() + s
    def dentro(self, cmd): return ["ip", "netns", "exec", self.ns, *cmd]

class Internet:
    _ids = itertools.count(1)
    def __init__(self, diz=False):
        self.id = f"{os.getpid() % 10000}{next(self._ids)}"; self.trava = threading.RLock(); self.aps = {}; self.publicos = {}; self.fila = []; self.seq = itertools.count(); self.vai = False; self.diz = diz; self.n = 0; self.ep = select.epoll(); self.por_fd = {}; self.acorda = os.pipe(); self.ep.register(self.acorda[0], select.EPOLLIN); self.nuv = None; self.estorno = 0; atexit.register(self.fecha)      # mesmo que o teste quebre no meio, nada fica para trás
    def nuvem(self, *ips): self.nuv = self._poe(Aparelho(self, "nuvem", ips=ips)); return self.nuv
    def _poe(self, a): self.aps[a.nome] = a; self.por_fd[a.fd] = a; self.ep.register(a.fd, select.EPOLLIN); return a
    def casa(self, acesso="fibra", roteador="porta", **k):
        """roteador: um dos ROTEADORES; com "+upnp" no fim, ele abre portas a pedido; com "+nega", responde e recusa."""
        self.n += 1; p = f"203.0.{112 + self.n // 250}.{self.n % 250 + 1}"; tipo, _, extra = roteador.partition("+"); c = Casa(self, self.n, acesso, tipo, p, **k); self.publicos[p] = c
        if extra: self._upnp(c, extra == "nega")
        return c
    def _upnp(self, c, nega):
        r = self._poe(Aparelho(self, f"rot{c.n}", c, k=1)); c.pedidos = []; pr = subprocess.Popen(r.dentro([sys.executable, os.path.dirname(os.path.abspath(__file__)) + "/roteador.py", r.ip, c.nats[0].fora] + ["recusa"] * nega), stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True); c.roteador = pr
        def le():
            for l in pr.stdout:
                x = l.split(); c.pedidos.append(l.strip())
                with self.trava:
                    if x[0] == "abre": c.abre_porta(17 if x[1] == "UDP" else 6, int(x[2]), x[3], int(x[4]))
                    elif x[0] == "fecha": c.fecha_porta(17 if x[1] == "UDP" else 6, int(x[2]))
        threading.Thread(target=le, daemon=True).start()
        while not c.pedidos: time.sleep(.02)
    def outro_endereco(self, c):
        """A operadora trocou o endereço da casa, como faz de tempos em tempos: o roteador esquece as conversas e as portas abertas."""
        self.n += 1; p = f"203.0.{112 + self.n // 250}.{self.n % 250 + 1}"
        with self.trava:
            n = c.nats[0]; self.publicos.pop(n.fora, None); self.publicos[p] = c; n.fora = p; n.sai.clear(); n.entra.clear(); n.fixas.clear()
        c.roteador.stdin.write(p + "\n"); c.roteador.stdin.flush(); return p
    def aparelho(self, nome, casa): return self._poe(Aparelho(self, nome, casa))
    def liga(self): self.vai = True; self.fio = threading.Thread(target=self._roda, daemon=True); self.fio.start()
    def fecha(self):
        if self.vai: self.vai = False; os.write(self.acorda[1], b"x"); self.fio.join(2)
        for a in self.aps.values():
            os.close(a.fd); p = subprocess.run(["ip", "netns", "pids", a.ns], capture_output=True, text=True).stdout.split()
            for q in p:
                try: os.kill(int(q), 9)      # só o que foi aberto dentro desta rede de teste
                except OSError: pass
            subprocess.run(["ip", "netns", "del", a.ns])
        self.aps = {}
    def _roda(self):
        while self.vai:
            ag = time.monotonic(); espera = max(0.0, min(.25, self.fila[0][0] - ag)) if self.fila else .25
            for fd, _ in self.ep.poll(espera):
                a = self.por_fd.get(fd)
                if a is None: os.read(fd, 9); continue
                for _ in range(64):
                    try: p = os.read(fd, 2048)
                    except (BlockingIOError, OSError): break
                    if p and p[0] >> 4 == 4:
                        with self.trava: self._saiu(a, bytearray(p), time.monotonic())
            ag = time.monotonic()
            while self.fila and self.fila[0][0] <= ag:
                _, _, f, x = heapq.heappop(self.fila)
                with self.trava: f(*x)
    def _marca(self, t, f, *x): heapq.heappush(self.fila, (t, next(self.seq), f, x))
    def _escreve(self, a, p):
        if time.monotonic() < a.cortado: return
        try: os.write(a.fd, p)
        except OSError: pass
    def _saiu(self, a, p, ag):
        """Um aparelho pôs um pacote na rede."""
        proto = p[9]; dst = socket.inet_ntoa(p[16:20]); c = a.casa
        if ag < a.cortado: return
        if a is self.nuv: return self._chega(p, ag, None)
        if dst == "255.255.255.255" or dst == c.rede + ".255" or dst == "239.255.255.250" or dst.startswith(c.rede + ".") and c.nats:      # na própria casa
            if c.isolada: return
            for ip, b in list(c.gente.items()):
                if b is not a and (dst.endswith(".255") or dst[:4] == "239." or ip == dst): self._marca(ag + random.uniform(.001, .004), self._escreve, b, bytes(p))
            return
        if proto not in (6, 17) or ag < c.cortada or proto == 17 and not c.udp: return
        ihl = (p[0] & 15) * 4; sport, dport = struct.unpack("!HH", p[ihl:ihl + 4]); src = socket.inet_ntoa(p[12:16])
        for n in c.nats:
            m = n.ida(proto, src, sport, dst, dport, ag); _reescreve(p, src=n.fora, sport=m); src = n.fora; sport = m
            if dst == n.fora: return self._volta(c, n, p, ag) if n.volta else None
        t = c.sobe.quando(ag, len(p))
        if t is not None: self._marca(t, self._chega, p, t, c)
    def _volta(self, c, n, p, ag): self._marca(ag + .003, self._desce, c, p, ag, c.nats.index(n))      # dois aparelhos da mesma casa pelo endereço de fora
    def _chega(self, p, ag, de):
        """O pacote está na internet aberta, a caminho do destino."""
        dst = socket.inet_ntoa(p[16:20])
        if self.nuv and dst in self.nuv.ips: return self._escreve(self.nuv, bytes(p))
        c = self.publicos.get(dst)
        if c is None or ag < c.cortada or p[9] == 17 and not c.udp: return
        t = c.desce.quando(time.monotonic(), len(p))
        if t is not None: self._marca(t, self._desce, c, p, t, len(c.nats) - 1)
    def _desce(self, c, p, ag, i):
        ihl = (p[0] & 15) * 4; proto = p[9]; dst = socket.inet_ntoa(p[16:20])
        while i >= 0:
            sport, dport = struct.unpack("!HH", p[ihl:ihl + 4]); d = c.nats[i].vem(proto, dport, socket.inet_ntoa(p[12:16]), sport, ag)
            if d is None: self.estorno += 1; return
            _reescreve(p, dst=d[0], dport=d[1]); dst = d[0]; i -= 1
        a = c.gente.get(dst)
        if a: self._escreve(a, bytes(p))

# ---------------------------------------------------------------- confere a si mesmo
ECO = """
import socket, sys, threading
def udp(ip, pt):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind((ip, pt))
    while True: b, d = s.recvfrom(2000); s.sendto(f"{d[0]}:{d[1]}".encode(), d)
for ip in sys.argv[1:]: threading.Thread(target=udp, args=(ip, 3478), daemon=True).start()
t = socket.create_server((sys.argv[1], 80)); print("pronto", flush=True)
while True: c, d = t.accept(); b = c.recv(100000, socket.MSG_WAITALL) if False else c.recv(65536); c.sendall(f"{d[0]}:{d[1]} {len(b)}".encode()); c.close()
"""
PERGUNTA = """
import socket, sys, time
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(2); r = []
for ip in sys.argv[1:]:
    t = time.time(); s.sendto(b"oi", (ip, 3478))
    try: r.append(s.recvfrom(100)[0].decode() + " %.0f ms" % ((time.time() - t) * 1000))
    except TimeoutError: r.append("nada")
c = socket.create_connection((sys.argv[1], 80), 4); c.sendall(b"x" * 900); r.append("tcp " + c.recv(100).decode()); print(" | ".join(r))
"""
def confere():
    net = Internet(); ns = ("198.51.100.10", "198.51.100.20"); nuv = net.nuvem(*ns); net.liga(); ruim = 0
    try:
        srv = subprocess.Popen(nuv.dentro([sys.executable, "-c", ECO, *ns]), stdout=subprocess.PIPE, text=True); srv.stdout.readline(); L = []
        for i, r in enumerate(ROTEADORES): a = net.aparelho("a%d" % i, net.casa("fibra", r)); L.append((r, subprocess.Popen(a.dentro([sys.executable, "-c", PERGUNTA, *ns]), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)))
        for r, p in L:
            s = p.communicate(timeout=20)[0].strip().splitlines()[-1]; v = [x.split()[0] for x in s.split(" | ")]; mesma = v[0] == v[1] and v[0] != "nada"
            certo = (not mesma if r in ("simetrico", "cgnat_mau", "sem_udp") else mesma) and "tcp" in s and s.endswith("900"); ruim += not certo; print(("ok    " if certo else "FALHOU"), f"{r:10}", s)
    finally: net.fecha()
    print("INTERNET DE MENTIRA:", "PASSOU" if not ruim else f"FALHOU ({ruim})"); sys.exit(ruim > 0)
if __name__ == "__main__": confere()
