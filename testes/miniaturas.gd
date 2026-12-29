extends Node3D
## Miniaturas das peças do kart para a garagem: --saida=pasta. Carroceria e pintura mostram o kart vazio; rodas e enfeites, a peça sozinha.
func _ready() -> void:
	var sv := SubViewport.new(); var gr := int(Jogo.args.get("lado", 192)); sv.size = Vector2i(gr, gr) * 2; sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .7; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; w.environment = e; sv.add_child(w)
	var sk := ProceduralSkyMaterial.new(); sk.sky_top_color = Color(.2, .45, .9); sk.sky_horizon_color = Color(.95, .95, .9); sk.ground_horizon_color = Color(.8, .7, .5); var ceu := Sky.new(); ceu.sky_material = sk; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	for q in [[Vector3(-35, 205, 0), 1.3, Color(1, .95, .86)], [Vector3(-10, 40, 0), 1.1, Color(.55, .75, 1)], [Vector3(-20, 320, 0), .9, Color(1, .75, .45)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 24; sv.add_child(c); var so: Array = Array(String(Jogo.args.so).split(",")) if Jogo.args.has("so") else Garagem.PECAS.keys()
	for id: String in so:
		var k: Node3D = (load("res://modelos/kart_passista.glb") as PackedScene).instantiate(); Visual.veste(k); sv.add_child(k); var t := id.get_slice("_", 0); var cf := {t: id}
		if t == "asa": cf["cor"] = "cor_frevo"
		Garagem.monta(k, "passista", cf); var alvo: Node3D = k.find_child("roda_fe", true, false) if t == "roda" else k.find_child("peca_asa", true, false) if t == "asa" and id != "asa_aerofolio" else k; var cx := AABB(); var pr := true
		for n in k.find_children("*", "MeshInstance3D", true, false):
			var p: Node = n; var ok := false; var gente := false
			while p and p != k: gente = gente or String(p.name) in ["piloto", "cabeca", "braco_e", "braco_d", "ante_e", "ante_d"]; ok = ok or p == alvo; p = p.get_parent()
			n.layers = 1 if not gente and (ok or alvo == k) else 0      # esconder o pai esconderia a peça
			if n.layers == 1 and n.mesh: var a: AABB = n.global_transform * n.get_aabb(); cx = a if pr else cx.merge(a); pr = false
		var m := cx.get_center(); var d := cx.size.length() * .5 / tan(deg_to_rad(12.0)) * (.80 if t == "roda" else .82); c.look_at_from_position(m + (Vector3(-1.0, .22, -.62) if t == "roda" else Vector3(-.62, .42, -1.0) if t != "asa" else Vector3(-.75, .30, .9)).normalized() * d, m)
		for f in 4: await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.resize(gr, gr, Image.INTERPOLATE_LANCZOS); im.save_png("%s/%s.png" % [Jogo.args.saida, id]); sv.remove_child(k); k.free()
	get_tree().quit()
