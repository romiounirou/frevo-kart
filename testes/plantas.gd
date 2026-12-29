extends Node3D
## Fila com todas as plantas, a cheia na frente e a leve atrás: godot res://testes/plantas.tscn -- --saida=PASTA
func _ready() -> void:
	var saida := "user://"; for a in OS.get_cmdline_user_args(): if a.begins_with("--saida="): saida = a.substr(8)
	Jogo.cfg.qualidade = 2
	var am := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var c := ProceduralSkyMaterial.new(); c.sky_top_color = Color(.22, .45, .78); c.sky_horizon_color = Color(.72, .82, .9); c.ground_horizon_color = Color(.6, .6, .5); e.sky.sky_material = c; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; am.environment = e; add_child(am)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-48, -38, 0); sol.light_energy = 1.7; sol.light_color = Color(1, .95, .86); sol.shadow_enabled = true; add_child(sol)
	RenderingServer.global_shader_parameter_set("sol_dir", sol.basis.z); RenderingServer.global_shader_parameter_set("sol_cor", Color(1.5, 1.4, 1.2)); RenderingServer.global_shader_parameter_set("amb_cor", Color(.45, .5, .55))
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(400, 400); ch.mesh = pl; ch.material_override = Visual.material("grama"); add_child(ch)
	var x := 0.0; var esp := ["arvore", "mangueira", "ficus", "castanhola", "flamboyant", "coqueiro", "coqueiro_b", "coqueiro_c", "imperial"]
	for k: String in esp:
		var l: float = 11.0 if k in ["mangueira", "ficus"] else 8.0; x += l * .5
		for v in 2:
			var m := MeshInstance3D.new(); m.mesh = Visual.malha("obj_" + k + ("_l" if v else "")); m.position = Vector3(x + v * 3.0, 0, -26.0 * v); add_child(m)
		x += l * .5
	for t in 3: for i in 7: var m := MeshInstance3D.new(); m.mesh = Visual.malha("obj_arbusto_%d" % t); m.position = Vector3(6 + t * 13 + i * .8, 0, 5.0 + (i % 2) * .4); m.rotation.y = i; add_child(m)
	var cam := Camera3D.new(); cam.fov = 38; add_child(cam); cam.make_current()
	for q in [["fila", Vector3(x * .5, 6, 62), Vector3(x * .5, 6.0, 0)], ["perto", Vector3(13, 2.0, 17), Vector3(13, 4.6, 0)], ["perto2", Vector3(38, 2.0, 19), Vector3(38, 4.6, 0)], ["palma", Vector3(62, 2.2, 20), Vector3(62, 8.6, 0)], ["moita", Vector3(19, 1.5, 10.5), Vector3(19, .4, 5)]]:
		cam.look_at_from_position(q[1], q[2])
		for i in 6: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/planta_%s.jpg" % [saida, q[0]], .92)
	print("PLANTAS: PASSOU"); get_tree().quit()
