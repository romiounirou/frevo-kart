class_name Rotas extends RefCounted
## Caminhos pelas ruas do mundo aberto. O mapa de colisão vira uma grade de dois metros e a busca roda noutro núcleo: quem pede recebe a linha alguns quadros depois.
## Serve à linha do minimapa, aos conhecidos que passeiam e aos rachas.
const CEL := 2.0
var m: Mundo; var a := AStarGrid2D.new(); var pronto := false; var _t := -1; var _fila := []; var _vez := {}
func _init(mu: Mundo) -> void: m = mu; _t = WorkerThreadPool.add_task(_monta, false, "grade das ruas")
func _monta() -> void:
	var w := int(m.L * m.res / CEL); var h := int(m.A * m.res / CEL); a.region = Rect2i(0, 0, w, h); a.cell_size = Vector2(CEL, CEL); a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; a.update()
	for j in h:
		for i in w:
			var x := m.x0 + (i + .5) * CEL; var z := m.z0 + (j + .5) * CEL; var k := m._k(x, z); var d := (float(m.m[k]) - 128.0) * .1; var tp := m.m[k + 1] & 15; var c := Vector2i(i, j)
			if d < 1.5 or m.m[k + 2] <= 127 or tp == 5: a.set_point_solid(c); continue
			var p: float = [1.0, 4.0, 5.0, 2.6, 4.0, 9.0][mini(tp, 5)]; if d < 3.0: p += (3.0 - d) * .9
			a.set_point_weight_scale(c, p)
## `volta` recebe um PackedVector2Array com um ponto a cada dois metros; vazio quando não há caminho.
## rumo: para onde quem pede está virado; na cidade inteira, o caminho de preferência não começa por uma meia-volta.
func pede(de: Vector3, para: Vector3, volta: Callable, rumo := Vector3.ZERO) -> void: _fila.append([Vector2(de.x, de.z), Vector2(para.x, para.z), volta, Vector2(rumo.x, rumo.z), _nivel(de), _nivel(para)])
## A quantos metros do chão está uma das pontas: na cidade inteira há viaduto, e o mesmo ponto do mapa tem duas ruas.
func _nivel(_o: Vector3) -> float: return 0.0
func passo() -> void:
	if _t >= 0:
		if not WorkerThreadPool.is_task_completed(_t): return
		WorkerThreadPool.wait_for_task_completion(_t); _t = -1; pronto = true
		if _vez.size(): var v: Dictionary = _vez; _vez = {}; if (v.volta as Callable).is_valid(): v.volta.call(v.rota)
	if _t < 0 and _fila.size(): var q: Array = _fila.pop_front(); _vez = {"volta": q[2], "rota": PackedVector2Array(), "na": q[4], "nb": q[5]}; _t = WorkerThreadPool.add_task(_acha.bind(q[0], q[1], _vez, q[3]), true, "caminho")
func fecha() -> void:
	_fila.clear(); if _t >= 0: WorkerThreadPool.wait_for_task_completion(_t); _t = -1
func _cel(o: Vector2) -> Vector2i:
	var c := Vector2i(int((o.x - m.x0) / CEL), int((o.y - m.z0) / CEL)); var r := a.region
	for k in 9:      # o ponto pode estar encostado numa parede: serve a célula livre mais próxima
		var melhor := Vector2i(-1, -1); var md := 1e9
		for i in range(-k, k + 1):
			for j in range(-k, k + 1):
				if maxi(absi(i), absi(j)) != k: continue
				var q := c + Vector2i(i, j); if r.has_point(q) and not a.is_point_solid(q) and Vector2(i, j).length_squared() < md: md = Vector2(i, j).length_squared(); melhor = q
		if melhor.x >= 0: return melhor
	return Vector2i(-1, -1)
func _acha(de: Vector2, para: Vector2, sai: Dictionary, _rumo := Vector2.ZERO) -> void:
	var c0 := _cel(de); var c1 := _cel(para); if c0.x < 0 or c1.x < 0: return
	var l := a.get_id_path(c0, c1, false); if l.size() < 2: return
	var p := PackedVector2Array(); for c in l: p.append(Vector2(m.x0 + (c.x + .5) * CEL, m.z0 + (c.y + .5) * CEL))
	sai.rota = _alisa(p)
## tira os degraus da grade: corta caminho onde a rua deixa e arredonda as esquinas
func _alisa(p: PackedVector2Array) -> PackedVector2Array:
	var q := PackedVector2Array([p[0]]); var i := 0
	while i < p.size() - 1:
		var j := mini(i + 16, p.size() - 1)
		while j > i + 1 and not _reto(p[i], p[j]): j -= 1
		q.append(p[j]); i = j
	var r := PackedVector2Array([q[0]]); var falta := CEL
	for k in q.size() - 1:
		var d := q[k].distance_to(q[k + 1]); var t := falta
		while t <= d: r.append(q[k].lerp(q[k + 1], t / d)); t += CEL
		falta = t - d
	for v in 4:
		var n := r.duplicate()
		for k in range(1, r.size() - 1):
			var b := mini(2, mini(k, r.size() - 1 - k)); var w := (r[k - b] + r[k + b] + r[k]) / 3.0; if m.dist(w.x, w.y) > minf(2.0, m.dist(r[k].x, r[k].y)): n[k] = w
		r = n
	return r
func _reto(o: Vector2, d: Vector2) -> bool:
	var n := maxi(1, int(o.distance_to(d))); var rua := m.tipo(o.x, o.y) == 0
	for k in n + 1:
		var w := o.lerp(d, float(k) / n); if m.dist(w.x, w.y) < 1.9 or (rua and m.tipo(w.x, w.y) != 0): return false
	return true
static func comp(r: PackedVector2Array) -> float:
	var c := 0.0
	for i in r.size() - 1: c += r[i].distance_to(r[i + 1])
	return c
