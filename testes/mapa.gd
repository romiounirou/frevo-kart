extends Control
## A tela do mapa (Corra na sua rua): abre a cidade, procura pelo nome, toca na rua, troca o traçado e confirma.
##   godot --headless res://testes/mapa.tscn
## Com desenhista de verdade e -- --saida=pasta, fotografa cada passo. --busca="rua do amparo" muda o nome procurado.
## -- --menu faz o caminho inteiro, só por teclado: menu, piloto, garagem, mapa, corrida, resultado e de volta ao mapa por "Outra rua".
var a := {}; var T: TelaRua; var falhas := []; var n := 0; var _q := 0; var _pior := 0.0; var _soma := 0.0
func _ready() -> void:
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else ""
	(menu if a.has("menu") else roda).call_deferred()
func confere(ok: bool, tx: String) -> void:
	print(("  ok    " if ok else "  FALHA ") + tx)
	if not ok: falhas.append(tx)
func quadros(k: int) -> void: for i in k: await get_tree().process_frame
func espera(f: Callable, s := 20.0) -> float:
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
	return (Time.get_ticks_msec() - t) / 1000.0
func foto(nm: String) -> void:
	if not a.has("saida"): return
	await quadros(3); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [a.saida, n, nm], .92); n += 1; print("  foto ", nm)
func tecla(k: Key) -> void:
	for b in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = b; Input.parse_input_event(e); await quadros(2)
func clique(p: Vector2) -> void:
	for b in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = b; e.position = p; e.global_position = p; get_viewport().push_input(e, true); await quadros(2)
