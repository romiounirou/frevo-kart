extends Node3D
## Mostruário dos dezoito pilotos dançando em pé, ou das motos (--motos).  -- --saida=/pasta/arquivo [--t=1.2] [--so=mel,boi] [--gira=180]
func _ready() -> void:
	var L: Array = String(Jogo.args.get("so", "")).split(",") if Jogo.args.has("so") else Jogo.PILOTOS.keys(); var moto: bool = Jogo.args.has("motos"); if moto: L = ["50", "100", "150", "300"]
	var W := 6 if L.size() > 6 else L.size(); var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_4X; var c := Camera3D.new(); add_child(c); var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-.85, .7, 0) if not moto else Vector3(-.9, 2.6, 0); sol.shadow_enabled = true; add_child(sol)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#3a62d8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var ch := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); ch.mesh = pm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#234bb8"); mt.roughness = .8; ch.material_override = mt; add_child(ch); var ds := []; var lin := ceili(L.size() / float(W)); var px := 1.25 if not moto else 1.7
	for i in L.size():
		var x := (i % W - (W - 1) * .5) * px
		if moto: var k: Node3D = (load("res://modelos/moto_%s.glb" % L[i]) as PackedScene).instantiate(); Visual.veste(k); add_child(k); k.position = Vector3(x, 0, 0); k.rotation.y = float(Jogo.args.get("giro", "2.3")); continue
		var t0 := Time.get_ticks_msec(); Dancarino.prepara(L[i]); var t1 := Time.get_ticks_msec(); var d := Dancarino.new(L[i]); var n := Node3D.new(); add_child(n); n.add_child(d); n.position = Vector3(x, 0, int(i / float(W)) * -2.3); n.rotation.y = PI + deg_to_rad(float(Jogo.args.get("gira", "0"))); d.set_process(false); ds.append(d); print(L[i], " preparo ", t1 - t0, " ms")
	var t := 0.0
	c.fov = 30; var dist := maxf(W * px * 1.12, 4.3) if not moto else 6.6; c.look_at_from_position(Vector3(0, 1.1 + dist * .22, dist) if not moto else Vector3(0, 1.5, dist), Vector3(0, (.62 if L.size() > 1 else .80) if not moto else .55, -(lin - 1) * 1.1))
	var T := String(Jogo.args.get("t", "1.2")).split(","); var im: Image      # vários instantes lado a lado na mesma imagem
	for k in T.size():
		while t < float(T[k]):
			t += 1.0 / 30.0
			for d in ds: d.anima(1.0 / 30.0)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var q := vp.get_texture().get_image(); q.convert(Image.FORMAT_RGB8)
		if im == null: im = Image.create(q.get_width() * T.size(), q.get_height(), false, Image.FORMAT_RGB8)
		im.blit_rect(q, Rect2i(0, 0, q.get_width(), q.get_height()), Vector2i(k * q.get_width(), 0))
	im.save_jpg(Jogo.args.saida, .92); get_tree().quit()
