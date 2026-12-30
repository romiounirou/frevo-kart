class_name TelaRede extends TelaZonas
## Jogar em rede: abrir uma sala, entrar numa que apareceu por perto ou digitar o endereço dela.
var _indo := false; var _rol := 0; var _ips := []; var _tip := 0.0; var _tec: Teclado = null
const POR := 4                  # salas à vista de uma vez
func _ready() -> void:
	super(); foco = "abre"; Rede.procura(true); Rede.achou.connect(_achou); _ips = Rede.meus_ips()
	if Rede.ultimo != "": var m := Rede.ultimo; Rede.ultimo = ""; avisa("Fora da sala", m, [["Entendi", Callable()]])
func _exit_tree() -> void: Rede.procura(false)
func _achou() -> void: _rol = clampi(_rol, 0, maxi(0, Rede.salas.size() - POR)); if zona(foco).size == Vector2.ZERO: foco = "abre"
func _process(d: float) -> void:
	super(d); _tip -= d; if _tip <= 0.0: _tip = 3.0; _ips = Rede.meus_ips()

# ------------------------------------------------------------------ áreas
func _meio() -> float: return 70.0 + (size.x - 140.0) * .40
func _r_abre() -> Rect2: return Rect2(82, 112, _meio() - 102, 396)
func _r_nome() -> Rect2: return Rect2(62, 540, _meio() - 102, 62)
func _r_lista() -> Rect2: return Rect2(_meio() + 34, 112, size.x - _meio() - 116, 396)
func _r_sala(i: int) -> Rect2: var r := _r_lista(); return Rect2(r.position.x + 30 - i * 4, r.position.y + 62 + i * 80, r.size.x - 60, 68)
func _r_digita() -> Rect2: return Rect2(_meio() + 14, 540, size.x - _meio() - 116, 62)
func _vejo() -> Array: return Rede.salas.values().slice(_rol, _rol + POR)
func zonas() -> Array:
	if _indo: return [["desiste", Rect2(size.x * .5 - 130, size.y * .5 + 70, 260, 58)]]
	var r := [["voltar", _r_voltar()], ["abre", _r_abre(), .06], ["nome", _r_nome()]]; var v := _vejo()
	for i in v.size(): r.append(["sala%d" % i, _r_sala(i), .06])
	r.append(["digita", _r_digita()]); return r
func _anda(d: Vector2) -> void:      # na ponta da lista, a próxima sala entra na tela
	if foco.begins_with("sala") and d.y != 0.0:
		var i := int(foco.substr(4)) + int(d.y); if i < 0 and _rol > 0: _rol -= 1; foca("sala0"); return
		if i >= POR and _rol + POR < Rede.salas.size(): _rol += 1; foca("sala%d" % (POR - 1)); return
	super(d)
func aperta(id: String, _p: Vector2) -> void:
	Som.toca("clique", .9, -5.0)
	match id:
		"voltar": voltar.emit()
		"abre": if not Rede.abre(): var m := Rede.ultimo; Rede.ultimo = ""; avisa("A sala não abriu", m, [["Entendi", Callable()]])
		"nome": _pede_nome()
		"digita": _pede_endereco()
		"desiste": Rede.sai(); _indo = false; foco = "digita"
		_:
			if not id.begins_with("sala"): return
			var s: Dictionary = _vejo()[int(id.substr(4))]; var m := Rede.serve(s)
			if m == "": entra(s.ip, s.porta)
			else: _recusa(s, m)
func volta() -> void: aperta("desiste" if _indo else "voltar", Vector2.ZERO)
func _recusa(s: Dictionary, m: String) -> void: avisa("Não dá para entrar", "A sala de %s já tem %d pessoas." % [_dono(s), Rede.MAX] if m == "Cheia" else "A sala de %s está na versão %s do jogo e este aparelho, na %s. Deixem os dois iguais." % [_dono(s), s.v, Rede.versao()], [["Entendi", Callable()]])
func entra(ip: String, porta: int) -> void:
	if Rede.entra(ip, porta): _indo = true; foco = "desiste"; _tf = 0.0
	else: var m := Rede.ultimo; Rede.ultimo = ""; avisa("Não deu", m, [["Entendi", Callable()]])
