extends Node
## Quanto custa uma volta do laço do motor fora do desenho, com e sem cada peça ligada. O que aparece aqui e não no --passo do desempenho é custo do motor, não dos scripts.
## godot --rendering-method mobile --resolution 160x90 --fixed-fps 60 res://testes/laco.tscn -- --ver=olinda --movel --toque --q=0
## Tempo do relógio e tempo de processador da linha principal, por quadro. O segundo não conta a espera pela imagem, que aqui é feita sem placa de vídeo.
var cpu := 0.0
func _linha() -> int: var f := FileAccess.open("/proc/self/task/%d/schedstat" % OS.get_process_id(), FileAccess.READ); return int(f.get_line().get_slice(" ", 0)) if f else 0
func _mede(n: int) -> float:
	await get_tree().process_frame; var t := Time.get_ticks_usec(); var l := _linha()
	for i in n: await get_tree().process_frame
	cpu = (_linha() - l) / 1e6 / n; return (Time.get_ticks_usec() - t) / 1000.0 / n
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; seed(3)
	for k in ["toque", "movel"]: if A.has(k): Jogo.args[k] = "1"
	if A.has("movel"): Engine.physics_ticks_per_second = 60
	Jogo.ir_corrida(); var c = null
	while c == null or c.get("karts") == null or c.karts.size() < 2 or Jogo._tela != null: await get_tree().process_frame; c = get_tree().current_scene
	c._tc = .05; Jogo.set_process(false); Engine.max_fps = 0; RenderingServer.render_loop_enabled = false
	for i in 400: await get_tree().process_frame
	var n := int(A.get("n", 60)); print("t=%.1f; volta completa: %.2f ms (process %.2f, physics %.2f)" % [c.t, await _mede(n), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	if A.has("desenha"):      # só a interface, desenhada de verdade: com o painel refeito, parado e escondido
		get_tree().root.disable_3d = true; RenderingServer.render_loop_enabled = true; await _mede(20); var h: Control = c.hud; var M := func(nome: String): var q := await _mede(n); print("  %-34s linha principal %.2f ms por quadro (relógio %.2f ms, %d chamadas de desenho)" % [nome, cpu, q, get_tree().root.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		await M.call("como está"); h.set_process(false); await M.call("painel parado, na tela"); h._pn.hide(); await M.call("painel escondido"); h._mapa.set_process(false); await M.call("mapa parado"); h._jogo.hide(); await M.call("sem nada do painel"); get_tree().quit(); return
	if A.has("painel"):      # qual peça do painel pesa
		var l := []; for f in c.hud.get_children(): if f is Control or f is CanvasLayer: l.append(f)
		for f in l:
			if f is SubViewport or not f.visible: continue
			f.visible = false; print("  sem %s (%s): %.2f ms" % [f.name, f.get_script().resource_path.get_file() if f.get_script() else f.get_class(), await _mede(12)]); f.visible = true
		get_tree().quit(); return
	c.set_physics_process(false); print("sem o passo da corrida: %.2f ms" % await _mede(n))
	c.set_process(false); print("sem o _process da corrida: %.2f ms" % await _mede(n))
	for f in c.get_children(): if f is CanvasLayer: f.hide(); f.process_mode = Node.PROCESS_MODE_DISABLED
	c.hud.process_mode = Node.PROCESS_MODE_DISABLED; c.hud.hide(); print("sem o painel: %.2f ms" % await _mede(n))
	c.cam.set_process(false); print("sem a câmera: %.2f ms" % await _mede(n))
	for k in c.karts: k.process_mode = Node.PROCESS_MODE_DISABLED
	print("sem os karts: %.2f ms" % await _mede(n))
	c.pista.process_mode = Node.PROCESS_MODE_DISABLED; print("sem a pista: %.2f ms" % await _mede(n))
	c.process_mode = Node.PROCESS_MODE_DISABLED; print("corrida toda parada: %.2f ms" % await _mede(n))
	c.hide(); print("escondida: %.2f ms" % await _mede(n)); Jogo.process_mode = Node.PROCESS_MODE_DISABLED; print("sem o Jogo: %.2f ms" % await _mede(n))
	print("nós %d, objetos %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)]); get_tree().quit()
