extends Node3D
## Folha com todos os itens da corrida, para conferir a modelagem: --saida=arquivo.png [--soltos=pasta, um PNG transparente por item]
func _ready() -> void:
	var L := ["caixa", "moeda", "bolo", "caldo", "tapioca", "coco", "manga", "rojao", "caranguejo", "toro", "tubarao", "galo", "clarim", "sombrinha", "melamela", "balao"]; var sv := SubViewport.new(); var lado := int(Jogo.args.get("lado", "320")); sv.size = Vector2i(lado, lado); sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .7; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; w.environment = e; sv.add_child(w); var sk := ProceduralSkyMaterial.new(); sk.sky_top_color = Color(.2, .45, .9); sk.sky_horizon_color = Color(.95, .95, .9); sk.ground_horizon_color = Color(.8, .7, .5); var ceu := Sky.new(); ceu.sky_material = sk; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	for q in [[Vector3(-35, 205, 0), 1.3, Color(1, .95, .86)], [Vector3(-10, 40, 0), 1.0, Color(.55, .75, 1)], [Vector3(-20, 320, 0), .9, Color(1, .75, .45)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 24; sv.add_child(c); var o := Image.create(lado * 8, lado * 2, false, Image.FORMAT_RGBA8); o.fill(Color("#3a5296"))
	for i in L.size():
		var k: Node3D = (load("res://modelos/item_%s.glb" % L[i]) as PackedScene).instantiate(); Visual.veste(k); sv.add_child(k); var cx := AABB(); var pr := true
		for n in [k] + k.find_children("*", "MeshInstance3D", true, false): if n is MeshInstance3D: var a: AABB = n.global_transform * n.get_aabb(); cx = a if pr else cx.merge(a); pr = false
		var m := cx.get_center(); var d := cx.size.length() * .5 / tan(deg_to_rad(12.0)) * .95; c.look_at_from_position(m + Vector3(-.55, .40, -1.0).normalized() * d, m)
		for f in 4: await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
		if Jogo.args.has("soltos"): im.save_png("%s/item_%s.png" % [Jogo.args.soltos, L[i]])
		o.blend_rect(im, Rect2i(0, 0, lado, lado), Vector2i(i % 8 * lado, i / 8 * lado)); sv.remove_child(k); k.free()
	o.save_png(Jogo.args.saida); get_tree().quit()
