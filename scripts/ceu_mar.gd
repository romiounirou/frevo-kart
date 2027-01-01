class_name CeuMar extends Node3D
## Helicópteros que cruzam o céu longe da pista, lanchas que navegam (e as que ficam fundeadas) e gente nas varandas dos prédios.
## Os modelos são feitos aqui mesmo, uma vez só. Posições vão para a placa em blocos inteiros (MultiMesh.buffer), sem criar nada a cada quadro.
const LANCHAS := {"novo_cais": 3, "pontes": 2, "ilha": 2, "recife_antigo": 2, "boa_viagem": 2, "teimosa": 2, "bairro_novo": 2, "rua": 2}      # quantas navegam
const FUNDEADAS := {"novo_cais": 10}
const NADA := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -60, 0))
const LONGE_RUA := 130.0        # o helicóptero nunca passa a menos disto do eixo da rua, na horizontal
const ALCANCE := 90.0           # gente na varanda além disto não é desenhada
const CEL_H := 32.0; const CEL_B := 8.0; const CEL_V := 45.0; const PASSO_B := 2.0
var c: Node; var p: Pista; var _r := RandomNumberGenerator.new(); var _t := 0.0; var _quadro := 0
func _init(corrida: Node) -> void: c = corrida; p = corrida.pista; name = "CeuMar"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _q() -> int: return int(Jogo.cfg.qualidade)
func _celular() -> bool: return Jogo.movel() or not Jogo.avancado()
func _ready() -> void: _r.seed = hash(p.id) + 77; _prepara_ceu(); _prepara_mar(); _prepara_varandas()
func _process(dt: float) -> void: passo(dt)
func passo(dt: float) -> void: _t += dt; _quadro += 1; _voa(dt); _navega(dt); _habita(dt)
func _cam(i := 0) -> Camera3D: return c.jogs[i].cam if i < c.jogs.size() else null
static func _p2(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
## marca, numa grade, todas as casas cujo centro está a menos de `raio` do ponto
static func _marca(g: Dictionary, o: Vector2, raio: float, cel: float) -> void:
	var m := int(ceilf(raio / cel)); var b := Vector2i(floori(o.x / cel), floori(o.y / cel)); var r2 := raio * raio
	for i in range(-m, m + 1):
		for j in range(-m, m + 1):
			var k := b + Vector2i(i, j); if ((Vector2(k) + Vector2(.5, .5)) * cel).distance_squared_to(o) < r2: g[k] = true
## MultiMesh de n peças com o seu vetor de números; `cor` e `dado` acrescentam quatro números cada
func _multi(nome: String, malha: Mesh, n: int, cor := false, dado := false, mat: Material = null, sombra := false) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = cor; m.use_custom_data = dado; m.mesh = malha; m.instance_count = n
	for i in n: m.set_instance_transform(i, NADA)
	var o := MultiMeshInstance3D.new(); o.name = nome; o.multimesh = m; o.material_override = mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(o); return o
static func _grava(b: PackedFloat32Array, k: int, a: Basis, o: Vector3) -> void:
	b[k] = a.x.x; b[k + 1] = a.y.x; b[k + 2] = a.z.x; b[k + 3] = o.x; b[k + 4] = a.x.y; b[k + 5] = a.y.y; b[k + 6] = a.z.y; b[k + 7] = o.y; b[k + 8] = a.x.z; b[k + 9] = a.y.z; b[k + 10] = a.z.z; b[k + 11] = o.z
static func _vetor(n: int) -> PackedFloat32Array: var z := PackedFloat32Array(); z.resize(n); return z
# ------------------------------------------------------------------ helicópteros
var helis := []; var _perto := {}; var _topos := []; var voos := 0
func _prepara_ceu() -> void:
	for i in range(0, p.n, maxi(1, int(24.0 / p.passo))): _marca(_perto, _p2(p.pts[i]), LONGE_RUA + CEL_H * .71 + 6.0, CEL_H)
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):      # altura dos quarteirões, para passar por cima deles
		var k := String(m.name).get_slice("_", 0); if not k in ["predio", "longe", "obra", "marco"] or m.mesh == null: continue
		var a: AABB = m.global_transform * m.get_aabb(); if a.end.y > 55.0: _topos.append([Rect2(a.position.x, a.position.z, a.size.x, a.size.z), a.end.y])
	for i in (2 if not _celular() and _q() > 0 else 1):
		var v: int = (_r.randi() + i) % 2; var no := Node3D.new(); no.name = "helicoptero_%d" % i; no.visible = false; no.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(no)
		_peca(no, malha_helicoptero(v)); var ro := _peca(no, malha_rotor(false), Vector3(0, 2.28, -.1)); var ca := _peca(no, malha_rotor(true), Vector3(.30, 1.55, 8.25))
		var h := {"no": no, "ro": ro, "ca": ca, "on": false, "esp": _r.randf_range(6.0, 14.0) if i == 0 else _r.randf_range(35.0, 80.0), "ce": Vector2.ZERO, "raio": 500.0, "a": 0.0, "fim": 0.0, "gira": 1.0, "vel": 36.0, "y": 90.0, "t": 0.0, "dur": 0.0, "luz": [], "som": null}
		for q in [[Vector3(0, -1.0, .6), Color(1, .10, .06), 2.6], [Vector3(0, 2.55, 8.7), Color(.95, .97, 1), 2.8], [Vector3(-1.25, -.6, -.4), Color(1, .10, .06), 1.2], [Vector3(1.25, -.6, -.4), Color(.1, 1, .3), 1.2]]: h.luz.append(_brilho(no, q[0], q[1], q[2]))
		var s := AudioStreamPlayer3D.new(); s.stream = som_rotor(); s.volume_db = 1.0; s.max_db = 0.0; s.unit_size = 38.0; s.max_distance = 290.0; s.bus = "Efeitos"; s.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED; s.pitch_scale = 1.0 + .09 * i; no.add_child(s); h.som = s; helis.append(h)
func _peca(pai: Node3D, m: Mesh, o := Vector3.ZERO) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.position = o; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; pai.add_child(i); return i
func _brilho(pai: Node3D, o: Vector3, cor: Color, tam: float) -> MeshInstance3D:
	var i := _peca(pai, malha_brilho(), o); i.scale = Vector3.ONE * tam; var m: StandardMaterial3D = material_brilho().duplicate(); m.albedo_color = cor; i.material_override = m; i.visible = false; return i
