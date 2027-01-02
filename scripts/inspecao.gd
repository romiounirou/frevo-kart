extends Node3D
## Modo secreto de inspeção: câmera livre pelas pistas e exame dos pilotos, com o tempo parado, lento ou quadro a quadro.
const GESTOS := [["Parado", ""], ["Comemorar", "festa"], ["Tristeza", "triste"], ["Virar à esquerda", "esq"], ["Virar à direita", "dir"], ["Tacada", "golpe"], ["Dirigir pela pista", "dirige"]]
const RITMO := [["Normal", 1.0], ["Lento", .25], ["Bem lento", .08], ["Congelar", 0.0]]
static var antes := {}      # escolhas de quem jogava, devolvidas na saída
var pista: Pista; var cam: Camera3D; var tela: Control; var rects: Array = []
var kart: Node3D; var gesto: Gesto; var rodas: Array = []; var _rg := 0.0; var _vol := 0.0
var quem := ""; var rua := ""; var hora := ""; var s := 0.0; var pecas := {}; var original := true
var pos := Vector3.ZERO; var yaw := 0.0; var pit := -.12; var raio := 4.6; var alvo_y := .9; var fov := 55.0; var gira := true
var verbo := 0; var ritmo := 0; var linhas := false; var fundo := false; var dados := true; var limpa := false; var lugar := 0; var lugares := []
var dedos := {}; var manche := Vector2.ZERO; var sobe := 0; var _ut := 0; var _t := 0.0; var _passo_t := 0.0

static func entra() -> void:
	if Jogo.modo == "livre": Jogo.modo = "passeio"
	if antes.is_empty(): antes = {"pista": Jogo.pista, "hora": Jogo.hora}
	Jogo.pista = Jogo.corrivel()
	Jogo._troca("res://cenas/inspecao.tscn", "Modo secreto", Jogo.info(Jogo.pista)[0])
func _ready() -> void:
	quem = Jogo.piloto; rua = Jogo.pista; hora = Jogo.hora
	pista = (load("res://cenas/pista_%s.tscn" % rua) as PackedScene).instantiate(); add_child(pista); hora = pista.hora
	lugares = [["Largada", float(pista.J.largada)]]; var ms: Array = pista.J.marcos.duplicate(); ms.sort_custom(func(a, b): return a.s < b.s)
	for m in ms: lugares.append([m.nome, float(m.s)])
	cam = Camera3D.new(); cam.far = 5000.0; cam.near = .05; add_child(cam); cam.make_current(); s = lugares[0][1]; _poe_kart(); casa()
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); tela = Control.new(); tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tela.mouse_filter = Control.MOUSE_FILTER_IGNORE; tela.draw.connect(_desenha); cl.add_child(tela)
	Som.musica(rua); _ut = Time.get_ticks_usec()
func _exit_tree() -> void: Engine.time_scale = 1.0
func muda_qualidade() -> void: pista.muda_qualidade()
func _poe_kart() -> void:
	if kart: kart.queue_free()
	kart = (load("res://modelos/kart_%s.glb" % quem) as PackedScene).instantiate(); Visual.veste(kart); add_child(kart); gesto = Gesto.new(kart, quem); rodas = ["roda_fe", "roda_fd", "roda_te", "roda_td"].map(func(r: String): return kart.find_child(r, true, false)); Garagem.monta(kart, quem, Garagem.BASE if original else pecas); _anda(0.0)
func casa() -> void:
	fov = 55.0; pit = -.12; raio = 4.6; alvo_y = .9; gira = true; var f := pista.direcao(s); yaw = atan2(f.x, f.z) - .55
	if tela: _camera(0.0)
func vai(i: int) -> void:      # leva o kart e a câmera para um lugar famoso da pista
	lugar = posmod(i, lugares.size()); s = pista.enrola(lugares[lugar][1]); _anda(0.0); var g := gira; casa(); gira = g
	if not g: var b := pista.base_em(s); pos = b.origin + b.basis.z * 7.0 + Vector3.UP * 2.6; var f := pista.direcao(s); yaw = atan2(-f.x, -f.z)
func sai() -> void:
	Engine.time_scale = 1.0; Jogo.pista = antes.get("pista", Jogo.pista); Jogo.hora = antes.get("hora", ""); antes = {}; Jogo.salva(); Jogo.ir_menu()
func volta() -> void:
	Som.toca("clique", .8, -6.0)
	if limpa: limpa = false
	else: sai()

