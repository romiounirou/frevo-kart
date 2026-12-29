extends Node
## Abertura. Fotos: godot res://testes/abertura.tscn -- --abre_teste --em=3,13,15 --saida=pasta     sem tela: percorre a cena inteira e confere que nada quebra
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	var a: Node3D = load("res://cenas/abertura.tscn").instantiate(); Jogo.args["abre_teste"] = "1"; get_tree().root.add_child(a); await a.montou; var P: Dictionary = a.P
	if Jogo.args.has("em"):
		for q: String in String(Jogo.args.em).split(","):
			var T := q.to_float(); var ini := 0.0
			for k in P: if P[k] <= T and k != "fim": ini = P[k]
			ini = maxf(ini, T - 4.0); a.t = ini - .001; var x := ini; while x < T: a.mostra(x, 1.0 / 30.0); x += 1.0 / 30.0
			print("  pronto ", T); a.mostra(T, 1.0 / 30.0); a._tela.queue_redraw(); for i in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/abre_%05.1f.jpg" % [Jogo.args.get("saida", "."), T], .9); print("foto ", q, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_tree().quit(); return
	var ruim := 0; var x := 0.0; var visto := {}; var baixo := []; var plano := ""
	while x < P.fim:
		a.mostra(x, 1.0 / 30.0); if a.plano() != plano: plano = a.plano(); await get_tree().process_frame
		for id in a.karts: if a.karts[id].on: visto[id] = 1
		for id in a.pes: if a.pes[id].on: visto[id] = 1
		if not a.cam.global_transform.is_finite(): ruim += 1
		x += 1.0 / 30.0
	print("todo mundo aparece: ", visto.size(), " de ", Jogo.PILOTOS.size() + 1); print("câmera ruim: ", ruim); var bom: bool = visto.size() == Jogo.PILOTOS.size() + 1 and ruim == 0; print("ABERTURA: ", "PASSOU" if bom else "FALHOU"); a.queue_free(); await get_tree().process_frame; get_tree().quit(0 if bom else 1)
