class_name TelaOpcoes extends Control
## Opções no estilo do resto da interface: uma fita por ajuste, trocada com as setas ou com o mouse.
signal voltar
var sel := 0; var _t := 0.0; var _e: Array[float] = []; var _arr := -1; var aba := 0; var sobre := false      # sobre: aberta por cima da pausa
var L := []      # nome, tipo (lista, nivel, chave, acao), chave do cfg, opções, explicação
const ABAS := ["Vídeo", "Som", "Controles"]
func _toca() -> bool: return DisplayServer.is_touchscreen_available() or Jogo.args.has("toque")
func _abre(a: int) -> void:
	aba = posmod(a, ABAS.size()); sel = 0; _arr = -1; _t = 0.0
	match aba:
		0:
			L = [["Gráficos", "lista", "qualidade", Jogo.QUALIDADES, "Cada nível soma sombra, público, reflexo e nitidez. Se o jogo engasgar, baixe um nível."], ["Quadros", "lista", "quadros", ["30", "Equilibrado", "60"], "Quanto menos quadros, menos o aparelho esquenta. O Equilibrado acompanha a tela e a temperatura."] if Jogo.movel() else ["Quadros", "lista", "quadros", ["30", "60", "Livre"], "Imagens por segundo. Em computadores simples, 30 firmes ficam melhores que 60 falhando."], ["Fluidez", "chave", "fluidez", ["Fixa", "Automática"], "Automática ajusta a nitidez sozinha para segurar os quadros e, no celular, para esfriar o aparelho."]]
			if Jogo.avancado(): L.append(["Desfoque", "chave", "desfoque", ["Não", "Sim"], "Borrão de movimento e linhas de velocidade."])
			if not OS.has_feature("web") and not OS.has_feature("mobile"): L.append(["Tela cheia", "chave", "tela_cheia", ["Não", "Sim"], "Ocupa o monitor inteiro."])
			L.append(["Medidor", "chave", "medidor", ["Não", "Sim"], "Mostra na corrida os quadros por segundo e o tempo que a imagem e o jogo gastam."])
		1: L = [["Música", "nivel", "musica", [], "Volume da orquestra de frevo."], ["Efeitos", "nivel", "efeitos", [], "Motores, itens, torcida e batidas."], ["Narração", "nivel", "narracao", [], "A voz que conta a corrida. No zero, ela se cala."]]
		2:
			L = [["Acelerar", "chave", "acelera", ["Manual", "Automático"], "No automático o kart acelera sozinho e você cuida de virar, frear e derrapar. Vale para toque, controle e teclado."]]
			if _toca():
				L.append(["Virar", "lista", "dirige", ["Deslizar", "Botões", "Inclinar"], "Deslize o polegar, use as duas setas na tela ou vire o aparelho como um volante."])
				if int(Jogo.cfg.dirige) == 2: L.append_array([["Inclinação", "nivel", "incl", [], "Sensibilidade: quanto maior, menos é preciso inclinar."], ["Centro", "acao", "incl_zero", ["Centralizar agora"], "Segure o aparelho do jeito que você joga e toque no botão."], ["Sentido", "chave", "incl_inv", ["Normal", "Invertido"], "Se o kart virar para o lado contrário do aparelho, inverta."]])
			L.append_array([["Volante", "lista", "direcao", ["Suave", "Normal", "Rápida"], "Quanto o kart responde a cada toque na direção."], ["Ajuda", "chave", "ajuda", ["Não", "Sim"], "O kart aponta de leve para dentro da rua. Bom para quem está começando."], ["Vibração", "chave", "vibra", ["Não", "Sim"], "O controle ou o celular treme nas batidas e nos turbos."]])
	_e.clear(); for i in L.size(): _e.append(0.0)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; _abre(int(Jogo.args.get("aba", 0))); grab_focus.call_deferred()
