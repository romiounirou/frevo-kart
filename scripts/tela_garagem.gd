class_name TelaGaragem extends Control
## Garagem: quatro linhas (carroceria, rodas, enfeite e pintura), atributos e o kart girando na vitrine do menu, por trás.
signal pronto(conf: Dictionary)
signal voltar
signal mostra(conf: Dictionary)
var jogador := 0; var piloto := "passista"; var conf := {}; var sel := 0
var _t := 0.0; var _tm := 0.0; var _b: Array[float] = [0.0, 0.0, 0.0, 0.0]; var _alvo := []; var _l := {}; var _trem := 0.0; var _seta := [0.0, 0.0, 0.0, 0.0]
var _cam_: Control; var _viv: Control; var _ass := []
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; conf = Garagem.limpa(conf); _cam_ = Control.new(); _viv = Control.new()
	for t: String in Garagem.TIPOS:
		_l[t] = Garagem.lista(t)
		if not Carreira.tem(conf[t]): conf[t] = Garagem.BASE[t]
	for q in [[_cam_, _des_base], [_viv, _des_vivo]]: var c: Control = q[0]; c.mouse_filter = MOUSE_FILTER_IGNORE; c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.draw.connect(q[1]); add_child(c)
	_alvo = Garagem.atributos(piloto, conf)
	for i in 4: _b[i] = _alvo[i]
	grab_focus.call_deferred(); mostra.emit(conf)
func _anda(d: int) -> void:
	var t: String = Garagem.TIPOS[sel]; var l: Array = _l[t]; conf[t] = l[posmod(l.find(conf[t]) + d, l.size())]; _tm = 0.0; _seta[sel] = float(d); _alvo = Garagem.atributos(piloto, conf); Som.toca("clique", 1.25, -10.0); mostra.emit(conf)
func _linha_sel(i: int) -> void: sel = posmod(i, 4); _tm = 0.0; Som.toca("clique", 1.4, -14.0)
func _confirma() -> void:
	for i in 4:
		if not Carreira.tem(conf[Garagem.TIPOS[i]]): sel = i; _trem = 1.0; _tm = 0.0; Som.toca("clique", .5, -4.0); Som.narra("trancado", 1); return
	Som.toca("clique", .8, -4.0); pronto.emit(conf)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_up", true): _linha_sel(sel - 1); accept_event()
	elif e.is_action_pressed("ui_down", true): _linha_sel(sel + 1); accept_event()
	elif e.is_action_pressed("ui_left", true): _anda(-1); accept_event()
	elif e.is_action_pressed("ui_right", true): _anda(1); accept_event()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _dentro(_r_voltar(), e.position): Som.toca("clique", .8, -6.0); voltar.emit(); return
		if _dentro(_r_ok(), e.position): _confirma(); return
		for i in 4: if _dentro(_linha(i), e.position): sel = i; _anda(-1 if e.position.x < _linha(i).get_center().x else 1); return
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_ok() -> Rect2: return Rect2(size.x - 312, 600, 268, 74)
func _linha(i: int) -> Rect2: return Rect2(74 + (3 - i) * 23.0, 92 + i * 88, 500, 78)
func _process(d: float) -> void:
	_t += d; _tm += d; _trem = maxf(0.0, _trem - d * 2.2); var mexe := _trem > 0.0
	for i in 4:
		var a := _b[i]; _b[i] = lerpf(a, _alvo[i], 1.0 - exp(-10.0 * d)); mexe = mexe or absf(a - _b[i]) > .001; mexe = mexe or absf(_seta[i]) > .01; _seta[i] = move_toward(_seta[i], 0.0, d * 5.0)
	var h := -1
	for i in 4: if _dentro(_linha(i), get_local_mouse_position()): h = i
	var a2 := [sel, h, size, conf.values()]
	if mexe or _tm < .5 or a2 != _ass: _ass = a2; _cam_.queue_redraw()
	_viv.queue_redraw()
static var _tex := {}      # guarda a miniatura: sem dono, a textura some antes de ir para a tela
static func icone(c: CanvasItem, id: String, r: Rect2, m := Color.WHITE) -> void:
	if id.begins_with("cor_") and Garagem.CORES.has(id):
		var q: Array = Garagem.CORES[id]
		for k in 3: Des.placa(c, Rect2(r.position + Vector2(r.size.x * k / 3.0, 0), Vector2(r.size.x / 3.0 + .5, r.size.y)), Color(q[k]) * m, Color(q[k]).darkened(.25) * m)
	else:
		if not _tex.has(id): _tex[id] = load("res://texturas/pecas/%s.png" % id)
		c.draw_texture_rect(_tex[id], Rect2(r.get_center() - Vector2(r.size.y, r.size.y) * .5, Vector2(r.size.y, r.size.y)), false, m)
