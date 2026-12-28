class_name TelaPilotos extends Control
## Seleção de pilotos: nome gigante, atributos e uma fileira de retratos inclinados. O kart 3D é da vitrine do menu, por trás.
signal escolheu(id: String)
signal voltar
signal mostra(id: String)
var jogador := 0; var ocupado := ""; var sel := 0
var _t := 0.0; var _ts := 0.0; var _x: Array[float] = []; var _w: Array[float] = []; var _h: Array[float] = []; var _b: Array[float] = [0.0, 0.0, 0.0, 0.0]; var _ids: Array = Jogo.PILOTOS.keys()
const TX := {
	"passista": "Dança frevo no asfalto e faz curva como quem gira sombrinha.", "caboclo": "Trouxe a gola bordada da Zona da Mata e não freia para ninguém.", "boneco": "Saiu de Olinda, pesa como um bonde e só cresce na descida.",
	"ursa": "Pede dinheiro na largada e troca empurrão no resto da corrida.", "galo": "Acorda a cidade inteira e larga na frente de todo mundo.", "tubarao": "Rápido na reta da praia, meio bravo no trânsito.",
	"caranguejo": "Leve, elétrico e com um pé na lama e outro no acelerador.", "papangu": "Veio de Bezerros mascarado e equilibrado em tudo.", "quackbo": "Pato de guerra, bandana vermelha e nenhuma paciência.", "sahur": "Tora de madeira, taco na mão e velocidade de assustar.",
}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); focus_mode = FOCUS_ALL; sel = maxi(0, _ids.find(Jogo.piloto))
	for i in _ids.size(): _x.append(0.0); _w.append(0.0); _h.append(0.0)
	_arruma(1.0); grab_focus.call_deferred(); mostra.emit(_ids[sel])
func _troca(i: int, d := 1) -> void:
	i = posmod(i, _ids.size())
	if _ids[i] == ocupado: i = posmod(i + d, _ids.size())
	if i == sel: return
	sel = i; _ts = 0.0; Som.toca("clique", 1.25, -10.0); mostra.emit(_ids[sel])
func _confirma() -> void: Som.toca("clique", .8, -4.0); escolheu.emit(_ids[sel])
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true): _troca(sel - 1, -1); accept_event()
	elif e.is_action_pressed("ui_right", true): _troca(sel + 1); accept_event()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _ids.size():
			if _dentro(_cartao(i), e.position) and _ids[i] != ocupado:
				if i == sel: _confirma()
				else: _troca(i)
				return
		if _dentro(_r_voltar(), e.position): Som.toca("clique", .8, -6.0); voltar.emit()
		elif _dentro(_r_ok(), e.position): _confirma()
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _r_ok() -> Rect2: return Rect2(size.x - 312, 432, 268, 74)
func _cartao(i: int) -> Rect2: return Rect2(_x[i], 660 - _h[i], _w[i], _h[i])
func _arruma(f: float) -> void:
	var n := _ids.size(); var g := 11.0; var b := (size.x - 96.0 - g * (n - 1) - 38.0) / n; var x := 48.0
	for i in n: var on := i == sel; var w := b + (38.0 if on else 0.0); _x[i] = lerpf(_x[i], x, f); _w[i] = lerpf(_w[i], w, f); _h[i] = lerpf(_h[i], 134.0 if on else 100.0, f); x += w + g
func _process(d: float) -> void:
	_t += d; _ts += d; _arruma(1.0 - exp(-13.0 * d)); var P: Array = Jogo.PILOTOS[_ids[sel]]
	for i in 4: _b[i] = lerpf(_b[i], float(P[2 + i]), 1.0 - exp(-9.0 * d))
	queue_redraw()
