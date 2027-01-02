extends Control
## Controles de toque. Três jeitos de virar: deslizar o polegar, dois botões ou inclinar o aparelho. À direita ficam derrapar, item, freio, golpe e, sem o acelerador automático, o pedal.
## Com um controle na mão os botões somem; voltam no primeiro toque na tela.
var _v := -1; var _x0 := 0.0; var _xv := 0.0; var _d := {}; var _hud: Node; var _ang := 0.0; var _feito := []
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; Som.toque = {"ac": 0.0}
func _exit_tree() -> void:
	Som.toque = {}; for a in ["item", "especial", "acelerar"]: Input.action_release(a)
func _cheio() -> bool: var c = get_tree().current_scene; return c != null and c.get("eu") != null and c.eu.frevo >= 1.0
func _modo() -> int: return int(Jogo.cfg.dirige)
## chave, centro, raio, nome
func _bt() -> Array:
	var z := size; var r := [["de", Vector2(z.x - 118, z.y - 330), 72.0, "Derrapar"], ["it", Vector2(z.x - 268, z.y - 250), 62.0, "Item"], ["es", Vector2(z.x - 268, z.y - 398), 62.0, "Golpe"], ["fr", Vector2(z.x - 436, z.y - 130), 54.0, "Freio"], ["pa", Vector2(z.x - 262, 46), 36.0, "II"]]
	if not Jogo.cfg.acelera: r.append(["ac", Vector2(z.x - 142, z.y - 136), 106.0, ""])      # o velocímetro vira pedal
	if _hud.corrida.rd: r.append(["fa", Vector2(z.x - 400, z.y - 332), 44.0, ""])      # em rede: falar com a sala
	if _hud.corrida.pista.mundo: r.append(["ra", Vector2(z.x - 348, 46), 36.0, ""]); r.append(["mp", Vector2(z.x - 118, 116), 84.0, ""])      # no mundo aberto: a rádio, e o minimapa abre o mapa grande
	if _modo() == 1: r.append(["ve", Vector2(330, z.y - 190), 78.0, "‹"]); r.append(["vd", Vector2(520, z.y - 190), 78.0, "›"])
	return r
func _input(e: InputEvent) -> void:
	if get_tree().paused or _hud.corrida.menu: _solta_tudo(); return
	if e is InputEventScreenTouch:
		if e.pressed:
			var perto := ""; var m := 1e9
			for b in _bt():
				var d: float = e.position.distance_to(b[1]) / b[2]
				if d < 1.25 and d < m: m = d; perto = b[0]
			if perto != "": _d[e.index] = perto; _aplica(perto, true); return
			if _modo() == 0 and e.position.x < size.x * .5: _v = e.index; _x0 = e.position.x; _xv = _x0
		else:
			if e.index == _v: _v = -1; Som.toque["vi"] = 0.0
			if _d.has(e.index): var q: String = _d[e.index]; _d.erase(e.index); _aplica(q, false)
	elif e is InputEventScreenDrag:
		if e.index == _v:
			_xv = e.position.x; _x0 = clampf(_x0, _xv - 95.0, _xv + 95.0)      # o centro acompanha o dedo: a volta responde na hora
			var t := clampf((_x0 - _xv) / 85.0, -1, 1); Som.toque["vi"] = signf(t) * pow(absf(t), 1.25)
		elif _d.get(e.index, "") in ["ve", "vd"]:      # escorregar de uma seta para a outra sem levantar o dedo
			for b in _bt(): if b[0] in ["ve", "vd"] and b[0] != _d[e.index] and e.position.distance_to(b[1]) < b[2]: _aplica(_d[e.index], false); _d[e.index] = b[0]; _aplica(b[0], true); break
func _solta_tudo() -> void:
	for i in _d.keys(): var q: String = _d[i]; _d.erase(i); _aplica(q, false)
	_v = -1; Som.toque["vi"] = 0.0
func _aplica(b: String, l: bool) -> void:
	match b:
		"it", "es", "ac":
			var a: String = {"it": "item", "es": "especial", "ac": "acelerar"}[b]
			if l: Input.action_press(a)
			else: Input.action_release(a)
		"fr": Som.toque["fr"] = 1.0 if l else 0.0
		"de": Som.toque["de"] = l
		"ve", "vd": Som.toque["vi"] = (1.0 if "ve" in _d.values() else 0.0) - (1.0 if "vd" in _d.values() else 0.0)
		"fa": if l: _hud.fala_agora()
		"ra": if l: _hud.troca_radio()
		"mp": if l: _hud._abre_mapa()
		"pa":
			if l and _hud.has_method("pausa"): _hud.pausa()
## Inclinação do aparelho em graus: positiva para a direita.
static func inclinacao() -> float:
	var g := Input.get_gravity(); if g.length() < 1.0: g = Input.get_accelerometer()
	if g.length() < 1.0: return 0.0
	return rad_to_deg(asin(clampf(g.x / g.length(), -1.0, 1.0))) * (-1.0 if Jogo.cfg.incl_inv else 1.0)
