class_name TelaRede extends TelaZonas
## Jogar em rede: correr com quem aparecer, abrir uma sala, entrar com um código, escolher uma sala da lista ou digitar o endereço dela.
signal quer_teste
var _indo := false; var _rol := 0; var _ips := []; var _tip := 0.0; var _tpub := 0.0; var _tec: Teclado = null; var _volta := {}      # _volta: a sala de onde este aparelho caiu há pouco
const POR := 4                  # salas à vista de uma vez
func _ready() -> void:
	super(); _ips = Rede.meus_ips(); _volta = Rede.guardada(); foco = "sala0" if _volta.size() else "agora" if _tem() else "abre"; Rede.procura(true); Rede.achou.connect(_achou); Rede.acha_servico(_procura_fora)
	if Rede.ultimo != "": var m := Rede.ultimo; Rede.ultimo = ""; avisa("Fora da sala", m, [["Entendi", Callable()]])
func _exit_tree() -> void: if not Rede.resgate: Rede.procura(false)
func _procura_fora() -> void: _tpub = 10.0; Rede.busca_publicas()
func _achou() -> void: _rol = clampi(_rol, 0, maxi(0, _todas().size() - POR)); if zona(foco).size == Vector2.ZERO: foco = "abre"
func _process(d: float) -> void:
	super(d); _tip -= d; _tpub -= d
	if Rede._voz == null and _t > .2 and fmod(_t, 2.0) < d: Rede.procura(true)      # a tela anterior, ao sair, desligou a procura que esta tinha acabado de ligar
	if _tip <= 0.0: _tip = 3.0; _ips = Rede.meus_ips(); if _volta.size() and not _indo: _volta = Rede.guardada(); _achou()
	if _tpub <= 0.0 and not _indo: _procura_fora()

# ------------------------------------------------------------------ áreas
func _meio() -> float: return 70.0 + (size.x - 140.0) * .40
func _tem() -> bool: return Rede.servico() != ""      # com o serviço de salas há mais um caminho: correr com quem aparecer
func _r_agora() -> Rect2: return Rect2(80, 106 + desce(), _meio() - 102, 136)
func _r_abre() -> Rect2: return Rect2(72, 262 + desce(), _meio() - 102, 122) if _tem() else Rect2(80, 106 + desce(), _meio() - 102, 212)
func _r_codigo() -> Rect2: return Rect2(64, 404 + desce(), _meio() - 102, 118) if _tem() else Rect2(68, 344 + desce(), _meio() - 102, 166)
func _r_nome() -> Rect2: return Rect2(56, 542 + desce(), _meio() - 102, 58)
func _r_lista() -> Rect2: return Rect2(_meio() + 32, 106 + desce(), size.x - _meio() - 114, 404)
func _r_sala(i: int) -> Rect2: var r := _r_lista(); return Rect2(r.position.x + 30 - i * 4, r.position.y + 62 + i * 82, r.size.x - 60, 70)
func _larg_baixo() -> float: return (size.x - _meio() - 140.0) * .5
func _r_digita() -> Rect2: return Rect2(_meio() + 10, 542 + desce(), _larg_baixo(), 58)
func _r_testa() -> Rect2: return Rect2(_meio() + 34 + _larg_baixo(), 542 + desce(), _larg_baixo(), 58)
func _todas() -> Array: return ([{"volta": true, "nome": str(_volta.get("nome", ""))}] if _volta.size() else []) + Rede.salas.values()
func _vejo() -> Array: return _todas().slice(_rol, _rol + POR)
func zonas() -> Array:
	if _indo: return [["desiste", Rect2(size.x * .5 - 130, size.y * .5 + 96, 260, 58)]]
	var r := [["voltar", _r_voltar()], ["abre", _r_abre(), .06], ["codigo", _r_codigo(), .06], ["nome", _r_nome()]]; var v := _vejo(); if _tem(): r.insert(1, ["agora", _r_agora(), .06])
	for i in v.size(): r.append(["sala%d" % i, _r_sala(i), .06])
	r.append(["digita", _r_digita()]); r.append(["testa", _r_testa()]); return r
func _anda(d: Vector2) -> void:      # na ponta da lista, a próxima sala entra na tela
	if foco.begins_with("sala") and d.y != 0.0:
		var i := int(foco.substr(4)) + int(d.y); if i < 0 and _rol > 0: _rol -= 1; foca("sala0"); return
		if i >= POR and _rol + POR < _todas().size(): _rol += 1; foca("sala%d" % (POR - 1)); return
	super(d)
