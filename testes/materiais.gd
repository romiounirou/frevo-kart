extends Node
## Guarda em materiais/codigo/ um exemplar, sem imagens, de cada jeito de material que o jogo usa: os de materiais/, os que só nascem em código (fumaça, faísca, balão, poça…),
## os provisórios que vêm nos modelos e cada shader. O nome do arquivo sai do conteúdo, para só mudar o que mudou.
## O exportador só leva prontos os shaders dos materiais que encontra em arquivo; sem isto, o celular monta os outros na primeira corrida, com a tela travada.
## Onde não há shaders prontos (no Mac), Jogo.monta_shaders() abre estes arquivos um por um na primeira vez.
## Rode com cada desenhista; o segundo junta o que achar ao que o primeiro gravou:
## godot --headless --rendering-method forward_plus res://testes/materiais.tscn -- --do_zero ; godot --headless --rendering-method mobile res://testes/materiais.tscn -- --movel --toque
## Com --confere não grava: diz se falta algum.
const PASTA := "res://materiais/codigo/"
const CENAS := [["menu", ""], ["rapida", "olinda"], ["rapida", "via_mangue"], ["batalha", "recife_antigo"], ["livre", "treze_maio"], ["rapida", "santo_amaro"], ["rapida", "novo_cais"], ["rapida", "ladeira_se"], ["rapida", "rua"], ["livre", "cidade"]]
var _achei := {}      # chave -> material
func chave(m: Material) -> String:
	if m is ShaderMaterial: return "shader:" + (m.shader.resource_path if m.shader and m.shader.resource_path != "" else m.shader.code.md5_text() if m.shader else "")
	var r := PackedStringArray([m.get_class()]); var novo: Object = ClassDB.instantiate(m.get_class())
	for p in m.get_property_list():
		if not (p.usage & PROPERTY_USAGE_STORAGE) or p.name in ["resource_name", "resource_local_to_scene", "render_priority", "script"]: continue
		var v: Variant = m.get(p.name)
		if p.type in [TYPE_BOOL, TYPE_INT]:
			if v != novo.get(p.name): r.append("%s=%s" % [p.name, v])
		elif p.type == TYPE_OBJECT and m is ParticleProcessMaterial and v != null: r.append(p.name)
	if m is ParticleProcessMaterial: r.append("sub" if m.sub_emitter_mode else "")
	return "|".join(r)
func _pega(m: Material) -> void:
	if m == null: return
	if m.next_pass: _pega(m.next_pass)
	var aliviado: bool = m is BaseMaterial3D and Visual.leve() and Visual._mat.values().has(m)      # no celular, a versão leve só existe em código
	if m.resource_path != "" and not m.resource_path.begins_with("local://") and not aliviado: return      # já está num arquivo do jogo
	var c := chave(m); if not _achei.has(c): _achei[c] = _limpa(m)      # cópia na hora: o material do jogo muda com a qualidade, e o guardado mudava junto
func _malha(x: Mesh) -> void: if x: for i in x.get_surface_count(): _pega(x.surface_get_material(i))
## O texto no meio da rua (placas, nomes sobre os karts) usa um material que o motor cria por dentro: este é igual, para o shader sair pronto também.
func _letra(l: Label3D) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if l.shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH][l.alpha_cut]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if l.double_sided else BaseMaterial3D.CULL_BACK; m.vertex_color_is_srgb = true; m.vertex_color_use_as_albedo = true
	m.albedo_texture_msdf = l.font is FontFile and l.font.multichannel_signed_distance_field; m.no_depth_test = l.no_depth_test; m.fixed_size = l.fixed_size; m.texture_repeat = false; m.alpha_antialiasing_mode = l.alpha_antialiasing_mode; m.texture_filter = l.texture_filter
	if l.billboard: m.billboard_keep_scale = true; m.billboard_mode = l.billboard
	_pega(m)
func _varre(n: Node) -> void:
	if n is GeometryInstance3D: _pega(n.material_override); _pega(n.material_overlay)
	if n is MeshInstance3D: _malha(n.mesh); for i in n.get_surface_override_material_count(): _pega(n.get_surface_override_material(i))
	elif n is MultiMeshInstance3D and n.multimesh: _malha(n.multimesh.mesh)
	elif n is Label3D: _letra(n)
	elif n is GPUParticles3D: _pega(n.process_material); for i in n.draw_passes: _malha(n.get_draw_pass_mesh(i))
	elif n is CanvasItem: _pega(n.material)
	for f in n.get_children(true): _varre(f)
## Os modelos trazem materiais provisórios, que só guardam o nome do verdadeiro: o motor monta o shader deles ao abrir o arquivo.
func _modelos() -> void:
	for a in DirAccess.get_files_at("res://modelos"):
		if not a.ends_with(".glb"): continue
		var v: Node = (load("res://modelos/" + a) as PackedScene).instantiate()
		for g in v.find_children("*", "MeshInstance3D", true, false):
			if g.mesh: for i in g.mesh.get_surface_count(): var m: Material = g.mesh.surface_get_material(i); if m and "::" in m.resource_path and not _achei.has(chave(m)): _achei[chave(m)] = _limpa(m)
		v.free()
