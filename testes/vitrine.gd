extends Node3D
## Fotografa modelos de perto: --modelos=kart_quackbo,obj_publico_0 --saida=arquivo.png [--giro=graus] [--dist=m]
func _ready() -> void:
	var L: PackedStringArray = Jogo.args.modelos.split(","); var pub: bool = L[0].begins_with("obj_publico"); var esp := 1.25 if pub else 2.6; var i := 0
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#9fc4dd"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#c9d8e6"); e.ambient_light_energy = .7; e.tonemap_mode = Environment.TONE_MAPPER_AGX; we.environment = e; add_child(we)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-42, 150, 0); sol.light_energy = 1.7; sol.shadow_enabled = true; add_child(sol)
	for n in L:
		var x := (i - (L.size() - 1) * .5) * esp; i += 1
		if pub:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Visual.malha(n); mm.instance_count = 2; for k in 2: mm.set_instance_transform(k, Transform3D(Basis(), Vector3(x + k * .55, 0, k * 1.3)))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var mt: ShaderMaterial = Visual.material("gente").duplicate(); mt.set_shader_parameter("gesto", [4, 0, 1, 3, 2, 5, 6, 0, 1, 2][int(n.get_slice("_", 2))]); mi.material_override = mt; add_child(mi)
		else: var k: Node3D = (load("res://modelos/%s.glb" % n) as PackedScene).instantiate(); add_child(k); Visual.veste(k); k.position.x = x; k.rotation_degrees.y = float(Jogo.args.get("giro", "25"))
	var ch := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); ch.mesh = pm; add_child(ch)
	var c := Camera3D.new(); add_child(c); var larg: float = L.size() * esp; var d := float(Jogo.args.get("dist", str(maxf(2.4, larg * .92)))); c.fov = 42; c.look_at_from_position(Vector3(0, float(Jogo.args.get("olho", "1.5")), -d), Vector3(0, float(Jogo.args.get("alvo", "1.05" if pub else ".8")), 0)); c.current = true
	for q in String(Jogo.args.get("mexe", "")).split(",", false):      # experimentar um material sem mudar o arquivo: --mexe=lataria:clearcoat_enabled:true,pele:roughness:0.5
		var v := q.split(":"); var mt := Visual.material(v[0]); mt.set(v[1], load("res://texturas/%s.png" % v[2].substr(1)) if v[2].begins_with("@") else str_to_var(v[2])); print(v[0], " ", v[1], " = ", mt.get(v[1]))
	for f in int(Jogo.args.get("quadros", 6)): await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Jogo.args.saida); Jogo.sai()