static func cadeado(c: CanvasItem, p: Vector2, e := 1.0) -> void:
	c.draw_arc(p + Vector2(0, -6) * e, 9.5 * e, PI, TAU, 16, Des.TINTA, 9.0 * e, true); c.draw_arc(p + Vector2(0, -6) * e, 9.5 * e, PI, TAU, 16, Color.WHITE, 4.5 * e, true); c.draw_rect(Rect2(p + Vector2(-16, -7) * e, Vector2(32, 27) * e), Des.TINTA); c.draw_rect(Rect2(p + Vector2(-13, -4) * e, Vector2(26, 21) * e), Des.OURO); c.draw_circle(p + Vector2(0, 5) * e, 3.6 * e, Des.TINTA); c.draw_line(p + Vector2(0, 5) * e, p + Vector2(0, 12) * e, Des.TINTA, 3.0 * e)
static func moeda(c: CanvasItem, p: Vector2, r := 15.0) -> void:
	c.draw_circle(p, r + 3, Des.TINTA); c.draw_circle(p, r, Des.OURO); c.draw_circle(p, r * .70, Color("#f2a900")); Des.texto(c, Des.t(), p + Vector2(0, r * .46), "F", int(r * 1.2), Color.WHITE, {al = 1})
static func cofre(c: CanvasItem, dir: Vector2) -> void:      # moedas juntadas e quanto falta para a próxima peça
	var m := Carreira.moedas(); var n := int(m / float(Carreira.PRECO)); var fim := n >= Carreira.FILA.size(); var r := Rect2(dir.x - 260, dir.y, 250, 42); Des.quadro(c, r, Color("#33429c"), Des.NOITE, Color(1, 1, 1, .5), 1.5); moeda(c, r.position + Vector2(24, 21)); Des.texto(c, Des.t(), r.position + Vector2(50, 30), str(m), 26, Color.WHITE, {ow = 8})
	if fim: Des.texto(c, Des.g(), r.position + Vector2(236, 28), "Garagem completa", 17, Des.OURO, {al = 2, ow = 6}); return
	Des.placa(c, Rect2(r.position + Vector2(122, 23), Vector2(112, 9)), Des.TINTA); Des.placa(c, Rect2(r.position + Vector2(122, 23), Vector2(112.0 * (m % Carreira.PRECO) / Carreira.PRECO, 9)), Des.OURO, Des.BRASA); Des.texto(c, Des.g(), r.position + Vector2(234, 18), "Próximo prêmio", 15, Color.WHITE, {al = 2, ow = 5})
