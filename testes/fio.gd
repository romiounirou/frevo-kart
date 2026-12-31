extends SceneTree
## O fio do jogo pela internet, peça por peça, contra quem age de má-fé e contra o azar: números repetidos ou negativos, endereços de terceiros, lista de caminhos cheia,
## lugar no repassador que vence ou morre, relógio envenenado. O tempo é de mentira, então leva poucos segundos.
##   godot --headless --script res://testes/fio.gd
## Com --entupido (quem chama é testes/casas.py, dentro de uma rede muda) mede quanto a tela espera quando o sistema deixa de aceitar envios.
class Conta extends Carteiro:      # no lugar de pôr na rua, conta
	var n := 0; var para := {}
	func manda(_u: PacketPeerUDP, ip: String, _porta: int, _b: PackedByteArray) -> void: n += 1; para[ip] = int(para.get(ip, 0)) + 1
var ruim := 0; var aqui := ""; var ag := 0
func certo(x: bool, q: String) -> void: print("%s %s" % ["ok     " if x else "FALHOU ", q]); ruim += int(not x)
func dono() -> Tunel: return Tunel.new("http://127.0.0.1:9", true, "", {"p": "2", "v": "x"}, 24810)
func convidado(n: int) -> Tunel: var g := Tunel.new("http://127.0.0.1:9", false, "BCDFG", {"p": "2", "v": "x"}); g.posto.eu = n; return g
func chave(g: Tunel) -> String: return Marshalls.raw_to_base64(g._lig[1].get_meta("chave"))
func sorte() -> String: return Marshalls.raw_to_base64(Crypto.new().generate_random_bytes(32))
func ola(d: Tunel, de: int, k: String, c := []) -> void: d._recado({"t": "vem", "de": float(de), "d": {"k": k, "c": c}}, ag)
## Olhadas de verdade, no relógio de verdade.
func roda(l: Array, ms: int) -> void:
	var i0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - i0 < ms:
		for t: Tunel in l: ag = Time.get_ticks_msec(); t.entra(ag); t.sai(ag)
		OS.delay_msec(6)
## As mesmas olhadas num relógio que corre sozinho. faz(ms) é chamada a cada uma.
func corre(t: Tunel, ms: int, faz := Callable()) -> void:
	var fim := ag + ms; var i0 := ag; t._tips = 1 << 40; t._pt_vez = -1
	while ag < fim:
		ag += 10; if faz.is_valid(): faz.call(ag - i0)
		t.sai(ag)
func _init() -> void: _tudo.call_deferred()
func _tudo() -> void:
	if "--entupido" in OS.get_cmdline_user_args(): entupido(); return
	await process_frame; ag = Time.get_ticks_msec(); var x := Tunel._enderecos(); aqui = x[0] if x.size() else ""
	numeros(); relogio(); caminhos(); terceiros(); ligacoes(); custo(); repassador(); cano(); enderecos()
	print("FIO: %s" % ("PASSOU" if ruim == 0 else "FALHOU (%d)" % ruim)); quit(int(ruim > 0))

# ------------------------------------------------------------------ a Tomada
func bate(porta: int, id: int) -> Array:
	var c := ENetConnection.new(); c.create_host(1, Tomada.CANAIS); var p := c.connect_to_host("127.0.0.1", porta, Tomada.CANAIS, id); return [c, p]
func espera(l: Array, ms: int) -> void: var i0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - i0 < ms: for x in l: x[0].service(2)
func numeros() -> void:
	var t := Tomada.new(); t.serve(24990, 10); var l := []; for id in [777, 0x100000000 - 777, 777, 1, 0, 0x80000000, 888]: l.append(bate(24990, id)); espera(l, 60)
	espera(l, 150); certo(t._pares.keys() == [777, 888], "TOMADA: número negativo, repetido ou reservado não entra (%s)" % [t._pares.keys()])
	l[0][1].peer_disconnect_now(0); espera(l, 200); l[0][0].flush(); espera(l, 200); var fora := not t._pares.has(777); l.append(bate(24990, 777)); espera(l, 200); certo(fora and not t._pares.has(777), "TOMADA: ninguém volta com o número de quem saiu"); t.close()
	for x in l: x[0].destroy()
