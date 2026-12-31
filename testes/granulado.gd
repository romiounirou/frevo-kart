extends Node
## Grão da imagem: congela um quadro de corrida, desliga um efeito por vez e grava cada foto. testes/granulado.py mede o ruído de um pixel em cada uma.
## xvfb-run godot --rendering-driver vulkan --resolution 1280x720 res://testes/granulado.tscn -- --ver=olinda --q=3 --onde=600 --vel=27 --saida=pasta [--so=base,sol] [--hora=por]
var c; var A: Dictionary; var _g := {}
func _estado() -> Array:
	var r := [[c.cam, c.cam.global_transform]]; for k in c.karts: r.append([k, k.global_transform])
	return r
func _frisos(corta: bool) -> void:      # frisos, grades e letreiros dos prédios até onde a vista alcança, para comparar com a distância em que eles somem
	for g in ["miudo_*", "medio_*", "letra_*"]:
		for m: GeometryInstance3D in c.pista.find_children(g, "GeometryInstance3D", true, false):
			if not m.has_meta("fim"): m.set_meta("fim", m.visibility_range_end)
			m.visibility_range_end = m.get_meta("fim") if corta else 0.0
func _poe(e: Array) -> void: for q in e: (q[0] as Node3D).global_transform = q[1]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; for i in 6: await get_tree().process_frame
	get_tree().current_scene = null; A = Jogo.args.duplicate(); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; Jogo.hora = A.get("hora", "")
	for k in ["movel", "toque"]: if A.has(k): Jogo.args[k] = "1"
	Jogo.cfg.qualidade = int(A.get("q", "3")); Jogo.cfg.fluidez = false; Jogo.aplica_tela(); RenderingServer.render_loop_enabled = false; seed(7)
	if A.has("velho"): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_tree().change_scene_to_file("res://cenas/corrida.tscn")
	while c == null or c.get("karts") == null or c.karts.size() < 8: await get_tree().process_frame; c = get_tree().current_scene
	get_tree().physics_interpolation = false      # a câmera lê a posição interpolada do kart, que só existiria no passo seguinte
	c.set_process(false); while c.t < 4.0: c._physics_process(1.0 / 120.0); c.cam._process(1.0 / 120.0)
	var s0 := float(A.get("onde", 600)); var ord: Array = c.karts.duplicate(); ord.erase(c.eu); ord.insert(4, c.eu)
	for i in 8: ord[i].posiciona((c.pista.L if c.pista.fechado else 0.0) + s0 - i * 6.0, [0.0, 2.3, -2.2, 1.2, .4, 2.6, -2.6, .6][i]); ord[i].vel = float(A.get("vel", 27))
	if A.has("velho"):      # --velho=pasta com desfoque.glsl e velocidade.gdshader antigos: o mesmo quadro como era até a versão 1.9/16
		var rd := RenderingServer.get_rendering_device(); var f := RDShaderSource.new(); f.source_compute = FileAccess.get_file_as_string(A.velho + "/desfoque.glsl").replace("#[compute]\n", ""); var sp := rd.shader_compile_spirv_from_source(f); var sv := Shader.new(); sv.code = FileAccess.get_file_as_string(A.velho + "/velocidade.gdshader")
		c.cam.borrao._sh = rd.shader_create_from_spirv(sp); c.cam.borrao._pl = rd.compute_pipeline_create(c.cam.borrao._sh); c.cam.borrao.amostras = 16; c.jogs[0].tela.shader = sv; c.pista.sol.light_angular_distance = 1.2; c.pista.sol.shadow_blur = 1.35
	c.cam.ini = true
	for i in 90: c._physics_process(1.0 / 120.0); c.cam._process(1.0 / 120.0)
	if Jogo._tela: Jogo._tela.visible = false
	for i in 60: c.pista._process(1.0 / 30.0)
	c._telas(1.0 / 60.0); var a := _estado(); c._physics_process(1.0 / 120.0); c._physics_process(1.0 / 120.0); c.cam._process(1.0 / 60.0); c._telas(1.0 / 60.0); var b := _estado()
	c.process_mode = Node.PROCESS_MODE_DISABLED; c.hud.visible = A.has("painel"); RenderingServer.render_loop_enabled = true; _poe(a); for i in int(A.get("aquece", 14)): await RenderingServer.frame_post_draw
	var e: Environment = c.pista.ambiente; var sol: DirectionalLight3D = c.pista.sol; var br = c.cam.borrao; var pano: CanvasItem = c.jogs[0].pano; var mt: ShaderMaterial = c.jogs[0].tela; var v := get_tree().root
	var T := {"base": [func(): pass, func(): pass],
		"sol": [func(): _g.a = sol.light_angular_distance; sol.light_angular_distance = 0.0, func(): sol.light_angular_distance = _g.a],
		"ssil": [func(): e.ssil_enabled = false, func(): e.ssil_enabled = true], "ssao": [func(): e.ssao_enabled = false, func(): e.ssao_enabled = true], "ssr": [func(): e.ssr_enabled = false, func(): e.ssr_enabled = true],
		"sdfgi": [func(): e.sdfgi_enabled = false, func(): e.sdfgi_enabled = true], "volume": [func(): e.volumetric_fog_enabled = false, func(): e.volumetric_fog_enabled = true],
		"objeto": [func(): _g.f = br.forca; br.forca = 0.0, func(): br.forca = _g.f], "raios": [func(): _g.r = br.raios; br.raios = 0.0, func(): br.raios = _g.r],
		"radial": [func(): mt.set_shader_parameter("efeitos", 0.0), func(): mt.set_shader_parameter("efeitos", 1.0)], "lente": [func(): pano.visible = false, func(): pano.visible = true],
		"glow": [func(): e.glow_enabled = false, func(): e.glow_enabled = true],
		"frisos": [func(): _frisos(false), func(): _frisos(true)]}
	var so: Array = String(A.get("so", ",".join(T.keys()))).split(","); print("ligado: ssil ", e.ssil_enabled, " ssao ", e.ssao_enabled, " ssr ", e.ssr_enabled, " sdfgi ", e.sdfgi_enabled, " volume ", e.volumetric_fog_enabled, " sol ", sol.light_angular_distance, " borrão ", br.forca if br else -1.0, " escala ", v.scaling_3d_scale, " msaa ", v.msaa_3d)
	for n: String in so:      # s3_0.5: filtro de sombra 3 (0 é o seco, 5 o mais fino) com borrão de meio ponto
		if n.begins_with("s") and n.contains("_"): var f := int(n[1]); var b2 := float(n.get_slice("_", 1)); T[n] = [func(): RenderingServer.directional_soft_shadow_filter_set_quality(f); sol.shadow_blur = b2, func(): Jogo.aplica_tela(); c.pista._luz_q()]
		if not T.has(n): continue
		T[n][0].call(); _poe(a); for i in 2: await RenderingServer.frame_post_draw
		_poe(b); await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("%s/%s.png" % [A.get("saida", "."), n]); print("foto ", n, " ", Time.get_ticks_msec() / 1000.0); T[n][1].call(); print("memória do processo: ", int(OS.get_memory_info().available / 1048576), " MB livres"); print("memória de vídeo: %d MB de texturas, %d MB de malhas" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	get_tree().quit()
