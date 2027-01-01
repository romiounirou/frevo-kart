class_name Dancarino extends Node3D
## O piloto fora do kart, em pé e dançando. Usa o mesmo modelo que corre: as pernas esculpidas sentadas ganham ossos aqui
## (quadril, joelho e tornozelo) e descem até o chão; braços, tronco e cabeça seguem a coreografia do Gesto.
const PIVO := Vector3(0, .5, .2)                                    # origem do tronco (tools/pilotos.py)
const QUADRIL := Vector3(.105, .055, .0); const JOELHO := Vector3(.205, .105, -.33); const TORNOZELO := Vector3(.152, -.035, -.60)
const SOLA := .055                                                   # do tornozelo ao chão
var id := ""; var gesto: Gesto; var t := 0.0
var _corpo: Node3D; var _tronco: Node3D; var _esq: Skeleton3D; var _alt := 0.0; var _pernas := false
static var _prontas := {}                                            # malhas já preparadas, por piloto

## Em dois tempos: colhe() lê a malha na linha principal (só ela pode falar com a placa de vídeo) e trabalha() faz as contas, em qualquer núcleo.
static func colhe(quem: String) -> Array:
	var c: Node3D = (load("res://modelos/kart_%s.glb" % quem) as PackedScene).instantiate(); var m := c.find_child("piloto", true, false) as MeshInstance3D; var r := []
	if m: for s in m.mesh.get_surface_count(): r.append([m.mesh.surface_get_arrays(s), m.mesh.surface_get_material(s)])
	c.free(); return r
static func trabalha(quem: String, L: Array, saida: Array) -> void: for q: Array in L: saida.append(_pesa(q[0], quem in ["boi", "ursa"]) + [q[1]])
static func prepara(quem: String) -> Array:
	if not _prontas.has(quem): var r := []; trabalha(quem, colhe(quem), r); _prontas[quem] = r
	return _prontas[quem]
## Separa a superfície em pedaços soltos: os que vão até os pedais são perna ou pé; o resto é tronco.
static func _pesa(A: Array, escuro: bool) -> Array:
	var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var n := P.size(); var pai := PackedInt32Array(); pai.resize(n); var visto := {}
	for i in n:      # junta vértices repetidos nas costuras
		var k := Vector3i(P[i] * 4000.0); var j: int = visto.get(k, -1); pai[i] = i if j < 0 else j
		if j < 0: visto[k] = i
	for k in range(0, I.size(), 3):
		var a := I[k]
		while pai[a] != a: pai[a] = pai[pai[a]]; a = pai[a]
		for q in 2:
			var b := I[k + 1 + q]
			while pai[b] != b: pai[b] = pai[pai[b]]; b = pai[b]
			if a != b: pai[b] = a
	var ze := {}; var rz := PackedInt32Array(); rz.resize(n)
	for i in n:
		var a := i
		while pai[a] != a: a = pai[a]
		rz[i] = a; var p := P[i]; var q: Array = ze.get(a, [])
		if q.is_empty(): ze[a] = [p.z, p.z, p.y, 1.0, p.z]
		else: q[0] = minf(q[0], p.z); q[1] = maxf(q[1], p.z); q[2] += p.y; q[3] += 1.0; q[4] += p.z
	var tipo := {}; var tem := false
	for a in ze:
		var q: Array = ze[a]; var cz: float = q[4] / q[3]; var cy: float = q[2] / q[3]
		tipo[a] = 2 if cz < -.565 else 1 if q[0] < -.24 and cz < -.10 and cy < .20 else 0
		if tipo[a] > 0: tem = true
	var B := PackedInt32Array(); var W := PackedFloat32Array(); B.resize(n * 4); W.resize(n * 4)
	for i in n:
		var p := P[i]; var o := 1 if p.x < 0.0 else 4; var u := 0.0; var v := 0.0; var pe := 0.0; var tp: int = tipo[rz[i]]
		if tp == 2: u = 1.0; v = 1.0; pe = 1.0
		elif tp == 1: u = smoothstep(.0, .11, -p.z); v = smoothstep(.27, .39, -p.z); pe = smoothstep(.60, .66, -p.z)
		B[i * 4] = 0; B[i * 4 + 1] = o; B[i * 4 + 2] = o + 1; B[i * 4 + 3] = o + 2; W[i * 4] = 1.0 - u; W[i * 4 + 1] = u * (1.0 - v); W[i * 4 + 2] = u * v * (1.0 - pe); W[i * 4 + 3] = u * v * pe
	A = A.duplicate(); var C = A[Mesh.ARRAY_COLOR]
	# roupa preta de verdade (boi e ursa) fica como está
	if C is PackedColorArray and C.size() == n and not escuro: A[Mesh.ARRAY_COLOR] = _clareia(P, C, rz, tipo)
	A[Mesh.ARRAY_BONES] = B; A[Mesh.ARRAY_WEIGHTS] = W; return [A, tem]