## procura um arco que passe à vista da câmera sem chegar perto de nenhum trecho da rua; uma tentativa por quadro
func _tenta_rota(h: Dictionary) -> bool:
	var cam := _cam(_r.randi() % maxi(1, c.jogs.size())); if cam == null: return false
	var fr := -_p2(cam.global_basis.z); fr = fr.normalized() if fr.length_squared() > .001 else Vector2(0, -1); var o := _p2(cam.global_position)
	var m := o + fr * _r.randf_range(60.0, 250.0) + fr.orthogonal() * _r.randf_range(120.0, 230.0) * (1.0 if _r.randf() < .5 else -1.0); var raio := _r.randf_range(380.0, 900.0); var a0 := _r.randf() * TAU; var ce := m - Vector2.from_angle(a0) * raio; var arco := 470.0 / raio; var topo := 0.0
	for i in 41:
		var s := ce + Vector2.from_angle(a0 + arco * (i - 20) / 20.0) * raio; if _perto.has(Vector2i(floori(s.x / CEL_H), floori(s.y / CEL_H))): return false
		for q in _topos: if q[1] > topo and (q[0] as Rect2).has_point(s): topo = q[1]
	h.ce = ce; h.raio = raio; h.gira = 1.0 if _r.randf() < .5 else -1.0; h.vel = _r.randf_range(30.0, 42.0); h.a = a0 - arco * h.gira; h.t = 0.0; h.dur = 940.0 / h.vel; var chao := -99.0
	for i in range(0, p.n, 4): if p.pts[i].y > chao and _p2(p.pts[i]).distance_squared_to(m) < 490000.0: chao = p.pts[i].y      # o ponto mais alto da rua por perto: em Olinda há ladeira
	h.y = maxf(chao + _r.randf_range(72.0, 120.0), topo + 12.0); return true
func _voa(dt: float) -> void:
	for h: Dictionary in helis:
		if not h.on:
			h.esp -= dt
			if h.esp <= 0.0 and _tenta_rota(h): h.on = true; h.no.visible = true; voos += 1
			if not h.on: continue
		h.t += dt; h.a += h.gira * h.vel / h.raio * dt
		if h.t > h.dur: h.on = false; h.no.visible = false; h.som.stop(); h.esp = _r.randf_range(24.0, 55.0) if h == helis[0] else _r.randf_range(50.0, 120.0); continue
		var u := Vector2.from_angle(h.a); var d := Vector3(-u.y, 0, u.x) * float(h.gira); var q: Vector2 = h.ce + u * float(h.raio); var o := Vector3(q.x, h.y + sin(h.t * .23) * 3.0, q.y); var e := clampf(minf(h.t, h.dur - h.t) / 1.5, .02, 1.0)
		var no: Node3D = h.no; no.transform = Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d) * Basis(Vector3.BACK, -.20 * float(h.gira) + sin(h.t * .7) * .02) * Basis(Vector3.RIGHT, -.13 + sin(h.t * .41) * .025) * Basis.from_scale(Vector3.ONE * e), o)      # nariz baixo e corpo deitado para dentro da curva
		h.ro.rotation.y = fmod(h.t * 34.0, TAU); h.ca.rotation.x = fmod(h.t * 61.0, TAU); var esc := p.noite > .3; var ci := fmod(h.t, 1.2)
		h.luz[0].visible = esc and ci < .16; h.luz[1].visible = esc and ((ci > .6 and ci < .68) or (ci > .76 and ci < .84)); h.luz[2].visible = esc; h.luz[3].visible = esc
		var cam := _cam(); var ouve := cam != null and cam.global_position.distance_squared_to(o) < 78400.0
		if ouve != h.som.playing:
			if ouve: h.som.play(_r.randf() * .5)
			else: h.som.stop()
# ------------------------------------------------------------------ lanchas
var barcos := []; var fundeadas := []; var _obst := {}; var _nav := {}; var _mb: MultiMeshInstance3D; var _mf: MultiMeshInstance3D; var _me: MultiMeshInstance3D; var _ml: MultiMeshInstance3D
var _bb := PackedFloat32Array(); var _bf := PackedFloat32Array(); var _be := PackedFloat32Array(); var _bl := PackedFloat32Array()
const LUZ_B := [[Vector3(-1.1, 1.1, -1.9), Color(1, .10, .06), .38], [Vector3(1.1, 1.1, -1.9), Color(.1, 1, .3), .38], [Vector3(0, 2.45, 1.0), Color(1, .95, .82), .6]]
const TONS := [Color(1, 1, 1), Color(.93, .96, 1), Color(1, .97, .90), Color(.86, .90, .93)]
func _prepara_mar() -> void:
	if not LANCHAS.has(p.id) or p.J.agua.is_empty(): return
	_mapeia_obstaculos(); var nb: int = mini(LANCHAS[p.id], [1, 2, 3, 3][_q()]); var rotas := _acha_rotas(nb)
	for i in (nb if rotas.size() else 0):
		var ro: Dictionary = rotas[i % rotas.size()]; if i >= rotas.size() and ro.l < 240.0: break
		barcos.append({"r": ro, "s": fmod(ro.l * (.5 * (i / rotas.size()) + _r.randf() * .3), ro.l), "v": 5.0, "f": _r.randf() * TAU, "tom": TONS[i % TONS.size()], "tr": NADA, "pi": 0.0, "ro": 0.0})
	_acha_fundeadas(int(FUNDEADAS.get(p.id, 0) * [.4, .6, 1.0, 1.0][_q()])); var cx := AABB(); var nl := (barcos.size() + fundeadas.size()) * 3; if nl == 0: return
	for i in barcos.size(): var pt: PackedVector2Array = barcos[i].r.p; for k in range(0, pt.size(), 8): var a := AABB(Vector3(pt[k].x - 30, -3, pt[k].y - 30), Vector3(60, 9, 60)); cx = a if cx.size == Vector3.ZERO else cx.merge(a)
	if barcos.size():
		_mb = _multi("lanchas", malha_lancha(true), barcos.size(), true, false, null, _q() > 1); _bb = _vetor(barcos.size() * 16); _me = _multi("esteiras", malha_esteira(), barcos.size(), false, true, material_esteira()); _be = _vetor(barcos.size() * 16); _mb.multimesh.custom_aabb = cx; _me.multimesh.custom_aabb = cx
	if fundeadas.size():
		_mf = _multi("fundeadas", malha_lancha(false), fundeadas.size(), true, false, null, _q() > 1); _bf = _vetor(fundeadas.size() * 16); var cf := AABB(fundeadas[0].o, Vector3.ZERO)
		for f in fundeadas: cf = cf.expand(f.o)
		_mf.multimesh.custom_aabb = cf.grow(8.0); cx = cf.grow(8.0) if barcos.is_empty() else cx.merge(cf.grow(8.0))
	_ml = _multi("luzes_barcos", malha_brilho(), nl, true, false, material_brilho()); _bl = _vetor(nl * 16); _ml.multimesh.custom_aabb = cx; _ml.visible = false
