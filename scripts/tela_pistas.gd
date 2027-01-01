class_name TelaPistas extends Control
## Seleção de pistas: foto do lugar em tela cheia, nome gigante, mapa real com o circuito aceso e cartões inclinados embaixo.
signal correr
signal voltar
signal quer_rua      # em vez da lista, o mapa da cidade (scripts/tela_rua.gd)
var so_pista := false      # sala aberta a qualquer pessoa: cada uma pede uma pista, e a hora e a moto são da sala
var copa := false; var rotulo := ""      # rótulo: o que o botão grande diz quando a escolha não larga na hora (sala em rede)
var sel := 0; var linha := 0                       # linha: 0 pistas, 1 hora, 2 ritmo
var _t := 0.0; var _ts := 0.0; var _tr := 0.0
var _ant := ""; var _fade := 1.0; var _x: Array[float] = []; var _w: Array[float] = []; var _h: Array[float] = []
var _mapa: Dictionary; var _terra: Array = []; var _furos: Array = []; var _circ := {}
var fundo_txt := 0.0; var _pul := 0; var _sorte := 0; var _indo := false
const TEXTOS := {
	"recife_antigo": "Paralelepípedo, casarões e o mar logo ali. Passa pela Torre Malakoff, pela Rua do Bom Jesus e pelo Cais da Alfândega.",
	"pontes": "Quatro pontes sobre o Capibaribe na noite de Carnaval, com a Rua da Aurora acesa e o Galo gigante no caminho.",
	"via_mangue": "Asfalto liso colado no manguezal, da Ponte Estaiada aos viadutos da Antônio Falcão. É a pista mais rápida.",
	"boa_viagem": "Sol a pino entre a areia e os espigões. Retas longas, calçadão cheio e asfalto fervendo.",
	"olinda": "Subida de pedra até o Alto da Sé e descida apertada pela Rua do Amparo, entre sobrados coloridos.",
	"travessia": "Do Marco Zero ao Alto da Sé num fôlego só, com o sol se pondo atrás da ponte.",
	"jaqueira": "Volta inteira no parque, com o Capibaribe de um lado e as torres da Zona Norte do outro.",
	"casa_forte": "Sai da praça da Matriz, corta as mangueiras da 17 de Agosto e se aperta entre as casas antigas do Poço.",
	"derby": "Do letreiro do Cinema São Luiz à Praça do Derby, com ônibus, comércio e prédios dos dois lados.",
	"bairro_novo": "Beira-mar de Olinda, Getúlio Vargas e um atalho pela galeria do shopping. Cuidado com as vitrines.",
	"retornos": "Circuito fechado na Via Mangue. Dois retornos em U decidem a corrida, com o manguezal inteiro ao lado.",
	"caxanga": "Quase dois quilômetros e meio em linha reta por baixo do viaduto da BR-101. A volta é pela Maurício de Nassau, sob as mangueiras.",
	"agamenon": "O canal no meio, prédio dos dois lados e quatro curvas fechadas. À noite, a avenida inteira acende.",
	"universitaria": "Reta, esquina, reta. O riacho do Cavouco cruza a pista e o Hospital das Clínicas vigia tudo lá de cima.",
	"apipucos": "Ponte sobre o açude, descida na Avenida Norte e ladeira no Mandacaru, com o sol se pondo na água.",
	"teimosa": "Começa na orla, com o mar batendo no enrocamento, e se enfia nas ruas coloridas do bairro dos pescadores.",
	"santo_amaro": "Alamedas retas e estreitas, capelinhas brancas e velas acesas. De noite, sob a lua, passe com respeito.",
	"rosa_silva": "Desce a Rosa e Silva entre mangueiras e torres da Zona Norte até o Parque da Jaqueira.",
	"novo_cais": "O cais como vai ficar: torres de vidro, a praça na beira da água e a última obra ainda com o guindaste girando.",
	"treze_maio": "Em volta do parque mais antigo do Recife: gradil azul, palmeiras-imperiais e a Faculdade de Direito na esquina.",
	"ilha": "Cais do Apolo, pontes, armazéns do porto e os casarões do polo de tecnologia, até o Marco Zero.",
	"ladeira_se": "Do Carmo ao Alto da Sé são quarenta metros de subida. Depois a Misericórdia despenca, a Prefeitura passa voando e o Varadouro devolve o fôlego.",
}
func ids() -> Array: return Jogo.copa_pistas() if copa else Jogo.PISTAS + ["?"]
var _bas: Control; var _viv: Control; var _ass := []      # camada parada e camada viva: a parada só se refaz quando algo muda
func _ready() -> void:
	_bas = Control.new(); _viv = Control.new()
	for q in [[_bas, _des_base], [_viv, _des_vivo]]: var c: Control = q[0]; c.mouse_filter = MOUSE_FILTER_IGNORE; c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.draw.connect(q[1]); add_child(c)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); clip_contents = true; sel = maxi(0, ids().find(Jogo.args.get("cartao", Jogo.pista))) if not copa else 0
	_mapa = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mapa_geral.json"))
	for i in ids().size(): _x.append(0.0); _w.append(0.0); _h.append(0.0)
	var jan := PackedVector2Array([Vector2(-7900, -8600), Vector2(6100, -8600), Vector2(6100, 8100), Vector2(-7900, 8100)])
	for q in [[_mapa.terra, _terra], [_mapa.furos, _furos]]:
		for p in q[0]:
			var v := PackedVector2Array()
			for a in p: v.append(Vector2(a[0], a[1]))
			for r in Geometry2D.intersect_polygons(v, jan):
				if r.size() > 2 and not Geometry2D.is_polygon_clockwise(r) and Geometry2D.triangulate_polygon(r).size(): q[1].append(r)
	for k in _mapa.circuitos:
		var v := PackedVector2Array()
		for a in _mapa.circuitos[k]: v.append(Vector2(a[0], a[1]))
		_circ[k] = v
	_arruma(1.0); grab_focus.call_deferred(); focus_mode = FOCUS_ALL; (func(): _desliza(1.0)).call_deferred()
