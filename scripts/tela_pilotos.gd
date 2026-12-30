class_name TelaPilotos extends Control
## Seleção de pilotos: nome gigante, atributos e uma fileira de retratos inclinados. O kart 3D é da vitrine do menu, por trás.
signal escolheu(id: String)
signal voltar
signal mostra(id: String)
var jogador := 0; var ocupado := {}; var sel := 0      # ocupado: piloto → de quem é
var _t := 0.0; var _ts := 0.0; var _x: Array[float] = []; var _w: Array[float] = []; var _h: Array[float] = []; var _b: Array[float] = [0.0, 0.0, 0.0, 0.0]; var _ids: Array = Jogo.PILOTOS.keys()
const TX := {
	"passista": "Dança frevo no asfalto e faz curva como quem gira sombrinha.", "amandinha": "Entra na curva em plié e sai em pirueta.", "mel": "Cabelo no olho, língua para fora e faro para atalho.", "passinho": "Cabelo na régua, corrente no peito e grave no porta-malas.", "governo": "Ganhou a camisa do governo e corre com ela até domingo.", "caboclo": "Trouxe a gola bordada da Zona da Mata e não freia para ninguém.", "boneco": "Saiu de Olinda, pesa como um bonde e só cresce na descida.",
	"ursa": "Pede dinheiro na largada e troca empurrão no resto da corrida.", "galo": "Acorda a cidade inteira e larga na frente de todo mundo.", "tubarao": "Rápido na reta da praia, meio bravo no trânsito.",
	"caranguejo": "Leve, elétrico e com um pé na lama e outro no acelerador.", "papangu": "Veio de Bezerros mascarado e equilibrado em tudo.", "quackbo": "Pato de guerra, bandana vermelha e nenhuma paciência.", "sahur": "Tora de madeira, taco na mão e velocidade de assustar.",
	"capivara": "Mora na beira do Capibaribe e nunca viu motivo para estresse.", "maestro": "Marca o compasso com a batuta e a curva com o pneu.", "boi": "Veludo, lantejoula e meia tonelada de Carnaval.", "cangaceira": "Chapéu de couro, óculos redondos e pontaria boa.",
}
var _cam_: Control; var _viv: Control; var _ass := []      # camada parada (só se refaz quando algo muda) e camada viva (botão e cartão escolhido)
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; sel = maxi(0, _ids.find(Jogo.piloto))
	for i in _ids.size(): _x.append(0.0); _w.append(0.0); _h.append(0.0)
	_cam_ = Control.new(); _viv = Control.new()
	for q in [[_cam_, _des_base], [_viv, _des_vivo]]: var c: Control = q[0]; c.mouse_filter = MOUSE_FILTER_IGNORE; c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.draw.connect(q[1]); add_child(c)
	_arruma(1.0); grab_focus.call_deferred(); mostra.emit(_ids[sel])
func _troca(i: int, d := 1) -> void:
	i = posmod(i, _ids.size())
	for k in _ids.size(): if ocupado.has(_ids[i]): i = posmod(i + d, _ids.size())
	if i == sel or ocupado.has(_ids[i]): return
	sel = i; _ts = 0.0; Som.toca("clique", 1.25, -10.0); mostra.emit(_ids[sel])
func _livre(i := -1) -> bool: return Carreira.piloto_livre(_ids[sel if i < 0 else i])
func _confirma() -> void:
	if ocupado.has(_ids[sel]): _ts = 0.0; Som.toca("clique", .5, -4.0); return
	if not _livre(): _ts = 0.0; Som.toca("clique", .5, -4.0); Som.narra("trancado", 1); return
	Som.toca("clique", .8, -4.0); escolheu.emit(_ids[sel])
func _meio() -> int: return ceili(_ids.size() / 2.0)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true): _troca(sel - 1, -1); accept_event()
	elif e.is_action_pressed("ui_right", true): _troca(sel + 1); accept_event()
	elif e.is_action_pressed("ui_up", true) or e.is_action_pressed("ui_down", true): _troca(mini(sel + _meio(), _ids.size() - 1) if sel < _meio() else sel - _meio()); accept_event()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _ids.size():
			if _dentro(_cartao(i), e.position) and not ocupado.has(_ids[i]):
				if i == sel: _confirma()
				else: _troca(i)
				return
		if _dentro(_r_voltar(), e.position): Som.toca("clique", .8, -6.0); voltar.emit()
		elif _dentro(_r_ok(), e.position): _confirma()
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_ok() -> Rect2: return Rect2(size.x - 312, 416, 268, 68)
func _cartao(i: int) -> Rect2: return Rect2(_x[i], (598 if i < _meio() else 684) - _h[i] * .5 - 38, _w[i], _h[i])
func _arruma(f: float) -> void:
	var n := _meio(); var g := 12.0; var b := (size.x - 118.0 - g * (n - 1) - 20.0) / n
	for l in 2:
		var x := 70.0 - l * 23.0; var tem := sel / n == l
		for i in range(l * n, mini(_ids.size(), (l + 1) * n)): var on := i == sel; var w := b + (20.0 if on else 0.0 if tem else 20.0 / n); _x[i] = lerpf(_x[i], x, f); _w[i] = lerpf(_w[i], w, f); _h[i] = lerpf(_h[i], 88.0 if on else 74.0, f); x += w + g
