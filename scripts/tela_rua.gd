class_name TelaRua extends Control
## Corra na sua rua: o mapa da cidade inteira. Toque numa rua ou digite o nome dela; o jogo desenha uma volta só com ruas de verdade e ergue a pista ali.
signal correr
signal voltar
var sala := false      # escolhendo para a sala em rede: o modo é o da sala, e o botão grande só escolhe
const MODOS := ["rapida", "tempo", "eliminacao", "batalha", "moedas", "passeio"]
enum {MAPA, TRACADO, MODO, HORA, MOTO, CORRER}
var mapa: MapaCidade; var busca: LineEdit
var esc := {}                       # a rua escolhida: {t, rua, bairro, cidade}
var voltas := []; var qual := 0; var lista := []; var marcada := -1; var linha := MAPA
var aviso := ""; var _pensa := false; var _t := 0.0; var _ts := 0.0; var _indo := false
var _bas: Control; var _viv: Control; var _ass := []
var _fio: Thread; var _sinal := Semaphore.new(); var _trava := Mutex.new(); var _pedido := {}; var _resposta := []; var _fim := false
## Folha transparente por cima do mapa: segura o toque só onde há botão ou painel; no resto, quem recebe é o mapa.
class Folha extends Control:
	var dentro: Callable
	func _has_point(p: Vector2) -> bool: return dentro.call(p)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); clip_contents = true; focus_mode = FOCUS_ALL; mapa = MapaCidade.new(); mapa.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(mapa); mapa.tocou.connect(_tocou)
	var fo := Folha.new(); fo.dentro = _sobre; fo.gui_input.connect(_no_painel); _bas = fo; _viv = Control.new()
	for q in [[_bas, _des_base], [_viv, _des_vivo]]: var k: Control = q[0]; k.mouse_filter = MOUSE_FILTER_IGNORE; k.set_anchors_and_offsets_preset(PRESET_FULL_RECT); k.draw.connect(q[1]); add_child(k)
	_bas.mouse_filter = MOUSE_FILTER_STOP; busca = LineEdit.new(); busca.placeholder_text = "Digite o nome da sua rua"; busca.add_theme_font_override("font", Des.g()); busca.add_theme_font_size_override("font_size", 25); busca.add_theme_color_override("font_color", Color.WHITE); busca.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, .62)); busca.add_theme_color_override("caret_color", Des.OURO); busca.caret_blink = true; busca.max_length = 48; busca.clear_button_enabled = false; busca.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	for q in ["normal", "focus", "read_only"]: busca.add_theme_stylebox_override(q, StyleBoxEmpty.new())
	busca.position = Vector2(92, 82); busca.size = Vector2(334, 50); add_child(busca); busca.text_changed.connect(func(_x: String): _busca_ja = .10); busca.text_submitted.connect(func(_x: String): _abre(maxi(marcada, 0))); busca.gui_input.connect(_na_busca); busca.focus_entered.connect(func(): linha = MAPA; _mostra_lista())
	_fio = Thread.new(); _fio.start(_trabalha); _livre(); grab_focus.call_deferred()
	if Jogo.receita.has("onde"): _volta_para.call_deferred()
func _exit_tree() -> void:
	_fim = true; _sinal.post()
	if _fio and _fio.is_started(): _fio.wait_to_finish()
	_fio = null
## Ao voltar de uma corrida, o mapa abre na rua em que se correu.
func _volta_para() -> void:
	while not mapa.pronto():
		await get_tree().process_frame
		if not is_inside_tree(): return
	var r := mapa.c.perto(Jogo.receita.onde, 90.0); if r.size(): _escolhe(r[0])

# ---------------------------------------------------------------- em outra linha: a procura por nome e a da volta
func _trabalha() -> void:
	var c := Cidade.eu(); if c == null: return
	while not _fim:
		_sinal.wait(); if _fim: return
		_trava.lock(); var p := _pedido; _pedido = {}; _trava.unlock()
		if p.has("nome"): var r := c.acha_lugar(p.nome); r.append_array(c.acha(p.nome, 7 - r.size())); _trava.lock(); _resposta.append(["lista", p.nome, r]); _trava.unlock()
		if p.has("t"):
			var v := Tracado.new(c).acha(p.t)
			for q: Dictionary in v: q["linha"] = _pontos(c, q.arcos); q["sobe"] = _sobe(c, q.linha); q["famosos"] = c.famosos(q.linha)
			_trava.lock(); _resposta.append(["voltas", p.t, v]); _trava.unlock()
