extends Node
## Fotografa os itens para o painel da corrida e junta tudo numa folha de 4 por 4 (texturas/itens.png), na ordem de ITENS em scripts/hud.gd. Rode de novo quando o modelo de um item mudar:
## xvfb-run -a godot --rendering-driver vulkan --resolution 320x180 res://testes/icones_itens.tscn
const L := 256
func _ready() -> void:
	var H: Array = load("res://scripts/hud.gd").ITENS; var f := Image.create(L * 4, L * 4, false, Image.FORMAT_RGBA8)
	for i in H.size():
		var n: String = H[i]; var sv := SubViewport.new(); sv.size = Vector2i(L * 2, L * 2); sv.transparent_bg = true; sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.msaa_3d = Viewport.MSAA_4X; add_child(sv)
		var m := MeshInstance3D.new(); m.mesh = Visual.malha("item_" + n); sv.add_child(m); var a := m.mesh.get_aabb(); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; var g := a.get_center(); m.rotation.y = .5 if n != "tubarao" else -2.2
		c.size = maxf(a.size.y, Vector2(a.size.x, a.size.z).length() * .86) * (1.24 if n == "galo" else 1.10); sv.add_child(c); var y := g.y + (1.2 if n in ["caldo", "toro", "galo"] else 2.2); c.position = Vector3(0, y, -6); c.look_at(Vector3(0, g.y, 0))
		var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, PI + .5, 0); l.light_energy = 1.3; sv.add_child(l); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .75; var ceu := Sky.new(); var cm := ProceduralSkyMaterial.new(); cm.sky_top_color = Color(.75, .85, 1); cm.sky_horizon_color = Color(1, .97, .9); cm.ground_horizon_color = Color(.85, .75, .6); cm.ground_bottom_color = Color(.35, .28, .22); ceu.sky_material = cm; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; var w := WorldEnvironment.new(); w.environment = e; sv.add_child(w)
		for q in 4: await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(L, L, Image.INTERPOLATE_LANCZOS); f.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(i % 4 * L, i / 4 * L)); sv.queue_free(); print(n, " ", Time.get_ticks_msec(), " ms")
	var s: String = Jogo.args.get("saida", ProjectSettings.globalize_path("res://texturas/itens.png")); f.save_png(s); print("ÍCONES: PASSOU, %d itens em %s" % [H.size(), s]); get_tree().quit()