## tudo em que uma lancha poderia bater: a própria rua, pontes, arrecifes, postes, embarcações que já existem e as ruas vizinhas
func _mapeia_obstaculos() -> void:
	for i in range(0, p.n, 2): _marca(_obst, _p2(p.pts[i]), 25.0, CEL_B)
	for q in p.J.inst: if q.size() > 3: _obst[Vector2i(floori(float(q[1]) / CEL_B), floori(float(q[2]) / CEL_B))] = true
	for t: Transform3D in p.barcos: for k in [-9.0, 0.0, 9.0]: _marca(_obst, _p2(t.origin + t.basis.z * k), 13.0, CEL_B)      # vão e voltam uns 9 m (vida.gd)
	for v in p.J.get("vida", {}).get("transito", []):
		for i in range(1, v.p.size()):
			var a := Vector2(v.p[i - 1][0], v.p[i - 1][2]); var b := Vector2(v.p[i][0], v.p[i][2]); var k := maxi(1, int(a.distance_to(b) / 7.0))
			for j in k + 1: _marca(_obst, a.lerp(b, float(j) / k), 11.0, CEL_B)
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var nm := String(m.name); if m.mesh == null or not (nm.begins_with("ponte") or nm.begins_with("recifes") or nm.begins_with("deck") or nm.begins_with("cais") or nm.begins_with("marco")): continue
		for s in m.mesh.get_surface_count():
			var ar := m.mesh.surface_get_arrays(s); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			for v in vs: _obst[Vector2i(floori(v.x / CEL_B), floori(v.z / CEL_B))] = true
			for i in range(0, ix.size() - 2, 3):      # faces grandes: preenche por dentro
				var a := _p2(vs[ix[i]]); var b := _p2(vs[ix[i + 1]]); var d := _p2(vs[ix[i + 2]]); var k := int(maxf(a.distance_to(b), maxf(b.distance_to(d), d.distance_to(a))) / 7.0); if k < 1: continue
				for u in k + 1: for w in k + 1 - u: var o := a + (b - a) * (float(u) / k) + (d - a) * (float(w) / k); _obst[Vector2i(floori(o.x / CEL_B), floori(o.y / CEL_B))] = true
## casa navegável: água no centro e a 9 m para cada lado, sem obstáculo nela nem nas vizinhas
func _livre(o: Vector2) -> bool:
	var k := Vector2i(floori(o.x / CEL_B), floori(o.y / CEL_B)); if _nav.has(k): return _nav[k]
	var m := (Vector2(k) + Vector2(.5, .5)) * CEL_B; var ok := not (_obst.has(k) or _obst.has(k + Vector2i.LEFT) or _obst.has(k + Vector2i.RIGHT) or _obst.has(k + Vector2i.UP) or _obst.has(k + Vector2i.DOWN)) and p.na_agua(m)
	for a in 4: ok = ok and p.na_agua(m + Vector2.from_angle(a * PI * .5) * 9.0)
	_nav[k] = ok; return ok
## percursos de ida e volta paralelos à rua, vistos de quem corre: duas raias afastadas e uma meia-volta em cada ponta
func _acha_rotas(quantas: int) -> Array:
	var cand := []; var pulo := maxi(1, int(6.0 / p.passo))
	for lado: float in [-1.0, 1.0]:
		for d: float in [30.0, 37.0, 45.0, 54.0, 64.0, 75.0, 88.0, 102.0, 118.0, 136.0, 156.0]:
			var la := PackedVector2Array(); var lb := PackedVector2Array(); var comp := 0.0; var i := 0
			while i <= p.n:
				var k := p.viz(i); var a := _p2(p.pts[k] + p.nrm[k] * lado * d); var b := _p2(p.pts[k] + p.nrm[k] * lado * (d + 18.0)); var ok := i < p.n and _livre(a) and _livre(b); var dp := 0.0
				if ok and la.size(): dp = a.distance_to(la[-1]); var av := (a - la[-1]).dot(_p2(p.dir[k])); ok = av > 1.2 and dp < pulo * p.passo * 2.6 and (b - lb[-1]).dot(_p2(p.dir[k])) > 1.2
				if ok: la.append(a); lb.append(b); comp += dp
				if not ok or comp > 420.0:
					if comp > 40.0: cand.append([comp - d * 1.1, la, lb])
					la = PackedVector2Array(); lb = PackedVector2Array(); comp = 0.0
				i += pulo
	cand.sort_custom(func(x, y): return x[0] > y[0]); var r := []; var tent := 0
	for q in cand:
		if r.size() >= quantas or tent > 40: break
		var ce: Vector2 = q[1][q[1].size() / 2]; if r.any(func(x): return ce.distance_to(x.ce) < 170.0): continue
		tent += 1; var ro := _fecha_rota(q[1], q[2]); if ro.is_empty() or r.any(func(x): return _cruzam(x.p, ro.p)): continue
		ro["ce"] = ce; r.append(ro)
	return r
