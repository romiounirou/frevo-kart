extends Node
## Fotos da cidade aberta: o jogo de verdade dirigindo sozinho, com fotos nos segundos pedidos. Entre uma foto e outra nada é desenhado, para andar depressa.
## testes/foto_cidade.tscn -- --saida=pasta "--de=rua da aurora;alto da se" [--ate="avenida caxanga"] --fotos=1,6,12 [--hora=tarde] [--mapa] [--pausa] [--toque] [--marca] [--limpo] [--alto=40]
## Vários lugares de uma vez: separados por ponto e vírgula. --alto põe a câmera tantos metros acima da rua, olhando para a frente. --nivel=7 começa na rua que passa a uns sete metros do chão: em cima do viaduto.
## --olha=x:y:z:ax:ay:az:fov põe a câmera num ponto e aponta para outro, os dois em metros a partir do kart (x para leste, z para o sul). Várias, separadas por "|"; com "facho:" na frente, conta a partir do facho de uma entrega. via:x:z:lado:altura:adiante:fov olha o viaduto mais perto daquele ponto do mapa; beira:graus:fov olha do kart para a calçada.
## --marcos=penha:27,castelo:59 abre a cidade ao lado de cada monumento e o fotografa do alto, pela frente, e do chão (o número é OLHA, em tools/lugares/: 0 norte, 90 leste).
var c: Node; var w: MundoCidade; var _mar := ""; var n := {}; var _q := 0; var _l := []; var _pasta := ""; var _tirando := false; var _nome := ""; var _k := 0
func _ready() -> void:
	var a := Jogo.args; _pasta = String(a.get("saida", ".")); RenderingServer.render_loop_enabled = false; set_process(false)
	var mr := String(a.get("marcos", "")).split(",", false)
	for de: String in mr if mr.size() else String(a.get("de", "")).split(";"):
		_mar = de if mr.size() else ""; _nome = de.get_slice(":", 0) if _mar != "" else Cidade.limpa(de).replace(" ", "_") if de != "" else "casa"; await _abre(de)
		_l = Array(String(a.get("fotos", "1,6")).split(",")).map(func(x): return float(x)); _q = 0; set_process(true)
		while _l.size() or _tirando: await get_tree().process_frame
		set_process(false); w = null; c.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	print("FIM"); Jogo.sai()
func _abre(de: String) -> void:
	var a := Jogo.args; var t := Time.get_ticks_msec()
	Jogo.modo = "livre"; Jogo.pista = "cidade"; Jogo.lugar = _marco().c if _mar != "" else CidadeAberta.lugar_de(de); if a.has("hora"): Jogo.hora = String(a.hora)
	var rec := {"lugar": Jogo.lugar}; if a.has("nivel"): rec.nivel = float(a.nivel)
	Jogo.aberta = CidadeAberta.comeca(rec); while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await get_tree().process_frame
	Jogo.aberta.espera(); if Jogo.aberta.erro != "": print("ERRO ", Jogo.aberta.erro); get_tree().quit(1); return
	c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); w = c.pista.mundo; c._tc = .05; if a.has("limpo"): c.hud.visible = false
	n = {"k": c.eu, "rota": PackedVector2Array(), "i": 0, "preso": 0.0, "espera": 99999.0, "desvio": 0.0, "pede": true, "total": 0.0}; w.vivo.gente.append(n); c.eu.auto = true
	while not w.vivo.rotas.pronto: await get_tree().process_frame
	var o: Vector3 = c.eu.global_position; var fim := Vector2.INF
	if a.has("ate"): fim = CidadeAberta.lugar_de(String(a.ate)) - w.O
	else: var p := w.ponto_de_rua(Vector2(o.x, o.z), 260.0, 700.0); fim = p[0] if p.size() else fim
	if fim != Vector2.INF: w.vivo.rotas.pede(o, Vector3(fim.x, 0, fim.y), func(r): n.rota = r; n.i = 0; print("caminho de ", int(Rotas.comp(r)), " m"))
	if a.has("marca") and fim != Vector2.INF: w.marca(Vector3(fim.x, 0, fim.y))      # o destino aparece no mapa, com a linha dourada
	print(_nome, " aberta em ", Time.get_ticks_msec() - t, " ms")
