extends Node3D
## Gera os retratos dos pilotos usados na interface: --saida=pasta [--so=a,b] [--inteiro, para ver o kart todo]
func _ready() -> void:
	var sv := SubViewport.new(); sv.size = Vector2i(512, 512); sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; w.environment = e; sv.add_child(w)
	for q in [[Vector3(-35, 205, 0), 1.3, Color(1, .95, .86)], [Vector3(-10, 40, 0), 1.1, Color(.55, .75, 1)], [Vector3(-20, 320, 0), .9, Color(1, .75, .45)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 24; sv.add_child(c)
	var so: Array = Array(String(Jogo.args.so).split(",")) if Jogo.args.has("so") else Jogo.PILOTOS.keys()
	for id: String in so:
		var k: Node3D = (load("res://modelos/kart_%s.glb" % id) as PackedScene).instantiate(); Visual.veste(k); sv.add_child(k)
		for n in k.find_children("*", "MeshInstance3D", true, false):
			var p: Node = n; var ok := false
			while p and p != k: ok = ok or String(p.name) in ["piloto", "cabeca", "braco_e", "braco_d", "ante_e", "ante_d"]; p = p.get_parent()
			n.visible = ok or Jogo.args.has("inteiro")
		var cab: Node3D = k.find_child("cabeca", true, false); var cx := AABB(); var pr := true
		for n in [cab] + cab.find_children("*", "MeshInstance3D", true, false):
			if n is MeshInstance3D: var a: AABB = n.global_transform * n.get_aabb(); cx = a if pr else cx.merge(a); pr = false
		var y0 := cab.global_position.y - .16; var y1 := minf(cx.end.y, y0 + 1.12); var alt := y1 - y0 + .10; var d := maxf(alt, .78) * .5 / tan(deg_to_rad(12.0)) + .3; var m := Vector3(0, (y0 + y1) * .5 + .02, cab.global_position.z)
		c.look_at_from_position(m + Vector3(-sin(.38), .10, -cos(.38)) * d, m)
		if Jogo.args.has("inteiro"): c.look_at_from_position(Vector3(-2.0, 1.75, -4.6), Vector3(0, .72, 0))
		for f in 4: await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png("%s/%s.png" % [Jogo.args.saida, id]); k.free()
	get_tree().quit()
