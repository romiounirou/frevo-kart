class_name Senha extends CanvasLayer
## Entrada do modo secreto: sete toques seguidos no nome do jogo, na tela de título, e a senha.
const SENHA := "143a4be196a822a4c6bffaecc326079f8153c5efdd99d1356c4ae8f106ee2037"      # sha256: a senha não fica escrita no código
const TOQUES := 7
const JANELA := .83            # segundos entre um toque e o outro
const NOME := Rect2(20, 10, 600, 280)      # onde o nome do jogo aparece no título
signal entrou
signal saiu
var tela: Control; var rects: Array = []; var texto := ""; var erro := 0.0; var _t := 0.0

func _ready() -> void:
	layer = 40; tela = Control.new(); tela.mouse_filter = Control.MOUSE_FILTER_STOP; tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tela.draw.connect(_desenha); add_child(tela)
static func certa(s: String) -> bool: return s.to_lower().strip_edges().sha256_text() == SENHA
func _process(d: float) -> void:
	_t += d; erro = maxf(0.0, erro - d); tela.queue_redraw()
func _input(e: InputEvent) -> void:      # nada passa para o menu de baixo enquanto a senha está aberta
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed: return
		var k: int = e.physical_keycode
		if k == KEY_ESCAPE: _aperta("sai", "")
		elif k == KEY_BACKSPACE: _aperta("apaga", "")
		elif k in [KEY_ENTER, KEY_KP_ENTER]: _aperta("ok", "")
		elif e.unicode > 32: _aperta("letra", char(e.unicode).to_lower())
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
		for r in rects: if (r[0] as Rect2).has_point(e.position): _aperta(r[1], r[2]); return
	elif e.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		if e.is_pressed(): _aperta("sai", "")
	elif e is InputEventJoypadButton or e is InputEventAction: get_viewport().set_input_as_handled()
func _aperta(q: String, v: String) -> void:
	Som.toca("clique", 1.2, -10.0)
	match q:
		"letra": if texto.length() < 24: texto += v
		"apaga": texto = texto.left(-1)
		"sai": saiu.emit(); queue_free()
		"ok":
			if certa(texto): texto = ""; entrou.emit(); queue_free()
			else: texto = ""; erro = 1.5; Som.toca("clique", .6, -4.0)
func _b(r: Rect2, s: String, q: String, v := "", ouro := false, fs := 32) -> void: rects.append([r.grow(3), q, v]); botao(tela, r, s, ouro, fs)
static func botao(c: CanvasItem, r: Rect2, s: String, on := false, fs := 20) -> void:
	Des.quadro(c, r, Des.OURO if on else Color("#234bb8"), Color("#f0a01a") if on else Color("#16307f"), Color(1, 1, 1, .9), 2.0, false, .10); var f := Des.t()
	while fs > 11 and Des.larg(f, s, fs) > r.size.x - 14: fs -= 1
	Des.texto(c, f, r.get_center() + Vector2(0, fs * .35), s, fs, Des.TINTA if on else Color.WHITE, {al = 1, ow = 0 if on else 5})
func _desenha() -> void:
	rects = []; var S := tela.size; var cx := S.x * .5; tela.draw_rect(Rect2(Vector2.ZERO, S), Color(.02, .04, .14, .90)); Des.fitas(tela, S, _t, .05)
	Des.letreiro(tela, Vector2(cx, 112), "Modo secreto", 58, Color.WHITE, Des.AZUL, 1); var tr := sin(erro * 66.0) * erro * 7.0; var r := Rect2(cx - 260 + tr, 150, 520, 62); var ruim := erro > 0.0
	Des.quadro(tela, r, Color("#0c1a4d"), Color("#0c1a4d"), Des.VERM if ruim else Des.OURO, 4.0, true, .06)
	Des.texto(tela, Des.t(), Vector2(r.get_center().x, 191), "Senha errada" if ruim else "•".repeat(texto.length()) if texto != "" else "Digite a senha", 30, Color("#ff9a8a") if ruim else Color.WHITE if texto != "" else Color(1, 1, 1, .5), {al = 1, ow = 6})
	var ls := ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
	for j in 3:
		var n: int = ls[j].length()
		for i in n: _b(Rect2(cx - n * 41 + i * 82 + 5, 250 + j * 78, 72, 62), ls[j][i].to_upper(), "letra", ls[j][i], false, 34)
	_b(Rect2(cx - 330, 500, 200, 60), "Voltar", "sai"); _b(Rect2(cx - 100, 500, 200, 60), "Apagar", "apaga"); _b(Rect2(cx + 130, 500, 200, 60), "Entrar", "ok", "", true)