# ------------------------------------------------------------------ tempo, piloto e câmera
func _anda(d: float) -> void:
	var v: String = GESTOS[verbo][1]; var vel := 11.0 if v == "dirige" else 0.0; var lat := 0.0; _t += d
	if vel > 0.0: s = pista.enrola(s + vel * d)
	if vel > 0.0 and not pista.fechado and s >= pista.L - 2.0: s = float(pista.J.largada)
	lat = pista.linha_em(s) if vel > 0.0 else 0.0; var b := pista.base_em(s, lat); kart.transform = b
	var alvo := .75 if v == "esq" else -.75 if v == "dir" else 0.0
	if vel > 0.0: alvo = clampf(-pista.direcao(s).signed_angle_to(pista.direcao(pista.enrola(s + 7.0)), Vector3.UP) * -1.6, -.9, .9)
	_vol = lerpf(_vol, alvo, 1.0 - exp(-7.0 * d)); _rg -= vel * d / .27
	for i in 4: if rodas[i]: rodas[i].rotation = Vector3(_rg, _vol * .42 if i < 2 else 0.0, 0)
	gesto.quer = v == "festa"; gesto.chora = v == "triste"
	if v == "golpe" and gesto.golpe < 0.0 and fmod(_t, 1.3) < d + .02: gesto.golpe = 0.0
	gesto.anima(d, _vol, Vector3(0, 0, _vol * .10), Vector3(0, _vol * .35, 0))
func _process(d: float) -> void:
	var a := Time.get_ticks_usec(); var real := minf((a - _ut) / 1e6, .1); _ut = a      # a câmera anda no relógio de verdade, mesmo com o jogo parado
	if ritmo < 3: _anda(d)
	_camera(real); tela.queue_redraw()
func _camera(d: float) -> void:
	var mv := manche; var su := float(sobe); var rap := 3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	for q in [[KEY_A, -1, 0], [KEY_D, 1, 0], [KEY_W, 0, -1], [KEY_S, 0, 1]]: if Input.is_physical_key_pressed(q[0]): mv += Vector2(q[1], q[2])
	su += float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)); mv = mv.limit_length(1.0)
	if gira:
		yaw -= mv.x * 1.6 * d; raio = clampf(raio + mv.y * 4.0 * d * rap, .5, 60.0); alvo_y = clampf(alvo_y + su * 1.2 * d, .05, 4.0); pos = kart.position + Vector3.UP * alvo_y + Basis.from_euler(Vector3(pit, yaw, 0)) * Vector3(0, 0, raio); pos.y = maxf(pos.y, kart.position.y + .06)
	else:
		pos += Basis.from_euler(Vector3(pit, yaw, 0)) * Vector3(mv.x, 0, mv.y) * 16.0 * rap * d + Vector3.UP * su * 10.0 * rap * d; pos.y = clampf(pos.y, .1, 400.0)
	cam.position = pos; cam.rotation = Vector3(pit, yaw, 0); cam.fov = fov
func _olha(p: Vector2) -> void: yaw = wrapf(yaw - p.x * .0045, -PI, PI); pit = clampf(pit - p.y * .0045, -1.5, 1.5)
func _zoom(k: float) -> void:
	if gira: raio = clampf(raio * k, .5, 60.0)
	else: fov = clampf(fov * k, 12.0, 90.0)

# ------------------------------------------------------------------ comandos
func _input(e: InputEvent) -> void:
	if tela == null: return
	if e is InputEventKey:
		if e.pressed: _tecla(e)
		return
	if e.is_action("ui_cancel") and not e is InputEventMouse:
		if e.is_pressed(): volta()
		return
	var i := -1; var solto := false; var p := Vector2.ZERO
	if e is InputEventScreenTouch: i = e.index; solto = not e.pressed; p = e.position
	elif e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed: _zoom(.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)
		elif e.device != InputEvent.DEVICE_ID_EMULATION: i = 100; solto = not e.pressed; p = e.position
	elif e is InputEventScreenDrag: _arrasta(e.index, e.position); return
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: _arrasta(100, e.position); return
	if i < 0: return
	if solto:
		if dedos.has(i):
			if dedos[i].q == "anda": manche = Vector2.ZERO
			if dedos[i].q == "sobe": sobe = 0
			dedos.erase(i)
		return
	if limpa: limpa = false; return
	for r in rects:
		if (r[0] as Rect2).has_point(p): dedos[i] = {q = "sobe" if r[1] in ["sobe", "desce"] else "botao", p = p}; _aperta(r[1], r[2]); return
	dedos[i] = {q = "anda" if i != 100 and p.distance_to(_centro()) < 120.0 else "olha", p = p}; _arrasta(i, p)
