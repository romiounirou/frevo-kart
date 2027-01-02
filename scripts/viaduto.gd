class_name Viaduto extends RefCounted
## O desenho de um viaduto: tabuleiro em cima de pilares, mureta dos dois lados e rampa com parede até o chão. Serve à cidade aberta (Quadra) e ao Corra na sua rua (Obra).
## Quem pede é uma Obra; é ela quem diz o que já existe em volta: v_dentro, v_chao, v_vizinha e v_livre.
const GROSSO := 1.3      # da pista à face de baixo da viga, no máximo
const MURETA := .42; const ALTO := .85
const VAO := 13      # de pilar a pilar, em passos de dois metros
const CORES := ["#d6d0c2", "#cfccc3", "#dad3c3", "#d0cdc8"]

## Tudo o que se vê de um trecho que sai do chão. inst: onde pôr os postes de luz.
static func faz(o: Obra, m: Molde, r: Acervo.Rua, inst: Array) -> void:
	var cor := Color(CORES[r.t % CORES.size()]); var i := 0; var n := r.n
	while i < n - 1:
		var md := r.modo(i)
		if md < 2 or not o.v_perto(r.C[i]): i += 1; continue
		var viz := [o.v_vizinha(r, _beira(r, i, -1.0), _meio(r, i)), o.v_vizinha(r, _beira(r, i, 1.0), _meio(r, i))]; var j := i + 1
		# pedaços retos seguidos viram um só, sempre dentro do mesmo grupo de quatro: assim duas quadras vizinhas cortam a fita nos mesmos pontos
		while j % 4 != 0 and j < n - 1 and r.modo(j) == md and r.D[i].dot(r.D[j + 1]) > .9996 and absf(r.hw[j + 1] - r.hw[i]) < .05 and absf(r.y[j + 1] + r.y[j - 1] - 2.0 * r.y[j]) < .012:
			if o.v_vizinha(r, _beira(r, j, -1.0), _meio(r, j)) != viz[0] or o.v_vizinha(r, _beira(r, j, 1.0), _meio(r, j)) != viz[1]: break
			j += 1
		if o.v_dentro((r.C[i] + r.C[j]) * .5): _pedaco(o, m, r, i, j, md, viz, cor)
		i = j
	for p: Array in pilares(o, r): if o.v_dentro(p[0]): _pilar(o, m, r, p, cor)
	var k := 9; var lado := 1.0 if r.t % 2 else -1.0
	while k < n - 2:
		var s := lado * (1.0 if (k / 15) % 2 else -1.0); var p := r.C[k] + r.NR[k] * s * (r.hw[k] + .24)
		if r.modo(k) >= 2 and o.v_dentro(p) and not o.v_vizinha(r, p, r.y[k]): inst.append(["poste", p.x, p.y, r.y[k] + .45, .94, atan2(r.NR[k].y * s, -r.NR[k].x * s)])
		k += 15
