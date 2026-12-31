class_name Efeitos extends Node3D
## Partículas e marcas de pneu da corrida: estouros reaproveitados de um conjunto fixo, sem criar nós durante a prova.
const FESTA := [Color("#e4262c"), Color("#ffd21a"), Color("#1f64d6"), Color("#1fa34a"), Color("#ffffff"), Color("#ff5fa2")]
## tipo: quantidade, vida, velocidade, abertura, gravidade, tamanho, forma (0 estrela, 1 papel, 2 folha, 3 gota, 4 fumaça, 5 brilho), cores, freio, luz própria, cresce
const TIPOS := {
	"caixa": [46, 1.1, 6.5, 85.0, -9.0, .16, 1, FESTA, 1.6, false, false], "moeda": [16, .55, 3.4, 80.0, -4.0, .15, 0, [Color("#ffe27a"), Color("#ffc21a")], 1.0, true, false],
	"batida": [18, .75, 5.0, 75.0, -7.0, .30, 0, [Color("#ffe14a"), Color("#ffffff"), Color("#ff8a2a")], 1.2, true, false], "faisca": [30, .42, 8.0, 55.0, -13.0, .06, 5, [Color("#ffd98a"), Color("#ff9a3a")], .4, true, false],
	"agua": [44, .8, 5.6, 42.0, -11.0, .13, 3, [Color(.80, .90, .96, .75), Color(.95, .98, 1, .85)], .5, false, false], "pouso": [20, .8, 3.2, 88.0, .4, .75, 4, [Color(.80, .74, .64, .42)], 2.6, false, true],
	"farinha": [40, 1.3, 5.5, 70.0, -1.2, .95, 4, [Color(1, .99, .95, .75)], 2.4, false, true], "fumo": [26, 1.1, 3.0, 80.0, .8, 1.1, 4, [Color(.30, .29, .30, .55), Color(.62, .60, .58, .45)], 2.0, false, true],
	"fogos": [120, 1.9, 13.0, 180.0, -5.0, .20, 5, FESTA, 2.2, true, false], "chegada": [150, 3.2, 10.5, 38.0, -4.2, .17, 1, FESTA, 1.8, false, false], "folhas": [12, 1.6, 3.0, 70.0, -2.2, .17, 2, [Color("#7a9a3a"), Color("#b59a4a"), Color("#5c7a2c")], 1.5, false, false],
	"caderno": [22, 1.8, 6.0, 80.0, -2.4, .24, 1, [Color("#ffffff"), Color("#eef3ff"), Color("#fff6d8"), Color("#dfe8fb")], 1.8, false, false],
	"petalas": [30, 1.7, 5.0, 86.0, -1.6, .15, 2, [Color("#ff9dbb"), Color("#ffd3df"), Color("#e2557f"), Color("#f3d469"), Color("#ffffff")], 1.7, false, false],
	"onda": [70, .6, 12.0, 90.0, 0.0, .55, 4, [Color(1, .86, .35, .55), Color(1, .55, .2, .5)], 2.0, true, true]}
var _pool := {}; var _vez := {}
var _marcas: MultiMesh; var _im := 0; const NM := 900
var claro := 1.0
static var _tex := {}
static func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://texturas/part_%s.png" % n)
	return _tex[n]
static func forma(i: int, tam: float, luz: bool, claro_ := 1.0) -> QuadMesh:
	if i == 4: return nuvem(tam, Color.WHITE, .55 if luz else 0.0)
	var q := QuadMesh.new(); q.size = Vector2.ONE * tam; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true
	if i == 5: m.albedo_texture = Som.bolinha()
	else: m.albedo_texture = _recorte(i)
	if luz: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if i == 5 else BaseMaterial3D.BLEND_MODE_MIX; m.albedo_color = Color(2.2, 2.2, 2.2)
	else: m.albedo_color = Color(claro_, claro_, claro_)
	q.material = m; return q
