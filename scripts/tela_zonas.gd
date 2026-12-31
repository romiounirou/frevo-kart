class_name TelaZonas extends Control
## Base das telas de rede: cada botão é uma área desenhada na hora. Daqui saem o foco por setas ou controle, o clique, o toque e os avisos por cima de tudo.
signal voltar
var foco := ""; var _t := 0.0; var _tf := 0.0; var _tred := 0.0
var aviso := {}                 # {titulo, txt, botoes: [[nome, Callable]], sel}: enquanto existe, só ele responde
var _ta := 0.0

## as áreas que respondem agora: [[id, Rect2]] ou [[id, Rect2, inclinação]]; quem herda escreve
func zonas() -> Array: return []
func aperta(_id: String, _p: Vector2) -> void: pass
func muda(_id: String, _d: int) -> bool: return false      # esquerda e direita num ajuste; falso deixa o foco andar
func pinta() -> void: pass
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; clip_contents = true; grab_focus.call_deferred()
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func zona(id: String) -> Rect2:
	for q in zonas(): if q[0] == id: return q[1]
	return Rect2()
func _em(p: Vector2) -> String:
	for q in zonas(): if Geometry2D.is_point_in_polygon(p, Des.cantos((q[1] as Rect2).grow(5), q[2] if q.size() > 2 else Des.INC)): return q[0]
	return ""
func foca(id: String) -> void:
	if foco != id: foco = id; _tf = 0.0; Som.toca("clique", 1.25, -13.0)
	queue_redraw()
## O vizinho mais perto na direção pedida, contando mais o desvio do que a distância.
func _anda(d: Vector2) -> void:
	var zs := zonas(); var a := zona(foco); if a.size == Vector2.ZERO: foca(zs[0][0] if zs.size() else ""); return
	var melhor := ""; var m := 1e9
	for q in zs:
		if q[0] == foco: continue
		var r: Rect2 = q[1]; var v := r.get_center() - a.get_center(); var ao := v.dot(d); if ao < 6.0: continue
		var de := maxf(0.0, maxf(r.position.x - a.end.x, a.position.x - r.end.x) if d.x == 0.0 else maxf(r.position.y - a.end.y, a.position.y - r.end.y)); var fora := absf(v.x if d.x == 0.0 else v.y) * .25 + de * 2.0
		if ao + fora < m: m = ao + fora; melhor = q[0]
	if melhor != "": foca(melhor)
func _gui_input(e: InputEvent) -> void:
	if aviso.size(): _entrada_aviso(e); return
	for q in [["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN], ["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT]]:
		if not e.is_action_pressed(q[0], true): continue
		accept_event(); var v: Vector2 = q[1]
		if v.x != 0.0 and muda(foco, int(v.x)): _tf = 0.0; Som.toca("clique", 1.4, -10.0); queue_redraw()
		else: _anda(v)
		return
	if e.is_action_pressed("ui_accept"):
		accept_event(); var c := zona(foco); if c.size != Vector2.ZERO: aperta(foco, c.get_center()); queue_redraw()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		var i := _em(e.position)
		if i != "" and i != foco: foca(i)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _em(e.position); if i == "": return
		foco = i; _tf = 0.0; aperta(i, e.position); queue_redraw()
func _process(d: float) -> void:
	_t += d; _tf += d; _ta += d; _tred -= d; if _tred <= 0.0: _tred = .03; queue_redraw()
func _draw() -> void:
	if size.x < 100: return
	pinta(); if aviso.size(): _pinta_aviso()

# ------------------------------------------------------------------ avisos
## A primeira resposta é sempre a que não estraga nada: é ela que vem marcada e é ela que o "voltar" escolhe.
func avisa(titulo: String, txt: String, botoes: Array) -> void: aviso = {"titulo": titulo, "txt": txt, "botoes": botoes, "sel": 0}; _ta = 0.0; queue_redraw()
func _r_aviso() -> Rect2: return Rect2(size.x * .5 - 360, size.y * .5 - 170, 720, 340)
func _r_resp(i: int) -> Rect2: var n: int = aviso.botoes.size(); var r := _r_aviso(); var w := 300.0; return Rect2(r.get_center().x - (n * (w + 24) - 24) * .5 + i * (w + 24), r.end.y - 84, w, 56)
func _responde(i: int) -> void: var f: Callable = aviso.botoes[i][1]; aviso = {}; Som.toca("clique", 1.0, -6.0); queue_redraw(); if f.is_valid(): f.call()
func _entrada_aviso(e: InputEvent) -> void:
	var n: int = aviso.botoes.size()
	if e.is_action_pressed("ui_cancel"): accept_event(); _responde(0)
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"): accept_event(); aviso.sel = posmod(int(aviso.sel) + (-1 if e.is_action_pressed("ui_left") else 1), n); Som.toca("clique", 1.25, -12.0); queue_redraw()
	elif e.is_action_pressed("ui_accept"): accept_event(); _responde(int(aviso.sel))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for i in n: if _r_resp(i).grow(8).has_point(e.position): _responde(i); return
