class_name Visual
## Materiais por nome, malhas de objetos e tema da interface.
static var _mat := {}
static var _malha := {}
const AZ := Color("#0f3f94")
const AM := Color("#ffd21a")
const VM := Color("#e0262c")
const VD := Color("#149a46")
const PAPEL := Color("#fff8e8")
## guardadas aqui: sem dono, a fonte era descartada na troca de cena e o texto virava blocos brancos
static var _ftit: Font; static var _ftex: Font
static func fonte_titulo() -> Font:
	if _ftit == null: _ftit = load("res://fontes/titulo.ttf")
	return _ftit
static func fonte_texto() -> Font:
	if _ftex == null: _ftex = load("res://fontes/texto.ttf")
	return _ftex
static func material(n: String) -> Material:
	if not _mat.has(n):
		var c := "res://materiais/%s.tres" % n
		_mat[n] = load(c) if ResourceLoader.exists(c) else null
		if n.begins_with("folha_") and _mat[n] and not Engine.is_editor_hint() and not Jogo.avancado(): _mat[n].shader = load("res://shaders/folha_leve.gdshader")
		ajusta_shader(_mat[n]); _alivia(_mat[n], n)
		_alta_definicao(_mat[n])
	return _mat[n]
## No celular, Baixa e Média usam shaders próprios, bem mais leves; Alta e Ultra usam os mesmos do computador.
const LEVES := ["pista", "fachada", "parede", "agua"]
static func leve() -> bool: return not Engine.is_editor_hint() and not Jogo.avancado() and int(Jogo.cfg.qualidade) < 2
static func ajusta_shader(m: Material) -> void:
	if not (m is ShaderMaterial) or m.shader == null or Engine.is_editor_hint(): return
	var b: String = m.shader.resource_path.get_file().get_basename().trim_suffix("_leve")
	if b in LEVES: var c := "res://shaders/%s%s.gdshader" % [b, "_leve" if leve() else ""]; if m.shader.resource_path != c: _solta(m, load(c))
## Troca o shader e larga as imagens que o novo não lê: sem isso elas ficariam na memória do aparelho sem uso.
static var _largou := {}
static func _solta(m: ShaderMaterial, sh: Shader) -> void:
	var tem := {}; for u in sh.get_shader_uniform_list(): tem[u.name] = true
	var g: Dictionary = _largou.get(m, {}); _largou[m] = g
	for u in m.shader.get_shader_uniform_list(): var v = m.get_shader_parameter(u.name); if v is Texture2D and v.resource_path != "" and not tem.has(u.name): g[u.name] = _orig.get(v, v.resource_path); m.set_shader_parameter(u.name, null)
	m.shader = sh
	for k in g.keys(): if tem.has(k): m.set_shader_parameter(k, load(g[k])); g.erase(k)
## No celular, Baixa e Média tiram dos materiais prontos o que pouco aparece numa tela pequena: verniz, contorno, luz por dentro e sombra de sulco. A Baixa tira também o relevo.
## São menos leituras de imagem por ponto, menos memória e menos shaders para montar na primeira corrida. O que saiu fica anotado e volta quando a qualidade sobe. O Quackbo não muda.
const EXTRAS := ["ao_enabled", "clearcoat_enabled", "rim_enabled", "subsurf_scatter_enabled", "backlight_enabled"]
static var _cheio := {}
static func _alivia(m: Material, n: String) -> void:
	if m == null or Engine.is_editor_hint() or Jogo.avancado() or n == "quackbo": return
	if not _cheio.has(n):
		var g := {}; _cheio[n] = g
		if m is StandardMaterial3D:
			for p in EXTRAS + ["normal_enabled", "roughness", "texture_filter"]: g[p] = m.get(p)
			for p in ["normal_texture", "roughness_texture", "ao_texture"]: g[p] = m.get(p).resource_path if m.get(p) else ""
	var g: Dictionary = _cheio[n]; var l := leve()
	if m is StandardMaterial3D:
		var relevo: bool = g.normal_enabled and (not l or int(Jogo.cfg.qualidade) > 0)
		for p: String in EXTRAS: m.set(p, g[p] and not l)
		m.normal_enabled = relevo; m.normal_texture = _de(g.normal_texture) if relevo else null; m.roughness_texture = null if l else _de(g.roughness_texture); m.ao_texture = null if l else _de(g.ao_texture)
		m.roughness = g.roughness * (float(m.get_meta("rug", 1.0)) if l and g.roughness_texture != "" else 1.0); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if l and g.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC else g.texture_filter