func _centro() -> Vector2: return Vector2(142.0, tela.size.y - 128.0)
func _arrasta(i: int, p: Vector2) -> void:
	if not dedos.has(i): return
	var q: Dictionary = dedos[i]
	if q.q == "anda": manche = ((p - _centro()) / 80.0).limit_length(1.0)
	elif q.q == "olha":
		var o := -1
		for k in dedos: if k != i and dedos[k].q == "olha": o = k
		if o >= 0:      # dois dedos: aproxima
			var a: float = (q.p as Vector2).distance_to(dedos[o].p); var z := p.distance_to(dedos[o].p)
			if a > 20.0 and z > 20.0: _zoom(a / z)
		else: _olha(p - q.p)
	q.p = p
func _tecla(e: InputEventKey) -> void:
	var k := e.physical_keycode; if e.echo and k != KEY_PERIOD: return
	match k:
		KEY_ESCAPE: volta()
		KEY_SPACE: _aperta("ritmo", 0 if ritmo == 3 else 3)
		KEY_PERIOD: _aperta("quadro", 0)
		KEY_G: _aperta("gira", 0)
		KEY_C: _aperta("linhas", 0)
		KEY_H: limpa = not limpa
		KEY_R: _aperta("casa", 0)
		KEY_LEFT: _aperta("verbo", -1)
		KEY_RIGHT: _aperta("verbo", 1)
		KEY_UP: _aperta("lugar", 1)
		KEY_DOWN: _aperta("lugar", -1)
		KEY_PAGEUP: _aperta("quem", -1)
		KEY_PAGEDOWN: _aperta("quem", 1)
func _gestos() -> Array: return range(GESTOS.size()).filter(func(i: int): return GESTOS[i][1] != "golpe" or quem == "sahur")
func _aperta(q: String, v: int) -> void:
	if q in ["sobe", "desce"]: sobe = 1 if q == "sobe" else -1; return
	Som.toca("clique", 1.2, -10.0)
	match q:
		"sai": volta()
		"quem": var o: Array = Jogo.PILOTOS.keys(); quem = o[posmod(o.find(quem) + v, o.size())]; verbo = 0 if GESTOS[verbo][1] == "golpe" else verbo; _poe_kart()
		"pista": rua = Jogo.PISTAS[posmod(Jogo.PISTAS.find(rua) + v, Jogo.PISTAS.size())]
		"hora": var h: Array = Pista.HORAS.keys(); hora = h[posmod(h.find(hora) + 1, h.size())]
		"carrega": Engine.time_scale = 1.0; Jogo.pista = rua; Jogo.hora = hora; entra()
		"lugar": vai(lugar + v)
		"verbo": var l := _gestos(); verbo = l[posmod(l.find(verbo) + v, l.size())]; _t = 0.0
		"ritmo": ritmo = v; Engine.time_scale = maxf(float(RITMO[ritmo][1]), .0)
		"quadro": ritmo = 3; Engine.time_scale = 0.0; _anda(1.0 / 60.0)
		"gira": gira = not gira
		"casa": casa()
		"pecas":
			original = false; pecas = Garagem.BASE.duplicate()
			for t: String in Garagem.TIPOS: pecas[t] = Garagem.lista(t).pick_random()
			_poe_kart()
		"linhas": linhas = not linhas
		"dados": dados = not dados
		"fundo":
			fundo = not fundo
			for c in pista.get_children(): if c is VisualInstance3D and not c is Light3D or c.get_class() == "Node3D": c.visible = not fundo
		"limpa": limpa = true
		"nivel": Jogo.cfg.qualidade = (int(Jogo.cfg.qualidade) + 1) % 4; Jogo.troca_qualidade()
		"tudo": Jogo.cfg.tudo = not Jogo.cfg.tudo; Jogo.salva()

# ------------------------------------------------------------------ desenho
func _b(r: Rect2, txt: String, q: String, v := 0, on := false, fs := 19) -> void: rects.append([r.grow(3), q, v]); Senha.botao(tela, r, txt, on, fs)
func _seta(p: Vector2, w: float, txt: String, q: String) -> void:
	Des.placa(tela, Rect2(p.x + 50, p.y + 2, w - 100, 44), Color(Des.TINTA, .85), Color(Des.TINTA, .85), .1); var fs := 24
	while fs > 13 and Des.larg(Des.t(), txt, fs) > w - 122: fs -= 1
	Des.texto(tela, Des.t(), Vector2(p.x + w * .5, p.y + 24 + fs * .36), txt, fs, Color.WHITE, {al = 1, ow = 5}); _b(Rect2(p.x, p.y + 2, 44, 44), "‹", q, -1, false, 30); _b(Rect2(p.x + w - 44, p.y + 2, 44, 44), "›", q, 1, false, 30)