func _dono(s: Dictionary) -> String: return s.nome if s.nome != "" else "alguém"
func _abre_teclado(t: Teclado) -> void: _tec = t; add_child(t); t.tree_exited.connect(func(): _tec = null; if is_inside_tree(): grab_focus())
func _pede_nome() -> void:
	var t := Teclado.new(); t.titulo = "Como te chamam?"; t.dica = "Até 12 letras. É o nome que aparece para os outros."; t.vazio = "Seu nome"; t.texto = str(Jogo.cfg.apelido); t.maximo = 12
	t.pronto.connect(func(x: String): Jogo.cfg.apelido = Rede.limpa_nome(x); Jogo.salva()); _abre_teclado(t)
func _pede_endereco() -> void:
	var t := Teclado.new(); t.titulo = "Endereço da sala"; t.dica = "É o número que aparece na tela de quem abriu a sala. Sem porta, vale a %d." % Rede.PORTA; t.vazio = "192.168.0.12"; t.numeros = true; t.maximo = 80; t.ok_txt = "Entrar"
	t.texto = str(Jogo.cfg.sala_ip) if str(Jogo.cfg.sala_ip) != "" else _ips[0].rsplit(".", true, 1)[0] + "." if _ips.size() else ""
	t.confere = func(x: String) -> String: return "" if Rede.endereco(x).size() else "Este endereço está incompleto. Ele se parece com 192.168.0.12"
	t.pronto.connect(func(x: String): var e := Rede.endereco(x); Jogo.cfg.sala_ip = x.strip_edges(); Jogo.salva(); entra(e[0], e[1])); _abre_teclado(t)

# ------------------------------------------------------------------ desenho
func pinta() -> void:
	topo("Jogar em rede"); var T := Des.TINTA
	# abrir
	var a := _r_abre(); var on := foco == "abre" and not _indo; var p := .5 + .5 * sin(_t * 4.6); var ra := a.grow(p * 3.0 if on else 0.0); Des.quadro(self, ra, Des.VERM.lightened(.08) if on else Color("#2b4fae"), Des.BRASA if on else Color("#16296b"), Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, .7), 5.0 if on else 3.0, true, .06); Des.reticula(self, Rect2(ra.position + Vector2(0, ra.size.y * .55), Vector2(ra.size.x, ra.size.y * .45)), Color(Des.OURO, .16), .06)
	var c := Vector2(a.get_center().x, a.position.y + 112); ondas(c, 150.0, Des.OURO); _aparelho(c, 1.0)
	Des.letreiro(self, Vector2(a.get_center().x, a.position.y + 246), "Abrir uma sala", mini(54, int(54.0 * (a.size.x - 60.0) / Des.larg(Des.t(), "Abrir uma sala", 54))), Color.WHITE, Des.TINTA if on else Des.AZUL, 1); var y := a.position.y + 270
	for l in Des.linhas(Des.g(), "Este aparelho vira o dono da corrida. Cabem %d pessoas, cada uma no seu celular ou computador." % Rede.MAX, 22, a.size.x - 70.0): y += 28; Des.texto(self, Des.g(), Vector2(a.get_center().x, y), l, 22, Color.WHITE, {al = 1, ow = 7})
	# entrar
	var r := _r_lista(); Des.quadro(self, r, Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .06); Des.texto(self, Des.t(), Vector2(r.position.x + 40, r.position.y + 42), "Salas por perto", 30, Des.OURO, {ow = 10, inc = .12}); var n := Rede.salas.size()
	if n > POR: Des.texto(self, Des.g(), Vector2(r.end.x - 34, r.position.y + 40), "%d a %d de %d" % [_rol + 1, mini(n, _rol + POR), n], 19, Color(1, 1, 1, .8), {al = 2, ow = 6})
	var v := _vejo()
	for i in v.size(): _pinta_sala(_r_sala(i), v[i], foco == "sala%d" % i and not _indo)
	if v.is_empty():
		var m := r.get_center() + Vector2(0, -8); ondas(m, 92.0, Color("#7fd0ff"), false); draw_circle(m, 13, T); draw_circle(m, 9, Des.OURO)
		var l1 := "Procurando salas" + ".".repeat(int(_t * 2.0) % 4) if _ips.size() else "Este aparelho está sem rede"; var l2 := "Quando alguém abrir uma sala no mesmo Wi-Fi, ela aparece aqui sozinha." if _ips.size() else "Ligue o Wi-Fi, ou o roteador do celular, e volte aqui."
		if Rede.barrado and _ips.size(): l1 = "O sistema não deixou o jogo olhar a rede"; l2 = "Abra Ajustes, Privacidade e Segurança, Rede Local, e ligue o Frevo Kart." if OS.has_feature("macos") else "Libere o Frevo Kart no firewall, ou digite o endereço da sala."
		elif _t > 9.0 and _ips.size(): l2 = "Wi-Fi sem internet? Desligue os dados móveis deste celular e tente de novo." if Jogo.movel() and fmod(_t, 14.0) < 7.0 else "Nada ainda. Confira se os dois estão no mesmo Wi-Fi ou digite o endereço."      # sem internet no Wi-Fi, o Android manda tudo pelos dados móveis
		Des.texto(self, Des.t(), Vector2(m.x, r.end.y - 62), l1, 26, Color.WHITE, {al = 1, ow = 9}); Des.texto(self, Des.g(), Vector2(m.x, r.end.y - 30), cabe(Des.g(), l2, 20, r.size.x - 50.0), 20, Color(1, 1, 1, .85), {al = 1, ow = 6})
	# embaixo
	var ap: String = str(Jogo.cfg.apelido); botao(_r_nome(), "Seu nome: " + ap if ap != "" else "Escrever seu nome", foco == "nome" and not _indo); botao(_r_digita(), "Digitar o endereço", foco == "digita" and not _indo)
	Des.texto(self, Des.g(), Vector2(size.x * .5, 648), "Sem Wi-Fi? Ligue o roteador (ponto de acesso) de um celular e entrem todos nele. Não gasta internet.", 21, Color.WHITE, {al = 1, ow = 7})
	Des.texto(self, Des.g(), Vector2(size.x * .5, 682), "Todos precisam do jogo na versão %s.%s" % [Rede.versao(), "   Este aparelho: " + _ips[0] if _ips.size() else ""], 19, Color(1, 1, 1, .8), {al = 1, ow = 6})
	if _indo:
		draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .05, .18, .82)); var m := size * .5 + Vector2(0, -90); ondas(m, 110.0, Des.OURO); _aparelho(m, .8); Des.texto(self, Des.t(), size * .5 + Vector2(0, 24), "Batendo na porta de " + Rede._alvo, 34, Color.WHITE, {al = 1, ow = 11, inc = .12}); botao(zona("desiste"), "Desistir", foco == "desiste")
