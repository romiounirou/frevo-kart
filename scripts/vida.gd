class_name Vida extends Node3D
## Tudo o que se mexe em volta da corrida: trânsito das ruas vizinhas, gente andando na calçada, pássaros, pipas e barcos.
## Só o que está perto da câmera é atualizado; o resto fica encolhido e não custa quase nada.
var p: Pista
var _vias: Array = []; var _carros: Array = []; var _gente: Array = []; var _aves: Array = []; var _pipas: Array = []; var _barcos: Array = []
var _mm := {}; var _t := 0.0; var _r := RandomNumberGenerator.new(); var _quadro := 0
const NADA := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -60, 0))
const FROTA := ["carro_0", "carro_1", "carro_2", "onibus_0", "carro_3", "carro_4", "carro_5", "moto_0", "onibus_1", "carro_1", "carro_0", "moto_1", "carro_3", "onibus_2"]
var _segs := []; var _buf := {}; var _sujo := {}; var _tarefa := -1; var _centro := Vector3.ZERO
func _init(pista: Pista) -> void: p = pista; name = "Vida"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _novo(malha: String, n: int, mat: Material = null, sombra := false) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Visual.malha("obj_" + malha); m.instance_count = n
	for i in n: m.set_instance_transform(i, NADA)
	m.custom_aabb = AABB(Vector3(-6000, -20, -6000), Vector3(12000, 300, 12000))
	var o := MultiMeshInstance3D.new(); o.multimesh = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if mat: o.material_override = mat
	add_child(o); return m
func _ready() -> void:
	_r.seed = 12; var q := p._q(); var d: Dictionary = p.J.get("vida", {})
	_transito(q, d); _passeio(q, d); _no_ceu(q); _segs = d.get("passeio", [])
	for m in _mm: var z := PackedFloat32Array(); z.resize(_mm[m].instance_count * 12); _buf[m] = z
func _transito(q: int, d: Dictionary) -> void:
	var teto: int = [18, 30, 46, 60][q]; var conta := {}
	for v in d.get("transito", []):
		var pts := PackedVector3Array(); var ac := PackedFloat32Array([0.0])
		for a in v.p: pts.append(Vector3(a[0], a[1], a[2]))
		for i in range(1, pts.size()): ac.append(ac[i - 1] + pts[i].distance_to(pts[i - 1]))
		_vias.append({"p": pts, "a": ac, "l": ac[-1], "w": float(v.w), "lat": float(v.lat)})
	for i in _vias.size():
		var v: Dictionary = _vias[i]; var k := clampi(int(v.l / 70.0), 1, 5)
		for j in k:
			if _carros.size() >= teto: break
			var m: String = FROTA[_carros.size() % FROTA.size()]
			if m.begins_with("onibus") and float(v.w) < 8.5: m = "carro_%d" % _r.randi_range(0, 5)
			conta[m] = conta.get(m, 0) + 1; _carros.append({"v": v, "s": v.l * (j + _r.randf_range(.1, .8)) / k, "vel": _r.randf_range(7.0, 11.5) * (.8 if m.begins_with("onibus") else 1.0), "ida": j % 2 == 0 or v.lat == 0.0, "m": m, "i": conta[m] - 1, "on": false})
	_em_fila()
	for m in conta: _mm[m] = _novo(m, conta[m], null, q > 1)
## Quem vai logo à frente de cada carro, na mesma rua e no mesmo sentido: ninguém ultrapassa, e ninguém entra em ninguém quando a fila para.
func _em_fila() -> void:
	for a in _carros.size():
		var c: Dictionary = _carros[a]; var perto := INF; c.co = 5.6 if String(c.m).begins_with("onibus") else 2.15; c.frente = -1; c.fr = 1.0
		for b in _carros.size():
			var d: Dictionary = _carros[b]; if b == a or d.ida != c.ida or not is_same(d.v, c.v): continue
			var l := fposmod(float(d.s) - float(c.s), float(c.v.l)); if l < perto: perto = l; c.frente = b
func _passeio(q: int, d: Dictionary) -> void:
	if p.mundo: _abre_calcadas()
	var np: int = ([12, 24, 44, 60][q] if d.get("passeio", []).size() else 0) if p.mundo == null else [20, 40, 96, 140][q]
	for i in 5: if np: _mm["g%d" % i] = _novo("passante_%d" % i, ceili(np / 5.0), _mat_gente(), q > 1)
	for i in np: _gente.append({"m": "g%d" % (i % 5), "i": i / 5, "g": null, "s": 0.0, "dir": 1.0, "vel": _r.randf_range(1.05, 1.6), "on": false})
	if p.mundo: _abre_rodas(q)
