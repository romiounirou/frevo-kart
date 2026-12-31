extends Node
## Fotos do painel da corrida em situações escolhidas, sem o 3D: [--toque] [--ver=olinda] --saida=pasta
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 res://testes/painel.tscn -- --saida=/pasta
var c = null
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); var pasta: String = A.get("saida", "."); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; seed(3)
	if A.has("modo"): Jogo.modo = A.modo
	for k in ["toque", "movel"]: if A.has(k): Jogo.args[k] = "1"
	Jogo.ir_corrida()
	while c == null or c.get("karts") == null or c.karts.size() < 2 or Jogo._tela != null: await get_tree().process_frame; c = get_tree().current_scene
	c._tc = .05; Jogo.set_process(false); Engine.max_fps = 0; get_tree().root.disable_3d = true; RenderingServer.render_loop_enabled = false
	for i in 420: await get_tree().process_frame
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
	print("PAINEL: PASSOU"); get_tree().quit()