static func _pontos(c: Cidade, arcos: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for a: int in arcos:
		r.append_array(_sentido(c, a))
	if r.size() and not Tracado.new(c).aberta(arcos): r.append(r[0])
	return r
static func _sobe(c: Cidade, l: PackedVector2Array) -> float:
	var h := PackedFloat32Array(); for p in l: h.append(c.altura(p.x, p.y))
	if h.size() > 12: h = Tracado.borra(h, 1.5, l[0].distance_to(l[-1]) > 1.0)
	var a := INF; var b := -INF; for y in h: a = minf(a, y); b = maxf(b, y)
	return b - a
func _pede(k: String, v: Variant) -> void: _trava.lock(); _pedido[k] = v; _trava.unlock(); _sinal.post()
var _busca_ja := 0.0
func _recebe() -> void:
	_trava.lock(); var l := _resposta; _resposta = []; _trava.unlock()
	for e: Array in l:
		if e[0] == "lista":
			if e[1] == busca.text: lista = e[2]; marcada = 0 if lista.size() else -1; aviso = "" if lista.size() else "Não achei essa rua. Confira o nome ou toque nela no mapa."
		elif esc.get("t", -1) == e[1]:
			_pensa = false; voltas = e[2]; qual = 0; _ts = 0.0
			if voltas.is_empty(): aviso = "Não cabe uma corrida saindo dessa rua. Tente uma vizinha."; mapa.acende(PackedVector2Array(), PackedVector2Array(), Vector2.INF)
			else: aviso = ""; _acende(true); if not _com_dedo: linha = CORRER
	if l.size(): _ass = []

# ---------------------------------------------------------------- escolha
var _com_dedo := true
const SEM_RUA := "Não há rua nesse ponto. Toque mais perto de uma."
var _dura := 0.0      # quanto falta para esse aviso sumir e o painel voltar a contar do caminho
func _tocou(p: Vector2) -> void: _com_dedo = true; busca.release_focus(); grab_focus(); lista = []; _toca(p)
func _toca(p: Vector2) -> void:
	var c := mapa.c; if c == null: return
	if mapa.escala < .10: Som.toca("clique", 1.1, -10.0); mapa.voa(Rect2(p - Vector2(900, 900), Vector2(1800, 1800)), 1.0); aviso = ""; return      # de muito longe as ruas pequenas nem aparecem: o primeiro toque leva até o bairro
	var e := mapa.estrela(p)
	if e != "": _no_lugar(e); return
	var r := c.perto(p, clampf(80.0 / mapa.escala, 30.0, 420.0)); if r.is_empty(): Som.toca("clique", .6, -12.0); aviso = SEM_RUA; _dura = 4.0; return
	_escolhe(r[0])
## Tocar numa estrela escolhe a rua em que fica aquele ponto famoso.
func _no_lugar(k: String) -> void:
	var c := mapa.c; var t := c.rua_de(k); if t < 0: return
	var p := Vector2(c.marcos[k].x, c.marcos[k].z); mapa.voa(Rect2(p - Vector2(260, 260), Vector2(520, 520))); _escolhe(t)
func _escolhe(t: int) -> void:
	var c := mapa.c; Som.toca("clique", 1.25, -8.0); esc = {"t": t, "rua": c.rua(t) if c.rua(t) != "" else "Ruas de " + (c.bairro(t) if c.bairro(t) != "" else c.municipio(t)), "bairro": c.bairro(t), "cidade": c.municipio(t)}; _pensa = true; aviso = ""; voltas = []; lista = []; _ts = 0.0; _ass = []; mapa.acende(PackedVector2Array(), c.linha(t), c.meio(t)); _livre(); _pede("t", t)
## O pedaço da volta que fica na rua escolhida.
static func minha(c: Cidade, q: Dictionary) -> PackedVector2Array:
	var r := PackedVector2Array(); var l: Array = q.arcos; var n := l.size(); var e := func(a: int) -> bool: return (q.nome and c.nome_de[a >> 1] == q.nome) or a >> 1 == q.get("t", -1)
	var i0 := 0
	if not Tracado.new(c).aberta(l): while i0 < n and e.call(l[i0]): i0 += 1      # começa a olhar fora dela, para não partir em dois o que passa pela emenda
	var melhor := 0.0; var m := 0.0; var p := PackedVector2Array()
	for k in range(i0 % n, i0 % n + n + 1):
		var a: int = l[k % n]
		if e.call(a) and k < i0 % n + n: p.append_array(_sentido(c, a)); m += c.comp[a >> 1]
		elif p.size():
			if m > melhor: melhor = m; r = p
			p = PackedVector2Array(); m = 0.0
	return r
static func _sentido(c: Cidade, a: int) -> PackedVector2Array:
	var l := c.linha(a >> 1); if a & 1: l.reverse()
	return l
func _acende(voa := false) -> void:
	var c := mapa.c; var v: Dictionary = voltas[qual]; var nm := c.nome_de[esc.t]; var r := minha(c, {"arcos": v.arcos, "nome": nm, "t": esc.t})
	mapa.acende(v.linha, r, c.meio(esc.t), v.arcos, nm); _livre()
	if voa: var b := Obra.caixa(v.linha); mapa.voa(b, 1.28)
## O painel de baixo cobre parte do mapa: a volta se enquadra no que sobra.
func _livre() -> void: mapa.livre = Rect2(0, .13, 1, .52) if esc.size() else Rect2(0, .08, 1, .88)
func _outro(d: int) -> void:
	if voltas.size() < 2: return
	qual = posmod(qual + d, voltas.size()); Som.toca("clique", 1.4, -10.0); _acende(true); _ass = []
func _abre(i: int) -> void:
	if i < 0 or i >= lista.size(): return
	var q: Dictionary = lista[i]; busca.release_focus(); busca.text = ""; grab_focus(); _com_dedo = DisplayServer.is_touchscreen_available(); var c := mapa.c
	if c == null: return
	mapa.voa(Rect2(c.meio(q.t) - Vector2(260, 260), Vector2(520, 520))); _escolhe(q.t)
func _sorteia() -> void:
	var c := mapa.c; if c == null: return
	for i in 400:
		var t := randi() % c.de.size()
		if c.corre(t) and c.nome_de[t] and c.comp[t] > 60.0: mapa.voa(Rect2(c.meio(t) - Vector2(260, 260), Vector2(520, 520))); _escolhe(t); return
## As últimas ruas em que se correu, quando ainda não se digitou nada.
func _mostra_lista() -> void:
	if busca.text != "" or mapa.c == null: return
	lista = []
	for q: Dictionary in Jogo.cfg.get("ruas", []):
		var r := mapa.c.perto(Vector2(q.x, q.z), 90.0); if r.size(): lista.append({"rua": q.rua, "bairro": q.bairro, "cidade": q.cidade, "t": r[0], "m": 0})
	marcada = 0 if lista.size() else -1; _ass = []
static func quantas(m: float) -> int: return 3 if m < 950.0 else 2
## Metros de corrida: a de ponta a ponta desconta a grade e a freada.
static func metros(v: Dictionary) -> float: return v.m - Obra.ANTES - Obra.DEPOIS if v.has("ponta") else v.m
## Tudo o que define uma corrida numa rua qualquer: com isto, qualquer aparelho ergue exatamente o mesmo lugar.
static func faz_receita(c: Cidade, t: int, v: Dictionary) -> Dictionary:
	var nm := c.nome_de[t]; var tem := false; var l: PackedVector2Array = v.linha if v.has("linha") else _pontos(c, v.arcos)
	for a: int in v.arcos: if c.nome_de[a >> 1] == nm: tem = true
	var ab := Tracado.new(c).aberta(v.arcos)
	return {"t": t, "arcos": v.arcos, "nome": nm if tem else c.nome_de[int(v.arcos[0]) >> 1], "titulo": c.rua(t) if c.rua(t) != "" else "Ruas de " + (c.bairro(t) if c.bairro(t) != "" else c.municipio(t)), "bairro": c.bairro(t), "cidade": c.municipio(t), "semente": absi(hash(v.arcos)) % 100000, "voltas": 1 if ab else quantas(v.m), "aberta": ab, "chave": "%x" % absi(hash(v.arcos)), "onde": c.meio(t), "m": v.m, "linha": l}
## O que viaja pela rede: só números. Cada aparelho tem a cidade inteira e ergue a sua cópia, igual à dos outros.
static func ficha(r: Dictionary) -> Dictionary: return {"t": r.t, "arcos": r.arcos} if r.has("arcos") else {}
## A ficha que chegou vira receita, ou {} se não descrever um caminho que exista no mapa: cada trecho emenda no seguinte, sem passar duas vezes na mesma esquina.
static func le_ficha(x: Dictionary) -> Dictionary:
	var c := Cidade.eu(); if c == null or not x.has("arcos"): return {}
	var l: Array = x.arcos; var t: int = x.t; var q := Tracado.new(c); var m := 0.0; var passou := {}
	if l.size() < 1 or t < 0 or t >= c.de.size(): return {}
	for a: int in l: if a < 0 or a >= c.de.size() * 2: return {}
	for i in l.size():
		var a: int = l[i]; if c.marca[a >> 1] & Cidade.DENTRO == 0 or c.classe[a >> 1] > 13 or c.classe[a >> 1] == 11 or i < l.size() - 1 and q.cabeca(a) != q.cauda(l[i + 1]) or passou.has(q.cauda(a)): return {}
		passou[q.cauda(a)] = true; m += c.comp[a >> 1]
	if q.aberta(l) and (passou.has(q.cabeca(l[-1])) or m < 400.0): return {}
	return faz_receita(c, t, {"arcos": l, "m": m}) if m > 250.0 and m < 6000.0 else {}
## Direto pelo nome, sem tela (testes e fotos).
static func por_nome(nome: String, qual := 0) -> Dictionary:
	var c := Cidade.eu(); var l := c.acha(nome, 1); if l.is_empty(): return {}
	var v := Tracado.new(c).acha(l[0].t); return faz_receita(c, l[0].t, v[mini(qual, v.size() - 1)]) if v.size() else {}
func _confirma() -> void:
	if _indo or voltas.is_empty(): return
	_indo = true; Som.toca("clique", .8, -4.0); Som.toca("turbo", 1.1, -8.0); Jogo.receita = faz_receita(mapa.c, esc.t, voltas[qual]); var onde: Vector2 = Jogo.receita.onde
	var h: Array = Jogo.cfg.get("ruas", []).filter(func(q): return q.rua != esc.rua or q.bairro != esc.bairro); h.push_front({"rua": esc.rua, "bairro": esc.bairro, "cidade": esc.cidade, "x": snappedf(onde.x, .1), "z": snappedf(onde.y, .1)}); Jogo.cfg["ruas"] = h.slice(0, 6); Jogo.pista = "rua"
	# a tela de carga usa o mapa como fundo
	if sala: correr.emit(); return
	_bas.visible = false; _viv.visible = false; busca.visible = false
	if DisplayServer.get_name() != "headless": await get_tree().process_frame; await RenderingServer.frame_post_draw; Jogo.foto_mapa = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	correr.emit()

# ---------------------------------------------------------------- teclado, controle e dedo
func _na_busca(e: InputEvent) -> void:
	if e.is_action_pressed("ui_down", true) and lista.size(): marcada = (marcada + 1) % lista.size(); _ass = []; busca.accept_event()
	elif e.is_action_pressed("ui_up", true) and lista.size(): marcada = posmod(marcada - 1, lista.size()); _ass = []; busca.accept_event()
	elif e.is_action_pressed("ui_cancel"): busca.text = ""; lista = []; aviso = ""; _ass = []; busca.release_focus(); grab_focus(); busca.accept_event()
func _muda(d: int) -> void:
	match linha:
		TRACADO: _outro(d)
		MODO: var l: Array = _modos(); Jogo.modo = l[posmod(l.find(Jogo.modo) + d, l.size())]; Som.toca("clique", 1.4, -10.0)
		HORA: var o := [""] + Pista.HORAS.keys(); Jogo.hora = o[posmod(o.find(Jogo.hora) + d, o.size())]; Som.toca("clique", 1.4, -10.0)
		MOTO: Jogo.classe = posmod(Jogo.classe + d, Jogo.CLASSES.size()); Som.toca("clique", 1.4, -10.0)
func _desce(d: int) -> void: var l := _linhas() + [CORRER]; linha = l[clampi(l.find(linha) + d, 0, l.size() - 1)]; _ass = []
func _modos() -> Array: return Jogo.MODOS_DUPLA.filter(func(q): return q != "rua") if Jogo.dois else MODOS
func _gui_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.unicode > 32 and not e.ctrl_pressed and not e.is_action_pressed("ui_accept") and not char(e.unicode) in ["+", "-", "="]: busca.grab_focus(); busca.text = char(e.unicode); busca.caret_column = 1; _busca_ja = .10; accept_event()      # começou a digitar: é o nome da rua
	elif linha == MAPA:
		if e.is_action_pressed("ui_accept"): _com_dedo = false; _toca(mapa.no_mapa(_mira())); accept_event()
		elif e is InputEventKey and e.pressed and char(e.unicode) in ["+", "="]: mapa.aproxima(1.25, _mira()); accept_event()
		elif e is InputEventKey and e.pressed and char(e.unicode) == "-": mapa.aproxima(.8, _mira()); accept_event()
		elif e.is_action("ui_left") or e.is_action("ui_right") or e.is_action("ui_up") or e.is_action("ui_down"): accept_event()      # anda em _process, sem trancos
	elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true): _muda(-1 if e.is_action_pressed("ui_left", true) else 1); _ass = []; accept_event()
	elif e.is_action_pressed("ui_up", true): _desce(-1); accept_event()
	elif e.is_action_pressed("ui_down", true): _desce(1); accept_event()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