func _process(d: float) -> void:
	if Rede.ativa(): ocupado = Rede.ocupados(Rede.eu())      # na sala, os outros escolhem ao mesmo tempo
	_t += d; _ts += d; _arruma(1.0 - exp(-13.0 * d)); var P: Array = Jogo.PILOTOS[_ids[sel]]
	for i in 4: _b[i] = lerpf(_b[i], float(P[2 + i]), 1.0 - exp(-9.0 * d))
	var pr := -1
	for i in _ids.size(): if _dentro(_cartao(i), get_local_mouse_position()): pr = i
	var a := [sel, pr, size, ocupado.keys()]
	if _ts < 1.1 or a != _ass: _ass = a; _cam_.queue_redraw()
	_viv.queue_redraw()
func _des_base() -> void:
	if size.x < 100: return
	var c := _cam_; var z := size; var id: String = _ids[sel]; var P: Array = Jogo.PILOTOS[id]; var T := Des.TINTA; var li := Color(T, 0); var jc: Color = [Des.VERM, Des.AZUL][jogador]
	Des.quad(c, [Vector2(0, z.y * .62), Vector2(z.x, z.y * .62), z, Vector2(0, z.y)], [li, li, Color(T, .85), Color(T, .85)])
	var rv := _r_voltar(); Des.quadro(c, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, 0), 0.0); Des.texto(c, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12})
	Des.texto(c, Des.t(), Vector2(204, 54), "Escolha quem corre", 38, Color.WHITE, {ow = 13, inc = .14})
	if Jogo.dois: Des.quadro(c, Rect2(z.x - 236, 22, 190, 42), jc.lightened(.15), jc.darkened(.2)); Des.texto(c, Des.t(), Vector2(z.x - 141, 53), "Jogador %d" % (jogador + 1), 28, Color.WHITE, {al = 1, ow = 9})
	var e := Des.mola(_ts * 3.2); var x := 60.0 - (1.0 - e) * 240.0; Des.quadro(c, Rect2(-60, 92, Des.larg(Des.g(), P[1], 24) + 160, 40), Des.BRASA, Des.VERM); Des.texto(c, Des.g(), Vector2(60, 120), P[1], 24, Color.WHITE, {ow = 7})
	var tam := 86; var L := Des.linhas(Des.t(), P[0], tam, 560)
	if L.size() > 1: tam = 70; L = Des.linhas(Des.t(), P[0], tam, 560)
	var y := 144.0
	for s in L: y += tam * .98; Des.letreiro(c, Vector2(x, y), s, tam)
	y += 22
	for s in Des.linhas(Des.g(), TX[id] if _livre() else Carreira.falta("pil_" + id), 22, 430): y += 27; Des.texto(c, Des.g(), Vector2(60, y - 2), s, 22, Color.WHITE, {ow = 7})
	y = maxf(y + 14, 352.0)
	for i in 4:
		var yy := y + i * 31; Des.texto(c, Des.g(), Vector2(60, yy + 19), ["Velocidade", "Aceleração", "Manobra", "Peso"][i], 21, Color.WHITE, {ow = 7})
		for k in 5: var r := Rect2(186 + k * 52, yy + 3, 44, 18); Des.placa(c, r.grow(3), T, T, .5); Des.placa(c, r, Color("#2b3a86"), Color("#2b3a86"), .5); var f := clampf(_b[i] - k, 0, 1); Des.placa(c, Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Des.OURO, Des.BRASA, .5)
	for i in _ids.size(): if i != sel: _des_cartao(c, i, 0.0)
func _des_vivo() -> void:
	if size.x < 100: return
	var c := _viv; var p := .5 + .5 * sin(_t * 4.6); _des_cartao(c, sel, p); var rc := _r_ok().grow(p * 3.0); var oc: bool = ocupado.has(_ids[sel]); var ok := _livre() and not oc; Des.quadro(c, rc, Des.VERM.lightened(.08) if ok else Color("#6b6f86"), Des.BRASA if ok else Color("#3a3d50"), Color.WHITE.lerp(Des.OURO, p) if ok else Color(1, 1, 1, .6), 4.0); Des.reticula(c, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30)); Des.texto(c, Des.t(), rc.get_center() + Vector2(0, 17), "É esse!" if ok else "Ocupado" if oc else "Trancado", 48 if ok else 40, Color.WHITE, {al = 1, ow = 14, inc = .14})
func _des_cartao(cv: Control, i: int, p: float) -> void:
	var r := _cartao(i); var on := i == sel; var fora: bool = ocupado.has(_ids[i]); var c: Color = Des.FREVO[i % 4]; var hv := not on and not fora and _dentro(r, get_local_mouse_position())
	Des.quadro(cv, r, c.lightened(.18) if on else c.lerp(Des.NOITE, .30 if hv else .48), c.darkened(.5) if on else Des.NOITE, Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, .5 if hv else 0.0), 5.0 if on else 2.0 if hv else 0.0); Des.reticula(cv, r, Color(0, 0, 0, .14))
	var preso := not _livre(i)
	var lr := minf(r.size.x, r.size.y * 1.32); Des.rosto(cv, _ids[i], Rect2(r.get_center().x - lr * .5, r.position.y, lr, r.size.y), Color(.10, .11, .24) if preso else Color(.35, .38, .5) if fora else Color.WHITE if on or hv else Color(.80, .82, .95))
	if fora: Des.texto(cv, Des.t(), r.get_center() + Vector2(0, 10), ocupado[_ids[i]], clampi(int(38.0 * (r.size.x - 8.0) / maxf(1.0, Des.larg(Des.t(), ocupado[_ids[i]], 38))), 13, 38), Color.WHITE, {al = 1, ow = 12})
	if preso: TelaGaragem.cadeado(cv, r.get_center() + Vector2(0, -4), 1.0)
