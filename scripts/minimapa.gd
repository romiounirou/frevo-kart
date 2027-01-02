extends Control
## Minimapa com as ruas e a água reais, girando com o jogador.
## O bairro é desenhado uma vez só, numa imagem à parte; a cada quadro um único retângulo gira, recorta em círculo e mostra o pedaço certo. Antes eram perto de duzentos desenhos por quadro e uma cópia da tela só para o recorte.
var corrida: Node
var eu: Kart
var esc := .42
const JAN := 520.0         # meia largura da janela, em metros
var _sv: SubViewport; var _tudo: Node2D; var _rota: Node2D; var _mat: ShaderMaterial; var _mk: Control; var _gi := 0.0
var _ng := 0; var _anc := Vector2.INF   # centro da janela já desenhada
func _ready() -> void:
	var l := 1024 if Jogo.avancado() else 768; _sv = SubViewport.new(); _sv.size = Vector2i(l, l); _sv.disable_3d = true; _sv.gui_disable_input = true; _sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_sv)
	_tudo = Node2D.new(); _sv.add_child(_tudo); _tudo.draw.connect(_des_mundo); _rota = Node2D.new(); _sv.add_child(_rota); _rota.draw.connect(_des_rota)
	var t := TextureRect.new(); t.texture = _sv.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.set_anchors_and_offsets_preset(PRESET_FULL_RECT); t.mouse_filter = MOUSE_FILTER_IGNORE; _mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/mapa_redondo.gdshader"); t.material = _mat; add_child(t)
	if corrida.pista.mundo is MundoCidade: corrida.pista.mundo.mudou_ruas.connect(func(): _tudo.queue_redraw(); _anc = Vector2.INF)
	_mk = Control.new(); _mk.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _mk.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_mk); _mk.draw.connect(_marcas.bind(_mk))
## Tudo o que não muda durante a corrida, em metros: água, ilhas, ruas e o traçado.
func _des_mundo() -> void:
	var p: Pista = corrida.pista; if p.mundo is MundoCidade: _des_cidade(p.mundo); return
	var cx := Rect2(p.pts[0].x, p.pts[0].z, 0, 0)
	for v in p.pts: cx = cx.expand(Vector2(v.x, v.z))
	cx = cx.grow(JAN * 2.5); _tudo.draw_rect(cx, Color("#1b4a8f"))
	for a in p.J.agua: _pol(a, cx, Color("#3aa0dc"))
	for a in p.J.ilhas: _pol(a, cx, Color("#1b4a8f"))
	var ru := PackedVector2Array()
	for r in p.J.mapa: for i in range(1, r.size()): ru.append(Vector2(r[i - 1][0], r[i - 1][1])); ru.append(Vector2(r[i][0], r[i][1]))
	if ru.size(): _tudo.draw_multiline(ru, Color("#5f80b1"), 5.0)
	if p.mundo:      # mundo aberto: todas as ruas valem o mesmo
		for q in p.mundo.nomes: if q[1].size() > 1: _tudo.draw_polyline(PackedVector2Array(q[1]), Color.WHITE, 10.0, true)
		return
	var t := PackedVector2Array(); var n := p.pts.size()
	for i in range(0, n + (4 if p.fechado else 0), 4): var v: Vector3 = p.pts[i % n if p.fechado else i]; t.append(Vector2(v.x, v.z))
	_tudo.draw_polyline(t, Color("#0b1c40"), 21.0, true); _tudo.draw_polyline(t, Color.WHITE, 13.0, true)
	var l := p.base_em(p.enrola(p.J.largada)); var a := Vector2(l.origin.x, l.origin.z); var r2 := Vector2(l.basis.x.x, l.basis.x.z) * 13; _tudo.draw_line(a - r2, a + r2, Visual.VM, 7.0, true)
