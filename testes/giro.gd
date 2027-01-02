extends Node3D
## O kart de cada piloto visto de todos os lados, em fundo transparente, para a página de lançamento girar com o dedo: --saida=pasta [--so=a,b] [--quadros=24]
## Saem pasta/<piloto>_00.png…, com a cor já multiplicada pela transparência; tools/16_pagina.py (giro) junta tudo numa folha por piloto.
## Monumentos numa base redonda, como maquete: --marco=carmo_recife:108,se:200 --saida=pasta   (o número é o lado da frente: 0 olha para o sul, 90 para o leste); com --quadros=1 sai uma foto só de cada, no tamanho inteiro
func _ready() -> void:
	var sv := SubViewport.new(); sv.size = Vector2i(840, 760); sv.transparent_bg = true; sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; w.environment = e; sv.add_child(w)
	for q in [[Vector3(-35, 205, 0), 1.3, Color(1, .95, .86)], [Vector3(-10, 40, 0), 1.1, Color(.55, .75, 1)], [Vector3(-20, 320, 0), .9, Color(1, .75, .45)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	var c := Camera3D.new(); c.fov = 25.0; sv.add_child(c); var n := int(Jogo.args.get("quadros", "24")); var so: Array = Array(String(Jogo.args.so).split(",")) if Jogo.args.has("so") else Jogo.PILOTOS.keys()
	if Jogo.args.has("marco"): await _marcos(sv, c, e, n); get_tree().quit(); return
	for id: String in so:
		var k: Node3D = (load("res://modelos/kart_%s.glb" % id) as PackedScene).instantiate(); Visual.veste(k); sv.add_child(k); var cx := AABB(); var pr := true
		for g in k.find_children("*", "MeshInstance3D", true, false): var a: AABB = g.global_transform * g.get_aabb(); cx = a if pr else cx.merge(a); pr = false
		var r := 0.0; for i in 8: var v := cx.get_endpoint(i); r = maxf(r, Vector2(v.x, v.z).length())      # o raio de quem gira no próprio eixo
		var alto := maxf(1.5, cx.end.y); var d := maxf(r * .76 / tan(deg_to_rad(12.5)) / (840.0 / 760.0), (alto * .5 + .10) / tan(deg_to_rad(12.5))) + r * .42; c.look_at_from_position(Vector3(0, alto * .5 + d * .20, -d), Vector3(0, alto * .435, 0))
		for i in n:
			k.rotation.y = TAU * i / n + .55
			for f in 3 if i == 0 else 1: await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBAF); im.shrink_x2(); im.convert(Image.FORMAT_RGBA8); im.save_png("%s/%s_%02d.png" % [Jogo.args.saida, id, i])
		print("giro ", id, " altura ", snappedf(alto, .01), " raio ", snappedf(r, .01)); k.free()
	get_tree().quit()

func _marcos(sv: SubViewport, c: Camera3D, e: Environment, n: int) -> void:
	sv.size = Vector2i(1080, 720); sv.msaa_3d = Viewport.MSAA_4X; e.ambient_light_energy = .9; e.ambient_light_color = Color("#d9e0f0"); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	for l in sv.get_children(): if l is DirectionalLight3D: l.free()
	var sol := DirectionalLight3D.new(); sol.light_energy = 1.55; sol.light_color = Color(1, .93, .8); sol.shadow_enabled = true; sol.rotation_degrees = Vector3(-44, 222, 0); sv.add_child(sol)
	for q in String(Jogo.args.marco).split(",", false):
		var id := q.get_slice(":", 0); var frente := deg_to_rad(float(q.get_slice(":", 1))); var eixo := Node3D.new(); sv.add_child(eixo)
		var m: Node3D = (load("res://modelos/marcos/%s.glb" % id) as PackedScene).instantiate(); eixo.add_child(m); Visual.veste(m); var cx := AABB(); var tem := false
		for g in m.find_children("*", "GeometryInstance3D", true, false):
			var b: AABB = g.global_transform * g.get_aabb(); cx = cx.merge(b) if tem else b; tem = true
		var meio := cx.get_center(); m.position -= Vector3(meio.x, 0, meio.z); var r := 0.0
		for g in m.find_children("*", "MeshInstance3D", true, false):
			for f in g.mesh.get_surface_count():
				var pts: PackedVector3Array = g.mesh.surface_get_arrays(f)[Mesh.ARRAY_VERTEX]
				for i in range(0, pts.size(), 7): var v: Vector3 = g.global_transform * pts[i]; r = maxf(r, Vector2(v.x, v.z).length())
		var base := MeshInstance3D.new(); var ci := CylinderMesh.new(); ci.top_radius = r * 1.05; ci.bottom_radius = r * 1.09; ci.height = r * .07; ci.radial_segments = 128; ci.rings = 0; base.mesh = ci; base.position.y = -ci.height * .5 - .03
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#d9cfb8"); mt.roughness = .9; base.material_override = mt; eixo.add_child(base)
		var alto := cx.end.y; var t := tan(deg_to_rad(12.5)); var d := maxf(r * 1.09 / (t * 1.5), (alto * .48 + r * .2) / t) * 1.03 + r * .5; d = maxf(d, (alto * .457 + r * .214) / (t * .96) + r * 1.04); var olho := deg_to_rad(17.0); var mira := (alto * .956 - r * .36) * .5
		c.near = d * .05; c.far = d * 3.0; sol.directional_shadow_max_distance = d + r * 2.0; c.look_at_from_position(Vector3(0, mira + sin(olho) * d, -cos(olho) * d), Vector3(0, mira, 0))
		for i in n:
			eixo.rotation.y = TAU * i / n + PI - frente + .45
			for f in 4 if i == 0 else 1: await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBAF); if n > 1: im.shrink_x2()
			im.convert(Image.FORMAT_RGBA8); im.save_png("%s/%s_%02d.png" % [Jogo.args.saida, id, i])
		print("marco ", id, " altura ", snappedf(alto, .1), " raio ", snappedf(r, .1)); eixo.free()
