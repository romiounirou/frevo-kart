extends Node
## As telas da cidade aberta, sem desenhar: a escolha de onde sair, o minimapa, o mapa da pausa, o destino marcado e a viagem. Confere também os números escritos no código, os nomes das ruas,
## o que pode e o que não pode apagar um destino, a chegada em cada lugar famoso, a troca de qualidade no meio do passeio e que a cidade inteira nunca vire pista de corrida.
var falhou := 0
func ok(b: bool, q: String) -> void: print(("  ok     " if b else "  FALHOU ") + q); if not b: falhou += 1
func q(n := 1) -> void: for i in n: await get_tree().process_frame
func ate(f: Callable, s := 15.0) -> void:
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func _clica(no: Control, o: Vector2) -> void:
	for ap in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap; e.position = o; e.global_position = o; no.get_viewport().push_input(e, true); await q(2)
func _ready() -> void:
	get_window().size = Vector2i(1280, 720); await q(2); Mundo.guardado("cidade").lugares = {}; Mundo.guardado("cidade")["bairros"] = {}; var cid := Cidade.eu(); ok(cid != null, "o mapa abre"); var nb := {}; for t in cid.de.size(): if cid.classe[t] < Cidade.CORRE and cid.de[t] != cid.para[t] and cid.daqui.has(cid.bairro(t)) and cid.municipio(t) != "": nb[cid.bairro(t)] = nb.get(cid.bairro(t), 0) + 1
	ok(nb.size() == MundoCidade.BAIRROS and cid.daqui.size() == nb.size(), "%d bairros do Recife e de Olinda no mapa, %d no código" % [nb.size(), MundoCidade.BAIRROS]); var raros := nb.keys().filter(func(k): return nb[k] < 6); print("    com menos de seis trechos: ", raros)
	ok(Conquistas.LISTA.cidade_toda[3] == MundoCidade.BAIRROS and str(MundoCidade.BAIRROS) in Conquistas.LISTA.cidade_toda[1] and Conquistas.LISTA.guia[3] == MundoCidade.LUGARES, "as conquistas pedem os mesmos números"); _nomes(cid); _so_livre()
	if Jogo.args.has("bairros"):
		var l := nb.keys(); l.sort(); var mu := {}
		for t in cid.de.size(): mu[cid.bairro(t)] = cid.municipio(t)
		var tx := ""
		for k in l: tx += "%s/%s %d; " % [k, String(mu[k]).left(1), nb[k]]
		print(tx); get_tree().quit(); return
	var nm := 0; for k: String in cid.marcos: if cid.marcos[k].nome: nm += 1
	ok(nm == MundoCidade.LUGARES, "%d lugares com nome no mapa, %d no código" % [nm, MundoCidade.LUGARES])
	# de onde sair
	var s := TelaSaida.new(); add_child(s); var saiu := [0]; s.sai.connect(func(): saiu[0] += 1); await ate(func(): return s.lista.size() > 0)
	ok(s.lista.size() >= 5, "%d lugares prontos" % s.lista.size()); ok(s.ponto != Vector2.INF and s.nome != "", "já vem um escolhido: " + s.nome + " (" + s.onde + ")"); await q(50)
	for i in s.lista.size(): s._aperta(2 + i); ok(s.onde != "", "%s fica em %s" % [s.nome, s.onde])
	s._toca(cid.meio(cid.acha("rua da aurora", 1)[0].t)); ok(s.nome.begins_with("Rua da Aurora"), "toque na rua: " + s.nome); var cx := s._bx(1); await _clica(s, cx.get_center()); ok(saiu[0] == 1, "Sair daqui funciona com o dedo"); ok(Jogo.lugar.distance_to(s.ponto) < .1, "sai de onde se tocou"); s.queue_free()
	# a cidade
	var a2 := CidadeAberta.comeca({"lugar": CidadeAberta.lugar_de("carmo_recife")}); while not a2.pronto and a2.erro == "": await q()
	a2.espera(); ok(a2.marcos.has("carmo_recife") and a2.marcos.values().all(func(m): return m is PackedScene), "%d monumentos já abertos quando se sai do Carmo" % a2.marcos.size()); a2.larga(); a2 = null; await q(3)
	Jogo.modo = "livre"; Jogo.pista = "cidade"; Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar}); while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await q()
	Jogo.aberta.espera(); ok(Jogo.aberta.erro == "", "a cidade abre"); var c: Node = load("res://cenas/corrida.tscn").instantiate(); add_child(c); var w: MundoCidade = c.pista.mundo; c._tc = .05
	await q(90)
	ok(w.meio_ruas != Vector2.INF and w.nomes.size() > 50 and w.ruas_mapa[0].size() + w.ruas_mapa[1].size() > 100, "minimapa com %d ruas" % w.nomes.size()); ok(w.agua_mapa != null, "o rio aparece no minimapa"); ok(w.placar().begins_with("Bairros"), w.placar()); ok(c.pista.vida is VidaCidade and c.pista.vida.carros_agora.size() >= 0, "há trânsito")
	var v: VidaCidade = c.pista.vida; ok(v._carros.filter(func(k): return k.r != null).size() >= v._carros.size() * .6, "%d de %d carros na rua" % [v._carros.filter(func(k): return k.r != null).size(), v._carros.size()]); ok(v._calc.size() > 10, "%d calçadas com gente" % v._calc.size())
	while not w.vivo.rotas.pronto: await q()
	c.hud._abre_mapa(); var m: MapaAberto = c.hud._mapao; await ate(func(): return m.mp.c != null); ok(m != null and get_tree().paused, "o mapa abre e a corrida para"); ok(m.mp.c != null, "o mapa desenha"); var z := m.mp.no_mapa(m._mira()); ok(z.distance_to(Vector2(c.eu.global_position.x, c.eu.global_position.z) + w.O) < 3.0, "abre onde se está")
	m._toca(cid.meio(cid.acha("avenida agamenon", 1)[0].t)); ok(m.nome != "", "toque: %s, %s" % [m.nome, m.onde]); m._aperta(1); await q(4); ok(w.destino != Vector3.INF and not get_tree().paused, "destino marcado, a corrida volta"); await ate(func(): return w.vivo.gps.size() > 0, 8.0)
	ok(w.vivo.gps.size() > 100, "linha dourada com %d m" % int(Rotas.comp(w.vivo.gps))); ok(w.rotulo() == "Destino", "a seta diz Destino")
	await _destino(c, w); c.hud._abre_mapa(); await q(8); m = c.hud._mapao
	var z0 := m.mp.centro; var arr := [Vector2(400, 300), Vector2(700, 330), Vector2(1100, 340)]; for i in 3: await _mouse(m, arr[i], i == 0, i == 2)
	ok(m.mp.centro != z0 and not m.mp._arr, "o mapa larga o mouse quando o botão sobe em cima do painel"); z0 = m.mp.centro; await _mouse(m, Vector2(500, 200), false, false); ok(m.mp.centro == z0, "e não anda mais sozinho")
	m._aperta(1); await q(3); ok(w.destino == Vector3.INF, "tirar o destino"); m.fechou.emit(); await q(4)
	# destino em cima de um viaduto: a altura vai junto
	c.hud._abre_mapa(); await q(8); m = c.hud._mapao; await ate(func(): return m.mp.c != null); var vt: int = cid.que_sobem().filter(func(t: int) -> bool: return cid.corre(t) and w.vivo.rotas.liga(t) and cid.nome_de[t] and cid.comp[t] > 300.0 and cid.altura_em(t, cid.meio(t)) > 6.0)[0]; m._toca(cid.meio(vt)); var onde_v := "%s, %s" % [m.nome, m.onde]; m._aperta(1); await q(4)
	var so: float = w.destino.y - w.ac.alt(w.destino.x, w.destino.z); ok(so > 4.0, "destino em cima do viaduto, a %.1f m do chão: %s" % [so, onde_v]); await ate(func(): return w.vivo.gps.size() > 0, 12.0); ok(w.vivo.gps.size() > 20, "a linha dourada chega lá: %d m" % int(Rotas.comp(w.vivo.gps))); w.marca(Vector3.INF); await q(4)
	# viagem: só para estrela já visitada
	c.hud._abre_mapa(); await q(8); m = c.hud._mapao; m.sel = "se"; var e: Dictionary = cid.marcos["se"]; m.ponto = Vector2(e.x, e.z); m.nome = e.nome; ok(m.botoes().size() == 2, "sem visita não há viagem"); Mundo.guardado("cidade").lugares[e.nome] = 1; ok(m.botoes().size() == 3, "com visita, há"); m.fechou.emit(); await q(4)
	var ca: Array = v._carros.filter(func(k): return k.r != null); var fora := ca.filter(func(k): return w._qd(k.p.x, k.p.z) != null and w.dist(k.p.x, k.p.z) < .2).size(); ok(fora <= 1, "%d de %d carros encostados em parede" % [fora, ca.size()])
	await _portas(cid, c, w); await _volta(w, c); await _qualidade(c, w)
	print("TELAS DA CIDADE: ", "PASSOU" if falhou == 0 else "FALHOU (%d)" % falhou); get_tree().quit(falhou)