func _des_base() -> void:
	if size.x < 100: return
	var c := _cam_; var z := size; var T := Des.TINTA; var li := Color(T, 0); var jc: Color = [Des.VERM, Des.AZUL][jogador]
	Des.quad(c, [Vector2(0, z.y * .62), Vector2(z.x, z.y * .62), z, Vector2(0, z.y)], [li, li, Color(T, .85), Color(T, .85)])
	var rv := _r_voltar(); Des.quadro(c, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, 0), 0.0); Des.texto(c, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12}); Des.texto(c, Des.t(), Vector2(204, 54), "Monte o kart", 38, Color.WHITE, {ow = 13, inc = .14})
	if Jogo.dois: Des.quadro(c, Rect2(z.x - 236, 22, 190, 42), jc.lightened(.15), jc.darkened(.2)); Des.texto(c, Des.t(), Vector2(z.x - 141, 53), "Jogador %d" % (jogador + 1), 28, Color.WHITE, {al = 1, ow = 9})
	else: cofre(c, Vector2(z.x - 40, 20))
	for i in 4:
		var t: String = Garagem.TIPOS[i]; var id: String = conf[t]; var on := i == sel; var tem := Carreira.tem(id); var r := _linha(i); if on: r.position.x += sin(_trem * 40.0) * 9.0 * _trem
		var hv := not on and _dentro(r, get_local_mouse_position()); var l: Array = _l[t]
		Des.quadro(c, r.grow(2.0 if on else 0.0), (Des.VERM.lightened(.08) if tem else Color("#6b6f86")) if on else Color("#2b4fae") if tem else Color("#3b4470"), (Des.BRASA if tem else Color("#3a3d50")) if on else Color("#16296b"), Des.OURO if on else Color(1, 1, 1, .9 if hv else .55), 3.5 if on else 2.0)
		if on: Des.reticula(c, Rect2(r.position + Vector2(0, 40), Vector2(r.size.x, 38)), Color(Des.OURO, .18))
		var pi := Rect2(r.position.x + 66, r.position.y + 7, 86, 64); Des.placa(c, pi, Color(T, .55)); icone(c, id, pi.grow(-5 if t == "cor" else 3), Color.WHITE if tem else Color(.25, .27, .4)); if not tem: cadeado(c, pi.get_center() + Vector2(0, -3), .9)
		Des.texto(c, Des.g(), Vector2(r.position.x + 174, r.position.y + 25), Garagem.TIPO_TX[t], 19, Des.OURO, {ow = 6}); Des.texto(c, Des.g(), Vector2(r.end.x - 56, r.position.y + 25), "%d/%d" % [l.find(id) + 1, l.size()], 17, Color(1, 1, 1, .8), {al = 2, ow = 6})
		var n: String = Garagem.PECAS[id][0]; var tam := 33
		while Des.larg(Des.t(), n, tam) > 262.0: tam -= 1
		Des.texto(c, Des.t(), Vector2(r.position.x + 170, r.position.y + 59), n, tam, Color.WHITE if tem else Color(.82, .84, .95), {ow = 10, inc = .12})
		for k in 2: var s: float = _seta[i]; var a := 1.0 + (.45 * absf(s) if signf(s) == [-1.0, 1.0][k] else 0.0); Des.texto(c, Des.t(), Vector2([r.position.x + 38, r.end.x - 32][k], r.position.y + 53), ["‹", "›"][k], 46, Des.OURO if on else Color(1, 1, 1, .75), {al = 1, ow = 11, e = a})
	var at: String = conf[Garagem.TIPOS[sel]]; var ok := Carreira.tem(at); Des.texto(c, Des.g(), Vector2(56, 472), Garagem.PECAS[at][1], 23, Color.WHITE, {ow = 8})
	if not ok: Des.texto(c, Des.g(), Vector2(56, 500), Carreira.falta(at), 21, Des.OURO, {ow = 8})
	var base := Garagem.atributos(piloto, Garagem.BASE); var y := 520.0
	for i in 4:
		var yy := y + i * 34; Des.texto(c, Des.g(), Vector2(56, yy + 19), ["Velocidade", "Aceleração", "Manobra", "Peso"][i], 21, Color.WHITE, {ow = 7})
		for k in 6: var r2 := Rect2(182 + k * 50, yy + 3, 42, 18); Des.placa(c, r2.grow(3), T, T, .5); Des.placa(c, r2, Color("#2b3a86"), Color("#2b3a86"), .5); var f := clampf(_b[i] - k, 0, 1); Des.placa(c, Rect2(r2.position, Vector2(r2.size.x * f, r2.size.y)), Des.OURO, Des.BRASA, .5)
		var dif: float = _alvo[i] - base[i]
		if absf(dif) > .01: Des.texto(c, Des.t(), Vector2(494, yy + 21), ("+" if dif > 0 else "−") + str(absf(dif)).replace(".", ",").trim_suffix(",0"), 23, Color("#7df0a0") if dif > 0 else Color("#ff9a8a"), {ow = 8})
	Des.texto(c, Des.g(), Vector2(z.x * .5, 702), "Toque nas setas para trocar." if DisplayServer.is_touchscreen_available() and not Jogo.controle else "Cima e baixo escolhem, esquerda e direita trocam, Enter confirma.", 20, Color(1, 1, 1, .88), {al = 1, ow = 7})
func _des_vivo() -> void:
	if size.x < 100: return
	var p := .5 + .5 * sin(_t * 4.6); var rc := _r_ok().grow(p * 3.0); var ok := Garagem.TIPOS.all(func(t: String): return Carreira.tem(conf[t])); Des.quadro(_viv, rc, Des.VERM.lightened(.08) if ok else Color("#6b6f86"), Des.BRASA if ok else Color("#3a3d50"), Color.WHITE.lerp(Des.OURO, p) if ok else Color(1, 1, 1, .6), 4.0); Des.reticula(_viv, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30 if ok else .1)); Des.texto(_viv, Des.t(), rc.get_center() + Vector2(0, 17), "Pronto!" if ok else "Trancado", 48 if ok else 42, Color.WHITE, {al = 1, ow = 14, inc = .14})