static func _beira(r: Acervo.Rua, i: int, s: float) -> Vector2: return (r.C[i] + r.C[i + 1]) * .5 + (r.NR[i] + r.NR[i + 1]) * .5 * s * ((r.hw[i] + r.hw[i + 1]) * .5 + .2)
static func _meio(r: Acervo.Rua, i: int) -> float: return (r.y[i] + r.y[i + 1]) * .5
static func _pedaco(o: Obra, m: Molde, r: Acervo.Rua, i: int, j: int, md: int, viz: Array, cor: Color) -> void:
	m.no("viaduto"); var A := r.C[i]; var B := r.C[j]; var na := r.NR[i]; var nb := r.NR[j]; var h0 := r.hw[i]; var h1 := r.hw[j]; var dy := (r.t % 7) * .003; var ya := r.y[i] + dy; var yb := r.y[j] + dy; var ga := o.v_chao(A); var gb := o.v_chao(B); var u0 := i * 2.0; var u1 := j * 2.0
	if not r.pista:
		var a := A - na * h0; var b := A + na * h0; var c := B + nb * h1; var d := B - nb * h1; var z := o.v_zero(); var va := Vector3(a.x, ya, a.y); var vb := Vector3(b.x, ya, b.y); var vc := Vector3(c.x, yb, c.y); var vd := Vector3(d.x, yb, d.y)
		m.saco("asfalto_rua").quatro(va, vb, vc, vd, (vb - va).cross(vd - va).normalized(), Vector3.RIGHT, Color.WHITE, a - z, b - z, c - z, d - z)
	# uma tira ao longo da rua: de (lateral, altura) a (lateral, altura), no começo e no fim do pedaço; a face olha para fora de quem percorre o perfil do meio para a beira
	var tira := func(mat: String, s: float, l0: float, y0: float, l1: float, y1: float, v0: float, v1: float, co: Color, f0 := 0.0, f1 := 0.0) -> void:
		var p0 := A + na * s * (h0 + l0); var p1 := A + na * s * (h0 + l1); var q0 := B + nb * s * (h1 + l0); var q1 := B + nb * s * (h1 + l1)
		var e0 := Vector3(p0.x, ya + y0, p0.y); var e1 := Vector3(p1.x, ya + y1 + f0, p1.y); var g0 := Vector3(q0.x, yb + y0, q0.y); var g1 := Vector3(q1.x, yb + y1 + f1, q1.y)
		if s > 0.0: m.quad_uv(mat, e0, e1, g1, g0, co, Vector2(v0, u0), Vector2(v1, u0), Vector2(v1, u1), Vector2(v0, u1))
		else: m.quad_uv(mat, e1, e0, g0, g1, co, Vector2(-v1, u0), Vector2(-v0, u0), Vector2(-v0, u1), Vector2(-v1, u1))
	var t0 := clampf(ya - ga - 1.0, .7, GROSSO); var t1 := clampf(yb - gb - 1.0, .7, GROSSO); var dentro := minf(1.5, h0 * .36); var claro := cor.lightened(.18)
	for s: float in [-1.0, 1.0]:
		var aberto: bool = viz[0 if s < 0.0 else 1]; var x := 0.0 if aberto else MURETA
		if not aberto: tira.call("concreto", s, 0.0, 0.0, .12, .28, 0.0, .3, claro); tira.call("concreto", s, .12, .28, .2, ALTO, .3, .88, claro); tira.call("concreto", s, .2, ALTO, MURETA, ALTO, .88, 1.1, claro)
		var topo := 0.0 if aberto else ALTO
		if md == 3:      # a parede da rampa vai até meio metro abaixo do chão
			var w0 := A + na * s * (h0 + x); var w1 := B + nb * s * (h1 + x); tira.call("concreto", s, x, topo, x, -.30, 0.0, topo + .30, claro); tira.call("concreto", s, x, -.30, x, -.30, 1.2, 1.2 + ya - ga, cor, minf(0.0, o.v_chao(w0) - .5 - ya + .30), minf(0.0, o.v_chao(w1) - .5 - yb + .30)); continue
		tira.call("concreto", s, x, topo, x, -.30, 0.0, topo + .30, claro); tira.call("concreto", s, x, -.30, -dentro, -.44, 0.0, dentro + x, cor.darkened(.12))
		tira.call("concreto", s, -dentro, -.44, -dentro, 0.0, 0.0, t0 - .44, cor, -t0, -t1)
	if md == 2: _fundo(m, A, B, na, nb, h0, h1, dentro, ya - t0, yb - t1, u0, u1, cor.darkened(.16))
	# onde a rampa acaba e os pilares começam, uma parede fecha o vão de um lado a outro
	if md == 3:
		for e: Array in [[i - 1, A, na * (h0 + MURETA), ya, ga, -1.0], [j, B, nb * (h1 + MURETA), yb, gb, 1.0]]:
			if e[0] < 0 or e[0] >= r.n - 1 or r.modo(e[0]) != 2: continue
			var p: Vector2 = e[1]; var w: Vector2 = e[2] * (e[5] as float); var y: float = e[3]; var g: float = minf(e[4], minf(o.v_chao(p - w), o.v_chao(p + w))) - .5
			if g < y - .5: m.quad_uv("concreto", Vector3(p.x + w.x, g, p.y + w.y), Vector3(p.x - w.x, g, p.y - w.y), Vector3(p.x - w.x, y - .28, p.y - w.y), Vector3(p.x + w.x, y - .28, p.y + w.y), cor.darkened(.08), Vector2(0, 0), Vector2(w.length() * 2.0, 0), Vector2(w.length() * 2.0, y - .28 - g), Vector2(0, y - .28 - g))
	# a faixa branca da beira, dos dois lados
	for s: float in [-1.0, 1.0]:
		if r.pista or viz[0 if s < 0.0 else 1] or h0 < 2.4 or h1 < 2.4: continue
		tira.call("tinta", s, -.34, .012, -.22, .012, 0.0, .12, Color("#e6e1d0"))
	# o começo e o fim do trecho: a mureta acaba numa face, e a pista num degrau fechado
	for e: Array in [[i - 1, A, na, h0, ya, -1.0], [j, B, nb, h1, yb, 1.0]]:
		if e[0] >= 0 and e[0] < r.n - 1 and r.modo(e[0]) >= 2 or (e[0] < 0 or e[0] >= r.n - 1) and r.ponte[0 if e[0] < 0 else r.n - 1] >= 2: continue
		var p: Vector2 = e[1]; var w: Vector2 = e[2] * e[3]; var y: float = e[4]; var l := p - w; var q := p + w; if e[5] < 0.0: var tr := l; l = q; q = tr
		m.quad("concreto", Vector3(q.x, y - .6, q.y), Vector3(l.x, y - .6, l.y), Vector3(l.x, y, l.y), Vector3(q.x, y, q.y), cor)
		for s: float in [-1.0, 1.0]:
			if viz[0 if s < 0.0 else 1]: continue
			var k0: Vector2 = p + (e[2] as Vector2) * s * (e[3] as float); var k1: Vector2 = p + (e[2] as Vector2) * s * ((e[3] as float) + MURETA); if (s > 0.0) == (e[5] > 0.0): var tr2 := k0; k0 = k1; k1 = tr2
			m.quad("concreto", Vector3(k0.x, y - .6, k0.y), Vector3(k1.x, y - .6, k1.y), Vector3(k1.x, y + ALTO, k1.y), Vector3(k0.x, y + ALTO, k0.y), claro)
