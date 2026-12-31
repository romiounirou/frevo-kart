extends Node
## As telas do jogo em rede: percorre tudo por teclado e por toque, com gente de mentira na sala, e confere onde chegou. Com --fotos=pasta, guarda uma imagem de cada passo.
var ruim := []; var pasta := ""; var _guarda := {}
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; pasta = Jogo.args.get("fotos", ""); await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null; _guarda = Jogo.cfg.duplicate(true); Jogo.cfg.apelido = ""; Jogo.cfg.sala_ip = ""; Jogo.cfg.servico = ""; Jogo.cfg.servico_visto = ""; Jogo.cfg.sala_acesso = "codigo"; Jogo.args.endereco_em = "http://127.0.0.1:9/nada"; if FileAccess.file_exists(Rede.GUARDADA): DirAccess.remove_absolute(Rede.GUARDADA)
	Jogo.cfg.carreira = {}; Jogo.cfg.kart = {}; Jogo.cfg.viu_abertura = true; if pasta != "": Jogo.cfg.qualidade = 0      # nas fotos, sem trazer os dezoito karts para a vitrine
	Jogo.piloto = "passista"; Jogo.pista = "recife_antigo"; Jogo.hora = ""; Jogo.classe = 1; Jogo.modo = "rapida"
	_enderecos(); _codigos(); _guardado(); _mensagens(); get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _q(20); await foto("titulo")
	# o botão do título
	var b: Button = null; for x in _m().find_children("*", "Button", true, false): if x.text == "Jogar em rede": b = x
	certo(b != null and _cabe(b.get_global_rect()), "o título tem o botão Jogar em rede, inteiro na tela"); if b: await _c(b.get_global_rect().get_center())
	await _q(20); var r := _tela("TelaRede") as TelaRede; certo(r != null, "abriu Jogar em rede"); if r == null: _fim(); return
	for z in r.zonas(): certo(_cabe(z[1]), "%s cabe na tela" % z[0])
	await foto("rede_procurando")
	# salas de mentira
	for i in 6: Rede.salas["s%d" % i] = {"id": "s%d" % i, "nome": ["Biu", "Cida do Pina", "", "Duda", "Elza", "Fred"][i], "ip": "192.168.0.%d" % (20 + i), "porta": 24810, "gente": [2, 8, 1, 3, 5, 1][i], "modo": ["rapida", "batalha", "copa", "moedas", "eliminacao", "rapida"][i], "pista": ["olinda", "derby", "pontes", "jaqueira", "ilha", "santo_amaro"][i], "fase": "corrida" if i == 3 else "sala", "v": Rede.versao() if i != 2 else "0.9", "p": Rede.PROTOCOLO, "era": 0, "quem": "", "codigo": "KW7RX" if i > 3 else "", "visto": Time.get_ticks_msec() + 900000}
	Rede.achou.emit(); await _q(6); await foto("rede_salas"); await _t(KEY_RIGHT); certo(r.foco.begins_with("sala"), "a seta entra na lista de salas (%s)" % r.foco); for i in 6: await _t(KEY_DOWN)
	certo(r.foco == "digita" or r._rol == 2, "a lista desce até o fim (%s, %d)" % [r.foco, r._rol]); for i in 9: await _t(KEY_UP)
	certo(r._rol == 0, "a lista volta ao começo"); await _c(r._r_sala(1).get_center()); certo(r.aviso.size() > 0, "sala cheia avisa"); await foto("rede_cheia"); await _t(KEY_ESCAPE); certo(r.aviso.is_empty() and _tela("TelaRede") != null, "o voltar só fecha o aviso")
	await _c(r._r_sala(2).get_center()); certo(r.aviso.size() > 0, "outra versão avisa"); await _t(KEY_ENTER)
	# apelido por toque
	await _c(r._r_nome().get_center()); await _q(4); var t := r._tec; certo(t != null, "abriu o teclado"); for l in ["z", "é"]: await _c(_tecla(t, l))
	await _c(_tecla(t, "Espaço")); for l in ["d", "o"]: await _c(_tecla(t, l))
	await foto("teclado_nome"); certo(t.texto == "Zé Do", "o toque escreve com maiúscula no começo (%s)" % t.texto); await _c(_tecla(t, "Apagar")); await _letra("o"); await _letra("o"); await _t(KEY_BACKSPACE); await _t(KEY_ENTER); await _q(4); certo(Jogo.cfg.apelido == "Zé Do" and r._tec == null, "o apelido ficou guardado (%s)" % Jogo.cfg.apelido)
	# endereço: incompleto não passa; por controle também dá
	await _c(r._r_digita().get_center()); await _q(4); t = r._tec; t.texto = "192.168."; await _t(KEY_ENTER); await _q(3); certo(r._tec != null and t._te > 0.0, "endereço incompleto não passa"); await foto("teclado_endereco")
	for l in ["0", ".", "9"]: await _c(_tecla(t, l))
	certo(t.texto == "192.168.0.9", "os números entram por toque (%s)" % t.texto); await _j(JOY_BUTTON_DPAD_DOWN); await _j(JOY_BUTTON_B); certo(t.texto == "192.168.0.", "no controle, B apaga (%s)" % t.texto); await _t(KEY_ESCAPE); await _q(4); certo(r._tec == null and _tela("TelaRede") != null, "sair do teclado volta para a tela")
	r.entra("127.0.0.1", 9); await _q(6); certo(r._indo, "batendo na porta"); await foto("rede_batendo"); await _t(KEY_ESCAPE); await _q(4); certo(not r._indo and not Rede.ativa(), "dá para desistir"); Rede.salas.clear()
	# código: sem serviço, explica; com serviço, abre o teclado de letras
	await _c(r._r_codigo().get_center()); certo(r.aviso.size() > 0 and r._tec == null, "sem serviço de salas, o código explica o que falta"); await foto("codigo_sem_servico"); await _t(KEY_RIGHT); await _t(KEY_ENTER); await _q(10); var ti := _tela("TelaInternet") as TelaInternet; certo(ti != null, "e leva a Conferir a internet"); if ti == null: _fim(); return
	for z in ti.zonas(): certo(_cabe(z[1]), "em Conferir a internet, %s cabe na tela" % z[0])
	await foto("internet_testando"); var ate := Time.get_ticks_msec() + 9000
	while ti._nota.is_empty() and Time.get_ticks_msec() < ate: await get_tree().process_frame
	certo(ti._nota.size() == 3 and ti._s.servico == "nada", "sem serviço e sem internet, o teste termina e diz isso (%s)" % str(ti._nota)); await _q(40); await foto("internet_sem_servico")
	for x in [["ok", "abre", "ok", 3, "otima"], ["ok", "muda", "ok", 2, "boa"], ["ok", "muda", "nada", 1, "depende"], ["ok", "barra", "nada", 1, "carona"], ["falhou", "abre", "nada", 0, "falhou"]]: ti._s.servico = x[0]; ti._s.ms = 184; ti._s.direta = x[1]; ti._s.desvio = x[2]; ti._nota = ti._s.resumo(); certo(ti._nota[0] == x[3], "nota %d para %s" % [x[3], x.slice(0, 3)]); if x[4] in ["otima", "depende"]: await _q(6); await foto("internet_" + x[4])
	await _c(ti._r_b(1).get_center()); await _q(4); t = ti._tec; certo(t != null and t.url, "dá para escrever outro serviço"); if t: for l in ["c", "a", "s", "a", ".com"]: await _c(_tecla(t, l))
	if t: certo(t.texto == "casa.com", "o endereço entra por toque, em minúsculas (%s)" % t.texto); await foto("teclado_servico"); await _t(KEY_ENTER); await _q(4); certo(Jogo.cfg.servico == "https://casa.com" and Rede.servico() == "https://casa.com", "o serviço escolhido ficou guardado (%s)" % Jogo.cfg.servico)
	Jogo.cfg.servico = "http://127.0.0.1:9"; await _t(KEY_ESCAPE); await _q(10); r = _tela("TelaRede") as TelaRede; certo(r != null, "voltar leva a Jogar em rede"); if r == null: _fim(); return
	await _c(r._r_codigo().get_center()); await _q(4); t = r._tec; certo(t != null and t.codigo, "com serviço, abre o teclado do código"); if t == null: _fim(); return
	for l in ["K", "7"]: await _c(_tecla(t, l))
	await _letra("a"); certo(t.texto == "K7" and t._te > 0.0, "vogal não entra no código"); await foto("teclado_codigo"); await _t(KEY_ENTER); await _q(3); certo(r._tec != null, "código incompleto não passa"); for l in ["r", "w", "x", "z"]: await _letra(l)
	certo(t.texto == "K7RWX", "cinco letras, nem uma a mais (%s)" % t.texto); certo(t._q[t._sel][2] == "ok", "completo, falta só confirmar"); await _t(KEY_ENTER); await _q(6); certo(r._indo and Rede.sala.get("codigo", "") == "K7RWX", "procurando a sala do código"); await foto("rede_codigo"); await _t(KEY_ESCAPE); await _q(4); certo(not Rede.ativa(), "dá para desistir do código também")
	# de volta à sala de onde caiu
	var fg := FileAccess.open(Rede.GUARDADA, FileAccess.WRITE); fg.store_string(JSON.stringify({"id": "abc", "segredo": "0".repeat(32), "codigo": "", "alvo": "", "nome": "Ana", "quando": int(Time.get_unix_time_from_system())})); fg.close(); r.volta(); await _q(8); _m().rede(); await _q(12); r = _tela("TelaRede") as TelaRede
	certo(r != null and r.foco == "sala0" and r._vejo()[0].has("volta"), "a sala de onde o jogo caiu vem primeiro"); await foto("rede_volta"); await _t(KEY_ENTER); await _q(6); certo(r._indo and Rede.resgate != null and Rede.resgate.volta, "e dá para voltar a ela"); await _t(KEY_ESCAPE); await _q(4); certo(not Rede.ativa() and Rede.resgate == null and r._vejo().is_empty(), "ou deixar para lá"); Jogo.cfg.servico = ""
	# abre a sala
	Rede.procura(false); Jogo.cfg.apelido = "Zefa"; certo(Rede.abre(29810, false), "a sala abriu"); await _q(12); var s := _tela("TelaSala") as TelaSala; certo(s != null, "a sala apareceu"); if s == null: _fim(); return
	for z in s.zonas(): certo(_cabe(z[1]), "na sala, %s cabe na tela" % z[0])
	await foto("sala_vazia"); certo(s.foco == "ok", "o foco começa no botão grande"); Rede.ajusta({"maquina": false}); await _t(KEY_ENTER); certo(s.aviso.size() > 0 and Rede.numero == 0, "sozinho e sem máquina não larga"); await _t(KEY_ENTER); Rede.ajusta({"maquina": true})
	# gente de mentira
	var L := [["Biu", "olinda", "mel", true, .018], ["Cida do Pina", "", "passinho", false, .041], ["", "", "ursa", true, .152]]
	for i in 3: Rede.gente[100 + i] = Rede._confere({"nome": L[i][0], "piloto": L[i][2], "pronto": L[i][3], "movel": i > 0, "livres": Jogo.PILOTOS.keys(), "rtt": L[i][4], "via": Rede.VIAS[i]}, {}, true)
	Rede._sem_repetir(102); Rede.set_process(false); Rede.mudou.emit(); await _q(40); await foto("sala_gente"); await _t(KEY_ENTER); certo(s.aviso.size() > 0, "com gente escolhendo, pergunta antes"); await foto("sala_pergunta"); await _t(KEY_ENTER); certo(s.aviso.is_empty() and Rede.numero == 0, "a primeira resposta é esperar")
	# ajustes por seta e por toque
	for i in 9: await _t(KEY_UP); if s.foco == "modo": break
	certo(s.foco == "modo", "a seta chega aos ajustes (%s)" % s.foco); await _t(KEY_RIGHT); certo(Rede.sala.modo == "copa", "esquerda e direita mudam o modo (%s)" % Rede.sala.modo); await _q(8); await foto("sala_copa"); await _t(KEY_LEFT); certo(Rede.sala.modo == "rapida", "e voltam")
	# quem entra: sem serviço explica; com ele, as pontas pedem confirmação
	var la := s._r_linha(5); await _c(Vector2(la.end.x - 24, la.get_center().y)); certo(s.aviso.size() > 0 and Rede.sala.acesso == "codigo", "sem serviço, quem entra não muda e a tela explica"); await _t(KEY_ENTER); Jogo.cfg.servico = "http://127.0.0.1:9"; Rede.sala.codigo = "K7RWX"; Rede.mudou.emit(); await _q(8); for z in s.zonas(): certo(_cabe(z[1]), "com código, %s cabe na tela" % z[0])
	await foto("sala_codigo"); await _c(Vector2(la.end.x - 24, la.get_center().y)); certo(s.aviso.size() > 0 and Rede.sala.acesso == "codigo", "abrir a todos pede confirmação"); await foto("sala_abrir"); await _t(KEY_RIGHT); await _t(KEY_ENTER); await _q(6); certo(Rede.publica() and Rede.nome_de(100) == "Mel Cabrita", "aberta a todos, os nomes digitados somem (%s)" % Rede.nome_de(100)); await foto("sala_todos"); Rede.sala.acesso = "codigo"; Jogo.cfg.sala_acesso = "codigo"
	certo(Rede.convite().contains("K7RWX") and Rede.codigo_no_texto(Rede.convite()) == "K7RWX", "o convite leva o código, e colado de volta ele é achado")
	await _c(s._vaga(1).get_center()); certo(s.aviso.size() > 0 and s.aviso.titulo.contains("Biu"), "tocar numa pessoa pergunta se é para tirar"); await foto("sala_tirar"); await _t(KEY_ENTER); certo(s.aviso.is_empty() and Rede.gente.has(100), "a primeira resposta é deixar")
	Rede.gente[101].longe = true; Rede._longe[101] = Time.get_ticks_msec(); await _q(6); await foto("sala_voltando"); certo(s._faltam().is_empty(), "quem está voltando não segura a largada"); Rede.gente[101].longe = false; Rede._longe.clear(); Rede.sala.codigo = ""; Jogo.cfg.servico = ""
	var ln := s._r_linha(3); await _c(Vector2(ln.end.x - 24, ln.get_center().y)); certo(int(Rede.sala.classe) == 2, "o toque na seta muda a moto (%s)" % Rede.sala.classe); ln = s._r_linha(1); await _c(ln.get_center()); await _q(20); var ps := _tela("TelaPistas"); certo(ps != null, "a pista abre a seleção de pistas")
	if ps: await _t(KEY_RIGHT); await _q(20); await foto("sala_pistas"); await _t(KEY_ENTER); await _q(12); s = _tela("TelaSala") as TelaSala; certo(s != null and Rede.sala.pista == "pontes", "a pista escolhida ficou na sala (%s)" % Rede.sala.pista)
	# piloto ocupado e garagem
	await _c(s._r_piloto().get_center()); await _q(20); var p := _tela("TelaPilotos") as TelaPilotos; certo(p != null and p.ocupado.has("mel") and p.ocupado.mel == "Biu", "a tela de pilotos mostra quem já escolheu"); await foto("sala_pilotos")
	if p: await _t(KEY_RIGHT); await _t(KEY_RIGHT); certo(p._ids[p.sel] != "mel", "piloto ocupado é pulado (%s)" % p._ids[p.sel]); await _t(KEY_ENTER); await _q(12); certo(_tela("TelaSala") != null and Rede.gente[1].piloto == Jogo.piloto and Jogo.piloto != "passista", "o piloto novo ficou na sala (%s)" % Rede.gente[1].piloto)
	s = _tela("TelaSala") as TelaSala; await _c(s._r_kart().get_center()); await _q(16); certo(_tela("TelaGaragem") != null, "abriu a garagem"); await _t(KEY_ENTER); await _q(12); certo(_tela("TelaSala") != null, "a garagem volta para a sala")
	# sair com gente dentro pergunta antes
	Rede.set_process(true); s = _tela("TelaSala") as TelaSala; await _t(KEY_ESCAPE); certo(s.aviso.size() > 0 and Rede.ativa() and s.aviso.txt.contains(Rede.nome_de(Rede.fila()[0])), "quem cuida da sala confirma antes de sair, e sabe com quem ela fica"); await foto("sala_sair"); await _t(KEY_RIGHT); await _t(KEY_ENTER); await _q(12); certo(not Rede.ativa() and _tela("TelaRede") != null, "saiu e voltou para Jogar em rede")
	# como convidado: a mesma tela sem os ajustes, e a queda explicada
	Rede.set_process(false); Rede.papel = "convidado"; Rede._eu = 7; Rede._tom = Tomada.new(); Rede._alvo = "192.168.0.12:24810"; Rede.gente = {1: Rede._confere({"nome": "Ana", "piloto": "boneco", "movel": true}, {}, true), 7: Rede._confere({"nome": "Zé Do", "piloto": "passista", "rtt": .03}, {}, true)}; Rede.sala = Rede._confere_sala({"id": "x", "nome": "Ana", "modo": "batalha", "classe": 1, "pista": "derby", "hora": "noite", "copa": 0, "maquina": true, "fase": "corrida"})
	_m().sala(); await _q(20); s = _tela("TelaSala") as TelaSala; certo(s != null and s.zonas().size() == 4, "o convidado não mexe na corrida"); await foto("sala_convidado"); Rede.sala.codigo = "K7RWX"; await _q(4); certo(s.zonas().size() == 5, "com código, o convidado também pode convidar"); Rede.resgate = Resgate.new(-1); await _q(4); await foto("sala_procurando"); Rede.resgate = null; Rede.set_process(true); Rede.sai(); Rede.ultimo = "A conexão com a sala caiu. Se ela continuar aberta, entre de novo."; Rede.caiu.emit(Rede.ultimo); await _q(12); r = _tela("TelaRede") as TelaRede; certo(r != null and r.aviso.size() > 0 and Rede.ultimo == "", "a queda aparece explicada"); await foto("rede_caiu"); _fim()

