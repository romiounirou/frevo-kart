extends Node
## Vida do mundo aberto: rotas, conhecidos pelas ruas, racha do convite à chegada, rampas, rodas de frevo e gente na calçada.
## godot --headless --fixed-fps 60 res://testes/vivo.tscn -- --bairro=treze_maio     também recife_antigo
var ruins := 0; var c: Node; var m: Mundo; var k: Kart; var v: MundoVivo
func ok(n: String, b: bool, x := "") -> void: print(("ok     " if b else "FALHOU ") + n + ("  " + x if x != "" else "")); ruins += 0 if b else 1
func _ready() -> void: _vai.call_deferred()
func _q(n: int) -> void: for i in n: await get_tree().physics_frame
## espera até acontecer, no máximo n passos
func _ate(n: int, f: Callable) -> void:
	for i in n:
		if f.call(): return
		await get_tree().physics_frame
func _tecla(t: Key) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = t; e.physical_keycode = t; e.pressed = on; Input.parse_input_event(e); for i in 4: await get_tree().process_frame
func _t(a: String, b: bool) -> void:
	if b and not Input.is_action_pressed(a): Input.action_press(a)
	elif not b and Input.is_action_pressed(a): Input.action_release(a)
func _vai() -> void:
	var arv := get_tree(); get_parent().remove_child(self); arv.root.add_child(self); process_mode = PROCESS_MODE_ALWAYS; process_physics_priority = -10
	Jogo.modo = "livre"; Jogo.pista = Jogo.args.get("bairro", "treze_maio"); Jogo.classe = int(Jogo.args.get("classe", 2)); Jogo.cfg.livre = {}; Jogo.cfg.conquistas = {}; var b: String = Jogo.pista
	arv.change_scene_to_file("res://cenas/corrida.tscn"); if Jogo.args.has("saida"): arv.root.disable_3d = true      # o 3D só é desenhado na hora da foto
	while c == null or c.eu == null or c.cam == null: await arv.process_frame; c = arv.current_scene if arv.current_scene and arv.current_scene.get("eu") != null else null
	m = c.pista.mundo; k = c.eu; v = m.vivo; _diz("montado"); await _q(5)
	await _ate(600, func(): return v.rotas.pronto)
	_diz("rotas prontas"); if Jogo.args.has("saida"): await _fotos(); arv.quit(); return
	ok("grade das ruas pronta", v.rotas.pronto); m.passagem = Vector3(1e6, 0, 1e6)
	# rotas: de entrega a entrega, sempre pela rua
	var feitas := []; var ruim := 0; var fora := 0; var tot := 0; var pior := 9.0
	for i in 12: v.rotas.pede(m.ent(i), m.ent(i + 5), func(r): feitas.append(r))
	await _ate(900, func(): return feitas.size() >= 12)
	for r in feitas:
		if r.size() < 20: ruim += 1
		for q in r: tot += 1; fora += int(m.tipo(q.x, q.y) != 0); pior = minf(pior, m.dist(q.x, q.y))
	ok("todas as entregas se ligam", feitas.size() == 12 and ruim == 0, "%d de %d" % [feitas.size() - ruim, feitas.size()]); ok("a rota vai pela rua", tot > 0 and fora < tot * .12, "%d%% fora, folga %.1f m" % [100 * fora / maxi(1, tot), pior]); ok("a rota não encosta em parede", pior > 1.0)
	# conhecidos andam pelo bairro sem atravessar parede nem enguiçar
	var ini := {}; var anda := {}; var ant := {}; var folga := 9.0; var parado := 0; var saltos := 0
	for n in v.gente: anda[n.k] = 0.0; ant[n.k] = n.k.global_position
	for i in 1500:
		await arv.physics_frame
		for n in v.gente:
			var o: Vector3 = n.k.global_position; var d: float = o.distance_to(ant[n.k]); if d < 2.0: anda[n.k] += d
			else: saltos += 1
			ant[n.k] = o; folga = minf(folga, m.dist(o.x, o.z)); parado += int(absf(n.k.vel) < 1.0)
	ok("os conhecidos passeiam", v.gente.size() > 0 and anda.values().all(func(d): return d > 90.0), str(anda.values().map(func(d): return int(d)))); ok("sem atravessar parede", folga > .2, "%.2f" % folga); ok("quase nunca parados", parado < 1500 * v.gente.size() * .22, "%d%%, %d saltos" % [100 * parado / (1500 * maxi(1, v.gente.size())), saltos])
	# gente na calçada
	var g := c.pista.vida._gente.filter(func(x): return x.g != null).size() as int; ok("gente na calçada", g > c.pista.vida._gente.size() * .5, "%d de %d" % [g, c.pista.vida._gente.size()])
	# racha: convite, contagem, quem ganha
	for venco in [true, false]:
		var r: Kart = v.gente[0].k; var antes := Carreira.moedas(); m.entrega = {}; m._larguei = Vector3.INF; var o := k.global_position; var livre := v._pontos[7]; m.poe(k, Vector3(livre.x, 0, livre.y), 0.0); m.poe(r, Vector3(livre.x + 2.0, 0, livre.y), 0.0); m.entrega = {}; for f in m._ords.size(): m._larguei = Vector3.INF
		await _q(2); m.entrega = {}; m.destino = Vector3.INF; await _q(1); ok("convite para o racha", v.perto_de == r)
		_t("item", true); await _q(2); _t("item", false)
		await _ate(900, func(): return v.racha.get("fase", "") == "conta")
		ok("contagem", v.racha.get("fase", "") == "conta" and v.segura, str(v.racha.get("tot", 0.0))); if v.racha.is_empty(): continue
		_t("acelerar", true); var p0 := k.global_position; await _q(60); ok("ninguém queima a largada", k.global_position.distance_to(p0) < .5); _t("acelerar", false)
		await _ate(400, func(): return v.racha.get("fase", "") == "vale")
		ok("valendo", v.racha.get("fase", "") == "vale" and not v.segura); var al: Vector3 = v.racha.alvo; var rt: PackedVector2Array = v.racha.rota; ok("chegada alcançável", m.alcanca(rt[-1].x, rt[-1].y))
		if venco: await _q(120); m.poe(k, al, 0.0); await _q(3); ok("vence o racha", v.racha.is_empty() and Mundo.guardado(b).rachas == 1 and Carreira.moedas() >= antes + 15 and Conquistas.conta("rachas") == 1)
		else:
			var t := 0; while v.racha.size() and t < 9000: await arv.physics_frame; t += 1
			ok("o rival chega sozinho", v.racha.is_empty() and Mundo.guardado(b).rachas == 1, "%.0f s para %.0f m" % [t / 120.0 if Engine.physics_ticks_per_second == 120 else t / float(Engine.physics_ticks_per_second), Rotas.comp(rt)])
	# o racha tem de sair em qualquer canto do bairro
	var sem := []; for i in 14:
		var li: Vector2 = v._pontos[(i * 37 + 5) % v._pontos.size()]; var ri: Kart = v.gente[i % v.gente.size()].k; m.poe(k, Vector3(li.x, 0, li.y), 0.0); m.poe(ri, Vector3(li.x + 2.0, 0, li.y), 0.0); m.entrega = {}; v.desafia(ri)
		await _ate(1500, func(): return v.racha.get("fase", "") in ["conta", ""]); if v.racha.get("fase", "") != "conta": sem.append(li)
		v.desiste(); await _q(2)
	ok("racha em qualquer canto", sem.is_empty(), "sem saída em %s" % [sem])
	# rampas: voa, pousa e conta
	var voou := []; for i in v.V.rampas.size():
		var q: Array = v.V.rampas[i]; var f := k.frente(q[2]); m._agua = 0.0; var parou := 0.0; m.entrega = {}; m.poe(k, Vector3(q[0] - f.x * 26.0, 0, q[1] - f.z * 26.0), q[2]); k.vel = 21.0; k.mov = k.yaw; k.frevo = 0.0; _t("acelerar", true); var alto := 0.0
		for j in 420:
			await arv.physics_frame; alto = maxf(alto, k.global_position.y - m.base); if j > 40 and not k.ar and Mundo.guardado(b).saltos.has(str(i)): break
		_t("acelerar", false); voou.append(Mundo.guardado(b).saltos.get(str(i), 0.0)); m.destino = Vector3.INF
	ok("todas as rampas fazem voar", voou.all(func(d): return d > 5.0), str(voou)); ok("rampas contadas", Conquistas.conta("rampas") == v.V.rampas.size())
	var lado := v.V.rampas[0] as Array; var fl := k.frente(lado[2] + PI * .5); ok("rampa não é parede", m.dist(lado[0], lado[1]) > 3.0 and v.altura(lado[0], lado[1]) > 1.2 and v.altura(lado[0] + fl.x * 3.0, lado[1] + fl.z * 3.0) < .01)
	# roda de frevo: derrapar por perto
	var ro: Array = v.V.rodas[0]; m._agua = 0.0; m.entrega = {}; m.na_rua(k, Vector3(ro[0], 0, ro[1])); await _q(3); var perto := Vector2(k.global_position.x - ro[0], k.global_position.z - ro[1]).length(); k.vel = 12.0
	for i in 200: k.der = 1; k.global_position = Vector3(k.global_position.x, m.base, k.global_position.z); v._rodas(k, .01)
	k.der = 0; ok("a roda gosta de derrapagem", Mundo.guardado(b).rodas.size() == 1 and Conquistas.conta("rodas") == 1, "a %.1f m" % perto)
	var ct := Mundo.contas(b); ok("contas do bairro", ct.size() == 6 and ct[2][1] == ct[2][2] and Mundo.porcento(b) > 15 and Mundo.porcento(b) < 100, "%d%%" % Mundo.porcento(b))
	# mapa grande: abre com a tecla, viaja até um lugar visitado e fecha sem abrir a pausa
	var visto: Dictionary = c.pista.J.marcos[0]; Mundo.guardado(b).lugares = {visto.nome: true}; v.desiste(); m.entrega = {}; m._agua = 0.0; await _tecla(KEY_M); ok("M abre o mapa e para o jogo", c.hud._mapao != null and get_tree().paused); if c.hud._mapao: ok("só os lugares visitados", c.hud._mapao._lug.size() == 1)
	await _tecla(KEY_RIGHT); await _tecla(KEY_ENTER); var de := Vector2(k.global_position.x - visto.x, k.global_position.z - visto.z).length(); ok("viaja até o lugar", c.hud._mapao == null and not get_tree().paused and de < 60.0, "%.0f m" % de); ok("cai na rua", m.dist(k.global_position.x, k.global_position.z) > 1.0 and m.alcanca(k.global_position.x, k.global_position.z))
	await _tecla(KEY_M); await _tecla(KEY_ESCAPE); ok("Esc fecha o mapa e volta ao jogo", c.hud._mapao == null and c.hud._pausa == null and not get_tree().paused)
	await _tecla(KEY_ESCAPE); ok("pausa", c.hud._pausa != null); var bt: Array = c.hud._pausa.find_children("*", "Button", true, false).filter(func(x): return x.text == "Mapa do bairro") if c.hud._pausa else []; ok("a pausa tem o mapa", bt.size() == 1)
	if bt.size(): bt[0].pressed.emit(); await _q(4); ok("abre pela pausa", c.hud._mapao != null); var mp: MapaGrande = c.hud._mapao; var cl := InputEventMouseButton.new(); cl.button_index = MOUSE_BUTTON_LEFT; cl.pressed = true; cl.position = mp._bx(0).get_center(); mp._gui_input(cl); await _q(4); ok("o toque em Voltar fecha", c.hud._mapao == null and not get_tree().paused)
	print("VIVO: ", "PASSOU" if ruins == 0 else "FALHOU"); arv.quit(0 if ruins == 0 else 1)
