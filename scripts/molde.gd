class_name Molde extends RefCounted
## Junta paredes, caixas, tubos e perfis por nó e material, como a tools/malha.py faz fora do jogo. Cada linha de execução usa o seu; Obra junta todos no fim.
## Quatro cantos sempre em sentido anti-horário, vistos de fora. O relevo das texturas pede a tangente: ela segue o lado a -> b.
class Saco:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var i := PackedInt32Array()
	func quatro(a: Vector3, b: Vector3, p: Vector3, d: Vector3, no: Vector3, tg: Vector3, cor: Color, ua: Vector2, ub: Vector2, up: Vector2, ud: Vector2) -> void:
		var k := v.size(); v.append(a); v.append(b); v.append(p); v.append(d); n.append(no); n.append(no); n.append(no); n.append(no)
		for _j in 4: t.append(tg.x); t.append(tg.y); t.append(tg.z); t.append(1.0)
		c.append(cor); c.append(cor); c.append(cor); c.append(cor); u.append(ua); u.append(ub); u.append(up); u.append(ud)
		i.append(k); i.append(k + 2); i.append(k + 1); i.append(k); i.append(k + 3); i.append(k + 2)
	func tres(a: Vector3, b: Vector3, p: Vector3, no: Vector3, tg: Vector3, cor: Color, ua: Vector2, ub: Vector2, up: Vector2) -> void:
		var k := v.size(); v.append(a); v.append(b); v.append(p); n.append(no); n.append(no); n.append(no)
		for _j in 3: t.append(tg.x); t.append(tg.y); t.append(tg.z); t.append(1.0)
		c.append(cor); c.append(cor); c.append(cor); u.append(ua); u.append(ub); u.append(up); i.append(k); i.append(k + 2); i.append(k + 1)
	func arrays() -> Array: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = i; return a
## As mesmas famílias de tools/importa_pista.gd: cada uma some de uma distância (Pista._alcances).
const FAMILIA := {"moldura": "miudo", "ferro": "miudo", "gradil": "miudo", "esquadria": "miudo", "madeira": "miudo", "tecido": "miudo", "plastico": "medio", "metal": "medio", "metal_velho": "medio", "vidro_simples": "medio", "emissivo_letra": "letra"}
var sacos := {}      # nó -> {material -> Saco}
var g1 := 85.0; var g2 := 42.5
var T := Transform3D.IDENTITY      # referencial do que está sendo desenhado
var _no := ""; var _onde := Vector2i.ZERO; var _perto := Vector2i.ZERO; var _ja := {}
func no(nome: String) -> void: _no = nome; _ja = {}
## Um prédio: o que ele tem se reparte entre o quarteirão (85 m) e os pedaços miúdos (42,5 m) onde está o meio dele.
func predio(x: float, z: float) -> void: _no = ""; _onde = Vector2i(floori(x / g1), floori(z / g1)); _perto = Vector2i(floori(x / g2), floori(z / g2)); _ja = {}
func saco(mat: String) -> Saco:
	var s = _ja.get(mat)
	if s != null: return s
	var nome := _no
	if nome == "": var f: String = FAMILIA.get(mat, "predio"); var k := _onde if f == "predio" else _perto; nome = "%s_%d_%d" % [f, k.x, k.y]
	var d: Dictionary = sacos.get_or_add(nome, {}); s = d.get(mat)
	if s == null: s = Saco.new(); d[mat] = s
	_ja[mat] = s; return s
func aresta(a: Vector2, b: Vector2, y: float) -> void:      # x ao longo da parede, y para cima, z para fora
	var e := (b - a).normalized(); var ex := Vector3(e.x, 0, e.y); T = Transform3D(Basis(ex, Vector3.UP, ex.cross(Vector3.UP)), Vector3(a.x, y, a.y))