## via:x:z:lado:altura:adiante:fov, em metros do mapa: o viaduto mais perto desse ponto, visto de tantos metros para o lado (negativo, o outro lado), de tantos metros de altura e de tantos metros mais adiante.
func _do_lado(v: PackedStringArray) -> String:
	var p := Vector2(float(v[0]), float(v[1])) - w.O; var md := INF; var q := Vector2.ZERO; var nn := Vector2.ZERO; var dd := Vector2.ZERO; var y := 0.0
	for t in w.cid.trechos_em(Rect2(p + w.O - Vector2.ONE * 300.0, Vector2.ONE * 600.0)):
		if not w.cid.sobe(t): continue
		var r := w.ac.rua(t); for i in r.n: if r.ponte[i] > 1 and r.C[i].distance_squared_to(p) < md: md = r.C[i].distance_squared_to(p); q = r.C[i]; nn = r.NR[i]; dd = r.D[i]; y = r.y[i]
	var c2 := q + nn * float(v[2]) + dd * float(v[4]); var g := w.ac.alt(c2.x, c2.y); print("viaduto em ", q + w.O, ", a ", snappedf(y - w.ac.alt(q.x, q.y), .1), " m do chão")
	return ":".join([c2.x, g + float(v[3]), c2.y, q.x, y - 1.5, q.y, v[5] if v.size() > 5 else "55"].map(func(x): return str(x)))