func roda() -> void:
	Jogo.cfg["ruas"] = []; Jogo.receita = {}; var t0 := Time.get_ticks_msec(); T = TelaRua.new(); add_child(T); var m := T.mapa; var foi := [0]; T.correr.connect(func(): foi[0] += 1)
	var s: float = await espera(func(): return m.pronto()); confere(m.pronto(), "a cidade aparece em %.2f s" % s); await espera(func(): return m._bairros.size() > 0 and m._chao.size() == 4, 5.0); confere(m._bairros.size() > 60, "%d bairros com nome" % m._bairros.size()); await quadros(30); await foto("cidade")
	# procura
	T.busca.grab_focus(); T.busca.text = a.get("busca", "rua do futuro"); T.busca.text_changed.emit(T.busca.text); s = await espera(func(): return T.lista.size() > 0, 5.0); confere(T.lista.size() > 0, "a busca responde em %.2f s: %s" % [s, T.lista[0].rua + ", " + T.lista[0].bairro if T.lista.size() else "nada"]); await foto("busca")
	if T.lista.is_empty(): _fim(); return
	var alvo: String = T.lista[0].rua; T._abre(0); s = await espera(func(): return not T._pensa, 20.0); confere(T.voltas.size() > 0 and T.esc.rua == alvo, "%s: %d traçados em %.2f s" % [alvo, T.voltas.size(), s]); await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(40); await foto("volta")
	var fora := 0; for p: Vector2 in m.volta: var q := m.na_tela(p) / T.size; if q.x < .02 or q.x > .98 or q.y < .10 or q.y > .70: fora += 1
	confere(fora == 0, "a volta inteira cabe entre a busca e o painel (%d pontos fora)" % fora)
	# outro traçado, modo, hora e moto
	if T.voltas.size() > 1: var antes: Array = T.voltas[T.qual].arcos; await clique(T._r_sel(TelaRua.TRACADO).get_center() + Vector2(100, 0)); confere(T.qual == 1 and T.voltas[1].arcos != antes, "a seta mostra outro traçado"); await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(20); await foto("outro")
	for k in [[TelaRua.MODO, func(): return Jogo.modo, "o modo"], [TelaRua.HORA, func(): return Jogo.hora, "a hora"], [TelaRua.MOTO, func(): return Jogo.classe, "a moto"]]: var v0 = k[1].call(); await clique(T._r_sel(k[0]).get_center() + Vector2(100, 0)); confere(k[1].call() != v0, "a seta muda " + k[2]); await clique(T._r_sel(k[0]).get_center() - Vector2(100, 0)); confere(k[1].call() == v0, "e volta")
	# de perto: as casas
	m.voa(Rect2(m.c.meio(T.esc.t) - Vector2(110, 110), Vector2(220, 220))); await espera(func(): return m._alvo.is_empty(), 6.0); await espera(func(): return m._casas.size() > 0 and m._fila.is_empty(), 8.0); await quadros(20); confere(m._casas.size() > 0 and m.escala > .9, "de perto aparecem as casas (%.2f pontos por metro, %d quadras)" % [m.escala, m._casas.size()]); await foto("casas")
	# toque em outra rua
	m._alvo = []; m.escala = .05; m.centro = Vector2(-1000, -500); await clique(Vector2(500, 300)); await quadros(3); await espera(func(): return m._alvo.is_empty(), 6.0); confere(m.escala > .15, "de longe, o primeiro toque leva até o bairro (%.2f pontos por metro)" % m.escala)
	# na mata, longe de qualquer rua, a escolha não muda e um aviso diz por quê
	var vazio := Vector2.INF; var antes_rua: String = T.esc.get("rua", ""); await espera(func(): return m._alvo.is_empty(), 6.0)
	for i in 400: var q := Vector2(-7600 + i % 20 * 400, -8000 + i / 20 * 800); if vazio == Vector2.INF and m.c.perto(q, 410.0).is_empty(): vazio = q
	m._alvo = []; m.escala = .21; m.centro = vazio; await quadros(12); await clique(m.meio()); await quadros(3); confere(vazio != Vector2.INF and T.aviso == TelaRua.SEM_RUA and T.esc.get("rua", "") == antes_rua, "tocar onde não há rua avisa e guarda a escolha (%s)" % T.aviso); await foto("sem_rua")
	await espera(func(): return T.aviso == "", 6.0); confere(T.aviso == "", "e o aviso some sozinho")
	# num bairro com ruas, todo toque escolhe uma
	var ruas := 0; var nomes := {}; m.voa(Rect2(m.c.meio(T.esc.t) - Vector2(450, 450), Vector2(900, 900))); await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(20)
	for i in 6:
		var p := Vector2(randf_range(200, size.x - 200), randf_range(170, 440)); T.esc = {}; await clique(p); await espera(func(): return not T._pensa and m._alvo.is_empty(), 20.0)
		if T.esc.size(): ruas += 1; nomes[T.esc.rua] = 1
	confere(ruas == 6 and nomes.size() > 1, "tocar no mapa escolhe a rua (%s)" % ", ".join(nomes.keys()))
	# teclado: anda, aproxima, escolhe, desce até Correr e volta
	T._escolhe(m.c.acha("rua do amparo", 1)[0].t); T._com_dedo = false; await espera(func(): return not T._pensa, 20.0); await quadros(4); confere(T.linha == TelaRua.CORRER, "no teclado o foco cai em Correr"); await tecla(KEY_UP); confere(T.linha == TelaRua.MOTO, "seta para cima vai à moto"); await tecla(KEY_ESCAPE); confere(T.linha == TelaRua.MAPA, "Esc volta ao mapa"); await tecla(KEY_ENTER); await espera(func(): return not T._pensa, 20.0); confere(T.esc.size() > 0, "Enter escolhe a rua da mira: %s" % T.esc.get("rua", "nenhuma"))
	# passeio pela cidade inteira: custo de cada quadro na linha principal
	T._escolhe(m.c.acha("rua do amparo", 1)[0].t); await espera(func(): return not T._pensa, 20.0); var q0 := 0
	for z: float in [.05, .16, .4, .9]:
		m._alvo = []; m.escala = z; m.centro = Vector2(-4000, -3000); var l := []
		for i in 90: var u := Time.get_ticks_usec(); m.anda(Vector2(-9, -2)); m._process(.016); l.append((Time.get_ticks_usec() - u) / 1000.0); await get_tree().process_frame
		l.sort(); print("    a %.2f pontos por metro: metade dos quadros abaixo de %.2f ms, 95%% abaixo de %.2f, pior %.2f" % [z, l[45], l[85], l[89]]); q0 += 1
		if a.has("saida"): await espera(func(): return m._fila.is_empty(), 8.0); await quadros(12); await foto("passeio_%d" % q0)
	# pontos famosos: pelo nome e pela estrela
	T.busca.grab_focus(); T.busca.text = "catedral da sé"; T.busca.text_changed.emit(T.busca.text); await espera(func(): return T.lista.size() > 0 and T.lista[0].get("lugar", "") == "se", 5.0); confere(T.lista.size() > 0 and T.lista[0].get("lugar", "") == "se", "a busca acha o ponto famoso: " + str(T.lista.slice(0, 2)))
	if T.lista.size(): T._abre(0); await espera(func(): return not T._pensa, 20.0); confere(T.voltas.size() > 0 and T.voltas[T.qual].famosos.has("Catedral da Sé"), "e a volta diz por onde passa: " + (TelaRua._no_caminho(T.voltas[T.qual].famosos) if T.voltas.size() else ""))
	await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(20); confere(m._estrelas.size() > 3, "%d estrelas no mapa" % m._estrelas.size()); await foto("estrelas")
	var meio := Rect2(m.livre.position * m.size, m.livre.size * m.size).grow(-60); var vis: Array = m._estrelas.filter(func(e): return meio.has_point(m.na_tela(e[1])) and not T._sobre(m.na_tela(e[1])))
	if vis.size(): var e: Array = vis[-1]; await clique(m.na_tela(e[1])); confere(T.esc.t == m.c.rua_de(e[0]), "tocar na estrela (%s) escolhe %s" % [m.c.marcos[e[0]].nome, T.esc.rua]); await espera(func(): return not T._pensa, 20.0)
	m.voa(Rect2(3600, -1400, 2600, 4600)); await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(25); await foto("estrelas_longe")
	# sorteio e confirmação
	T._sorteia(); await espera(func(): return not T._pensa, 20.0); confere(T.esc.size() > 0, "o sorteio traz uma rua: %s, %s" % [T.esc.rua, T.esc.bairro]); await espera(func(): return m._alvo.is_empty(), 6.0); await quadros(30); await foto("sorteio")
	if T.voltas.is_empty(): T._escolhe(m.c.acha("rua do futuro", 1)[0].t); await espera(func(): return not T._pensa, 20.0)
	await clique(T._r_correr().get_center()); await espera(func(): return foi[0] > 0, 4.0); confere(foi[0] == 1 and Jogo.pista == "rua" and Jogo.receita.arcos.size() > 2, "Correr entrega a receita: %s, %d trechos, %d voltas" % [Jogo.receita.get("titulo", ""), Jogo.receita.get("arcos", []).size(), Jogo.receita.get("voltas", 0)]); confere(Jogo.cfg.ruas.size() == 1, "a rua fica guardada entre as últimas")
	_fim()
