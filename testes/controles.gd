extends Node
## Pausa, opções no meio da corrida, acelerador automático, controle externo, inclinação e níveis de qualidade.
## --so_calor roda só a parte da temperatura; --sem_calor roda o resto.
## xvfb-run godot --rendering-method mobile --rendering-driver vulkan res://testes/controles.tscn -- --toque [--fotos=pasta]
const Toque := preload("res://scripts/toque.gd")
var ruim := []; var c: Node
func _q(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ok(v: bool, nome: String) -> void: print("  %s %s" % ["ok    " if v else "FALHOU", nome]); if not v: ruim.append(nome)
func _dedo(p: Vector2) -> void:
	for v in [true, false]: var e := InputEventScreenTouch.new(); e.position = get_tree().root.get_final_transform() * p; e.pressed = v; e.index = 0; Input.parse_input_event(e); await _q(4)
func _bot(b: int) -> void:
	for v in [true, false]: var e := InputEventJoypadButton.new(); e.device = 3; e.button_index = b as JoyButton; e.pressed = v; e.pressure = 1.0 if v else 0.0; Input.parse_input_event(e); await _q(4)
func _foto(n: String) -> void:      # fora das fotos nada é desenhado: o teste termina bem mais rápido (depende de --fixed-fps 60)
	if Jogo.args.has("fotos"): RenderingServer.render_loop_enabled = true; for i in 2: await RenderingServer.frame_post_draw
	if Jogo.args.has("fotos"): RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [Jogo.args.fotos, n], .92)
func _opc() -> Control: return c.hud._opc
func _acha(txt: String) -> Button:
	for b in c.hud._pausa.find_children("*", "Button", true, false): if b.text == txt: return b
	return null
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; process_mode = PROCESS_MODE_ALWAYS; await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null
	Jogo.pista = Jogo.args.get("ver", "olinda"); Jogo.piloto = "sahur"; Jogo.args["pista"] = Jogo.pista; Jogo.args["n"] = "3"; Jogo.cfg.qualidade = 0; Jogo.cfg.acelera = true; Jogo.cfg.dirige = 0; Jogo.aplica_tela(); get_tree().change_scene_to_file("res://cenas/corrida.tscn")
	while c == null or c.get("karts") == null or c.karts.size() < 3 or c.hud == null: await _q(1); c = get_tree().current_scene
	while c.t < 1.0: c._physics_process(1.0 / 60.0)
	if Jogo.args.has("so_calor"): Jogo.cfg.qualidade = 1; Jogo.troca_qualidade(); await _calor(); _fim(); return
	# acelerador automático e freio
	var k: Kart = c.eu; k.le_entrada(); _ok(k.e_ac == 1.0, "automático acelera sozinho"); Som.toque["fr"] = 1.0; k.le_entrada(); _ok(k.e_ac < 1.0 and k.e_fr == 1.0, "o freio manda no automático"); Som.toque["fr"] = 0.0
	Jogo.cfg.acelera = false; k.le_entrada(); _ok(k.e_ac == 0.0, "manual espera o pedal"); var tq: Control = c.hud.find_children("*", "Control", true, false).filter(func(x): return x.get_script() == Toque)[0]
	var pedal: Vector2 = tq._bt().filter(func(b): return b[0] == "ac")[0][1]; var e := InputEventScreenTouch.new(); e.position = get_tree().root.get_final_transform() * pedal; e.pressed = true; Input.parse_input_event(e); await _q(4); k.le_entrada(); _ok(k.e_ac == 1.0, "pedal na tela acelera"); await _foto("pedal"); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await _q(4)
	# pausa e opções com o dedo
	await _dedo(tq._bt().filter(func(b): return b[0] == "pa")[0][1]); _ok(get_tree().paused and c.hud._pausa != null, "o dedo pausa"); await _q(20); await _foto("pausa"); var b := _acha("Opções"); _ok(b != null, "a pausa tem Opções"); if b == null: _fim(); return
	await _dedo(b.get_global_rect().get_center()); await _q(40); _ok(_opc() != null, "Opções abre por cima da pausa"); await _foto("opcoes_video")
	var res := []; var som := []; var pub := []
	for i in 4:
		var r: Rect2 = _opc()._campo(0); await _dedo(Vector2(r.position.x + r.size.x * (i + .5) / 4.0, r.get_center().y)); await _q(6); _ok(int(Jogo.cfg.qualidade) == i, "o dedo escolhe " + Jogo.QUALIDADES[i])
		res.append(roundi(get_tree().root.size.y * get_tree().root.scaling_3d_scale)); som.append(c.pista.sol.directional_shadow_max_distance); pub.append(c.pista._pai.get_child_count())
		_opc().visible = false; c.hud.visible = false; await _q(6); await _foto("qualidade_%d" % i); c.hud.visible = true; _opc().visible = true; _opc().grab_focus()
	print("  linhas ", res, " alcance da sombra ", som, " grupos ", pub); _ok((res[0] < res[1] or get_tree().root.size.y <= Jogo.LINHAS[0]) and som[0] < som[1] and som[1] < som[2] and som[2] < som[3], "cada nível é diferente do outro")
	await _dedo(_opc()._r_aba(2).get_center()); await _q(40); var iv: int = 1; var rv: Rect2 = _opc()._campo(iv); await _dedo(Vector2(rv.position.x + rv.size.x * .84, rv.get_center().y)); await _q(30); _ok(int(Jogo.cfg.dirige) == 2, "o dedo escolhe Inclinar"); await _foto("opcoes_controles")
	Jogo.cfg.incl_inv = false; Jogo.cfg.incl = .5; _ok(absf(Toque.volante(0.8)) < .001 and Toque.volante(26.0) < -.95 and Toque.volante(-26.0) > .95 and absf(Toque.volante(10.0)) > .2, "inclinar vira para o lado certo, com ponto morto")
	# controle externo de número alto
	await _bot(JOY_BUTTON_B); await _q(10); _ok(_opc() == null and get_tree().paused, "B do controle volta para a pausa"); _ok(Jogo.controle, "o controle é reconhecido"); await _bot(JOY_BUTTON_START); await _q(10); _ok(not get_tree().paused, "Start continua a corrida"); await _q(4); _ok(not tq.visible, "os botões da tela somem com o controle")
	var g := InputEventJoypadMotion.new(); g.device = 3; g.axis = JOY_AXIS_TRIGGER_RIGHT; g.axis_value = 1.0; Input.parse_input_event(g); var h := InputEventJoypadMotion.new(); h.device = 3; h.axis = JOY_AXIS_LEFT_X; h.axis_value = 1.0; Input.parse_input_event(h); await _q(3); k.le_entrada(); _ok(k.e_ac == 1.0 and k._quer < -.9, "gatilho acelera e analógico vira"); await _foto("controle")
	g = g.duplicate(); g.axis_value = 0.0; Input.parse_input_event(g); h = h.duplicate(); h.axis_value = 0.0; Input.parse_input_event(h); await _dedo(Vector2(400, 300)); _ok(tq.visible, "um toque traz os botões de volta")
	# fluidez: a resolução só cai se ajudar
	Jogo.cfg.fluidez = true; Jogo.cfg.qualidade = 1; Jogo.aplica_tela(); for i in 6: Jogo.ajusta_fluidez(28.0, c)
	_ok(Jogo._fluido == 1.0 and Jogo._alivio > 0, "se baixar a nitidez não ajuda, ela volta e os efeitos saem"); Jogo.aplica_tela(); Jogo.ajusta_fluidez(40.0, c); _ok(Jogo._fluido < 1.0 or DisplayServer.get_name() == "headless", "se falta quadro, a nitidez cai")
	if not Jogo.args.has("sem_calor"): await _calor()
	_fim()
