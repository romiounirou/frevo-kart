extends Node3D
## Partículas do kart em movimento sobre um asfalto liso.  -- --saida=/pasta/arq [--noite] [--ang=.5]
const L := ["pneu", "faisca", "fogo", "gota", "torrao", "vapor"]
func _ready() -> void:
	var n: bool = Jogo.args.has("noite"); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#9fc3e6") if not n else Color("#0c1226"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.75, .85, 1); e.ambient_light_energy = .8 if not n else .12; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5; e.glow_enabled = true; e.glow_intensity = .5; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-.7, float(Jogo.args.get("ang", ".8")), 0); sol.light_energy = 1.8 if not n else .1; sol.light_color = Color(1, .93, .8); add_child(sol)
	RenderingServer.global_shader_parameter_set("sol_dir", sol.global_basis.z); var sc := sol.light_color.srgb_to_linear() * sol.light_energy; var ac := e.ambient_light_color.srgb_to_linear() * e.ambient_light_energy * .8; RenderingServer.global_shader_parameter_set("sol_cor", Vector3(sc.r, sc.g, sc.b)); RenderingServer.global_shader_parameter_set("amb_cor", Vector3(ac.r, ac.g, ac.b))
	var ch := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); ch.mesh = pm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#4a4a4c"); mt.roughness = .9; ch.material_override = mt; add_child(ch)
	var ks := []
	for i in L.size():
		var k := Node3D.new(); add_child(k); k.position = Vector3((i - 2.5) * 2.3, 0, 12); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.3, .5, 1.9); b.mesh = bm; b.position.y = .4; var mb := StandardMaterial3D.new(); mb.albedo_color = Color.from_hsv(i / 6.0, .6, .8); b.material_override = mb; k.add_child(b); ks.append(k)
		for x in ([-.62, .62] if L[i] != "vapor" else [0.0]):
			var g := Efeitos.jato(L[i], 44 if L[i] != "fogo" else 24); k.add_child(g); g.position = Vector3(x if L[i] != "fogo" else x * .5, .1 if not L[i] in ["fogo", "vapor"] else .62, .95); g.emitting = true
			if L[i] == "fogo": var h := Efeitos.jato("brasa", 18); k.add_child(h); h.position = g.position; h.emitting = true
	var c := Camera3D.new(); add_child(c); c.fov = 50; var v := 11.0
	for f in 75:
		await get_tree().physics_frame
		for k: Node3D in ks: k.position.z -= v / 60.0
		var z: float = ks[0].position.z; c.look_at_from_position(Vector3(0, 3.0, z + 9.8), Vector3(0, .6, z + 1.6))
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(Jogo.args.saida, .92); get_tree().quit()