func _no_painel(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _clica(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: mapa.aproxima(1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, _mira())
func _sobre(p: Vector2) -> bool:
	if not mapa.pronto() or _dentro(_r_voltar(), p) or _dentro(_r_sorte(), p) or Rect2(30, 76, 410, 62).has_point(p) or p.distance_to(_zoom(0)) < 32.0 or p.distance_to(_zoom(1)) < 32.0: return true
	for i in lista.size(): if _r_item(i).has_point(p): return true
	return esc.size() > 0 and _r_painel().has_point(p)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if linha != MAPA: linha = MAPA; _ass = []; Som.toca("clique", .8, -8.0)
		elif esc.size(): esc = {}; voltas = []; aviso = ""; mapa.acende(PackedVector2Array(), PackedVector2Array(), Vector2.INF); _livre(); _ass = []; Som.toca("clique", .8, -8.0)
		else: Som.toca("clique", .8, -6.0); voltar.emit()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: mapa.aproxima(1.35 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else .74, _mira()); get_viewport().set_input_as_handled()
func _clica(p: Vector2) -> void:
	if _dentro(_r_voltar(), p): Som.toca("clique", .8, -6.0); voltar.emit(); return
	for i in lista.size():
		if _r_item(i).has_point(p): _abre(i); return
	if _dentro(_r_sorte(), p): _com_dedo = true; _sorteia(); return
	for i in 2:
		if p.distance_to(_zoom(i)) < 32.0: mapa.aproxima(1.5 if i == 0 else 1.0 / 1.5, _mira()); Som.toca("clique", 1.3, -12.0); return
	if Rect2(30, 76, 410, 62).has_point(p): busca.grab_focus(); return
	if voltas.is_empty(): return
	if _dentro(_r_correr(), p): _confirma(); return
	for k in _linhas():
		var r := _r_sel(k); if r.grow(4).has_point(p): linha = k; _muda(-1 if p.x < r.get_center().x else 1); linha = MAPA; _ass = []; return
func _linhas() -> Array: return [TRACADO, HORA, MOTO] if sala else [TRACADO, MODO, HORA, MOTO]
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _mira() -> Vector2: return mapa.livre.get_center() * size
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_sorte() -> Rect2: return Rect2(456, 84, 150, 48)
func _r_item(i: int) -> Rect2: return Rect2(38, 146 + i * 47, 404, 44)
func _zoom(i: int) -> Vector2: return Vector2(size.x - 52, 128 + i * 66)
func _r_painel() -> Rect2: return Rect2(0, size.y - 236, size.x, 236)
func _r_correr() -> Rect2: return Rect2(size.x - 302, size.y - 106, 256, 78)
func _r_sel(k: int) -> Rect2: var i: int = {TRACADO: 0, MODO: 1, HORA: 2, MOTO: 3}[k]; return Rect2(size.x - 622 + (i % 2) * 312 - (i / 2) * 12, size.y - 216 + (i / 2) * 50, 292, 38)
func _process(d: float) -> void:
	_t += d; _ts += d; _recebe()
	if _dura > 0.0:
		_dura -= d
		if _dura <= 0.0 and aviso == SEM_RUA: aviso = ""
	if _busca_ja > 0.0:
		_busca_ja -= d
		if _busca_ja <= 0.0:
			if busca.text.strip_edges().length() > 1: _pede("nome", busca.text)
			else: aviso = ""; _mostra_lista()
	if linha == MAPA and has_focus():
		var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"); if v.length() > .15: mapa.anda(-v * d * 620.0); _tecla = 2.5
	_tecla = maxf(0.0, _tecla - d); _viv.queue_redraw(); var a := [size, lista, marcada, linha, esc, qual, voltas.size(), aviso, _pensa, busca.text, busca.has_focus(), Jogo.hora, Jogo.classe, Jogo.modo, mapa.pronto()]
	if a != _ass or _ts < .6: _ass = a; _bas.queue_redraw()
var _tecla := 0.0      # a mira só aparece para quem joga com teclado ou controle

# ---------------------------------------------------------------- desenho
func _des_base() -> void:
	if size.x < 100: return
	var z := size; var T := Des.TINTA; var li := Color(T, 0); var b := _bas
	Des.quad(b, [Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 130), Vector2(0, 130)], [Color(T, .88), Color(T, .88), li, li])
	var rv := _r_voltar(); Des.quadro(b, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, .0), 0.0); Des.texto(b, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12}); Des.texto(b, Des.t(), Vector2(204, 54), "Corra na sua rua", 38, Color.WHITE, {ow = 13, inc = .14})
	# procurar
	var on := busca.has_focus(); var rb := Rect2(38, 84, 396, 48); Des.quadro(b, rb, Color("#2b4fae") if on else Color("#232f78"), Des.NOITE, Des.OURO if on else Color.WHITE, 3.0, true, .0); var lp := Vector2(66, 106); b.draw_arc(lp, 9.0, 0, TAU, 24, Des.OURO, 3.5, true); b.draw_line(lp + Vector2(7, 7), lp + Vector2(14, 14), Des.OURO, 4.5, true)
	var rs := _r_sorte(); Des.quadro(b, rs, Color("#e0357f"), Color("#7a1758"), Color.WHITE, 3.0); Des.texto(b, Des.t(), rs.get_center() + Vector2(0, 9), "Sortear", 26, Color.WHITE, {al = 1, ow = 8, inc = .12})
	for i in lista.size():
		var r := _r_item(i); var q: Dictionary = lista[i]; var m := i == marcada; Des.placa(b, r.grow(2), T, Color.TRANSPARENT, 0.0); Des.placa(b, r, Des.AZUL if m else Color("#1a2c6e"), Color("#17409a") if m else Color("#142257"), 0.0); var s: String = q.rua; var tam := 21
		while Des.larg(Des.g(), s, tam) > 372.0 and tam > 14: tam -= 1
		Des.texto(b, Des.g(), r.position + Vector2(14, 21), s, tam, Color.WHITE, {ow = 5}); Des.texto(b, Des.g(), r.position + Vector2(14, 38), Cidade.lugar(q.bairro, q.cidade), 15, Des.OURO, {ow = 4})
	if on and lista.is_empty() and aviso != "": Des.placa(b, Rect2(38, 146, 404, 58), Color(T, .9), Color.TRANSPARENT, 0.0); var y := 168.0; for s in Des.linhas(Des.g(), aviso, 18, 380): Des.texto(b, Des.g(), Vector2(50, y), s, 18, Color.WHITE); y += 22
	for i in 2: var c := _zoom(i); Des.disco(b, c + Vector2(2, 4), 27, Color(T, .4)); Des.disco(b, c, 27, T); Des.disco(b, c, 23.5, Des.AZUL); b.draw_rect(Rect2(c - Vector2(10, 2.5), Vector2(20, 5)), Color.WHITE); if i == 0: b.draw_rect(Rect2(c - Vector2(2.5, 10), Vector2(5, 20)), Color.WHITE)
	if not mapa.pronto(): Des.texto(b, Des.t(), z * .5, "Abrindo o mapa…", 34, Color.WHITE, {al = 1, ow = 11, inc = .12}); return
	if esc.is_empty():
		Des.quad(b, [Vector2(0, z.y - 110), Vector2(z.x, z.y - 110), z, Vector2(0, z.y)], [li, li, Color(T, .92), Color(T, .92)]); Des.texto(b, Des.g(), Vector2(z.x * .5, z.y - 26), aviso if aviso != "" and not on else "Arraste o mapa e toque numa rua. Se preferir, digite o nome dela ou peça um sorteio.", 21, Color.WHITE, {al = 1, ow = 7}); Des.texto(b, Des.g(), Vector2(z.x - 16, z.y - 8), "Mapa: © colaboradores do OpenStreetMap", 13, Color(1, 1, 1, .7), {al = 2, ow = 4}); return
	# painel da rua escolhida
	var rp := _r_painel(); Des.quad(b, [rp.position - Vector2(0, 70), Vector2(z.x, rp.position.y - 70), Vector2(z.x, rp.position.y + 20), Vector2(0, rp.position.y + 20)], [li, li, Color(T, .93), Color(T, .93)]); b.draw_rect(Rect2(0, rp.position.y + 20, z.x, rp.size.y), Color(T, .93)); var e := Des.mola(_ts * 3.0); var x := 56.0 - (1.0 - e) * 200.0; var y := rp.position.y
	var ba := Cidade.lugar(esc.bairro, esc.cidade); Des.quadro(b, Rect2(-60, y - 4, Des.larg(Des.g(), ba, 22) + 150, 36), Des.BRASA, Des.VERM, Color.WHITE, 3.0); Des.texto(b, Des.g(), Vector2(56, y + 21), ba, 22, Color.WHITE, {ow = 6})
	var lw := z.x - 700.0; var tam := 60; while Des.larg(Des.t(), esc.rua, tam) > lw and tam > 26: tam -= 1
	Des.letreiro(b, Vector2(x, y + 92), esc.rua, tam); var yb := y + 112.0
	if _pensa: Des.texto(b, Des.g(), Vector2(60, yb + 24), "Desenhando a volta…", 23, Color.WHITE, {ow = 7}); return
	if voltas.is_empty(): Des.texto(b, Des.g(), Vector2(60, yb + 24), aviso, 23, Color.WHITE, {ow = 7}); return
	var v: Dictionary = voltas[qual]; var ls := [("%.1f km" % (metros(v) / 1000.0)).replace(".", ","), "De ponta a ponta" if v.has("ponta") else "%d voltas" % quantas(v.m), "%d %s" % [v.esquinas, "esquinas" if v.esquinas != 1 else "esquina"]]; if v.sobe > 3.0: ls.append("%d m de ladeira" % roundi(v.sobe))
	var ch := "rua_%x" % absi(hash(v.arcos)) + ("_t" if Jogo.modo == "tempo" else ""); if Jogo.modo in ["rapida", "tempo"] and Jogo.cfg.recordes.has(ch): ls.append("Recorde " + Jogo.tempo(float(Jogo.cfg.recordes[ch])))
	var px := 62.0
	for s: String in ls: var w := Des.larg(Des.g(), s, 19) + 28; Des.placa(b, Rect2(px, yb, w, 30).grow(3), T); Des.placa(b, Rect2(px, yb, w, 30), Des.OURO); Des.texto(b, Des.g(), Vector2(px + w * .5, yb + 22), s, 19, T, {al = 1}); px += w + 13
	var rs2: Array = v.ruas.filter(func(s): return s != "" and s != esc.rua); var tx: String = aviso if aviso != "" else _no_caminho(v.get("famosos", [])) + _recado(v, rs2); var yy := yb + 56.0; var lx := Des.linhas(Des.g(), tx, 19 if aviso == "" else 22, lw - 10.0)
	for i in mini(lx.size(), 3): Des.texto(b, Des.g(), Vector2(60, yy), lx[i] + ("…" if i == 2 and lx.size() > 3 else ""), 19 if aviso == "" else 22, Color(1, 1, 1, .92) if aviso == "" else Des.OURO, {ow = 5}); yy += 24
	var H: Dictionary = Pista.HORAS[Jogo.hora if Jogo.hora != "" else Pista.HORA_PADRAO["rua"]]
	for q in [[TRACADO, "Traçado %d de %d" % [qual + 1, voltas.size()]], [MODO, Jogo.MODOS[Jogo.modo][0] if not sala else ""], [HORA, "%s %s" % [H.nome, H.rel]], [MOTO, "Moto: " + Jogo.CLASSES[Jogo.classe]]]: if q[1] != "": _seletor(_r_sel(q[0]), q[1], linha == q[0])
