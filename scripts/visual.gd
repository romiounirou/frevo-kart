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
		ajusta_shader(_mat[n])
		_alta_definicao(_mat[n])
	return _mat[n]
## No celular, Baixa e Média usam shaders próprios, bem mais leves; Alta e Ultra usam os mesmos do computador.
const LEVES := ["pista", "fachada", "parede", "agua"]
static func leve() -> bool: return not Engine.is_editor_hint() and not Jogo.avancado() and int(Jogo.cfg.qualidade) < 2
static func ajusta_shader(m: Material) -> void:
	if not (m is ShaderMaterial) or m.shader == null or Engine.is_editor_hint(): return
	var b: String = m.shader.resource_path.get_file().get_basename().trim_suffix("_leve")
	if b in LEVES: var c := "res://shaders/%s%s.gdshader" % [b, "_leve" if leve() else ""]; if m.shader.resource_path != c: m.shader = load(c)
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
static func troca_qualidade() -> void:
	for k in _mat:
		if _mat[k]: ajusta_shader(_mat[k]); _alta_definicao(_mat[k])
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
