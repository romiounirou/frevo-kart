extends Node3D
## Procura fresta e parede faltando nos monumentos: pinta de verde a face certa de cada parede e de vermelho o avesso. Vermelho à vista é buraco, porque no jogo o avesso não se desenha.
## testes/avesso.tscn -- --saida=pasta [--so=justica,penha] [--teto=.4] [--conta]   (o teto é em milésimos do que se vê, da rua e de frente; --conta diz em que ponto do modelo e guarda a pior vista)
## --lista=arquivo.json escreve os triângulos vistos por trás, para tools/20_frestas.py dar a eles o outro lado. --cru lê os modelos do disco, sem esperar a importação; um arquivo de fora: --glb=/caminho/x.glb; --olha=x:y:z:ax:ay:az:fov tira só uma foto, de onde se quiser
const CERTA := "shader_type spatial; render_mode unshaded, cull_back, shadows_disabled, fog_disabled; void fragment(){ ALBEDO = vec3(0.0, .12 + .5 * max(dot(NORMAL, VIEW), 0.0), .1); }"
## O avesso é pintado um tico mais longe: chapa feita de duas faces coladas não é fresta.
const AVESSO := "shader_type spatial; render_mode unshaded, cull_front, shadows_disabled, fog_disabled, skip_vertex_transform; void vertex(){ VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 1.0006; VERTEX += normalize(VERTEX) * .03; } void fragment(){ ALBEDO = vec3(1.0, 0.0, 0.0); }"
const DUPLA := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled; void fragment(){ ALBEDO = vec3(0.0, .1, .45); }"
func _ready() -> void:
	var a := Jogo.args; var saida := String(a.get("saida", ".")); var so := String(a.get("so", "")).split(",", false); var ids := []; var solto := String(a.get("glb", "")); var ruins := 0; var lista = {} if a.has("lista") else null; var marcos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/marcos.json"))
	if solto != "": ids = [solto.get_file().trim_suffix(".glb")]
	else:
		for f in DirAccess.get_files_at("res://modelos/marcos"): if f.ends_with(".glb"): ids.append(f.trim_suffix(".glb"))
	var am := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.5, 0, 0); am.environment = e; add_child(am)
	var m1 := ShaderMaterial.new(); m1.shader = Shader.new(); m1.shader.code = CERTA; var m3 := ShaderMaterial.new(); m3.shader = Shader.new(); m3.shader.code = AVESSO; m1.next_pass = m3; var m2 := ShaderMaterial.new(); m2.shader = Shader.new(); m2.shader.code = DUPLA
	var cam := Camera3D.new(); cam.fov = 30.0; cam.far = 2500.0; add_child(cam); cam.make_current()
	var jan := get_viewport(); jan.msaa_3d = Viewport.MSAA_DISABLED; jan.use_taa = false; jan.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; jan.scaling_3d_scale = 1.0
	for id: String in ids:
		if so.size() and not id in so: continue
		var n: Node3D
		if solto != "" or a.has("cru"): var gd := GLTFDocument.new(); var gs := GLTFState.new(); gd.append_from_file(solto if solto != "" else "res://modelos/marcos/%s.glb" % id, gs); n = gd.generate_scene(gs)
		else: n = (load("res://modelos/marcos/%s.glb" % id) as PackedScene).instantiate()
		add_child(n); Visual.veste(n); var cx := AABB(); var tem := false
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			var b: AABB = g.global_transform * g.get_aabb(); cx = cx.merge(b) if tem else b; tem = true; g.lod_bias = 100.0
			if g is MeshInstance3D:
				var mi := g as MeshInstance3D
				for s in mi.mesh.get_surface_count():
					var mt := mi.get_active_material(s); var dupla := (mt is BaseMaterial3D and (mt as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED) or (mt is ShaderMaterial and "cull_disabled" in (mt as ShaderMaterial).shader.code); mi.set_surface_override_material(s, m2 if dupla else m1)
				mi.material_override = null
		if a.has("olha"):      # uma foto só, de onde se quiser, para o livro e a página
			var v := String(a.olha).split_floats(":"); cam.fov = v[6]; cam.near = .3; cam.position = Vector3(v[0], v[1], v[2]); cam.look_at(Vector3(v[3], v[4], v[5]))
			for q in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/olha_%s.png" % [saida, id]); print("caixa de ", id, " ", cx); n.queue_free(); await get_tree().process_frame; continue
		var tri := []
		for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): var tm := g.mesh.generate_triangle_mesh(); tri.append([tm, g.global_transform, tm.get_faces()])
		var c := cx.get_center(); var meia := Vector2(cx.size.x, cx.size.z).length() * .5; var txt := ""; var mau := false; var chao := maxf(cx.position.y, 0.0); var vistas := {"perto": [], "rua": [], "frente": [], "alto": []}; var voltas := int(a.get("voltas", "12"))
		for i in voltas:
			var an := i * TAU / voltas + .1; var t := tan(deg_to_rad(15.0)); var asp := get_viewport().get_visible_rect().size.aspect(); vistas.rua.append([Vector3(c.x + sin(an) * (meia + 9.0), chao + 2.0, c.z + cos(an) * (meia + 9.0)), Vector3(c.x, minf(cx.end.y * .45, 14.0), c.z), 70.0, .3, "lado %d" % int(rad_to_deg(an))])
			for el: float in [.05, .5]:
				var u := Vector3(sin(an) * cos(el), sin(el), cos(an) * cos(el)); var d := 0.0; var b := Basis.looking_at(-u)
				for k in 8: var q := cx.get_endpoint(k) - c; d = maxf(d, q.dot(b.z) + maxf(absf(q.dot(b.x)) / (t * asp), absf(q.dot(b.y)) / t))
				vistas["frente" if el < .3 else "alto"].append([c + u * d * 1.02, c, 30.0, maxf(.5, d - meia * 1.3 - cx.size.y), "lado %d" % int(rad_to_deg(an))])
		var ps := []      # o contorno, para andar em volta dele a sete metros da parede
		if marcos.has(id) and marcos[id].has("p"):
			for l: Array in marcos[id].p:
				var po := PackedVector2Array()
				for k in range(0, l.size(), 2): po.append(Vector2(l[k], l[k + 1]))
				ps.append(po)
		for po: PackedVector2Array in ps:
			var anda := 5.0      # um ponto de vista a cada dez metros de contorno, mesmo que ele seja feito de pedacinhos
			for k in po.size():
				var p0 := po[k]; var p1 := po[(k + 1) % po.size()]; var l := p0.distance_to(p1)
				var fo := (p1 - p0).orthogonal().normalized(); fo *= -1.0 if Geometry2D.is_point_in_polygon((p0 + p1) * .5 + fo * .3, po) else 1.0; anda += l
				while anda >= 10.0:
					anda -= 10.0; var m := p1.lerp(p0, minf(1.0, anda / maxf(l, .01))); var v := m + fo * 7.0; var livre := true
					for o: PackedVector2Array in ps:
						if Geometry2D.is_point_in_polygon(v, o): livre = false
						for z in o.size(): if Geometry2D.get_closest_point_to_segment(v, o[z], o[(z + 1) % o.size()]).distance_to(v) < 3.0: livre = false
					if livre: vistas.perto.append([Vector3(v.x, chao + 1.8, v.y), Vector3(m.x, chao + 5.0, m.y), 85.0, .2, "parede em (%.0f, %.0f)" % [m.x, m.y]])
		for jeito: String in vistas:      # de perto e da rua: na altura de quem dirige, olhando para cima; de frente e do alto, de longe
			var pior := 0; var soma := 0; var visto := 0; var foto: Image; var onde := ""; var pontos := ""
			for vi: Array in vistas[jeito]:
				cam.fov = vi[2]; cam.near = vi[3]; cam.position = vi[0]; cam.look_at(vi[1])
				for q in 2: await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image(); var so_r := im.duplicate() as Image; so_r.convert(Image.FORMAT_R8); var dd := so_r.get_data(); var k := dd.count(255); var ve := dd.count(0); var cel := {}; var w := im.get_width(); var es := get_viewport().get_visible_rect().size / Vector2(im.get_size())
				if k > ve: continue      # a câmera caiu dentro de alguma peça
				soma += k; visto += ve; if k == 0: continue
				var verm := PackedInt32Array(); var j := dd.find(255)
				while j >= 0: verm.append(j); var ja: Array = cel.get_or_add(Vector2i(j % w / 48, j / w / 48), [0, j % w, j / w]); ja[0] += 1; j = dd.find(255, j + 1)
				if lista != null: for h in range(0, verm.size(), 1 + verm.size() / 300): var r := _raio(cam, Vector2(verm[h] % w, verm[h] / w), es, tri); if r.size(): lista.get_or_add(id, {})[Vector3i((r[2] as Vector3) * 200.0)] = r[3]
				if k > pior:
					pior = k; foto = im; onde = vi[4]; pontos = ""; var cs := cel.values(); cs.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
					for ce: Array in cs.slice(0, 5): var r := _raio(cam, Vector2(ce[1], ce[2]), es, tri); if r.size(): var h: Vector3 = r[0]; var nn: Vector3 = r[1]; pontos += "  %d em (%.1f, %.1f, %.1f) virado para (%.1f, %.1f, %.1f)" % [ce[0], h.x, h.y, h.z, nn.x, nn.y, nn.z]
			var parte := soma * 1000.0 / maxf(visto, 1.0); txt += "  %s %.2f (%d)" % [jeito, parte, (vistas[jeito] as Array).size()]
			if parte > float(a.get("teto", ".4")) and jeito != "alto": mau = true
			if a.has("conta") and pior > 30: print("    ", jeito, ", ", onde, pontos); foto.save_png("%s/avesso_%s_%s.png" % [saida, id, jeito])
		ruins += int(mau); print("%-26s avesso à vista, em milésimos: %s%s" % [id, txt, "  <<<" if mau else ""])
		n.queue_free(); await get_tree().process_frame
	if lista != null:
		var t := {}; for id: String in lista: t[id] = lista[id].values().map(func(q: PackedVector3Array) -> Array: return [q[0].x, q[0].y, q[0].z, q[1].x, q[1].y, q[1].z, q[2].x, q[2].y, q[2].z])
		var f := FileAccess.open(String(a.lista), FileAccess.WRITE); f.store_string(JSON.stringify(t)); f.close()
	print("AVESSO: ", "PASSOU" if ruins == 0 else "%d MONUMENTOS COM FRESTA" % ruins); Jogo.sai()
## O primeiro triângulo atrás de um ponto da imagem: lugar, para onde vira, meio dele e os três cantos.
func _raio(cam: Camera3D, p: Vector2, es: Vector2, tri: Array) -> Array:
	var po := (p + Vector2(.5, .5)) * es; var de := cam.project_ray_origin(po); var di := cam.project_ray_normal(po); var perto := 1e9; var r := []
	for q: Array in tri:
		var ti: Transform3D = (q[1] as Transform3D).affine_inverse(); var hit: Dictionary = (q[0] as TriangleMesh).intersect_ray(ti * de, (ti.basis * di).normalized())
		if hit:
			var ho: Vector3 = (q[1] as Transform3D) * (hit.position as Vector3)
			if ho.distance_to(de) < perto: perto = ho.distance_to(de); var fs: PackedVector3Array = q[2]; var i := int(hit.face_index) * 3; r = [ho, hit.normal, (fs[i] + fs[i + 1] + fs[i + 2]) / 3.0, fs.slice(i, i + 3)]
	return r
