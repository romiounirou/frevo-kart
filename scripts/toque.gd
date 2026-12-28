extends Control
## Controles de toque: o polegar esquerdo desliza para virar; à direita ficam derrapar, item, freio e o golpe especial. Acelera sozinho.
var _v := -1; var _x0 := 0.0; var _xv := 0.0; var _d := {}; var _hud: Node
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; Som.toque = {"ac": 1.0}
func _exit_tree() -> void: Som.toque = {}; Input.action_release("item"); Input.action_release("especial")
func _cheio() -> bool: var c = get_tree().current_scene; return c != null and c.get("eu") != null and c.eu.frevo >= 1.0
## chave, centro, raio, nome
func _bt() -> Array:
	var z := size; return [["de", Vector2(z.x - 118, z.y - 330), 72.0, "Derrapar"], ["it", Vector2(z.x - 268, z.y - 250), 62.0, "Item"], ["es", Vector2(z.x - 268, z.y - 398), 62.0, "Golpe"], ["fr", Vector2(z.x - 436, z.y - 130), 54.0, "Freio"], ["pa", Vector2(z.x * .5, 46), 36.0, "II"]]
func _input(e: InputEvent) -> void:
	if get_tree().paused: _solta_tudo(); return
	if e is InputEventScreenTouch:
		if e.pressed:
			var perto := ""; var m := 1e9
			for b in _bt():
				var d: float = e.position.distance_to(b[1]) / b[2]
				if d < 1.25 and d < m: m = d; perto = b[0]
			if perto != "": _d[e.index] = perto; _aplica(perto, true); return
			if e.position.x < size.x * .5: _v = e.index; _x0 = e.position.x; _xv = _x0
		else:
			if e.index == _v: _v = -1; Som.toque["vi"] = 0.0
			if _d.has(e.index): var q: String = _d[e.index]; _d.erase(e.index); _aplica(q, false)
	elif e is InputEventScreenDrag and e.index == _v:
		_xv = e.position.x; _x0 = clampf(_x0, _xv - 95.0, _xv + 95.0)      # o centro acompanha o dedo: a volta responde na hora
		var t := clampf((_x0 - _xv) / 85.0, -1, 1); Som.toque["vi"] = signf(t) * pow(absf(t), 1.25)
func _solta_tudo() -> void:
	for i in _d.keys(): var q: String = _d[i]; _d.erase(i); _aplica(q, false)
	_v = -1; Som.toque["vi"] = 0.0
func _aplica(b: String, l: bool) -> void:
	match b:
		"it", "es":
			var a: String = {"it": "item", "es": "especial"}[b]
			if l: Input.action_press(a)
			else: Input.action_release(a)
		"fr": Som.toque["fr"] = 1.0 if l else 0.0; Som.toque["ac"] = 0.0 if l else 1.0
		"de": Som.toque["de"] = l
		"pa":
			if l and _hud.has_method("pausa"): _hud.pausa()
func _process(_x: float) -> void: queue_redraw()
func _draw() -> void:
	for b in _bt():
		var on: bool = b[0] in _d.values(); var pode: bool = b[0] != "es" or _cheio(); var c: Vector2 = b[1]; var r: float = b[2] * (1.08 if on else 1.0)
		if b[0] == "es" and pode: r *= 1.0 + .05 * sin(Time.get_ticks_msec() * .012)
		draw_circle(c, r, Color(Des.OURO if on or (b[0] == "es" and pode) else Des.NOITE, .85 if on or (b[0] == "es" and pode) else .42 if pode else .2)); draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, .9 if pode else .3), 3.0, true)
		Des.texto(self, Des.t(), c + Vector2(0, 8), b[3], 24 if b[2] > 50.0 else 26, Color(1, 1, 1, 1.0 if pode else .45), {al = 1, ow = 8})
	if _v >= 0: draw_arc(Vector2(_x0, size.y - 130), 74, 0, TAU, 40, Color(1, 1, 1, .45), 3.0, true); draw_circle(Vector2(clampf(_xv, _x0 - 74, _x0 + 74), size.y - 130), 30, Color(1, 1, 1, .6))
	elif Som.toque.get("vi", 0.0) == 0.0: Des.texto(self, Des.g(), Vector2(size.x * .22, size.y - 200), "‹  deslize para virar  ›", 22, Color(1, 1, 1, .55), {al = 1, ow = 6})