func _pinta_sala(r: Rect2, s: Dictionary, on: bool) -> void:
	var m := Rede.serve(s); Des.quadro(self, r.grow(2.0 if on else 0.0), Des.VERM.lightened(.08) if on else Color("#2f56bd"), Des.BRASA if on else Color("#1a3280"), Des.OURO if on else Color(1, 1, 1, .6), 3.5 if on else 2.0, false, .06); Des.foto(self, Des.postal(s.pista), Rect2(r.position.x + 5, r.position.y + 4, 112, r.size.y - 8), Color.WHITE, .06, 1.1)
	var w := r.size.x - 128.0 - 150.0; Des.texto(self, Des.t(), Vector2(r.position.x + 132, r.position.y + 32), cabe(Des.t(), "Sala de " + _dono(s), 27, w), 27, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), Vector2(r.position.x + 130, r.position.y + 57), cabe(Des.g(), Jogo.MODOS[s.modo][0] + ("" if s.modo == "copa" else ", " + Jogo.INFO[s.pista][0]), 19, w), 19, Color(1, 1, 1, .92), {ow = 6})
	Des.texto(self, Des.t(), Vector2(r.end.x - 18, r.position.y + 34), "%d de %d" % [s.gente, Rede.MAX], 25, Des.OURO, {al = 2, ow = 9}); Des.texto(self, Des.g(), Vector2(r.end.x - 18, r.position.y + 57), m if m != "" else "Correndo agora" if s.fase == "corrida" else "Esperando gente", 17, Color("#ff9a8a") if m != "" else Color.WHITE, {al = 2, ow = 6})
## Um celular deitado com um kart na tela.
func _aparelho(c: Vector2, e: float) -> void:
	var b := func(w: float, h: float, r: float, cor: Color): var q := Rect2(c - Vector2(w, h) * .5 * e, Vector2(w, h) * e); draw_style_box(Visual.caixa(cor, int(r * e)), q)
	b.call(134.0, 82.0, 16.0, Des.TINTA); b.call(126.0, 74.0, 13.0, Color.WHITE); b.call(106.0, 60.0, 5.0, Des.AZUL); var k := Rect2(c - Vector2(53, 30) * e, Vector2(106, 60) * e); Des.foto(self, Des.postal(Jogo.pista), k, Color.WHITE, 0.0, 1.15 + .08 * sin(_t * .7)); Des.rosto(self, Jogo.piloto, Rect2(c - Vector2(30, 30) * e, Vector2(60, 60) * e), Color.WHITE, 0.0)