func certo(x: bool, o: String) -> void: print(("ok      " if x else "FALHOU  ") + o); if not x: ruim.append(o)
func _fim() -> void: Rede.sai(); Jogo.cfg = _guarda; Jogo.salva(); print("TELAS DA REDE: ", "PASSOU" if ruim.is_empty() else "FALHOU em %d" % ruim.size()); get_tree().quit(0 if ruim.is_empty() else 1)
func _enderecos() -> void:
	for q in [["192.168.0.12", ["192.168.0.12", 24810]], [" 192.168.0.12 : 5000 ", ["192.168.0.12", 5000]], ["192,168,0,12", ["192.168.0.12", 24810]], ["http://10.0.0.5:24820/", ["10.0.0.5", 24820]], ["casa.exemplo.net:31000", ["casa.exemplo.net", 31000]], ["[2804::1]:24810", ["2804::1", 24810]], ["2804:14d::1", ["2804:14d::1", 24810]], ["", []], ["192.168.0", []], ["192.168.0.999", []], ["192.168.0.12:", []], ["192.168.0.12:99999", []], ["192.168.0.12:abc", []], ["1.2.3.4.5", []]]:
		var r := Rede.endereco(q[0]); certo(r == q[1], "endereço \"%s\" → %s" % [q[0], r])
	certo(Rede.limpa_nome("  Maria da Conceição\n") == "Maria da Con", "apelido cortado em 12 letras"); certo(Rede.limpa_nome("\t\n") == "", "apelido só de espaços vira vazio")