func relogio() -> void:
	var t := Tomada.new(); var m := func(a: float, h: float): var b := PackedByteArray(); b.resize(16); b.encode_double(0, a); b.encode_double(8, h); t._relogio(null, b)
	for i in 6: m.call(Tomada._hora() - .05, 100.0)
	for a in [[NAN, 100.0], [Tomada._hora(), NAN], [INF, 1.0], [-INF, 1.0], [Tomada._hora(), INF]]: m.call(a[0], a[1])
	certo(is_finite(t.volta) and is_finite(t.dif) and t.volta < .2, "TOMADA: hora torta do dono não envenena o relógio (%.3f, %.1f)" % [t.volta, t.dif])

# ------------------------------------------------------------------ o túnel
func caminhos() -> void:
	if aqui == "": print("pulado: este aparelho não está em rede nenhuma"); return
	var d := dono(); var g := convidado(2); ola(d, 2, chave(g)); g._conhece(g._lig[1], [[aqui, float(d._u.get_local_port()), "casa"]], ag); roda([d, g], 700)
	certo(d.caminho(d._lig[2].lo.get_local_port()) == "direta" and g.caminho() == "direta", "TÚNEL: os dois se acham (%s, %s)" % [d.onde(d._lig[2].lo.get_local_port()), g.onde()])
	# o convidado mudou de rede muitas vezes, a lista de caminhos do dono encheu, e ele chega de um endereço novo
	d.fecha(); g.fecha(); d = dono(); g = convidado(2); ola(d, 2, chave(g)); var l: Tunel.Ligacao = d._lig[2]
	for i in 40: d._via(l, "direta", "10.99.0.1", 40000 + i)
	var velha: Tunel.Via = l.vias.values()[0]; l.via = velha; velha.ok = Time.get_ticks_msec(); velha.ouvi = velha.ok; g._conhece(g._lig[1], [[aqui, float(d._u.get_local_port()), "casa"]], ag); roda([d, g], 3500)
	certo(l.via != velha and l.via.porta == g._u.get_local_port() and l.vias.size() <= 40, "TÚNEL: com a lista cheia, o caminho novo ainda entra (%s)" % d.onde(l.lo.get_local_port()))
	# a batida que veio pelo repassador chega antes do recado que conta o endereço dele
	d.fecha(); g.fecha(); d = dono(); g = convidado(2); ola(d, 2, chave(g)); l = d._lig[2]; d._chega(g._sela(g._lig[1], Tunel.BATE, PackedByteArray([0, 0, 0, 0])), "direta", "198.51.100.20", 50000, ag); d._conhece(l, [["198.51.100.20", 50000.0, "turno"]], ag)
	certo(l.vias["direta|198.51.100.20|50000"].modo == "turno", "TÚNEL: o lugar no repassador não passa por caminho direto")
	# resposta a uma batida, vinda de onde não se bateu
	var v: Tunel.Via = d._via(l, "direta", "203.0.113.9", 4000); d._cuida(l, ag + 100); var cod: int = v.bateu.keys()[0] if v.bateu.size() else 0; var r := PackedByteArray(); r.resize(4); r.encode_u32(0, cod)
	d._chega(g._sela(g._lig[1], Tunel.ABRE, r), "direta", "203.0.113.77", 4000, ag + 120); var falsa: Tunel.Via = l.vias["direta|203.0.113.77|4000"]; d._chega(g._sela(g._lig[1], Tunel.ABRE, r), "direta", "203.0.113.9", 4000, ag + 130)
	certo(cod != 0 and falsa.ok < 0 and v.ok == ag + 130, "TÚNEL: ninguém aponta a conversa para o endereço de um terceiro"); d.fecha(); g.fecha()
