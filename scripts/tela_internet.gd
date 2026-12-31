class_name TelaInternet extends TelaZonas
## Conferir a internet: testa, com as mesmas peças da corrida, se este aparelho consegue correr com quem está em outra casa, e guarda o endereço do serviço de salas.
var _tdiario := -9.0; var _tem := false; var _s: Sonda; var _tec: Teclado = null; var _fim := 0.0; var _nota := []
func _ready() -> void: super(); foco = "voltar"; Rede.acha_servico(testa)
func _exit_tree() -> void: if _s and not _s.pronto: _s.fecha()
func testa() -> void:
	if not is_inside_tree(): return
	if _s and not _s.pronto: _s.fecha()
	_nota = []; _fim = 0.0; _s = Sonda.new(Rede.servico(), {"p": Rede.PROTOCOLO, "v": Rede.versao()}); queue_redraw()
func _process(d: float) -> void:
	super(d); if _s == null: return
	_s.anda(); if _s.pronto and _nota.is_empty(): _nota = _s.resumo(); _fim = _t; Diario.anota("teste da internet: %s. Serviço %s, conversa direta %s, porta %s, desvio %s" % [_nota[1], _s.servico, _s.direta, _s.porta, _s.desvio]); Som.toca("item" if _nota[0] > 1 else "clique", 1.0, -8.0)
func _quadro() -> Rect2: return Rect2(96, 106 + desce(), size.x - 192.0, 424)
func _r_b(i: int) -> Rect2: var w := (size.x - 192.0 - 56.0) / 3.0; return Rect2(92 + i * (w + 28.0), 566 + desce(), w, 62)
func zonas() -> Array: return [["voltar", _r_voltar()], ["testa", _r_b(0)], ["troca", _r_b(1)], ["diario", _r_b(2)]]
func volta() -> void: voltar.emit()
func aperta(id: String, _p: Vector2) -> void:
	Som.toca("clique", .9, -5.0)
	match id:
		"voltar": voltar.emit()
		"testa": testa()
		"troca": _pede()
		"diario": _tdiario = _t; _tem = Diario.tem(); if _tem: Rede.compartilha(Diario.texto(), "Mandar o diário")
func _pede() -> void:
	var t := Teclado.new(); t.titulo = "Serviço de salas"; t.dica = "Deixe vazio para usar o do jogo." if Jogo.cfg.servico != "" else "O endereço de quem dá os códigos. Só mude se alguém te passou outro."; t.vazio = "exemplo.workers.dev"; t.url = true; t.maximo = 90; t.texto = str(Jogo.cfg.servico).trim_prefix("https://")
	t.confere = func(x: String) -> String: return "" if x.strip_edges() == "" or Rede.url_servico(x) != "" else "Isto não parece um endereço de internet."
	t.pronto.connect(func(x: String): Jogo.cfg.servico = Rede.url_servico(x); Jogo.salva(); testa()); _tec = t; add_child(t); t.tree_exited.connect(func(): _tec = null; if is_inside_tree(): grab_focus())

