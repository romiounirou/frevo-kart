extends Node
## Fotografa o que se mexe no cenário: lancha, helicóptero e gente na varanda.
## godot res://testes/foto_ceu.tscn -- --ver=novo_cais --hora=noite --saida=/pasta
func _ready() -> void:
	var a: Dictionary = Jogo.args.duplicate(); Jogo.pista = a.get("ver", "novo_cais"); Jogo.args["pista"] = Jogo.pista; Jogo.args["auto"] = "1"; Jogo.hora = a.get("hora", ""); Jogo.cfg.qualidade = 2
	RenderingServer.render_loop_enabled = false; var c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); await get_tree().process_frame
	c.set_physics_process(false); var s: CeuMar = c.viva.ceu; var p: Pista = c.pista; s.set_process(false); c.hud.visible = false
	for q in c.jogs: q.cam.set_process(false)
	var cam: Camera3D = c.jogs[0].cam; var alvo_v := -1; var o := p.ponto(100.0) + Vector3.UP * 2.0; cam.global_position = o; cam.look_at(o + p.direcao(100.0))
	for i in 900: s.passo(1.0 / 30.0)
	var fotos := []
	for h in s.helis: if h.on: fotos.append(["heli", h.no.position + Vector3(17, -5, 13), h.no.position]); break
	if s.barcos.size():
		var b: Vector3 = s._mb.multimesh.get_instance_transform(0).origin + s._mb.position; print("lancha em ", b); fotos.append(["lancha", b + Vector3(9, 4.5, 11), b + Vector3.UP * .8])
	if s.fundeadas.size(): var b: Vector3 = s._mf.multimesh.get_instance_transform(0).origin + s._mf.position; fotos.append(["marina", b + Vector3(16, 6, 18), b])
	var V: Array = p.J.get("varandas", []); var best := 1e9
	for i in V.size():
		var q := Vector3(V[i][0], V[i][1], V[i][2]); var d := 1e9
		for w: Vector3 in p.pts: d = minf(d, w.distance_to(q))
		if d < best: best = d; alvo_v = i
	if alvo_v >= 0: var q := Vector3(V[alvo_v][0], V[alvo_v][1], V[alvo_v][2]); var f := Vector3(sin(V[alvo_v][3]), 0, cos(V[alvo_v][3])); fotos.append(["varanda", q + f * 11.0 + Vector3(3, 1.2, 0), q + Vector3.UP * 1.0])
	for q in fotos:
		cam.global_position = q[1]; cam.look_at(q[2]); c.humanos[0].global_position = q[1]; c.humanos[0].visible = false
		for i in (40 if q[0] == "varanda" else 1): s.passo(1.0 / 30.0)
		RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/ceu_%s.jpg" % [a.saida, q[0]], .9); RenderingServer.render_loop_enabled = false; print("foto ", q[0])
	get_tree().quit()
