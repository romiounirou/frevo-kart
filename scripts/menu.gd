extends Control
## Menu: modos, escolha de piloto (com kart em 3D), pista, opções, ajuda, créditos e pódio da copa.
const CREDITOS := """Ruas, rios, contornos dos prédios e pontes: © colaboradores do OpenStreetMap (licença ODbL), via Overture Maps Foundation.
Relevo: AWS Terrain Tiles (Mapzen/Tilezen).
Fontes: Lilita One e Barlow Semi Condensed (SIL OFL).

Modelos, texturas, sons e músicas foram criados para este jogo. O traçado das ruas é real. A altura dos prédios é a do mapa quando existe; nos demais casos, e nas fachadas, é uma estimativa. Os monumentos são interpretações.

Feito com Godot Engine (licença MIT)."""
const AJUDA := [["Acelerar", "W ou seta para cima", "RT ou A"], ["Frear e ré", "S ou seta para baixo", "LT ou B"], ["Virar", "A e D ou setas", "Analógico esquerdo"], ["Derrapar e pular", "Espaço ou Shift", "RB"], ["Usar item", "E ou Ctrl", "LB ou X"], ["Olhar para trás", "Q", "Y"], ["Trocar a câmera", "C", "Botão do analógico direito"], ["Pausa", "Esc ou P", "Start"]]
var _pag: Control
var _t := 0.0
var _prato: Node3D
var _vp: SubViewport
var _kart: Node3D
var _nome: Label; var _desc: Label; var _barras: Control
var _voltar := Callable()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Visual.tema()
	RenderingServer.global_shader_parameter_set("noite", 0.0); RenderingServer.global_shader_parameter_set("molhado", 0.0)
	_cria_vitrine(); Som.musica("menu")
	if Jogo.args.has("podio"): Jogo.args.erase("podio"); podio()
	elif Jogo.args.has("tela"): call(Jogo.args.tela)
	else: inicio()
	if Jogo.args.has("fotomenu"): _foto()
func _foto() -> void:
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Jogo.args.fotomenu); get_tree().quit()
func _process(d: float) -> void:
	_t += d; queue_redraw()
	if _prato: _prato.rotation.y = _t * .55 + 2.5
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _voltar.is_valid(): Som.toca("clique", .8, -6.0); _voltar.call()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Visual.AZ)
	var c := size * Vector2(.70, .52)
	for i in 8:
		var a := i * PI / 4 + _t * .08; var pl := PackedVector2Array([c])
		for k in 9: pl.append(c + Vector2.from_angle(a + k * PI / 32) * size.length() * 1.3)
		draw_colored_polygon(pl, [Color("#174da8"), Color("#134499")][i % 2])

# ------------------------------------------------------------------ peças
func _vitrine_visivel(v: bool) -> void: _vp.get_parent().visible = v
func _cria_vitrine() -> void:
	var sc := SubViewportContainer.new(); sc.stretch = true; add_child(sc); sc.anchor_left = .40; sc.anchor_right = 1.0; sc.anchor_top = .02; sc.anchor_bottom = .98; sc.mouse_filter = MOUSE_FILTER_IGNORE
	_vp = SubViewport.new(); _vp.transparent_bg = true; _vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_4X; sc.add_child(_vp)
	var cam := Camera3D.new(); cam.fov = 34; _vp.add_child(cam); cam.position = Vector3(0, 2.2, 6.4); cam.look_at_from_position(cam.position, Vector3(0, .72, 0))
	var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-.85, .7, 0); sol.light_energy = 1.05; sol.light_color = Color(1, .95, .85); sol.shadow_enabled = true; _vp.add_child(sol)
	var contra := DirectionalLight3D.new(); contra.rotation = Vector3(-.4, 3.6, 0); contra.light_energy = .8; contra.light_color = Color(.6, .8, 1); _vp.add_child(contra)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0
	var sk := ProceduralSkyMaterial.new(); sk.sky_top_color = Color(.2, .45, .9); sk.sky_horizon_color = Color(.95, .95, .9); sk.ground_horizon_color = Color(.8, .7, .5); var ceu := Sky.new(); ceu.sky_material = sk; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var w := WorldEnvironment.new(); w.environment = e; _vp.add_child(w)
	_prato = Node3D.new(); _vp.add_child(_prato)
	var b := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.75; cm.bottom_radius = 1.9; cm.height = .22; cm.radial_segments = 64; b.mesh = cm; b.position.y = -.11
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#e59a00"); mt.roughness = .5; b.material_override = mt; _prato.add_child(b)
	_poe_kart(Jogo.piloto)