func _mouse(no: Control, o: Vector2, desce: bool, sobe: bool) -> void:
	var e := InputEventMouseMotion.new(); e.position = o; e.global_position = o; e.relative = Vector2(30, 5); e.button_mask = MOUSE_BUTTON_MASK_LEFT; no.get_viewport().push_input(e, true); await q(1)
	if desce or sobe: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = desce; b.position = o; b.global_position = o; no.get_viewport().push_input(b, true); await q(1)
## Nome de rua: um só, em português, sem nome de loja; e o artigo certo na frente dele.
func _nomes(cid: Cidade) -> void:
	var ruins := Array(cid.nomes).filter(func(n): return ";" in n or n.ends_with(" lane") or n.ends_with(" avenue") or n.ends_with(" passage") or n.split(" ")[0] in Cidade.LOJAS); ok(ruins.is_empty(), "%d nomes de rua limpos" % cid.nomes.size() if ruins.is_empty() else str(ruins))
	var soltas := 0; for t in cid.de.size(): if cid.nome_de[t] and cid.nomes[cid.nome_de[t]] == "": soltas += 1
	ok(soltas == 0, "rua sem nome é sempre a de número zero"); ok(Cidade._nome("Avendia Engenheiro Jose Estelita;Avenida José Estelita") == "Avenida José Estelita" and Cidade._nome("Rua A lane") == "Rua A", "dois nomes viram um")
	for e: Array in [["Córrego do Jenipapo", "o "], ["Alto do Capitão", "o "], ["Rua da Aurora", "a "], ["Avenida Norte", "a "], ["Largo da Paz", "o "], ["Segunda Travessa do Cajueiro", "a "], ["TI Joana Bezerra", "o "], ["Ladeira da Sé", "a "], ["Ponte do Limoeiro", "a "]]: if Mundo._artigo(e[0]) != e[1] + e[0]: ok(false, "artigo errado: " + Mundo._artigo(e[0]))
	ok(Cidade.lugar("", "Olinda") == "Olinda" and Cidade.lugar("Janga", "") == "Janga" and Cidade.lugar("Carmo", "Olinda") == "Carmo, Olinda", "lugar sem bairro ou sem cidade não deixa vírgula solta")
