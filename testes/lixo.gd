extends SceneTree
## Lixo nos ouvidos do jogo: bytes e recados tortos em tudo o que lê o que vem da internet. Nada pode dar erro, travar nem mudar o que não devia.
## godot --headless --script res://testes/lixo.gd -- --voltas=20000
const M := preload("res://testes/torto.gd")
var ruim := 0; var _ouve := preload("res://testes/ouve.gd").new()
func certo(x: bool, q: String) -> void: print("%s %s" % ["ok     " if x else "FALHOU ", q]); ruim += int(not x)
func _init() -> void: OS.add_logger(_ouve); _corre.call_deferred()
func _corre() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.trim_prefix("--").get_slice("=", 0)] = x.get_slice("=", 1)
	var n := int(a.get("voltas", "20000")); var s := int(a.get("semente", str(randi() % 9999))); seed(s); print("semente %d" % s); await process_frame
	# ---- STUN e TURN: mensagens boas estragadas e bytes ao acaso
	var boa := Stun.poe(Stun.poe(Stun.nova(Stun.RESPOSTA), Stun.VISTO, Stun.endereco("203.0.113.9", 4500, PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]))), Stun.ERRO, PackedByteArray([0, 0, 4, 1, 65]))
	var lidas := 0
	for i in n: var m := Stun.le(_b(boa) if i % 2 else M.bytes(randi() % 90)); if m.size(): lidas += 1; Stun.erro(m); Stun.visto(m)
	certo(lidas > n / 20, "STUN: %d mensagens lidas de %d" % [lidas, n])
	var t := Turno.new("turn:127.0.0.1:9?transport=udp", "eu", "senha"); t.gira(Time.get_ticks_msec()); t.estado = "pronto"; t._canal[0x4000] = ["10.0.0.1", 99, Time.get_ticks_msec()]
	var tb := [Stun.poe(Stun.poe(Stun.nova(Stun.CHEGOU), Stun.PAR, Stun.endereco("10.0.0.1", 99, PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))), Stun.DADOS, M.bytes(30)), PackedByteArray([0x40, 0, 0, 8]) + M.bytes(8), Stun.poe(Stun.nova(Stun.ALOCA | 0x110), Stun.ERRO, PackedByteArray([0, 0, 4, 38]))]
	for i in n:
		t._chega(_b(tb[i % 3]) if i % 4 else M.bytes(randi() % 60))
		if i % 500 == 0: for k in t._pedidos.keys(): t._chega(_b(Stun.nova(Stun.ALOCA | 0x100, k.hex_decode())))
	certo(t.estado == "pronto", "TURN: continua de pé depois de %d mensagens (%d dados passaram)" % [n, t.vem.size()]); t._resto = M.bytes(0)
	for i in n / 10:
		t._resto = M.bytes(randi() % 400); for b in t._fatia(): t._chega(b)
	certo(true, "TURN por TCP: corta qualquer coisa sem erro"); t.fecha()
	# ---- o túnel: recados do serviço e pacotes da rede
	var d := Tunel.new("http://127.0.0.1:9", true, "", {"p": 2, "v": "x"}, 9); var c := Tunel.new("http://127.0.0.1:9", false, "BCDFG", {"p": 2, "v": "x"}); var ag := Time.get_ticks_msec(); var ch: PackedByteArray = c._lig[1].get_meta("chave"); c.posto.eu = 5
	d._recado({"t": "vem", "de": 5, "d": {"k": Marshalls.raw_to_base64(ch), "c": [["10.0.0.9", 9, "casa"]]}}, ag); c._recado({"t": "vem", "de": 1, "d": {"c": [["10.0.0.9", 9, "casa"]]}}, ag); certo(d._lig.has(5) and c._lig[1].conhece.size() == 1, "TÚNEL: os dois lados se conhecem")
	var rec := [{"t": "vem", "de": 5, "d": {"k": Marshalls.raw_to_base64(ch), "c": [["10.0.0.1", 9, "casa"], ["203.0.113.1", 40000, "fora"], ["203.0.113.2", 40000, "turno"]]}}, {"t": "sala", "c": "BCDFG", "s": "x", "id": 1, "h": "z", "carona": true, "stun": ["127.0.0.1:3478"], "turn": true}, {"t": "turn", "l": [["turn:127.0.0.1:9?transport=udp", "a", "b"]]}, {"t": "vivo?"}, {"t": "dono"}, {"t": "sai", "id": 3}]
	for i in n / 4:
		var r = M.estraga(M.um(rec)); if r is Dictionary: d._recado(r, ag + i); c._recado(r, ag + i)
		if i % 50 == 0: d.sai(ag + i); c.sai(ag + i); d.posto._guarda.clear(); c.posto._guarda.clear()
	certo(d._lig.size() <= 13, "TÚNEL: recados tortos não enchem a sala (%d ligações)" % d._lig.size())
	for k in d._lig.keys(): if k != 5: d._lig[k].lo.close(); d._lig.erase(k)
	if not d._lig.has(5) or d._lig[5].get_meta("chave") != ch: d._lig.erase(5); d._recado(rec[0], ag)
	c.posto.eu = 5; var foi := 0; var veio := PacketPeerUDP.new(); veio.bind(0, "127.0.0.1"); d._lig[5].lo_porta = veio.get_local_port(); d._lig[5].lo.set_dest_address("127.0.0.1", veio.get_local_port())
	for i in n: d._chega(M.bytes(39 + 16 * (randi() % 6)) if i % 3 == 0 else _b(c._sela(c._lig[1], randi() % 8, M.bytes(randi() % 90))), M.um(["direta", "turno", "posto"]), "10.0.0.%d" % (randi() % 250), 1 + randi() % 60000, ag + i / 10, M.um([0, 5, 6]))
	while veio.get_available_packet_count() > 0: veio.get_packet(); foi += 1
	certo(foi == 0, "TÚNEL: nenhum de %d pacotes estragados entrou (%d entraram)" % [n, foi]); certo(d._lig[5].vias.size() <= 40, "TÚNEL: %d caminhos guardados" % d._lig[5].vias.size())
	var p := c._sela(c._lig[1], Tunel.DADO, "oi".to_utf8_buffer()); d._chega(p, "direta", "10.0.0.1", 9, ag); d._chega(p, "direta", "10.0.0.1", 9, ag); OS.delay_msec(20); foi = 0
	while veio.get_available_packet_count() > 0: certo(veio.get_packet().get_string_from_utf8() == "oi", "TÚNEL: o pacote bom continua entrando"); foi += 1
	certo(foi == 1, "TÚNEL: o repetido não vale duas vezes"); d.fecha(); c.fecha()
	# ---- carona e recados em texto
	var po := Posto.new("http://127.0.0.1:9", true, "", {"p": 2}); for i in n / 2: po._desfaz(M.bytes(randi() % 300)); po._recado(JSON.stringify(M.estraga(rec[1])) if i % 2 else M.texto(), ag); po.vem.clear(); po._guarda.clear()
	certo(true, "SERVIÇO: %d recados tortos lidos" % (n / 2)); po.fecha()
	# ---- textos: o que é UTF-8 passa igual, o que não é vira "", e o motor não escreve nada
	var bons := 0
	for i in n:
		var x := ""; for k in randi() % 12: x += char(M.um([randi_range(1, 0x7F), randi_range(0x80, 0x7FF), randi_range(0x800, 0xD7FF), randi_range(0xE000, 0xFFFF), randi_range(0x10000, 0x10FFFF)]))
		bons += int(Crivo.texto(x.to_utf8_buffer()) == x)
	certo(bons == n, "TEXTO: %d de %d textos bons passam iguais" % [bons, n])
	for i in n: Crivo.texto(M.bytes(randi() % 24)); Crivo.texto(_b("São João, coração: 100% ção ✓ 𝄞".to_utf8_buffer())); Crivo.le(M.bytes(randi() % 40))
	certo(not [[0xC0, 0x80], [0xED, 0xA0, 0x80], [0xF4, 0x90, 0x80, 0x80], [0xE2, 0x82], [0xFF], [65, 0], [0xF0, 0x80, 0x80, 0x80]].any(func(b): return Crivo.texto(PackedByteArray(b)) != ""), "TEXTO: o que não é UTF-8 vira nada")
	OS.remove_logger(_ouve); certo(_ouve.erros.is_empty(), "o motor não reclamou de nada%s" % ("" if _ouve.erros.is_empty() else ": %d vezes, como em %s" % [_ouve.erros.size(), "; ".join(_ouve.erros.slice(0, 5))]))
	print("LIXO: %s" % ("PASSOU" if ruim == 0 else "FALHOU (%d)" % ruim)); quit(int(ruim > 0))
func _b(x: PackedByteArray) -> PackedByteArray:
	var r = M.estraga(x); while r is PackedByteArray and r == x: r = M.estraga(x)      # uma vez em mil e tantas, o estrago põe no lugar o mesmo byte que já estava lá
	return r if r is PackedByteArray else M.bytes(randi() % 60)
