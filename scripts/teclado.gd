class_name Teclado extends CanvasLayer
## Teclado da casa, para o apelido, o código e o endereço da sala: responde a toque, mouse, controle e teclado de verdade, em qualquer aparelho.
signal pronto(txt: String)
signal saiu
var titulo := ""; var dica := ""; var vazio := ""; var texto := ""; var numeros := false; var codigo := false; var url := false; var maximo := 12; var ok_txt := "Pronto"; var curto := true      # curto: um código de cinco letras também serve
var confere := Callable()       # recebe o texto e devolve por que ele não serve, ou ""
var servico := ""; var _colado := ""      # o serviço de salas que veio num convite colado, e o código dele
var tela: Control; var _q := []; var _sel := -1; var _t := 0.0; var _erro := ""; var _te := 0.0; var _novo := true
const LETRAS := ["1234567890", "qwertyuiop", "asdfghjklç", "zxcvbnm.-'", "ãáâéêíóôõú"]
const NUMEROS := ["123", "456", "789", ".0:"]
const PEDACOS := [":", "/", "_", ".com", ".dev", ".net", ".org", ".br"]
func _ready() -> void:
	layer = 40; tela = Control.new(); tela.mouse_filter = Control.MOUSE_FILTER_STOP; tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tela.draw.connect(_desenha); add_child(tela); _monta.call_deferred()
func _monta() -> void:
	_q = []; var cx := tela.size.x * .5; var topo := maxf(0.0, tela.size.y - 720.0) * .4
	if numeros:
		for j in 4: for i in 3: _poe(Rect2(cx - 330 + i * 112, topo + 262 + j * 88, 100, 76), NUMEROS[j][i], "letra", 42)
		for i in 4: _poe(Rect2(cx + 40, topo + 262 + i * 88, 290, 76), ["Apagar", "Colar", ok_txt, "Voltar"][i], ["apaga", "cola", "ok", "sai"][i], 32)
	elif codigo:
		for i in 27: _poe(Rect2(cx - 418 + (i % 9) * 94 + (1 - i / 9) * 8, topo + 270 + (i / 9) * 86, 84, 74), Rede.LETRAS[i], "letra", 40)
		for i in 4: _poe(Rect2(cx - 418 + i * 214, topo + 556, 196, 68), ["Voltar", "Colar", "Apagar", ok_txt][i], ["sai", "cola", "apaga", "ok"][i], 30)
	else:
		for j in 5: for i in 10: if j < 4 or not url: _poe(Rect2(cx - 410 + i * 82 + (2 - j) * 6, topo + 246 + j * 66, 72, 56), LETRAS[j][i], "letra", 32)
		if url: for i in PEDACOS.size(): _poe(Rect2(cx - 422 + i * 102.5, topo + 510, 92, 56), PEDACOS[i], "letra", 28)
		for i in 4: _poe(Rect2(cx - 418 + [0, 200, 440, 640][i], topo + 586, [184, 224, 184, 184][i], 62), ["Voltar", "Colar" if url else "Espaço", "Apagar", ok_txt][i], ["sai", "cola" if url else "espaco", "apaga", "ok"][i], 28)
	if _sel < 0: _sel = _q.find_custom(func(k): return k[2] == "ok") if texto != "" else 0
func _poe(r: Rect2, s: String, f: String, tam: int) -> void: _q.append([r, s, f, tam])
func _process(d: float) -> void: _t += d; _te = maxf(0.0, _te - d); tela.queue_redraw()
func _maiuscula() -> bool: return not numeros and not codigo and not url and (texto == "" or texto.ends_with(" "))
func _escreve(s: String) -> void:
	if codigo:
		var c := Rede.codigo_no_texto(s) if s.length() > 1 else ""
		if c != "":
			texto = c; _colado = c; servico = Rede.servico_no_texto(s) if c.length() == 5 else ""; if servico == Rede.servico(): servico = ""
			if servico != "": curto = true
		elif s.length() == 1 and s.to_upper() in Rede.LETRAS: texto = (texto + s.to_upper()).left(maximo)
		elif s.length() == 1: _erro = "O código não tem vogais nem L, 0 e 1."; _te = 2.6
		if texto.length() == maximo or curto and texto.length() == 5: _sel = _q.find_custom(func(k): return k[2] == "ok")      # completo: falta só confirmar
		return
	if _novo and numeros and s.length() > 6: texto = ""      # colar um endereço inteiro troca o que estava lá
	_novo = false
	for l in s: if texto.length() < maximo and l.unicode_at(0) >= 32: texto += l