func aperta(id: String, _p: Vector2) -> void:
	Som.toca("clique", .9, -5.0)
	match id:
		"voltar": voltar.emit()
		"agora": _agora()
		"abre": if not Rede.abre(): var m := Rede.ultimo; Rede.ultimo = ""; avisa("A sala não abriu", m, [["Entendi", Callable()]])
		"codigo": _pede_codigo()
		"nome": _pede_nome()
		"digita": _pede_endereco()
		"testa": quer_teste.emit()
		"desiste": Rede.sai(); _indo = false; foco = "abre"; _volta = {}
		_: if id.begins_with("sala"): _entra_na(_vejo()[int(id.substr(4))])
## Na primeira vez, conta com quem se vai correr e o que essas pessoas ficam sabendo.
func _agora() -> void:
	if Jogo.cfg.agora_visto: _foi(Rede.joga_agora()); return
	avisa("Correr com quem aparecer?", "Pode ser gente de qualquer lugar. Ninguém vê o seu nome, só o piloto, e a conversa é com frases prontas. O endereço da sua internet fica visível para os outros aparelhos.", [["Melhor não", Callable()], ["Jogar agora", func(): Jogo.cfg.agora_visto = true; Jogo.salva(); _foi(Rede.joga_agora())]])
func volta() -> void: aperta("desiste" if _indo else "voltar", Vector2.ZERO)
func _entra_na(s: Dictionary) -> void:
	if s.has("volta"): _foi(Rede.retorna()); return
	var m := Rede.serve(s)
	if m != "": _recusa(s, m)
	elif s.codigo != "": _foi(Rede.entra_codigo(s.codigo))
	else: entra(s.ip, s.porta)
func _recusa(s: Dictionary, m: String) -> void: avisa("Não dá para entrar", "A sala de %s já tem %d pessoas." % [_dono(s), Rede.MAX] if m == "Cheia" else "A sala de %s está na versão %s do jogo e este aparelho, na %s. Deixem os dois iguais." % [_dono(s), s.v, Rede.versao()], [["Entendi", Callable()]])
func entra(ip: String, porta: int) -> void: _foi(Rede.entra(ip, porta))
func _foi(deu: bool) -> void:
	if deu: _indo = true; foco = "desiste"; _tf = 0.0
	else: var m := Rede.ultimo; Rede.ultimo = ""; avisa("Não deu", m if m != "" else "Aquela sala não está mais aberta.", [["Entendi", Callable()]])
func _dono(s: Dictionary) -> String: return s.nome if s.nome != "" else "alguém"
func _abre_teclado(t: Teclado) -> void: _tec = t; add_child(t); t.tree_exited.connect(func(): _tec = null; if is_inside_tree(): grab_focus())
func _pede_nome() -> void:
	var t := Teclado.new(); t.titulo = "Como te chamam?"; t.dica = "Até 12 letras. É o nome que aparece para quem está na sala com você."; t.vazio = "Seu nome"; t.texto = str(Jogo.cfg.apelido); t.maximo = 12
	t.pronto.connect(func(x: String): Jogo.cfg.apelido = Rede.limpa_nome(x); Jogo.salva()); _abre_teclado(t)
func _pede_endereco() -> void:
	var t := Teclado.new(); t.titulo = "Endereço da sala"; t.dica = "É o número que aparece na tela de quem abriu a sala. Sem porta, vale a %d." % Rede.PORTA; t.vazio = "192.168.0.12"; t.numeros = true; t.maximo = 80; t.ok_txt = "Entrar"
	t.texto = str(Jogo.cfg.sala_ip) if str(Jogo.cfg.sala_ip) != "" else _ips[0].rsplit(".", true, 1)[0] + "." if _ips.size() else ""
	t.confere = func(x: String) -> String: return "" if Rede.endereco(x).size() else "Este endereço está incompleto. Ele se parece com 192.168.0.12"
	t.pronto.connect(func(x: String): var e := Rede.endereco(x); Jogo.cfg.sala_ip = x.strip_edges(); Jogo.salva(); entra(e[0], e[1])); _abre_teclado(t)