func _draw() -> void:
	if size.x < 100: return
	var z := size; var id: String = _ids[sel]; var P: Array = Jogo.PILOTOS[id]; var T := Des.TINTA; var li := Color(T, 0); var jc: Color = [Des.VERM, Des.AZUL][jogador]
	Des.quad(self, [Vector2(0, z.y * .62), Vector2(z.x, z.y * .62), z, Vector2(0, z.y)], [li, li, Color(T, .85), Color(T, .85)])
	var rv := _r_voltar(); Des.quadro(self, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, 0), 0.0); Des.texto(self, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12})
	Des.texto(self, Des.t(), Vector2(204, 54), "Escolha quem corre", 38, Color.WHITE, {ow = 13, inc = .14})
	if Jogo.dois: Des.quadro(self, Rect2(z.x - 236, 22, 190, 42), jc.lightened(.15), jc.darkened(.2)); Des.texto(self, Des.t(), Vector2(z.x - 141, 53), "Jogador %d" % (jogador + 1), 28, Color.WHITE, {al = 1, ow = 9})
	var e := Des.mola(_ts * 3.2); var x := 60.0 - (1.0 - e) * 240.0; Des.quadro(self, Rect2(-60, 92, Des.larg(Des.g(), P[1], 24) + 160, 40), Des.BRASA, Des.VERM); Des.texto(self, Des.g(), Vector2(60, 120), P[1], 24, Color.WHITE, {ow = 7})
	var tam := 86; var L := Des.linhas(Des.t(), P[0], tam, 560)
	if L.size() > 1: tam = 70; L = Des.linhas(Des.t(), P[0], tam, 560)
	var y := 144.0
	for s in L: y += tam * .98; Des.letreiro(self, Vector2(x, y), s, tam)
	y += 22
	for s in Des.linhas(Des.g(), TX[id], 22, 430): y += 27; Des.texto(self, Des.g(), Vector2(60, y - 2), s, 22, Color.WHITE, {ow = 7})
	y = maxf(y + 18, 364.0)
	for i in 4:
		var yy := y + i * 34; Des.texto(self, Des.g(), Vector2(60, yy + 19), ["Velocidade", "Aceleração", "Manobra", "Peso"][i], 21, Color.WHITE, {ow = 7})
		for k in 5: var r := Rect2(186 + k * 52, yy + 3, 44, 18); Des.placa(self, r.grow(3), T, T, .5); Des.placa(self, r, Color("#2b3a86"), Color("#2b3a86"), .5); var f := clampf(_b[i] - k, 0, 1); Des.placa(self, Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Des.OURO, Des.BRASA, .5)
	var p := .5 + .5 * sin(_t * 4.6); var rc := _r_ok().grow(p * 3.0); Des.quadro(self, rc, Des.VERM.lightened(.08), Des.BRASA, Color.WHITE.lerp(Des.OURO, p), 4.0); Des.reticula(self, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30)); Des.texto(self, Des.t(), rc.get_center() + Vector2(0, 17), "É esse!", 48, Color.WHITE, {al = 1, ow = 14, inc = .14})
	for k in 2:
		for i in _ids.size():
			if (i == sel) != (k == 1): continue
			var r := _cartao(i); var on := i == sel; var fora: bool = _ids[i] == ocupado; var c: Color = Des.FREVO[i % 4]; var hv := not on and not fora and _dentro(r, get_local_mouse_position())
			Des.quadro(self, r, c.lightened(.18) if on else c.lerp(Des.NOITE, .30 if hv else .48), c.darkened(.5) if on else Des.NOITE, Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, .5 if hv else 0.0), 5.0 if on else 2.0 if hv else 0.0); Des.reticula(self, r, Color(0, 0, 0, .14))
			Des.rosto(self, _ids[i], r, Color(.35, .38, .5) if fora else Color.WHITE if on or hv else Color(.80, .82, .95))
			if fora: Des.texto(self, Des.t(), r.get_center() + Vector2(0, 12), "J1", 38, Color.WHITE, {al = 1, ow = 12})
	Des.texto(self, Des.g(), Vector2(z.x * .5, 702), "Setas ou mouse para trocar, Enter para confirmar.", 20, Color(1, 1, 1, .88), {al = 1, ow = 7})