func _r_aba(i: int) -> Rect2: return Rect2(430 + i * 206, 20, 186, 44)
func _linha(i: int) -> Rect2: return Rect2(96 + (L.size() - 1 - i) * 65 * Des.INC, 92 + i * 65, 700, 55)
func _campo(i: int) -> Rect2: var r := _linha(i); return Rect2(r.position.x + 232, r.position.y + 7, 446, 41)
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _val(i: int) -> float: return float(Jogo.cfg[L[i][2]]) if L[i][1] != "acao" else 0.0
func _poe(i: int, v: float) -> void:
	var q: Array = L[i]
	if q[1] == "nivel": v = clampf(snappedf(v, .1), 0, 1)
	elif q[1] == "chave": v = float(posmod(int(v), 2))
	else: v = clampf(v, 0, q[3].size() - 1)
	if is_equal_approx(v, _val(i)): return
	Jogo.cfg[q[2]] = v if q[1] == "nivel" else bool(int(v)) if q[1] == "chave" else int(v); _e[i] = 1.0
	match q[2]:
		"qualidade": Jogo.troca_qualidade()
		"quadros": Jogo.aplica_tela()
		"dirige": var k := sel; _abre(2); _t = 1.0; sel = k; if int(v) == 2: _centra()
		"vibra": Jogo.treme_mao(.6, .6, .2)
		"fluidez": Jogo._fluido = 1.0; Jogo._poe_escala()
		"tela_cheia": Jogo.aplica_tela()
		"musica", "efeitos": Som.aplica()
		"narracao": Som.aplica(); Som.narra("vai", 2)
	Jogo.salva(); Som.toca("clique", 1.4, -8.0)
func _centra() -> void: Jogo.cfg.incl_zero = preload("res://scripts/toque.gd").inclinacao(); Jogo.salva()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: _abre(aba + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)); accept_event(); Som.toca("clique", 1.25, -12.0); return
	if e is InputEventKey and e.pressed and e.keycode in [KEY_Q, KEY_E]: _abre(aba + (1 if e.keycode == KEY_E else -1)); accept_event(); Som.toca("clique", 1.25, -12.0); return
	if sobre and e.is_action_pressed("ui_cancel"): accept_event(); Som.toca("clique", .8, -6.0); voltar.emit(); return
	if e.is_action_pressed("ui_up", true): sel = posmod(sel - 1, L.size()); accept_event(); Som.toca("clique", 1.25, -12.0)
	elif e.is_action_pressed("ui_down", true): sel = posmod(sel + 1, L.size()); accept_event(); Som.toca("clique", 1.25, -12.0)
	elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
		var d := -1.0 if e.is_action_pressed("ui_left", true) else 1.0; accept_event()
		if L[sel][1] != "acao": _poe(sel, _val(sel) + d * (.1 if L[sel][1] == "nivel" else 1.0))
	elif e.is_action_pressed("ui_accept"):
		accept_event()
		if L[sel][1] == "chave": _poe(sel, _val(sel) + 1.0)
		elif L[sel][1] == "acao": _clica(sel, 0.0)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_arr = -1
		if not e.pressed: return
		if Geometry2D.is_point_in_polygon(e.position, Des.cantos(_r_voltar())): Som.toca("clique", .8, -6.0); voltar.emit(); return
		for i in ABAS.size(): if Geometry2D.is_point_in_polygon(e.position, Des.cantos(_r_aba(i).grow(6))): _abre(i); Som.toca("clique", 1.25, -12.0); return
		for i in L.size():
			if _linha(i).has_point(e.position): sel = i; var c := _campo(i); if c.grow(8).has_point(e.position): _clica(i, (e.position.x - c.position.x) / c.size.x)
	elif e is InputEventMouseMotion:
		if _arr >= 0: var c := _campo(_arr); _poe(_arr, (e.position.x - c.position.x) / c.size.x)
func _clica(i: int, f: float) -> void:
	if L[i][1] == "nivel": _arr = i; _poe(i, f)
	elif L[i][1] == "acao": _centra(); _e[i] = 1.0; Som.toca("clique", 1.4, -8.0)
	else: _poe(i, float(clampi(int(f * L[i][3].size()), 0, L[i][3].size() - 1)))
