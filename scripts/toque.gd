extends Control
## Controles de toque: metade esquerda vira volante; botões à direita.
var _v := -1; var _x0 := 0.0; var _d := {}
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; Som.toque = {"ac": 1.0}
func _exit_tree() -> void: Som.toque = {}
func _bt() -> Array: return [["de", Vector2(size.x - 120, size.y - 210), "Drift"], ["it", Vector2(size.x - 260, size.y - 130), "Item"], ["fr", Vector2(size.x - 400, size.y - 90), "Freio"]]
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for b in _bt():
				if e.position.distance_to(b[1]) < 68: _d[e.index] = b[0]; _aplica(b[0], true); return
			if e.position.x < size.x * .5: _v = e.index; _x0 = e.position.x
		else:
			if e.index == _v: _v = -1; Som.toque["vi"] = 0.0
			if _d.has(e.index): _aplica(_d[e.index], false); _d.erase(e.index)
	elif e is InputEventScreenDrag and e.index == _v: Som.toque["vi"] = clampf((_x0 - e.position.x) / 85.0, -1, 1)
func _aplica(b: String, l: bool) -> void:
	if b == "it": 
		if l: Input.action_press("item") 
		else: Input.action_release("item")
	elif b == "fr": Som.toque["fr"] = 1.0 if l else 0.0; Som.toque["ac"] = 0.0 if l else 1.0
	else: Som.toque["de"] = l
func _process(_x: float) -> void: queue_redraw()
func _draw() -> void:
	for b in _bt(): draw_circle(b[1], 60, Color(1, 1, 1, .28 if not _d.values().has(b[0]) else .6)); draw_string(Visual.fonte_titulo(), b[1] + Vector2(-60, 9), b[2], HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color("#0b1c40"))