## Na cidade inteira entram só as ruas e a água de perto; o desenho se refaz quando a pessoa anda.
func _des_cidade(mu: MundoCidade) -> void:
	_tudo.draw_rect(Rect2(mu.meio_ruas - Vector2.ONE * 1400.0, Vector2.ONE * 2800.0), Color("#1b4a8f")); if mu.agua_mapa: _tudo.draw_mesh(mu.agua_mapa, null, Transform2D.IDENTITY, Color("#3aa0dc"))
	for k in [2, 1, 0]: if mu.ruas_mapa[k].size(): _tudo.draw_multiline(mu.ruas_mapa[k], [Color.WHITE, Color("#dbe5fa"), Color("#8ea9d6")][k], [14.0, 9.0, 5.0][k])
func _des_rota() -> void:
	if corrida.pista.mundo == null: return
	var li := PackedVector2Array(corrida.pista.mundo.vivo.resta_gps()); if li.size() > 1: _rota.draw_polyline(li, Color("#0b1c40"), 13.0, true); _rota.draw_polyline(li, Color("#ffb400"), 9.0, true)
func _pol(a: Array, cx: Rect2, c: Color) -> void:
	var q := PackedVector2Array()
	for v in a: q.append(Vector2(v[0], v[1]))
	if q.size() < 4: return
	if q[0] == q[-1]: q.remove_at(q.size() - 1)
	for z in Geometry2D.intersect_polygons(q, PackedVector2Array([cx.position, Vector2(cx.end.x, cx.position.y), cx.end, Vector2(cx.position.x, cx.end.y)])):
		if not Geometry2D.is_polygon_clockwise(z) and Geometry2D.triangulate_polygon(z).size(): _tudo.draw_colored_polygon(z, c)
func _na_tela(o: Vector3) -> Vector2: return size * Vector2(.5, .62) + ((Vector2(o.x, o.z) - _meu) * esc).rotated(_gi)
var _meu := Vector2.ZERO; var viz := [null, null]
func _process(_d: float) -> void:
	if not is_visible_in_tree(): return
	var e: Kart = eu; var o3 := e.get_global_transform_interpolated().origin; _meu = Vector2(o3.x, o3.z); var mu = corrida.pista.mundo; var ng: int = mu.vivo.gps.size() * 7 + int(mu.vivo._gps_i) / 6 if mu else 0
	if _anc == Vector2.INF or _meu.distance_to(_anc) > 220.0 or ng != _ng:      # a imagem cobre 520 m para cada lado; o que se vê vai até 271 m
		if ng != _ng: _ng = ng; _rota.queue_redraw()
		_anc = _meu; var k := _sv.size.x / (JAN * 2.0); _sv.canvas_transform = Transform2D(Vector2(k, 0), Vector2(0, k), (Vector2(JAN, JAN) - _anc) * k); _sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not e.fim: _gi = e.mov
	_mat.set_shader_parameter("centro", (_meu - _anc) / (JAN * 2.0) + Vector2(.5, .5)); _mat.set_shader_parameter("giro", Vector2.from_angle(_gi)); _mat.set_shader_parameter("passo", size.x / (esc * JAN * 2.0)); _mk.queue_redraw()
func _marcas(c: Control) -> void:
	var r := size.x * .5 - 5.0; var o0 := size * .5
	for k: Kart in corrida.karts:
		if k == eu or k.fora_jogo: continue
		var q := _na_tela(k.get_global_transform_interpolated().origin); if q.distance_to(o0) > r: continue      # fora do círculo
		if k == viz[0] or k == viz[1]: Des.disco(c, q, 11.0, Color("#0b1c40")); Des.disco(c, q, 9.4, Color("#5f94ff") if k == viz[0] else Color("#ff5d6c"))      # quem está logo à frente, em azul; logo atrás, em vermelho
		elif k.pessoa: Des.disco(c, q, 10.0, Color("#0b1c40")); Des.disco(c, q, 8.4, Color.WHITE)      # gente ganha um anel branco
		Des.disco(c, q, 6.5, Color("#0b1c40")); Des.disco(c, q, 5, cor(k.id))
	if corrida.pista.mundo: _des_livre(c)
	var m := size * Vector2(.5, .62); Des.tri(c, PackedVector2Array([m + Vector2(0, -15.5), m + Vector2(12, 12), m + Vector2(0, 6.4), m + Vector2(-12, 12)]), Color.WHITE); Des.tri(c, PackedVector2Array([m + Vector2(0, -12), m + Vector2(9, 9), m + Vector2(0, 4), m + Vector2(-9, 9)]), Visual.VM)