## De graus para volante: um pequeno ponto morto e batente entre 38 graus (menos sensível) e 12 (mais sensível).
static func volante(graus: float) -> float:
	var a := maxf(0.0, absf(graus) - 1.5); return -signf(graus) * pow(clampf(a / lerpf(38.0, 12.0, float(Jogo.cfg.incl)), 0.0, 1.0), 1.1)
func _process(x: float) -> void:
	visible = not Jogo.controle
	if _modo() == 2 and not Jogo.controle and not get_tree().paused: _ang = lerpf(_ang, inclinacao() - float(Jogo.cfg.incl_zero), 1.0 - exp(-18.0 * x)); Som.toque["vi"] = volante(_ang)
	elif Jogo.controle: Som.toque["vi"] = 0.0
	# só redesenha quando algo mudou
	var f := [_d.values(), Time.get_ticks_msec() / 66 if _cheio() else 0, _v, Jogo.cfg.acelera, _modo(), int(_xv * .5) if _v >= 0 else int(_ang * 2.0) if _modo() == 2 else 0]
	if f != _feito: _feito = f; queue_redraw()
func _balao(c: Vector2, on: bool) -> void:
	Des.tri(self, PackedVector2Array([c + Vector2(-9, 6), c + Vector2(5, 6), c + Vector2(-13, 22)]), Color.WHITE); draw_style_box(Visual.caixa(Color.WHITE, 9), Rect2(c - Vector2(21, 17), Vector2(42, 28))); for k in 3: Des.disco(self, c + Vector2(-11 + k * 11, -3), 3.4, Des.VERM if on else Des.NOITE)
func _nota(c: Vector2, on: bool) -> void:
	var cor := Des.OURO if on else Color.WHITE
	for x: float in [-9.0, 9.0]: Des.disco(self, c + Vector2(x - 2.0, 10.0 - x * .15), 5.4, cor); draw_line(c + Vector2(x + 2.0, 9.0 - x * .15), c + Vector2(x + 2.0, -12.0 - x * .22), cor, 3.4)
	draw_line(c + Vector2(-8.6, -10.0), c + Vector2(12.6, -14.0), cor, 6.0)
func _draw() -> void:
	for b in _bt():
		if b[0] == "mp": continue
		var on: bool = b[0] in _d.values(); var pode: bool = b[0] != "es" or _cheio(); var c: Vector2 = b[1]; var r: float = b[2] * (1.08 if on else 1.0)
		if b[0] == "ac":
			Des.anel(self, c, r + 6, 9.0 if on else 5.0, Color(Des.OURO, 1.0 if on else .75)); Des.texto(self, Des.t(), c + Vector2(0, 74), "Acelerar", 22, Des.OURO if on else Color.WHITE, {al = 1, ow = 8}); continue
		if b[0] == "es" and pode: r *= 1.0 + .05 * sin(Time.get_ticks_msec() * .012)
		Des.disco(self, c, r, Color(Des.OURO if on or (b[0] == "es" and pode) else Des.NOITE, .85 if on or (b[0] == "es" and pode) else .42 if pode else .2)); Des.anel(self, c, r, 3.0, Color(1, 1, 1, .9 if pode else .3))
		if b[0] == "fa": _balao(c, on); continue
		if b[0] == "ra": _nota(c, on); continue
		var seta: bool = b[0] in ["ve", "vd"]; Des.texto(self, Des.t(), c + Vector2(0, 26 if seta else 8), b[3], 84 if seta else 24 if b[2] > 50.0 else 26, Color(1, 1, 1, 1.0 if pode else .45), {al = 1, ow = 8})
	if _modo() == 0:
		if _v >= 0: Des.anel(self, Vector2(_x0, size.y - 130), 74, 3.0, Color(1, 1, 1, .45)); Des.disco(self, Vector2(clampf(_xv, _x0 - 74, _x0 + 74), size.y - 130), 30, Color(1, 1, 1, .6))
		else: Des.texto(self, Des.g(), Vector2(size.x * .27, size.y - 60), "‹  deslize para virar  ›", 22, Color(1, 1, 1, .55), {al = 1, ow = 6})
	elif _modo() == 2:      # nível de bolha: mostra quanto o aparelho está virado
		var c := Vector2(size.x * .5, size.y - 40); draw_line(c + Vector2(-90, 0), c + Vector2(90, 0), Color(1, 1, 1, .35), 6.0, true); draw_line(c + Vector2(0, -9), c + Vector2(0, 9), Color(1, 1, 1, .6), 3.0); Des.disco(self, c + Vector2(-float(Som.toque.get("vi", 0.0)) * 90.0, 0), 11, Des.OURO)