## A face de baixo, de viga a viga.
static func _fundo(m: Molde, A: Vector2, B: Vector2, na: Vector2, nb: Vector2, h0: float, h1: float, dentro: float, ya: float, yb: float, u0: float, u1: float, cor: Color) -> void:
	var a := A - na * (h0 - dentro); var b := A + na * (h0 - dentro); var c := B + nb * (h1 - dentro); var d := B - nb * (h1 - dentro); var w := (h0 - dentro) * 2.0
	m.quad_uv("concreto", Vector3(b.x, ya, b.y), Vector3(a.x, ya, a.y), Vector3(d.x, yb, d.y), Vector3(c.x, yb, c.y), cor, Vector2(0, u0), Vector2(w, u0), Vector2(w, u1), Vector2(0, u1))

# ---------------------------------------------------------------- pilares
## Onde ficam os pilares: [lugar do meio, ponto da fita, distância das colunas até o meio]. De vinte e seis em vinte e seis metros; se ali embaixo passa uma rua, um pouco antes ou depois dela.
static func pilares(o: Obra, r: Acervo.Rua) -> Array:
	var s := []
	for k in range(6, r.n - 1, VAO):
		if not o.v_perto(r.C[k]): continue
		for d: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
			var i := k + d; if i < 1 or i >= r.n - 1 or r.modo(i) != 2 or r.modo(i - 1) != 2: continue
			var y := r.y[i]; var lat := r.hw[i] * .52 if r.hw[i] > 4.6 else 0.0; var ok := true
			for l: float in ([-lat, lat] if lat > 0.0 else [0.0]): ok = ok and o.v_livre(r, r.C[i] + r.NR[i] * l, 1.3, y)
			if ok: s.append([r.C[i], i, lat]); break
	return s
static func _pilar(o: Obra, m: Molde, r: Acervo.Rua, p: Array, cor: Color) -> void:
	var i: int = p[1]; var lat: float = p[2]; var c: Vector2 = p[0]; var g := o.v_chao(c); var y := r.y[i]; var t := clampf(y - g - 1.0, .7, GROSSO); var gi := atan2(-r.D[i].y, r.D[i].x); var topo := y - t; var larg := (r.hw[i] - minf(1.5, r.hw[i] * .36)) * 2.0; m.no("viaduto")
	var trav := clampf(topo - g - 3.6, .25, .85); m.caixa("concreto", Vector3(c.x, topo - trav * .5, c.y), Vector3(1.25, trav, larg), cor.darkened(.05), "xXyzZ", gi)      # a travessa, de viga a viga
	for l: float in ([-lat, lat] if lat > 0.0 else [0.0]):
		var q := c + r.NR[i] * l; var w := Vector2(.95, 1.15) if lat > 0.0 else Vector2(1.0, 1.7); var gq := o.v_chao(q); m.caixa("concreto", Vector3(q.x, (gq - .6 + topo - trav) * .5, q.y), Vector3(w.x, topo - trav - gq + .6, w.y), cor, "xXzZ", gi)
		for b in 4: m.caixa("tinta", Vector3(q.x, gq + .16 + b * .27, q.y), Vector3(w.x + .03, .27, w.y + .03), Color("#e8b82a") if b % 2 == 0 else Color("#26282b"), "xXzZ", gi)
		o.v_coluna(q, maxf(w.x, w.y) * .5 + .08, topo - trav)
