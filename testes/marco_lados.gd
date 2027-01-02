extends Node3D
## Cada monumento visto pelos quatro lados, para achar parede nua: na cidade aberta chega-se a ele de qualquer rua.
## testes/marco_lados.tscn -- --saida=pasta [--so=teatro,se]
func _ready() -> void:
	var a := Jogo.args; var saida := String(a.get("saida", ".")); var so := String(a.get("so", "")).split(",", false); var ids := []
	for f in DirAccess.get_files_at("res://modelos/marcos"): if f.ends_with(".glb"): ids.append(f.trim_suffix(".glb"))
	var am := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#a8c8e0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#cfd8e6"); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; am.environment = e; add_child(am)
	var sol := DirectionalLight3D.new(); sol.light_energy = 1.5; sol.shadow_enabled = true; sol.directional_shadow_max_distance = 300.0; add_child(sol)
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(900, 900); ch.mesh = pl; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#8f9a78"); ch.material_override = mt; add_child(ch)
	var cam := Camera3D.new(); cam.fov = 40.0; cam.far = 1500.0; add_child(cam); cam.make_current()
	for id: String in ids:
		if so.size() and not id in so: continue
		var n: Node3D = (load("res://modelos/marcos/%s.glb" % id) as PackedScene).instantiate(); add_child(n); Visual.veste(n); var cx := AABB(); var tem := false
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			var b: AABB = g.global_transform * g.get_aabb(); cx = cx.merge(b) if tem else b; tem = true
		ch.position.y = maxf(cx.position.y, -.3) - .02; var c := cx.get_center(); var d := maxf(Vector2(cx.size.x, cx.size.z).length() * .5 / tan(deg_to_rad(32.0)) * 1.02, cx.size.y * .62 / tan(deg_to_rad(20.0))) + minf(cx.size.x, cx.size.z) * .15; var fo := Image.create(1280, 720, false, Image.FORMAT_RGB8)
		for i in 4:
			var u := Vector3(sin(i * PI * .5 + .32), .24, cos(i * PI * .5 + .32)); cam.position = c + u * d; cam.look_at(c - Vector3.UP * cx.size.y * .06); sol.look_at_from_position(c + u * 50.0 + Vector3(30, 60, 0).rotated(Vector3.UP, i * PI * .5), c)
			for q in 3: await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(640, 360, Image.INTERPOLATE_LANCZOS); fo.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i((i % 2) * 640, (i / 2) * 360))
		fo.save_jpg("%s/%s.jpg" % [saida, id], .88); print("marco ", id, "  ", cx.size.round()); n.queue_free(); await get_tree().process_frame
	print("FIM"); Jogo.sai()