## Pássaros em três bandos, pipas e barcos.
func _no_ceu(q: int) -> void:
	var na: int = [10, 18, 27, 36][q]; var ma := ShaderMaterial.new(); ma.shader = load("res://shaders/ave.gdshader"); _mm["ave"] = _novo("ave", na, ma)
	for i in na: _aves.append({"b": i % 3, "f": _r.randf() * TAU, "o": Vector3(_r.randf_range(-9, 9), _r.randf_range(-3, 3), _r.randf_range(-9, 9)), "e": _r.randf_range(.9, 1.3)})
	# pipas no céu, longe dos prédios altos
	if p.noite < .3:
		var npi := 7 if q > 0 else 4; _mm["pipa"] = _novo("pipa", npi)
		for i in npi: var k := int(p.n * (i + .5) / npi); _pipas.append({"o": p.pts[k] + p.nrm[k] * _r.randf_range(34, 70) * (1 if i % 2 else -1) + Vector3(0, _r.randf_range(26, 46), 0), "f": _r.randf() * TAU})
	for t: Transform3D in p.barcos: _barcos.append({"t": t, "f": _r.randf() * TAU})
	if _barcos.size(): _mm["barco"] = _novo(p.barco, _barcos.size(), null, q > 1)
var eu := Vector3.INF; var carros_agora := []; var _novos := []      # mundo aberto: onde está quem joga e os carros por perto [posição, frente, meio comprimento, meia largura]
func _mat_gente() -> ShaderMaterial: var m: ShaderMaterial = Visual.material("gente").duplicate(); m.set_shader_parameter("gesto", 7); return m
func _na_via(v: Dictionary, s: float) -> Array:
	var a: PackedFloat32Array = v.a; var i := clampi(a.bsearch(s) - 1, 0, a.size() - 2); var f := clampf((s - a[i]) / maxf(a[i + 1] - a[i], .01), 0, 1); var q: PackedVector3Array = v.p; return [q[i].lerp(q[i + 1], f), q[i + 1] - q[i]]
## A conta de quem anda, voa e navega roda noutro núcleo do processador. Aqui, no principal, só se entrega à placa de vídeo o que ficou pronto do quadro anterior.
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	_espera(); carros_agora = _novos; if p.mundo and p.mundo.c: eu = p.mundo.c.eu.global_position
	for m in _sujo: (_mm[m] as MultiMesh).buffer = _buf[m]
	_sujo.clear(); _tarefa = WorkerThreadPool.add_task(_conta.bind(dt, cam.global_position, -cam.global_basis.z), true, "vida das ruas")
func _espera() -> void:
	if _tarefa >= 0: WorkerThreadPool.wait_for_task_completion(_tarefa); _tarefa = -1
func _exit_tree() -> void: _espera()
## escreve uma posição no vetor que vai para a placa (três linhas de quatro números)
func _grava(m: String, i: int, t: Transform3D) -> void:
	var b: PackedFloat32Array = _buf[m]; var k := i * 12; var a := t.basis; var o := t.origin; _sujo[m] = true
	b[k] = a.x.x; b[k + 1] = a.y.x; b[k + 2] = a.z.x; b[k + 3] = o.x; b[k + 4] = a.x.y; b[k + 5] = a.y.y; b[k + 6] = a.z.y; b[k + 7] = o.y; b[k + 8] = a.x.z; b[k + 9] = a.y.z; b[k + 10] = a.z.z; b[k + 11] = o.z
func _conta(dt: float, o: Vector3, fr: Vector3) -> void:
	_t += dt; _quadro += 1; var par := _quadro % 2; var aberto := p.mundo != null; _novos = _rodam(dt, o, fr, aberto)
	if aberto: _anda_aberto(dt, o, fr, par)
	else: _anda_na_pista(dt, o, fr, par)
	_voam(dt, o, fr)