static func _de(c: String) -> Texture2D: return load(c) if c != "" else null
## Troca as texturas de 1K pelo conjunto HD (2K/4K) nas qualidades Alta e Ultra.
static var _orig := {}
static func hd() -> bool: return Engine.is_editor_hint() or int(Jogo.cfg.qualidade) >= 2
static func _versao(t: Texture2D) -> Texture2D:
	var p: String = _orig.get(t, t.resource_path)
	if not p.begins_with("res://texturas/"): return t
	var a := "res://texturas/hd/" + p.get_file().get_basename() + ".webp"; var r: Texture2D = load(a) if hd() and ResourceLoader.exists(a) else load(p)
	_orig[r] = p
	return r
static func _alta_definicao(m: Material) -> void:
	if m is StandardMaterial3D:
		for k in ["albedo_texture", "normal_texture", "roughness_texture"]:
			if m.get(k): m.set(k, _versao(m.get(k)))
	elif m is ShaderMaterial:
		for u in m.shader.get_shader_uniform_list():
			var v = m.get_shader_parameter(u.name)
			if v is Texture2D: m.set_shader_parameter(u.name, _versao(v))
## Abre um material e as imagens dele sem mexer em nada do que está na tela: pode ser chamada de outra linha de execução. Enquanto alguém guardar a lista que volta, usar o material não lê mais nada do disco.
static func aquece(n: String) -> Array:
	var c := "res://materiais/%s.tres" % n; if not ResourceLoader.exists(c): return []
	var l := [load(c)]; if not hd(): return l
	for d: String in ResourceLoader.get_dependencies(c):      # pelo arquivo, e não pelo shader: perguntar ao shader para tudo até a linha principal atender
		var x := d.get_slice("::", d.get_slice_count("::") - 1); var a := "res://texturas/hd/" + x.get_file().get_basename() + ".webp"; if x.begins_with("res://texturas/") and ResourceLoader.exists(a): l.append(load(a))
	return l
static func troca_qualidade() -> void:
	for k in _mat:
		if _mat[k]: ajusta_shader(_mat[k]); _alivia(_mat[k], k); _alta_definicao(_mat[k])
	_orig = _orig.duplicate()
static func veste(no: Node, trocas := {}) -> void:
	if no is MeshInstance3D and no.mesh:
		var m: Mesh = no.mesh
		for i in m.get_surface_count():
			var a := m.surface_get_material(i)
			if a == null: continue
			var nm: String = a.resource_name
			if trocas.has(nm): no.set_surface_override_material(i, trocas[nm]); continue
			var b := material(nm)
			if b: m.surface_set_material(i, b); b.resource_name = nm
	for f in no.get_children(): veste(f, trocas)
static func malha(n: String) -> Mesh:
	if not _malha.has(n):
		var c: Node = (load("res://modelos/%s.glb" % n) as PackedScene).instantiate()
		veste(c)
		_malha[n] = _acha(c); c.free()
	return _malha[n]
static func _acha(n: Node) -> Mesh:
	if n is MeshInstance3D: return n.mesh
	for f in n.get_children():
		var m := _acha(f)
		if m: return m
	return null
static func caixa(cor: Color, raio := 10, borda := Color.TRANSPARENT, larg := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = cor; s.set_corner_radius_all(raio); s.border_color = borda; s.set_border_width_all(larg); s.anti_aliasing_size = 0.8
	s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 8; s.content_margin_bottom = 8
	return s
static func tema() -> Theme:
	var t := Theme.new(); t.default_font = fonte_texto(); t.default_font_size = 20
	for e in [["normal", PAPEL, 0], ["hover", AM, 0], ["pressed", Color("#f2b900"), 0], ["disabled", Color(1, 1, 1, .35), 0]]:
		t.set_stylebox(e[0], "Button", caixa(e[1], 9))
	t.set_stylebox("focus", "Button", caixa(AM, 9, Color.WHITE, 3))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, "Button", Color("#10254f"))
	t.set_font("font", "Button", fonte_titulo()); t.set_font_size("font_size", "Button", 24)
	return t
static func rotulo(txt: String, tam: int, cor := Color.WHITE, titulo := false, contorno := 0) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", cor)
	l.add_theme_font_override("font", fonte_titulo() if titulo else fonte_texto())
	if contorno > 0: l.add_theme_constant_override("outline_size", contorno); l.add_theme_color_override("font_outline_color", Color("#0b1c40"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
