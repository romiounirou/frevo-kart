class_name TelaConquistas extends Control
## Todas as conquistas, dezesseis por página: medalha, o que falta e, nas longas, quanto já andou.
signal voltar
const POR := 16
var pag := 0; var sel := 0; var _t := 0.0; var _ids: Array = Conquistas.LISTA.keys(); var _x0 := -1.0
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; grab_focus.call_deferred()
func _paginas() -> int: return ceili(_ids.size() / float(POR))
func _r(i: int) -> Rect2: var w := (size.x - 150.0) * .5; return Rect2(62 + (i % 2) * (w + 24) + (7 - i / 2) * 3.0, 104 + (i / 2) * 67.0, w - 20, 57)
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_seta(k: int) -> Rect2: return Rect2(size.x * .5 - 130 + k * 200, size.y - 62, 60, 44)
func _r_loja() -> Rect2: return Rect2(size.x - 292, 22, 250, 44)
func _tem_loja() -> bool: return Lojas.loja() in ["game_center", "play_games"]
func _vai(d: int) -> void: pag = posmod(pag + d, _paginas()); _t = 0.0; Som.toca("clique", 1.3, -10.0)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"): accept_event(); Som.toca("clique", .8, -6.0); voltar.emit()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_up"): accept_event(); _vai(-1)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("ui_down") or e.is_action_pressed("ui_accept"): accept_event(); _vai(1)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _x0 = e.position.x; return
		if absf(e.position.x - _x0) > 90.0: _vai(-1 if e.position.x > _x0 else 1); return
		if _r_voltar().grow(8).has_point(e.position): Som.toca("clique", .8, -6.0); voltar.emit()
		elif _tem_loja() and _r_loja().has_point(e.position): Lojas.mostra()
		for k in 2: if _r_seta(k).grow(10).has_point(e.position): _vai(-1 if k == 0 else 1)
func _process(d: float) -> void: _t += d; queue_redraw()
func _draw() -> void:
	var rv := _r_voltar(); Des.quadro(self, rv, Color("#2b4fae"), Des.NOITE, Color(1, 1, 1, .9), 2.5); Des.texto(self, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 25, Color.WHITE, {al = 1, ow = 7})
	Des.letreiro(self, Vector2(206, 66), "Conquistas", 46, Color.WHITE, Des.AZUL); var n := Conquistas.quantas(); Des.texto(self, Des.t(), Vector2(size.x - 60 if not _tem_loja() else size.x - 330, 62), "%d de %d" % [n, _ids.size()], 34, Des.OURO, {al = 2, ow = 10, inc = .12})
	if _tem_loja(): Des.quadro(self, _r_loja(), Color("#2b4fae"), Des.NOITE, Des.OURO, 2.5); Des.texto(self, Des.g(), _r_loja().get_center() + Vector2(0, 7), "Abrir no " + Lojas.nome(), 20, Color.WHITE, {al = 1, ow = 5})
	for i in mini(POR, _ids.size() - pag * POR):
		var id: String = _ids[pag * POR + i]; var q: Array = Conquistas.LISTA[id]; var ok := Conquistas.feita(id); var e := Des.mola(clampf(_t * 3.0 - i * .05, 0.0, 1.0)); var r := _r(i); r.position.x += (1.0 - e) * 60.0; var oculta: bool = q[4] and not ok
		Des.quadro(self, r, Color("#2f63d6") if ok else Color("#1c2f73"), Color("#17307f") if ok else Color("#121e50"), Des.OURO if ok else Color(1, 1, 1, .35), 2.5 if ok else 1.5, false); preload("res://scripts/placa_conquista.gd").medalha(self, r.position + Vector2(42, 28), 20.0, ok, _t if ok else 0.0)
		var x := r.position.x + 78.0; Des.texto(self, Des.t(), Vector2(x, r.position.y + 25), "Conquista secreta" if oculta else q[0], 24, Color.WHITE if ok else Color(1, 1, 1, .82), {ow = 7}); Des.texto(self, Des.g(), Vector2(x - 4, r.position.y + 47), "Continue jogando para descobrir." if oculta else q[1], 17, Color(1, 1, 1, .92 if ok else .68), {ow = 4})
		if int(q[3]) >= 5 and not ok and not oculta:
			var b := Rect2(r.end.x - 122, r.position.y + 13, 92, 10); draw_rect(b.grow(2), Des.TINTA); draw_rect(b, Color(1, 1, 1, .14)); draw_rect(Rect2(b.position, Vector2(b.size.x * Conquistas.progresso(id), b.size.y)), Des.OURO); Des.texto(self, Des.g(), Vector2(b.end.x, r.position.y + 46), "%d de %d" % [mini(Conquistas.conta(q[2]), q[3]), q[3]], 17, Color(1, 1, 1, .85), {al = 2, ow = 4})
	for k in 2: var r := _r_seta(k); Des.quadro(self, r, Color("#2b4fae"), Des.NOITE, Color(1, 1, 1, .9), 2.0, false); Des.texto(self, Des.t(), r.get_center() + Vector2(0, 11), ["‹", "›"][k], 34, Color.WHITE, {al = 1, ow = 7})
	Des.texto(self, Des.g(), Vector2(size.x * .5, size.y - 33), "%d/%d" % [pag + 1, _paginas()], 22, Color.WHITE, {al = 1, ow = 6})