func atual() -> String:
	var i: String = ids()[sel]; return i if i != "?" else Jogo.PISTAS[_sorte]
func _troca(i: int) -> void:
	if copa and (i < 0 or i >= ids().size()): _outra_copa(i < 0); return
	i = posmod(i, ids().size())
	if i == sel: return
	_ant = atual(); sel = i; _fade = 0.0; _ts = 0.0; Som.toca("clique", 1.25, -10.0)
## Passar do último cartão (ou clicar no nome da copa) troca de copa.
func _outra_copa(fim := false) -> void:
	_ant = atual(); Jogo.copa_qual = posmod(Jogo.copa_qual + 1, Jogo.COPAS.size()); sel = ids().size() - 1 if fim else 0; _x.clear(); _w.clear(); _h.clear()
	for i in ids().size(): _x.append(0.0); _w.append(0.0); _h.append(0.0)
	_arruma(1.0); _fade = 0.0; _ts = 0.0; Som.toca("clique", 1.1, -8.0)
func _confirma() -> void:
	if _indo: return
	_indo = true; Som.toca("clique", .8, -4.0); Som.toca("turbo", 1.1, -8.0)
	if not copa: Jogo.pista = atual() if ids()[sel] != "?" else Jogo.PISTAS[randi() % Jogo.PISTAS.size()]
	correr.emit()
