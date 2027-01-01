extends Node3D
## Ferramenta de conferência: fotografa pontos de uma pista.  godot res://testes/foto.tscn -- --ver=olinda --s=10,200 --saida=/pasta
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a: Dictionary = Jogo.args; var p: Pista = load("res://cenas/pista_%s.tscn" % a.ver).instantiate(); add_child(p)
	var c := Camera3D.new(); c.far = 5000; c.fov = 72; add_child(c); c.make_current(); print("montada em ms ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = true
	for q in String(a.s).split(","):
		var v := q.split(":"); var s := float(v[0]); var lat := float(v[1]) if v.size() > 1 else 0.0; var alt := float(v[2]) if v.size() > 2 else 2.4; var gir := float(v[3]) if v.size() > 3 else 0.0; var inc := float(v[4]) if v.size() > 4 else -4.0
		if s < 0: s += p.L
		c.global_transform = p.base_em(s, lat); c.global_position.y += alt; c.global_rotation = Vector3(deg_to_rad(inc), c.global_rotation.y - deg_to_rad(gir), 0)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [a.saida, a.ver, int(float(v[0]))], .9)
		print(a.ver, " s=", v[0], " rua=", p.rua(s), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " MB de texturas=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, " MB de malhas=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576)
	Jogo.sai()