## Frase pintada na parede da rampa, como nos muros da cidade.
static func pintura(o: Obra, m: Molde, r: Acervo.Rua) -> void:
	for k in range(10, r.n - 6, 23):
		if r.modo(k) != 3 or r.modo(k - 2) != 3 or r.modo(k + 2) != 3: continue
		var s := 1.0 if (k / 23 + r.t) % 2 else -1.0; var v := r.NR[k] * s; var p := r.C[k] + v * (r.hw[k] + MURETA + .02); if not o.v_dentro(p) or r.D[k - 2].dot(r.D[k + 2]) < .9985 or o.v_vizinha(r, p, r.y[k]): continue
		var g := o.v_chao(p); var t: String = Quarteirao.FRASES[(r.t * 7 + k) % Quarteirao.FRASES.size()]; if r.y[k] - g < 2.3 or not Fachadas.letras.has(t): continue
		m.no("viaduto"); m.T = Transform3D(Basis(Vector3(v.y, 0, -v.x), Vector3.UP, Vector3(v.x, 0, v.y)), Vector3(p.x, g, p.y)); var l: Array = Fachadas.letras[t]; var e := minf(1.0, 7.0 / l[1])
		for z in 4: m.caixa("tinta", Vector3(0, .34 + z * .10, .0), Vector3(8.0, .09, .012), Color(Quarteirao.FITAS[z % Quarteirao.FITAS.size()]), "Z")
		m.copia("tinta", l[0], Transform3D(Basis.from_scale(Vector3(e, e, .12)), Vector3(0, 1.5, .0)), Color(Quarteirao.FITAS[(r.t + k) % Quarteirao.FITAS.size()])); m.solta()
## De longe: o tabuleiro, os dois lados e o fundo, de oito em oito metros, e os pilares lisos.
static func longe(o: Obra, m: Molde, r: Acervo.Rua) -> void:
	var cor := Color(CORES[r.t % CORES.size()]); var i := 0; var n := r.n
	while i < n - 1:
		var md := r.modo(i); if md < 2: i += 1; continue
		var j := i + 1; while j % 4 != 0 and j < n - 1 and r.modo(j) == md: j += 1
		var a := i; i = j; if not o.v_dentro((r.C[a] + r.C[j]) * .5): continue
		var A := r.C[a]; var B := r.C[j]; var na := r.NR[a] * r.hw[a]; var nb := r.NR[j] * r.hw[j]; var ya := r.y[a]; var yb := r.y[j]; var ga := o.v_chao(A); var gb := o.v_chao(B); var fa := -1.2 if md == 2 else minf(-.6, ga - ya - .8); var fb := -1.2 if md == 2 else minf(-.6, gb - yb - .8)
		m.quad("asfalto_rua", Vector3(A.x - na.x, ya, A.y - na.y), Vector3(A.x + na.x, ya, A.y + na.y), Vector3(B.x + nb.x, yb, B.y + nb.y), Vector3(B.x - nb.x, yb, B.y - nb.y), Color.WHITE)
		if md == 2: m.quad("concreto", Vector3(A.x + na.x, ya - 1.2, A.y + na.y), Vector3(A.x - na.x, ya - 1.2, A.y - na.y), Vector3(B.x - nb.x, yb - 1.2, B.y - nb.y), Vector3(B.x + nb.x, yb - 1.2, B.y + nb.y), cor.darkened(.16))
		na *= 1.0 + MURETA / r.hw[a]; nb *= 1.0 + MURETA / r.hw[j]
		m.quad("concreto", Vector3(A.x + na.x, ya + fa, A.y + na.y), Vector3(B.x + nb.x, yb + fb, B.y + nb.y), Vector3(B.x + nb.x, yb + ALTO, B.y + nb.y), Vector3(A.x + na.x, ya + ALTO, A.y + na.y), cor)
		m.quad("concreto", Vector3(B.x - nb.x, yb + fb, B.y - nb.y), Vector3(A.x - na.x, ya + fa, A.y - na.y), Vector3(A.x - na.x, ya + ALTO, A.y - na.y), Vector3(B.x - nb.x, yb + ALTO, B.y - nb.y), cor)
	for p: Array in pilares(o, r):
		if not o.v_dentro(p[0]): continue
		var k: int = p[1]; var lat: float = p[2]; var gi := atan2(-r.D[k].y, r.D[k].x)
		for l: float in ([-lat, lat] if lat > 0.0 else [0.0]): var q: Vector2 = p[0] + r.NR[k] * l; var g := o.v_chao(q); m.caixa("concreto", Vector3(q.x, (g - 1.0 + r.y[k] - 1.2) * .5, q.y), Vector3(1.0, r.y[k] - 1.2 - g + 1.0, 1.4), cor, "xXzZ", gi)