func _muda_hora(d: int) -> void: var o := [""] + Pista.HORAS.keys(); Jogo.hora = o[posmod(o.find(Jogo.hora) + d, o.size())]; Som.toca("clique", 1.4, -10.0)
func _muda_ritmo(d: int) -> void: Jogo.classe = posmod(Jogo.classe + d, Jogo.CLASSES.size()); Som.toca("clique", 1.4, -10.0)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
		var d := -1 if e.is_action_pressed("ui_left", true) else 1; accept_event()
		match linha:
			0: _troca(sel + d)
			1: _muda_hora(d)
			2: _muda_ritmo(d)
	elif e.is_action_pressed("ui_up"): linha = 0 if so_pista else {0: 2, 2: 1, 1: 3 if _tem_rua() else 1, 3: 3}[linha]; accept_event()
	elif e.is_action_pressed("ui_down"): linha = {3: 1, 1: 2, 2: 0, 0: 0}[linha]; accept_event()
	elif e.is_action_pressed("ui_accept") and linha == 3: accept_event(); Som.toca("clique", 1.0, -6.0); quer_rua.emit()
	elif e.is_action_pressed("ui_accept"): accept_event(); _confirma()
	elif e is InputEventMouseMotion and _pega >= 0.0 and _rol_max() > 0.0:
		if absf(e.position.x - _pega) > 14.0: _arrasta = true
		if _arrasta: _rol_alvo = clampf(_pega_rol + _pega - e.position.x, 0.0, _rol_max())
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _rol_alvo = clampf(_rol_alvo + (-160.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 160.0), 0.0, _rol_max())
	elif e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _pega >= 0.0:
		var foi := _arrasta; _pega = -1.0; _arrasta = false
		if foi: return
		for i in ids().size():
			if _dentro(_cartao(i), e.position):
				if i == sel: _confirma()
				else: _troca(i)
				linha = 0; return
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position; _pega = -1.0; _arrasta = false
		if p.y > 505.0 and p.y < 655.0: _pega = p.x; _pega_rol = _rol; return      # na faixa a escolha sai ao soltar, para dar tempo de arrastar
		if copa and Rect2(196, 14, 520, 56).has_point(p): _outra_copa()
		elif _dentro(_r_voltar(), p): Som.toca("clique", .8, -6.0); voltar.emit()
		elif _tem_rua() and _dentro(_r_rua(), p): Som.toca("clique", 1.0, -6.0); quer_rua.emit()
		elif _dentro(_r_correr(), p): _confirma()
		elif so_pista: return
		elif _r_hora().has_point(p): linha = 1; _muda_hora(-1 if p.x < _r_hora().position.x + 44 else 1)
		elif _r_ritmo().has_point(p): linha = 2; _muda_ritmo(-1 if p.x < _r_ritmo().position.x + 44 else 1)
func _dentro(r: Rect2, p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, Des.cantos(r))
func _r_voltar() -> Rect2: return Rect2(28, 20, 146, 44)
func _tem_rua() -> bool: return not copa and not so_pista
func _r_rua() -> Rect2: return Rect2(size.x - 566, 20, 268, 44)
func _r_correr() -> Rect2: return Rect2(size.x - 312, 432, 268, 74)
func _r_hora() -> Rect2: return Rect2(size.x - 306, 330, 268, 38)
func _r_ritmo() -> Rect2: return Rect2(size.x - 312, 378, 268, 38)
func _cartao(i: int) -> Rect2: return Rect2(_x[i] - _rol, 640 - _h[i], _w[i], _h[i])
const LARG_MIN := 112.0      # abaixo disto o cartão vira uma fatia: a faixa passa a deslizar
var _rol := 0.0; var _rol_alvo := 0.0; var _pega := -1.0; var _pega_rol := 0.0; var _arrasta := false; var _sel_ant := -1
func _rol_max() -> float: var n := ids().size(); return maxf(0.0, _larg_cartao() * n + 44.0 + 13.0 * (n - 1) + 92.0 - size.x)
func _larg_cartao() -> float: var n := ids().size(); return maxf(LARG_MIN if not copa else 0.0, (size.x - 92.0 - 13.0 * (n - 1) - 44.0) / n)
func _desliza(f: float) -> void:
	if sel != _sel_ant: _sel_ant = sel; _rol_alvo = 46.0 + sel * (_larg_cartao() + 13.0) + (_larg_cartao() + 44.0 - size.x) * .5      # a pista escolhida fica no meio
	_rol_alvo = clampf(_rol_alvo, 0.0, _rol_max()); _rol = lerpf(_rol, _rol_alvo, f)
func _arruma(f: float) -> void:
	var n := ids().size(); var g := 13.0; var b := _larg_cartao(); var x := 46.0
	for i in n: var on := i == sel; var w := b + (44.0 if on else 0.0); _x[i] = lerpf(_x[i], x, f); _w[i] = lerpf(_w[i], w, f); _h[i] = lerpf(_h[i], 118.0 if on else 88.0, f); x += w + g