func solta() -> void: T = Transform3D.IDENTITY

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	var h := a.distance_to(d); var w := a.distance_to(b); quad_uv(mat, a, b, c, d, cor, Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2.ZERO)
func quad_uv(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	a = T * a; b = T * b; c = T * c; d = T * d; var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-12: n = (c - b).cross(d - b)
	if n.length_squared() < 1e-12: return
	saco(mat).quatro(a, b, c, d, n.normalized(), (b - a).normalized(), cor, ua, ub, uc, ud)
## Caixa de centro o e tamanho t; faces: as que aparecem (X, x, Y, y, Z, z; maiúscula é o lado positivo).
func caixa(mat: String, o: Vector3, t: Vector3, cor: Color, faces := "xXyYzZ", giro := 0.0) -> void:
	var s := saco(mat); var b := T.basis if giro == 0.0 else T.basis * Basis(Vector3.UP, giro); var x := b.x * t.x * .5; var y := b.y * t.y * .5; var z := b.z * t.z * .5; var c := T * o; var nx := b.x; var ny := b.y; var nz := b.z
	for f in faces:
		match f:
			"Z": s.quatro(c - x - y + z, c + x - y + z, c + x + y + z, c - x + y + z, nz, nx, cor, Vector2(0, t.y), Vector2(t.x, t.y), Vector2(t.x, 0), Vector2.ZERO)
			"z": s.quatro(c + x - y - z, c - x - y - z, c - x + y - z, c + x + y - z, -nz, -nx, cor, Vector2(0, t.y), Vector2(t.x, t.y), Vector2(t.x, 0), Vector2.ZERO)
			"X": s.quatro(c + x - y + z, c + x - y - z, c + x + y - z, c + x + y + z, nx, -nz, cor, Vector2(0, t.y), Vector2(t.z, t.y), Vector2(t.z, 0), Vector2.ZERO)
			"x": s.quatro(c - x - y - z, c - x - y + z, c - x + y + z, c - x + y - z, -nx, nz, cor, Vector2(0, t.y), Vector2(t.z, t.y), Vector2(t.z, 0), Vector2.ZERO)
			"Y": s.quatro(c - x + y + z, c + x + y + z, c + x + y - z, c - x + y - z, ny, nx, cor, Vector2(0, t.z), Vector2(t.x, t.z), Vector2(t.x, 0), Vector2.ZERO)
			"y": s.quatro(c - x - y - z, c + x - y - z, c + x - y + z, c - x - y + z, -ny, nx, cor, Vector2(0, t.z), Vector2(t.x, t.z), Vector2(t.x, 0), Vector2.ZERO)
## Painel só com frente, com a textura no tamanho pedido.
func painel(mat: String, x0: float, x1: float, y0: float, y1: float, z: float, cor: Color, u0 := 0.0, v0 := 0.0, u1 := 1.0, v1 := 1.0) -> void:
	quad_uv(mat, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), cor, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0))
## Paredes de um contorno (horário visto de cima, como vêm de Cidade.predios), com a medida em metros na textura.
func paredes(mat: String, p: PackedVector2Array, y0: float, y1: float, cor: Color) -> void:
	var n := p.size(); var h := y1 - y0
	for i in n:
		var a := p[i]; var b := p[(i + 1) % n]; var l := a.distance_to(b)
		if l > .05: quad_uv(mat, Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), cor, Vector2.ZERO, Vector2(l, 0), Vector2(l, -h), Vector2(0, -h))
## Tampa plana de um contorno simples.
func tampa(mat: String, p: PackedVector2Array, y: float, cor: Color, baixo := false, escala := 1.0) -> void:
	var q := Geometry2D.triangulate_polygon(p); var s := saco(mat); var nn := (T.basis * Vector3.UP).normalized() * (-1.0 if baixo else 1.0); var tg := (T.basis * Vector3.RIGHT).normalized()
	for k in range(0, q.size(), 3):
		var a := p[q[k]]; var b := p[q[k + 1]]; var c := p[q[k + 2]]
		if ((b - a).cross(c - a) > 0.0) != baixo: var x := b; b = c; c = x
		s.tres(T * Vector3(a.x, y, a.y), T * Vector3(b.x, y, b.y), T * Vector3(c.x, y, c.y), nn, tg, cor, a * escala, b * escala, c * escala)
## Perfil recortado em pé (frontão, arco, placa), com espessura: desenhado no plano da parede, x para o lado e y para cima.
func perfil(mat: String, p: PackedVector2Array, o: Vector3, fundo: float, cor: Color, lados := true) -> void:
	if Geometry2D.is_polygon_clockwise(p): p = p.duplicate(); p.reverse()
	var q := Geometry2D.triangulate_polygon(p); var s := saco(mat); var nn := T.basis.z.normalized(); var tg := T.basis.x.normalized(); var z := Vector3(0, 0, fundo)
	for k in range(0, q.size(), 3):
		var a := p[q[k]]; var b := p[q[k + 1]]; var c := p[q[k + 2]]
		if (b - a).cross(c - a) < 0.0: var x := b; b = c; c = x
		s.tres(T * (o + Vector3(a.x, a.y, fundo)), T * (o + Vector3(b.x, b.y, fundo)), T * (o + Vector3(c.x, c.y, fundo)), nn, tg, cor, Vector2(a.x, -a.y), Vector2(b.x, -b.y), Vector2(c.x, -c.y))
	if not lados: return
	var n := p.size(); var area := 0.0; for i in n: area += p[i].cross(p[(i + 1) % n])
	for i in n:
		var a := p[i]; var b := p[(i + 1) % n]; if area < 0.0: var x := a; a = b; b = x
		quad(mat, o + Vector3(a.x, a.y, 0), o + Vector3(b.x, b.y, 0), o + Vector3(b.x, b.y, 0) + z, o + Vector3(a.x, a.y, 0) + z, cor)
