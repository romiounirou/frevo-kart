extends Node
## Mundo aberto. Sem fotos: solta o kart em muitos pontos, dirige às cegas e confere que ele nunca entra em prédio, cai no vazio ou fica preso; depois testa sombrinha, entrega, água e passagem.
## godot --headless --fixed-fps 60 res://testes/livre.tscn -- --bairro=treze_maio            fotos: --bairro=... --em="x:z:giro,..." --saida=pasta [--alt=2.2 --solto]
var ruins := 0
func ok(n: String, v: bool, x := "") -> void: print(("ok     " if v else "FALHOU ") + n + ("  " + x if x != "" else "")); ruins += 0 if v else 1
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	var arv := get_tree(); get_parent().remove_child(self); arv.root.add_child(self); process_mode = PROCESS_MODE_ALWAYS; process_physics_priority = -10
	Jogo.modo = "livre"; Jogo.pista = Jogo.args.get("bairro", "treze_maio"); Jogo.classe = 2; Jogo.cfg.livre = {}; Jogo.cfg.conquistas = {}; var b: String = Jogo.pista
	arv.change_scene_to_file("res://cenas/corrida.tscn"); var c: Node = null
	while c == null or c.eu == null or c.cam == null: await arv.process_frame; c = arv.current_scene if arv.current_scene and arv.current_scene.get("eu") != null else null
	for i in 5: await arv.physics_frame
	var m: Mundo = c.pista.mundo; var k: Kart = c.eu; ok("bairro montado", m != null and c.estado == "corrida" and c.valendo)
	if Jogo.args.has("pesa"): await _pesa(c, m, k); arv.quit(); return
	if Jogo.args.has("em"): await _fotos(c, m, k); arv.quit(); return
	ok("contenções escondidas", c.pista.find_children("barreira*", "MeshInstance3D", true, false).all(func(n): return not n.visible)); ok("sem caixas nem voltas", c.caixas.is_empty())
	# dirige às cegas
	var r := RandomNumberGenerator.new(); r.seed = 7; var livres := []; var pior := 9.0; var parado := 0; var maxpar := 0; var andou := 0.0; var chao_ruim := 0; var ruas := {}
	for q in m.nomes: for v in q[1]: if m.alcanca(v.x, v.y) and m.dist(v.x, v.y) > 1.8 and m.tipo(v.x, v.y) == 0: livres.append(v)
	ok("há ruas por onde andar", livres.size() > 60, str(livres.size()))
	var pas := m.passagem; m.passagem = Vector3(1e6, 0, 1e6)      # às cegas ninguém muda de bairro
	for volta in 16:
		var v: Vector2 = livres[r.randi() % livres.size()]; m._seguros.clear(); m._agua = 0.0; m.entrega = {}; m.poe(k, Vector3(v.x, 0, v.y), r.randf() * TAU); parado = 0; var vi := 0.0; var re := 0
		for t in 330:
			if t % 25 == 0: vi = r.randf_range(-1, 1) * (1.0 if r.randf() < .6 else .2)
			var f := k.frente(k.yaw); var o := k.global_position; var aberto := func(g: float) -> float: var w: Vector3 = o + k.frente(k.yaw + g) * 9.0; return m.dist(w.x, w.z)
			if aberto.call(0.0) < 1.4: vi = 1.0 if aberto.call(.6) > aberto.call(-.6) else -1.0      # quem joga vê a parede chegando
			if absf(k.vel) < 1.0: parado += 1
			else: parado = maxi(0, parado - 3)
			if parado > 25: re = 45; parado = 0
			re -= 1; _t("acelerar", re <= 0); _t("frear", re > 0); _t("esquerda", vi > .3); _t("direita", vi < -.3); await arv.physics_frame
			var p := k.global_position; andou += p.distance_to(o) if p.distance_to(o) < 3.0 else 0.0; ruas[m.rua] = 1
			if m._agua <= 0.0:
				pior = minf(pior, m.dist(p.x, p.z)); if p.y < m.base - .3 or p.y > m.base + 4.0: chao_ruim += 1
			maxpar = maxi(maxpar, parado)
	_solta()
	ok("não entra em prédio", pior > .25, "folga mínima %.2f m" % pior); ok("nunca some do chão", chao_ruim == 0, str(chao_ruim)); ok("anda de verdade", andou > 500.0, "%d m, %d ruas" % [andou, ruas.size()])
	# longe do circuito os golpes valem do mesmo jeito
	ok("a rua sabe onde o jogador está", c.pista.vida.eu.distance_to(k.global_position) < 5.0); var longe := livres.filter(func(v): return m.dist(v.x, v.y) > 2.5 and absf(c.pista.projeta(Vector3(v.x, 0, v.y), c.pista.indice_global(Vector3(v.x, 0, v.y)), 9).y) > 40.0)
	for tp in ["coco", "manga", "moeda", "caranguejo", "tubarao", "bolo", "tapioca"]:
		var v: Vector2 = longe[r.randi() % longe.size()]; m._agua = 0.0; m.poe(k, Vector3(v.x, 0, v.y), 0.0); c.armas.clear(); c._arma(k, tp, 2.2); await _q(2); ok("%s sai perto do kart" % tp, c.armas.size() == 1 and c.armas[0].no.global_position.distance_to(k.global_position) < 6.0 and c.armas[0].no.is_inside_tree()); var pr := 9.0
		for i in 60: await arv.physics_frame; if c.armas.size() and not tp in ["bolo", "tapioca"]: pr = minf(pr, m.dist(c.armas[0].p.x, c.armas[0].p.z))
		ok("%s não atravessa parede" % tp, pr > -.8, "%.2f" % pr)
		for q in c.armas: q.no.queue_free()
		c.armas.clear()
	var gir := 0.0
	for i in 6:
		var v: Vector2 = longe[r.randi() % longe.size()]; m._agua = 0.0; var a0 := 0.0; var md := 0.0
		for j in 16:
			var g := TAU * j / 16.0; var d := 0.0; while d < 60.0 and m.dist(v.x - sin(g) * d, v.y - cos(g) * d) > 1.2: d += 1.0
			if d > md: md = d; a0 = g
		m.poe(k, Vector3(v.x, 0, v.y), a0); k.rojao = 1.2; _t("acelerar", true); await _q(20); gir = maxf(gir, absf(wrapf(k.yaw - a0, -PI, PI))); k.rojao = 0.0; _solta()
	ok("no golpe o volante continua com o jogador", gir < .1, "%.2f" % gir); k.combo = 0; k.passos = 0; k.t_combo = 0.0; k.espera = 0.0
	for i in 6: k.ferve(.01)
	ok("moeda não conta como manobra", not Conquistas.feita("combo")); m.entrega = {}; await _q(100)
	# câmera não atravessa parede
	var dentro := 0
	for i in 300:
		var v: Vector2 = livres[r.randi() % livres.size()]; var o := Vector3(v.x, 0, v.y); var q := m.camera(o, o - k.frente(r.randf() * TAU) * 6.0 + Vector3.UP * 2.0); dentro += int(m.alto(q.x, q.z))
	ok("câmera fora das paredes", dentro == 0, str(dentro))
	# sombrinha, entrega, água e passagem
	var s: Dictionary = m.sombr[0]; var n0 := m.sombr.size(); var moe := Carreira.moedas(); var n1: int = Mundo.guardado(b).sombrinhas.size(); m.poe(k, s.p, 0.0); await _q(4); ok("pega a sombrinha", m.sombr.size() == n0 - 1 and Mundo.guardado(b).sombrinhas.size() == n1 + 1 and Carreira.moedas() == moe + 5)
	m.entrega = {}; m._perto_coleta(m.ent(0)); m.poe(k, m.ent(0), 0.0); await _q(4); ok("começa a entrega", not m.entrega.is_empty() and m.restam > 10.0, m.hud_txt() if m.has_method("hud_txt") else "")
	var de := m.destino; m.poe(k, de, 0.0); await _q(4); ok("entrega feita", m.entrega.is_empty() and m.feitas == 1 and Conquistas.conta("entregas") == 1)
	await _q(200); var ag := Vector2.INF
	for z in range(0, m.A, 3): for x in range(0, m.L, 3): if ag == Vector2.INF and m.m[(z * m.L + x) * 3 + 1] & 15 == 5 and m.m[(z * m.L + x) * 3] > 150 and m.m[(z * m.L + x) * 3] < 230: ag = Vector2(m.x0 + x * m.res, m.z0 + z * m.res)
	var bom: Array = m._seguros[0] if m._seguros.size() else [k.global_position, 0.0]; k.global_position = Vector3(ag.x, m.base, ag.y); k.ar = false; await _q(3); ok("cai na água", m._agua > 0.0); await _q(int(Engine.physics_ticks_per_second * 1.8)); ok("volta para a rua", m._agua <= 0.0 and m.tipo(k.global_position.x, k.global_position.z) != 5 and k.global_position.distance_to(bom[0]) < 30.0, "%s %s %.2f" % [k.global_position, bom[0], m._agua])
	m.poe(k, k.global_position + Vector3(.1, 0, 0), 0.0); m.desvira(k); ok("volta para o meio da rua", m.tipo(k.global_position.x, k.global_position.z) == 0)
	ok("conquistas contadas", Conquistas.feita("rua_livre") and Conquistas.feita("mergulho") and Conquistas.conta("sombrinhas_" + b) == n1 + 1, str(Conquistas.est().n))
	m.passagem = pas; await _q(2); m._pode_passar = true; m.entrega = {}; m.poe(k, m.passagem, 0.0); await _q(3); ok("passagem leva ao vizinho", Jogo.pista != b and Jogo.chegou_a_pe)
	c.hud.pausa(); ok("não pausa no meio da passagem", not arv.paused)
	var t0 := Time.get_ticks_msec(); var c2: Node = null
	while Time.get_ticks_msec() - t0 < 60000: await arv.process_frame; c2 = arv.current_scene; if c2 and c2 != c and c2.get("eu") != null and c2.get("estado") == "corrida": break
	await _q(5); var ch: bool = c2 != null and c2.get("pista") != null and c2.pista.mundo != null; ok("chega no bairro vizinho", ch and c2.pista.id == Jogo.pista)
	if ch: var o2: Vector3 = c2.eu.global_position; ok("nasce na passagem", o2.distance_to(c2.pista.mundo.passagem) < 8.0 and c2.pista.mundo.dist(o2.x, o2.z) > .8 and not c2.pista.mundo._pode_passar)
	print("LIVRE: ", "PASSOU" if ruins == 0 else "FALHOU"); arv.quit(0 if ruins == 0 else 1)