func _process(d: float) -> void:
	_t += d; _ts += d; _tr += d; _fade = minf(1.0, _fade + d * 3.2); _arruma(1.0 - exp(-13.0 * d)); _desliza(1.0 - exp(-(30.0 if _arrasta else 11.0) * d))
	if ids()[sel] == "?" and _tr > .42 and not _indo: _tr = 0.0; _ant = atual(); _sorte = (_sorte + 1) % Jogo.PISTAS.size(); _fade = .35
	queue_redraw(); _viv.queue_redraw(); var pr := -1
	for i in ids().size(): if _dentro(_cartao(i), get_local_mouse_position()): pr = i
	var a := [sel, pr, size, linha, atual(), Jogo.hora, Jogo.classe, copa, Jogo.copa_qual, roundi(_rol)]
	if _ts < 1.4 or a != _ass: _ass = a; _bas.queue_redraw()
func _fundo(id: String, a: float, t: float) -> void:
	Des.foto(self, Des.postal(id), Rect2(Vector2.ZERO, size), Color(1, 1, 1, a), 0.0, 1.05 + .10 * (1.0 - exp(-t * .10)), Vector2(sin(t * .13) * .22, .0))
func _draw() -> void:
	if size.x < 100: return
	var z := size; var id := atual(); var sorte: bool = ids()[sel] == "?"; var T := Des.TINTA; var li := Color(T, 0)
	draw_rect(Rect2(Vector2.ZERO, z), T)
	if _ant != "" and _fade < 1.0: _fundo(_ant, 1.0, 6.0)
	_fundo(id, _fade, _ts + (6.0 if sorte else 0.0))
	Des.quad(self, [Vector2.ZERO, Vector2(z.x * .60, 0), Vector2(z.x * .40, z.y), Vector2(0, z.y)], [Color(T, .86), li, li, Color(T, .90)])
	Des.quad(self, [Vector2(0, z.y * .50), Vector2(z.x, z.y * .50), z, Vector2(0, z.y)], [li, li, Color(T, .96), Color(T, .96)])
	Des.quad(self, [Vector2(z.x * .66, 0), Vector2(z.x, 0), Vector2(z.x, z.y), Vector2(z.x * .80, z.y)], [li, Color(T, .72), Color(T, .72), li]); Des.quad(self, [Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 90), Vector2(0, 90)], [Color(T, .55), Color(T, .55), li, li])