## Cano ou fio de poucos lados, por uma linha de pontos.
func tubo(mat: String, p: PackedVector3Array, r: float, cor: Color, lados := 6) -> void:
	var s := saco(mat); var n := p.size(); var ant := PackedVector3Array()
	for i in n:
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized(); var e := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized(); var f := e.cross(d); var an := PackedVector3Array()
		for k in lados: var a := TAU * k / lados; an.append(p[i] + (e * cos(a) + f * sin(a)) * r)
		if i > 0:
			for k in lados:
				var k2 := (k + 1) % lados; var a := T * ant[k]; var b := T * ant[k2]; var c := T * an[k2]; var g := T * an[k]; var m := (b - a).cross(g - a).normalized(); var fora := (a + b) * .5 - T * p[i - 1]
				if m.dot(fora) < 0.0: s.quatro(b, a, g, c, -m, (a - b).normalized(), cor, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
				else: s.quatro(a, b, c, g, m, (b - a).normalized(), cor, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		ant = an
## Peça torneada: perfil [(raio, altura)...] de baixo para cima.
func torno(mat: String, pf: PackedVector2Array, o: Vector3, cor: Color, lados := 8) -> void:
	var s := saco(mat)
	for i in pf.size() - 1:
		var a := pf[i]; var b := pf[i + 1]; var inc := Vector2(b.y - a.y, a.x - b.x).normalized()
		for k in lados:
			var g := TAU * k / lados; var h := TAU * (k + 1) / lados; var u := Vector3(cos(g), 0, -sin(g)); var w := Vector3(cos(h), 0, -sin(h)); var m := ((u + w).normalized() * inc.x + Vector3.UP * inc.y).normalized()
			s.quatro(T * (o + u * a.x + Vector3.UP * a.y), T * (o + w * a.x + Vector3.UP * a.y), T * (o + w * b.x + Vector3.UP * b.y), T * (o + u * b.x + Vector3.UP * b.y), T.basis * m, (T.basis * (w - u)).normalized(), cor, Vector2(g, -a.y), Vector2(h, -a.y), Vector2(h, -b.y), Vector2(g, -b.y))
## Cópia de uma malha pronta (letra, objeto), posta no lugar: V, N, UV e índices já soltos.
func copia(mat: String, a: Array, t: Transform3D, cor: Color) -> void:
	var s := saco(mat); var k := s.v.size(); var tt := T * t; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; s.v.append_array(tt * v); s.n.append_array(Transform3D(tt.basis.orthonormalized(), Vector3.ZERO) * n); var q := v.size(); var cc := PackedColorArray(); cc.resize(q); cc.fill(cor); s.c.append_array(cc)
	var tg := tt.basis.x.normalized(); for _j in q: s.t.append(tg.x); s.t.append(tg.y); s.t.append(tg.z); s.t.append(1.0)
	if a[Mesh.ARRAY_TEX_UV]: s.u.append_array(a[Mesh.ARRAY_TEX_UV])
	else: var uu := PackedVector2Array(); uu.resize(q); s.u.append_array(uu)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(q))
	for j in ix: s.i.append(k + j)
## Junta outro molde a este. Os dois não podem ter o mesmo nó sendo mexido ao mesmo tempo.
func soma(o: Molde) -> void:
	for nome: String in o.sacos:
		var d: Dictionary = sacos.get_or_add(nome, {})
		for mat: String in o.sacos[nome]:
			var b: Saco = o.sacos[nome][mat]; var a: Saco = d.get(mat)
			if a == null: d[mat] = b; continue
			var k := a.v.size(); a.v.append_array(b.v); a.n.append_array(b.n); a.t.append_array(b.t); a.c.append_array(b.c); a.u.append_array(b.u); for j in b.i: a.i.append(k + j)
func triangulos() -> int:
	var t := 0
	for d: Dictionary in sacos.values():
		for s: Saco in d.values(): t += s.i.size() / 3
	return t
