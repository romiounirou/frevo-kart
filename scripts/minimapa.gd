extends Control
## Minimapa com as ruas e a água reais, girando com o jogador.
var corrida: Node
var eu: Kart
var mundo: Control
var esc := .42
func _ready() -> void:
	clip_contents = true; mundo = Control.new(); mundo.mouse_filter = MOUSE_FILTER_IGNORE; add_child(mundo); mundo.draw.connect(_des_mundo); var c := Control.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(_marcas.bind(c)); set_meta("m", c)
var _ng := 0; var _anc := Vector2.INF   # centro da janela já desenhada
const JAN := 520.0         # meia largura da janela, em metros
## Só desenha o que está perto do jogador: um item do tamanho da cidade inteira é descartado pelo Godot.
func _des_mundo() -> void:
	if _anc == Vector2.INF: return
	var p: Pista = corrida.pista; var jan := PackedVector2Array([_anc + Vector2(-JAN, -JAN), _anc + Vector2(JAN, -JAN), _anc + Vector2(JAN, JAN), _anc + Vector2(-JAN, JAN)])
	for a in p.J.agua: _pol(a, jan, Color("#3aa0dc"))
	for a in p.J.ilhas: _pol(a, jan, Color("#1b4a8f"))
	for r in p.J.mapa:
		var q := PackedVector2Array(); var perto := false
		for v in r: var w := Vector2(v[0], v[1]) - _anc; q.append(w); perto = perto or (absf(w.x) < JAN and absf(w.y) < JAN)
		if perto and q.size() > 1: mundo.draw_polyline(q, Color(1, 1, 1, .30), 5.0)
	var t := PackedVector2Array(); var T := []; var n := p.pts.size()
	for i in range(0, n + (4 if p.fechado else 0), 4):
		var v: Vector3 = p.pts[i % n if p.fechado else i]; var w := Vector2(v.x, v.z) - _anc
		if absf(w.x) < JAN * 1.1 and absf(w.y) < JAN * 1.1: t.append(w)
		else:
			if t.size() > 1: T.append(t)
			t = PackedVector2Array()
	if t.size() > 1: T.append(t)
	if p.mundo:      # mundo aberto: todas as ruas valem o mesmo
		for q in p.mundo.nomes:
			var w := PackedVector2Array(); for v in q[1]: w.append(v - _anc)
			if w.size() > 1 and minf(w[0].length(), w[-1].length()) < JAN * 1.2: mundo.draw_polyline(w, Color.WHITE, 10.0, true)
		var li := PackedVector2Array(); for v in p.mundo.vivo.resta_gps(): li.append(v - _anc)
		if li.size() > 1: mundo.draw_polyline(li, Color("#0b1c40"), 13.0, true); mundo.draw_polyline(li, Color("#ffb400"), 9.0, true)
		return
	for q in T: mundo.draw_polyline(q, Color("#0b1c40"), 21.0)
	for q in T: mundo.draw_polyline(q, Color.WHITE, 13.0)
	var l := p.base_em(p.enrola(p.J.largada)); var a := Vector2(l.origin.x, l.origin.z) - _anc; var r2 := Vector2(l.basis.x.x, l.basis.x.z) * 13
	if a.length() < JAN: mundo.draw_line(a - r2, a + r2, Visual.VM, 7.0)
func _pol(a: Array, jan: PackedVector2Array, c: Color) -> void:
	var q := PackedVector2Array()
	for v in a: q.append(Vector2(v[0], v[1]))
	if q.size() < 4: return
	if q[0] == q[-1]: q.remove_at(q.size() - 1)
	for z in Geometry2D.intersect_polygons(q, jan):
		if Geometry2D.is_polygon_clockwise(z): continue
		for i in z.size(): z[i] -= _anc
		if Geometry2D.triangulate_polygon(z).size(): mundo.draw_colored_polygon(z, c)