## Baforada iluminada pela cena (fumaça, poeira, névoa). No celular, a versão curta do material.
static func nuvem(tam: float, cor := Color.WHITE, brilho := 0.0, macio := .45) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2.ONE * tam * 1.5; var m := ShaderMaterial.new(); m.shader = load("res://shaders/fumaca%s.gdshader" % ("_leve" if Visual.leve() or not Jogo.avancado() else "")); m.set_shader_parameter("folha", tex("fumaca_viva")); m.set_shader_parameter("cor", cor); m.set_shader_parameter("brilho", brilho); m.set_shader_parameter("macio", macio); q.material = m; return q
static func _curva(P: Array) -> CurveTexture:
	var c := Curve.new(); c.max_value = 4.0
	for p in P: c.add_point(Vector2(p[0], p[1]))
	var ct := CurveTexture.new(); ct.curve = c; return ct
static func _rampa(P: Array) -> GradientTexture1D:
	var g := Gradient.new(); var o := PackedFloat32Array(); var c := PackedColorArray()
	for p in P: o.append(p[0]); c.append(p[1])
	g.offsets = o; g.colors = c; var gt := GradientTexture1D.new(); gt.gradient = g; return gt
## Rastros presos ao kart: pneu, vapor, gotas, torrões, faíscas, labareda e brasas. `n` já é a quantidade.
static func jato(t: String, n: int) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = maxi(n, 3); g.emitting = false; g.local_coords = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 9, 30)); g.randomness = .35; g.fixed_fps = 60 if Jogo.avancado() else 30
	var m := ParticleProcessMaterial.new(); m.angle_min = -180; m.angle_max = 180; m.anim_offset_max = 1.0; var W := Color.WHITE
	match t:
		"pneu":      # nasce fina no contato, engrossa e fica para trás subindo devagar
			g.lifetime = 1.5; m.direction = Vector3(0, .55, 1); m.spread = 32; m.initial_velocity_min = .5; m.initial_velocity_max = 2.2; m.inherit_velocity_ratio = .22; m.gravity = Vector3(0, .55, 0); m.damping_min = 1.4; m.damping_max = 2.6; m.scale_min = .7; m.scale_max = 1.35; m.angular_velocity_min = -28; m.angular_velocity_max = 28; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .09
			m.scale_curve = _curva([[0, .55], [.15, 1.45], [1, 3.4]]); m.color_ramp = _rampa([[0, Color(1, 1, 1, .0)], [.05, Color(1, 1, 1, .40)], [.35, Color(1, 1, 1, .23)], [1, Color(1, 1, 1, 0)]]); g.draw_pass_1 = nuvem(.62)
		"vapor":
			g.lifetime = 1.3; m.direction = Vector3(0, 1, .35); m.spread = 14; m.initial_velocity_min = .9; m.initial_velocity_max = 1.9; m.inherit_velocity_ratio = .5; m.gravity = Vector3(0, .9, 0); m.damping_min = .4; m.damping_max = 1.0; m.scale_min = .7; m.scale_max = 1.2; m.angular_velocity_min = -30; m.angular_velocity_max = 30
			m.scale_curve = _curva([[0, .5], [1, 2.8]]); m.color_ramp = _rampa([[0, Color(1, 1, 1, .0)], [.08, Color(1, 1, 1, .55)], [1, Color(1, 1, 1, 0)]]); g.draw_pass_1 = nuvem(.55)
		"gota":
			g.lifetime = .55; m.direction = Vector3(0, .75, 1); m.spread = 24; m.initial_velocity_min = 2.0; m.initial_velocity_max = 5.4; m.inherit_velocity_ratio = .3; m.gravity = Vector3(0, -11, 0); m.scale_min = .4; m.scale_max = 1.2; m.angle_min = 0; m.angle_max = 0; m.color_ramp = _rampa([[0, Color(.90, .95, 1, .55)], [.7, Color(.90, .95, 1, .4)], [1, Color(.9, .95, 1, 0)]]); g.draw_pass_1 = forma(3, .085, false, 1.0); _risco(g, .04, .20)
		"torrao":      # pedrinhas e torrões de terra que os pneus arrancam
			g.lifetime = .8; m.direction = Vector3(0, .9, 1); m.spread = 30; m.initial_velocity_min = 1.6; m.initial_velocity_max = 5.0; m.inherit_velocity_ratio = .35; m.gravity = Vector3(0, -10.5, 0); m.scale_min = .35; m.scale_max = 1.3; m.angular_velocity_min = -600; m.angular_velocity_max = 600; m.scale_curve = _curva([[0, 1], [.85, 1], [1, 0]])
			var b := BoxMesh.new(); b.size = Vector3(.034, .022, .030); var mt := StandardMaterial3D.new(); mt.roughness = 1.0; mt.albedo_color = Color("#6b5a45"); b.material = mt; g.draw_pass_1 = b
		"faisca", "brasa":
			var br := t == "brasa"; g.lifetime = .62 if not br else .5; m.direction = Vector3(0, .55, 1) if not br else Vector3(0, .1, 1); m.spread = 34 if not br else 16; m.initial_velocity_min = 2.0; m.initial_velocity_max = 8.5; m.inherit_velocity_ratio = .30; m.gravity = Vector3(0, -9.8 if not br else -2.0, 0); m.damping_min = .4; m.damping_max = 3.0; m.scale_min = .35; m.scale_max = 1.25; m.angle_min = 0; m.angle_max = 0; m.turbulence_enabled = br and Jogo.avancado(); m.turbulence_noise_strength = 2.0
			m.scale_curve = _curva([[0, 1], [.6, .8], [1, .1]]); m.color_ramp = _rampa([[0, W], [.7, W], [1, Color(1, 1, 1, 0)]]); var q := QuadMesh.new(); q.size = Vector2(.028, .30) if not br else Vector2(.022, .14); var ms := ShaderMaterial.new(); ms.shader = load("res://shaders/faisca.gdshader"); q.material = ms; g.draw_pass_1 = q; g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		"fogo":      # presa ao escapamento: labareda contínua que afina e avermelha
			g.local_coords = true; g.lifetime = .26; g.randomness = .2; m.direction = Vector3(0, .10, 1); m.spread = 5; m.initial_velocity_min = 3.4; m.initial_velocity_max = 5.6; m.gravity = Vector3(0, 1.6, 0); m.scale_min = .75; m.scale_max = 1.25; m.angular_velocity_min = -160; m.angular_velocity_max = 160; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .03
			m.scale_curve = _curva([[0, .55], [.3, 1.1], [1, .85]]); m.color_ramp = _rampa([[0, Color(1, 1, 1, .95)], [.6, Color(1, .92, .85, .85)], [1, Color(1, .7, .55, 0)]]); var q := QuadMesh.new(); q.size = Vector2.ONE * .46; var mf := ShaderMaterial.new(); mf.shader = load("res://shaders/fogo.gdshader"); mf.set_shader_parameter("folha", tex("fogo")); q.material = mf; g.draw_pass_1 = q
	g.process_material = m; return g      # só depois de pronto: entregue vazio, o motor monta na hora um shader que ninguém usa
