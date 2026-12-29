class_name TelaCarreira extends Control
## Mapa da carreira: os capítulos à esquerda, as quatro etapas do capítulo escolhido e o que ele libera.
signal corre(c: int, e: int)
signal voltar
var cap := 0; var et := 0
var _t := 0.0; var _tm := 0.0; var _trem := 0.0; var _cam_: Control; var _viv: Control; var _ass := []
const MODO_TX := {"rapida": "Corrida", "tempo": "Contra o relógio", "eliminacao": "Eliminação", "batalha": "Batalha de balões", "moedas": "Caça às moedas", "duelo": "Duelo"}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; var p := Jogo.carreira if Jogo.carreira.x >= 0 else Carreira.proxima(); cap = int(Jogo.args.get("cap", p.x)); et = p.y; _cam_ = Control.new(); _viv = Control.new()
	for q in [[_cam_, _des_base], [_viv, _des_vivo]]: var c: Control = q[0]; c.mouse_filter = MOUSE_FILTER_IGNORE; c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.draw.connect(q[1]); add_child(c)
	grab_focus.call_deferred()
func _vai(c: int, e: int) -> void:
	if c != cap: e = 0; while e < 3 and Carreira.estrelas(c, e) > 0 and Carreira.aberta(c, e + 1): e += 1
	cap = c; et = e; _tm = 0.0; Som.toca("clique", 1.25, -10.0)
func _confirma() -> void:
	if not Carreira.aberta(cap, et): _trem = 1.0; Som.toca("clique", .5, -4.0); return
	Som.toca("clique", .8, -4.0); if _etapa()[1] == "duelo": Som.narra("duelo", 2)
	corre.emit(cap, et)
func _etapa() -> Array: return Carreira.CAPS[cap].e[et]
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_up", true): _vai(posmod(cap - 1, Carreira.CAPS.size()), et); accept_event()
	elif e.is_action_pressed("ui_down", true): _vai(posmod(cap + 1, Carreira.CAPS.size()), et); accept_event()
	elif e.is_action_pressed("ui_left", true): _vai(cap, posmod(et - 1, 4)); accept_event()
	elif e.is_action_pressed("ui_right", true): _vai(cap, posmod(et + 1, 4)); accept_event()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _dentro(_r_voltar(), e.position): Som.toca("clique", .8, -6.0); voltar.emit(); return
		if _dentro(_r_ok(), e.position): _confirma(); return
		for i in Carreira.CAPS.size(): if _dentro(_r_cap(i), e.position): if i != cap: _vai(i, 0)
		for i in 4:
			if _dentro(_r_et(i), e.position):
				if i == et: _confirma()
				else: _vai(cap, i)
				return
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_ok() -> Rect2: return Rect2(size.x - 312, 600, 268, 74)
## a coluna divide a altura da tela: cabem todos os capítulos, quantos forem
func _r_cap(i: int) -> Rect2: var n := Carreira.CAPS.size(); var v := minf(74.0, (size.y - 98.0) / n); return Rect2(44 + (n - 1 - i) * minf(18.0, 135.0 / (n - 1)), 88 + i * v, 258, v - (11.0 if v > 70.0 else 9.0))
func _r_et(i: int) -> Rect2: var w := (size.x - 480.0 - 3 * 16.0 - 40.0) / 4.0; return Rect2(480 + i * (w + 16.0), 200, w, 168)
func _process(d: float) -> void:
	_t += d; _tm += d; _trem = maxf(0.0, _trem - d * 2.2); var h := -1; var m := get_local_mouse_position()
	for i in Carreira.CAPS.size(): if _dentro(_r_cap(i), m): h = i
	for i in 4: if _dentro(_r_et(i), m): h = 20 + i
	var a := [cap, et, h, size]
	if _tm < .6 or _trem > 0.0 or a != _ass: _ass = a; _cam_.queue_redraw()
	_viv.queue_redraw()
static func estrela(c: CanvasItem, p: Vector2, r: float, cheia: bool, a := 1.0) -> void:
	for q in [[r + 4.5, Color(Des.TINTA, a)], [r, Color(Des.OURO, a) if cheia else Color(.22, .28, .55, a)]]:
		var pg := PackedVector2Array()
		for i in 10: pg.append(p + Vector2.from_angle(-PI / 2 + i * PI / 5) * float(q[0]) * (1.0 if i % 2 == 0 else .50))
		c.draw_colored_polygon(pg, q[1])
	if cheia: var b := PackedVector2Array([p + Vector2(0, -r * .85), p + Vector2(r * .2, -r * .3), p + Vector2(-r * .2, -r * .3)]); c.draw_colored_polygon(b, Color(1, 1, 1, .55 * a))