func terceiros() -> void:
	var d := dono(); d._stun = []; var c := Conta.new(); var antes := d._carta; d._carta = c; var g := convidado(2); var k := chave(g)
	ola(d, 2, k, [["127.0.0.1", 80.0, "casa"], ["224.0.0.1", 80.0, "casa"], ["255.255.255.255", 80.0, "casa"], ["10.0.0.255", 80.0, "casa"], ["169.254.1.1", 80.0, "casa"], ["0.0.0.0", 80.0, "casa"], ["::1", 80.0, "v6"], ["0:0:0:0:0:0:0:1", 80.0, "v6"], ["ff02::1", 80.0, "v6"], ["::ffff:10.0.0.1", 80.0, "v6"], ["fe80::1", 80.0, "v6"]])
	corre(d, 300); certo(d._lig[2].vias.is_empty() and c.n == 0, "TÚNEL: não bate em si mesmo nem em endereços de difusão")
	ola(d, 2, k, range(16).map(func(i): return ["203.0.113.66", 5000.0 + i, "casa"])); corre(d, 60000); certo(c.n < 1100 and not d._lig.has(2), "TÚNEL: quem dá um endereço e se cala rende %d pacotes ao todo, e é esquecido" % c.n)
	c.n = 0; ola(d, 2, k); var p := [6000.0]; corre(d, 20000, func(ms: int): if ms % 250 == 0: ola(d, 2, k, range(16).map(func(_i): p[0] += 1.0; return ["203.0.113.66", p[0], "casa"])))
	certo(c.n < 2300, "TÚNEL: nem quem inventa endereços sem parar passa de cem pacotes por segundo (%d em 20 s)" % c.n)
	d.posto._guarda.clear(); d.posto.estado = "ligando"; d._lig[2].disse = -99999; for i in 30: ag += 20; ola(d, 2, k)
	var n := d.posto._guarda.size(); ag += 1100; d.sai(ag); certo(n == 1 and d.posto._guarda.size() == 2, "TÚNEL: trinta recados em meio segundo rendem uma resposta, e outra depois (%d, %d)" % [n, d.posto._guarda.size()])
	d._carta = antes; d.fecha(); g.fecha(); c.fecha()
func ligacoes() -> void:
	var d := dono(); var g := convidado(2); ola(d, 2, chave(g)); var l: Tunel.Ligacao = d._lig[2]; d._chega(g._sela(g._lig[1], Tunel.BATE, PackedByteArray([0, 0, 0, 0])), "direta", "203.0.113.5", 4000, ag); var g2 := convidado(2); ola(d, 2, chave(g2))
	certo(d._lig[2] == l, "TÚNEL: quem está correndo não perde o lugar para quem chega com o mesmo número"); ag += 6000; ola(d, 2, chave(g2)); certo(d._lig[2] != l, "TÚNEL: calado há seis segundos, perde")
	for i in 20: ag += 10; ola(d, 10 + i, sorte())
	ola(d, 40, sorte()); certo(d._lig.has(40) and d._lig.size() <= 13, "TÚNEL: chaves de mentira não trancam a porta (%d ligações)" % d._lig.size())
	d._v6 = false; ola(d, 40, Marshalls.raw_to_base64(d._lig[40].get_meta("chave")), [["2001:db8:0:0:0:0:0:5", 4000.0, "v6"]]); var antes: int = d._lig[40].vias.size(); d._v6 = true; for y in d._lig[40].conhece: d._poe_vias(d._lig[40], y)
	certo(antes == 0 and d._lig[40].vias.size() == 2, "TÚNEL: endereço IPv6 contado cedo demais serve depois"); d.fecha(); g.fecha(); g2.fecha()