func _q(n: int) -> void: for i in n: await get_tree().physics_frame
func _t(a: String, v: bool) -> void:
	if v and not Input.is_action_pressed(a): Input.action_press(a)
	elif not v and Input.is_action_pressed(a): Input.action_release(a)
func _solta() -> void: for a in ["acelerar", "frear", "esquerda", "direita"]: _t(a, false)
func _fotos(c: Node, m: Mundo, k: Kart) -> void:
	var i := 0
	for e in String(Jogo.args.em).split(","):
		var q := e.split_floats(":"); m.entrega = {}
		if q.size() > 3 and q[3] > 0.0: # à toa: anda um pouco antes da foto
			m.poe(k, Vector3(q[0], 0, q[1]), deg_to_rad(q[2])); _t("acelerar", true); for j in int(q[3]): await get_tree().physics_frame
		else: m.poe(k, Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
		c.cam.ini = true; for j in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/livre_%s_%d.jpg" % [Jogo.args.get("saida", "."), Jogo.pista, i], .92); print("foto ", i, " prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " rua ", m.rua); i += 1; _solta()
## Quanto cada parte do cenário custa num ponto: --pesa --em="x:z:giro". Esconde um grupo de cada vez e mede de novo.
func _pesa(c: Node, m: Mundo, k: Kart) -> void:
	var q := String(Jogo.args.em).split(",")[0].split_floats(":"); m.poe(k, Vector3(q[0], 0, q[1]), deg_to_rad(q[2])); c.cam.ini = true; for j in 8: await get_tree().process_frame
	var mede := func() -> Array:
		for j in 2: await RenderingServer.frame_post_draw
		return [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
	get_tree().paused = true; var a0: Array = await mede.call(); print("tudo: ", a0); var g := {}; if Jogo.args.pesa == "so": return
	for n: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var no: String = ("mundo/" if m.is_ancestor_of(n) else "vida/" if c.pista.vida.is_ancestor_of(n) else "pista/" if c.pista.is_ancestor_of(n) else "corrida/") + String(n.name).lstrip("@").split("_")[0].split("@")[0]
		if not g.has(no): g[no] = []
		g[no].append(n)
	for no in g:
		for n in g[no]: n.visible = false
		var a: Array = await mede.call(); print("%6d desenhos %9d triângulos %5d nós  %s" % [a0[0] - a[0], a0[1] - a[1], g[no].size(), no])
		for n in g[no]: n.visible = true
