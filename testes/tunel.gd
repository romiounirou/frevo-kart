extends SceneTree
## Só o fio, sem o jogo: abre ou entra numa sala pelo túnel e mede. Quem monta as casas e os roteadores é testes/casas.py.
##   godot --headless --script res://testes/tunel.gd -- --dono --servico=http://… --sala=arquivo --tempo=12
## A última linha da saída é um JSON com o que se viu.
var a := {}; var t: Tomada; var ini := 0; var n := {}; var r := {"entrou": 0, "por": "", "rtt": 0.0, "vieram": 0, "faltam": 0, "certos": 0, "saiu": 0, "vai": [], "buraco": 0, "tarde": 0}; var voltou := 0; var pares := {}; var ult := {}; var prox := 0; var seq := 0; var nome := ""; var dono := false; var cod := false; var fim := 0; var falou := 0; var ouvi := 0
func _init() -> void:
	for x in OS.get_cmdline_user_args(): a[x.trim_prefix("--").get_slice("=", 0)] = x.get_slice("=", 1) if "=" in x else "1"
	if a.has("raiz"): Turno.raiz = X509Certificate.new(); Turno.raiz.load(a.raiz)
	dono = a.has("dono"); nome = a.get("nome", "?"); ini = Time.get_ticks_msec(); t = Tomada.new(); t.paciencia(int(a.get("paciencia", "9000"))); t.passo = 6; var q := {"p": "2", "v": "teste"}
	if dono: t.serve(int(a.get("porta", "24810")), 10); t.poe_tunel(Tunel.new(a.servico, true, "", q, int(a.get("porta", "24810"))))
	t.peer_connected.connect(func(x: int): pares[x] = {"seq": 0, "certo": 0}; ouvi = Time.get_ticks_msec(); if r.entrou == 0: r.entrou = Time.get_ticks_msec() - ini)
	t.peer_disconnected.connect(func(x: int): pares.erase(x); r.saiu += 1)
	fim = ini + int(float(a.get("tempo", "12")) * 1000)
func _process(_d: float) -> bool:
	var ag := Time.get_ticks_msec()
	if not dono and t.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED and r.entrou == 0 and not cod:
		if FileAccess.file_exists(a.sala): var c := FileAccess.get_file_as_string(a.sala).strip_edges(); if c != "": cod = true; ini = Time.get_ticks_msec(); t.bate_tunel(Tunel.new(a.servico, false, c, {"p": "2", "v": "teste"}))
	if dono and not cod: var s := t.na_internet(); if s.codigo != "": cod = true; var f := FileAccess.open(a.sala, FileAccess.WRITE); f.store_string(s.codigo); f.close()
	t.poll()
	while t.get_available_packet_count() > 0:
		var q := t.get_packet_peer(); var m := t.get_packet_mode(); var b := t.get_packet(); if b.size() < 12 or not pares.has(q): continue
		if r.vieram and ag - ouvi > 1500: voltou = ag
		r.buraco = maxi(r.buraco, ag - ouvi) if r.vieram else 0; ouvi = ag
		var k := b.decode_u32(0); if m == MultiplayerPeer.TRANSFER_MODE_RELIABLE: r.certos += int(k == pares[q].certo + 1); pares[q].certo = k; r.tarde = maxi(r.tarde, ag - voltou) if voltou and Time.get_unix_time_from_system() - b.decode_double(4) > 1.0 else r.tarde; continue      # tarde: depois que a rede voltou, por quanto tempo ainda chegou recado velho
		if pares[q].seq and k > pares[q].seq: r.faltam += k - pares[q].seq - 1
		pares[q].seq = maxi(k, pares[q].seq); r.vieram += 1
	if pares.size() and ag >= prox:
		prox = ag + 33; seq += 1; var b := PackedByteArray(); b.resize(200 if seq % 30 else 1900); b.encode_u32(0, seq); t.set_target_peer(0); t.set_transfer_channel(1); t.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED); t.put_packet(b)      # um em trinta é grande: vai partido em dois
		if seq % 10 == 0: falou += 1; b = PackedByteArray(); b.resize(40); b.encode_u32(0, falou); b.encode_double(4, Time.get_unix_time_from_system()); t.set_transfer_channel(2); t.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE); t.put_packet(b)
	if not dono:
		var p := t.na_internet(); if p.size() and p.por != r.por: r.por = p.por; r.vai.append([ag - ini, p.onde])
		if p.size() and p.erro != "" and not r.has("erro"): r["erro"] = p.erro
	OS.delay_msec(8)
	if ag < fim: return false
	r.rtt = snappedf(t.volta * 1000, .1); r["nome"] = nome; r["gente"] = pares.size(); r["mandou"] = falou; r["repetiu"] = t.tunel.repetiu if t.tunel else 0; t.close(); Porteiro.varre(true); print("\n#", JSON.stringify(r)); return true