func _poe_kart(id: String) -> void:
	if _kart: _kart.queue_free()
	_kart = (load("res://modelos/kart_%s.glb" % id) as PackedScene).instantiate(); Visual.veste(_kart); _prato.add_child(_kart); _kart.scale = Vector3.ONE * 1.12
func _limpa(volta := Callable()) -> Control:
	if _pag: _pag.queue_free()
	_voltar = volta; _pag = Control.new(); _pag.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _pag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_pag); return _pag
func _poe(c: Control, r: Rect2, ax := 0.0, ay := 0.0) -> Control:
	_pag.add_child(c); c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y; return c
func _botao(txt: String, f: Callable, larg := 340.0, alt := 56.0) -> Button:
	var b := Button.new(); b.text = txt; b.custom_minimum_size = Vector2(larg, alt); b.pressed.connect(func():
		Som.toca("clique", 1.0, -6.0)
		f.call())
	return b
func _titulo(txt: String) -> void: _poe(Visual.rotulo(txt, 58, Color.WHITE, true, 14), Rect2(56, 28, 900, 70))
func _botao_voltar(f: Callable) -> Button: return _poe(_botao("Voltar", f, 170, 52), Rect2(56, -84, 170, 52), 0, 1) as Button
func _coluna(x: float, y: float, larg: float, sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); _poe(v, Rect2(x, y, larg, 10)); return v

# ------------------------------------------------------------------ páginas
func inicio() -> void:
	_limpa(); _vitrine_visivel(true); _poe_kart(Jogo.piloto)
	var a := Visual.rotulo("Frevo", 118, Visual.AM, true, 26); _poe(a, Rect2(54, 34, 600, 130)); var b := Visual.rotulo("Kart", 118, Color.WHITE, true, 26); _poe(b, Rect2(54, 130, 600, 130))
	var v := _coluna(58, 292, 340, 11); var p := _botao("Jogar", func():
		Jogo.dois = false
		modos())
	v.add_child(p); v.add_child(_botao("Dois jogadores", func():
		Jogo.dois = true
		modos())); v.add_child(_botao("Opções", opcoes))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); h.add_child(_botao("Controles", ajuda, 165)); h.add_child(_botao("Créditos", creditos, 165))
	if not OS.has_feature("web"): v.add_child(_botao("Sair", func(): get_tree().quit()))
	p.grab_focus()

func modos() -> void:
	_limpa(inicio); _vitrine_visivel(true); _titulo("Dois jogadores" if Jogo.dois else "Escolha o modo"); var l: Array = Jogo.MODOS_DUPLA if Jogo.dois else Jogo.MODOS.keys(); var v := _coluna(58, 110, 520, 6); var foco: Button
	for id: String in l:
		var b := _botao(Jogo.MODOS[id][0], func():
			Jogo.modo = id; _quem = 0
			pilotos(), 520, 63 if l.size() > 5 else 84)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 24); b.mouse_entered.connect(b.grab_focus); v.add_child(b); var d := Visual.rotulo(Jogo.MODOS[id][1], 16, Color("#10254f")); b.add_child(d); d.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); d.offset_left = 17; d.offset_top = -29 if l.size() > 5 else -38; d.offset_bottom = -7 if l.size() > 5 else -14
		for e in ["normal", "hover", "pressed", "focus"]: var sb: StyleBoxFlat = b.get_theme_stylebox(e).duplicate(); sb.content_margin_bottom = 30 if l.size() > 5 else 36; b.add_theme_stylebox_override(e, sb)
		if id == Jogo.modo: foco = b
	_botao_voltar(inicio); (foco if foco else v.get_child(0)).grab_focus()
