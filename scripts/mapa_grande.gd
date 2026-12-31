class_name MapaGrande extends Control
## O mapa do bairro inteiro, aberto na pausa ou direto com a tecla M: ruas e prédios de verdade, o que já se achou, a linha até o destino e a viagem até os lugares visitados.
signal fechou
var c: Node; var m: Mundo; var _tx: ImageTexture; var _r := Rect2(); var _e := 1.0; var _t := 0.0; var _lug := []; var sel := 0; var _nomes := []; var _qf := -1
const COR := [Color("#e9eefc"), Color("#8fa6dd"), Color("#4fae6a"), Color("#a9b8e2"), Color("#8fa6dd"), Color("#2f8fd6")]
func _init(corrida: Node) -> void: c = corrida; m = c.pista.mundo
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); process_mode = PROCESS_MODE_ALWAYS; focus_mode = FOCUS_ALL; mouse_filter = MOUSE_FILTER_STOP; _qf = Engine.get_process_frames(); _tx = _pinta(); _lug = m.p.J.marcos.filter(func(q): return Mundo.guardado(m.p.id).lugares.has(q.nome)); _escolhe_nomes(); sel = -1; grab_focus.call_deferred()
static var _guarda := {}
## o próprio mapa de colisão vira desenho: rua clara, calçada azulada, praça verde, prédio escuro
func _pinta() -> ImageTexture:
	if _guarda.get("id", "") == m.p.id: return _guarda.tx
	var w := m.L / 2; var h := m.A / 2; var b := PackedByteArray(); b.resize(w * h * 3); var cs := []; for q in COR: cs.append([q.r8, q.g8, q.b8])
	var ilha: bool = m.p.id == "recife_antigo"      # em volta da ilha é água; em volta do 13 de Maio, o resto da cidade
	for j in h:
		var k := j * 2 * m.L * 3; var o := j * w * 3
		for i in w:
			var d := m.m[k]; var t := m.m[k + 1] & 15; var q: Array = cs[t if t < 6 else 0]
			if d < 126: q = [34, 58, 134] if t != 5 else cs[5] if ilha else [23, 40, 104]
			b[o] = q[0]; b[o + 1] = q[1]; b[o + 2] = q[2]; o += 3; k += 6
	var tx := ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGB8, b)); _guarda = {"id": m.p.id, "tx": tx}; return tx
## só as ruas compridas levam nome, cada uma no seu trecho mais longo
func _escolhe_nomes() -> void:
	var g := {}
	for q in m.nomes:
		var l: PackedVector2Array = q[1]; var x: Dictionary = g.get(q[0], {"n": q[0], "l": 0.0, "d": 0.0, "o": Vector2.ZERO, "a": 0.0})
		for i in l.size() - 1:
			var d := l[i].distance_to(l[i + 1]); x.l += d
			if d > x.d: x.d = d; x.o = (l[i] + l[i + 1]) * .5; x.a = (l[i + 1] - l[i]).angle()
		g[q[0]] = x
	_nomes = g.values(); _nomes.sort_custom(func(a, b): return a.l > b.l)
