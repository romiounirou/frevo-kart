extends Node3D
## Fotografa as comemorações: --saida=pasta [--so=sahur,galo] [--tempos=.5,1,1.5] [--tacada] [--dirige]
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2a55b8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#c9d8e6"); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-42, 150, 0); sol.light_energy = 1.6; add_child(sol)
	var c := Camera3D.new(); add_child(c); c.fov = 36; c.look_at_from_position(Vector3(-1.1, 1.75, -3.3), Vector3(0, 1.15, 0))
	var L: PackedStringArray = Jogo.args.so.split(",") if Jogo.args.has("so") else PackedStringArray(Jogo.PILOTOS.keys()); var T := String(Jogo.args.get("tempos", ".55,1.0,1.65")).split_floats(",")
	for id in L:
		for i in T.size():
			var k: Node3D = (load("res://modelos/kart_%s.glb" % id) as PackedScene).instantiate(); add_child(k); Visual.veste(k); var g := Gesto.new(k, id); g.quer = not Jogo.args.has("dirige") and not Jogo.args.has("tacada")
			if Jogo.args.has("tacada"): g.anima(.016); g.golpe = 0.0
			var x := 0.0
			while x < T[i]: g.anima(1.0 / 60.0, sin(x * 2.0) * .5 if Jogo.args.has("dirige") else 0.0); x += 1.0 / 60.0
			for f in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/g_%s_%d.png" % [Jogo.args.saida, id, i]); k.free()
	get_tree().quit()