func _codigos() -> void:
	for q in [["K7RWX", "K7RWX"], [" k7rwx ", "K7RWX"], ["k7-rwx", "K7RWX"], ["O código da sala é K7RWX. No jogo, abra Jogar em rede.", "K7RWX"], ["https://frevo-kart.exemplo.workers.dev/K7RWX", "K7RWX"], ["https://frevo-kart.exemplo.workers.dev", ""], ["Bora correr no Frevo Kart?", ""], ["K7RW", ""], ["", ""], ["K7RWXZ", ""]]: var r := Rede.codigo_no_texto(q[0]); certo(r == q[1], "código em \"%s\" → \"%s\"" % [q[0], r])
	for q in [["frevo-kart.fulano.workers.dev", "https://frevo-kart.fulano.workers.dev"], ["https://a.b/", "https://a.b"], ["http://192.168.0.5:8787", "http://192.168.0.5:8787"], ["", ""], ["abc", ""], ["ftp://a.b", ""], ["https://a.b/?x=1", ""], ["a b.com", ""], ["https://a.b/<script>", ""]]: var r := Rede.url_servico(q[0]); certo(r == q[1], "serviço \"%s\" → \"%s\"" % [q[0], r])
## o progresso guardado sobrevive a um arquivo pela metade
func _guardado() -> void:
	Jogo.salva(); certo(JSON.parse_string(FileAccess.get_file_as_string(Jogo.GUARDADO)) is Dictionary, "o progresso guardado abre"); var bom := FileAccess.get_file_as_string(Jogo.GUARDADO); var sobra := Jogo.GUARDADO + ".1"
	var f := FileAccess.open(sobra, FileAccess.WRITE); f.store_string(bom); f.close(); f = FileAccess.open(Jogo.GUARDADO, FileAccess.WRITE); f.store_string(bom.left(40)); f.close(); certo(Jogo._le_guardado() is Dictionary, "com o arquivo pela metade, vale a cópia"); DirAccess.remove_absolute(sobra); f = FileAccess.open(Jogo.GUARDADO, FileAccess.WRITE); f.store_string(bom); f.close()