## entregas em azul, destino em amarelo, passagem em rosa, pontos famosos ainda não vistos em branco; o que está longe fica preso na borda
var _borda := {}; var _tb := 0      # na cidade inteira, só os três lugares mais perto ficam presos na borda
func _des_livre(c: Control) -> void:
	var mu: Mundo = corrida.pista.mundo; var P := []; var g := Mundo.guardado(corrida.pista.id); var inteira := mu is MundoCidade; var ja: Dictionary = g.lugares if inteira else corrida.vistos; _tb -= 1
	if inteira and _tb <= 0:
		_tb = 30; var l := []; for q in corrida.pista.J.marcos: if not ja.has(q.nome): l.append([Vector2(q.x, q.z).distance_squared_to(_meu), q.nome])
		l.sort_custom(func(a, b): return a[0] < b[0]); _borda = {}; for e in l.slice(0, 3): _borda[e[1]] = true
	for q in corrida.pista.J.marcos:      # os lugares vêm antes, por baixo de tudo o que mostra para onde ir
		if ja.has(q.nome): continue
		P.append([Vector3(q.x, 0, q.z), Color.WHITE, 5.0] if not inteira or _borda.has(q.nome) else [Vector3(q.x, 0, q.z), Color.WHITE, 5.0, 1])
	if mu.passagem != Vector3.INF: P.append([mu.passagem, Color("#ff4fa0"), 7.0])
	for i in mu.vivo.V.rampas.size(): if not g.saltos.has(str(i)): P.append([Vector3(mu.vivo.V.rampas[i][0], 0, mu.vivo.V.rampas[i][1]), Color("#ff8a2a"), 4.5, 1])
	for i in mu.vivo.V.rodas.size(): if not g.rodas.has(str(i)): P.append([Vector3(mu.vivo.V.rodas[i][0], 0, mu.vivo.V.rodas[i][1]), Color("#c04cf0"), 4.5, 1])
	if mu.vivo.racha.get("fase", "procura") != "procura": P.append([mu.vivo.racha.alvo, Color("#ffd21a"), 8.5])
	elif mu.oferece(): for i in mu._ords: if mu.ent(i) != Vector3.INF: P.append([mu.ent(i), Color("#35c8ff"), 6.5])
	if mu.destino != Vector3.INF and mu.vivo.racha.get("fase", "procura") == "procura": P.append([mu.destino, Color("#ffd21a"), 8.5])
	for q in P:
		var v := _na_tela(q[0]) - size * .5
		if q.size() > 3 and v.length() > size.x * .5: continue      # rampas, rodas e lugares distantes só aparecem dentro do círculo
		v = v.limit_length(size.x * .5 - 9.0) + size * .5; Des.disco(c, v, q[2] + 2.0, Color("#0b1c40")); Des.disco(c, v, q[2], q[1])
static func cor(id: String) -> Color: return {"passinho": Color("#ff2f92"), "governo": Color("#1747a6"), "passista": Color("#e4262c"), "amandinha": Color("#f08fb0"), "mel": Color("#e8c48a"), "capivara": Color("#2f8f6b"), "maestro": Color("#4a6fe0"), "boi": Color("#d6249a"), "cangaceira": Color("#c98d4a"), "caboclo": Color("#1f64d6"), "boneco": Color("#1c9a55"), "ursa": Color("#a4653a"), "galo": Color("#ffc713"), "tubarao": Color("#7fb2d6"), "caranguejo": Color("#ff6a3d"), "papangu": Color("#a94be0"), "quackbo": Color("#7f9150"), "sahur": Color("#c98a52")}[id]
