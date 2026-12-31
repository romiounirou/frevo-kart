extends Node3D
## Matéria-prima do ícone do aplicativo, com o fundo transparente: --cena=derrapa|pneu --saida=pasta [--lado=1920] [--quem=passista] [--tomadas="nome:az,alt,dist,fov,olha_x,olha_y,inclina,volante,gira;..."]
## Quem junta tudo e escreve os arquivos de cada loja é tools/icone.py.
const CORES := [Color("#e0262c"), Color("#ffc814"), Color("#1f8fe0"), Color("#16a04a")]
var sv: SubViewport; var cam: Camera3D; var env: Environment; var _vi := false
func _ready() -> void:
	var a: Dictionary = Jogo.args; var z := int(a.get("lado", "1920"))
	sv = SubViewport.new(); sv.size = Vector2i(z, z); sv.transparent_bg = true; sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.positional_shadow_atlas_size = 4096; sv.mesh_lod_threshold = 0.0; add_child(sv)
	RenderingServer.directional_shadow_atlas_set_size(8192 if z > 1500 else 4096, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0, 0); env.sky = _estudio(); env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_energy = .42; env.background_energy_multiplier = .7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0; env.tonemap_exposure = float(a.get("luz", "1.0")); env.ssao_enabled = true; env.ssao_radius = .35; env.ssao_intensity = 2.2; env.ssil_enabled = true; env.ssil_intensity = .8
	var w := WorldEnvironment.new(); w.environment = env; sv.add_child(w); cam = Camera3D.new(); cam.near = .05; sv.add_child(cam)
	if a.get("cena", "derrapa") == "pneu": await _pneu()
	else: await _derrapa()
	get_tree().quit()
## Estúdio de mentira: céu azul, chão quente e três janelas de luz, que viram o brilho da lataria.
func _estudio() -> Sky:
	var W := 512; var H := 256; var im := Image.create(W, H, false, Image.FORMAT_RGBF); var jan := [[.36, .22, .08, .09, Color(5, 4.7, 4.2)], [.80, .30, .04, .18, Color(1.6, 3.0, 5.6)], [.10, .34, .035, .16, Color(5.6, 3.0, 1.3)]]
	for y in H:
		var v := float(y) / H; var c := Color(.10, .22, .52).lerp(Color(.62, .62, .66), smoothstep(.0, .5, v)) if v < .5 else Color(.36, .25, .20).lerp(Color(.05, .05, .08), smoothstep(.5, .72, v))
		for x in W:
			var u := float(x) / W; var k := c
			for j: Array in jan: var dx: float = absf(fposmod(u - float(j[0]) + .5, 1.0) - .5) / float(j[2]); var dy: float = absf(v - float(j[1])) / float(j[3]); k = k.lerp(j[4], smoothstep(1.0, .72, maxf(dx, dy)))
			im.set_pixel(x, y, k)
	var p := PanoramaSkyMaterial.new(); p.panorama = ImageTexture.create_from_image(im); var s := Sky.new(); s.sky_material = p; s.radiance_size = Sky.RADIANCE_SIZE_512; return s
func _sol(g: Vector3, e: float, c: Color, sombra := false) -> void:
	var l := DirectionalLight3D.new(); l.rotation_degrees = g; l.light_energy = e; l.light_color = c; l.shadow_enabled = sombra; l.light_angular_distance = 2.5; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 9.0; l.shadow_bias = .02; l.shadow_normal_bias = .6; l.light_specular = .7; sv.add_child(l)
func _foto(n: String) -> void:
	for f in 3 if _vi else 5: await RenderingServer.frame_post_draw      # os primeiros quadros montam o reflexo do estúdio
	_vi = true; sv.get_texture().get_image().save_png("%s/%s.png" % [Jogo.args.saida, n])
func _mat(c: Color, r := .5, m := 0.0) -> StandardMaterial3D: var x := StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r; x.metallic = m; return x