func _des_base() -> void:
	if size.x < 100: return
	var z := size; var id := atual(); var sorte: bool = ids()[sel] == "?"; var I: Array = Jogo.INFO[id]; var T := Des.TINTA
	# topo
	var rv := _r_voltar(); Des.quadro(_bas, rv, Color("#33429c"), Des.NOITE, Color(1, 1, 1, .0), 0.0); Des.texto(_bas, Des.t(), rv.get_center() + Vector2(0, 9), "‹ Voltar", 26, Color.WHITE, {al = 1, ow = 8, inc = .12})
	Des.texto(_bas, Des.t(), Vector2(204, 54), "‹ %s ›" % Jogo.COPAS[Jogo.copa_qual][0] if copa else "Escolha a pista  %d/%d" % [sel + 1, Jogo.PISTAS.size()] if not sorte else "Escolha a pista", 38, Color.WHITE, {ow = 13, inc = .14})
	if _tem_rua(): var rr := _r_rua(); Des.quadro(_bas, rr, Color("#22ac62"), Color("#0d6b45"), Des.OURO if linha == 3 else Color.WHITE, 4.5 if linha == 3 else 2.5); var pa := rr.position + Vector2(30, 17); Des.disco(_bas, pa, 9.5, Color.WHITE); Des.tri(_bas, PackedVector2Array([pa + Vector2(-8, 5), pa + Vector2(8, 5), pa + Vector2(0, 19)]), Color.WHITE); Des.disco(_bas, pa, 4.0, Color("#178a52")); Des.texto(_bas, Des.t(), rr.get_center() + Vector2(18, 9), "Corra na sua rua", 25, Color.WHITE, {al = 1, ow = 8, inc = .12})
	# lugar
	var e := Des.mola(_ts * 3.0) if not sorte else 1.0; var x := 60.0 - (1.0 - e) * 260.0; var ba: String = "Recife e Olinda" if sorte else ("Etapa %d   " % (sel + 1) if copa else "") + I[1]
	Des.quadro(_bas, Rect2(-60, 92, Des.larg(Des.g(), ba, 24) + 160, 40), Des.BRASA, Des.VERM, Color.WHITE, 3.0); Des.texto(_bas, Des.g(), Vector2(60, 120), ba, 24, Color.WHITE, {ow = 7})
	var nome: String = "Sorteio" if sorte else I[0]; var tam := 92; var L := Des.linhas(Des.t(), nome, tam, 690)
	if L.size() > 1: tam = 66; L = Des.linhas(Des.t(), nome, tam, 640)
	while Des.larg(Des.t(), L[0], tam) > 700: tam -= 2
	var y := 146.0
	for s in L: y += tam * .98; Des.letreiro(_bas, Vector2(x, y), s, tam)
	y += 34 if L.size() == 1 else 26
	for s in Des.linhas(Des.g(), "Deixe a sorte escolher uma das %d pistas." % Jogo.PISTAS.size() if sorte else TEXTOS[id], 24, 500 if L.size() == 1 else 610): y += 30; Des.texto(_bas, Des.g(), Vector2(60, y - 4), s, 24, Color(1, 1, 1, clampf(_ts * 4.0, 0, 1) if not sorte else 1.0), {ow = 8})
	if not sorte:
		var ch := id + ("_t" if Jogo.modo == "tempo" else ""); var ls := ["%d voltas" % I[3] if I[3] > 1 else "Ponta a ponta", str(I[4]).replace(".", ",") + " km"]
		if _mapa.get("ladeiras", {}).has(id): var ld: Array = _mapa.ladeiras[id]; ls.append("%d m de ladeira, rampa de %d%%" % [int(ld[0]), int(ld[1])])
		if Jogo.modo in ["rapida", "tempo"] and Jogo.cfg.recordes.has(ch): ls.append("Recorde " + Jogo.tempo(float(Jogo.cfg.recordes[ch])))
		var px := 66.0
		for s: String in ls: var w := Des.larg(Des.g(), s, 20) + 30; Des.placa(_bas, Rect2(px, y + 14, w, 32).grow(3), T); Des.placa(_bas, Rect2(px, y + 14, w, 32), Des.OURO); Des.texto(_bas, Des.g(), Vector2(px + w * .5, y + 37), s, 20, T, {al = 1}); px += w + 14
	fundo_txt = y + 46.0
	# quem corre
	var qs := [Jogo.piloto] + ([Jogo.piloto2] if Jogo.dois else []); var qx := 70.0
	for i in qs.size():
		var r := Rect2(qx, 424, 84, 70); var c: Color = [Des.VERM, Des.AZUL][i]; Des.quadro(_bas, r, c.lightened(.2), c.darkened(.4)); Des.rosto(_bas, qs[i], r)
		if Jogo.dois: Des.placa(_bas, Rect2(r.position.x - 12, r.end.y - 18, 40, 24), T); Des.texto(_bas, Des.t(), Vector2(r.position.x + 8, r.end.y), "J%d" % (i + 1), 19, Color.WHITE, {al = 1})
		qx += 108
	Des.texto(_bas, Des.g(), Vector2(qx + 2, 448), "Modo", 18, Color(1, 1, 1, .8), {ow = 6}); Des.texto(_bas, Des.t(), Vector2(qx - 6, 481), Jogo.MODOS[Jogo.modo][0], 28, Des.OURO, {ow = 10, inc = .12})
	_des_mapa(Rect2(z.x - 266, 24, 221, 288), id, sorte)
	# hora e ritmo
	var hh: String = Jogo.hora if Jogo.hora != "" else Pista.HORA_PADRAO[id]; var H: Dictionary = Pista.HORAS[hh]
	if not so_pista: _seletor(_r_hora(), "%s %s, %d °C" % [H.nome, H.rel, roundi(H.ar)] if not sorte or Jogo.hora != "" else "Hora de cada pista", linha == 1); _seletor(_r_ritmo(), "Moto: " + Jogo.CLASSES[Jogo.classe], linha == 2)
	# cartões
	for i in ids().size(): if i != sel and _cartao(i).end.x > -40.0 and _cartao(i).position.x < z.x + 40.0: _des_cartao(_bas, i, 0.0)
	for k in 2:      # ainda há pistas para este lado
		if (_rol > 4.0 if k == 0 else _rol < _rol_max() - 4.0): var c := Vector2(26.0 if k == 0 else z.x - 26.0, 596.0); var dd := -1.0 if k == 0 else 1.0; Des.disco(_bas, c, 23, T); Des.disco(_bas, c, 20, Des.AZUL); _bas.draw_colored_polygon(PackedVector2Array([c + Vector2(dd * 10, 0), c + Vector2(-dd * 6, -11), c + Vector2(-dd * 6, 11)]), Des.OURO)
	Des.texto(_bas, Des.g(), Vector2(z.x * .5, 686), "Setas ou toque escolhem, arraste a faixa para ver todas. Para cima, mude a hora e a moto." if not copa and not so_pista else "Cada pessoa da sala pede uma pista, e o jogo sorteia entre os pedidos." if so_pista else "As pistas em sequência, somando pontos. Passe do último cartão para ver a outra copa.", 20, Color(1, 1, 1, .88), {al = 1, ow = 7}); Des.texto(_bas, Des.g(), Vector2(z.x * .5, 709), "Mapa: © colaboradores do OpenStreetMap, Overture Maps Foundation", 14, Color(1, 1, 1, .55), {al = 1, ow = 4})