var _p1 := "passista"
var _quem := 0                  # qual jogador está escolhendo
func pilotos() -> void:
	_limpa(modos); _vitrine_visivel(true); _titulo("Escolha quem corre" if not Jogo.dois else "Jogador %d, escolha quem corre" % (_quem + 1))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 8); _poe(g, Rect2(56, 126, 480, 300)); var foco: Button
	for id: String in Jogo.PILOTOS:
		var b := _botao(Jogo.PILOTOS[id][0], func():
			if Jogo.dois and _quem == 0: _p1 = id; _quem = 1; Jogo.piloto = "quackbo" if id != "quackbo" else "passista"; pilotos(); return
			if Jogo.dois: Jogo.piloto2 = id; Jogo.piloto = _p1; pistas(); return
			Jogo.piloto = id
			if Jogo.modo == "copa": classes()
			else: pistas(), 244, 51)
		b.add_theme_font_size_override("font_size", 21 if Jogo.PILOTOS[id][0].length() < 18 else 17); b.focus_entered.connect(_mostra.bind(id)); b.mouse_entered.connect(b.grab_focus); g.add_child(b)
		if Jogo.dois and _quem == 1 and id == _p1: b.disabled = true; b.focus_mode = FOCUS_NONE
		if id == Jogo.piloto: foco = b
	_nome = Visual.rotulo("", 34, Visual.AM, true, 8); _poe(_nome, Rect2(58, 424, 480, 44)); _desc = Visual.rotulo("", 21); _poe(_desc, Rect2(58, 466, 480, 30))
	_barras = Control.new(); _poe(_barras, Rect2(58, 506, 440, 112)); _barras.draw.connect(_des_barras); _botao_voltar(modos if _quem == 0 else func(): _quem = 0; pilotos()); foco.grab_focus()
func _mostra(id: String) -> void:
	if Jogo.piloto != id or _kart == null or _nome.text == "": Jogo.piloto = id; _poe_kart(id)
	_nome.text = Jogo.PILOTOS[id][0]; _desc.text = Jogo.PILOTOS[id][1]; _barras.queue_redraw()
func _des_barras() -> void:
	var f := Visual.fonte_texto(); var P: Array = Jogo.PILOTOS[Jogo.piloto]
	for i in 4:
		_barras.draw_string(f, Vector2(0, i * 28 + 17), ["Velocidade", "Aceleração", "Manobra", "Peso"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		for k in 5: _barras.draw_rect(Rect2(130 + k * 52, i * 28 + 4, 46, 13), Visual.AM if k < int(P[2 + i]) else Color(1, 1, 1, .20))

func _escolha_classe(x: float, y: float) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); _poe(h, Rect2(x, y, 560, 50), 0, 1); var gr := ButtonGroup.new()
	h.add_child(Visual.rotulo("Ritmo", 22))
	for i in 3:
		var b := Button.new(); b.text = Jogo.CLASSES[i]; b.toggle_mode = true; b.button_group = gr; b.button_pressed = i == Jogo.classe; b.custom_minimum_size = Vector2(140, 50); b.add_theme_font_size_override("font_size", 20)
		b.add_theme_stylebox_override("normal", Visual.caixa(Color(1, 1, 1, .22), 9)); b.add_theme_color_override("font_color", Color.WHITE); b.add_theme_stylebox_override("pressed", Visual.caixa(Visual.AM, 9)); b.pressed.connect(func(): Jogo.classe = i); h.add_child(b)
func _escolha_hora(x: float, y: float) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 7); _poe(h, Rect2(x, y, 900, 50), 0, 1); var gr := ButtonGroup.new(); h.add_child(Visual.rotulo("Hora  ", 22))
	for id: String in [""] + Pista.HORAS.keys():
		var b := Button.new(); b.text = "Do circuito" if id == "" else "%s %d°" % [Pista.HORAS[id].nome, roundi(Pista.HORAS[id].ar)]; b.toggle_mode = true; b.button_group = gr; b.button_pressed = id == Jogo.hora; b.custom_minimum_size = Vector2(134, 50); b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", Visual.caixa(Color(1, 1, 1, .22), 9)); b.add_theme_color_override("font_color", Color.WHITE); b.add_theme_stylebox_override("pressed", Visual.caixa(Visual.AM, 9)); b.pressed.connect(func(): Jogo.hora = id); h.add_child(b)