## A câmera está dentro deste carro? Depois de um instante ele some, até ela sair: melhor ver a rua do que a tela tomada pela lataria. (w é a câmera vista do carro.)
func _tapa(c: Dictionary, w: Vector3, u: Vector3, x: Vector3, dt: float) -> bool:
	var oni: bool = c.co > 3.0; var d: bool = absf(w.dot(u)) < c.co + .35 and absf(w.dot(x)) < (1.6 if oni else 1.2) and w.y > -1.0 and w.y < (3.4 if oni else 2.2)
	c.lente = move_toward(float(c.get("lente", 0.0)), 1.0 if d else 0.0, dt * 7.0)
	if c.lente >= 1.0: c.some = true
	elif c.lente <= 0.0: c.some = false
	return c.get("some", false)
## Os carros das ruas vizinhas. Devolve os que estão por perto: [posição, frente, meio comprimento, meia largura, velocidade, escondido da câmera].
func _rodam(dt: float, o: Vector3, _fr: Vector3, aberto: bool) -> Array:
	var perto := []
	for c: Dictionary in _carros:
		var v: Dictionary = c.v; var an: float = c.vel * (c.fr if c.on and aberto else 1.0)
		if c.frente >= 0: var ou: Dictionary = _carros[c.frente]; an = minf(an, maxf(0.0, fposmod(ou.s - c.s, v.l) - c.co - ou.co - 2.5) * 1.2)
		c.s = fmod(c.s + an * dt, v.l); var s: float = c.s if c.ida else v.l - c.s; var q := _na_via(v, s); var pos: Vector3 = q[0]; var dq := Vector2(pos.x - o.x, pos.z - o.z).length_squared()
		if dq > 52900.0:
			if c.on: _grava(c.m, c.i, NADA); c.on = false
			continue
		c.on = true; var d: Vector3 = (q[1] if c.ida else -q[1]).normalized(); var x := d.cross(Vector3.UP).normalized(); var e := clampf(minf(c.s, v.l - c.s) / 5.0, .001, 1.0)
		pos += x * float(v.lat); var some: bool = aberto and _tapa(c, o - pos, d, x, dt); _grava(c.m, c.i, Transform3D(Basis(x, x.cross(d).normalized(), -d).scaled(Vector3.ONE * (.001 if some else e)), pos))
		if aberto and e > .5:      # no mundo aberto o trânsito freia para quem está na frente e dá para bater nele
			var o2 := eu - pos; var na := o2.dot(d); c.fr = move_toward(c.fr, 0.0 if na > 0.0 and na < c.co + 10.5 and absf(o2.dot(x)) < 2.4 else 1.0, dt * 2.2)
			if dq < 3600.0: perto.append([pos, d, c.co, 1.25 if c.co > 3.0 else .9, an, some])
	return perto
func _anda_na_pista(dt: float, o: Vector3, fr: Vector3, par: int) -> void:
	for k in _gente.size():
		var g: Dictionary = _gente[k]
		if g.g == null:
			if (k + _quadro) % 10 == 0: _chama(g, o, fr)
			continue
		g.s += g.dir * g.vel * dt; var a: float = float(g.g[0]) * p.passo; var b: float = float(g.g[1]) * p.passo
		if g.s > b: g.dir = -1.0
		elif g.s < a: g.dir = 1.0
		if k % 2 != par: continue
		var q := p.base_em(g.s, 0.0); var w := p._f(p.hw, g.s); var lat := signf(g.g[2]) * (w + absf(g.g[2])); var pos := q.origin + q.basis.x * lat; var dl := Vector2(pos.x - o.x, pos.z - o.z)
		if dl.length_squared() > 14400.0 or (dl.dot(Vector2(fr.x, fr.z)) < -14.0): g.g = null; _grava(g.m, g.i, NADA); continue
		var d: Vector3 = -q.basis.z * float(g.dir); d.y = 0; d = d.normalized(); g.e = minf(1.0, g.e + dt * 5.0); _grava(g.m, g.i, Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).scaled(Vector3.ONE * g.e), pos + Vector3(0, .10, 0)))