func _desenha() -> void:
	rects = []; var S := tela.size; var m := 24.0
	if linhas: _d_linhas()
	if limpa: return
	_seta(Vector2(m, 14), 350, Jogo.PILOTOS[quem][0], "quem"); _seta(Vector2(m + 372, 14), 440, Jogo.info(rua)[0], "pista")
	if rua != pista.id or hora != pista.hora: _b(Rect2(m + 830, 16, 150, 44), "Carregar", "carrega", 0, true, 24)
	_b(Rect2(S.x - m - 110, 16, 110, 44), "Sair", "sai", 0, false, 24)
	var l := [["Voar livre" if gira else "Girar em volta", "gira", false], ["Voltar ao início", "casa", false], ["Hora: " + str(Pista.HORAS[hora].nome), "hora", false], ["Sortear peças", "pecas", not original], ["Traçado", "linhas", linhas], ["Dados", "dados", dados], ["Sem cenário", "fundo", fundo], ["Gráficos: " + str(Jogo.QUALIDADES[int(Jogo.cfg.qualidade)]), "nivel", false], ["Tudo liberado" if Jogo.cfg.tudo else "Liberar tudo", "tudo", Jogo.cfg.tudo], ["Esconder tela", "limpa", false]]
	for i in l.size(): _b(Rect2(S.x - m - 210, 80 + i * 45, 210, 35), l[i][0], l[i][1], 0, l[i][2])
	var cx := S.x * .5; _seta(Vector2(cx - 300, S.y - 114), 296, GESTOS[verbo][0], "verbo"); _seta(Vector2(cx + 4, S.y - 114), 296, lugares[lugar][0], "lugar")
	for i in 4: _b(Rect2(cx - 300 + i * 122, S.y - 56, 112, 38), RITMO[i][0], "ritmo", i, ritmo == i)
	_b(Rect2(cx + 188, S.y - 56, 112, 38), "+1 quadro", "quadro")
	var c := _centro(); Des.disco(tela, c, 92, Color(Des.TINTA, .45)); Des.anel(tela, c, 92, 3.0, Color(1, 1, 1, .5)); Des.disco(tela, c + manche * 58.0, 34, Color(1, 1, 1, .55)); _b(Rect2(c.x + 108, c.y - 76, 60, 58), "+", "sobe", 0, sobe > 0, 30); _b(Rect2(c.x + 108, c.y + 8, 60, 58), "–", "desce", 0, sobe < 0, 30)
	if dados: _d_dados(m)
	if not Jogo.movel():
		for i in 2: Des.texto(tela, Des.g(), Vector2(cx, S.y - 146 + i * 21), ["WASD voa  ·  Q e E descem e sobem  ·  Shift acelera  ·  arraste para olhar", "roda aproxima  ·  espaço congela  ·  ponto anda 1 quadro  ·  setas trocam"][i], 17, Color.WHITE, {al = 1, ow = 5})
func _d_dados(m: float) -> void:
	var l := ["%s · %s" % [Jogo.PILOTOS[quem][0], Jogo.info(pista.id)[0]], pista.rua(s), "ponto %d m de %d m   rua com %.1f m" % [int(s), int(pista.L), pista.meia(s) * 2.0], "ar %.1f °C   asfalto %.1f °C" % [pista.ar, pista.asf], "câmera  %.1f  %.1f  %.1f   lente %d°" % [pos.x, pos.y, pos.z, int(fov)], "%d quadros/s   %d desenhos   %d mil triângulos" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]]
	var w := 0.0; for x in l: w = maxf(w, Des.larg(Des.g(), x, 18))
	Des.placa(tela, Rect2(m, 80, w + 28, 14 + l.size() * 25), Color(Des.TINTA, .72), Color(Des.TINTA, .72), 0.0)
	for i in l.size(): Des.texto(tela, Des.g(), Vector2(m + 14, 104 + i * 25), l[i], 18, Des.OURO if i == 0 else Color.WHITE, {ow = 4})
## limites da rua em branco, linha dos rivais em amarelo e o contorno do kart em verde
func _d_linhas() -> void:
	for q in [[-1.0, Color(1, 1, 1, .8)], [1.0, Color(1, 1, 1, .8)], [0.0, Des.OURO]]:
		var u = null
		for i in 60:
			var z := pista.enrola(s - 20.0 + i * 3.0); var p := pista.ponto(z, pista.linha_em(z) if q[0] == 0.0 else pista.limite(z, q[0]) * float(q[0])) + Vector3.UP * .08; var v = null if cam.is_position_behind(p) else cam.unproject_position(p)
			if u != null and v != null: tela.draw_line(u, v, q[1], 3.0, true)
			u = v
	var u2 = null
	for i in 33:
		var a := i * TAU / 32; var p := kart.position + Vector3(cos(a), .1, sin(a)); var v = null if cam.is_position_behind(p) else cam.unproject_position(p)
		if u2 != null and v != null: tela.draw_line(u2, v, Color("#3aff8a"), 3.0, true)
		u2 = v