var _ass := []
func _process(d: float) -> void:
	_t += d
	var mexe := false
	for i in _e.size(): if _e[i] > 0.0: _e[i] = move_toward(_e[i], 0.0, d * 4.0); mexe = true
	var a := [sel, aba, size, L.size(), _arr, L.map(func(q): return _val(L.find(q)) if q[1] != "acao" else 0.0)]
	if mexe or sobre or _t < 1.8 or a != _ass: _ass = a; queue_redraw()
func _draw() -> void:
	if size.x < 100: return
	if sobre: draw_rect(Rect2(Vector2.ZERO, size), Color(.05, .09, .28, .93)); Des.fitas(self, size, _t, .05)
	var T := Des.TINTA; var rv := _r_voltar(); Des.quadro(self, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, 0), 0.0); Des.texto(self, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12}); Des.texto(self, Des.t(), Vector2(204, 54), "Opções", 38, Color.WHITE, {ow = 13, inc = .14})
	for i in ABAS.size(): var ra := _r_aba(i); var na := i == aba; Des.quadro(self, ra, Des.OURO if na else Color("#33429c"), Des.BRASA if na else Des.NOITE, Color(1, 1, 1, .9 if na else .25), 2.5 if na else 1.0, na); Des.texto(self, Des.t(), ra.get_center() + Vector2(0, 9), ABAS[i], 25, Color.WHITE, {al = 1, ow = 8, inc = .12})
	for i in L.size():
		var q: Array = L[i]; var on := i == sel; var ent := Des.mola(_t * 2.6 - i * .14); var r := _linha(i); r.position.x -= (1.0 - ent) * 700.0; var c := _campo(i); c.position.x -= (1.0 - ent) * 700.0
		Des.quadro(self, r.grow(2.0 if on else 0.0), Des.VERM.lightened(.08) if on else Color("#2b4fae"), Des.BRASA if on else Color("#16296b"), Des.OURO if on else Color(1, 1, 1, .6), 3.5 if on else 2.0)
		if on: Des.reticula(self, Rect2(r.position + Vector2(0, 30), Vector2(r.size.x, 38)), Color(Des.OURO, .18))
		Des.texto(self, Des.t(), Vector2(r.position.x + 28, r.get_center().y + 11), q[0], 31, Color.WHITE, {ow = 10, inc = .12})
		if q[1] == "nivel":
			for k in 10: var b := Rect2(c.position.x + k * 38.0, c.position.y + 19 - k * 1.6, 31, 14 + k * 3.2); var ch := _val(i) * 10.0 > k + .5; Des.placa(self, b.grow(2.5), T); Des.placa(self, b, Des.OURO if ch else Color("#2b3a86"), Color("#ffb01f") if ch else Color("#222e70"))
			Des.texto(self, Des.t(), Vector2(c.end.x + 4, r.get_center().y + 10), str(roundi(_val(i) * 100)), 27, Color.WHITE, {al = 2, ow = 9})
		else:
			var n: int = q[3].size(); var g := 10.0; var w := (c.size.x - g * (n - 1)) / n
			for k in n:
				var b := Rect2(c.position.x + k * (w + g), c.position.y, w, c.size.y); var at: bool = int(_val(i)) == k and q[1] != "acao" or q[1] == "acao" and _e[i] > 0.0; var p := b.grow(_e[i] * 3.0 if at else 0.0); Des.placa(self, p.grow(3), T); Des.placa(self, p, Des.OURO if at else Color("#2f3f92"), Color("#ffae1c") if at else Color("#222e70")); Des.texto(self, Des.t(), p.get_center() + Vector2(0, 8), q[3][k], 23, T if at else Color(1, 1, 1, .85), {al = 1, ow = 0 if at else 7})
	Des.texto(self, Des.g(), Vector2(92, 640), L[sel][4], 22, Color.WHITE, {ow = 8}); Des.texto(self, Des.g(), Vector2(92, 676), "Toque para mudar. As mudanças valem na hora." if _toca() and not Jogo.controle else "Cima e baixo escolhem, esquerda e direita mudam%s. As mudanças valem na hora." % (", LB e RB trocam de página" if Jogo.controle else ", Q e E trocam de página"), 19, Color(1, 1, 1, .8), {ow = 6})