## fotos das novidades: --saida=pasta [--quais=roda,rampa,convite,racha,mapa,calcada]. O 3D fica desligado enquanto se anda, para não gastar à toa. Use --fixed-fps 20.
func _foto(n: String) -> void:
	get_tree().root.disable_3d = false; for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/vivo_%s_%s.jpg" % [Jogo.args.saida, m.p.id, n], .93); print("foto ", n, " desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triângulos ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().root.disable_3d = true
func _diz(s: String) -> void: if Jogo.args.has("saida"): print("%6.1f s  %s" % [Time.get_ticks_msec() * .001, s])
func _limpo() -> void: m.entrega = {}; m.destino = Vector3.INF; m._farol.visible = false; c.hud._tm = 0.0; c.hud._marco.modulate.a = 0.0; if Jogo._placa_c: Jogo._placa_c.visible = false
func _fotos() -> void:
	var L := String(Jogo.args.get("quais", "roda,rampa,convite,racha,mapa,calcada")).split(","); await _q(240); _diz("vai fotografar")
	for n in L:
		_limpo(); var i := int(Jogo.args.get("n", 0))
		match n:
			"roda":
				var r: Array = v.V.rodas[i]; m.na_rua(k, Vector3(r[0], 0, r[1])); var me := 0.0; var a := 0.0
				for t in 16:
					var f := k.frente(t * TAU / 16); var n2 := 0.0; for s in range(3, 17): if m.dist(r[0] - f.x * s, r[1] - f.z * s) > 1.8: n2 += 1.0 if n2 == s - 3 else 0.0
					if n2 > me: me = n2; a = t * TAU / 16
				var g := k.frente(a) * minf(me + 1.0, 8.0); m.poe(k, Vector3(r[0], 0, r[1]) - g, a)
			"rampa":
				var q: Array = v.V.rampas[i]; var f := k.frente(q[2]); m.poe(k, Vector3(q[0] - f.x * 26.0, 0, q[1] - f.z * 26.0), q[2]); k.vel = 21.0; _t("acelerar", true); await _ate(200, func(): return k.global_position.distance_to(Vector3(q[0], k.global_position.y, q[1])) < 11.0); await _foto("rampa_antes"); await _ate(200, func(): return k.ar); await _q(8)
			"convite": var o: Vector2 = v._pontos[7 + i]; m.poe(k, Vector3(o.x, 0, o.y), 0.0); m.na_rua(k, k.global_position); var f := k.frente(k.yaw); m.poe(v.gente[0].k, k.global_position + f * 6.0 + k.global_basis.x * 1.5, k.yaw)
			"racha": m.na_rua(k, k.global_position); m.poe(v.gente[0].k, k.global_position + k.global_basis.x * 2.2, k.yaw); v.desafia(v.gente[0].k); await _ate(900, func(): return v.racha.get("fase", "") == "vale"); _t("acelerar", true); await _q(170)
			"mapa": c.hud._abre_mapa(); c.hud._mapao.sel = 0 if c.hud._mapao._lug.size() else -1
			"calcada":
				if c.hud._mapao: c.hud._fecha_mapa(); v.desiste()
				m.na_rua(k, Vector3(v._pontos[40 + i].x, 0, v._pontos[40 + i].y)); await _q(150)
		await _q(3) if n != "mapa" else null; _t("acelerar", false) if n == "nada" else null; c.cam.ini = n != "racha" and n != "rampa"; await _foto(n); _t("acelerar", false)
