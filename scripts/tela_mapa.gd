class_name TelaMapa extends Control
## Base das telas em que se escolhe um ponto no mapa da cidade inteira: a pausa do mundo aberto (MapaAberto) e a escolha de onde sair (TelaSaida).
## Mouse, dedo, teclado e controle andam, aproximam e tocam; à direita fica o painel com o que se escolheu e os botões de cada tela.
signal fechou
var mp: MapaCidade; var ov: Control; var sel := ""; var ponto := Vector2.INF; var nome := ""; var onde := ""
var _t := 0.0; var _qf := -1; var _mira_t := 0.0; var _bot := 0; var fora := {}      # as pistas de serviço que um monumento cobre (Acervo.tapadas): por elas não se passa
const PAINEL := 372.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); process_mode = PROCESS_MODE_ALWAYS; focus_mode = FOCUS_ALL; mouse_filter = MOUSE_FILTER_STOP; _qf = Engine.get_process_frames()
	mp = MapaCidade.new(); mp.set_anchors_and_offsets_preset(PRESET_FULL_RECT); mp.livre = Rect2(0, 0, 1.0 - PAINEL / 1280.0, 1); add_child(mp); mp.tocou.connect(_toca)
	ov = Control.new(); ov.mouse_filter = MOUSE_FILTER_IGNORE; ov.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(ov); ov.draw.connect(_des); grab_focus.call_deferred()
## Cada tela diz os seus: [texto, vale agora, o que faz], de baixo para cima. O primeiro é o de voltar.
func botoes() -> Array: return [["Voltar", true, func(): fechou.emit()]]
func por_cima() -> void: pass
func topo(_x: float, y: float, _w: float) -> float: return y
func dica() -> String: return ""
func centra(p: Vector2, e := .30) -> void: mp.escala = e; mp._alvo = []; mp.centro = p + Vector2(PAINEL * .5 / e, 0); mp._redes()
func _process(d: float) -> void:
	_t += d; _mira_t = maxf(0.0, _mira_t - d); ov.queue_redraw(); if _qf == Engine.get_process_frames() or not is_visible_in_tree(): return
	if Input.is_action_just_pressed("pausa") or Input.is_action_just_pressed("ui_cancel"): accept_event(); fechou.emit(); return
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"); if v.length() > .15: mp.anda(-v * d * 620.0); _mira_t = 4.0
	var z := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD): z = 1.0
	elif Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT): z = -1.0
	if absf(z) > .2: mp.aproxima(exp(z * d * 1.8), _mira()); _mira_t = 4.0
func _mira() -> Vector2: return Vector2((size.x - PAINEL) * .5, size.y * .5)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		accept_event()
		if _mira_t > 0.0: _toca(mp.no_mapa(_mira())); _mira_t = 0.0; _bot = 1
		else: _aperta(_bot)
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] or e.is_action_pressed("ui_focus_next"): accept_event(); _bot = posmod(_bot + (-1 if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1), botoes().size()); _mira_t = 0.0; Som.toca("clique", 1.1, -10.0)
func _input(e: InputEvent) -> void:      # o painel fica por cima do mapa, que é quem recebe o toque
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not is_visible_in_tree(): return
	var q: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; if q.x < size.x - PAINEL: return
	get_viewport().set_input_as_handled(); if not e.pressed: mp._arr = false; return      # quem arrastou o mapa até aqui e soltou o botão já largou o mapa
	for i in botoes().size(): if _bx(i).has_point(q): _bot = i; _aperta(i); return
	no_painel(q)
func no_painel(_q: Vector2) -> void: pass
func _aperta(i: int) -> void:
	var l := botoes(); if i < 0 or i >= l.size(): return
	if l[i][1]: l[i][2].call()
	else: Som.toca("clique", .6, -4.0)
## Um toque: numa estrela, o monumento; em outro lugar, a rua mais próxima.
func _toca(p: Vector2) -> void:
	var k := mp.c; if k == null: return
	sel = mp.estrela(p); Som.toca("clique", 1.1, -10.0)
	if sel != "": var q: Dictionary = k.marcos[sel]; ponto = Vector2(q.x, q.z); nome = q.nome; var l := k.de_kart(ponto, 420.0, fora); onde = k.onde(l[0]) if l.size() else ""
	else:
		var l := k.de_kart(p, 260.0, fora)
		if l.is_empty(): ponto = Vector2.INF; nome = ""; onde = ""
		else: ponto = l[2]; nome = k.rua(l[0]) if k.nome_de[l[0]] else "Rua sem nome"; onde = k.onde(l[0])
	_bot = 1; mp.largada = ponto; mp._redes()
func _bx(i: int) -> Rect2: return Rect2(size.x - PAINEL + 36, size.y - 78 - i * 64, PAINEL - 72, 52)
func _ponto(o: Vector2, r: float, cor: Color) -> void: Des.disco(ov, o, r + 2.5, Des.TINTA); Des.disco(ov, o, r, cor)
func _des() -> void:
	var z := size; if z.x < 100.0: return
	if mp.c: por_cima()
	if _mira_t > 0.0: var q := _mira(); Des.anel(ov, q, 15.0, 3.0, Color.WHITE); Des.disco(ov, q, 3.5, Des.VERM)
	var x := z.x - PAINEL; ov.draw_rect(Rect2(x, 0, PAINEL, z.y), Color(Color("#101f5c"), .95)); ov.draw_rect(Rect2(x - 4, 0, 4, z.y), Des.OURO); x += 36.0; var w := PAINEL - 72.0; var y := topo(x, 58.0, w) + 12.0
	if ponto != Vector2.INF:
		for s in Des.linhas(Des.t(), nome, 30, w): Des.texto(ov, Des.t(), Vector2(x, y + 14), s, 30, Des.OURO if sel != "" else Color.WHITE, {ow = 9}); y += 34.0
		if onde != "": Des.texto(ov, Des.g(), Vector2(x, y + 10), onde, 20, Color.WHITE, {ow = 6}); y += 30.0
	for s in Des.linhas(Des.g(), dica(), 18, w): Des.texto(ov, Des.g(), Vector2(x, y + 12), s, 18, Color(1, 1, 1, .85), {ow = 5}); y += 23.0
	var l := botoes(); _bot = mini(_bot, l.size() - 1)
	for i in l.size(): var b := _bx(i); var on: bool = l[i][1]; var az: bool = i == 0 or b.size.y <= 46.0; Des.quadro(ov, b, (Color("#3a62d8") if az else Des.OURO) if on else Color("#6b6f86"), (Color("#1c3488") if az else Des.BRASA) if on else Color("#3c3f52"), Color.WHITE, 5.0 if i == _bot and _mira_t <= 0.0 else 2.5); var fo := 27 if b.size.y > 46.0 else 18; Des.texto(ov, Des.t(), b.get_center() + Vector2(0, fo * .36), l[i][0], fo, Color.WHITE, {al = 1, ow = 9 if fo > 20 else 6})