## A cidade inteira só existe no mundo aberto: nem corrida, nem sala, nem modo secreto podem abrir com ela.
func _so_livre() -> void:
	var antes := [Jogo.modo, Jogo.pista, Jogo.receita]; Jogo.pista = "cidade"; ok(Jogo.corrivel() == Jogo.PISTAS[0], "na cidade inteira não se corre"); Jogo.pista = "rua"; Jogo.receita = {}; ok(Jogo.corrivel() == Jogo.PISTAS[0], "nem numa rua que ninguém escolheu"); Jogo.pista = "caxanga"; ok(Jogo.corrivel() == "caxanga", "nas outras, sim")
	Jogo.pista = "cidade"; Jogo.modo = "livre"; if Rede.abre(28410, false, "casa"): ok(Rede.sala.pista == Jogo.PISTAS[0], "a sala abre com " + str(Rede.sala.pista)); Rede.sai()
	else: ok(false, "a sala não abriu")
	Jogo.modo = antes[0]; Jogo.pista = antes[1]; Jogo.receita = antes[2]
## O destino marcado continua lá depois de um facho de entrega, de um racha e de uma entrega pedida por engano.
func _destino(c: Node, w: MundoCidade) -> void:
	var d := w.destino; var o: Vector3 = c.eu.global_position; w._ents[0] = o; w._entregas(c.eu, o, .016); ok(w.entrega.is_empty() and w.destino == d, "passar por um facho azul não apaga o destino"); ok(not w._coleta.any(func(f): return f.visible), "nem aparecem fachos no caminho")
	var k: Kart = w.vivo.gente[0].k; w.vivo.racha = {"k": k, "fase": "vale", "alvo": o + Vector3(200, 0, 0), "rota": PackedVector2Array([Vector2(o.x, o.z), Vector2(o.x + 200, o.z)]), "meu": 0, "t": 1.0, "tot": 200.0}; w._farol.visible = false; w.vivo._acaba_racha(false); ok(w.destino == d and w._farol.visible and Vector2(w._farol.position.x, w._farol.position.z).distance_to(Vector2(d.x, d.z)) < .1, "depois do racha o facho amarelo volta ao destino")
	w.marca(Vector3.INF); w._perto_coleta(o); ok(w._coleta.any(func(f): return f.visible), "sem destino, os fachos azuis voltam"); w._ents[0] = o; c.eu.vel = 0.0; w._entregas(c.eu, o, .016)
	ok(not w.entrega.is_empty() and w.cid.nome_de[w.entrega.para] != 0 and w.cid.bairro(w.entrega.para) != "", "entrega para %s, em %s" % [Mundo._artigo(w.cid.rua(w.entrega.para)), w.cid.bairro(w.entrega.para)]); ok(not w.entrega.certo, "o prazo espera o caminho até lá")
	c.hud.pausa(); await q(4); var bt := _botoes(c.hud); ok("Desistir da entrega" in bt, "a pausa deixa desistir da entrega"); c.hud.pausa(); await q(4); w.desiste(); ok(w.entrega.is_empty() and w.destino == Vector3.INF, "entrega largada"); w.marca(d); await ate(func(): return w.vivo.gps.size() > 0, 8.0)
	c.hud.marco("Primeira", ""); c.hud.marco_depois("Segunda", ""); ok(c.hud._mn.text == "Primeira", "a segunda placa espera a primeira ser lida"); await q(200); ok(c.hud._mn.text == "Segunda", "e aparece depois")