# ------------------------------------------------------------------ o repassador
var srv: PacketPeerUDP; var canais := {}; var viu := []; var lugar := 50000; var hora := 0
func atende() -> void:      # um repassador que segue a regra: o número vale dez minutos, a permissão cinco
	while srv.get_available_packet_count() > 0:
		var b := srv.get_packet(); srv.set_dest_address(srv.get_packet_ip(), srv.get_packet_port())
		if b[0] >= 0x40 and b[0] < 0x80: var n := Stun._r16(b, 0); viu.append("canal bom" if hora < int(canais.get(n, 0)) else "canal vencido"); continue
		var m := Stun.le(b); if m.is_empty(): continue
		match m.tipo:
			Stun.ALOCA: lugar += 1; srv.put_packet(Stun.poe(Stun.nova(0x0103, m.tid), Stun.LUGAR, Stun.endereco("10.0.0.9", lugar, m.tid)))
			Stun.CANAL: canais[Stun._r16(m.campos[Stun.NUMERO], 0)] = hora + 600000; srv.put_packet(Stun.nova(0x0109, m.tid))
			Stun.DEIXA: viu.append("permissão"); srv.put_packet(Stun.nova(0x0108, m.tid))
			Stun.MANDA: viu.append("mandou")
func gira(ms: int, faz: Callable) -> void: var i0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - i0 < ms: faz.call(); atende(); OS.delay_msec(4)
func repassador() -> void:
	srv = PacketPeerUDP.new(); srv.bind(38481, "127.0.0.1"); var u := "turn:127.0.0.1:38481?transport=udp"; var t := Turno.new(u, "u", "s"); var b := PackedByteArray(); b.resize(39); var f := func(): t.gira(Time.get_ticks_msec())
	gira(150, f); t.firma("203.0.113.9", 4000); gira(80, f); viu.clear(); t.manda("203.0.113.9", 4000, b); gira(60, f); var antes := viu.duplicate(); viu.clear()
	hora = 660000; t._firme["203.0.113.9|4000"] -= hora; t._canal[0x4000][2] -= hora; t._deixo.clear(); for i in 2: t.manda("203.0.113.9", 4000, b); gira(60, f)
	certo(antes == ["canal bom"] and viu == ["permissão", "mandou", "mandou"], "TURN: número vencido não se usa (%s, depois %s)" % [antes, viu]); t.fecha()
	# a senha só se pede quando faz falta; o lugar que morre é substituído, e os outros ficam sabendo do novo
	ag = Time.get_ticks_msec(); var d := dono(); d._recado({"t": "sala", "id": 1.0, "c": "BCDFG", "turn": true, "stun": []}, ag); d.posto.estado = "dentro"; d.posto._s = null; d._stun = [{"ip": "", "porta": 1, "dns": -1, "tid": PackedByteArray(), "t": 0, "n": 0, "viu": ["203.0.113.1", 9]}]; d._carona = false
	var pediu := func() -> int: return d.posto._guarda.filter(func(q): return q.t == "turn").size()
	ola(d, 2, sorte(), [["203.0.113.5", 4000.0, "fora"]]); corre(d, 3000); var cedo: int = pediu.call(); corre(d, 1500); var depois: int = pediu.call(); d._recado({"t": "turn", "l": [[u, "u", "s"], [u, "u", "s"]]}, ag); corre(d, 300)
	certo(cedo == 0 and depois == 1 and d._tn != null, "TURN: a senha só é pedida quando o caminho direto não sai (%d, %d)" % [cedo, depois])
	var g := func(): ag = Time.get_ticks_msec() + 5000; d.entra(ag); d.sai(ag)
	d._tn._ini = Time.get_ticks_msec() + 5000; gira(250, g); var um: Array = d._meus.filter(func(c): return c[2] == "turno"); d._tn._morre("teste"); gira(60, g); var nada: Array = d._meus.filter(func(c): return c[2] == "turno"); gira(700, g); var dois: Array = d._meus.filter(func(c): return c[2] == "turno")
	certo(um.size() == 1 and nada.is_empty() and dois.size() == 1 and um != dois, "TURN: morreu um lugar, os outros sabem do segundo (%s, %s, %s)" % [um, nada, dois])
	# o caminho direto morreu, sem carona: pede o repassador assim mesmo
	d._tn.fecha(); d._tn = null; d._quero_turno = 0; var l: Tunel.Ligacao = d._lig[2]; var v: Tunel.Via = l.vias["direta|203.0.113.5|4000"]; l.via = v; v.ok = ag - 20000; v.ouvi = v.ok; v.n = 9; gira(300, g); certo(d._tn != null, "TURN: caminho direto morto não impede o pedido"); d.fecha(); srv.close()

