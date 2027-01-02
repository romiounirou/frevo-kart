extends Node
## O som da cidade aberta: toda fala de bairro e de lugar famoso existe, cada canto soa como deve (mar na praia, passarinho na praça, sapo no mangue, feira no mercado), a rádio troca e volta, e nada fica tocando na saída.
## godot --headless --fixed-fps 60 res://testes/sons_cidade.tscn
var falhou := 0; var w: MundoCidade; var c: Node
func ok(b: bool, q: String) -> void:
	print(("  ok     " if b else "  FALHOU ") + q); if not b: falhou += 1
func _ready() -> void:
	var cid := Cidade.eu(); var sem := []
	for b: String in cid.daqui: if not ResourceLoader.exists("res://sons/narra/bairro_%s.ogg" % Cidade.limpa(b).replace(" ", "_")): sem.append(b)
	ok(sem.is_empty(), "os %d bairros têm fala %s" % [cid.daqui.size(), sem]); ok(cid.daqui.size() == MundoCidade.BAIRROS, "a conta dos bairros é %d" % MundoCidade.BAIRROS); sem = []; var nl := 0
	for id: String in cid.marcos: if cid.marcos[id].nome: nl += 1; if not ResourceLoader.exists("res://sons/narra/lugar_%s.ogg" % id): sem.append(id)
	ok(sem.is_empty(), "os %d lugares famosos têm fala %s" % [nl, sem]); ok(nl == MundoCidade.LUGARES, "a conta dos lugares é %d" % MundoCidade.LUGARES); sem = []
	for q in Som.RADIO: if not ResourceLoader.exists("res://sons/%s.ogg" % q[0]): sem.append(q[0])
	for n in ["amb_mar", "amb_rio", "amb_mangue", "amb_aves", "amb_grilos", "amb_rua", "amb_feira", "amb_torcida", "sino", "navio", "aviao", "trem", "coruja"]: if not ResourceLoader.exists("res://sons/%s.ogg" % n): sem.append(n)
	ok(sem.is_empty(), "estações da rádio e sons de lugar %s" % [sem]); sem = []
	for n in Som.DO_BAIRRO: if not cid.daqui.has(n): sem.append(n)
	ok(sem.is_empty(), "os bairros com ritmo próprio existem %s" % [sem])
	Jogo.modo = "livre"; Jogo.pista = "cidade"; Jogo.lugar = _lugar("avenida boa viagem"); Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar})
	while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await get_tree().process_frame
	Jogo.aberta.espera(); c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); w = c.pista.mundo; c._tc = .05
	var s := w.sons; var P := {}
	for q in [["praia de Boa Viagem", [-8.1185, -34.8945]], ["parque da Jaqueira", [-8.0372, -34.9040]], ["beira do mangue no Pina", [-8.0950, -34.8960]], ["mercado da Encruzilhada", [-8.0369, -34.8921]], ["estádio da Ilha", [-8.0634, -34.9030]], ["alto do morro, Nova Descoberta", [-8.0035, -34.9230]], ["Marco Zero", [-8.0631, -34.8712]], ["Cabanga", [-8.0790, -34.8895]]]:
		var v := cid.local(q[1][1], q[1][0]) - w.O; var t := Time.get_ticks_usec(); s._mede(v); var ms := (Time.get_ticks_usec() - t) * .001; s._mapa = s._novo; s._onde = v; s.passo(Vector3(v.x, 2, v.y), .4); s.fecha(); P[q[0]] = s.mistura; var l := []
		for n in s.mistura: if s.mistura[n] > .05: l.append("%s %.2f" % [n, s.mistura[n]])
		print("  ", q[0], ": ", ", ".join(l), "  (", snappedf(ms, .1), " ms)")
	ok(P["praia de Boa Viagem"].mar > .5, "na praia se ouve o mar"); ok(P["alto do morro, Nova Descoberta"].mar < .01 and P["parque da Jaqueira"].mar < .01 and P["Cabanga"].mar < .01, "longe da praia, não")
	ok(P["parque da Jaqueira"].aves > .4, "no parque cantam os passarinhos"); ok(P["beira do mangue no Pina"].mangue > .1, "no mangue coaxam os sapos"); ok(P["mercado da Encruzilhada"].feira > .5, "na porta do mercado tem feira"); ok(P["estádio da Ilha"].torcida > .5, "no estádio tem torcida"); ok(P["Marco Zero"].rio > .1 or P["Marco Zero"].mar > .1, "no cais se ouve a água")
	# a rádio
	ok(Som.radio_ligada(), "a rádio liga na saída: " + Som.radio_nome()); var vi := {}; var prim := Som.radio_nome()
	for i in Som.RADIO.size() + 1:
		Som.radio_troca(); for k in 120: await get_tree().process_frame
		vi[Som.radio_nome()] = 1
		if Som.no_ar < Som.RADIO.size(): ok(Som._mus.playing and Som._mus.stream == Som._som(Som.RADIO[Som.no_ar][0]), "toca " + Som.radio_nome())
		else: ok(not Som._mus.playing and not Jogo.cfg.radio, "sem música: " + Som.radio_nome())
	ok(vi.size() == Som.RADIO.size() + 1 and Som.radio_nome() == prim, "a volta inteira passa por %d estações" % vi.size()); Som._rmao = 0.0; Som._rt = 50.0; Som.radio_bairro("Amaro Branco"); for k in 120: await get_tree().process_frame
	ok(Som.radio_nome() == "Coco de roda", "entrar no Amaro Branco puxa o coco"); Som.radio_bairro("Carmo"); ok(Som._rprox < 0, "mas não troca logo em seguida")
	ok(Som._amb.size() > 0, "%d sons de lugar no ar" % Som._amb.size()); w.diz_lugar("bairro_boa_viagem", 3); ok(Som._loc.playing, "o narrador diz o bairro")
	Som.para_tudo(); await get_tree().process_frame; ok(Som._amb.is_empty() and not Som._mus.playing and not Som.radio_ligada(), "na saída, tudo se cala")
	print("SONS DA CIDADE: ", "PASSOU" if falhou == 0 else "FALHOU (%d)" % falhou); await Jogo.sai(1 if falhou else 0)
func _lugar(tx: String) -> Vector2: var cid := Cidade.eu(); var r := cid.acha(tx, 1); return cid.meio(r[0].t) if r.size() else Vector2.INF