func _aperta(k: Array) -> void:
	Som.toca("clique", 1.2, -10.0)
	match k[2]:
		"letra": _escreve(k[1].to_upper() if _maiuscula() else k[1])
		"espaco": if texto != "" and not texto.ends_with(" "): _escreve(" ")
		"apaga": texto = texto.left(-1); _novo = false
		"cola": _cola()
		"sai": saiu.emit(); queue_free()
		"ok":
			var m: String = confere.call(texto) if confere.is_valid() else ""
			if m != "": _erro = m; _te = 2.6; Som.toca("clique", .6, -4.0)
			else: pronto.emit(texto.strip_edges()); queue_free()
## O serviço do convite, enquanto o código na tela ainda é o dele.
func do_convite() -> String: return servico if texto == _colado else ""
func _cola() -> void:
	var antes := texto; var x := DisplayServer.clipboard_get().strip_edges(); _escreve(x.left(400) if codigo else x.get_slice("\n", 0).left(80))
	if codigo and texto == antes: _erro = "Não achei um código no que foi copiado."; _te = 2.6
func _faz(f: String) -> void: for k in _q: if k[2] == f: _aperta(k); return
func _anda(d: Vector2) -> void:
	if _q.is_empty(): return
	var a: Rect2 = _q[maxi(0, _sel)][0]; var m := 1e9; var alvo := _sel
	for i in _q.size():
		var v: Vector2 = (_q[i][0] as Rect2).get_center() - a.get_center(); var ao := v.dot(d); if i == _sel or ao < 14.0: continue
		var e := ao + absf(v.x if d.x == 0.0 else v.y) * 2.6; if e < m: m = e; alvo = i
	if alvo != _sel: _sel = alvo; Som.toca("clique", 1.4, -14.0)
func _input(e: InputEvent) -> void:      # nada passa para a tela de baixo
	if e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag: return
	get_viewport().set_input_as_handled()
	if e is InputEventKey:
		if not e.pressed: return
		if e.is_command_or_control_pressed():
			if e.keycode == KEY_V: _cola()
			return
		match e.keycode:
			KEY_ESCAPE: _faz("sai"); return
			KEY_BACKSPACE: _faz("apaga"); return
			KEY_ENTER, KEY_KP_ENTER: _faz("ok"); return
			KEY_UP: _anda(Vector2.UP); return
			KEY_DOWN: _anda(Vector2.DOWN); return
			KEY_LEFT: _anda(Vector2.LEFT); return
			KEY_RIGHT: _anda(Vector2.RIGHT); return
		if e.unicode >= 32: _escreve(char(e.unicode)); Som.toca("clique", 1.3, -14.0)
	elif e is InputEventMouseButton:
		if not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
		for i in _q.size(): if (_q[i][0] as Rect2).grow(5).has_point(e.position): _sel = i; _aperta(_q[i]); return
	elif e.is_action_pressed("ui_cancel"): _faz("apaga" if e is InputEventJoypadButton and texto != "" else "sai")
	elif e.is_action_pressed("ui_accept") and _sel >= 0: _aperta(_q[_sel])
	else: for d in [["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN], ["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT]]: if e.is_action_pressed(d[0], true): _anda(d[1])