func _na_tela(o: Vector3) -> Vector2: return mundo.position + ((Vector2(o.x, o.z) - _anc) * esc).rotated(mundo.rotation)
func _process(_d: float) -> void:
	var e: Kart = eu; var o3 := e.get_global_transform_interpolated().origin; var o := Vector2(o3.x, o3.z)
	var ng: int = corrida.pista.mundo.vivo.gps.size() * 7 + int(corrida.pista.mundo.vivo._gps_i) / 6 if corrida.pista.mundo else 0
	if _anc == Vector2.INF or o.distance_to(_anc) > 110.0 or ng != _ng: _ng = ng; _anc = o; mundo.queue_redraw()
	mundo.scale = Vector2.ONE * esc; mundo.rotation = e.mov if not e.fim else mundo.rotation; mundo.position = size * Vector2(.5, .62) - ((o - _anc) * esc).rotated(mundo.rotation); get_meta("m").queue_redraw()
func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color("#1b4a8f"))
func _marcas(c: Control) -> void:
	for k: Kart in corrida.karts:
		if k == eu or k.fora_jogo: continue
		var o := k.get_global_transform_interpolated().origin; var q := _na_tela(o); if k.pessoa: c.draw_circle(q, 10.0, Color("#0b1c40")); c.draw_circle(q, 8.4, Color.WHITE)      # gente ganha um anel branco
		c.draw_circle(q, 6.5, Color("#0b1c40")); c.draw_circle(q, 5, cor(k.id))
	if corrida.pista.mundo: _des_livre(c)
	var m := size * Vector2(.5, .62); c.draw_colored_polygon([m + Vector2(0, -12), m + Vector2(9, 9), m + Vector2(0, 4), m + Vector2(-9, 9)], Visual.VM); c.draw_polyline([m + Vector2(0, -12), m + Vector2(9, 9), m + Vector2(0, 4), m + Vector2(-9, 9), m + Vector2(0, -12)], Color.WHITE, 2, true); c.draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 5)
## entregas em azul, destino em amarelo, passagem em rosa, pontos famosos ainda não vistos em branco; o que está longe fica preso na borda
func _des_livre(c: Control) -> void:
	var mu: Mundo = corrida.pista.mundo; var P := [[mu.passagem, Color("#ff4fa0"), 7.0]]
	var g := Mundo.guardado(corrida.pista.id)
	for i in mu.vivo.V.rampas.size(): if not g.saltos.has(str(i)): P.append([Vector3(mu.vivo.V.rampas[i][0], 0, mu.vivo.V.rampas[i][1]), Color("#ff8a2a"), 4.5, 1])
	for i in mu.vivo.V.rodas.size(): if not g.rodas.has(str(i)): P.append([Vector3(mu.vivo.V.rodas[i][0], 0, mu.vivo.V.rodas[i][1]), Color("#c04cf0"), 4.5, 1])
	if mu.vivo.racha.get("fase", "procura") != "procura": P.append([mu.vivo.racha.alvo, Color("#ffd21a"), 8.5])
	elif mu.entrega.is_empty(): for i in mu._ords: P.append([mu.ent(i), Color("#35c8ff"), 6.5])
	else: P.append([mu.destino, Color("#ffd21a"), 8.5])
	for q in corrida.pista.J.marcos: if not corrida.vistos.has(q.nome): P.append([Vector3(q.x, 0, q.z), Color.WHITE, 5.0])
	for q in P:
		var v := _na_tela(q[0]) - size * .5
		if q.size() > 3 and v.length() > size.x * .5: continue      # rampas e rodas só aparecem dentro do círculo
		v = v.limit_length(size.x * .5 - 9.0) + size * .5; c.draw_circle(v, q[2] + 2.0, Color("#0b1c40")); c.draw_circle(v, q[2], q[1])
static func cor(id: String) -> Color: return {"passinho": Color("#ff2f92"), "governo": Color("#1747a6"), "passista": Color("#e4262c"), "amandinha": Color("#f08fb0"), "mel": Color("#e8c48a"), "capivara": Color("#2f8f6b"), "maestro": Color("#4a6fe0"), "boi": Color("#d6249a"), "cangaceira": Color("#c98d4a"), "caboclo": Color("#1f64d6"), "boneco": Color("#1c9a55"), "ursa": Color("#a4653a"), "galo": Color("#ffc713"), "tubarao": Color("#7fb2d6"), "caranguejo": Color("#ff6a3d"), "papangu": Color("#a94be0"), "quackbo": Color("#7f9150"), "sahur": Color("#c98a52")}[id]