func _derrapa() -> void:
	var quem: String = Jogo.args.get("quem", "passista"); var eixo := Node3D.new(); sv.add_child(eixo); var k: Node3D = (load("res://modelos/kart_%s.glb" % quem) as PackedScene).instantiate(); Visual.veste(k); eixo.add_child(k); var g := Gesto.new(k, quem)
	_sol(Vector3(-36, 210, 0), 1.25, Color(1, .95, .86), true); _sol(Vector3(-14, 20, 0), 1.5, Color(.42, .70, 1)); _sol(Vector3(-22, 325, 0), 1.7, Color(1, .68, .34))
	var fum := Node3D.new(); sv.add_child(fum); var chao := _chao(); sv.add_child(chao)
	for t in String(Jogo.args.get("tomadas", "a:34,3,2.2,78,-.10,.695,-10,-.7,0,-9")).split(";"):
		var n := t.get_slice(":", 0); var v := Array(t.get_slice(":", 1).split(",")).map(func(x): return float(x)); var inc := deg_to_rad(v[6]); var gira := deg_to_rad(v[8])
		g.anima(0.0, v[7], Vector3(0, -v[7] * .10, v[7] * .10), Vector3(-.02, deg_to_rad(v[0]) * .42 + gira * .3, -v[7] * .10)); (k.find_child("cabeca", true, false) as Node3D).scale = Vector3.ONE * float(Jogo.args.get("cabeca", "1.42")); for r in ["roda_fe", "roda_fd"]: (k.find_child(r, true, false) as Node3D).rotation = Vector3(.4, v[7] * .62, 0)
		# inclina em torno das rodas de fora, que ficam no chão
		var lado := -signf(inc) if inc != 0.0 else 1.0; var piv := Vector3(.78 * -lado, 0, 0); k.transform = Transform3D(Basis(), piv) * Transform3D(Basis(Vector3.BACK, inc), Vector3.ZERO) * Transform3D(Basis(), -piv); eixo.rotation.y = gira
		var az := deg_to_rad(v[0]); var al := deg_to_rad(v[1]); var alvo := Vector3(v[4], v[5], 0); cam.fov = v[3]; cam.look_at_from_position(alvo + Vector3(-sin(az) * cos(al), sin(al), -cos(az) * cos(al)) * v[2], alvo)
		cam.rotate_object_local(Vector3.BACK, deg_to_rad(float(v[9]) if v.size() > 9 else 0.0))
		for f in fum.get_children(): f.free()
		_fumaca(fum, eixo.transform * k.transform)
		chao.visible = false; fum.visible = false; await _foto(n + "_kart")
		var pts := {}      # onde cada parte caiu na foto: a sombrinha e as faíscas são desenhadas depois, por cima
		for r in ["roda_fe", "roda_fd", "roda_te", "roda_td", "cabeca"]: var q: Vector3 = (k.find_child(r, true, false) as Node3D).global_position; pts[r] = [cam.unproject_position(q).x / sv.size.x, cam.unproject_position(q).y / sv.size.y, cam.unproject_position(Vector3(q.x, 0, q.z)).x / sv.size.x, cam.unproject_position(Vector3(q.x, 0, q.z)).y / sv.size.y, cam.global_position.distance_to(q)]
		var fj := FileAccess.open("%s/%s.json" % [Jogo.args.saida, n], FileAccess.WRITE); fj.store_string(JSON.stringify(pts)); fj.close()
		if Jogo.args.has("so_kart"): continue
		fum.visible = true; await _foto(n + "_fumaca"); chao.visible = true; fum.visible = false; await _foto(n + "_chao")
func _chao() -> Node3D:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(30, 30); m.mesh = p; var x := StandardMaterial3D.new(); x.albedo_texture = load("res://texturas/asfalto_cor.png"); x.albedo_color = Color(.55, .62, .95); x.normal_enabled = true; x.normal_texture = load("res://texturas/asfalto_nor.png"); x.roughness = .9; x.uv1_scale = Vector3(14, 14, 1); m.material_override = x; return m
## Nuvem de derrapagem: bolas que crescem conforme se afastam das rodas de trás.
func _fumaca(pai: Node3D, t: Transform3D) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7; var mt := _mat(Color(.80, .84, .93), 1.0); mt.emission_enabled = true; mt.emission = Color(.20, .27, .50); mt.emission_energy_multiplier = .42
	var bola := func(c: Vector3, ra: float) -> void: var s := MeshInstance3D.new(); var e := SphereMesh.new(); e.radius = ra; e.height = ra * 2.0; e.radial_segments = 40; e.rings = 20; s.mesh = e; s.material_override = mt; pai.add_child(s); s.position = c
	for roda in [Vector3(-.67, 0, .95), Vector3(.67, 0, .95)]:
		for i in 26:
			var f := i / 25.0; var ra := lerpf(.12, .46, pow(f, .8)) * r.randf_range(.72, 1.1); var b: Vector3 = t * roda; b.y = 0.0; var c := b + Vector3(r.randf_range(-.55, .20) * f * 1.6 - f * .55, ra * .62 + r.randf_range(0, .55) * f, f * 1.5 + r.randf_range(-.12, .12)); bola.call(c, ra)
			for q in 9: var d := Vector3(r.randfn(), r.randfn() * .8 + .35, r.randfn()).normalized(); bola.call(c + d * ra * .80, ra * r.randf_range(.26, .50))      # gomos menores em volta: vira nuvem, e não bola de bilhar