func foto(n: String) -> void:
	if pasta == "": return
	await _q(4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(pasta.path_join(n + ".png"))
func _m() -> Node: return get_tree().current_scene
func _tela(n: String) -> Control:
	for c in _m().find_children("*", "Control", true, false): if c.get_script() and c.get_script().get_global_name() == n and not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion(): return c
	return null
func _cabe(r: Rect2) -> bool: return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).grow(2.0).encloses(r)
func _tecla(t: Teclado, s: String) -> Vector2:
	for k in t._q: if k[1] == s: return (k[0] as Rect2).get_center()
	certo(false, "tecla %s existe" % s); return Vector2.ZERO
func _q(n: int) -> void: for i in n: await get_tree().process_frame
func _t(k: Key) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await _q(2)
func _letra(l: String) -> void: var e := InputEventKey.new(); e.unicode = l.unicode_at(0); e.keycode = KEY_A; e.pressed = true; Input.parse_input_event(e); await _q(2)
func _j(b: JoyButton) -> void:
	for on in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; Input.parse_input_event(e); await _q(2)
func _c(p: Vector2) -> void:
	p = get_viewport().get_final_transform() * p
	for on in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = on; Input.parse_input_event(e); await _q(2)
## Mensagem torta, de outra versão ou de má-fé, não passa da porta.
func _mensagens() -> void:
	var g := [{"dono": 1}, {"dono": 7}]
	for f in [["caixa", 1, 3], ["usou", 1, "caldo"], ["golpe", 1], ["arma", 1, 1000001, 2, 1.0, .5, 40.0, Vector3.ONE, .1, 22.0, 3.5], ["acertou", 1, 0, -1], ["cruzou", 1, 61.5]]: certo(CorridaRede.pode(f, 7, g) and not CorridaRede.pode(f, 8, g), "%s só vale de quem manda no kart" % f[0])
	for f in [["chegou", 1, 1, 60.0], ["fora", 1, 20.0], ["assume", 1, "Biu"], ["tabela", 0, [[0, 60.0, "1:00.00", true], [1, 61.0, "1:01.00", false]]], ["segura", 1], ["volta", 1, 9]]: certo(CorridaRede.vale(f, 2) and not CorridaRede.pode(f, 7, g), "%s é só do dono da sala" % f[0])
	for f in [null, 5, [], ["caixa"], ["caixa", 1], ["caixa", 1, -2], ["caixa", 9, 1], ["caixa", "1", 1], ["nada", 1, 1], ["cruzou", 1, NAN], ["acertou", 1, 2, 0], ["arma", 1, 1, 2, 1.0, .5, 40.0, Vector3(INF, 0, 0), .1, 22.0, 3.5], ["tabela", 0, [[5, 1.0, "", true]]], ["tabela", 0, 3]]: certo(not CorridaRede.vale(f, 2), "recusa %s" % str(f).left(60))
	var s := Rede._confere_sala({"modo": 4, "classe": "x", "pista": "../fora", "hora": [], "copa": 99, "nome": 7}); certo(s.modo == "rapida" and s.classe == 1 and s.pista == "recife_antigo" and s.hora == "" and s.copa == Jogo.COPAS.size() - 1 and s.maquina, "sala torta vira uma sala possível")
	var c := {"n": 1, "modo": "copa", "classe": 1, "pista": "olinda", "hora": "", "grade": [{"id": "mel", "dono": 1, "pessoa": true, "nome": "Biu", "pecas": {}}], "copa": {"qual": 0, "etapa": 1, "pontos": {"mel": 15, "x": 3}, "vit": {}, "ult": {}}}
	var d := c.duplicate(true); certo(Rede._confere_corrida(d) and d.copa.pontos == {"mel": 15} and d.grade[0].pecas == Garagem.limpa({}), "a corrida certa passa, limpa")
	for x in [["pista", "../fora"], ["modo", "livre"], ["classe", 9], ["grade", [{"id": "ninguem"}]], ["copa", 3], ["n", "1"]]: d = c.duplicate(true); d[x[0]] = x[1]; certo(not Rede._confere_corrida(d), "corrida com %s errado não passa" % x[0])