static func _no_caminho(l: Array) -> String:
	if l.is_empty(): return ""
	return "No caminho: " + (l[0] if l.size() == 1 else ", ".join(l.slice(0, mini(l.size() - 1, 3))) + " e " + (l[-1] if l.size() < 5 else "mais %d pontos famosos" % (l.size() - 3))) + ". "
## Por onde passa o traçado que está no mapa.
func _recado(v: Dictionary, rs: Array) -> String:
	var l := ", ".join(rs)
	if v.has("desvio"): return ("%s não aceita corrida. Esta fica perto dela: " if v.has("ponta") or not v.ruas.has(esc.rua) and mapa.c.meio(esc.t).distance_to(Obra.caixa(v.linha).get_center()) > 900.0 else "%s não fecha uma volta. Esta passa pela esquina: ") % esc.rua + l + "."
	if v.has("ponta"): return "Rua sem saída: a corrida larga no fundo dela e vai embora" + (" por " + l if rs.size() else "") + "."
	return "Passa também por " + l + "." if rs.size() else "A volta inteira fica nesta rua."
func _seletor(r: Rect2, s: String, on: bool) -> void:
	Des.quadro(_bas, r, Color("#33429c") if on else Color("#232f78"), Des.NOITE, Des.OURO if on else Color(1, 1, 1, .35), 3.0 if on else 1.5, false); var tam := 21
	while Des.larg(Des.g(), s, tam) > r.size.x - 78: tam -= 1
	Des.texto(_bas, Des.g(), r.get_center() + Vector2(0, 7), s, tam, Color.WHITE, {al = 1, ow = 5})
	for k in 2: var c := Vector2(r.position.x + 20 if k == 0 else r.end.x - 20, r.get_center().y); var d := -1.0 if k == 0 else 1.0; Des.tri(_bas, PackedVector2Array([c + Vector2(d * 7, 0), c + Vector2(-d * 5, -9), c + Vector2(-d * 5, 9)]), Des.OURO)