static func _risco(g: GPUParticles3D, larg: float, comp: float) -> void:      # estica a figura na direção do voo
	var q := g.draw_pass_1 as QuadMesh; q.size = Vector2(larg, comp); var m := q.material as StandardMaterial3D; m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
static var _rec := {}
static func _recorte(i: int) -> Texture2D:
	if not _rec.has(i):
		var im: Image = tex("formas").get_image(); if im.is_compressed(): im.decompress()
		var r := im.get_region(Rect2i(i * im.get_width() / 4, 0, im.get_width() / 4, im.get_height())); r.generate_mipmaps(); _rec[i] = ImageTexture.create_from_image(r)
	return _rec[i]
static func material(q: Array) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.initial_velocity_min = q[2] * .45; m.initial_velocity_max = q[2]; m.spread = q[3]; m.gravity = Vector3(0, q[4], 0); m.scale_min = .55; m.scale_max = 1.35; m.damping_min = q[8] * .6; m.damping_max = q[8] * 1.3; m.angle_min = -180; m.angle_max = 180
	if q[6] in [1, 2, 0]: m.angular_velocity_min = -420; m.angular_velocity_max = 420
	if q[6] == 4: m.anim_offset_min = 0.0; m.anim_offset_max = 1.0; m.angular_velocity_min = -40; m.angular_velocity_max = 40
	var c := Curve.new(); c.max_value = 3.0; c.add_point(Vector2(0, .45 if q[10] else 1.0)); c.add_point(Vector2(1, 2.4 if q[10] else .15)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	var g := Gradient.new(); g.offsets = [0.0, .55, 1.0]; g.colors = [Color.WHITE, Color(1, 1, 1, .8), Color(1, 1, 1, 0)]; var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
	var gi := Gradient.new(); var n: int = q[7].size(); gi.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; var of := PackedFloat32Array(); var co := PackedColorArray(); for i in n: of.append(float(i) / n); co.append(q[7][i])
	gi.offsets = of; gi.colors = co; var gg := GradientTexture1D.new(); gg.gradient = gi; m.color_initial_ramp = gg; return m
func prepara(noite: float) -> void:
	claro = lerpf(1.0, .42, noite); var q := int(Jogo.cfg.qualidade); var esc: float = [.4, .7, 1.0, 1.4][q]
	for t in TIPOS:
		var d: Array = TIPOS[t]; var m := material(d); var f := forma(d[6], d[5], d[9], claro); _pool[t] = []; _vez[t] = 0
		if t == "chegada": m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(4, .2, .6)
		for i in (2 if t in ["chegada", "fogos", "onda"] else 5):
			var g := GPUParticles3D.new(); g.amount = maxi(4, int(d[0] * esc)); g.lifetime = d[1]; g.one_shot = true; g.explosiveness = .93 if t != "chegada" else .5; g.emitting = false; g.process_material = m; g.draw_pass_1 = f; g.visibility_aabb = AABB(Vector3(-12, -6, -12), Vector3(24, 22, 24)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.fixed_fps = 0; g.interpolate = false; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g); _pool[t].append(g)
	# marcas de pneu: um anel fixo de decalques rentes ao chão
	_marcas = MultiMesh.new(); _marcas.transform_format = MultiMesh.TRANSFORM_3D; _marcas.use_colors = true; var pm := PlaneMesh.new(); pm.size = Vector2(1, 1); _marcas.mesh = pm; _marcas.instance_count = NM; var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.vertex_color_use_as_albedo = true; mt.roughness = .55; mt.no_depth_test = false; pm.material = mt
	for i in NM: _marcas.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .0001), Vector3(0, -50, 0))); _marcas.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = _marcas; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-9000, -50, -9000), Vector3(18000, 200, 18000)); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mi)
func estoura(t: String, p: Vector3, eixo := Vector3.UP) -> void:
	if not _pool.has(t): return
	var l: Array = _pool[t]; var g: GPUParticles3D = l[_vez[t]]; _vez[t] = (_vez[t] + 1) % l.size(); var y := eixo.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.y) > .9 else Vector3.UP).normalized(); g.global_transform = Transform3D(Basis(x, y, x.cross(y)), p); g.restart(); g.emitting = true
func marca(a: Vector3, b: Vector3, larg: float, alfa: float, cor := Color(.02, .02, .022)) -> void:
	var d := b - a; var l := d.length()
	if l < .02 or l > 3.0: return
	var z := d / l; var x := z.cross(Vector3.UP).normalized(); _marcas.set_instance_transform(_im, Transform3D(Basis(x * larg, x.cross(z) * -1.0, z * (l * 1.06)), (a + b) * .5 + Vector3.UP * .035)); _marcas.set_instance_color(_im, Color(cor, alfa)); _im = (_im + 1) % NM
