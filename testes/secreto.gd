extends Node
## Modo secreto: sete toques no nome, senha errada, senha certa e tudo o que há dentro.
## A senha não fica no projeto: SENHA_SECRETA=... godot --headless --fixed-fps 60 res://testes/secreto.tscn [-- --fotos=pasta]
var ruins := 0
func ok(n: String, v: bool) -> void: print(("ok     " if v else "FALHOU ") + n); ruins += 0 if v else 1
func q(n := 4) -> void: for i in n: await get_tree().process_frame
## espera em segundos de jogo e de relógio, para valer com e sem --fixed-fps
func espera(x: float) -> void:
	var a := Time.get_ticks_usec(); var g := 0.0
	while g < x or (Time.get_ticks_usec() - a) / 1e6 < x: await get_tree().process_frame; g += get_process_delta_time() if Engine.time_scale > 0.0 else 1.0 / 60.0
func clica(p: Vector2, segura := 0, seg := 0.0) -> void:
	for on in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = on; get_viewport().push_input(e, true)
		if on: await q(1 + segura)
		if on and seg > 0.0: await espera(seg)
	await q(1)
func bt(o, n: String, v = null) -> Vector2:
	for r in o.rects: if r[1] == n and (v == null or str(r[2]) == str(v)): return (r[0] as Rect2).get_center()
	print("sem botão ", n, " ", v); return Vector2(-9, -9)
func foto(n: String) -> void:
	if not Jogo.args.has("fotos"): return
	RenderingServer.render_loop_enabled = true; await q(3 if n == "senha" else 14); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/secreto_%s.jpg" % [Jogo.args.fotos, n], .92); RenderingServer.render_loop_enabled = false      # só desenha os quadros fotografados
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	RenderingServer.render_loop_enabled = false
	var arv := get_tree(); get_parent().remove_child(self); arv.root.add_child(self); Jogo.pista = Jogo.args.get("ver", "recife_antigo"); arv.change_scene_to_file("res://cenas/menu.tscn"); await q(20)
	var m = arv.current_scene; var L := Vector2(300, 150); var tudo0: bool = Jogo.cfg.tudo; var pista0 := Jogo.pista
	for i in 6: await clica(L)
	ok("seis toques não abrem", m.senha == null); await espera(1.0); await clica(L); ok("toque atrasado recomeça", m.senha == null)
	for i in 6: await clica(L)
	ok("sete toques abrem a senha", m.senha != null)
	if m.senha == null: fim(); return
	await q(3); await foto("senha")
	for c in "queijo": await clica(bt(m.senha, "letra", c))
	ok("letras entram", m.senha.texto == "queijo"); await clica(bt(m.senha, "ok")); ok("senha errada não entra", m.senha != null and m.senha.erro > 0.0)
	await clica(bt(m.senha, "sai")); await q(3); ok("voltar fecha a senha", m.senha == null)
	var s := OS.get_environment("SENHA_SECRETA")
	if s == "": print("sem SENHA_SECRETA: a parte de dentro entra direto, sem testar a senha certa"); preload("res://scripts/inspecao.gd").entra()
	else:
		for i in 7: await clica(L)
		for c in s: await clica(bt(m.senha, "letra", c))
		await clica(bt(m.senha, "ok"))
	var I = null
	for i in 4000:
		await q(1); var c := arv.current_scene
		if c != null and c.has_method("casa") and c.tela != null: I = c; break
	ok("senha certa abre o modo secreto", I != null)
	if I == null: fim(); return
	await q(10); await foto("inicio"); var y0: float = I.yaw
	var a := Vector2(640, 300); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = a; e.pressed = true; get_viewport().push_input(e, true); await q(1)
	for i in 6: var mm := InputEventMouseMotion.new(); mm.position = a + Vector2(20 * i, 4 * i); get_viewport().push_input(mm, true); await q(1)
	e = e.duplicate(); e.pressed = false; get_viewport().push_input(e, true); await q(1); ok("arrastar gira a câmera", absf(I.yaw - y0) > .2 and I.dedos.is_empty())
	for i in I.GESTOS.size() - 1: await clica(bt(I, "verbo", 1)); await q(12)
	I.verbo = 6; var s0: float = I.s; await q(30); ok("dirige pela pista", I.s > s0 + 2.0); await foto("dirige")
	await clica(bt(I, "ritmo", 3)); s0 = I.s; await q(10); ok("congelar para o tempo", is_equal_approx(I.s, s0) and Engine.time_scale == 0.0); await clica(bt(I, "quadro")); ok("anda um quadro", I.s > s0 and I.s < s0 + .5); await clica(bt(I, "ritmo", 0)); I.verbo = 0
	await clica(bt(I, "lugar", 1)); ok("vai a um lugar famoso", I.lugar == 1); await clica(bt(I, "gira")); ok("voo livre", not I.gira)
	var p0: Vector3 = I.pos; await clica(bt(I, "sobe"), 0, .5); ok("sobe", I.pos.y > p0.y + 1.0 and I.sobe == 0); await foto("voo")
	for b in ["linhas", "fundo"]: await clica(bt(I, b))
	await q(2); await foto("tracado"); await clica(bt(I, "fundo")); await clica(bt(I, "pecas")); await clica(bt(I, "quem", 1)); ok("troca de piloto", I.quem != Jogo.piloto)
	await clica(bt(I, "limpa")); await q(2); ok("esconde a tela", I.limpa and I.rects.is_empty()); await foto("limpo"); await clica(a); ok("um toque traz de volta", not I.limpa)
	await clica(bt(I, "tudo")); ok("liberar tudo", Jogo.cfg.tudo != tudo0 and (tudo0 or Carreira.piloto_livre("cangaceira")))
	if Jogo.cfg.tudo != tudo0: await clica(bt(I, "tudo"))
	await clica(bt(I, "hora")); await q(2); var n: String = I.hora; await clica(bt(I, "carrega")); var v = I
	for i in 4000:
		await q(1); var c := arv.current_scene
		if c != null and c != v and c.has_method("casa") and c.tela != null: I = c; break
	ok("troca a hora do dia", is_instance_valid(I) and I.pista.hora == n); await q(3); await clica(bt(I, "sai")); 
	for i in 2000:
		await q(1); var c := arv.current_scene
		if c != null and c.has_method("inicio"): m = c; break
	ok("sai para o título", m != null and is_instance_valid(m) and m.has_method("inicio") and Jogo.pista == pista0 and Engine.time_scale == 1.0); fim()
func fim() -> void: print("SECRETO: ", "PASSOU" if ruins == 0 else "FALHOU"); get_tree().quit(1 if ruins else 0)