## Repassador por TCP que para de ler no meio da conversa: quem manda não pode esperar por ele, e, quando ele volta a ler, as mensagens têm de estar inteiras.
func cano() -> void:
	var s := TCPServer.new(); s.listen(38482, "127.0.0.1"); var t := Turno.new("turn:127.0.0.1:38482?transport=tcp", "u", "s"); var x: StreamPeerTCP = null; var i0 := Time.get_ticks_msec()
	while t.estado == "ligando" and Time.get_ticks_msec() - i0 < 3000:
		t.gira(Time.get_ticks_msec()); if x == null and s.is_connection_available(): x = s.take_connection()
		if x: x.poll(); if x.get_available_bytes() > 19: var m := Stun.le(x.get_data(x.get_available_bytes())[1]); if m.size(): x.put_data(Stun.poe(Stun.nova(0x0103, m.tid), Stun.LUGAR, Stun.endereco("10.0.0.9", 50000, m.tid)))
		OS.delay_msec(4)
	var b := PackedByteArray(); b.resize(1100); var pior := 0; var pronto := t.estado == "pronto"
	for i in 8000: var a := Time.get_ticks_usec(); t.manda("10.0.0.7", 5000, b); pior = maxi(pior, Time.get_ticks_usec() - a)
	var cheia := t._fila.size(); i0 = Time.get_ticks_msec(); var veio := PackedByteArray()
	while Time.get_ticks_msec() - i0 < 1500: t.gira(Time.get_ticks_msec()); x.poll(); var n := x.get_available_bytes(); if n > 0: veio.append_array(x.get_data(n)[1]); i0 = maxi(i0, Time.get_ticks_msec() - 1300)
	var l := Turno.new("turn:127.0.0.1:9?transport=udp", "u", "s"); l._resto = veio; var q := l._fatia(); var boas := q.filter(func(y): var m := Stun.le(y); return m.size() and m.tipo in [Stun.MANDA, Stun.DEIXA]).size()
	certo(pronto and pior < 30000 and cheia < 60000 and cheia > 8000, "TURN por TCP: com o outro lado sem ler, o envio mais demorado levou %.1f ms, e a fila parou em %d KB" % [pior * .001, cheia / 1024]); certo(boas == q.size() and boas > 100 and l._resto.is_empty(), "TURN por TCP: quando ele volta a ler, as %d mensagens que couberam chegam inteiras" % boas); t.fecha(); s.stop()
## Quanto custa cada olhada, com a sala cheia e muitos caminhos conhecidos.
func custo() -> void:
	var t := dono(); t.posto.estado = "fim"; t.posto._s = null; t._stun = []; ag = Time.get_ticks_msec(); t._tips = ag + 99999
	for g in 7:
		ola(t, g + 2, sorte(), range(12).map(func(x): return ["203.0.113.%d" % (x + 1), 4000.0 + g, "casa"])); var l: Tunel.Ligacao = t._lig[g + 2]; l.via = l.vias.values()[0]; l.pressa = 0; l.ouvi = ag + 100000
		for v in l.vias.values(): v.ok = ag + 100000; v.bati = v.ok; v.ouvi = v.ok
	var a := Time.get_ticks_usec(); for r in 1000: var x := Time.get_ticks_msec(); t.entra(x); t.sai(x)
	var ms := (Time.get_ticks_usec() - a) * 1e-6; certo(ms < 2.0, "TÚNEL: com sete convidados, uma olhada parada custa %.3f ms" % ms); t.fecha()