func _em(o: Vector2) -> Vector2: return _r.position + (o - Vector2(m.x0, m.z0)) * _e
func _process(d: float) -> void:
	_t += d; queue_redraw(); if _qf == Engine.get_process_frames(): return
	if Input.is_action_just_pressed("pausa") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("mapa"): _fecha()
	elif _lug.size() and (Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_down")): sel = (sel + 1) % _lug.size(); Som.toca("clique", 1.1, -10.0)
	elif _lug.size() and (Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_up")): sel = posmod(maxi(sel, 0) - 1, _lug.size()); Som.toca("clique", 1.1, -10.0)
	elif sel >= 0 and Input.is_action_just_pressed("ui_accept"): _viaja()
func _fecha() -> void: accept_event(); fechou.emit()
func _viaja() -> void:
	if not m.vivo.racha.is_empty() or not m.entrega.is_empty() or m._agua > 0.0: Som.toca("clique", .6, -4.0); return
	var q: Dictionary = _lug[sel]; m.na_rua(c.eu, Vector3(q.x, 0, q.z)); Som.toca("turbo", 1.0, -6.0); fechou.emit()
func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if _bx(0).has_point(e.position): _fecha(); return
	if sel >= 0 and _bx(1).has_point(e.position): _viaja(); return
	for i in _lug.size(): if _em(Vector2(_lug[i].x, _lug[i].z)).distance_to(e.position) < 26.0: sel = i; Som.toca("clique", 1.1, -10.0)
func _bx(i: int) -> Rect2: return Rect2(size.x - 330, size.y - 78 - i * 66, 290, 54)
func _ponto(o: Vector2, r: float, cor: Color, cheio := true) -> void:
	Des.disco(self, o + Vector2(1, 2), r + 2.5, Color(Des.TINTA, .5)); Des.disco(self, o, r + 2.0, Des.TINTA)
	if cheio: Des.disco(self, o, r, cor)
	else: Des.anel(self, o, r - 1.0, 2.5, cor)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101f5c")); Des.reticula(self, Rect2(Vector2.ZERO, size), Color(1, 1, 1, .03)); var g := Mundo.guardado(m.p.id)
	var livre := Rect2(28, 84, size.x - 400, size.y - 108); _e = minf(livre.size.x / (m.L * m.res), livre.size.y / (m.A * m.res)); var z := Vector2(m.L, m.A) * m.res * _e; _r = Rect2(livre.position + (livre.size - z) * .5, z)
	draw_rect(_r.grow(6), Des.TINTA); draw_texture_rect(_tx, _r, false); draw_rect(_r.grow(3), Color.WHITE, false, 4.0)
	var li := PackedVector2Array(); for v in m.vivo.resta_gps(): li.append(_em(v))
	if li.size() > 1: draw_polyline(li, Des.TINTA, 9.0, true); draw_polyline(li, Des.OURO, 5.0, true)
	for i in m.vivo.V.rodas.size(): var q: Array = m.vivo.V.rodas[i]; _ponto(_em(Vector2(q[0], q[1])), 6.0, Color("#c04cf0"), g.rodas.has(str(i)))
	for i in m.vivo.V.rampas.size(): var q: Array = m.vivo.V.rampas[i]; _ponto(_em(Vector2(q[0], q[1])), 6.0, Color("#ff8a2a"), g.saltos.has(str(i)))
	for i in m.J.sombrinhas.size(): if g.sombrinhas.has(str(i)): _ponto(_em(Vector2(m.J.sombrinhas[i][0], m.J.sombrinhas[i][1])), 6.0, Color("#ff5fa2"))
	if m.entrega.is_empty() and m.vivo.racha.is_empty(): for i in m.J.entregas.size(): _ponto(_em(Vector2(m.J.entregas[i][0], m.J.entregas[i][1])), 6.0, Color("#35c8ff"))
	elif m._farol.visible: _ponto(_em(Vector2(m._farol.position.x, m._farol.position.z)), 9.0 + sin(_t * 6.0) * 1.5, Des.OURO)
	var ps := []      # nomes que não se atropelam
	for q in _nomes:
		var tam := 15; var w := Des.larg(Des.g(), q.n, tam); if q.l * _e < w * .8 or ps.size() > 22: continue
		var o := _em(q.o); if ps.any(func(x): return absf(x[0].y - o.y) < 20.0 and absf(x[0].x - o.x) < (x[1] + w) * .5 + 8.0): continue
		var a: float = q.a; if a > PI * .5: a -= PI
		if a < -PI * .5: a += PI
		if absf(a) > 1.0: a = 0.0 if q.d * _e < w * .6 else a
		ps.append([o, w * maxf(.35, absf(cos(a)))]); Des.texto(self, Des.g(), o, q.n, tam, Color.WHITE, {al = 1, ow = 6, giro = a, dy = 5.0})
	for q in m.p.J.marcos:
		var o := _em(Vector2(q.x, q.z)); var ja: bool = g.lugares.has(q.nome); var on: bool = sel >= 0 and _lug[sel].nome == q.nome; var P := PackedVector2Array(); var rr := 15.0 if on else 11.0
		for i in 10: P.append(o + Vector2.from_angle(-PI * .5 + i * PI / 5.0) * (rr if i % 2 == 0 else rr * .48))
		var B := P.duplicate(); B.append(P[0]); draw_polyline(B, Des.TINTA, 6.0, true); draw_colored_polygon(P, Des.OURO if ja else Color("#c9d4f2"))
		if on or not ja: Des.texto(self, Des.g(), o + Vector2(0, -16), q.nome if ja else "?", 19 if on else 17, Des.OURO if on else Color.WHITE, {al = 1, ow = 8})
	_ponto(_em(Vector2(m.passagem.x, m.passagem.z)), 8.0, Color("#ff2f8f")); Des.texto(self, Des.g(), _em(Vector2(m.passagem.x, m.passagem.z)) + Vector2(0, 26), "Passagem: %s" % m.J.vizinho_nome, 16, Color.WHITE, {al = 1, ow = 7})
	for n in m.vivo.gente: var o3: Vector3 = n.k.global_position; var o := _em(Vector2(o3.x, o3.z)); Des.rosto(self, n.k.id, Rect2(o - Vector2(15, 13), Vector2(30, 26)))
	var e: Kart = c.eu; var me := _em(Vector2(e.global_position.x, e.global_position.z)); var S := PackedVector2Array(); Des.disco(self, me, 18.0 + sin(_t * 5.0) * 3.0, Color(1, 1, 1, .28))
	for q in [Vector2(0, -15), Vector2(11, 11), Vector2(0, 5), Vector2(-11, 11)]: S.append(me + q.rotated(-e.yaw))
	var S2 := S.duplicate(); S2.append(S[0]); draw_polyline(S2, Color.WHITE, 7.0, true); draw_colored_polygon(S, Des.VERM)
	# título, placar do bairro e legenda
	Des.letreiro(self, Vector2(34, 60), "Recife Antigo" if m.p.id == "recife_antigo" else String(Jogo.INFO[m.p.id][0]), 46, Des.OURO, Des.VERM); var x := size.x - 340.0; var y := 118.0; Des.letreiro(self, Vector2(x, 66), "%d%%" % Mundo.porcento(m.p.id), 54, Color.WHITE, Des.AZUL); Des.texto(self, Des.g(), Vector2(x + 26 + Des.larg(Des.t(), "%d%%" % Mundo.porcento(m.p.id), 54), 62), "do bairro", 22, Color.WHITE, {ow = 7})
	var cs := [Color("#ff5fa2"), Des.OURO, Color("#ff8a2a"), Color("#c04cf0"), Color("#35c8ff"), Des.VERM]; var i2 := 0
	for q in Mundo.contas(m.p.id):
		var f := float(q[1]) / float(q[2]); _ponto(Vector2(x + 10, y - 7), 7.0, cs[i2]); Des.texto(self, Des.g(), Vector2(x + 30, y), q[0], 21, Color.WHITE, {ow = 6}); Des.texto(self, Des.g(), Vector2(x + 300, y), "%d de %d" % [q[1], q[2]], 21, Des.OURO if f >= 1.0 else Color.WHITE, {al = 2, ow = 6})
		draw_rect(Rect2(x + 30, y + 8, 270, 7), Color(1, 1, 1, .16)); draw_rect(Rect2(x + 30, y + 8, 270 * f, 7), cs[i2]); y += 45.0; i2 += 1
	for s in Des.linhas(Des.g(), "Escolha uma estrela para ir até lá." if _lug.size() else "Passe perto dos lugares famosos para poder voltar a eles pelo mapa.", 18, 300.0): Des.texto(self, Des.g(), Vector2(x, y + 8), s, 18, Color(1, 1, 1, .85), {ow = 5}); y += 23.0
	if sel >= 0:
		var pode: bool = m.vivo.racha.is_empty() and m.entrega.is_empty(); var b := _bx(1); Des.quadro(self, b, Des.OURO if pode else Color("#6b6f86"), Des.BRASA if pode else Color("#3c3f52"), Color.WHITE, 3.0); Des.texto(self, Des.t(), b.get_center() + Vector2(0, 10), "Ir até lá" if pode else "Termine antes", 28, Color.WHITE, {al = 1, ow = 9}); Des.texto(self, Des.g(), b.position + Vector2(b.size.x * .5, -10), _lug[sel].nome, 20, Des.OURO, {al = 1, ow = 6})
	var v := _bx(0); Des.quadro(self, v, Color("#3a62d8"), Color("#1c3488"), Color.WHITE, 3.0); Des.texto(self, Des.t(), v.get_center() + Vector2(0, 10), "Voltar", 28, Color.WHITE, {al = 1, ow = 9})