func _des_vivo() -> void:
	if size.x < 100: return
	var z := size; var id := atual(); var sorte: bool = ids()[sel] == "?"; var qm := _quadro_mapa()
	# correr
	var p := .5 + .5 * sin(_t * 4.6); var rc := _r_correr().grow(p * 3.0); Des.quadro(_viv, rc, Des.VERM.lightened(.08), Des.BRASA, Color.WHITE.lerp(Des.OURO, p), 4.0); Des.reticula(_viv, Rect2(rc.position + Vector2(0, rc.size.y * .35), Vector2(rc.size.x, rc.size.y * .65)), Color(Des.OURO, .30)); Des.texto(_viv, Des.t(), rc.get_center() + Vector2(0, 18), rotulo if rotulo != "" else "Começar a copa" if copa else "Correr!", 44 if rotulo != "" else 34 if copa else 52, Color.WHITE, {al = 1, ow = 14, inc = .14})
	_des_cartao(_viv, sel, p); if not sorte: _des_marca(qm, id)
func _des_cartao(cv: Control, i: int, p: float) -> void:
	var T := Des.TINTA; var r := _cartao(i); var c: String = ids()[i]; var on := i == sel
	if c == "?":
		Des.quadro(cv, r, Color("#a81f63") if not on else Color("#e0357f"), Color("#3a1168"), Color(Des.OURO, 1.0 if on else 0.0), 4.0 if on else 0.0); Des.reticula(cv, r, Color(0, 0, 0, .22)); Des.texto(cv, Des.t(), r.get_center() + Vector2(0, r.size.y * .27), "?", int(r.size.y * .74), Color.WHITE, {al = 1, ow = 14, inc = .12}); return
	Des.quadro(cv, r, Des.AZUL, Des.NOITE, Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, 0), 5.0 if on else 0.0); Des.foto(cv, Des.postal(c), r, Color.WHITE if on else Color(.56, .60, .82), Des.INC, 1.25)
	if copa: Des.texto(cv, Des.t(), r.position + Vector2(14, 34), str(i + 1), 34, Des.OURO, {ow = 12})
	if not on and _dentro(r, get_local_mouse_position()): Des.placa(cv, r, Color(1, 1, 1, .20)); var w := Des.larg(Des.g(), Jogo.INFO[c][0], 18) + 26; Des.placa(cv, Rect2(r.get_center().x - w * .5, r.position.y - 34, w, 27), T); Des.texto(cv, Des.g(), Vector2(r.get_center().x, r.position.y - 14), Jogo.INFO[c][0], 18, Color.WHITE, {al = 1})