func _pede_codigo() -> void:
	var cur := Rede.servico() != ""; var t := Teclado.new(); t.titulo = "Código da sala"; t.dica = "São as letras que aparecem na tela de quem abriu a sala: cinco ou dez." if cur else "São as dez letras que aparecem na tela de quem abriu a sala."; t.codigo = true; t.curto = cur; t.maximo = 10; t.ok_txt = "Entrar"
	t.confere = func(x: String) -> String:
		if x.length() == 5: return "" if cur or t.do_convite() != "" else "Sem o serviço de salas, só entra o código de dez letras, ou o convite inteiro, colado."
		if x.length() < 10: return "Faltam letras: o código tem %s." % ("cinco ou dez" if cur else "dez")
		return "" if Porteiro.le(x).size() else "Estas dez letras não formam um código. Confira uma por uma."
	t.pronto.connect(func(x: String): _foi(Rede.entra_codigo(x, t.do_convite()))); _abre_teclado(t)

# ------------------------------------------------------------------ desenho
func _cartao(r: Rect2, on: bool) -> Rect2:
	var p := .5 + .5 * sin(_t * 4.6); var q := r.grow(p * 3.0 if on else 0.0); Des.quadro(self, q, Des.VERM.lightened(.08) if on else Color("#2b4fae"), Des.BRASA if on else Color("#16296b"), Color.WHITE.lerp(Des.OURO, p) if on else Color(1, 1, 1, .7), 5.0 if on else 3.0, true, .06)
	Des.reticula(self, Rect2(q.position + Vector2(0, q.size.y * .5), Vector2(q.size.x, q.size.y * .5)), Color(Des.OURO, .15), .06); return q
func _cartaz(r: Rect2, x: float, titulo: String, txt: String, on: bool) -> void:
	var w := r.end.x - x - 26.0; var tam := 44; while tam > 24 and Des.larg(Des.t(), titulo, tam) > w: tam -= 1
	var L := Des.linhas(Des.g(), txt, 20, w); var y := r.get_center().y - (L.size() * 25.0) * .5 + 8.0; Des.letreiro(self, Vector2(x, y), titulo, tam, Color.WHITE, Des.TINTA if on else Des.AZUL); y += 10.0
	for l in L: y += 25.0; Des.texto(self, Des.g(), Vector2(x, y), l, 20, Color.WHITE, {ow = 7})
func pinta() -> void:
	topo("Jogar em rede"); var T := Des.TINTA; var quer := func(x: String) -> bool: return foco == x and not _indo
	# jogar agora
	if _tem():
		var g := _cartao(_r_agora(), quer.call("agora")); var m := Vector2(g.position.x + 96, g.get_center().y)
		for i in 3: var id: String = Jogo.PILOTOS.keys()[(int(_t * .5) + i * 5) % Jogo.PILOTOS.size()]; var q := Vector2([-46.0, 46.0, 0.0][i], [-10.0, -10.0, 12.0][i] + sin(_t * 3.0 + i * 2.1) * 3.0); Des.disco(self, m + q, 39, T); Des.disco(self, m + q, 35, [Des.AZUL, Color("#12a08f"), Des.OURO][i]); Des.rosto(self, id, Rect2(m + q - Vector2(31, 33), Vector2(62, 62)), Color.WHITE, 0.0)
		_cartaz(g, g.position.x + 190, "Jogar agora", "Um toque, e você corre com quem estiver procurando corrida.", quer.call("agora"))
	# abrir
	var pq := .66 if _tem() else .92; var a := _cartao(_r_abre(), quer.call("abre")); var c := Vector2(a.position.x + 92, a.get_center().y); ondas(c, 104.0 * pq, Des.OURO); _aparelho(c, pq)
	_cartaz(a, a.position.x + 178, "Abrir uma sala", "Para os amigos: cabem %d, cada um no seu aparelho." % Rede.MAX if _tem() else "Você cuida da corrida. Cabem %d pessoas, cada uma no seu celular ou computador." % Rede.MAX, quer.call("abre"))
	# código
	var k := _cartao(_r_codigo(), quer.call("codigo")); var am := "KW7RX"
	for i in 5: var q := Rect2(k.position.x + 28 + i * 25, k.get_center().y - 25 + sin(_t * 2.4 - i * .7) * 4.0, 23, 46); Des.quadro(self, q, Color("#0c1a4d"), Color("#12266b"), Des.OURO, 2.0, false, .10); Des.texto(self, Des.t(), q.get_center() + Vector2(0, 11), am[i], 30, Color.WHITE, {al = 1, ow = 7})
	_cartaz(k, k.position.x + 178, "Entrar com código", "Pela internet, com quem está em outra casa.", quer.call("codigo"))
	# lista
	var r := _r_lista(); Des.quadro(self, r, Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .06); Des.texto(self, Des.t(), Vector2(r.position.x + 40, r.position.y + 42), "Salas abertas", 30, Des.OURO, {ow = 10, inc = .12}); var n := _todas().size()
	if n > POR: Des.texto(self, Des.g(), Vector2(r.end.x - 34, r.position.y + 40), "%d a %d de %d" % [_rol + 1, mini(n, _rol + POR), n], 19, Color(1, 1, 1, .8), {al = 2, ow = 6})
	var v := _vejo()
	for i in v.size():
		if v[i].has("volta"): _pinta_volta(_r_sala(i), v[i], quer.call("sala%d" % i))
		else: _pinta_sala(_r_sala(i), v[i], quer.call("sala%d" % i))
	if v.is_empty(): _pinta_vazio(r, T)
	# embaixo
	var ap: String = str(Jogo.cfg.apelido); botao(_r_nome(), "Seu nome: " + ap if ap != "" else "Escrever seu nome", quer.call("nome")); botao(_r_digita(), "Digitar o endereço", quer.call("digita"), 26); botao(_r_testa(), "Conferir a internet", quer.call("testa"), 26)
	Des.texto(self, Des.g(), Vector2(size.x * .5, 646 + desce()), "Sem Wi-Fi? Ligue o roteador (ponto de acesso) de um celular e entrem todos nele. Não gasta internet.", 21, Color.WHITE, {al = 1, ow = 7})
	Des.texto(self, Des.g(), Vector2(size.x * .5, 680 + desce()), "Todos precisam do jogo na versão %s.%s" % [Rede.versao(), "   Este aparelho: " + _ips[0] if _ips.size() else ""], 19, Color(1, 1, 1, .8), {al = 1, ow = 6})
	if _indo: _pinta_indo()