func _des_vivo() -> void:
	if size.x < 100 or not mapa.pronto(): return
	if voltas.size():
		var p := .5 + .5 * sin(_t * 4.6); var rc := _r_correr().grow(p * 3.0 if linha != CORRER else 2.0 + p * 4.0); Des.quadro(_viv, rc, Des.VERM.lightened(.08), Des.BRASA, Color.WHITE.lerp(Des.OURO, p) if linha != CORRER else Des.OURO, 4.0 if linha != CORRER else 6.0); Des.reticula(_viv, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30)); Des.texto(_viv, Des.t(), rc.get_center() + Vector2(0, 17), "Escolher" if sala else "Correr!", 50, Color.WHITE, {al = 1, ow = 15, inc = .14})
	elif _pensa: var c := Vector2(size.x - 174, size.y - 66); for i in 8: var a := i * TAU / 8 + _t * 4.0; Des.disco(_viv, c + Vector2.from_angle(a) * 24.0, 3.0 + i * .7, Des.FREVO[i % 4])
	if _tecla > 0.0 and linha == MAPA: var c := _mira(); var a := minf(1.0, _tecla); for q in [[7.0, Color(Des.TINTA, a)], [3.0, Color(Des.OURO, a)]]: _viv.draw_arc(c, 17, 0, TAU, 32, q[1], q[0], true); _viv.draw_line(c - Vector2(27, 0), c - Vector2(9, 0), q[1], q[0], true); _viv.draw_line(c + Vector2(27, 0), c + Vector2(9, 0), q[1], q[0], true); _viv.draw_line(c - Vector2(0, 27), c - Vector2(0, 9), q[1], q[0], true); _viv.draw_line(c + Vector2(0, 27), c + Vector2(0, 9), q[1], q[0], true)