## Uma cópia só com o que muda o shader: nada de imagem gerada na hora, que encheria o arquivo.
func _limpa(m: Material) -> Material:
	if m is ShaderMaterial: var s := ShaderMaterial.new(); s.shader = m.shader; return s
	var n: Material = m.duplicate(); n.next_pass = null
	for p in n.get_property_list(): if p.type == TYPE_OBJECT and p.usage & PROPERTY_USAGE_STORAGE and n.get(p.name) is Texture2D and not (n is ParticleProcessMaterial): n.set(p.name, null)
	return n
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); var q0 := int(Jogo.cfg.qualidade)
	_modelos(); print("  modelos: %d materiais provisórios" % _achei.size())
	for q in ([0, 1, 3] if not Jogo.avancado() else [0, 3] if not A.has("q") else [int(A.q)]):
		Jogo.cfg.qualidade = q; Visual.troca_qualidade()      # sem isto, os materiais guardados ficavam no jeito da qualidade anterior, e a Média saía do pacote com dois faltando
		for f in DirAccess.get_files_at("res://materiais"): if f.ends_with(".tres"): _pega(Visual.material(f.get_basename()))
		for x: Array in CENAS:
			Jogo.args = {"auto": "1", "muda": "1"}; for k in ["movel", "toque"]: if A.has(k): Jogo.args[k] = "1"
			Jogo.modo = x[0] if x[0] != "menu" else "rapida"
			if x[0] == "menu": Jogo.ir_menu()
			else:
				if x[1] == "rua": Jogo.receita = TelaRua.por_nome("rua da aurora")
				if x[1] == "cidade": Jogo.lugar = CidadeAberta.lugar_de("rua da aurora")
				Jogo.pista = x[1]; Jogo.args["pista"] = x[1]; Jogo.ir_corrida()
			var c: Node = null; await get_tree().process_frame
			while c == null or Jogo._tela != null or (x[0] != "menu" and (c.get("karts") == null or c.karts.size() < 1)): await get_tree().process_frame; c = get_tree().current_scene
			for i in 240: await get_tree().process_frame
			_varre(get_tree().root); print("  %s %s, qualidade %d: %d materiais só de código até aqui" % [x[0], x[1], q, _achei.size()])
	Jogo.cfg.qualidade = q0; var nome := Label3D.new(); nome.font = Des.t(); nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _letra(nome); nome.free()      # o nome sobre o kart, na corrida em rede
	for a in DirAccess.get_files_at("res://shaders"):
		if a.ends_with(".gdshader"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + a); _pega(m)
	for a in DirAccess.get_files_at("res://materiais"):
		if a.ends_with(".tres"): var m: Material = ResourceLoader.load("res://materiais/" + a, "", ResourceLoader.CACHE_MODE_IGNORE); if not _achei.has(chave(m)): _achei[chave(m)] = _limpa(m)
	var tem := {}
	for a in DirAccess.get_files_at(PASTA): if a.ends_with(".tres"): tem[chave(load(PASTA + a))] = a
	var falta := _achei.keys().filter(func(k): return not tem.has(k))
	if A.has("confere"): for k in falta: print("  falta: ", k)
	if A.has("confere"): print("MATERIAIS: ", "PASSOU (%d)" % tem.size() if falta.is_empty() and _nomes_certos() else "FALHOU: %d fora da pasta; rode sem --confere" % falta.size()); get_tree().quit(); return
	DirAccess.make_dir_recursive_absolute(PASTA)
	if A.has("do_zero"): for k in tem: if not _achei.has(k): DirAccess.remove_absolute(PASTA + tem[k])
	if A.has("do_zero"): for k: String in tem: if _achei.has(k) and String(tem[k]).begins_with("cel_") != _de_celular(_achei[k]): DirAccess.remove_absolute(PASTA + tem[k]); falta.append(k)
	for k: String in falta: ResourceSaver.save(_achei[k], PASTA + ("cel_" if _de_celular(_achei[k]) else "") + _nome(_achei[k]) + "_" + k.md5_text().left(8) + ".tres")
	print("gravados: ", falta.size(), " novos; na pasta: ", DirAccess.get_files_at(PASTA).size()); print("MATERIAIS: ", "PASSOU" if _nomes_certos() else "FALHOU"); get_tree().quit()
## O nome de cada arquivo sai do que ele guarda: se não bate, o exemplar foi gravado no estado errado.
func _nomes_certos() -> bool:
	var ok := true
	for a in DirAccess.get_files_at(PASTA):
		if a.ends_with(".tres") and a.get_basename().right(8) != chave(ResourceLoader.load(PASTA + a, "", ResourceLoader.CACHE_MODE_IGNORE)).md5_text().left(8): ok = false; print("  nome não bate com o conteúdo: ", a)
	return ok
## O que só o desenhista do celular usa leva cel_ na frente: na primeira abertura, o computador pula esses (Jogo.monta_shaders).
func _de_celular(m: Material) -> bool: return not Jogo.avancado() or m is ShaderMaterial and m.shader.resource_path.contains("_leve")
func _nome(m: Material) -> String:
	if m is ShaderMaterial: return m.shader.resource_path.get_file().get_basename() if m.shader.resource_path != "" else "shader"
	return "particula" if m is ParticleProcessMaterial else "tela" if m is CanvasItemMaterial else "comum"
