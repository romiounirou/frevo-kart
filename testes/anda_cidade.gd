extends Node
## Mundo aberto na cidade inteira: dirige sozinho por um caminho longo e confere se a rua está sempre pronta na frente, sem degrau, sem parede no meio e sem quadro lento.
## godot --headless --fixed-fps 60 res://testes/anda_cidade.tscn -- [--de="rua x"] [--ate="rua y"] [--seg=60]
var c: Node; var w: MundoCidade; var bat := {}; var n := {}; var t0 := 0; var _y := 0.0; var saltos := []; var lentos := 0; var quadros := 0; var freou := 0; var fila := 0; var metros := 0.0; var _o := Vector3.ZERO; var bairros := {}; var preso := 0.0; var falhou := 0
func ok(b: bool, q: String) -> void: print(("  ok     " if b else "  FALHOU ") + q); if not b: falhou += 1
func _lugar(tx: String) -> Vector2: var cid := Cidade.eu(); var r := cid.acha(tx, 1); return cid.meio(r[0].t) if r.size() else Vector2.INF
func _ready() -> void:
	t0 = Time.get_ticks_msec(); var de := String(Jogo.args.get("de", "rua da aurora")); Jogo.modo = "livre"; Jogo.pista = "cidade"; Jogo.lugar = _lugar(de); print("mapa em ", Time.get_ticks_msec() - t0, " ms; sai de ", de)
	t0 = Time.get_ticks_msec(); Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar}); while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await get_tree().process_frame
	Jogo.aberta.espera(); print("quadras de partida em ", Time.get_ticks_msec() - t0, " ms, ", Jogo.aberta.ob._feitas.size(), " quadras"); if Jogo.aberta.erro != "": print("ERRO ", Jogo.aberta.erro); get_tree().quit(1); return
	t0 = Time.get_ticks_msec(); c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); w = c.pista.mundo; print("cena em ", Time.get_ticks_msec() - t0, " ms"); c._tc = .05
	c.eu.evento.connect(_evento); n = {"k": c.eu, "rota": PackedVector2Array(), "i": 0, "preso": 0.0, "espera": 99999.0, "desvio": 0.0, "pede": true, "total": 0.0}; w.vivo.gente.append(n); c.eu.auto = true
	while not w.vivo.rotas.pronto: await get_tree().process_frame
	var fim := _lugar(String(Jogo.args.get("ate", "avenida caxanga"))) - w.O; t0 = Time.get_ticks_msec(); w.vivo.rotas.exata = true; w.vivo.rotas.pede(c.eu.global_position, Vector3(fim.x, 0, fim.y), func(r): n.rota = r; n.i = 0; print("caminho de ", int(Rotas.comp(r)), " m em ", Time.get_ticks_msec() - t0, " ms"), c.eu.frente(c.eu.yaw))
	_o = c.eu.global_position; _y = _o.y; t0 = Time.get_ticks_msec(); _t0u = Time.get_ticks_usec(); w.ob.pior = 0.0; w.ob.ms_aqui = 0.0; w.ob.pior_pede = 0.0; print("na partida, o quadro mais longo levou ", snappedf(Canteiro.pior_quadro, .1), " ms"); Canteiro.pior_quadro = 0.0