# ------------------------------------------------------------------ desenho
func pinta() -> void:
	topo("Conferir a internet"); var r := _quadro(); Des.quadro(self, r, Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .05); var x := r.position.x + 60.0
	var tem: bool = _s != null; var L := [["Serviço de salas", {"…": "Chamando", "ok": "Respondeu em %d ms" % (_s.ms if _s else 0), "nada": "Este jogo ainda não tem um", "falhou": "Não respondeu"}, _s.servico if _s else "…"],
		["Conversa direta", {"…": "Olhando o roteador", "abre": "O roteador deixa", "muda": "O roteador dificulta", "talvez": "Passa, falta conferir", "barra": "Esta rede barra"}, _s.direta if _s else "…"],
		["Porta no roteador", {"…": "Pedindo ao roteador", "abriu": "Abre quando o jogo pede", "partilhado": "A operadora divide o endereço", "nada": "Não atende a pedidos"}, _s.porta if tem else "…"],
		["Desvio, se precisar", {"…": "Esperando a vez" if _s == null or _s.direta == "…" else "Pedindo um lugar", "ok": "Tem", "nada": "Este serviço não tem", "falhou": "Não respondeu"}, _s.desvio if _s else "…"]]
	for i in 4:
		var y := r.position.y + 50.0 + i * 48.0; var e: String = L[i][2]; var c := Vector2(x + 14 - i * 3, y - 9); _bola(c, "…" if e == "…" else "sim" if e in ["ok", "abre", "abriu"] else "quase" if e in ["muda", "talvez", "nada", "partilhado"] else "nao")
		Des.texto(self, Des.t(), Vector2(x + 48 - i * 3, y), L[i][0], 27, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), Vector2(r.end.x - 56 - i * 3, y), L[i][1][e], 22, Color(1, 1, 1, .8) if e == "…" else Color.WHITE, {al = 2, ow = 7})
	var m := Vector2(size.x * .5, r.position.y + 218); draw_line(Vector2(r.position.x + 50, m.y), Vector2(r.end.x - 50, m.y), Color(1, 1, 1, .25), 2.0)
	if _nota.is_empty(): ondas(m + Vector2(0, 104), 78.0, Des.OURO, false); Des.disco(self, m + Vector2(0, 104), 12, Des.TINTA); Des.disco(self, m + Vector2(0, 104), 8, Des.OURO)
	else:
		var e := Des.mola(clampf((_t - _fim) * 2.6, 0.0, 1.0)); for i in 3: _barra(Vector2(m.x - 54 + i * 40, m.y + 66), 14.0 + i * 13.0, i < _nota[0], e)
		var tam := 44; while tam > 26 and Des.larg(Des.t(), _nota[1], tam) > r.size.x - 90.0: tam -= 1
		Des.letreiro(self, m + Vector2(0, 118), _nota[1], tam, Color.WHITE, [Des.VERM, Des.BRASA, Des.AZUL, Des.VERDE][_nota[0]], 1, maxf(e, .01)); var y := m.y + 130.0
		for l in Des.linhas(Des.g(), _nota[2], 22, r.size.x - 150.0): y += 28.0; Des.texto(self, Des.g(), Vector2(m.x, y), l, 22, Color.WHITE, {al = 1, ow = 7})
	botao(_r_b(0), "Testar de novo" if _nota.size() else "Testando" + ".".repeat(int(_t * 2.0) % 4), foco == "testa"); botao(_r_b(1), "Trocar o serviço", foco == "troca"); botao(_r_b(2), "Mandar o diário", foco == "diario"); var s := Rede.servico().get_slice("://", 1)
	if _t - _tdiario < 6.0: Des.texto(self, Des.g(), Vector2(size.x * .5, 676 + desce()), "Diário copiado. Cole numa mensagem para quem faz o jogo: ele conta como foi a ligação, sem nomes nem endereços." if _tem else "O diário está vazio. Jogue em rede uma vez, e ele conta como foi a ligação.", 19, Des.OURO, {al = 1, ow = 6}); return
	Des.texto(self, Des.g(), Vector2(size.x * .5, 676 + desce()), "Serviço: " + cabe(Des.g(), s, 19, size.x - 400.0) + ("  (escolhido por você)" if Jogo.cfg.servico != "" else "") if s != "" else "Como ligar o serviço de salas, de graça: pasta servico do repositório do jogo.", 19, Color(1, 1, 1, .85), {al = 1, ow = 6})
func _bola(c: Vector2, q: String) -> void:
	Des.disco(self, c, 18, Des.TINTA)
	match q:
		"…": Des.disco(self, c, 15, Color("#2b4fae")); draw_arc(c, 10, _t * 6.0, _t * 6.0 + 4.2, 20, Color.WHITE, 3.5, true)
		"sim": Des.disco(self, c, 15, Des.VERDE); draw_polyline(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(-2, 6), c + Vector2(8, -6)]), Color.WHITE, 4.0, true)
		_: Des.disco(self, c, 15, Des.BRASA if q == "quase" else Des.VERM); Des.texto(self, Des.t(), c + Vector2(0, 9), "!", 26, Color.WHITE, {al = 1})
func _barra(p: Vector2, h: float, on: bool, e: float) -> void: var r := Rect2(p.x, p.y - h * e, 28, h * e); Des.quadro(self, r, Des.OURO if on else Color("#24398a"), Des.BRASA if on else Color("#1a2a6a"), Color.WHITE if on else Color(1, 1, 1, .4), 2.0, false, .12)