func classes() -> void:
	_limpa(pilotos); _vitrine_visivel(true); _titulo("Copa Pernambuco"); var v := _coluna(58, 124, 480, 6)
	for i in Jogo.PISTAS.size(): var q: Array = Jogo.INFO[Jogo.PISTAS[i]]; v.add_child(Visual.rotulo("%d.  %s" % [i + 1, q[0]], 28, Color.WHITE, true)); v.add_child(Visual.rotulo("      %s, %s km" % [q[1], str(q[4]).replace(".", ",")], 18, Color(1, 1, 1, .8)))
	_escolha_classe(58, -150); _botao_voltar(pilotos); var b: Button = _poe(_botao("Começar a copa", func():
		Jogo.inicia_copa()
		Jogo.ir_corrida(), 280, 52), Rect2(244, -84, 280, 52), 0, 1); b.grab_focus()

func pistas() -> void:
	_quem = 0; _limpa(pilotos); _vitrine_visivel(false); _titulo("Escolha a pista"); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 14); _pag.add_child(g); g.set_anchors_and_offsets_preset(PRESET_FULL_RECT); g.offset_left = 56; g.offset_right = -56; g.offset_top = 112; g.offset_bottom = -162; var foco: Button
	for id: String in Jogo.PISTAS:
		var b := _botao("", func():
			Jogo.pista = id
			Jogo.ir_corrida(), 100, 100)
		b.size_flags_horizontal = SIZE_EXPAND_FILL; b.size_flags_vertical = SIZE_EXPAND_FILL; b.draw.connect(_des_cartao.bind(b, id, _tracado(id))); b.mouse_entered.connect(b.grab_focus); g.add_child(b)
		if id == Jogo.pista: foco = b
	_escolha_classe(250, -84); _escolha_hora(250, -146); _botao_voltar(pilotos); foco.grab_focus()
func _tracado(id: String) -> PackedVector2Array:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pista_%s.json" % id)); var q := PackedVector2Array()
	for i in range(0, j.x.size(), 3): q.append(Vector2(j.x[i], j.z[i]))
	if j.fechado: q.append(q[0])
	return q