func _process(dt: float) -> void:
	if w == null or n.get("rota", PackedVector2Array()).is_empty(): return
	quadros += 1; var adianta := quadros * 16667 - (Time.get_ticks_usec() - _t0u); if adianta > 0 and not Jogo.args.has("corre"): OS.delay_usec(adianta)      # em tempo real: é assim que se sabe se a rua sobe a tempo
	var o: Vector3 = c.eu.global_position; var d := Vector2(o.x - _o.x, o.z - _o.z).length(); if d < 20.0: metros += d
	if d < 3.0 and absf(o.y - _o.y) > maxf(.16, d * .5) and not c.eu.ar: saltos.append([snappedf(o.y - _o.y, .01), Vector2i(o.x, o.z)])
	_o = o; trilha.append(Vector2(o.x, o.z)); bairros[w.bairro] = 1; preso = preso + dt if absf(c.eu.vel) < 1.0 else 0.0
	if n.i > _imax: _imax = n.i; _sem = 0.0
	else: _sem += dt
	if _sem > 4.0 and presos < 4: presos += 1; _sem = -6.0; _conta_preso(o)
	var f: Vector3 = c.eu.frente(c.eu.mov); if w._qd(o.x + f.x * 60.0, o.z + f.z * 60.0) == null: fila += 1
	if quadros % 1200 == 0: _pesa()
	var alvo := float(Jogo.args.get("seg", "40"))
	if quadros / 60.0 > alvo or n.i >= n.rota.size() - 5 or Time.get_ticks_msec() - t0 > int(Jogo.args.get("lim", "60")) * 1000:
		var s := quadros / 60.0; print("andou ", int(metros), " m em ", snappedf(s, .1), " s de jogo, ", snappedf(metros / s, .1), " m/s; faltam ", int((n.rota.size() - n.i) * 2), " m"); print("  eventos ", bat, "  bairros ", bairros.keys(), "  muros ", muros); print("  quadras erguidas ", w.ob.erguidas, ", ", w.ob.ms_fora, " ms fora da linha principal; aqui ", snappedf(w.ob.ms_aqui / quadros, .01), " ms por quadro, pior ", snappedf(w.ob.pior, .1), "; perto ", w.ob.vivas.size(), " na tela ", w.ob._nos.size(), " na fila ", w.ob.falta())
		_pesa(); print("  pior quadro de montagem ", snappedf(Canteiro.pior_quadro, .1), " ms, pior lista ", snappedf(w.ob.pior_pede, .1), " ms; memória a cada 20 s: ", peso); print("  degraus ", saltos.size(), " ", saltos.slice(0, 12)); if peso.size() > 4: ok(peso[-1] < peso[1] * 1.35 + 60, "a memória não cresce com o passeio (%d MB aos 40 s, %d no fim)" % [peso[1], peso[-1]])
		ok(fila == 0, "a rua está sempre pronta 60 m à frente (%d quadros sem)" % fila); ok(saltos.size() < 3, "sem degrau na rua"); ok(int(bat.get("parede", 0)) < 2 + metros / 200.0, "poucas batidas em parede (%d)" % int(bat.get("parede", 0))); ok(int(bat.get("carro", 0)) < 8 + metros / 80.0, "poucos esbarrões no trânsito (%d)" % int(bat.get("carro", 0))); ok(metros > s * 9.0, "anda de verdade"); print("CIDADE ABERTA: ", "PASSOU" if falhou == 0 else "FALHOU"); set_process(false); get_tree().quit()

## Quanto o jogo ocupa: o que ficou para trás tem de ir embora.
var peso := []
func _pesa() -> void: peso.append(int(OS.get_static_memory_usage() / 1048576.0))
func _evento(_q, tp) -> void:
	var o: Vector3 = c.eu.global_position; var h := "%s (%d,%d)" % [w.rua, roundi(o.x / 8.0) * 8, roundi(o.z / 8.0) * 8]
	if tp == "parede" and Jogo.args.has("quem"): _quem(o)
	if tp == "parede" and _carro(o): tp = "carro"
	bat[tp] = bat.get(tp, 0) + 1
	if tp != "parede": return
	muros[h] = muros.get(h, 0) + 1
	if Jogo.args.has("retrato") and _rt.distance_to(Vector2(o.x, o.z)) > 45.0: _rt = Vector2(o.x, o.z); _retrato(Vector2(o.x, o.z))
## Encostar num carro do trânsito não é bater numa parede: conta à parte.
func _carro(o: Vector3) -> bool:
	var f: Vector3 = c.eu.frente(c.eu.yaw)
	for x in c.pista.vida.carros_agora: var v: Vector3 = x[0] - o; if absf(v.dot(f)) < 9.0 and absf(v.dot(Vector3(-f.z, 0, f.x))) < 5.0: return true
	return false