func _cena() -> Node: return get_tree().current_scene
func _acha(n: String) -> Control:
	if _cena() == null: return null
	for c in _cena().find_children("*", "Control", true, false): if c.get_script() and c.get_script().get_global_name() == n and not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion(): return c
	return null
func _digita(x: String) -> void:
	for l in x: var e := InputEventKey.new(); e.unicode = l.unicode_at(0); e.keycode = l.to_upper().unicode_at(0) as Key; e.physical_keycode = e.keycode; e.pressed = true; Input.parse_input_event(e); await quadros(2); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await quadros(1)
func menu() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null; get_tree().change_scene_to_file("res://cenas/menu.tscn"); await quadros(20); var guarda := Jogo.cfg.duplicate(true); Jogo.cfg["ruas"] = []; Jogo.cfg.kart = {}; Jogo.dois = false; Jogo.modo = "rapida"; Jogo.pista = "derby"; Jogo.carreira = Vector2i(-1, -1)
	await tecla(KEY_ENTER); await quadros(10); confere(_cena()._titulo_atual == "Escolha o modo", "o menu abre os modos"); var botoes := 0
	for b in _cena().find_children("*", "Button", true, false): if b.is_visible_in_tree() and b.get("txt") != null: botoes += 1; confere(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(b.get_global_rect()), "cabe na tela: %s" % b.txt) if not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(b.get_global_rect()) else null
	for i in 12:
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and f.text == Jogo.MODOS["rua"][0]: break
		await tecla(KEY_DOWN)
	await quadros(30); await foto("modos"); await tecla(KEY_ENTER); await quadros(20); confere(_acha("TelaPilotos") != null and Jogo.na_rua and Jogo.modo == "rapida", "Corra na sua rua leva à escolha do piloto"); await tecla(KEY_ENTER); await quadros(20); confere(_acha("TelaGaragem") != null, "depois a garagem"); await tecla(KEY_ENTER); await quadros(10)
	T = _acha("TelaRua"); confere(T != null, "e então o mapa da cidade"); if T == null: _fim(); return
	await espera(func(): return T.mapa.pronto()); await _digita("rua da hora"); confere(T.busca.text == "rua da hora", "digitar em qualquer lugar já escreve na busca: " + T.busca.text); await espera(func(): return T.lista.size() > 0 and T.lista[0].rua == "Rua da Hora", 5.0); await quadros(10); await tecla(KEY_ENTER); await espera(func(): return T.voltas.size() > 0, 20.0); confere(T.esc.get("rua", "") == "Rua da Hora", "Enter escolhe a primeira da lista"); T._com_dedo = false; T.linha = TelaRua.CORRER; await quadros(20); var t0 := Time.get_ticks_msec(); await tecla(KEY_ENTER)
	await espera(func(): return is_instance_valid(Jogo._tela), 5.0); var viu := {}; var ft := 0
	while _cena() == null or not "karts" in _cena():
		if is_instance_valid(Jogo._tela): for q in Jogo._tela.get_children(): if q.get("etapa"): viu[q.etapa] = 1
		ft += 1; if ft == 14: await foto("carga")
		if Time.get_ticks_msec() - t0 > 90000: break
		await get_tree().process_frame
	confere(_cena() != null and "karts" in _cena() and _cena().pista.id == "rua" and _cena().karts.size() == 8, "a corrida abre na rua escolhida em %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); print("    a tela de carga contou: ", ", ".join(viu.keys())); await espera(func(): return not is_instance_valid(Jogo._tela), 20.0); await quadros(20)
	var c := _cena(); confere(c.pista.J.nome == "Rua da Hora" and c.pista.J.voltas == Jogo.receita.voltas, "com o nome e as voltas certas: %s, %d" % [c.pista.J.nome, c.pista.J.voltas]); c._tc = .05; await espera(func(): return c.t > 2.0, 20.0); confere(c.t > 2.0, "a largada acontece"); await foto("corrida")
	# correr de novo usa a rua que já está de pé
	var ob := Jogo.obra; var era := c.get_instance_id(); c = null; Jogo.ir_corrida(); await espera(func(): return _cena() != null and _cena().get_instance_id() != era and "karts" in _cena(), 60.0); await espera(func(): return not is_instance_valid(Jogo._tela), 20.0); c = _cena(); confere(Jogo.obra == ob and c.karts.size() == 8, "recomeçar aproveita a rua montada"); await quadros(20)
	c.hud.resultado(c.tabela()); await quadros(40); var bt: Button = null
	for b in get_tree().root.find_children("*", "Button", true, false): if b.text == "Outra rua" and b.is_visible_in_tree(): bt = b
	confere(bt != null, "o resultado oferece Outra rua"); await foto("resultado"); if bt: bt.pressed.emit()
	await espera(func(): return _cena() != null and _acha("TelaRua") != null, 60.0); await espera(func(): return not is_instance_valid(Jogo._tela), 20.0); T = _acha("TelaRua"); confere(T != null, "Outra rua volta ao mapa"); if T: await espera(func(): return T.voltas.size() > 0, 20.0); confere(T.esc.get("rua", "") == "Rua da Hora", "aberto onde a corrida aconteceu"); await quadros(60); await foto("de_volta")
	Jogo.cfg = guarda; Jogo.salva(); _fim()
func _fim() -> void:
	print("MAPA: PASSOU" if falhas.is_empty() else "MAPA: FALHOU em " + "; ".join(falhas)); await get_tree().create_timer(.2).timeout; Jogo.sai(0 if falhas.is_empty() else 1)