func _pneu() -> void:
	_sol(Vector3(-40, 232, 0), 1.5, Color(1, .95, .86), true); _sol(Vector3(-12, 60, 0), 1.3, Color(.45, .72, 1)); _sol(Vector3(-24, 318, 0), 1.3, Color(1, .72, .4))
	var k: Node3D = (load("res://modelos/kart_passista.glb") as PackedScene).instantiate(); Visual.veste(k); var r: MeshInstance3D = k.find_child("roda_te", true, false); r.get_parent().remove_child(r); r.owner = null; k.free(); var gr := Node3D.new(); sv.add_child(gr); gr.add_child(r); r.position = Vector3.ZERO; r.rotation = Vector3.ZERO; var bx := r.get_aabb(); print("pneu ", bx)
	var cal := _calota(bx.size.y * .5 * float(Jogo.args.get("calota", ".76"))); gr.add_child(cal); cal.position.x = bx.position.x - .004
	for t in String(Jogo.args.get("tomadas", "p:-20,6,1.05,46,11")).split(";"):
		var n := t.get_slice(":", 0); var v := Array(t.get_slice(":", 1).split(",")).map(func(x): return float(x)); gr.rotation.x = deg_to_rad(v[4]); var az := deg_to_rad(90.0 + v[0]); cam.fov = v[3]; cam.look_at_from_position(Vector3(-sin(az) * cos(deg_to_rad(v[1])), sin(deg_to_rad(v[1])), -cos(az) * cos(deg_to_rad(v[1]))) * v[2], Vector3.ZERO); await _foto(n + "_pneu")
## Calota em forma de sombrinha de frevo: oito gomos abaulados, varetas douradas e a ponta no meio.
func _calota(R: float) -> Node3D:
	var pai := Node3D.new(); var N := 24; var A := 12
	for g in 8:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var P := []
		for i in A + 1:
			for j in N + 1:
				var a := (g + float(i) / A) * TAU / 8.0; var f := float(j) / N; var gomo := sin(float(i) / A * PI); var ra := R * f * (1.0 - .085 * gomo * f); P.append(Vector3(-(1.0 - f * f) * R * .26 - gomo * f * R * .045, sin(a) * ra, cos(a) * ra))
		for i in A:
			for j in N: var o := i * (N + 1) + j; for q in [o, o + 1, o + N + 1, o + 1, o + N + 2, o + N + 1]: st.add_vertex(P[q])
		st.index(); st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); var mt := _mat(CORES[g % 4], .32); mt.clearcoat_enabled = true; mt.clearcoat = .8; mt.clearcoat_roughness = .12; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = mt; pai.add_child(m)
		var ouro := _mat(Color(1, .76, .22), .24, .95); var a0 := g * TAU / 8.0
		for j in N: var f0 := float(j) / N; var f1 := float(j + 1) / N; var p0 := Vector3(-(1.0 - f0 * f0) * R * .26 - .004, sin(a0) * R * f0, cos(a0) * R * f0); var p1 := Vector3(-(1.0 - f1 * f1) * R * .26 - .004, sin(a0) * R * f1, cos(a0) * R * f1); var h := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = R * .017; c.height = (p1 - p0).length() + R * .034; h.mesh = c; h.material_override = ouro; h.transform = Transform3D(Basis(Quaternion(Vector3.UP, (p1 - p0).normalized())), (p0 + p1) * .5); pai.add_child(h)
		var b := MeshInstance3D.new(); var sb := SphereMesh.new(); sb.radius = R * .034; sb.height = R * .068; b.mesh = sb; b.material_override = ouro; b.position = Vector3(-.004, sin(a0) * R, cos(a0) * R); pai.add_child(b)
	var p := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = R * .115; sp.height = R * .23; p.mesh = sp; p.material_override = _mat(Color(1, .76, .22), .2, .95); p.position.x = -R * .28; pai.add_child(p); return pai
