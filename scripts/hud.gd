extends Control
## Painel da corrida.
var corrida: Node
var eu: Kart
var principal := true          # só a primeira tela abre pausa e resultado
var _pos: Label; var _vol: Label; var _tmp: Label; var _vel: Label; var _moe: Label; var _rua: Label; var _bai: Label; var _cont: Label; var _av: Label; var _contra: Label
var _placa: PanelContainer; var _item: Control; var _marco: PanelContainer; var _mn: Label; var _mt: Label; var _mapa: Control; var _jogo: Control; var _intro: Control; var _pausa: Control
var _icones := {}; var _tm := 0.0; var _ta := 0.0; var _lista: VBoxContainer
const ITENS := ["bolo", "sombrinha", "coco", "moeda", "caranguejo", "caldo", "toro", "tubarao", "galo", "clarim", "manga", "rojao", "tapioca", "melamela"]
const NOMES := {"bolo": "Bolo de rolo", "sombrinha": "Sombrinha", "coco": "Coco verde", "moeda": "Moedas", "caranguejo": "Caranguejo", "caldo": "Caldo de cana", "toro": "Toró", "tubarao": "Tubarão", "galo": "Galo", "clarim": "Clarim de frevo", "manga": "Mangas", "rojao": "Rojão", "tapioca": "Tapioca", "melamela": "Mela-mela"}
func _anc(c: Control, x: float, y: float, r: Rect2) -> void: c.anchor_left = x; c.anchor_right = x; c.anchor_top = y; c.anchor_bottom = y; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y
func _rot(txt: String, tam: int, x: float, y: float, r: Rect2, al := HORIZONTAL_ALIGNMENT_LEFT, cor := Color.WHITE, tit := true, cont := 12) -> Label:
	var l := Visual.rotulo(txt, tam, cor, tit, cont); l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _jogo.add_child(l); _anc(l, x, y, r); return l
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = Visual.tema(); process_mode = PROCESS_MODE_ALWAYS
	_jogo = Control.new(); _jogo.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _jogo.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_jogo); _jogo.visible = false
	for i in ITENS: _icones[i] = _icone(i)
	_pos = _rot("1º", 104, 0, 1, Rect2(28, -150, 260, 130)); _pos.add_theme_constant_override("outline_size", 22)
	_vol = _rot("", 34, 0, 0, Rect2(30, 92, 300, 44)); _tmp = _rot("0:00.00", 30, 0, 0, Rect2(30, 132, 300, 40), HORIZONTAL_ALIGNMENT_LEFT, Visual.AM)
	_vel = _rot("0", 62, 1, 1, Rect2(-300, -112, 200, 80), HORIZONTAL_ALIGNMENT_RIGHT); _rot("km/h", 24, 1, 1, Rect2(-92, -84, 80, 40)); _moe = _rot("0", 32, 0, 1, Rect2(74, -196, 90, 40), HORIZONTAL_ALIGNMENT_LEFT, Visual.AM)
	var mi := TextureRect.new(); mi.texture = _icones.moeda; mi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _jogo.add_child(mi); _anc(mi, 0, 1, Rect2(24, -200, 46, 46)); mi.mouse_filter = MOUSE_FILTER_IGNORE
	_item = Control.new(); _jogo.add_child(_item); _anc(_item, 0, 0, Rect2(28, 184, 112, 112)); _item.mouse_filter = MOUSE_FILTER_IGNORE; _item.draw.connect(_des_item)
	# placa de rua no estilo das placas azuis do Recife
	_placa = PanelContainer.new(); var sb := Visual.caixa(Color("#12409c"), 7, Color.WHITE, 3); sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 5; sb.content_margin_bottom = 7; _placa.add_theme_stylebox_override("panel", sb); _jogo.add_child(_placa); _placa.anchor_left = 0; _placa.anchor_top = 0; _placa.offset_left = 28; _placa.offset_top = 22
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", -5); _placa.add_child(vb); _rua = Visual.rotulo("", 25); _bai = Visual.rotulo("", 16, Color(1, 1, 1, .85)); vb.add_child(_rua); vb.add_child(_bai)
	_mapa = preload("res://scripts/minimapa.gd").new(); _mapa.corrida = corrida; _mapa.eu = eu; _jogo.add_child(_mapa); _anc(_mapa, 1, 0, Rect2(-236, 22, 212, 212))
	_lista = VBoxContainer.new(); _lista.add_theme_constant_override("separation", 3); _jogo.add_child(_lista); _anc(_lista, 1, 0, Rect2(-190, 246, 166, 240)); _lista.mouse_filter = MOUSE_FILTER_IGNORE
	_marco = PanelContainer.new(); _marco.add_theme_stylebox_override("panel", Visual.caixa(Visual.PAPEL, 10)); _jogo.add_child(_marco); _marco.anchor_left = .5; _marco.anchor_right = .5; _marco.anchor_top = 1; _marco.anchor_bottom = 1; _marco.offset_top = -128; _marco.offset_bottom = -34; _marco.offset_left = -270; _marco.offset_right = 270; _marco.modulate.a = 0; _marco.mouse_filter = MOUSE_FILTER_IGNORE
	var v2 := VBoxContainer.new(); v2.add_theme_constant_override("separation", 0); _marco.add_child(v2); _mn = Visual.rotulo("", 29, Color("#b81d23"), true); _mt = Visual.rotulo("", 19, Color("#1b2440")); _mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v2.add_child(_mn); v2.add_child(_mt)
	_cont = _rot("", 190, .5, .42, Rect2(-600, -140, 1200, 280), HORIZONTAL_ALIGNMENT_CENTER, Visual.AM); _cont.add_theme_constant_override("outline_size", 34); _cont.pivot_offset = Vector2(600, 140)
	_av = _rot("", 42, .5, .24, Rect2(-500, -30, 1000, 60), HORIZONTAL_ALIGNMENT_CENTER); _av.modulate.a = 0; _contra = _rot("Contramão!", 66, .5, .5, Rect2(-400, -50, 800, 100), HORIZONTAL_ALIGNMENT_CENTER, Visual.VM); _contra.visible = false
	_calor = Control.new(); _calor.mouse_filter = MOUSE_FILTER_IGNORE; _jogo.add_child(_calor); _anc(_calor, 1, 1, Rect2(-236, -204, 212, 92)); _calor.draw.connect(_des_calor)
	_monta_intro()
	if principal and not Jogo.dois and DisplayServer.is_touchscreen_available() and not Jogo.args.has("pista"): var tq: Control = preload("res://scripts/toque.gd").new(); _jogo.add_child(tq)