func _des_cartao(b: Button, id: String, q: PackedVector2Array) -> void:
	var I: Array = Jogo.INFO[id]; var z := b.size; var r := Rect2(q[0], Vector2.ZERO)
	for p in q: r = r.expand(p)
	var cx := Rect2(z.x * .62, 18, z.x * .34, z.y - 36); var e: float = minf(cx.size.x / r.size.x, cx.size.y / r.size.y); var t := PackedVector2Array()
	for p in q: t.append((p - r.get_center()) * e + cx.get_center())
	b.draw_polyline(t, Color("#10254f"), 7.0, true); b.draw_circle(t[0], 7, Visual.VM)
	var f := Visual.fonte_titulo(); var g := Visual.fonte_texto(); var az := Color("#10254f"); var lw := z.x * .54
	b.draw_multiline_string(f, Vector2(18, 38), I[0], HORIZONTAL_ALIGNMENT_LEFT, lw, 26, 2, az); var y := 38.0 + f.get_multiline_string_size(I[0], HORIZONTAL_ALIGNMENT_LEFT, lw, 26, 2).y
	b.draw_multiline_string(g, Vector2(18, y - 6), I[2], HORIZONTAL_ALIGNMENT_LEFT, lw, 17, 5, az)
	var ch := id + ("_t" if Jogo.modo == "tempo" else ""); var rec: String = "   Recorde " + Jogo.tempo(float(Jogo.cfg.recordes[ch])) if Jogo.cfg.recordes.has(ch) and Jogo.modo in ["rapida", "tempo"] else ""
	b.draw_string(g, Vector2(18, z.y - 14), (Jogo.MODOS[Jogo.modo][0] if Jogo.modo in ["eliminacao", "batalha", "moedas", "passeio"] else "%d voltas" % I[3] if I[3] > 1 else "Ponta a ponta") + "   " + str(I[4]).replace(".", ",") + " km" + rec, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#b81d23"))

func opcoes() -> void:
	_limpa(inicio); _vitrine_visivel(true); _titulo("Opções"); var v := _coluna(58, 104, 470, 7)
	v.add_child(Visual.rotulo("Qualidade gráfica", 24)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); var gr := ButtonGroup.new()
	for i in 4:
		var b := Button.new(); b.text = Jogo.QUALIDADES[i]; b.toggle_mode = true; b.button_group = gr; b.button_pressed = i == int(Jogo.cfg.qualidade); b.custom_minimum_size = Vector2(109, 48); b.add_theme_font_size_override("font_size", 20); b.add_theme_stylebox_override("normal", Visual.caixa(Color(1, 1, 1, .22), 9)); b.add_theme_color_override("font_color", Color.WHITE); b.add_theme_stylebox_override("pressed", Visual.caixa(Visual.AM, 9)); h.add_child(b)
		b.pressed.connect(func():
			Jogo.cfg.qualidade = i; Jogo.aplica_tela(); Visual.troca_qualidade(); Jogo.salva())
		if b.button_pressed: b.grab_focus()
	var dica := Visual.rotulo("Alta e Ultra usam as texturas em 2K e 4K. Se o jogo engasgar, baixe um nível.", 18, Color(1, 1, 1, .85)); dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(dica)
	for q in [["Música", "musica"], ["Efeitos", "efeitos"]]:
		v.add_child(Visual.rotulo(q[0], 24)); var s := HSlider.new(); s.min_value = 0; s.max_value = 1; s.step = .05; s.value = float(Jogo.cfg[q[1]]); s.custom_minimum_size = Vector2(440, 34); v.add_child(s)
		var fd := Visual.caixa(Color(1, 1, 1, .25), 6); fd.content_margin_top = 6; fd.content_margin_bottom = 6; var ch := Visual.caixa(Visual.AM, 6); ch.content_margin_top = 6; ch.content_margin_bottom = 6; s.add_theme_stylebox_override("slider", fd); s.add_theme_stylebox_override("grabber_area", ch); s.add_theme_stylebox_override("grabber_area_highlight", ch)
		s.value_changed.connect(func(x: float):
			Jogo.cfg[q[1]] = x; Som.aplica(); Jogo.salva())
	v.add_child(Visual.rotulo("Resposta do volante", 24)); var hd := HBoxContainer.new(); hd.add_theme_constant_override("separation", 8); v.add_child(hd); var gd := ButtonGroup.new()
	for i in 3:
		var b := Button.new(); b.text = ["Suave", "Normal", "Rápida"][i]; b.toggle_mode = true; b.button_group = gd; b.button_pressed = i == int(Jogo.cfg.direcao); b.custom_minimum_size = Vector2(148, 44); b.add_theme_font_size_override("font_size", 20); b.add_theme_stylebox_override("normal", Visual.caixa(Color(1, 1, 1, .22), 9)); b.add_theme_color_override("font_color", Color.WHITE); b.add_theme_stylebox_override("pressed", Visual.caixa(Visual.AM, 9)); hd.add_child(b)
		b.pressed.connect(func():
			Jogo.cfg.direcao = i; Jogo.salva())
	for q in [["Desfoque de movimento e velocidade", "desfoque"]]:
		var c := _chave(q[0], bool(Jogo.cfg[q[1]])); c.toggled.connect(func(x: bool):
			Jogo.cfg[q[1]] = x; Jogo.salva()); v.add_child(c)
	if not OS.has_feature("web"):
		var c := CheckButton.new(); c.text = "Tela cheia"; c.button_pressed = Jogo.cfg.tela_cheia; c.add_theme_font_size_override("font_size", 24); c.add_theme_font_override("font", Visual.fonte_texto())
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: c.add_theme_color_override(k, Color.WHITE)
		for k in ["normal", "hover", "pressed", "hover_pressed"]: c.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		c.toggled.connect(func(x: bool):
			Jogo.cfg.tela_cheia = x; Jogo.aplica_tela(); Jogo.salva()); v.add_child(c)
	_botao_voltar(inicio)

func _chave(txt: String, v: bool) -> CheckButton:
	var c := CheckButton.new(); c.text = txt; c.button_pressed = v; c.add_theme_font_size_override("font_size", 22); c.add_theme_font_override("font", Visual.fonte_texto())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: c.add_theme_color_override(k, Color.WHITE)
	for k in ["normal", "hover", "pressed", "hover_pressed"]: c.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	return c
func ajuda() -> void:
	_limpa(inicio); _vitrine_visivel(false); _titulo("Controles"); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 54); g.add_theme_constant_override("v_separation", 9); _poe(g, Rect2(58, 122, 1000, 300))
	for q in [["", "Teclado", "Controle"]] + AJUDA:
		for i in 3: g.add_child(Visual.rotulo(q[i], 24, Visual.AM if q[0] == "" else Color.WHITE, i == 0 or q[0] == ""))
	var d := Visual.rotulo("Derrape numa curva até a faísca mudar de cor e solte para ganhar turbo. São três níveis.\nPise no acelerador quando o 1 aparecer na largada.\nA sombrinha protege de um ataque. O galo atropela todo mundo.", 21, Color(1, 1, 1, .92)); _poe(d, Rect2(58, 468, 1100, 100)); _botao_voltar(inicio).grab_focus()