func _botoes(n: Node) -> Array: return n.find_children("*", "Button", true, false).map(func(f): return f.text)
## Cada lugar famoso tem uma porta na rua: chega-se a ela pelo caminho dourado, e parar ali conta como visita.
func _portas(cid: Cidade, c: Node, w: MundoCidade) -> void:
	var r: RotasCidade = w.vivo.rotas; var o: Vector3 = c.eu.global_position; var ruins := []; var pior := 0.0; var longe := 0.0
	for e: Dictionary in c.pista.J.marcos:
		var pt: Vector2 = e.porta; var s := {"rota": PackedVector2Array()}; r._acha(Vector2(o.x, o.z), pt, s); var fim: Vector2 = s.rota[-1] if s.rota.size() else Vector2(1e5, 1e5); var f := fim.distance_to(pt); pior = maxf(pior, f); longe = maxf(longe, pt.distance_to(Vector2(e.x, e.z)))
		if f > 20.0: ruins.append([e.nome, int(f)])
	ok(ruins.is_empty(), "os %d lugares têm porta e caminho (o caminho para a %d m dela no pior caso; a porta mais longe do meio fica a %d m)" % [c.pista.J.marcos.size(), int(pior), int(longe)] if ruins.is_empty() else "sem chegar: " + str(ruins))
	var lug: Dictionary = Mundo.guardado("cidade").lugares; lug.clear(); c.vistos.clear(); for e: Dictionary in c.pista.J.marcos: w._lugares(Vector3(e.porta.x, 0, e.porta.y)); w._lugares(Vector3(e.porta.x, 0, e.porta.y))
	ok(lug.size() == MundoCidade.LUGARES, "parar na porta conta: %d de %d" % [lug.size(), MundoCidade.LUGARES]); await q(1)
	ok(Mundo.guardado("cidade").bairros.size() >= 1, "o bairro de onde se sai já ganha carimbo: %s" % [Mundo.guardado("cidade").bairros.keys()])
	var b: Dictionary = Mundo.guardado("cidade").bairros; var antes := b.size(); w._carimba("Janga", ""); w._carimba("Aldeia", ""); ok(b.size() == antes, "bairro de outra cidade não entra na conta")
## Voltar para a rua funciona mesmo quando os últimos pontos bons ficaram numa quadra que já desceu.
func _volta(w: MundoCidade, c: Node) -> void:
	w._seguros = [[Vector3(9000, 0, 9000), 0.0], [Vector3(-9000, 0, 9000), 0.0]]; w._volta_ao_bom(c.eu); var o: Vector3 = c.eu.global_position; ok(w._qd(o.x, o.z) != null and w.dist(o.x, o.z) > 1.0 and w.tipo(o.x, o.z) == 0, "sem ponto bom por perto, volta para a rua mais próxima"); w._seguros = []; await q(5)
## Baixar a qualidade no meio do passeio encolhe a cidade erguida; subir a estende.
func _qualidade(c: Node, w: MundoCidade) -> void:
	var antes: int = Jogo.cfg.qualidade; var n := []
	for v: int in [3, 0, antes]:
		Jogo.cfg.qualidade = v; w._alcances(); ok(Vector2(w.ob.rp, w.ob.rl) == CidadeAberta.raios(), "qualidade %d: quadras a %d m, volumes a %d m" % [v, int(w.ob.rp), int(w.ob.rl)]); var t := Time.get_ticks_msec(); await q(40)
		while (w.ob.falta() > 0) and Time.get_ticks_msec() - t < 14000: await q(5)
		n.append(w.ob._nos.size())
	ok(n[1] < n[0] * .7, "no Ultra %d quadras na tela, na Baixa %d" % [n[0], n[1]])
