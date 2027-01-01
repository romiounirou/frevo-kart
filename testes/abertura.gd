extends Node
## Filme: tools/filme_abertura.sh (desenha a cena quadro a quadro e junta o som)
## Abertura. Fotos: godot res://testes/abertura.tscn -- --abre_teste --em=3,13,15 --saida=pasta     sem tela: percorre a cena inteira e confere que nada quebra
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	var a: Node3D = load("res://cenas/abertura.tscn").instantiate(); Jogo.args["abre_teste"] = "1"; get_tree().root.add_child(a); var vp := get_viewport(); var esc := vp.scaling_3d_scale; if Jogo.args.has("filme"): vp.scaling_3d_scale = .25      # a montagem não precisa de imagem boa
	await a.montou; vp.scaling_3d_scale = esc
	if Jogo.args.has("escala"): vp.scaling_3d_scale = float(Jogo.args.escala); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	print("montada ", Time.get_ticks_msec() / 1000.0, "s escala ", esc); var P: Dictionary = a.P
	if Jogo.args.has("em"):
		for q: String in String(Jogo.args.em).split(","):
			var T := q.to_float(); var ini := 0.0
			for k in P: if P[k] <= T and k != "fim": ini = P[k]
			ini = maxf(ini, T - 4.0); a.t = ini - .001; var x := ini; while x < T: a.mostra(x, 1.0 / 30.0); x += 1.0 / 30.0
			print("  pronto ", T); a.mostra(T, 1.0 / 30.0); a._tela.queue_redraw(); for i in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/abre_%05.1f.jpg" % [Jogo.args.get("saida", "."), T], .9); print("foto ", q, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_tree().quit(); return
	if Jogo.args.has("filme"):      # --filme=30 --de=0 --ate=2490 (quadros), ou --trechos=30-210,380-440, e --saida=pasta, sempre com --fixed-fps igual
		var fps := float(Jogo.args.filme); var d := 1.0 / fps; var t0 := Time.get_ticks_msec(); var ate := 0
		for tr: String in String(Jogo.args.get("trechos", "%s-%s" % [Jogo.args.get("de", "0"), Jogo.args.get("ate", "999999")])).split(","):
			var n := int(tr.get_slice("-", 0)); ate = mini(int(tr.get_slice("-", 1)), int(P.fim * fps)); var ini := 0.0
			for k in P: if P[k] <= n * d + .0001 and k != "fim": ini = maxf(ini, P[k])
			var m := maxi(int(ceil(ini * fps)), n - int(4.0 * fps)); RenderingServer.render_loop_enabled = false; if m > 0: a.t = m * d - .001      # refaz calado o começo do plano; os últimos quadros já valem para a fumaça e o borrão
			while m < ate:
				if m >= n - 12: RenderingServer.render_loop_enabled = true
				a.mostra(m * d, d); a._tela.queue_redraw(); await get_tree().process_frame
				if m >= n: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/q_%05d.jpg" % [Jogo.args.get("saida", "."), m], .96)
				if m % 30 == 0: print("quadro ", m, " ", (Time.get_ticks_msec() - t0) / 1000.0, "s")
				m += 1
		print("FILME ate ", ate); get_tree().quit(); return
	var ruim := 0; var x := 0.0; var visto := {}; var baixo := []; var plano := ""
	var pano := PackedVector3Array(); var folga := [9.0, -9.0]      # a sombrinha do primeiro plano encosta no piso, sem entrar nele nem flutuar
	for i in a._somb.mesh.get_surface_count(): pano.append_array(a._somb.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	while x < P.fim:
		a.mostra(x, 1.0 / 30.0); if a.plano() != plano: plano = a.plano(); await get_tree().process_frame
		for id in a.karts: if a.karts[id].on: visto[id] = 1
		for id in a.pes: if a.pes[id].on: visto[id] = 1
		if not a.cam.global_transform.is_finite(): ruim += 1
		if x < P.chave and int(roundf(x * 30.0)) % 8 == 0:
			var y := 99.0
			for p in a._somb.global_transform * pano: y = minf(y, p.y)
			folga = [minf(folga[0], y - a.PISO), maxf(folga[1], y - a.PISO)]
		x += 1.0 / 30.0
	print("todo mundo aparece: ", visto.size(), " de ", Jogo.PILOTOS.size() + 1); print("câmera ruim: ", ruim, " | sombrinha e piso, em cm: de %.1f a %.1f" % [folga[0] * 100.0, folga[1] * 100.0]); var fraque: bool = a.pes.has("boneco") and a.pes.boneco.d.find_child("traje", true, false) != null; print("fraque do Boneco: ", "sim" if fraque else "não"); var bom: bool = visto.size() == Jogo.PILOTOS.size() + 1 and ruim == 0 and folga[0] > -.012 and folga[1] < .02 and fraque; print("ABERTURA: ", "PASSOU" if bom else "FALHOU"); a.queue_free(); await get_tree().process_frame; get_tree().quit(0 if bom else 1)