func _cruzam(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for i in range(0, a.size(), 5): for j in range(0, b.size(), 5): if a[i].distance_squared_to(b[j]) < 324.0: return true
	return false
func _fecha_rota(la: PackedVector2Array, lb: PackedVector2Array) -> Dictionary:
	var l := la.duplicate(); var m := la.size() - 1; var f := (la[m] - la[m - 1]).normalized(); var ce := (la[m] + lb[m]) * .5; var r := la[m] - ce
	for i in range(1, 8): l.append(ce + r * cos(i * PI / 8.0) + f * r.length() * sin(i * PI / 8.0))
	for i in range(m, -1, -1): l.append(lb[i])
	f = (la[0] - la[1]).normalized(); ce = (la[0] + lb[0]) * .5; r = lb[0] - ce
	for i in range(1, 8): l.append(ce + r * cos(i * PI / 8.0) + f * r.length() * sin(i * PI / 8.0))
	l = _iguala(l)
	for t in 5:      # alisa as quinas
		var z := l.duplicate(); var n := l.size()
		for i in n: z[i] = (l[(i + n - 2) % n] + l[(i + n - 1) % n] + l[i] + l[(i + 1) % n] + l[(i + 2) % n]) * .2
		l = z
	l = _iguala(l); var n2 := l.size(); if n2 < 30: return {}
	var cv := PackedFloat32Array(); cv.resize(n2); var ve := PackedFloat32Array(); ve.resize(n2); var ds := l[0].distance_to(l[1])
	for i in n2:
		var d := (l[(i + 1) % n2] - l[i]).normalized(); var x := Vector2(-d.y, d.x)
		for a in [-6.0, 0.0, 6.0]: for b in [-3.0, 3.0]: if not p.na_agua(l[i] + d * a + x * b): return {}
		if _obst.has(Vector2i(floori(l[i].x / CEL_B), floori(l[i].y / CEL_B))): return {}
		cv[i] = ((l[(i + 2) % n2] - l[(i + 1) % n2]).normalized() - (l[i] - l[(i + n2 - 1) % n2]).normalized()).dot(x) / (2.0 * ds)
	var c2 := cv.duplicate()
	for i in n2: cv[i] = (c2[(i + n2 - 2) % n2] + c2[(i + n2 - 1) % n2] + c2[i] + c2[(i + 1) % n2] + c2[(i + 2) % n2]) * .2; ve[i] = clampf(sqrt(3.4 / maxf(absf(cv[i]), .001)), 4.5, 13.0)
	for i in range(n2 * 2 - 1, -1, -1): ve[i % n2] = minf(ve[i % n2], sqrt(ve[(i + 1) % n2] * ve[(i + 1) % n2] + 2.0 * 1.6 * ds))      # freia antes da curva e
	for i in n2 * 2: ve[(i + 1) % n2] = minf(ve[(i + 1) % n2], sqrt(ve[i % n2] * ve[i % n2] + 2.0 * 1.3 * ds))                         # só depois retoma
	return {"p": l, "k": cv, "v": ve, "ds": ds, "l": ds * n2}
## redistribui os pontos de um percurso fechado em espaços iguais
func _iguala(l: PackedVector2Array) -> PackedVector2Array:
	var tot := 0.0; var n := l.size()
	for i in n: tot += l[i].distance_to(l[(i + 1) % n])
	var m := maxi(4, int(tot / PASSO_B)); var ds := tot / m; var o := PackedVector2Array(); var ac := 0.0; var alvo := 0.0
	for i in n:
		var a := l[i]; var b := l[(i + 1) % n]; var d := a.distance_to(b)
		while alvo <= ac + d and o.size() < m: o.append(a.lerp(b, (alvo - ac) / maxf(d, .0001))); alvo += ds
		ac += d
	return o
## lanchas fundeadas: entre 6 e 20 m da beira d'água mais próxima da rua, do lado de fora
func _acha_fundeadas(quantas: int) -> void:
	var tent := 0
	while fundeadas.size() < quantas and tent < 260:
		tent += 1; var i := _r.randi() % p.n; var lado := 1.0 if _r.randf() < .5 else -1.0; var beira := -1.0
		for q in 60: var l := p.hw[i] + 8.0 + q * 2.0; if p.na_agua(_p2(p.pts[i] + p.nrm[i] * lado * l)): beira = l; break
		if beira < 0.0: continue
		var base := beira + _r.randf_range(8.0, 15.0)
		for g in 3:      # em grupinhos, lado a lado
			if fundeadas.size() >= quantas: break
			var k := p.viz(i + int(g * 9.0 / p.passo)); var o := _p2(p.pts[k] + p.nrm[k] * lado * (base + _r.randf_range(-.8, .8))); if _serve_fundeada(o): fundeadas.append({"o": Vector3(o.x, 0, o.y), "g": atan2(-p.nrm[k].x * lado, -p.nrm[k].z * lado) + _r.randf_range(-.22, .22), "f": _r.randf() * TAU, "tom": TONS[_r.randi() % TONS.size()]})
func _serve_fundeada(o: Vector2) -> bool:
	if _obst.has(Vector2i(floori(o.x / CEL_B), floori(o.y / CEL_B))): return false
	var beira := false
	for a in 16: var u := Vector2.from_angle(a * PI / 8.0); beira = beira or not p.na_agua(o + u * 19.5); if not p.na_agua(o + u * 6.0) or not p.na_agua(o + u * 3.0): return false
	if not beira: return false
	for f in fundeadas: if _p2(f.o).distance_to(o) < 7.0: return false
	for b in barcos: for q: Vector2 in b.r.p: if q.distance_squared_to(o) < 196.0: return false
	return true
func _navega(dt: float) -> void:
	if _ml == null: return
	var esc := p.noite > .3; _ml.visible = esc
	for i in barcos.size():
		var b: Dictionary = barcos[i]; var r: Dictionary = b.r; var pt: PackedVector2Array = r.p; var n := pt.size(); b.s = fmod(b.s + b.v * dt, r.l); var x: float = b.s / r.ds; var j := int(x) % n; var f := x - floorf(x); var a := pt[j]; var a1 := pt[(j + 1) % n]; var d := (a1 - a).lerp(pt[(j + 2) % n] - a1, f).normalized()
		b.v = lerpf(b.v, r.v[j], 1.0 - exp(-2.5 * dt)); var o := a.lerp(a1, f); var cv: float = r.k[j]; var forca := smoothstep(4.0, 11.0, b.v); var u: float = _t * (1.6 + .5 * forca) + b.f
		b.pi = lerpf(b.pi, .025 + .085 * forca, 1.0 - exp(-1.8 * dt)); b.ro = lerpf(b.ro, clampf(-cv * b.v * b.v * .045, -.24, .24), 1.0 - exp(-2.2 * dt)); var t := Transform3D(Basis(Vector3(-d.y, 0, d.x), Vector3.UP, Vector3(-d.x, 0, -d.y)) * Basis(Vector3.BACK, b.ro + sin(u * .7) * .03) * Basis(Vector3.RIGHT, b.pi + sin(u * 1.9) * .018 * (.5 + forca)), Vector3(o.x, .05 + .12 * forca + sin(u) * .07 + sin(u * 2.3) * .03, o.y)); b.tr = t
		_grava(_bb, i * 16, t.basis, t.origin); var tm: Color = b.tom; var k := i * 16; _bb[k + 12] = tm.r; _bb[k + 13] = tm.g; _bb[k + 14] = tm.b; _bb[k + 15] = 1.0
		_grava(_be, k, Basis(Vector3(-d.y, 0, d.x), Vector3.UP, Vector3(-d.x, 0, -d.y)), Vector3(o.x - d.x * 2.2, .11, o.y - d.y * 2.2)); _be[k + 12] = cv; _be[k + 13] = smoothstep(2.0, 9.0, b.v); _be[k + 14] = 9.0 + 1.5 * b.v; _be[k + 15] = 0.0
		if esc: _luzes_barco(i, t, false)
	if barcos.size(): _mb.multimesh.buffer = _bb; _me.multimesh.buffer = _be
	if fundeadas.size() and _quadro % (2 if not _celular() else 3) == 0:
		for i in fundeadas.size():
			var b: Dictionary = fundeadas[i]; var u: float = _t * 1.1 + b.f; var t := Transform3D(Basis(Vector3.UP, b.g + sin(u * .21) * .10) * Basis(Vector3.BACK, sin(u * .9) * .05) * Basis(Vector3.RIGHT, sin(u * .7 + 1.0) * .025), b.o + Vector3(0, .02 + sin(u) * .07, 0)); var tm: Color = b.tom; var k := i * 16
			_grava(_bf, k, t.basis, t.origin); _bf[k + 12] = tm.r; _bf[k + 13] = tm.g; _bf[k + 14] = tm.b; _bf[k + 15] = 1.0
			if esc: _luzes_barco(barcos.size() + i, t, true)
		_mf.multimesh.buffer = _bf
	if esc: _ml.multimesh.buffer = _bl
func _luzes_barco(i: int, t: Transform3D, parada: bool) -> void:
	for j in 3: var q: Array = LUZ_B[j]; var k := (i * 3 + j) * 16; var cr: Color = q[1]; _grava(_bl, k, Basis.from_scale(Vector3.ONE * (.001 if parada and j < 2 else float(q[2]))), t * (q[0] as Vector3)); _bl[k + 12] = cr.r; _bl[k + 13] = cr.g; _bl[k + 14] = cr.b; _bl[k + 15] = 1.0
# ------------------------------------------------------------------ gente nas varandas
## os três primeiros ficam olhando (celular, aceno, palmas de vez em quando); os outros andam de um lado para o outro
const QUEM := [["publico_3", 3], ["publico_4", 2], ["publico_8", 1], ["passante_0", 7], ["passante_3", 7]]
const VAGAS := 10
var _vo := PackedVector3Array(); var _va := PackedFloat32Array(); var _vl := PackedFloat32Array(); var _vx := PackedFloat32Array(); var _vs := PackedFloat32Array(); var _vg := PackedFloat32Array(); var _vy := PackedFloat32Array(); var _val := PackedFloat32Array(); var _ve := PackedFloat32Array(); var _vm := PackedInt32Array(); var _vv := PackedInt32Array()
var _grade := {}; var ativos := PackedInt32Array(); var _mg: Array[MultiMeshInstance3D] = []; var _bg: Array[PackedFloat32Array] = []; var _livres := []; var _conta := PackedInt32Array(); var _sujo := PackedByteArray(); var _tv := 0.0
func _teto_gente() -> int: return ([0, 24, 40, 40] if not _celular() else [0, 12, 20, 30])[_q()]
func _prepara_varandas() -> void: poe_varandas(p.J.get("varandas", []))
## [x, y, z, ângulo, meia largura]: piso da varanda, para onde ela dá (como em `publico`) e quanto se pode andar para cada lado
func poe_varandas(l: Array) -> void:
	for m in _mg: m.queue_free()
	for a in [_vo, _va, _vl, _vx, _vs, _vg, _vy, _val, _ve, _vm, _vv, ativos, _conta, _sujo]: a.clear()
	_mg.clear(); _bg.clear(); _livres.clear(); _grade.clear(); var i := 0
	for q in l:
		if not q is Array or q.size() < 5: continue
		var o := Vector3(q[0], q[1], q[2]); var larg := maxf(0.0, float(q[4]) - .32); var anda := larg > .8 and _r.randf() < .45; var k := Vector2i(floori(o.x / CEL_V), floori(o.z / CEL_V))
		_vo.append(o); _va.append(float(q[3])); _vl.append(larg); _vx.append(_r.randf_range(-larg, larg)); _vs.append(1.0 if _r.randf() < .5 else -1.0); _vg.append(0.0); _vy.append(0.0); _val.append(_r.randf_range(-.5, .5)); _ve.append(.05); _vm.append(3 + _r.randi() % 2 if anda else _r.randi() % 3); _vv.append(-1)
		if not _grade.has(k): _grade[k] = PackedInt32Array()
		_grade[k].append(i); i += 1
	if i == 0: return
	for q in QUEM:
		var mt: ShaderMaterial = Visual.material("gente").duplicate(); mt.set_shader_parameter("gesto", q[1]); var m := _multi("varanda_" + q[0], Visual.malha("obj_" + q[0]), VAGAS, false, false, mt, false); m.multimesh.custom_aabb = AABB(Vector3(-9000, -60, -9000), Vector3(18000, 400, 18000)); m.visible = false; _mg.append(m)
		var b := _vetor(VAGAS * 12); _bg.append(b); _conta.append(0); _sujo.append(0); var v := []; for k in VAGAS: v.append(VAGAS - 1 - k); _grava(b, k * 12, NADA.basis, NADA.origin)
		_livres.append(v)
## distância à câmera de quem a enxerga: 1e9 quando a fachada está de costas ou ficou para trás
func _visto(i: int) -> float:
	var m := 1e9
	for j in c.jogs.size():
		var cam: Camera3D = c.jogs[j].cam; var r := _vo[i] - cam.global_position; var d := r.length(); if d >= m or r.x * sin(_va[i]) + r.z * cos(_va[i]) > 1.0 or (d > 9.0 and r.dot(-cam.global_basis.z) < d * .1): continue
		m = d
	return m
func _larga(i: int) -> void:
	var m := _vm[i]; _grava(_bg[m], _vv[i] * 12, NADA.basis, NADA.origin); _livres[m].append(_vv[i]); _vv[i] = -1; _conta[m] -= 1; _sujo[m] = 1; _ve[i] = .05
func _escolhe() -> void:
	var teto := _teto_gente(); var k := 0
	while k < ativos.size():
		if k >= teto or _visto(ativos[k]) > ALCANCE: _larga(ativos[k]); ativos.remove_at(k)
		else: k += 1
	if ativos.size() >= teto: return
	var l := []; var ce := {}
	for j in c.jogs.size():
		var o: Vector3 = c.jogs[j].cam.global_position; var b := Vector2i(floori(o.x / CEL_V), floori(o.z / CEL_V))
		for x in range(-2, 3): for y in range(-2, 3): ce[b + Vector2i(x, y)] = true
	for e in ce: for i in _grade.get(e, PackedInt32Array()): if _vv[i] < 0: var d := _visto(i); if d < ALCANCE - 3.0: l.append(Vector2(d, i))
	l.sort()
	for q: Vector2 in l:
		if ativos.size() >= teto: break
		var i := int(q.y); var m := _vm[i]; var ini := 3 if m > 2 else 0; var qt := 2 if m > 2 else 3
		for t in qt: if _livres[m].is_empty(): m = ini + (m - ini + 1) % qt
		if _livres[m].is_empty(): continue
		_vm[i] = m; _vv[i] = _livres[m].pop_back(); _conta[m] += 1; ativos.append(i); _ve[i] = .05; _sujo[m] = 1
func _habita(dt: float) -> void:
	if _vo.is_empty(): return
	_tv -= dt; if _tv <= 0.0: _tv = .35; _escolhe()
	for a in ativos.size():
		var i := ativos[a]; var m := _vm[i]; var giro := _va[i]
		if m > 2:      # anda; na ponta, dá meia-volta olhando para fora
			if _vg[i] > 0.0:
				_vg[i] = maxf(0.0, _vg[i] - dt / .9); giro += _vs[i] * PI * .5 * cos(_vg[i] * PI)
			else: _vx[i] += _vs[i] * .95 * dt; giro += _vs[i] * PI * .5
			if absf(_vx[i]) >= _vl[i] and _vx[i] * _vs[i] > 0.0: _vx[i] = _vl[i] * signf(_vx[i]); _vs[i] = -_vs[i]; _vg[i] = 1.0
			_sujo[m] = 1
		else:
			if (i + _quadro) % 8 == 0: _val[i] = _olha(i)
			var ant := _vy[i]; _vy[i] = move_toward(ant, _val[i], dt * 2.4); if _vy[i] != ant or _ve[i] < 1.0: _sujo[m] = 1
			giro += _vy[i]
		_ve[i] = minf(1.0, _ve[i] + dt * 4.0); var e := _ve[i]; var o := _vo[i]; var x := _vx[i]; var ca := cos(_va[i]); var sa := sin(_va[i]); var co := cos(giro + PI) * e; var si := sin(giro + PI) * e; var b := _bg[m]; var k := _vv[i] * 12
		b[k] = co; b[k + 1] = 0.0; b[k + 2] = si; b[k + 3] = o.x + ca * x; b[k + 4] = 0.0; b[k + 5] = e; b[k + 6] = 0.0; b[k + 7] = o.y; b[k + 8] = -si; b[k + 9] = 0.0; b[k + 10] = co; b[k + 11] = o.z - sa * x
	for m in _mg.size(): if _sujo[m]: _mg[m].visible = _conta[m] > 0; _mg[m].multimesh.buffer = _bg[m]; _sujo[m] = 0
## para onde vira o corpo quem está olhando: acompanha o kart mais próximo, sem dar as costas para a rua
func _olha(i: int) -> float:
	var md := 3000.0; var al := _val[i] * .97; var o := _vo[i]
	for k: Kart in c.karts:
		if k.fora_jogo: continue
		var r := k.global_position - o; var d := r.length_squared(); if d < md: md = d; al = clampf(wrapf(atan2(r.x, r.z) - _va[i], -PI, PI), -1.0, 1.0)
	return al
func onde(i: int) -> Vector3: return _vo[i] + Vector3(cos(_va[i]), 0, -sin(_va[i])) * _vx[i]
# ------------------------------------------------------------------ modelos
static var _mod := {}
static func malha_brilho() -> Mesh:
	if not _mod.has("brilho"): var q := QuadMesh.new(); q.size = Vector2.ONE; _mod["brilho"] = q
	return _mod["brilho"]
static func material_brilho() -> StandardMaterial3D:
	if not _mod.has("mbrilho"):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.vertex_color_use_as_albedo = true; m.albedo_texture = Som.bolinha(); m.disable_fog = true; m.disable_receive_shadows = true; m.render_priority = 2; _mod["mbrilho"] = m
	return _mod["mbrilho"]
static func material_esteira() -> ShaderMaterial:
	if not _mod.has("mesteira"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/esteira.gdshader"); m.set_shader_parameter("ruido", load("res://texturas/ruido.png")); m.render_priority = 1; _mod["mesteira"] = m      # depois da água, que também é transparente
	return _mod["mesteira"]
## leque que abre para trás: 1 m de comprimento, esticado no shader
static func malha_esteira() -> Mesh:
	if not _mod.has("esteira"):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 15: for i in 7: var v := j / 14.0; var u := i / 3.0 - 1.0; st.set_normal(Vector3.UP); st.set_uv(Vector2(u, v)); st.add_vertex(Vector3(u * (1.0 + 2.9 * v), 0, v))
		for j in 14: for i in 6: var a := j * 7 + i; for q in [a, a + 1, a + 8, a, a + 8, a + 7]: st.add_index(q)
		_mod["esteira"] = st.commit()
	return _mod["esteira"]
## Peças: um SurfaceTool por material. `de` é um ponto do lado de dentro, para a face olhar para fora.
static func _face(g: Dictionary, mat: String, q: Array, cor: Color, de: Vector3, grupo := -1) -> void:
	if not g.has(mat): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_material(Visual.material(mat)); g[mat] = s
	var st: SurfaceTool = g[mat]; var m := Vector3.ZERO
	for v: Vector3 in q: m += v / q.size()
	for t in q.size() - 2:
		var a: Vector3 = q[0]; var b: Vector3 = q[t + 1]; var d: Vector3 = q[t + 2]; var nr := (a - d).cross(a - b); if nr.length_squared() < 1e-9: continue
		var tri := [a, b, d] if nr.dot(m - de) >= 0.0 else [a, d, b]; var na := nr.abs()
		for v: Vector3 in tri: st.set_smooth_group(grupo); st.set_color(cor); st.set_uv(Vector2(v.z, v.y) if na.x >= na.y and na.x >= na.z else Vector2(v.x, v.z) if na.y >= na.z else Vector2(v.x, v.y)); st.add_vertex(v)
static func _caixa(g: Dictionary, mat: String, o: Vector3, t: Vector3, cor: Color, b := Basis()) -> void:
	for e in 3: for s: float in [-1.0, 1.0]:
		var q := []; var u := (e + 1) % 3; var w := (e + 2) % 3
		for k in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]: var v := Vector3.ZERO; v[e] = s; v[u] = k[0]; v[w] = k[1]; q.append(o + b * (v * t * .5))
		_face(g, mat, q, cor, o)
static func _tubo(g: Dictionary, mat: String, a: Vector3, b: Vector3, r: float, cor: Color, r2 := -1.0, n := 6) -> void:
	var d := (b - a).normalized(); var x := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var y := x.cross(d); if r2 < 0.0: r2 = r
	var ta := []; var tb := []
	for i in n: var u := x * cos(i * TAU / n) + y * sin(i * TAU / n); ta.append(a + u * r); tb.append(b + u * r2)
	for i in n: _face(g, mat, [ta[i], ta[(i + 1) % n], tb[(i + 1) % n], tb[i]], cor, (a + b) * .5, 1)
	_face(g, mat, ta, cor, b); _face(g, mat, tb, cor, a)
## casca com seções ao longo de z: [z, centro y, meia largura, para cima, para baixo]
static func _anel(q: Array, n: int) -> Array:
	var r := []
	for i in n: var a := i * TAU / n; var co := cos(a); var si := sin(a); r.append(Vector3(signf(co) * pow(absf(co), .82) * q[2], q[1] + signf(si) * pow(absf(si), .82) * (q[3] if si > 0.0 else q[4]), q[0]))
	return r
static func _fecha(g: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new(); for k in g: var s: SurfaceTool = g[k]; s.generate_normals(); s.generate_tangents(); s.index(); s.commit(m)
	return m
## Helicóptero leve, sem marca: claro com faixa grafite, ou grafite com faixa clara. Frente em -Z, 13 m.
static func malha_helicoptero(v: int) -> ArrayMesh:
	var nm := "heli_%d" % v; if _mod.has(nm): return _mod[nm]
	var g := {}; var c1 := Color("#e9ebec") if v == 0 else Color("#5a646e"); var c2 := Color("#3b4550") if v == 0 else Color("#d5d9dc"); var vd := Color("#10161d"); var fe := Color("#8d949a"); var N := 14
	var S := [[-4.25, -.22, .06, .06, .06], [-3.95, -.20, .48, .36, .38], [-3.30, -.10, .85, .78, .62], [-2.30, .0, 1.06, 1.10, .80], [-1.20, .0, 1.12, 1.22, .86], [-.10, .0, 1.12, 1.24, .86], [1.0, .06, 1.02, 1.16, .78], [2.0, .28, .74, .86, .56], [3.0, .56, .40, .46, .34], [5.6, .80, .26, .27, .26], [8.3, 1.02, .16, .16, .16]]
	for j in S.size() - 1:
		var a := _anel(S[j], N); var b := _anel(S[j + 1], N); var ce := Vector3(0, (S[j][1] + S[j + 1][1]) * .5, (S[j][0] + S[j + 1][0]) * .5)
		for i in N:
			var an := (i + .5) * 360.0 / N; var ac := 90.0 - absf(fposmod(an, 360.0) - 90.0) if an < 270.0 else an - 360.0; var vidro := (j in [1, 2] and ac > -14.0) or (j == 3 and ac > 6.0 and ac < 70.0) or (j == 4 and ac > 6.0 and ac < 52.0)
			_face(g, "vidro_escuro" if vidro else "lataria", [a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]], vd if vidro else c2 if ac < 0.0 and ac > -27.0 and j > 0 or j == 9 else c1, ce, 1)
	_face(g, "lataria", _anel(S[-1], N), c2, Vector3.ZERO)
	var M := [[-1.7, 1.12, .20, .10, .2], [-1.1, 1.18, .52, .40, .3], [.6, 1.22, .56, .46, .4], [2.0, 1.12, .36, .30, .4], [2.6, 1.02, .22, .12, .3]]      # carenagem do motor
	for j in M.size() - 1: var a := _anel(M[j], 10); var b := _anel(M[j + 1], 10); for i in 10: _face(g, "lataria", [a[i], a[(i + 1) % 10], b[(i + 1) % 10], b[i]], c2 if j == 0 else c1, Vector3(0, 1.1, (M[j][0] + M[j + 1][0]) * .5), 2)
	_tubo(g, "metal", Vector3(0, 1.5, -.1), Vector3(0, 2.28, -.1), .13, fe); _tubo(g, "metal", Vector3(.3, 1.30, 2.0), Vector3(.42, 1.36, 2.75), .13, Color("#4a4d50"))
	for s: float in [-1.0, 1.0]:      # deriva em duas partes, estabilizador e esquis
		var x := .07 * s; _face(g, "lataria", [Vector3(x, .95, 7.5), Vector3(x, .95, 8.35), Vector3(x * .5, 2.55, 9.05), Vector3(x * .5, 2.55, 8.45)], c1, Vector3(0, 1.6, 8.3)); _face(g, "lataria", [Vector3(x, 1.0, 7.8), Vector3(x, 1.0, 8.3), Vector3(x * .5, .15, 8.75), Vector3(x * .5, .15, 8.45)], c2, Vector3(0, .6, 8.3))
		_caixa(g, "lataria", Vector3(.72 * s, .82, 6.3), Vector3(1.2, .07, .62), c1); _caixa(g, "lataria", Vector3(1.33 * s, .86, 6.36), Vector3(.06, .62, .80), c2)
		var e := 1.22 * s; _tubo(g, "metal", Vector3(e, -1.62, -2.5), Vector3(e, -1.62, 2.0), .065, fe); _tubo(g, "metal", Vector3(e, -1.62, -2.5), Vector3(e, -1.34, -3.1), .065, fe)
		for z: float in [-1.6, 1.0]: _tubo(g, "metal", Vector3(.55 * s, -.70, z), Vector3(e, -1.60, z), .05, fe)
	for q in [[Vector3(0, 2.55, 8.45), Vector3(0, 2.55, 9.05)], [Vector3(0, .15, 8.45), Vector3(0, .15, 8.75)]]: _tubo(g, "lataria", q[0], q[1], .05, c2)
	for q in [[Vector3(0, 2.55, 9.05), Vector3(0, .95, 8.35), Vector3(0, .15, 8.75)], [Vector3(0, 2.55, 8.45), Vector3(0, .95, 7.5)]]: for i in q.size() - 1: _tubo(g, "lataria", q[i], q[i + 1], .05, c2, -1.0, 4)
	_tubo(g, "metal", Vector3(0, 1.55, 8.25), Vector3(.32, 1.55, 8.25), .08, fe); _mod[nm] = _fecha(g); return _mod[nm]
## pás e o disco quase invisível que elas deixam no ar. O principal gira em Y; o da cauda, em X.
static func malha_rotor(cauda: bool) -> ArrayMesh:
	var nm := "rotor_%s" % cauda; if _mod.has(nm): return _mod[nm]
	var g := {}; var n := 2 if cauda else 4; var r := .98 if cauda else 5.4; var esc := Color("#23272c"); var eixo := Vector3.RIGHT if cauda else Vector3.UP
	_tubo(g, "metal", eixo * -.10, eixo * .12, .10 if cauda else .20, Color("#8d949a"))
	for i in n:
		var b := Basis(eixo, i * TAU / n)
		if cauda: _caixa(g, "plastico", b * Vector3(0, r * .54, 0), Vector3(.03, r * .92, .15), esc, b)
		else: _caixa(g, "plastico", b * Vector3(r * .53, .03, 0), Vector3(r * .90, .045, .30), esc, b * Basis(Vector3.RIGHT, .10)); _caixa(g, "plastico", b * Vector3(r * .955, .03, 0), Vector3(r * .05, .05, .31), Color("#d9b53a"), b * Basis(Vector3.RIGHT, .10))
	var m := _fecha(g); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(.10, .11, .12, .15); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 1.0; mt.metallic_specular = .1; st.set_material(mt)
	for i in 28:
		for a: Vector2 in [Vector2.ZERO, Vector2.from_angle(i * TAU / 28.0) * r, Vector2.from_angle((i + 1) * TAU / 28.0) * r]: st.set_normal(eixo); st.add_vertex(Vector3(0, a.x, a.y) if cauda else Vector3(a.x, .03, a.y))
	st.commit(m); _mod[nm] = m; return m
## Lancha aberta de 7 m, sem nome: casco em V, para-brisa, bancos, toldo e motor de popa. Frente em -Z, linha d'água em y = 0.
static func malha_lancha(gente: bool) -> ArrayMesh:
	var nm := "lancha_%s" % gente; if _mod.has(nm): return _mod[nm]
	var g := {}; var br := Color("#eef0f1"); var fx := Color("#2f4a66"); var fu := Color("#27323d"); var cr := Color("#d8cdb8"); var fe := Color("#b4b9bd"); var esc := Color("#22262b")
	# seções: z, quilha y, quina x e y, borda x e y
	var S := [[-3.95, .74, .02, .80, .05, 1.10], [-3.35, .22, .36, .48, .58, 1.06], [-2.35, -.14, .78, .24, .98, 1.00], [-.95, -.32, 1.0, .10, 1.17, .94], [1.10, -.37, 1.04, .03, 1.21, .89], [3.05, -.35, 1.0, .01, 1.16, .86]]
	for j in S.size() - 1:
		var a: Array = S[j]; var b: Array = S[j + 1]; var ce := Vector3(0, .5, (a[0] + b[0]) * .5)
		for s: float in [-1.0, 1.0]:
			var qa := Vector3(0, a[1], a[0]); var qb := Vector3(0, b[1], b[0]); var na := Vector3(a[2] * s, a[3], a[0]); var nb := Vector3(b[2] * s, b[3], b[0]); var ba := Vector3(a[4] * s, a[5], a[0]); var bb := Vector3(b[4] * s, b[5], b[0]); var ma := na.lerp(ba, .62); var mb := nb.lerp(bb, .62); var ma2 := na.lerp(ba, .80); var mb2 := nb.lerp(bb, .80)
			_face(g, "lataria", [qa, qb, nb, na], fu, ce, 1 if s < 0.0 else 2); _face(g, "lataria", [na, nb, mb, ma], br, ce, 3); _face(g, "lataria", [ma, mb, mb2, ma2], fx, ce, 3); _face(g, "lataria", [ma2, mb2, bb, ba], br, ce, 3)
			if j < 3: _face(g, "lataria", [ba, bb, Vector3(0, b[5] + .10, b[0]), Vector3(0, a[5] + (.10 if j else .0), a[0])], br, Vector3(0, -2, ce.z), 4)      # convés da proa
			else:
				var ia := Vector3(.92 * s, a[5], a[0]); var ib := Vector3(.92 * s, b[5], b[0]); _face(g, "lataria", [ba, bb, ib, ia], br, Vector3(0, -2, ce.z)); _face(g, "plastico", [ia, ib, Vector3(ib.x, .30, ib.z), Vector3(ia.x, .30, ia.z)], cr, Vector3(5.0 * s, .6, ce.z))
	var u: Array = S[-1]; _face(g, "lataria", [Vector3(-u[2], u[3], u[0]), Vector3(-u[4], u[5], u[0]), Vector3(u[4], u[5], u[0]), Vector3(u[2], u[3], u[0]), Vector3(0, u[1], u[0])], br, Vector3(0, .4, 0))
	_face(g, "madeira", [Vector3(-.92, .30, -.95), Vector3(.92, .30, -.95), Vector3(.92, .30, 3.05), Vector3(-.92, .30, 3.05)], Color("#a5835c"), Vector3(0, -3, 1)); _face(g, "plastico", [Vector3(-.92, .30, -.95), Vector3(.92, .30, -.95), Vector3(.92, .94, -.95), Vector3(0, 1.04, -.95), Vector3(-.92, .94, -.95)], cr, Vector3(0, .6, -3)); _caixa(g, "lataria", Vector3(0, .58, 2.98), Vector3(1.84, .56, .12), br)
	for de: Vector3 in [Vector3(0, 0, 3), Vector3(0, 3, -4)]:      # para-brisa visto dos dois lados
		_face(g, "vidro_escuro", [Vector3(-.72, 1.0, -1.55), Vector3(.72, 1.0, -1.55), Vector3(.62, 1.58, -1.0), Vector3(-.62, 1.58, -1.0)], esc, de)
	for s: float in [-1.0, 1.0]:
		for de: Vector3 in [Vector3.ZERO, Vector3(5.0 * s, 1, 0)]: _face(g, "vidro_escuro", [Vector3(.72 * s, 1.0, -1.55), Vector3(1.02 * s, .95, -.35), Vector3(.94 * s, 1.36, -.35), Vector3(.62 * s, 1.58, -1.0)], esc, de)
		_caixa(g, "plastico", Vector3(.46 * s, .55, .35), Vector3(.56, .50, .56), cr); _caixa(g, "plastico", Vector3(.46 * s, 1.02, .62), Vector3(.56, .52, .12), cr, Basis(Vector3.RIGHT, .12))
		for z: float in [-.30, 1.75]: _tubo(g, "metal", Vector3(1.02 * s, .90, z), Vector3(.86 * s, 2.12, z + .12), .028, fe, -1.0, 4)
		_tubo(g, "metal", Vector3(.10 * s, 1.42, -3.75), Vector3(.92 * s, 1.36, -2.0), .024, fe, -1.0, 4)
		for q in [[.12, 1.08, -3.7, 1.42], [.55, 1.05, -2.85, 1.39], [.90, .99, -2.0, 1.36]]: _tubo(g, "metal", Vector3(q[0] * s, q[1], q[2]), Vector3(q[0] * s, q[3], q[2]), .022, fe, -1.0, 4)
	_caixa(g, "plastico", Vector3(0, 2.15, .80), Vector3(1.90, .07, 2.35), br); _caixa(g, "plastico", Vector3(0, .52, 2.45), Vector3(1.7, .44, .62), cr); _caixa(g, "plastico", Vector3(0, .92, 2.80), Vector3(1.7, .42, .14), cr); _caixa(g, "plastico", Vector3(.46, .82, -.60), Vector3(.62, .62, .34), br); _tubo(g, "metal", Vector3(.46, 1.10, -.38), Vector3(.46, 1.14, -.33), .19, esc, -1.0, 8)
	_caixa(g, "plastico", Vector3(0, 1.02, 3.42), Vector3(.46, .52, .62), esc); _caixa(g, "plastico", Vector3(0, .30, 3.40), Vector3(.20, 1.10, .30), esc); _caixa(g, "metal", Vector3(0, 1.31, 3.42), Vector3(.38, .06, .5), fe)
	if gente:      # quem pilota e um passageiro no banco de trás
		for q in [[Vector3(.46, .80, .30), Color("#c8452f"), Color("#8a5a3c")], [Vector3(-.45, .76, 2.45), Color("#e3b23c"), Color("#c89272")]]:
			var o: Vector3 = q[0]; _tubo(g, "plastico", o, o + Vector3(0, .56, .03), .20, q[1], .17, 8); _tubo(g, "plastico", o + Vector3(0, .56, .03), o + Vector3(0, .66, .02), .07, q[2]); _tubo(g, "plastico", o + Vector3(0, .64, .0), o + Vector3(0, .78, .0), .085, q[2], .125, 8); _tubo(g, "plastico", o + Vector3(0, .78, .0), o + Vector3(0, .92, .0), .125, Color("#2b211b"), .06, 8)
			for s: float in [-1.0, 1.0]: _tubo(g, "plastico", o + Vector3(.21 * s, .50, .02), o + Vector3(.17 * s, .30, -.42), .055, q[2], .045); _tubo(g, "plastico", o + Vector3(.11 * s, .04, -.02), o + Vector3(.13 * s, .02, -.42), .09, Color("#34405a"), .07); _tubo(g, "plastico", o + Vector3(.13 * s, .02, -.42), o + Vector3(.13 * s, -.42, -.46), .065, q[2], .05)
	_mod[nm] = _fecha(g); return _mod[nm]
## Batida do rotor: ruído grave em pulsos, com um fio de turbina. Meio segundo e pouco, em laço sem emenda.
static func som_rotor() -> AudioStreamWAV:
	if _mod.has("som"): return _mod["som"]
	var tx := 11025; var n := 6615; var d := PackedByteArray(); d.resize(n * 2); var r := RandomNumberGenerator.new(); r.seed = 3; var ru := PackedFloat32Array(); ru.resize(n); var g1 := 0.0; var g2 := 0.0
	for i in n: ru[i] = r.randf_range(-1.0, 1.0)
	for i in range(-600, n):      # 8 pás passam a cada volta do laço; o começo repete o fim para o filtro emendar
		var x := ru[posmod(i, n)]; g1 += (x - g1) * .22; g2 += (g1 - g2) * .10; if i < 0: continue
		var u := fmod(i * 8.0 / n, 1.0); var pu := minf(u / .06, 1.0) * exp(-u * 5.5); var s := (g2 * 5.2 + sin(u * TAU * 2.4) * .55) * pu + g1 * .10 + sin(i * TAU * 420.0 / n) * .025
		d.encode_s16(i * 2, int(clampf(s * .72, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = tx; w.data = d; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = n; _mod["som"] = w; return w