func creditos() -> void:
	_limpa(inicio); _vitrine_visivel(false); _titulo("Créditos"); var l := Visual.rotulo(CREDITOS, 23); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _poe(l, Rect2(58, 124, 860, 440)); _botao_voltar(inicio).grab_focus()

func podio() -> void:
	_limpa(inicio); var o: Array = Jogo.copa_pontos.keys()
	if o.is_empty(): o = Jogo.PILOTOS.keys().slice(0, 8); for k in o: Jogo.copa_pontos[k] = 90 - o.find(k) * 9
	o.sort_custom(func(a, b): return Jogo.copa_pontos[a] > Jogo.copa_pontos[b]); var l: int = o.find(Jogo.piloto) + 1; _vitrine_visivel(true); _prato.get_child(1).queue_free()
	for i in 3:
		var n := Node3D.new(); _prato.add_child(n); var x: float = [0.0, -2.1, 2.1][i]; var alt: float = [1.0, .62, .34][i]; n.position = Vector3(x, 0, 0); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.95, alt, 2.3); b.mesh = bm; b.position.y = alt / 2; var mt := StandardMaterial3D.new(); mt.albedo_color = [Visual.AM, Color("#dfe6ef"), Color("#d8894a")][i]; mt.roughness = .4; b.material_override = mt; n.add_child(b)
		var k: Node3D = (load("res://modelos/kart_%s.glb" % o[i]) as PackedScene).instantiate(); Visual.veste(k); n.add_child(k); k.position.y = alt; k.rotation.y = PI + .35
	_prato.get_child(0).visible = false; _prato = null; var c: Camera3D = _vp.get_child(0); c.position = Vector3(0, 2.9, 10.4); c.look_at_from_position(c.position, Vector3(0, 1.15, 0))
	Jogo.cfg.copas[str(Jogo.classe)] = mini(l, int(Jogo.cfg.copas.get(str(Jogo.classe), 9))); Jogo.salva(); Som.toca("vitoria" if l <= 3 else "derrota")
	_titulo("Você venceu a copa!" if l == 1 else "%dº lugar na copa" % l); var v := _coluna(58, 130, 420, 6)
	for i in o.size():
		var p := PanelContainer.new(); var eu: bool = o[i] == Jogo.piloto; p.add_theme_stylebox_override("panel", Visual.caixa(Visual.AM if eu else Color(1, 1, 1, .12), 8)); var h := HBoxContainer.new(); p.add_child(h); var cr := Color("#10254f") if eu else Color.WHITE
		for w in [["%dº" % (i + 1), 54, true], [Jogo.PILOTOS[o[i]][0], 250, false], ["%d pts" % Jogo.copa_pontos[o[i]], 80, false]]: var r := Visual.rotulo(w[0], 23, cr, w[2]); r.custom_minimum_size.x = w[1]; h.add_child(r)
		v.add_child(p)
	(_poe(_botao("Menu", func(): get_tree().reload_current_scene(), 220, 52), Rect2(56, -84, 220, 52), 0, 1) as Button).grab_focus()