func _icone(n: String) -> Texture2D:
	var sv := SubViewport.new(); sv.size = Vector2i(200, 200); sv.transparent_bg = true; sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ONCE; sv.msaa_3d = Viewport.MSAA_4X; add_child(sv)
	var m := MeshInstance3D.new(); m.mesh = Visual.malha("item_" + n); sv.add_child(m); var a := m.mesh.get_aabb(); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; var g := a.get_center(); m.rotation.y = .5 if n != "tubarao" else -2.2
	c.size = maxf(a.size.y, Vector2(a.size.x, a.size.z).length() * .86) * 1.10; sv.add_child(c); c.position = Vector3(0, g.y + 2.2, -6); c.look_at(Vector3(0, g.y, 0)); if n == "caldo" or n == "toro" or n == "galo": c.position = Vector3(0, g.y + 1.2, -6); c.look_at(Vector3(0, g.y, 0))
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, PI + .5, 0); l.light_energy = 1.3; sv.add_child(l); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .75; var w := WorldEnvironment.new(); w.environment = e; sv.add_child(w); return sv.get_texture()
var _calor: Control
## Horário, temperatura e dois medidores: verde é a faixa boa, azul é frio, vermelho é quente demais.
func _des_calor() -> void:
	var f := Visual.fonte_texto(); var p: Pista = corrida.pista; var h: Dictionary = Pista.HORAS[p.hora]; _calor.draw_style_box(Visual.caixa(Color(.04, .13, .33, .66), 10), Rect2(Vector2.ZERO, _calor.size))
	_calor.draw_string(f, Vector2(12, 22), "%s   ar %d°   chão %d°" % [h.rel, roundi(p.ar), roundi(lerpf(p.asf, p.ar + 5.0, eu.na_sombra * .7))], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, .95))
	for i in 2:
		var v: float = [eu.pneu, eu.motor][i]; var mi: float = [35.0, 60.0][i]; var ma: float = [115.0, 125.0][i]; var a: float = [60.0, 60.0][i]; var b: float = [90.0, 108.0][i]; var y := 32 + i * 28; var x0 := 74.0; var w := 96.0
		var c := Color("#5fb4ff") if v < a else Color("#59d26b") if v <= b else Color("#ffb52a") if v < b + 8.0 else Color("#ff4a3a")
		_calor.draw_string(f, Vector2(12, y + 17), ["Pneus", "Motor"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE); _calor.draw_style_box(Visual.caixa(Color(1, 1, 1, .22), 5), Rect2(x0, y + 5, w, 12)); _calor.draw_style_box(Visual.caixa(c, 5), Rect2(x0, y + 5, maxf(10.0, w * clampf((v - mi) / (ma - mi), 0, 1)), 12)); _calor.draw_string(f, Vector2(x0 + w + 6, y + 17), "%d°" % roundi(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, c)
func _monta_intro() -> void:
	_intro = Control.new(); _intro.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _intro.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_intro); var J: Dictionary = corrida.pista.J; var a := Visual.rotulo(J.nome, 84, Color.WHITE, true, 22); var b := Visual.rotulo("%s   %s, %d °C" % [J.bairro, Pista.HORAS[corrida.pista.hora].rel, roundi(corrida.pista.ar)], 32, Visual.AM, false, 10)
	_intro.add_child(a); _intro.add_child(b); a.anchor_top = 1; a.anchor_bottom = 1; a.offset_left = 56; a.offset_top = -190; b.anchor_top = 1; b.anchor_bottom = 1; b.offset_left = 60; b.offset_top = -88
func modo_corrida() -> void: _intro.visible = false; _jogo.visible = true
func contagem(n: int) -> void:
	_cont.text = str(n) if n > 0 else "É frevo!"; _cont.modulate.a = 1; _cont.scale = Vector2.ONE * 1.5; var tw := create_tween(); tw.tween_property(_cont, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(.35); tw.tween_property(_cont, "modulate:a", 0.0, .3)
func aviso(x: String) -> void: _av.text = x; _ta = 1.7
func volta(v: int, tv: float) -> void: aviso(("Última volta!   " if v == int(corrida.pista.J.voltas) else "Volta %d   " % v) + Jogo.tempo(tv)); _ta = 2.6
func cam_dentro() -> bool: return eu != null and eu._dentro
func marco(n: String, x: String) -> void: _mn.text = n; _mt.text = x; _tm = 5.0
func chegou(l: int) -> void: _cont.text = ("Você venceu!" if l == 1 and Jogo.modo in ["eliminacao", "batalha", "moedas"] else "%dº lugar!" % l) if not Jogo.modo in ["tempo", "passeio"] else Jogo.tempo(eu.tempo_final); _cont.modulate.a = 1; _cont.scale = Vector2.ONE; _cont.add_theme_font_size_override("font_size", 150)
func _process(d: float) -> void:
	if principal and Input.is_action_just_pressed("pausa") and corrida.estado != "fim": pausa()
	if not _jogo.visible or eu == null: return
	var e: Kart = eu; _pos.text = "%dº" % e.lugar; _pos.visible = not Jogo.modo in ["tempo", "passeio"]; _pos.add_theme_color_override("font_color", [Visual.AM, Color("#e6ecf5"), Color("#f0a35c")][e.lugar - 1] if e.lugar <= 3 else Color.WHITE)
	var cont: bool = corrida.pista.fechado; var normal: String = "Volta %d de %d" % [clampi(e.volta, 1, int(corrida.pista.J.voltas)), int(corrida.pista.J.voltas)] if cont else "Faltam %.1f km" % (maxf(0, corrida.total - e.prog) / 1000.0); var tempo_txt := Jogo.tempo(maxf(.001, corrida.t if not e.fim else e.tempo_final)); var cor := Visual.AM
	match Jogo.modo:
		"eliminacao": normal = "Restam %d karts" % corrida._vivos().size(); tempo_txt = "Corte em %d s" % ceili(corrida.restam); cor = Color("#ff6a5a") if corrida.restam < 6.0 else Visual.AM
		"batalha": normal = "Balões: %d" % maxi(0, e.vidas); tempo_txt = Jogo.tempo(maxf(.001, corrida.restam)); cor = Color("#ff6a5a") if corrida.restam < 20.0 else Visual.AM
		"moedas": normal = "Moedas: %d" % e.moedas; tempo_txt = Jogo.tempo(maxf(.001, corrida.restam)); cor = Color("#ff6a5a") if corrida.restam < 15.0 else Visual.AM
		"passeio": normal = "Pontos vistos: %d de %d" % [corrida._nomes_marcos().filter(func(n): return corrida.vistos.has(n)).size(), corrida._nomes_marcos().size()]
	_vol.text = normal; _tmp.text = tempo_txt; _tmp.add_theme_color_override("font_color", cor); _vel.text = str(int(absf(e.vel) * 3.6)); _moe.text = str(e.moedas)
	var r: String = corrida.pista.rua(e.s); if r != _rua.text: _rua.text = r; _bai.text = corrida.pista.J.bairro; _placa.reset_size()
	var alto: bool = cam_dentro(); _marco.anchor_top = 0.0 if alto else 1.0; _marco.anchor_bottom = _marco.anchor_top; _marco.offset_top = 58.0 if alto else -128.0; _marco.offset_bottom = 152.0 if alto else -34.0
	_tm -= d; _marco.modulate.a = move_toward(_marco.modulate.a, 1.0 if _tm > 0 else 0.0, d * 4); _ta -= d; _av.modulate.a = move_toward(_av.modulate.a, 1.0 if _ta > 0 else 0.0, d * 6)
	_contra.visible = e.contramao > .8 and not e.fim; _item.queue_redraw(); _calor.queue_redraw()
	if Engine.get_process_frames() % 12 == 0 and not Jogo.modo in ["tempo", "passeio"]:
		var o: Array = corrida.karts.duplicate(); o.sort_custom(func(a, b): return a.lugar < b.lugar)
		while _lista.get_child_count() < o.size(): var l := Visual.rotulo("", 20, Color.WHITE, false, 7); _lista.add_child(l)
		for i in o.size(): var l: Label = _lista.get_child(i); l.text = "%d  %s%s" % [i + 1, Jogo.PILOTOS[o[i].id][0].replace("Tung Tung Tung", "Tung Tung"), "  " + "●".repeat(maxi(0, o[i].vidas)) if Jogo.modo == "batalha" else "  %d" % o[i].moedas if Jogo.modo == "moedas" else ""]; l.modulate.a = .4 if o[i].fora_jogo else 1.0; l.add_theme_color_override("font_color", Visual.AM if o[i] == e else Color.WHITE)
func _des_item() -> void:
	if Jogo.modo in ["tempo", "passeio"] and eu.item == "": return
	var e: Kart = eu; var z := _item.size; _item.draw_style_box(Visual.caixa(Color(.04, .13, .33, .78), 20, Color.WHITE, 5), Rect2(Vector2.ZERO, z)); var it := e.item
	if it == "": return
	if e.sorteio > 0.0: it = ITENS[int(Time.get_ticks_msec() / 85) % ITENS.size()]
	_item.draw_texture_rect(_icones[it], Rect2(z * .06, z * .88), false)
	if e.sorteio <= 0.0:
		var f := Visual.fonte_texto(); _item.draw_string_outline(f, Vector2(z.x + 12, z.y * .60), NOMES[it] + (" ×%d" % e.qtd if e.qtd > 1 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 9, Color("#0b1c40")); _item.draw_string(f, Vector2(z.x + 12, z.y * .60), NOMES[it] + (" ×%d" % e.qtd if e.qtd > 1 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
func _botao(t: String, f: Callable) -> Button: var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(330, 54); b.pressed.connect(func(): Som.toca("clique", 1.0, -6.0); f.call()); return b
## Pausa e resultado cobrem a janela inteira, também na tela dividida.
var _cg: Control
func _geral() -> Control:
	if not Jogo.dois: return self
	if _cg == null: var cl := CanvasLayer.new(); cl.layer = 20; cl.process_mode = PROCESS_MODE_ALWAYS; corrida.add_child(cl); _cg = Control.new(); _cg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _cg.theme = Visual.tema(); _cg.process_mode = PROCESS_MODE_ALWAYS; cl.add_child(_cg)
	return _cg
func _painel(larg: float) -> Array:
	var fu := ColorRect.new(); fu.color = Color(.03, .08, .22, .62); fu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _geral().add_child(fu); var ce := CenterContainer.new(); ce.set_anchors_and_offsets_preset(PRESET_FULL_RECT); fu.add_child(ce); var p := PanelContainer.new(); var sb := Visual.caixa(Visual.AZ, 18); sb.set_content_margin_all(28); p.add_theme_stylebox_override("panel", sb); p.custom_minimum_size.x = larg; ce.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v); return [fu, v]
func pausa() -> void:
	if _pausa: _pausa.queue_free(); _pausa = null; get_tree().paused = false; return
	get_tree().paused = true; var p := _painel(390); _pausa = p[0]; p[1].add_child(Visual.rotulo("Pausa", 52, Color.WHITE, true)); var b := _botao("Continuar", pausa); p[1].add_child(b); p[1].add_child(_botao("Recomeçar", func(): Jogo.ir_corrida())); p[1].add_child(_botao("Sair para o menu", func(): Jogo.ir_menu())); b.grab_focus()
func _segue() -> void:
	if Jogo.proxima_etapa(): Jogo.ir_corrida()
	else: Jogo.args["podio"] = 1; Jogo.ir_menu()
func resultado(T: Array) -> void:
	for q in corrida.jogs: q.hud._jogo.visible = false
	var copa: bool = Jogo.modo == "copa"
	if copa: for q in T: Jogo.copa_pontos[q[0]] += q[3]
	var p := _painel(720); var v: VBoxContainer = p[1]; v.add_theme_constant_override("separation", 6); v.add_child(Visual.rotulo(("%s, %s" % [Jogo.MODOS[Jogo.modo][0], corrida.pista.J.nome] if Jogo.modo in ["eliminacao", "batalha", "moedas"] else corrida.pista.J.nome) if not copa else "Copa Pernambuco, etapa %d de %d" % [Jogo.copa_etapa + 1, Jogo.PISTAS.size()], 42, Color.WHITE, true))
	if corrida.recorde_novo: v.add_child(Visual.rotulo("Novo recorde seu nesta pista!", 22, Visual.AM))
	for i in T.size():
		var q: Array = T[i]; var l := PanelContainer.new(); l.add_theme_stylebox_override("panel", Visual.caixa(Visual.AM if q[2] else Color(1, 1, 1, .10), 7)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); l.add_child(h); var c := Color("#10254f") if q[2] else Color.WHITE
		for w in [["%dº" % (i + 1), 60, true], [Jogo.PILOTOS[q[0]][0], 270, false], [q[4], 170, false], ["+%d  (%d)" % [q[3], Jogo.copa_pontos[q[0]]] if copa else "", 120, false]]: var r := Visual.rotulo(w[0], 23, c, w[2]); r.custom_minimum_size.x = w[1]; h.add_child(r)
		v.add_child(l)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 14); v.add_child(hb); var b: Button
	if copa: b = _botao("Próxima etapa" if Jogo.copa_etapa < Jogo.PISTAS.size() - 1 else "Ver o pódio", _segue)
	else: b = _botao("Correr de novo", func(): Jogo.ir_corrida())
	hb.add_child(b); hb.add_child(_botao("Menu", func(): Jogo.ir_menu())); b.grab_focus()