func _fim() -> void:
	print("CONTROLES: ", "PASSOU" if ruim.is_empty() else "FALHOU %s" % [ruim]); get_tree().quit(0 if ruim.is_empty() else 1)
func _calor() -> void:
	# celular frio: ritmo conforme a tela e a temperatura
	Jogo.args["movel"] = "1"; Jogo.aplica_tela(); Jogo.cfg.quadros = 1; Jogo.folga = -1.0; var tt := []; for hz in [60.0, 90.0, 120.0, 144.0]: tt.append(Jogo.teto(hz))
	_ok(tt == [30, 45, 40, 48], "sem termômetro, o Equilibrado usa uma fração exata da tela %s" % [tt]); Jogo.folga = .4; tt = []; for hz in [60.0, 90.0, 120.0, 144.0]: tt.append(Jogo.teto(hz))
	_ok(tt == [60, 60, 60, 60], "com termômetro e frio, corre a 60 %s" % [tt]); for i in 2: Jogo.ajusta_calor(.90)
	_ok(Jogo.frio == 2 and Jogo.teto(120.0) == 40 and Jogo.teto(60.0) == 30, "amornou: volta para a fração da tela"); for i in 12: Jogo.ajusta_calor(.5)
	var e0: float = get_tree().root.scaling_3d_scale; for i in 3: Jogo.ajusta_calor(1.02)
	_ok(Jogo.frio == 3 and Jogo.teto(120.0) == 30 and Jogo.teto(60.0) == 30 and c.pista.sol.directional_shadow_max_distance < 25.0, "aparelho quente: 30 quadros e sombra curta"); _ok(get_tree().root.scaling_3d_scale < e0 or DisplayServer.get_name() == "headless", "aparelho quente: menos linhas")
	c.muda_qualidade(); _ok(c.pista.sol.directional_shadow_max_distance < 25.0, "trocar a qualidade não esquece que está quente")
	for i in 3: Jogo.ajusta_calor(.5)
	_ok(Jogo.frio == 3, "não volta na primeira brisa"); for i in 12: Jogo.ajusta_calor(.5)
	_ok(Jogo.frio == 0 and c.pista.sol.directional_shadow_max_distance > 50.0 and is_equal_approx(get_tree().root.scaling_3d_scale, e0), "esfriou: a imagem volta inteira")
	# sem limite: pede confirmação, e o calor não mexe nos quadros
	var o := TelaOpcoes.new(); add_child(o); await _q(3); Jogo.cfg.quadros = 1; o._poe(1, 3.0); _ok(Jogo.cfg.quadros == 1 and o._alerta == 1, "Livre avisa antes de ligar"); await _dedo(o._r_al(0).get_center()); _ok(Jogo.cfg.quadros == 1 and o._alerta < 0, "dá para desistir")
	o._poe(1, 3.0); await _dedo(o._r_al(1).get_center()); _ok(Jogo.cfg.quadros == 3 and Jogo.livre() and Jogo.teto(120.0) == 0, "confirmado, fica sem limite"); for i in 3: Jogo.ajusta_calor(1.02)
	_ok(Jogo.frio == 3 and Jogo.teto(120.0) == 0 and "quente" in c.hud._av.text, "quente no Livre: avisa e não corta quadros"); for i in 15: Jogo.ajusta_calor(.5)
	o.queue_free(); Jogo.cfg.quadros = 2; Jogo._ritmo(); var solto := Engine.max_fps; get_tree().paused = true; Jogo._ritmo(); _ok(solto == 60 and Engine.max_fps == 30, "na pausa o jogo descansa em 30"); get_tree().paused = false; Jogo.args.erase("movel")
