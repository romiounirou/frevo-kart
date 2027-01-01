extends Node
## Fotos do painel da corrida em situações escolhidas, sem o 3D: [--toque] [--dois] [--meio] [--ver=olinda] [--modo=batalha] --saida=pasta
## --meio põe quem joga em quinto lugar e confere as placas de quem está à frente e atrás; --dois divide a tela
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 res://testes/painel.tscn -- --saida=/pasta
var c = null
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); var pasta: String = A.get("saida", "."); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; seed(3)
	for k in ["rua", "traco"]: if A.has(k): Jogo.args[k] = A[k]      # com --ver=rua, qual delas
	if A.has("modo"): Jogo.modo = A.modo
	for k in ["toque", "movel"]: if A.has(k): Jogo.args[k] = "1"
	Jogo.dois = A.has("dois")
	Jogo.ir_corrida()
	while c == null or c.get("karts") == null or c.karts.size() < 2 or Jogo._tela != null: await get_tree().process_frame; c = get_tree().current_scene
	c._tc = .05; Jogo.set_process(false); Engine.max_fps = 0; get_tree().root.disable_3d = true; RenderingServer.render_loop_enabled = false
	for q in c.jogs: if q.vp: q.vp.disable_3d = true
	for i in 420: await get_tree().process_frame
	if A.has("meio"): await _meio()
	var F := func(n: String) -> void:
		for q in c.jogs: q.pano.hide()
		RenderingServer.render_loop_enabled = true
		for i in 5: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); RenderingServer.render_loop_enabled = false; print("foto ", n)
	await F.call("1_correndo"); var e: Kart = c.eu; e.item = "sombrinha"; e.qtd = 3; e.sorteio = 0.0; e.frevo = .55; e.moedas = 7
	for i in 40: await get_tree().process_frame
	e.item = "galo"; e.sorteio = 0.0; e.qtd = 1; e.turbo = 1.5; await F.call("2_item_turbo"); e.item = "bolo"; e.sorteio = 1.2; e.frevo = 1.0; e.pneu = 104.0; e.motor = 118.0; e.turbo = 0.0
	for i in 30: await get_tree().process_frame
	e.frevo = 1.0; e.sorteio = .8; e.ganhou.append(["Drible de frevo", 1.2]); c.hud.aviso("Volta 2   0:41.20"); await F.call("3_cheio")
	print("PAINEL: ", "PASSOU" if _ruins == 0 else "FALHOU"); get_tree().quit(_ruins)
var _ruins := 0
func _ok(o: bool, que: String) -> void:
	if not o: _ruins += 1
	print("  ", "ok   " if o else "FALHA ", que)
## Põe quem joga entre dois rivais e compara as placas com a ordem da corrida e com um cronômetro à parte.
func _meio() -> void:
	var e: Kart = c.eu; var h = c.hud; var o: Array = c._ordem; e.posiciona(o[3].prog - 5.0, 1.5); e.vel = o[3].vel; var passou := {}; var pior := 0.0; var onde := ""; var n := 0; var fora := 0; var atraso := 0
	for i in 900:
		await get_tree().physics_frame; o = c._ordem
		for k: Kart in c.karts:
			if not passou.has(k): passou[k] = {}
			var mt := int(floorf(k.prog)); if not passou[k].has(mt): passou[k][mt] = c.t      # um cronômetro de metro em metro, só do teste
		if i < 500: continue
		var l: int = e.lugar
		if l > 1 and l < o.size() and h._viz[0] and h._viz[1]:
			n += 1; fora = fora + 1 if h._viz[0] != o[l - 2] or h._viz[1] != o[l] else 0; atraso = maxi(atraso, fora)
			var m = passou[h._viz[0]].get(int(floorf(e.prog)), -1.0); var g: float = h.diferenca(e, h._viz[0]); if m > 0.0 and g >= 0.0 and absf(g - (c.t - m)) > pior: pior = absf(g - (c.t - m)); onde = "placa %.2f s, cronômetro %.2f s, a %.1f m, %.1f e %.1f m/s" % [g, c.t - m, h._viz[0].prog - e.prog, e.vel, h._viz[0].vel]
	_ok(atraso < 6, "a placa troca de rosto em até %d quadros depois da ultrapassagem" % atraso); _ok(n > 100, "as duas placas ficaram na tela em %d de 400 quadros" % n); _ok(pior < .15, "diferença maior entre a placa e o cronômetro: %.3f s (%s)" % [pior, onde])
	print("  ", e.lugar, "º de ", o.size(), "; à frente ", h._viz_t[0], ", atrás ", h._viz_t[1])