func _voam(dt: float, o: Vector3, fr: Vector3) -> void:
	var fr2 := Vector3(fr.x, 0, fr.z).normalized()
	for i in _aves.size():
		var a: Dictionary = _aves[i]; var h: float = _t * (.16 + .03 * a.b) + a.b * 2.1; var ce := _centro + Vector3(cos(h) * (46 + 16 * a.b), 24 + 7 * a.b + sin(_t * .4 + a.f) * 2.0, sin(h) * (46 + 16 * a.b)); var d := Vector3(-sin(h), 0, cos(h)); _grava("ave", i, Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).scaled(Vector3.ONE * a.e), ce + a.o + Vector3(sin(_t * .6 + a.f), 0, cos(_t * .5 + a.f)) * 1.6))
	_centro = _centro.lerp(o + fr2 * 70.0, 1.0 - exp(-.5 * dt)) if _centro.distance_squared_to(o) < 160000.0 else o + fr2 * 70.0
	for i in _pipas.size():
		var a: Dictionary = _pipas[i]; var u: float = _t * .8 + a.f; _grava("pipa", i, Transform3D(Basis(Vector3.UP, a.f + sin(u * .4) * .5) * Basis(Vector3.BACK, sin(u * 1.3) * .35) * Basis.from_scale(Vector3.ONE * 1.7), a.o + Vector3(sin(u) * 4.0, sin(u * 1.7) * 2.2, cos(u * .7) * 3.0)))
	for i in _barcos.size():
		var a: Dictionary = _barcos[i]; var t: Transform3D = a.t; var u: float = _t * .9 + a.f; t.origin += -t.basis.z * sin(_t * .05 + a.f) * 9.0 + Vector3(0, sin(u) * .10, 0); t.basis = t.basis * Basis(Vector3.BACK, sin(u * .8) * .05) * Basis(Vector3.RIGHT, cos(u) * .025); _grava("barco", i, t)
## põe um pedestre num trecho livre à frente de quem corre
func _chama(g: Dictionary, o: Vector3, fr: Vector3) -> void:
	for t in 6:
		var q: Array = _segs[_r.randi() % _segs.size()]; var s := _r.randf_range(q[0], q[1]); var k := p.pts[int(s) % p.n]; var d := Vector2(k.x - o.x, k.z - o.z); var l := d.length()
		if l < 24.0 or l > 115.0 or d.dot(Vector2(fr.x, fr.z)) < l * .35: continue
		g.g = q; g.s = s * p.passo; g.dir = 1.0 if _r.randf() < .5 else -1.0; g.e = .05; return

# ------------------------------------------------------------------ mundo aberto: gente em todas as calçadas e rodas de frevo
var _calc := []; var _solto := 1.5; var _antes := Vector2.INF; var _perto_c := PackedInt32Array(); var _rodas := []
func _abre_calcadas() -> void:
	for q in p.mundo.vivo.V.caminhos:
		var pts := PackedVector2Array(); var ac := PackedFloat32Array([0.0]); var ce := Vector2.ZERO
		for v in q: pts.append(Vector2(v[0], v[1])); ce += pts[-1]
		for i in range(1, pts.size()): ac.append(ac[i - 1] + pts[i].distance_to(pts[i - 1]))
		_calc.append({"p": pts, "a": ac, "l": ac[-1], "c": ce / pts.size()})
## cada roda: um casal no meio dançando e o resto em volta, batendo palma
func _abre_rodas(q: int) -> void:
	var G := [[0, 4], [2, 1], [3, 0], [7, 1], [5, 5]]; var conta := [0, 0, 0, 0, 0]; var L: Array = p.mundo.vivo.V.rodas
	for r in L:
		var n: int = r[2]
		for i in n + 2:
			var meio := i < 2; var a := TAU * i / n + _r.randf_range(-.12, .12); var o := Vector2(r[0], r[1]) + (Vector2.from_angle(PI * i) * .75 if meio else Vector2.from_angle(a) * _r.randf_range(1.95, 2.25)); var j := 0 if meio else 1 + posmod(i + int(r[0]), 4); var d := Vector2(r[0], r[1]) - o
			_rodas.append({"m": "r%d" % j, "i": conta[j], "o": o, "g": atan2(-d.x, -d.y), "on": false, "f": 0.0, "d": Vector2.ZERO}); conta[j] += 1
	for j in 5:
		if conta[j]: var mt: ShaderMaterial = Visual.material("gente").duplicate(); mt.set_shader_parameter("gesto", G[j][1]); _mm["r%d" % j] = _novo("publico_%d" % G[j][0], conta[j], mt, q > 1)
## quem está no caminho do kart dá um pulo para o lado
func _foge(pos: Vector2, d: Vector2, dt: float) -> Vector2:
	var fg := pos + d - Vector2(eu.x, eu.z); var lf := fg.length()
	if lf < 3.0: return (d + fg / maxf(lf, .1) * minf(3.0 - lf, dt * 13.0)).limit_length(3.2)
	return d.move_toward(Vector2.ZERO, dt * 1.1) if (pos - Vector2(eu.x, eu.z)).length() > 4.2 else d