## A cor dos vértices guarda a sombra de quem está sentado: coxa e barriga saem pretas ao levantar. Quem ficou escuro ali volta ao tom da vizinhança.
static func _clareia(P: PackedVector3Array, C: PackedColorArray, rz: PackedInt32Array, tipo: Dictionary) -> PackedColorArray:
	var som := {}; C = C.duplicate()
	for i in P.size():
		var tp: int = tipo[rz[i]]; var p := P[i]
		if tp == 1 and p.z < -.24 and p.z > -.46 or tp == 0 and p.y > .06 and p.y < .24 and p.z < .06: var c := C[i]; var l := c.get_luminance(); var q: Array = som.get(rz[i], [Color(0, 0, 0), 0.0, 0.0]); var ps := pow(l, 2.5); q[0] += c * ps; q[1] += ps; q[2] += 1.0; som[rz[i]] = q
	for i in P.size():
		var tp: int = tipo[rz[i]]; var p := P[i]; var q: Array = som.get(rz[i], [])
		if q.is_empty() or q[1] <= 0.0 or tp == 2 or (tp == 1 and p.z < -.30) or (tp == 0 and p.y > .16): continue
		var m: Color = q[0] / q[1]; var ml := m.get_luminance(); var c := C[i]; var l := c.get_luminance(); var k := (1.0 - smoothstep(ml * .45, ml * .92, l)) * (1.0 - smoothstep(.25, .45, c.s - m.s))      # cor muito mais viva que a vizinhança é tinta (a listra da camisa), não sombra
		if k > 0.0: var n := (c * (ml / l) if l > ml * .12 else m).lerp(m, .38); n.a = c.a; C[i] = c.lerp(n, k)
	return C

## Palco pequeno para a tela de resultado: o piloto dança no espaço ao lado da tabela.
static func palco(quem: String, larg: float, alt: float, papel := true) -> SubViewportContainer:
	var sc := SubViewportContainer.new(); sc.stretch = true; sc.custom_minimum_size = Vector2(larg, alt); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.mouse_filter = Control.MOUSE_FILTER_IGNORE; sc.set_meta("danca", quem); var vp := SubViewport.new(); vp.transparent_bg = true; vp.own_world_3d = true; sc.add_child(vp); var fraco: bool = not Jogo.avancado(); vp.msaa_3d = Viewport.MSAA_2X if fraco else Viewport.MSAA_4X; vp.scaling_3d_scale = [.62, .8, 1.0, 1.0][int(Jogo.cfg.qualidade)] if fraco else 1.0
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 27; cam.look_at_from_position(Vector3(0, 1.45, 6.1), Vector3(0, .70, 0)); var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-.85, .7, 0); sol.light_energy = 1.15; sol.light_color = Color(1, .95, .85); sol.shadow_enabled = not fraco; sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sol.directional_shadow_max_distance = 10.0; vp.add_child(sol)
	var contra := DirectionalLight3D.new(); contra.rotation = Vector3(-.4, 3.6, 0); contra.light_energy = .9; contra.light_color = Color(.6, .8, 1); vp.add_child(contra); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; var w := WorldEnvironment.new(); w.environment = e; vp.add_child(w)
	for q in [[.86, .16, Color("#17307f"), -.03], [.90, .05, Color("#ffd21a"), -.05], [.80, .02, Color("#e4262c"), .004], [.73, .02, Color("#2f5fe0"), .008]]: var an := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[0]; c.height = q[1]; c.radial_segments = 48; an.mesh = c; an.position.y = q[3] - q[1] * .5; var m := StandardMaterial3D.new(); m.albedo_color = q[2]; m.roughness = .4; an.material_override = m; vp.add_child(an)
	var gira := Node3D.new(); gira.rotation.y = PI; vp.add_child(gira); gira.add_child(Dancarino.new(quem))
	if papel:      # papel picado caindo
		var g := GPUParticles3D.new(); g.amount = 26 if fraco else 48; g.lifetime = 3.0; g.preprocess = 2.0; g.position = Vector3(0, 2.3, 0); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(1.0, .1, .6); pm.direction = Vector3.DOWN; pm.initial_velocity_min = .3; pm.initial_velocity_max = .8; pm.gravity = Vector3(0, -.35, 0); pm.angle_min = -180; pm.angle_max = 180; pm.angular_velocity_min = -260; pm.angular_velocity_max = 260; pm.scale_min = .6; pm.scale_max = 1.2; var gi := Gradient.new(); gi.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; var o := PackedFloat32Array(); var co := PackedColorArray(Efeitos.FESTA)
		for i in co.size(): o.append(float(i) / co.size())
		gi.offsets = o; gi.colors = co; var gt := GradientTexture1D.new(); gt.gradient = gi; pm.color_initial_ramp = gt; g.process_material = pm; g.draw_pass_1 = Efeitos.forma(1, .085, false); vp.add_child(g)
	return sc