func _des_base() -> void:
	if size.x < 100: return
	var c := _cam_; var z := size; var T := Des.TINTA; var K: Dictionary = Carreira.CAPS[cap]; var E := _etapa(); var ab := Carreira.aberta(cap, et)
	Des.foto(c, Des.postal(E[2]), Rect2(Vector2.ZERO, z), Color(.62, .66, .80), 0.0, 1.05); var li := Color(T, 0); Des.quad(c, [Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)], [Color(T, .80), Color(T, .55), Color(T, .92), Color(T, .92)]); Des.quad(c, [Vector2(0, 0), Vector2(520, 0), Vector2(380, z.y), Vector2(0, z.y)], [Color(T, .75), li, li, Color(T, .75)])
	var rv := _r_voltar(); Des.quadro(c, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, 0), 0.0); Des.texto(c, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12}); Des.texto(c, Des.t(), Vector2(204, 54), "Carreira", 38, Color.WHITE, {ow = 13, inc = .14}); estrela(c, Vector2(392, 40), 17, true); Des.texto(c, Des.t(), Vector2(416, 51), "%d/%d" % [Carreira.soma(), Carreira.maximo()], 28, Color.WHITE, {ow = 9}); TelaGaragem.cofre(c, Vector2(z.x - 40, 20))
	for i in Carreira.CAPS.size():
		var r := _r_cap(i); var on := i == cap; var a := Carreira.aberta(i, 0); var q: Dictionary = Carreira.CAPS[i]; var hv := not on and _dentro(r, get_local_mouse_position()); Des.quadro(c, r.grow(3.0 if on else 0.0), Des.AZUL, Des.NOITE, Des.OURO if on else Color(1, 1, 1, .9 if hv else .5), 4.0 if on else 2.0)
		Des.foto(c, Des.postal(q.pista), r.grow(3.0 if on else 0.0), Color(1, 1, 1) if a and on else Color(.72, .74, .85) if a else Color(.20, .23, .40), Des.INC, 1.05); Des.placa(c, Rect2(r.position.x - 6, r.end.y - 29, r.size.x, 29), Color(T, .72))
		var n: String = q.nome; var tam := 24
		while Des.larg(Des.t(), n, tam) > 200.0: tam -= 1
		Des.texto(c, Des.t(), Vector2(r.position.x + 12, r.end.y - 7), n, tam, Des.OURO if on else Color.WHITE, {ow = 8, inc = .12}); Des.quadro(c, Rect2(r.position.x + 8, r.position.y - 6, 34, 30), Des.FREVO[i % 4], Color(Des.FREVO[i % 4]).darkened(.3), Color.WHITE, 1.5, false); Des.texto(c, Des.t(), Vector2(r.position.x + 25, r.position.y + 18), str(i + 1), 24, Color.WHITE, {al = 1, ow = 7})
		if not a: TelaGaragem.cadeado(c, r.position + Vector2(r.size.x * .55 + 4, r.size.y * .25), .8 if r.size.y > 56.0 else .66)
		else:
			var s := 0
			for e in 4: s += Carreira.estrelas(i, e)
			estrela(c, r.position + Vector2(r.size.x - 62, r.size.y * .25), 9, true); Des.texto(c, Des.t(), r.position + Vector2(r.size.x - 48, r.size.y * .25 + 7), "%d/12" % s, 18, Color.WHITE, {ow = 7})
	var ent := Des.mola(_tm * 3.4); Des.letreiro(c, Vector2(474 + (1.0 - ent) * 60.0, 136), K.nome, 54); Des.texto(c, Des.g(), Vector2(468, 172), K.tx, 22, Color.WHITE, {ow = 8})
	for i in 4:
		var q: Array = K.e[i]; var r := _r_et(i); var on := i == et; var a := Carreira.aberta(cap, i); var hv := not on and _dentro(r, get_local_mouse_position())
		if on: r.position.x += sin(_trem * 40.0) * 9.0 * _trem; r = r.grow(5.0)
		Des.quadro(c, r, Des.AZUL, Des.NOITE, Des.OURO if on else Color(1, 1, 1, .95 if hv else .6), 5.0 if on else 2.5); Des.foto(c, Des.postal(q[2]), r, Color.WHITE if a and on else Color(.75, .77, .88) if a else Color(.22, .25, .42), Des.INC, 1.05)
		if q.size() > 6: var rr := Rect2(r.get_center().x - 46, r.position.y + 14, 96, 104); Des.rosto(c, q[6], rr, Color.WHITE if a else Color(.12, .13, .25))
		Des.placa(c, Rect2(r.position.x - (r.size.y - 44) * .5 * Des.INC + 2, r.end.y - 44, r.size.x - 2, 44), Color(T, .80)); 
		if a: for k in 3: estrela(c, Vector2(r.get_center().x - 20 + (k - 1) * 36, r.end.y - 21), 14, k < Carreira.estrelas(cap, i))
		else: TelaGaragem.cadeado(c, Vector2(r.get_center().x - 20, r.end.y - 25), .9)
	var y := 424.0; Des.letreiro(c, Vector2(462, y + 18), E[0], 44, Des.OURO if ab else Color(.8, .82, .92), Des.VERM if ab else Color("#3a3d50")); var yy := y + 28.0
	for q in [["%s, %s, moto %s" % [MODO_TX[E[1]], Jogo.INFO[E[2]][0], Jogo.CLASSES[E[3]]], 24, 1.0], [E[5] if ab else "Ganhe ao menos uma estrela na etapa anterior." if Carreira.aberta(cap, 0) else "Vença o duelo do capítulo anterior.", 21, .92]]:
		for l: String in Des.linhas(Des.g(), q[0], q[1], 385): yy += 26.0; Des.texto(c, Des.g(), Vector2(462 - (yy - y) * .13, yy), l, q[1], Color(1, 1, 1, q[2]), {ow = 8})      # quebra antes do painel do prêmio
	y = minf(yy - 90.0, y + 44.0)
	var gx := 434.0; var g := Carreira.metas(cap, et)
	for i in g.size(): for k in 3: if k < g[i][0]: estrela(c, Vector2(gx + k * 26, y + 124 + i * 34), 10, true)
	for i in g.size(): Des.texto(c, Des.g(), Vector2(gx + 84, y + 131 + i * 34), g[i][1], 21, Color.WHITE, {ow = 7})
	# prêmio do capítulo
	var pre := Carreira.premios(cap); var n := pre.size(); var lp := 370.0 if n == 1 else 212.0
	for i in n:
		var pr: String = pre[i]; var tem := Carreira.tem(pr); var rp := Rect2(z.x - 420 + (0.0 if n == 1 else -56.0 + i * (lp + 14)), 462, lp, 108); Des.quadro(c, rp, Color("#33429c"), Des.NOITE, Des.OURO if tem else Color(1, 1, 1, .55), 2.5); var ri := Rect2(rp.position + Vector2(18, 6), Vector2(100, 96) if n == 1 else Vector2(78, 96)); Des.placa(c, ri, Color(T, .5))
		if pr.begins_with("pil_"): Des.rosto(c, pr.trim_prefix("pil_"), ri, Color.WHITE if tem else Color(.10, .11, .22))
		else: TelaGaragem.icone(c, pr, ri.grow(-4), Color.WHITE if tem else Color(.25, .27, .4))
		var tx := ri.size.x + (36 if n == 1 else 26); var tam := 26 if n == 1 else 20; Des.texto(c, Des.g(), rp.position + Vector2(tx, 34 if n == 1 else 28), "Liberado" if tem else "O duelo libera" if n == 1 else "Prêmio", 19 if n == 1 else 16, Des.OURO, {ow = 6}); var ls := Des.linhas(Des.t(), Carreira.nome(pr), tam, lp - tx - 14)
		for k in ls.size(): Des.texto(c, Des.t(), rp.position + Vector2(tx - 6 - k * 5, (64 if n == 1 else 52) + k * (tam + 2)), ls[k], tam, Color.WHITE, {ow = 9 if n == 1 else 7, inc = .12})
	Des.texto(c, Des.g(), Vector2(z.x * .5, 702), "Cima e baixo trocam de capítulo, esquerda e direita de etapa, Enter corre.", 20, Color(1, 1, 1, .88), {al = 1, ow = 7})
func _des_vivo() -> void:
	if size.x < 100: return
	var ab := Carreira.aberta(cap, et); var p := .5 + .5 * sin(_t * 4.6); var rc := _r_ok().grow(p * 3.0); Des.quadro(_viv, rc, Des.VERM.lightened(.08) if ab else Color("#6b6f86"), Des.BRASA if ab else Color("#3a3d50"), Color.WHITE.lerp(Des.OURO, p) if ab else Color(1, 1, 1, .6), 4.0); Des.reticula(_viv, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30 if ab else .1)); Des.texto(_viv, Des.t(), rc.get_center() + Vector2(0, 17), "Correr!" if ab else "Trancado", 48 if ab else 42, Color.WHITE, {al = 1, ow = 14, inc = .14})