func _pinta_vazio(r: Rect2, T: Color) -> void:
	var m := r.get_center() + Vector2(0, -8); ondas(m, 92.0, Color("#7fd0ff"), false); Des.disco(self, m, 13, T); Des.disco(self, m, 9, Des.OURO)
	var l1 := "Procurando salas" + ".".repeat(int(_t * 2.0) % 4) if _ips.size() else "Este aparelho está sem rede"; var l2 := "As do mesmo Wi-Fi e as abertas a todos aparecem sozinhas." if _ips.size() and _tem() else "Quando alguém abrir uma sala no mesmo Wi-Fi, ela aparece aqui sozinha." if _ips.size() else "Ligue o Wi-Fi, ou o roteador do celular, e volte aqui."
	if Rede.barrado and _ips.size(): l1 = "O sistema não deixou o jogo olhar a rede"; l2 = "Abra Ajustes, Privacidade e Segurança, Rede Local, e ligue o Frevo Kart." if OS.has_feature("macos") else "Libere o Frevo Kart no firewall, ou digite o endereço da sala."
	elif _t > 9.0 and _ips.size(): l2 = "Wi-Fi sem internet? Desligue os dados móveis deste celular e tente de novo." if Jogo.movel() and fmod(_t, 14.0) < 7.0 else "Nada ainda. Confira se os dois estão no mesmo Wi-Fi ou digite o endereço."      # sem internet no Wi-Fi, o Android manda tudo pelos dados móveis
	Des.texto(self, Des.t(), Vector2(m.x, r.end.y - 62), l1, 26, Color.WHITE, {al = 1, ow = 9}); Des.texto(self, Des.g(), Vector2(m.x, r.end.y - 30), cabe(Des.g(), l2, 20, r.size.x - 50.0), 20, Color(1, 1, 1, .85), {al = 1, ow = 6})
func _pinta_indo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .05, .18, .82)); var m := size * .5 + Vector2(0, -104); ondas(m, 110.0, Des.OURO); _aparelho(m, .8); var cod: String = Rede.sala.get("codigo", ""); var l1 := "Batendo na porta de " + Rede._alvo; var l2 := ""
	if Rede.procurando(): l1 = "Procurando corrida"; l2 = "Se ninguém estiver esperando agora, o jogo abre uma sala para você."
	elif Rede.resgate: l1 = "Voltando para a sala"
	elif cod != "": l1 = "Entrando na sala " + Rede.escrito(cod); l2 = "Batendo direto na porta de quem abriu." if Rede.direta() else "Os dois aparelhos estão se procurando pela internet."
	if Rede.espera_dono(): l1 = "A sala%s está sem ninguém na tela" % (" " + Rede.escrito(cod) if cod != "" else ""); l2 = "Quem abriu deve estar com outro aplicativo na frente, ou com a rua carregando. Vou entrar assim que voltar."
	Des.texto(self, Des.t(), size * .5 + Vector2(0, 16), l1, 34, Color.WHITE, {al = 1, ow = 11, inc = .12}); if l2 != "": Des.texto(self, Des.g(), size * .5 + Vector2(0, 54), l2, 21, Color(1, 1, 1, .9), {al = 1, ow = 7})
	botao(zona("desiste"), "Desistir", foco == "desiste")