func _init(quem: String) -> void:
	id = quem; _corpo = (load("res://modelos/kart_%s.glb" % quem) as PackedScene).instantiate(); add_child(_corpo); Visual.veste(_corpo)
	for no: Node in _corpo.get_children(): if no is Node3D and (no.name == "chassi" or no.name == "volante" or str(no.name).begins_with("roda_")): no.visible = false
	gesto = Gesto.new(_corpo, quem); gesto.quer = true; gesto.festa = 1.0; gesto.moda = "pirueta" if quem == "amandinha" else ""; _tronco = gesto.piloto
	if _tronco == null: return
	var L := prepara(quem); var am := ArrayMesh.new(); var mi := MeshInstance3D.new()
	for q: Array in L:
		_pernas = _pernas or q[1]; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[0]); var nm: String = q[2].resource_name if q[2] else ""; var mt := Visual.material(nm); am.surface_set_material(am.get_surface_count() - 1, mt if mt else q[2])
	if not _pernas: _alt = .10; return      # caranguejo: as patas já chegam ao chão
	_esq = Skeleton3D.new(); var pele := Skin.new()
	for i in 7: _esq.add_bone("o%d" % i); pele.add_bind(i, Transform3D())
	var traje := "res://modelos/traje_%s.glb" % quem      # o que só existe em pé: as abas do fraque e o cós da calça do Boneco
	if ResourceLoader.exists(traje): var tr := (load(traje) as PackedScene).instantiate(); Visual.veste(tr); _tronco.add_child(tr)
	_tronco.add_child(_esq); _esq.add_child(mi); mi.mesh = am; mi.skin = pele; mi.skeleton = mi.get_path_to(_esq) if mi.is_inside_tree() else NodePath(".."); mi.custom_aabb = AABB(Vector3(-.8, -.9, -.9), Vector3(1.6, 2.0, 1.8)); (_tronco as MeshInstance3D).mesh = null; _alt = .615
## Passo de cada um: [joelho, abre, cruza, chuta, giro, compasso]
const PASSOS := {"passista": [.17, .05, .10, .20, .0, 2.0], "amandinha": [.20, .02, .06, .10, 1.0, 1.0], "mel": [.10, .06, .0, .06, .0, 2.0], "passinho": [.10, .10, .16, .14, .0, 2.0], "governo": [.08, .12, .0, .04, .0, 1.0], "caboclo": [.14, .12, .08, .06, .5, 1.0], "boneco": [.09, .08, .0, .10, .6, 1.0], "ursa": [.12, .14, .0, .05, .0, 1.0],
	"galo": [.18, .04, .0, .16, .0, 2.0], "tubarao": [.08, .10, .10, .05, .0, 1.0], "papangu": [.13, .10, .12, .10, .0, 1.0], "quackbo": [.14, .07, .0, .12, .0, 2.0], "sahur": [.12, .12, .0, .08, .0, 1.0], "capivara": [.05, .08, .0, .02, .0, 1.0], "maestro": [.06, .07, .0, .08, .0, 1.0], "boi": [.14, .12, .10, .10, .0, 1.0], "cangaceira": [.09, .06, .14, .12, .0, 2.0]}