func _quem(o: Vector3) -> void:
	var f: Vector3 = c.eu.frente(c.eu.yaw); var l := []
	for x in c.pista.vida.carros_agora: var v: Vector3 = x[0] - o; var na := v.dot(f); var at := v.dot(Vector3(-f.z, 0, f.x)); if absf(na) < 9.0 and absf(at) < 5.0: l.append("carro frente %.1f lado %.1f meio %.1f sentido %.1f" % [na, at, x[2], f.dot(x[1])])
	for x: Kart in c.karts: if x != c.eu: var v: Vector3 = x.global_position - o; if v.length() < 5.0: l.append("kart %s frente %.1f lado %.1f" % [x.id, v.dot(f), v.dot(Vector3(-f.z, 0, f.x))])
	print("  bateu a ", snappedf(c.eu.vel, .1), " m/s, folga ", snappedf(w.dist(o.x, o.z), .1), " desvio ", snappedf(n.desvio, .1), " ", l)
var trilha := PackedVector2Array(); var _nr := 0; var _rt := Vector2(1e6, 1e6)
## Um retrato de cima do lugar em que ele bateu: o que é livre, o que prende, a linha que ele segue (amarelo) e por onde passou (vermelho).
func _retrato(m: Vector2) -> void:
	if _nr >= 8: return
	_nr += 1; var N := 360; var e := .2; var im := Image.create(N, N, false, Image.FORMAT_RGB8); var z := m - Vector2.ONE * N * e * .5
	for j in N: for i in N:
		var v := z + Vector2(i + .5, j + .5) * e; var d := w.dist(v.x, v.y); var tp := w.tipo(v.x, v.y); var q := w._qd(v.x, v.y)
		im.set_pixel(i, j, Color("#401020") if q == null else Color("#101010") if d < 0.0 else Color("#803030") if d < .85 else [Color("#707070"), Color("#b0a890"), Color("#608050"), Color("#c0b0a0"), Color("#806050"), Color("#3060a0")][mini(tp, 5)])
	for l: Array in [[n.rota, Color.YELLOW], [trilha, Color.RED]]: for v: Vector2 in l[0]: var u := ((v - z) / e).floor(); for a in 2: for b in 2: if u.x + a >= 0 and u.y + b >= 0 and u.x + a < N and u.y + b < N: im.set_pixel(int(u.x) + a, int(u.y) + b, l[1])
	im.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST); im.save_jpg("%s/muro_%d.jpg" % [Jogo.args.retrato, _nr], .9); print("RETRATO ", _nr, " em ", m, " ", w.rua)
var muros := {}; var _t0u := 0; var presos := 0; var _imax := 0; var _sem := 0.0
## Onde ele ficou preso: o que há em volta e como está a linha que ele segue.
func _conta_preso(o: Vector3) -> void:
	var i: int = n.i; var l := []; for j in range(maxi(0, i - 1), mini(n.rota.size(), i + 9)): var v: Vector2 = n.rota[j]; l.append("%.1f,%.1f d%.1f t%d" % [v.x - o.x, v.y - o.z, w.dist(v.x, v.y), w.tipo(v.x, v.y)])
	if Jogo.args.has("retrato"): _retrato(Vector2(o.x, o.z))
	print("   vel ", snappedf(c.eu.vel, .01), " ac ", c.eu.e_ac, " fr ", c.eu.e_fr, " vi ", snappedf(c.eu.e_vi, .01), " n ", {"i": n.i, "preso": n.preso, "total": n.total, "espera": n.espera, "desvio": n.desvio, "tam": n.rota.size()}, " segura ", w.vivo.segura, " agua ", w._agua, " rodando ", c.eu.rodando)
	print("PRESO em ", Vector2(o.x, o.z), " rua ", w.rua, " yaw ", snappedf(c.eu.yaw, .01), " dist ", snappedf(w.dist(o.x, o.z), .01), " linha ", l); var v := Vector2(o.x, o.z); var g := []
	for e: Array in w.ob.gw.get(Vector2i(floori(o.x * .125), floori(o.z * .125)), []): for x: Array in e[1]: g.append([snappedf(Geometry2D.get_closest_point_to_segment(v, x[0], x[1]).distance_to(v), .01), x[3] if x.size() > 3 else "?", x[0] - v, x[1] - v])
	g.sort_custom(func(a, b): return a[0] < b[0]); print("   paredes ", g.slice(0, 5)); var q := w._qd(o.x, o.z); for r in q.ruas: if r.cx.has_point(v): var md := INF; var mi := 0; for j in r.n: var d: float = r.C[j].distance_to(v); if d < md: md = d; mi = j
