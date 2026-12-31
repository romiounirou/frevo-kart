extends Node
## Teste do aparelho (Opções, Vídeo): corre o teste de verdade, encurtado, e confere a escolha com medidas inventadas. Sem tela confere a conta; com tela, fotografa.
## godot --headless res://testes/aparelho.tscn        ou        xvfb-run godot --rendering-driver vulkan --resolution 1280x720 res://testes/aparelho.tscn -- --saida=pasta [--so=tela]
var ruim := []; var A: Dictionary
func _ok(b: bool, t: String) -> void: print("  %s %s" % ["ok   " if b else "FALHA", t]); if not b: ruim.append(t)
func _q(n: int) -> void: for i in n: await get_tree().process_frame
func _m(q: int, fps: float, pior: float, placa := 0.0) -> Dictionary: return {"q": q, "fps": fps, "pior": pior, "placa": placa, "jogo": 4.2 + q, "passo": 2.1, "passos": 1.0, "desenho": 2.6 + q, "ch": 350.0 + 80 * q, "tri": .5 + q * .3, "mem": 210.0 + 60 * q, "linhas": [540, 660, 864, 1080][q]}
func _foto(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [A.get("saida", OS.get_user_data_dir()), n])
func _ready() -> void:
	A = Jogo.args.duplicate(); process_mode = PROCESS_MODE_ALWAYS; await _q(3); get_tree().current_scene = null; var E := TesteAparelho.escolhe
	_ok(E.call([_m(0, 60, 52), _m(1, 59.5, 50), _m(2, 41, 25)], 60.0) == [1, 1], "fica com a maior que segura 60")
	_ok(E.call([_m(0, 118, 80), _m(1, 110, 70), _m(2, 84, 50), _m(3, 61, 40)], 120.0) == [3, 1], "tela de 120 Hz: a meta continua 60")
	_ok(E.call([_m(0, 60, 52, 7.0), _m(1, 60, 50, 15.5)], 60.0) == [0, 1], "sem folga na placa, desce um nível")
	_ok(E.call([_m(0, 47, 30)], 60.0) == [0, 1], "perto de 60: Baixa, com a nitidez se ajustando"); _ok(E.call([_m(0, 36, 22)], 60.0) == [0, 0], "longe de 60: 30 quadros firmes"); _ok(E.call([_m(0, 60, 55), _m(1, 60, 20)], 60.0) == [0, 1], "tropeço grande não passa")
	Jogo.modo = "tempo"; Jogo.pista = "olinda"; Jogo.cfg.qualidade = 2; Jogo.cfg.fluidez = true; Jogo.cfg.quadros = 1; Jogo.args = {}; for k in ["movel", "toque"]: if A.has(k): Jogo.args[k] = "1"
	if A.get("so", "") != "tela":
		get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _q(20); var m := get_tree().current_scene; m.opcoes(); await _q(10); var o: TelaOpcoes = null
		for x in get_tree().root.find_children("*", "Control", true, false): if x is TelaOpcoes: o = x
		var i := -1; for k in o.L.size(): if o.L[k][2] == "testa": i = k
		_ok(i >= 0, "a opção aparece na página de vídeo"); o.sel = i; o._clica(i, 0.0); await _q(3); var t: TesteAparelho = null; for x in Jogo.get_children(): if x is TesteAparelho: t = x
		_ok(t != null and Jogo.medindo and Jogo.teto(60.0) == 0, "o teste começa e tira o limite de quadros"); t.assenta = .4; t.mede = 1.0; var g: int = FileAccess.get_modified_time(Jogo.GUARDADO); var fotos := 0; var t0 := Time.get_ticks_msec(); var g2 := g; var corria := false
		while Jogo.medindo and Time.get_ticks_msec() - t0 < 150000:
			await get_tree().process_frame; if Jogo.medindo: g2 = maxi(g2, FileAccess.get_modified_time(Jogo.GUARDADO))
			corria = corria or t._corre
			if t._corre and fotos == 0 and t._t > .6: fotos = 1; await _foto("teste")
		_ok(corria and Jogo.medida.get("linhas", []).size() > 0, "mediu na rua: %s" % [Jogo.medida.get("linhas", [])]); _ok(g2 == g, "não grava nada no meio do teste")
		_ok(Jogo.modo == "tempo" and Jogo.pista == "olinda" and Jogo.cfg.fluidez and not Jogo.args.has("auto"), "no fim devolve o modo, a pista e os ajustes"); _ok(int(Jogo.cfg.qualidade) == Jogo.medida.escolha[0], "ficou com a escolhida")
		while Jogo._tela != null and is_instance_valid(Jogo._tela): await get_tree().process_frame
		await _q(30); var r: TelaAparelho = null; for x in get_tree().root.find_children("*", "Control", true, false): if x is TelaAparelho: r = x
		_ok(r != null, "o resultado abre no menu"); await _foto("resultado_real"); print(TesteAparelho.relatorio(Jogo.medida)); _ok(not Jogo.get_children().any(func(x): return x is TesteAparelho), "o teste saiu da frente")
	for v in [["media", [_m(0, 60, 54, 5.8), _m(1, 59.6, 48, 9.7), _m(2, 43, 27, 21.0)]], ["fraco", [_m(0, 34, 21, 27.0)]]]:
		Jogo.medida = {"linhas": v[1], "hz": 60.0, "abriu": 14.2, "calor": [.41, .52], "escolha": E.call(v[1], 60.0), "novo": true}; get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _q(5); if DisplayServer.get_name() != "headless": await get_tree().create_timer(2.5).timeout
		await _foto("resultado_" + v[0])
	print("APARELHO: ", "PASSOU" if ruim.is_empty() else "FALHOU %s" % [ruim]); Jogo.sai(0 if ruim.is_empty() else 1)