var anda := -1.0        # na abertura: negativo dança; zero fica parado; acima disso, passada em ciclos por segundo
var _pd := 0.0; var pulo_ := 0.0; var senta := 0.0
func _process(dt: float) -> void: anima(dt)
func _parado(dt: float) -> void:
	_pd += dt * anda * TAU; var a := minf(anda * .8, 1.0); rotation.y = 0.0; _corpo.position = Vector3(sin(_pd) * .02 * a, (_alt if _pernas else _alt) - .035 + absf(cos(_pd)) * .03 * a + pulo_, 0.0) - (PIVO if _pernas else Vector3(0, PIVO.y, PIVO.z))
	if not _pernas: return
	for k in 2:
		var s := -1.0 if k == 0 else 1.0; var ph := _pd + (PI if k == 0 else 0.0); var pe := Vector3(s * .115, SOLA + maxf(0.0, sin(ph)) * .13 * a + pulo_ * .75, -cos(ph) * -.20 * a + .02).lerp(Vector3(s * .16, _alt - .30, -.52), senta); _perna(k, pe, Basis(Vector3.UP, -s * .2) * Basis(Vector3.RIGHT, (sin(ph) * -.35 * a) + .5 * senta), Vector3(s * .30, .10, -1.0))
func _perna(k: int, pe: Vector3, ponta: Basis, frente: Vector3) -> void:
	var s := -1.0 if k == 0 else 1.0; var o := 1 + k * 3; var inv := (_corpo.transform * _tronco.transform).affine_inverse(); var h := Vector3(s * QUADRIL.x, QUADRIL.y, QUADRIL.z); var j0 := Vector3(s * JOELHO.x, JOELHO.y, JOELHO.z); var a0 := Vector3(s * TORNOZELO.x, TORNOZELO.y, TORNOZELO.z); var alvo: Vector3 = inv * pe
	var la := (j0 - h).length(); var lb := (a0 - j0).length(); var dv := alvo - h; var d := clampf(dv.length(), absf(la - lb) + .02, (la + lb) * .998); var u := dv.normalized(); var x := (la * la - lb * lb + d * d) / (2.0 * d); var alt := sqrt(maxf(la * la - x * x, 0.0))
	var fr: Vector3 = inv.basis * frente; fr = (fr - u * fr.dot(u)).normalized(); var jo := h + u * x + fr * alt; var a := h + u * d; var cima := Vector3(0, 1, 0)
	_poe(o, Gesto._par(jo - h, fr) * Gesto._par(j0 - h, cima).transposed(), h, h); _poe(o + 1, Gesto._par(a - jo, fr) * Gesto._par(a0 - j0, cima).transposed(), j0, jo); _poe(o + 2, inv.basis * ponta, a0, a)