func _marco() -> Dictionary: var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/marcos.json"))[_mar.get_slice(":", 0)]; return {"c": Vector2(m.x, m.z), "alto": float(m.alto), "raio": float(m.raio)}
func _process(_d: float) -> void:
	if w == null or _tirando: return
	_q += 1; var t := _q / 60.0; if _l.is_empty(): return
	if t >= _l[0] - .2 and not RenderingServer.render_loop_enabled: RenderingServer.render_loop_enabled = true
	if t < _l[0]: return
	_tirando = true; var s: float = _l.pop_front(); var cam: Camera3D = get_viewport().get_camera_3d(); var alta: Camera3D = null
	if Jogo.args.has("mapa") and _l.is_empty(): c.hud._abre_mapa(); for i in 40: await get_tree().process_frame
	if Jogo.args.has("pausa") and _l.is_empty(): process_mode = Node.PROCESS_MODE_ALWAYS; c.hud.pausa(); for i in 40: await get_tree().process_frame
	if Jogo.args.has("alto"):
		var h := float(Jogo.args.alto); alta = Camera3D.new(); add_child(alta); alta.fov = 62.0; alta.far = cam.far; alta.attributes = cam.attributes; var f := -cam.global_basis.z; f.y = 0.0; alta.look_at_from_position(cam.global_position - f.normalized() * h * .7 + Vector3.UP * h, cam.global_position + f.normalized() * h * .9); alta.make_current(); for i in 3: await get_tree().process_frame
	if _mar != "":
		var m := _marco(); var g := deg_to_rad(float(_mar.get_slice(":", 1)) + float(Jogo.args.get("vira", "26"))); var d: float = m.raio * float(Jogo.args.get("longe", "1.75")) + m.alto * .7; var p: Vector2 = m.c - w.O; var al := Vector3(p.x, c.eu.global_position.y + m.alto * .36, p.y)
		alta = Camera3D.new(); add_child(alta); alta.fov = 46.0; alta.far = cam.far; alta.attributes = cam.attributes; alta.look_at_from_position(al + Vector3(sin(g) * d, d * float(Jogo.args.get("sobe", ".36")), -cos(g) * d), al); alta.make_current(); for i in 3: await get_tree().process_frame
	var arq := "%s/%s_%03d.jpg" % [_pasta, _nome, int(s)]; var o: Vector3 = c.eu.global_position
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(arq, .92)
	print("foto ", arq.get_file(), "  rua ", w.rua, ", ", w.bairro, "  vel ", snappedf(c.eu.vel, .1), "  em ", Vector2i(o.x, o.z), "  quadras ", w.ob.vivas.size(), "/", w.ob._nos.size(), "  desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  triângulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  placa ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, " MB (texturas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, ", malhas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20, ")  memória ", OS.get_static_memory_usage() >> 20, " MB")
	if _mar != "":      # e o que se vê do chão, bem em frente, na altura de quem dirige
		var m := _marco(); var p: Vector2 = m.c - w.O; var g := deg_to_rad(float(_mar.get_slice(":", 1))); var cid := Cidade.eu(); var q: Vector2 = p + Vector2(sin(g), -cos(g)) * (float(m.raio) * 1.05 + float(Jogo.args.get("recua", "22")))
		var chao: float = o.y - cid.altura(o.x + w.O.x, o.z + w.O.y) + cid.altura(q.x + w.O.x, q.y + w.O.y); var olho := Vector3(q.x, chao + 2.1, q.y); alta.fov = 62.0; alta.look_at_from_position(olho, Vector3(p.x, chao + float(m.alto) * .3, p.y)); for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(arq.replace(".jpg", "_chao.jpg"), .92); print("do chão, a ", int(q.distance_to(p)), " m do meio; rua mais próxima: ", w.rua, ", a ", int(Vector2(o.x, o.z).distance_to(p)), " m")
	if alta: alta.queue_free(); cam.make_current()
	for k: String in String(Jogo.args.get("olha", "")).split("|", false):
		o = c.eu.global_position + Vector3(-sin(c.eu.mov), 0, -cos(c.eu.mov)) * c.eu.vel * 4.0 / 60.0      # onde o kart vai estar quando a foto sair
		if k.begins_with("mapa:"): var q := k.trim_prefix("mapa:").split(":"); var a := Vector2(float(q[0]), float(q[1])) - w.O; var b := Vector2(float(q[3]), float(q[4])) - w.O; k = ":".join([a.x, w.ac.alt(a.x, a.y) + float(q[2]), a.y, b.x, w.ac.alt(b.x, b.y) + float(q[5]), b.y, q[6]].map(func(x): return str(x))); o = Vector3.ZERO      # mapa:x:z:altura:x:z:altura:fov, de um ponto do mapa para outro
		if k.begins_with("facho:"): k = k.trim_prefix("facho:"); o = w.ent(0)      # a partir da coleta mais próxima
		if k.begins_with("beira:"): var q := k.trim_prefix("beira:").split(":"); var g: float = c.eu.mov - deg_to_rad(float(q[0])); var f := Vector3(-sin(g), 0, -cos(g)); o = c.eu.global_position; k = "0:2.3:0:%f:1.35:%f:%s" % [f.x * 9.0, f.z * 9.0, q[1] if q.size() > 1 else "62"]      # do kart para a beira da rua: graus à direita (negativo: à esquerda) e abertura
		if k.begins_with("via:"): k = _do_lado(k.trim_prefix("via:").split(":")); o = Vector3.ZERO
		var v := k.split(":"); var li := Camera3D.new(); add_child(li); li.fov = float(v[6]) if v.size() > 6 else 50.0; li.far = cam.far; li.attributes = cam.attributes; li.look_at_from_position(o + Vector3(float(v[0]), float(v[1]), float(v[2])), o + Vector3(float(v[3]), float(v[4]), float(v[5]))); li.make_current(); for r in cam.reflexos: r.fonte = li      # a água reflete o que esta câmera vê
		for i in 4: await RenderingServer.frame_post_draw
		_k += 1; get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d_cam%d.jpg" % [_pasta, _nome, int(s), _k], .92); print("câmera ", _k, " ", k); cam.make_current(); for r in cam.reflexos: r.fonte = cam
		li.queue_free()
	RenderingServer.render_loop_enabled = false; _tirando = false