func _pinta_aviso() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .05, .18, .80 * smoothstep(0.0, .18, _ta))); var r := _r_aviso(); Des.quadro(self, r, Color("#2b4fae"), Color("#16296b"), Des.OURO, 4.0, true, 0.0)
	var tam := 40; while tam > 22 and Des.larg(Des.t(), aviso.titulo, tam) > r.size.x - 60.0: tam -= 1
	Des.texto(self, Des.t(), Vector2(size.x * .5, r.position.y + 66), aviso.titulo, tam, Des.OURO, {al = 1, ow = 13}); var y := r.position.y + 116.0
	for l in Des.linhas(Des.g(), aviso.txt, 25, r.size.x - 90.0): Des.texto(self, Des.g(), Vector2(size.x * .5, y), l, 25, Color.WHITE, {al = 1, ow = 7}); y += 33.0
	for i in aviso.botoes.size(): botao(_r_resp(i), aviso.botoes[i][0], int(aviso.sel) == i, 28)

# ------------------------------------------------------------------ peças de desenho
func topo(titulo: String, volta := "‹ Voltar") -> void:
	var rv := _r_voltar(); var on := foco == "voltar"; Des.quadro(self, rv, Des.VERM.lightened(.1) if on else Color("#33429c"), Des.BRASA if on else Des.NOITE, Des.OURO if on else Color(1, 1, 1, 0), 3.0 if on else 0.0); Des.texto(self, Des.t(), rv.get_center() + Vector2(0, 9), volta, 26, Color.WHITE, {al = 1, ow = 8, inc = .12})
	Des.texto(self, Des.t(), Vector2(204, 54), titulo, 38, Color.WHITE, {ow = 13, inc = .14})
## Quanto o miolo da tela desce num tablet quadrado, para não sobrar tudo embaixo.
func desce() -> float: return maxf(0.0, (size.y - 720.0) * .42)
func botao(r: Rect2, s: String, on: bool, tam := 28, forte := false) -> void:
	var p := .5 + .5 * sin(_t * 4.6); var q := r.grow(2.0 + p * 2.0 if on else 0.0); var a := Des.VERM.lightened(.10) if on or forte else Color("#2b4fae"); var b := Des.BRASA if on or forte else Color("#16296b")
	Des.quadro(self, q, a, b, Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, .75), 4.0 if on else 2.5)
	if on: Des.reticula(self, Rect2(q.position + Vector2(0, q.size.y * .4), Vector2(q.size.x, q.size.y * .6)), Color(Des.OURO, .24))
	while tam > 12 and Des.larg(Des.t(), s, tam) > r.size.x - 34.0: tam -= 1
	Des.texto(self, Des.t(), q.get_center() + Vector2(0, tam * .35), s, tam, Color.WHITE, {al = 1, ow = 10, inc = .12})
## Texto cortado com reticências quando não cabe.
func cabe(f: Font, s: String, tam: int, w: float) -> String:
	if Des.larg(f, s, tam) <= w: return s
	while s.length() > 1 and Des.larg(f, s + "…", tam) > w: s = s.left(-1)
	return s.strip_edges() + "…"
## Ondas de rádio saindo de um ponto: "procurando" e "sala aberta".
func ondas(c: Vector2, r: float, cor: Color, meia := true) -> void:
	for i in 4:
		var f := fposmod(_t * .55 + i * .25, 1.0); var k := Color(cor, sin(f * PI)); var g := r * (.22 + .78 * f)
		if meia:
			for l in [0.0, PI]: draw_arc(c, g, l - .75, l + .75, 22, Color(Des.TINTA, k.a * .8), r * .13, true); draw_arc(c, g, l - .75, l + .75, 22, k, r * .07, true)
		else: draw_arc(c, g, 0, TAU, 48, Color(Des.TINTA, k.a * .6), r * .06, true); draw_arc(c, g, 0, TAU, 48, k, r * .035, true)