func anima(dt: float) -> void:
	t += dt; gesto.anima(dt)
	if _tronco == null: return
	if anda >= 0.0: _parado(dt); return
	var jam := id == "passinho"; var j := Gesto.jamal(gesto.t) if jam else Vector2.ZERO
	var S: Array = PASSOS.get(id, [.10, .08, .05, .08, .0, 1.0]); var b: float = t * TAU * 1.125 * float(S[5]) * .5; var pulo := absf(sin(b * 2.0)); var lado := sin(b)
	rotation.y = (t * TAU * .16 if S[4] >= 1.0 else sin(t * .9) * .55 * S[4]) + sin(t * .7) * .22
	_corpo.position = Vector3(lado * S[1] * .55, _alt - .055 - .035 * (1.0 - pulo), 0.0) - PIVO if _pernas else Vector3(lado * .10, _alt + .03 * pulo, 0.0) - Vector3(0, PIVO.y, PIVO.z)
	if jam: rotation.y = sin(t * .5) * .25; _corpo.position = Vector3(-.05 * j.x * j.y, _alt - .085 + .03 * j.y, 0.0) - PIVO
	var bal := id == "amandinha"; var pir := Gesto.pirueta(gesto.t) if bal else Vector3.ZERO
	if bal: rotation.y = pir.x + sin(t * .6) * .12; _corpo.position = Vector3(-.085 * pir.y, _alt - .03 + .195 * pir.y - .13 * pir.z, 0.0) - PIVO
	if not _pernas: return
	var inv := (_corpo.transform * _tronco.transform).affine_inverse()
	for k in 2:
		var s := -1.0 if k == 0 else 1.0; var o := 1 + k * 3; var f := sin(b + (PI if k == 0 else 0.0)); var sobe := maxf(0.0, f); var q := sobe * sobe * (3.0 - 2.0 * sobe)
		# o pé de apoio fica no chão; o outro sobe, cruza ou chuta para a frente
		var pe := Vector3(s * (.115 + S[1] * .5) - s * S[2] * q, SOLA + S[0] * q, .02 - S[3] * q); var ponta := Basis(Vector3.UP, -s * (.22 + S[1])) * Basis(Vector3.RIGHT, (-.75 if id in ["amandinha", "passista"] else -.35) * q)
		if jam:      # o pé do lado da vez abre e bate no chão duas vezes; o outro segura o peso, de joelho dobrado
			var vez := clampf(s * j.x, 0.0, 1.0) * j.y; pe = Vector3(s * (.13 + .24 * vez), SOLA + .05 * sin(vez * PI), .02 - .10 * vez); ponta = Basis(Vector3.UP, -s * (.30 + .35 * vez))
		if bal:      # perna direita na ponta, reta; a esquerda dobra com o joelho aberto e o pé no joelho de apoio
			var apoio := Vector3(.115 - .105 * pir.y if s > 0.0 else -.115, SOLA, .02).lerp(Vector3(.012, .185, .0), pir.y if s > 0.0 else 0.0); pe = apoio if s > 0.0 else Vector3(-.13, SOLA, .10).lerp(Vector3(-.045, .50, -.045), pir.y); ponta = Basis(Vector3.UP, -s * .75 * (1.0 - .5 * pir.y)) * Basis(Vector3.RIGHT, -1.38 * pir.y)
		var h := Vector3(s * QUADRIL.x, QUADRIL.y, QUADRIL.z); var j0 := Vector3(s * JOELHO.x, JOELHO.y, JOELHO.z); var a0 := Vector3(s * TORNOZELO.x, TORNOZELO.y, TORNOZELO.z); var alvo: Vector3 = inv * pe
		var la := (j0 - h).length(); var lb := (a0 - j0).length(); var dv := alvo - h; var d := clampf(dv.length(), absf(la - lb) + .02, (la + lb) * .998); var u := dv.normalized(); var x := (la * la - lb * lb + d * d) / (2.0 * d); var alt := sqrt(maxf(la * la - x * x, 0.0))
		var fr: Vector3 = inv.basis * Vector3(s * .35, .10, -1.0).lerp(Vector3(s * 1.0, .05, -.35), pir.y if s < 0.0 else .55 * pir.z); fr = (fr - u * fr.dot(u)).normalized(); var jo := h + u * x + fr * alt; var a := h + u * d; var cima := Vector3(0, 1, 0)
		var bc := Gesto._par(jo - h, fr) * Gesto._par(j0 - h, cima).transposed(); var bp := Gesto._par(a - jo, fr) * Gesto._par(a0 - j0, cima).transposed(); var bf := inv.basis * ponta
		_poe(o, bc, h, h); _poe(o + 1, bp, j0, jo); _poe(o + 2, bf, a0, a)
func _poe(o: int, b: Basis, de: Vector3, para: Vector3) -> void:
	var r := b.orthonormalized(); _esq.set_bone_pose_position(o, para - r * de); _esq.set_bone_pose_rotation(o, r.get_rotation_quaternion())