## De volta à sala de onde se caiu: vem antes das outras.
func _pinta_volta(r: Rect2, s: Dictionary, on: bool) -> void:
	Des.quadro(self, r.grow(2.0 if on else 0.0), Des.VERM.lightened(.08) if on else Color("#d98a12"), Des.BRASA if on else Color("#9a4a10"), Des.OURO, 3.5 if on else 2.5, false, .06); var c := Vector2(r.position.x + 58, r.get_center().y); draw_arc(c, 19, .9, 5.9, 24, Des.TINTA, 11.0, true); draw_arc(c, 19, .9, 5.9, 24, Color.WHITE, 6.0, true)
	for q in [[9.0, Des.TINTA], [5.0, Color.WHITE]]: var p := c + Vector2.from_angle(5.95) * 19.0; var e: float = q[0]; draw_colored_polygon(PackedVector2Array([p + Vector2(-e * 1.5, -e * .4), p + Vector2(e * 1.5, -e * .7), p + Vector2(e * .3, e * 1.6)]), q[1])
	Des.texto(self, Des.t(), Vector2(r.position.x + 110, r.position.y + 33), cabe(Des.t(), "Voltar para a sala de " + _dono(s), 27, r.size.x - 130.0), 27, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), Vector2(r.position.x + 108, r.position.y + 58), "Seu lugar fica guardado por pouco tempo.", 19, Color.WHITE, {ow = 6})
func _pinta_sala(r: Rect2, s: Dictionary, on: bool) -> void:
	var m := Rede.serve(s); var net: bool = s.codigo != ""; Des.quadro(self, r.grow(2.0 if on else 0.0), Des.VERM.lightened(.08) if on else Color("#17807f") if net else Color("#2f56bd"), Des.BRASA if on else Color("#0d4a55") if net else Color("#1a3280"), Des.OURO if on else Color(1, 1, 1, .6), 3.5 if on else 2.0, false, .06); Des.foto(self, Des.postal(s.pista), Rect2(r.position.x + 5, r.position.y + 4, 112, r.size.y - 8), Color.WHITE, .06, 1.1)
	var w := r.size.x - 128.0 - 158.0; Des.texto(self, Des.t(), Vector2(r.position.x + 132, r.position.y + 33), cabe(Des.t(), "Sala de " + _dono(s), 27, w), 27, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), Vector2(r.position.x + 130, r.position.y + 58), cabe(Des.g(), Jogo.MODOS[s.modo][0] + ("" if s.modo == "copa" else ", " + Jogo.nome_pista(s.pista)), 19, w), 19, Color(1, 1, 1, .92), {ow = 6})
	Des.texto(self, Des.t(), Vector2(r.end.x - 18, r.position.y + 34), "%d de %d" % [s.gente, Rede.MAX], 25, Des.OURO, {al = 2, ow = 9}); Des.texto(self, Des.g(), Vector2(r.end.x - 18, r.position.y + 58), m if m != "" else ("Internet, " if net else "") + ("correndo" if s.fase == "corrida" else "esperando"), 17, Color("#ff9a8a") if m != "" else Color.WHITE, {al = 2, ow = 6})
## Um celular deitado com um kart na tela.
func _aparelho(c: Vector2, e: float) -> void:
	var b := func(w: float, h: float, r: float, cor: Color): var q := Rect2(c - Vector2(w, h) * .5 * e, Vector2(w, h) * e); draw_style_box(Visual.caixa(cor, int(r * e)), q)
	b.call(134.0, 82.0, 16.0, Des.TINTA); b.call(126.0, 74.0, 13.0, Color.WHITE); b.call(106.0, 60.0, 5.0, Des.AZUL); var k := Rect2(c - Vector2(53, 30) * e, Vector2(106, 60) * e); Des.foto(self, Des.postal(Jogo.pista), k, Color.WHITE, 0.0, 1.15 + .08 * sin(_t * .7)); Des.rosto(self, Jogo.piloto, Rect2(c - Vector2(30, 30) * e, Vector2(60, 60) * e), Color.WHITE, 0.0)
