extends Node
## O mesmo ponto de uma pista em cinco etapas, para a página de lançamento: só as linhas do mapa, a malha, os volumes, as cores e a corrida pronta.
## godot --fixed-fps 60 res://testes/etapas.tscn -- --ver=ladeira_se --pos=1000 --fila=2 --saida=pasta --cine=8:7:16:-2:1:-6:55 [--olha] (--olha: só a foto pronta, para escolher o lugar; --prova: a mesma vista com um efeito de luz desligado por vez; --origem=lon,lat da pista em tools/rotas.py põe o mapa no lugar; várias posições e câmeras separadas por ;)
var c: Node
func _tira(nome: String, antes := 4) -> void:
	for i in antes: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Jogo.args.saida, nome]); print("etapa ", nome)
func _ready() -> void:
	var a := Jogo.args; RenderingServer.set_debug_generate_wireframes(not a.has("olha")); RenderingServer.render_loop_enabled = false; Jogo.pista = String(a.get("ver", "ladeira_se")); Jogo.modo = "corrida"
	c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); c._tc = .05; c.eu.auto = true; c.hud.visible = false; while c.t < 1.2: await get_tree().process_frame
	var fl := int(a.get("fila", "2")); var ps := float(a.get("passo", "5.4")); var lista := String(a.get("pos", "0")).split(";"); var cines := String(a.get("cine", "")).split(";")
	for v in lista.size():
		a.cine = cines[mini(v, cines.size() - 1)]
		for i: int in c.karts.size():
			var k: Kart = c.karts[(i + c.karts.find(c.eu)) % c.karts.size()]; var at := i - fl if i > fl else -i; k.posiciona((c.pista.L if c.pista.fechado else 0.0) + float(lista[v]) - at * ps, [0.0, 2.3, -2.2, 1.2, -1.4, 2.6, -2.6, .6][i % 8]); k.vel = k.vmax * .7
		for i in 30: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true; await _tira("pronto%s" % ("" if lista.size() == 1 else "_%d" % v), 9); RenderingServer.render_loop_enabled = lista.size() == 1
	if a.has("olha"): print("FIM"); Jogo.sai(); return
	get_tree().paused = true; var cam: Camera3D = get_viewport().get_camera_3d(); var t := cam.global_transform; var fv := cam.fov; var fixa := Camera3D.new(); fixa.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(fixa); fixa.global_transform = t; fixa.fov = fv; fixa.far = cam.far; fixa.near = cam.near; fixa.make_current()
	if a.has("prova"):      # mancha esquisita na luz? a mesma vista com um efeito desligado por vez
		var w := get_viewport(); var am: Environment = c.pista.ambiente; w.debug_draw = Viewport.DEBUG_DRAW_SSAO; await _tira("so_ssao"); w.debug_draw = Viewport.DEBUG_DRAW_NORMAL_BUFFER; await _tira("so_normais"); w.debug_draw = Viewport.DEBUG_DRAW_DISABLED
		am.ssao_enabled = false; await _tira("sem_ssao"); am.ssao_enabled = true
		for par: Array in [["ReflectionProbe", "sem_sonda"], ["Decal", "sem_decalque"]]:
			var qs := c.find_children("*", par[0], true, false).filter(func(x: Node3D) -> bool: return x.visible); for x: Node3D in qs: x.visible = false
			await _tira(par[1]); for x: Node3D in qs: x.visible = true
		c.pista.sol.shadow_enabled = false; await _tira("sem_sombra"); print("FIM"); Jogo.sai(); return
	for k in c.karts: k.visible = false
	var povo: Node = c.pista.get_node_or_null("Povo"); if povo: povo.visible = false
	var v := get_viewport(); v.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; await _tira("cor"); v.debug_draw = Viewport.DEBUG_DRAW_LIGHTING; await _tira("barro"); v.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME; await _tira("malha"); v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	# as linhas do mapa: contorno das casas no chão e a beira da rua, no lugar certo
	for x: Node in c.get_children(): if x is Node3D: (x as Node3D).visible = false
	c.pista.visible = false; var cid := Cidade.eu(); var J: Dictionary = c.pista.J; var o := Vector2.ZERO; if a.has("origem"): var l := String(a.origem).split(","); o = cid.local(float(l[0]), float(l[1]))
	var im := ImmediateMesh.new(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; mt.no_depth_test = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; var mi := MeshInstance3D.new(); mi.mesh = im; add_child(mi)
	var aqui := Vector2(t.origin.x, t.origin.z) + o; var q0 := Vector2i((aqui / cid.tam).floor()); var base: float = c.pista.ponto(c.eu.s, 0.0).y - cid.altura(c.eu.global_position.x + o.x, c.eu.global_position.z + o.y); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mt)
	var fita := func(p: Vector3, q: Vector3, w: float, cor: Color):      # uma linha com largura, sempre virada para cima
		var d := q - p; d.y = 0.0; if d.length() < .01: return
		var n := Vector3(-d.z, 0, d.x).normalized() * w * .5
		for x in [p - n, q - n, q + n, p - n, q + n, p + n]: im.surface_set_color(cor); im.surface_add_vertex(x)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for pr: Array in cid.predios(q0 + Vector2i(dx, dz)):
				var p: PackedVector2Array = pr[0]; if p[0].distance_to(aqui) > 420.0: continue
				for i in p.size(): var u := p[i - 1]; var w := p[i]; fita.call(Vector3(u.x - o.x, cid.altura(u.x, u.y) + base, u.y - o.y), Vector3(w.x - o.x, cid.altura(w.x, w.y) + base, w.y - o.y), clampf(u.distance_to(aqui) * .004, .16, .9), Color("#ffd21a"))
	var n: int = J.x.size()
	for i in n - 1:
		var s: float = i * float(J.passo); var p: Vector3 = c.pista.ponto(s, 0.0); if Vector2(p.x + o.x, p.z + o.y).distance_to(aqui) > 420.0: continue
		for l: float in [-1.0, 1.0]: fita.call(c.pista.ponto(s, l * c.pista.meia(s)), c.pista.ponto(s + float(J.passo), l * c.pista.meia(s + float(J.passo))), .28, Color.WHITE)
		if i % 4 < 2: fita.call(p, c.pista.ponto(s + float(J.passo), 0.0), .3, Color("#ff8a1f"))
	im.surface_end(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#0f1f57"); fixa.environment = e; await _tira("mapa", 6)
	print("FIM"); Jogo.sai()