func _seletor(r: Rect2, s: String, on: bool) -> void:
	Des.quadro(_bas, r, Color("#33429c") if on else Color("#232f78"), Des.NOITE, Des.OURO if on else Color(1, 1, 1, .35), 3.0 if on else 1.5, false); var tam := 21
	while Des.larg(Des.g(), s, tam) > r.size.x - 78: tam -= 1
	Des.texto(_bas, Des.g(), r.get_center() + Vector2(0, 7), s, tam, Color.WHITE, {al = 1, ow = 5})
	for k in 2: var c := Vector2(r.position.x + 20 if k == 0 else r.end.x - 20, r.get_center().y); var d := -1.0 if k == 0 else 1.0; _bas.draw_colored_polygon(PackedVector2Array([c + Vector2(d * 7, 0), c + Vector2(-d * 5, -9), c + Vector2(-d * 5, 9)]), Des.OURO)
func _des_mapa(r: Rect2, id: String, sorte: bool) -> void:
	var B := Rect2(-7900, -8600, 14000, 16700); var k := minf(r.size.x / B.size.x, r.size.y / B.size.y); var o := r.get_center() - B.get_center() * k; var q := Rect2(B.position * k + o, B.size * k)
	_bas.draw_rect(q.grow(7), Des.TINTA); _bas.draw_rect(q.grow(3), Color.WHITE); _bas.draw_rect(q, Color("#2f86d6"))
	_bas.draw_set_transform(o, 0, Vector2(k, k))
	for p in _terra: _bas.draw_colored_polygon(p, Color("#17306e"))
	for p in _furos: _bas.draw_colored_polygon(p, Color("#2f86d6"))
	for c in _circ:
		if c != id or sorte: _bas.draw_polyline(_circ[c], Color(1, 1, 1, .45), 165.0, true)
	_bas.draw_set_transform(Vector2.ZERO)
	if not sorte:
		var v := PackedVector2Array()
		for p in _circ[id]: v.append(p * k + o)
		_bas.draw_polyline(v, Des.TINTA, 9.0, true); _bas.draw_polyline(v, Des.OURO, 4.6, true)
	for l in [["Olinda", Vector2(3300, -6400), 2], ["Recife", Vector2(-1500, -1500), 2]]: Des.texto(_bas, Des.g(), l[1] * k + o, l[0], 15, Color(1, 1, 1, .92), {al = l[2], ow = 5})
func _quadro_mapa() -> Array: var r := Rect2(size.x - 266, 24, 221, 288); var B := Rect2(-7900, -8600, 14000, 16700); var k := minf(r.size.x / B.size.x, r.size.y / B.size.y); return [k, r.get_center() - B.get_center() * k]
func _des_marca(q: Array, id: String) -> void:
	var k: float = q[0]; var o: Vector2 = q[1]; var ci: PackedVector2Array = _circ[id]; var v := func(i: int) -> Vector2: return ci[i] * k + o
	var a := v.call(0) as Vector2; var on := fmod(_t * .7, 1.0); Des.anel(_viv, a, 5.0 + on * 18.0, 3.0, Color(Des.OURO, 1.0 - on))
	var m := v.call(int(fmod(_t * .16, 1.0) * (ci.size() - 1))) as Vector2; Des.disco(_viv, m, 5.0, Des.TINTA); Des.disco(_viv, m, 3.4, Des.VERM)
	var pp := a + Vector2(0, -3.0 - absf(sin(_t * 3.0)) * 4.0)
	for w in [[3.0, Des.TINTA], [0.0, Des.VERM]]: var g: float = w[0]; _viv.draw_colored_polygon(PackedVector2Array([pp + Vector2(0, g * 1.6), pp + Vector2(-7.5 - g, -13), pp + Vector2(7.5 + g, -13)]), w[1]); Des.disco(_viv, pp + Vector2(0, -16), 9.0 + g, w[1])
	Des.disco(_viv, pp + Vector2(0, -16), 3.8, Color.WHITE)