func _desenha() -> void:
	var S := tela.size; var cx := S.x * .5; var topo := maxf(0.0, S.y - 720.0) * .4; tela.draw_rect(Rect2(Vector2.ZERO, S), Color(.02, .04, .14, .92)); Des.fitas(tela, S, _t, .05)
	Des.letreiro(tela, Vector2(cx, topo + 92), titulo, 52, Color.WHITE, Des.AZUL, 1); var ruim := _te > 0.0; var tr := sin(_te * 60.0) * maxf(0.0, _te - 2.1) * 16.0; var r := Rect2(cx - 330 + tr, topo + 122, 660, 66)
	if codigo: _casas(Vector2(cx + tr, topo + 166), ruim)
	else: _campo(r, ruim)
	Des.texto(tela, Des.g(), Vector2(cx, topo + (244 if codigo else 222)), _erro if ruim else dica if do_convite() == "" else "Esta sala usa o serviço " + servico.get_slice("://", 1) + ", que veio no convite.", 21, Color("#ff9a8a") if ruim else Color(1, 1, 1, .85), {al = 1, ow = 6})
	for i in _q.size(): var k: Array = _q[i]; _tecla(k[0], k[1].to_upper() if k[2] == "letra" and _maiuscula() else k[1], i == _sel, k[2] == "ok", k[3])
func _campo(r: Rect2, ruim: bool) -> void:
	Des.quadro(tela, r, Color("#0c1a4d"), Color("#0c1a4d"), Des.VERM if ruim else Des.OURO, 4.0, true, .06); var s := texto if texto != "" else vazio; var tam := 38
	while tam > 18 and Des.larg(Des.t(), s, tam) > r.size.x - 60.0: tam -= 1
	Des.texto(tela, Des.t(), Vector2(r.get_center().x, r.get_center().y + tam * .35), s, tam, Color.WHITE if texto != "" else Color(1, 1, 1, .42), {al = 1, ow = 8})
	if fmod(_t, 1.0) < .55: var w := Des.larg(Des.t(), texto, tam); tela.draw_rect(Rect2(r.get_center().x + w * .5 + 4, r.position.y + 14, 4, r.size.y - 28), Des.OURO)
## Uma casa para cada letra do código.
func _casas(c: Vector2, ruim: bool) -> void:
	var dez := texto.length() > 5 or not curto; var n := 10 if dez else 5; var l := 60.0 if dez else 82.0; var e := 64.0 if dez else 96.0; var h := 74.0 if dez else 84.0
	for i in n:
		var r := Rect2(c.x + (i - (n - 1) * .5) * e - l * .5 + (0.0 if not dez else -9.0 if i < 5 else 9.0), c.y - h * .5, l, h); var vez := i == texto.length(); Des.quadro(tela, r, Color("#0c1a4d"), Color("#12266b"), Des.VERM if ruim else Des.OURO if vez or i < texto.length() else Color(1, 1, 1, .5), 4.0 if vez else 2.5, true, .10)
		if i < texto.length(): Des.texto(tela, Des.t(), r.get_center() + Vector2(0, 17 if dez else 21), texto[i], 48 if dez else 60, Color.WHITE, {al = 1, ow = 12})
		elif vez and fmod(_t, 1.0) < .55: tela.draw_rect(Rect2(r.get_center().x - 16, r.end.y - 20, 32, 5), Des.OURO)
func _tecla(r: Rect2, s: String, on: bool, ouro: bool, tam: int) -> void:
	if on: r = r.grow(2.0)
	Des.quadro(tela, r, Des.VERM.lightened(.1) if on else Des.OURO if ouro else Color("#234bb8"), Des.BRASA if on else Color("#f0a01a") if ouro else Color("#16307f"), Des.OURO if on else Color(1, 1, 1, .85), 3.0 if on else 2.0, false, .10); while tam > 12 and Des.larg(Des.t(), s, tam) > r.size.x - 14.0: tam -= 1
	Des.texto(tela, Des.t(), r.get_center() + Vector2(0, tam * .35), s, tam, Des.TINTA if ouro and not on else Color.WHITE, {al = 1, ow = 0 if ouro and not on else 6})