# ------------------------------------------------------------------ o código de dez letras e os endereços
func enderecos() -> void:
	var ruins := 0; for i in 4000:
		var ip := "%d.%d.%d.%d" % [randi() % 256, randi() % 256, randi() % 256, randi() % 256]; var p := Porteiro.PORTA + randi() % Porteiro.PORTAS; var k := randi() % Porteiro.CHAVES; var c := Porteiro.codigo(ip, p, k); var d := Porteiro.le(c)
		if Porteiro.de_fora(ip): ruins += int(d != {"ip": ip, "porta": p, "chave": k})
		else: ruins += int(d.size() > 0)
	certo(ruins == 0, "CÓDIGO: 4000 endereços vão e voltam (%d erros)" % ruins); var passou := 0; var c := Porteiro.codigo("177.10.20.30", Porteiro.PORTA + 3, 200)
	for i in 10: for l in Porteiro.LETRAS: if l != c[i]: passou += int(Porteiro.le(c.left(i) + l + c.substr(i + 1)).size() > 0)
	for i in 9: if c[i] != c[i + 1]: passou += int(Porteiro.le(c.left(i) + c[i + 1] + c[i] + c.substr(i + 2)).size() > 0)
	certo(passou == 0, "CÓDIGO: uma letra trocada, ou duas invertidas, sempre se nota (%d passaram, em %s)" % [passou, c])
	certo(["10.0.0.1", "192.168.1.1", "172.16.0.1", "100.64.0.1", "127.0.0.1", "169.254.0.1", "0.1.2.3", "224.0.0.1", "x", "::1"].all(func(x): return not Porteiro.de_fora(x)) and Porteiro.de_fora("177.10.20.30") and Porteiro.de_fora("100.10.0.1"), "ENDEREÇO: sabe o que é da casa e o que é da rua")

# ------------------------------------------------------------------ o sistema deixa de aceitar envios
func entupido() -> void:
	var t := dono(); var m := Mutex.new(); var fim := [false]; var jogo := []; var i1 := Time.get_ticks_msec()
	for g in 7:
		t._recado({"t": "vem", "de": g + 2.0, "d": {"k": sorte(), "c": [["203.0.113.%d" % (g + 1), 4000.0, "casa"]]}}, i1); var l: Tunel.Ligacao = t._lig[g + 2]; l.via = l.vias.values()[0]; l.via.ok = i1; l.via.ouvi = i1
		var p := PacketPeerUDP.new(); p.set_dest_address("127.0.0.1", l.lo.get_local_port()); jogo.append(p)
	var th := Thread.new(); th.start(func():
		var b := PackedByteArray(); b.resize(420); var prox := 0
		while not fim[0]:
			m.lock(); var a := Time.get_ticks_msec(); t.entra(a)
			if a >= prox: prox = a + 33; for p: PacketPeerUDP in jogo: p.put_packet(b)
			t.sai(a); m.unlock(); OS.delay_msec(5))
	var i0 := Time.get_ticks_msec(); var pior := 0; var voltas := 0
	while Time.get_ticks_msec() - i0 < 9000: var a := Time.get_ticks_msec(); m.lock(); m.unlock(); pior = maxi(pior, Time.get_ticks_msec() - a); voltas += 1; OS.delay_msec(16)
	fim[0] = true; th.wait_to_finish(); certo(pior < 80 and voltas > 450, "ENTUPIDO: com o roteador mudo, a tela esperou no máximo %d ms (%d quadros em 9 s; %d envios velhos jogados fora)" % [pior, voltas, t._carta.perdidos]); quit(int(ruim > 0))