func _anda_aberto(dt: float, o: Vector3, fr: Vector3, par: int) -> void:
	var y := p.mundo.base + .10; var o2 := Vector2(o.x, o.z); var f2 := Vector2(fr.x, fr.z).normalized()
	_solto -= dt; if _antes.distance_to(o2) > 40.0: _solto = .6; _perto_c.clear()      # chegou agora: a rua já tem de estar cheia
	_antes = o2
	if _quadro % 30 == 1 or _perto_c.is_empty():
		_perto_c.clear()
		for i in _calc.size(): if _calc[i].c.distance_to(o2) < 105.0 + _calc[i].l * .5: _perto_c.append(i)
	for k in _gente.size():
		var g: Dictionary = _gente[k]
		if g.g == null:
			if _solto > 0.0 or (k + _quadro) % 8 == 0: _chama_aberto(g, o2, f2)
			continue
		g.s += g.dir * g.vel * dt; var v: Dictionary = g.g
		if g.s > v.l - .1: g.dir = -1.0; g.s = v.l - .1
		elif g.s < .1: g.dir = 1.0; g.s = .1
		if k % 2 != par: continue
		var a: PackedFloat32Array = v.a; var i := clampi(a.bsearch(g.s) - 1, 0, a.size() - 2); var q0: Vector2 = v.p[i]; var q1: Vector2 = v.p[i + 1]; var u := (q1 - q0).normalized(); var fa := clampf((g.s - a[i]) / maxf(a[i + 1] - a[i], .01), 0, 1); var pos := q0.lerp(q1, fa) + Vector2(-u.y, u.x) * float(g.lat); var dl := pos - o2; var yc: float = lerpf(v.y[i], v.y[i + 1], fa) if v.has("y") else y
		if dl.length_squared() > 14400.0 or (dl.dot(f2) < -30.0 and dl.length_squared() > 1600.0): g.g = null; _grava(g.m, g.i, NADA); continue
		g.d = _foge(pos, g.d, dt * 2.0); var ds: Vector2 = g.d; pos += ds; var alt := minf(ds.length(), 1.0) * absf(sin(_t * 9.0 + k)) * .22 if ds.length_squared() > .04 else 0.0
		g.u = (g.u as Vector2).lerp(u * g.dir, 1.0 - exp(-10.0 * dt)); var d := Vector3(g.u.x, 0, g.u.y).normalized(); g.e = minf(1.0, g.e + dt * 5.0); _grava(g.m, g.i, Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d).scaled(Vector3.ONE * g.e), Vector3(pos.x, yc + alt, pos.y)))
	for k in _rodas.size():
		var g: Dictionary = _rodas[k]; var perto: bool = g.o.distance_squared_to(o2) < 10000.0
		if not perto:
			if g.on: g.on = false; _grava(g.m, g.i, NADA)
			continue
		var antes: Vector2 = g.d; g.d = _foge(g.o, g.d, dt)
		if g.on and antes == g.d: continue      # parado: a dança é do próprio desenho
		g.on = true; var pos: Vector2 = g.o + g.d; _grava(g.m, g.i, Transform3D(Basis(Vector3.UP, g.g), Vector3(pos.x, y + minf(g.d.length(), 1.0) * absf(sin(_t * 9.0 + k)) * .2, pos.y)))
func _chama_aberto(g: Dictionary, o: Vector2, f: Vector2) -> void:
	if _perto_c.is_empty(): return
	for t in 6:
		var v: Dictionary = _calc[_perto_c[_r.randi() % _perto_c.size()]]; var s: float = _r.randf() * v.l; var q: Vector2 = v.p[clampi(v.a.bsearch(s) - 1, 0, v.p.size() - 2)]; var d := q - o; var l := d.length()
		if l > 96.0 or (_solto <= 0.0 and (l < 30.0 or (d.dot(f) < l * .3 and _r.randf() < .8))): continue
		g.g = v; g.s = s; g.dir = 1.0 if _r.randf() < .5 else -1.0; g.e = .05 if _solto <= 0.0 else 1.0; g.d = Vector2.ZERO; g.lat = _r.randf_range(-.35, .35); g.u = Vector2(0, 1); return
