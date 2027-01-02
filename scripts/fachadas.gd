class_name Fachadas extends RefCounted
## As casas e os prédios de qualquer rua, desenhados na hora: a mesma gramática de tools/marcos.py (casario colonial, eclético, comércio do centro, torre de praia), sobre contornos e alturas reais.
## O contorno e a altura vêm do mapa. Cor, janelas, portas, varandas e letreiros são inventados, sempre iguais para o mesmo prédio.
const LET := ["#c8322b", "#1f5fae", "#f0b323", "#2c8a57", "#e8e4da", "#20262e", "#d96a24", "#7a2f63"]
const POR := ["#2f6b4f", "#1f4e8c", "#7a2f25", "#8a5a2b", "#2b7f83", "#3c3a5a", "#a33a2a"]
const CASA := ["#f4ead6", "#f2d9a8", "#e7b9a0", "#dfe6da", "#f0c98f", "#cfe0e4", "#f7f2e6", "#e8c9b8", "#d9c3a0"]
const COL := ["#e8503a", "#f2b632", "#3f8fc9", "#52a56b", "#f08a3c", "#d9668f", "#f7f0df", "#2fa6a0", "#f4d35e"]
const OLI := ["#e8503a", "#f2b632", "#3f8fc9", "#52a56b", "#f08a3c", "#d9668f", "#f7f0df", "#7a5fb0", "#2fa6a0", "#f4d35e", "#c94f4f", "#f3e3c3", "#5fb3d9", "#ee7f6d", "#a8c957"]
const REC := ["#f1d9a6", "#e9b9a0", "#f4efe2", "#cfd9cf", "#e8c46a", "#d88f78", "#b9cfd6", "#efe3cc", "#d9b98a", "#c98a6b", "#a9c4b0", "#f0c98f"]
const ALTA := ["#f3efe6", "#e7e0d2", "#d9d5cc", "#c9b79c", "#eae6de", "#b99a80", "#dfe3e4", "#f6f4ef", "#d9cbb5", "#dfe5ea", "#b88f74"]
const TELHA := ["#f3dccb", "#e2c5b0", "#fff0e2", "#d6b8a2", "#ecd0bc"]
const MURO := ["#e8dcc2", "#d98a5a", "#7fa7b8", "#e9c46a", "#b9c7a4", "#c96f5a", "#efe9dc", "#8fb4a2", "#d9b9a0", "#f4efe4", "#f4efe4"]
const LOJAS := ["SAPATARIA", "LANCHONETE", "ÓTICA", "TECIDOS", "PAPELARIA", "DISCOS", "CHAVEIRO", "CALDO DE CANA", "PADARIA", "FARMÁCIA", "LIVRARIA", "ARMARINHO", "RELOJOARIA", "TAPIOCA", "BRINQUEDOS", "MODAS", "CELULARES", "COPIADORA", "CAFÉ", "BOLO DE ROLO", "MERCADINHO", "SALÃO", "SUCOS", "CALÇADOS"]
const PASSO := {"colonial": 2.3, "ecletico": 2.5, "centro": 2.8}
const ALFA := {"colonial": .85, "ecletico": .75, "centro": .25, "torre": .45}      # o que o shader fachada desenha nas paredes que não dão para a pista
static var letras := {}      # texto -> [malha, largura]; feito na linha principal por prepara_letras() e letra()
static func prepara_letras() -> void: for t: String in LOJAS + Quarteirao.FRASES + ["VENDE-SE", "ESTACIONAMENTO"]: letra(t)
static func letra(t: String) -> void:
	if t == "" or letras.has(t): return
	var q := TextMesh.new(); q.font = Visual.fonte_titulo(); q.text = t; q.font_size = 32; q.pixel_size = 1.0 / 32.0; q.depth = .10; q.curve_step = 6.0
	var a := q.get_mesh_arrays(); if a.size() and a[Mesh.ARRAY_VERTEX].size(): letras[t] = [a, q.get_aabb().size.x, q.get_aabb().size.y]
var m: Molde
var rg := RandomNumberGenerator.new()
func _init(molde: Molde) -> void: m = molde
func um(l: Array) -> Variant: return l[rg.randi() % l.size()]
func cor(l: Array) -> Color: return Color(um(l))
func acaso() -> float: return rg.randf()
static func sombreia(c: Color, k: float) -> Color: return Color(minf(c.r * k, 1), minf(c.g * k, 1), minf(c.b * k, 1), c.a)

func esquadria(x0: float, x1: float, y0: float, y1: float, z: float, c: Color, porta: bool, px := 2, py := 3, a := -1.0) -> void:
	m.painel("esquadria", x0, x1, y0, y1, z, Color(c, a if a >= 0.0 else 1.0 if porta else 0.0), 0, 0, px, py)
func moldura(x0: float, x1: float, y0: float, y1: float, c: Color, e := .14, p := .07, base := true) -> void:
	var z := p * .5 - .01; var ym := (y0 + y1) * .5; var xm := (x0 + x1) * .5
	m.caixa("moldura", Vector3(x0 - e * .5, ym, z), Vector3(e, y1 - y0, p), c, "xXZ"); m.caixa("moldura", Vector3(x1 + e * .5, ym, z), Vector3(e, y1 - y0, p), c, "xXZ")
	m.caixa("moldura", Vector3(xm, y1 + e * .6, z + .02), Vector3(x1 - x0 + e * 2.6, e * 1.2, p + .05), c, "xXYyZ")
	if base: m.caixa("moldura", Vector3(xm, y0 - .05, z + .03), Vector3(x1 - x0 + e * 2.4, .1, p + .08), c, "xXYyZ")
## Parede com vãos de verdade: faixas = [[y0, y1, [[xa, xb, ya, yb]...]]...]
func parede(L: float, faixas: Array, c: Color, fundo: float, base: float, mat: String) -> void:
	_pano(mat, 0, L, base, faixas[0][0], c); var k := sombreia(c, .86)
	for f: Array in faixas:
		var x := 0.0
		for v: Array in f[2]:
			_pano(mat, x, v[0], f[0], f[1], c); _pano(mat, v[0], v[1], f[0], v[2], c); _pano(mat, v[0], v[1], v[3], f[1], c); x = v[1]
			var a: float = v[0]; var b: float = v[1]; var y0: float = v[2]; var y1: float = v[3]
			m.quad(mat, Vector3(a, y0, 0), Vector3(a, y0, fundo), Vector3(a, y1, fundo), Vector3(a, y1, 0), k); m.quad(mat, Vector3(b, y0, fundo), Vector3(b, y0, 0), Vector3(b, y1, 0), Vector3(b, y1, fundo), k)
			m.quad(mat, Vector3(a, y1, fundo), Vector3(b, y1, fundo), Vector3(b, y1, 0), Vector3(a, y1, 0), k); m.quad(mat, Vector3(a, y0, 0), Vector3(b, y0, 0), Vector3(b, y0, fundo), Vector3(a, y0, fundo), k)
		_pano(mat, x, L, f[0], f[1], c)
func _pano(mat: String, x0: float, x1: float, y0: float, y1: float, c: Color) -> void:
	if x1 - x0 > .001 and y1 - y0 > .001: m.quad_uv(mat, Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0), c, Vector2(x0, -y0), Vector2(x1, -y0), Vector2(x1, -y1), Vector2(x0, -y1))
func grade(x0: float, x1: float, y0: float, y1: float, z: float, c: Color) -> void: m.painel("gradil", x0, x1, y0, y1, z, c, 0, 0, x1 - x0, y1 - y0)
func ar_cond(x: float, y: float, z := 0.0) -> void:
	m.caixa("metal_velho", Vector3(x, y, .24 + z), Vector3(.78, .52, .34), Color("#d9d7cf"), "xXYyZ"); m.caixa("ferro", Vector3(x - .09, y, .415 + z), Vector3(.40, .40, .012), Color("#4a4e52"), "Z")
func sacada(x: float, y: float, w: float, p: float, c: Color, fe := Color("#20262b")) -> void:
	m.caixa("pedra", Vector3(x, y - .08, p * .5), Vector3(w, .16, p), c, "xXYyZ"); var h := .95; m.caixa("ferro", Vector3(x, y + h, p - .03), Vector3(w, .05, .05), fe, "YyZz"); grade(x - w * .5, x + w * .5, y, y + h, p - .03, fe)
	for s: float in [-1.0, 1.0]: var q := x + s * (w * .5 - .02); m.caixa("ferro", Vector3(q, y + h, p * .5), Vector3(.05, .05, p), fe, "xXYy"); m.quad_uv("gradil", Vector3(q, y, p if s < 0 else 0.0), Vector3(q, y, 0.0 if s < 0 else p), Vector3(q, y + h, 0.0 if s < 0 else p), Vector3(q, y + h, p if s < 0 else 0.0), fe, Vector2(0, h), Vector2(p, h), Vector2(p, 0), Vector2.ZERO)
## Vão em arco: fecha os cantos do recorte e põe a moldura em volta.
func arco(x: float, ow: float, a: float, b: float, r: float, cp: Color, cd: Color, mat: String, fundo: float, e: float, porta: bool) -> void:
	var P := PackedVector2Array(); for i in 9: var g := PI * i / 8.0; P.append(Vector2(ow * .5 * cos(g), b - r + r * sin(g)))
	var q := P.slice(0, 5); q.append(Vector2(ow * .5, b)); m.perfil(mat, q, Vector3(x, 0, fundo), -fundo, cp); q = PackedVector2Array([Vector2(-ow * .5, b)]); q.append_array(P.slice(4)); m.perfil(mat, q, Vector3(x, 0, fundo), -fundo, cp)
	for i in 8:
		var f := func(v: Vector2) -> Vector2: return Vector2(v.x * (ow * .5 + e) / (ow * .5), b - r + (v.y - b + r) * (r + e) / r)
		m.perfil("moldura", PackedVector2Array([P[i], f.call(P[i]), f.call(P[i + 1]), P[i + 1]]), Vector3(x, 0, -.01), .08, cd)
	for s: float in [-1.0, 1.0]: m.caixa("moldura", Vector3(x + s * (ow * .5 + e * .5), (a + b - r) * .5, .03), Vector3(e, b - r - a, .08), cd, "xXZ")
	m.caixa("moldura", Vector3(x, b + e * .7, .06), Vector3(e * 1.3, e * 1.8, .16), cd, "xXYyZ")
	if not porta: m.caixa("moldura", Vector3(x, a - .05, .06), Vector3(ow + e * 2.4, .1, .17), cd, "xXYyZ")
func letreiro(t: String, x: float, y: float, z: float, larg: float, h: float, c: Color) -> void:
	if not letras.has(t): return
	var l: Array = letras[t]; var e := minf(h, larg / l[1]); m.copia("emissivo_letra", l[0], Transform3D(Basis.from_scale(Vector3(e, e, e * .5)), Vector3(x, y - e * .02, z)), c)
func loja(x: float, ow: float, a: float, b: float, passo: float, hf: float, cd: Color, det: bool) -> void:
	var ce := cor(LET)
	if acaso() < .5: m.painel("esquadria", x - ow * .5, x + ow * .5, a, b, -.14, Color(cor(["#a9a9a4", "#8f979d", "#b9b2a2", ce.to_html(false)]), .75), 0, a, ow, b)
	else: esquadria(x - ow * .5, x + ow * .5, a, b, -.19, Color("#3b4046"), false, 3, 1)
	if not det: return
	var y := minf(b + .38, hf - .2); var claro := ce.get_luminance() > .55
	if acaso() < .72: m.caixa("plastico", Vector3(x, y, .10), Vector3(passo * .9, .58, .16), ce, "xXYyZ"); letreiro(um(LOJAS), x, y, .20, passo * .8, .36, Color("#20262e") if claro else Color.WHITE)
	if acaso() < .40:
		var t := cor(LET); var w := passo * .45; m.quad("tecido", Vector3(x - w, b - .42, 1.15), Vector3(x + w, b - .42, 1.15), Vector3(x + w, b + .04, .05), Vector3(x - w, b + .04, .05), t); m.quad("tecido", Vector3(x - w, b - .62, 1.15), Vector3(x + w, b - .62, 1.15), Vector3(x + w, b - .42, 1.15), Vector3(x - w, b - .42, 1.15), t)
	else: m.caixa("concreto", Vector3(x, hf - .05, .5), Vector3(passo, .13, 1.0), cd, "xXYyZ")
## Uma parede que dá para a pista. est: colonial, ecletico ou centro; det: perto o bastante para ter molduras, sacadas e letreiros. loja_: o térreo é comércio.
func fachada(L: float, H: float, nf: int, est: String, cp: Color, cd: Color, ce: Color, base: float, det: bool, loja_ := true) -> void:
	var hf := H / nf; var nb := int((L - .5) / PASSO[est]); if nb < 1 and L > 1.7: nb = 1
	var fx := []; var vaos := []; var centro := est == "centro"; var p := L / maxi(nb, 1); var ow := (minf(1.25, p * .56) if not centro else p * .74) if nb else 0.0; if centro and not loja_: ow = minf(1.55, p * .6)
	for f in nf:
		var y := f * hf; var vs := []
		for i in nb:
			var xc := (i + .5) * p; var pr := f == 0 and (i % 2 == 0 or nb < 3) and not centro; var a := .95; var b := minf(hf * .82, 2.6)
			if centro and f == 0 and loja_: a = .02; b = hf * .78; pr = true
			elif centro and f == 0 and i == nb / 2: a = .02; b = minf(hf * .8, 2.3); pr = true
			elif pr: a = .02; b = minf(hf * .8, 2.75)
			elif f > 0 and not centro: a = .12; b = minf(hf * .8, 2.7)
			elif hf <= 2.8: a = .8; b = hf - .35
			vs.append([xc - ow * .5, xc + ow * .5, y + a, y + b]); vaos.append([xc, y + a, y + b, f, pr])
		fx.append([y, y + hf, vs])
	var mp := "parede_nova" if centro else "parede"; var fu := -.2 if det else -.12; parede(L, fx, cp, fu, base, mp)
	var redondo := not centro and acaso() < (.55 if est == "ecletico" else .40); var folhas := acaso() < (.60 if est == "colonial" else .30)
	for v: Array in vaos:
		var xc: float = v[0]; var a: float = v[1]; var b: float = v[2]; var f: int = v[3]; var pr: bool = v[4]; var x0 := xc - ow * .5; var x1 := xc + ow * .5
		if centro and f == 0 and loja_: loja(xc, ow, a, b, p, hf, cd, det); continue
		esquadria(x0, x1, a, b, -.19 if det else -.11, ce, pr, 2, 4 if b - a > 2.0 else 2, .35 if folhas and not pr and not centro and acaso() < .55 else -1.0)
		if not det: continue
		if centro:
			if f > 0 or not pr: m.caixa("concreto", Vector3(xc, a - .05, .06), Vector3(ow + .12, .09, .16), cd, "xXYyZ")
			if f > 0 and acaso() < .38: ar_cond(xc + rg.randf_range(-.3, .3) * ow, a - .42)
			if (f == 0 and not pr) or (f == 1 and acaso() < .35): grade(x0, x1, a, b, .03, Color("#e6e3da"))
			continue
		if redondo: arco(xc, ow, a, b, ow * (.16 if est == "colonial" else .46), cp, cd, mp, fu, .15 if est == "colonial" else .2, pr)
		else: moldura(x0, x1, a, b, cd, .15 if est == "colonial" else .2, .07, not pr)
		if est == "ecletico" and f > 0 and not redondo: m.perfil("moldura", PackedVector2Array([Vector2(-ow * .72, 0), Vector2(ow * .72, 0), Vector2(0, .36)]), Vector3(xc, b + .3, 0), .12, cd)
		if est == "colonial" and not pr and f == 0 and acaso() < .5:
			for s: float in [-1.0, 1.0]: m.caixa("madeira", Vector3(xc + s * (ow * .5 + .17 + ow * .24), (a + b) * .5, .05), Vector3(ow * .46, b - a, .05), ce, "xXYyZ")
		if f > 0 and hf > 2.9 and (f == 1 or acaso() < .5): sacada(xc, a - .02, ow + .5, .55, cd)
	if not centro:
		var k := .22 if est == "colonial" else .34; var j := 0
		for q: Array in [[0.0, .10], [.13, .2], [.26, k]]: m.caixa("moldura", Vector3(L * .5, H - .32 + q[0], q[1] * .5), Vector3(L, .13, q[1]), cd, "xXYyZ"); j += 1
		for x: float in [.14, L - .14]: m.caixa("moldura", Vector3(x, H * .5 - .16, .04), Vector3(.28, H - .32, .08), cd, "xXZ")
		m.caixa("moldura", Vector3(L * .5, .22, .035), Vector3(L, .45, .07), sombreia(cd, .8), "xXYZ")
		if est != "ecletico": return
		for f in range(1, nf): m.caixa("moldura", Vector3(L * .5, f * hf, .06), Vector3(L, .16, .12), cd, "xXYyZ")
		m.caixa("reboco", Vector3(L * .5, H + .5, -.12), Vector3(L, 1.0, .24), cp, "xXYzZ"); m.caixa("moldura", Vector3(L * .5, H + 1.03, -.1), Vector3(L, .12, .36), cd, "xXYyzZ")
		if L > 7.0: m.perfil("moldura", PackedVector2Array([Vector2(-1.6, 0), Vector2(1.6, 0), Vector2(1.2, .5), Vector2(.5, .75), Vector2(0, 1.15), Vector2(-.5, .75), Vector2(-1.2, .5)]), Vector3(L * .5, H + 1.09, -.2), .22, cd)
		if det: for i in int(L / 2.5) + 1: m.torno("moldura", PackedVector2Array([Vector2(.17, 0), Vector2(.06, .2), Vector2(.16, .4), Vector2(0, .68)]), Vector3(clampf(i * 2.5, .15, L - .15), H + 1.09, -.1), cd, 6)
		return
	for f in range(1, nf + 1): m.caixa("concreto", Vector3(L * .5, f * hf - .12, .09), Vector3(L, .24, .18), cd, "xXYyZ")
	if not det or nf < 4 or nb < 2: return
	var q := acaso(); var pc := cor(["#3f7f86", "#c9803a", "#8a9a5b", "#b5523c", "#5f7fa3"])
	if q < .62: for i in nb + 1: m.caixa("concreto", Vector3(clampf(i * p, .08, L - .08), (H + hf) * .5, .22), Vector3(.14, H - hf, .44), cd, "xXZ")
	if q > .40: for f in range(1, nf): for i in nb: m.caixa("parede_nova", Vector3((i + .5) * p, f * hf + .42, .025), Vector3(p * .74, .72, .05), pc, "Z")

# ---------------------------------------------------------------- telhados e coberturas
## Telhado de quatro águas de telha, com beiral. Contornos que não deixam a cumeeira sair direito ganham platibanda.
func telhado(p: PackedVector2Array, y: float, c: Color, beiral := .4, incl := .46, mat := "telha") -> bool:
	var of := Geometry2D.offset_polygon(p, beiral, Geometry2D.JOIN_MITER); if of.size() != 1: return false
	var o: PackedVector2Array = of[0]; if Geometry2D.is_polygon_clockwise(o): o.reverse()
	var n := o.size()
	if n == 4:      # retângulo: quatro águas exatas, com cumeeira
		var k := 0 if o[0].distance_to(o[1]) >= o[1].distance_to(o[2]) else 1; var A := o[k]; var B := o[k + 1]; var C := o[(k + 2) % 4]; var D := o[(k + 3) % 4]; var larg := B.distance_to(C); var comp := A.distance_to(B); var h := minf(larg * .5 * incl, 3.4); var e := (B - A) / maxf(comp, .01); var ma := (A + D) * .5 + e * minf(larg * .5, comp * .5 - .05); var mb := (B + C) * .5 - e * minf(larg * .5, comp * .5 - .05); var M := Vector3(ma.x, y + h, ma.y); var N := Vector3(mb.x, y + h, mb.y); var v := func(q: Vector2) -> Vector3: return Vector3(q.x, y, q.y)
		_agua([v.call(B), v.call(A), M, N], c, mat); _agua([v.call(D), v.call(C), N, M], c, mat); _agua([v.call(C), v.call(B), N], c, mat); _agua([v.call(A), v.call(D), M], c, mat)
	else:
		var r := 5.0; var ins := []      # recua o contorno até onde ele ainda guarda os mesmos cantos
		while r > .8:
			ins = Geometry2D.offset_polygon(o, -r, Geometry2D.JOIN_MITER)
			if ins.size() == 1 and ins[0].size() == n: break
			r *= .72; ins = []
		if ins.is_empty(): return false
		var i: PackedVector2Array = ins[0]; if Geometry2D.is_polygon_clockwise(i): i.reverse()
		var d := 0; var md := INF      # o recorte pode começar em outro canto
		for k in n:
			var s := 0.0; for j in n: s += i[(j + k) % n].distance_squared_to(o[j])
			if s < md: md = s; d = k
		var h := r * incl
		for j in n: var a := o[j]; var b := o[(j + 1) % n]; var ia := i[(j + d) % n]; var ib := i[(j + 1 + d) % n]; _agua([Vector3(b.x, y, b.y), Vector3(a.x, y, a.y), Vector3(ia.x, y + h, ia.y), Vector3(ib.x, y + h, ib.y)], c, mat)
		m.tampa(mat, i, y + h, c)
	m.tampa("madeira", o, y - .02, Color("#6b4a33"), true); var esc := sombreia(c, .75)
	for j in n: var a := o[j]; var b := o[(j + 1) % n]; m.quad(mat, Vector3(b.x, y - .12, b.y), Vector3(a.x, y - .12, a.y), Vector3(a.x, y + .03, a.y), Vector3(b.x, y + .03, b.y), esc)
	return true
func _agua(q: Array, c: Color, mat: String) -> void:      # uma água do telhado: a telha corre do beiral para a cumeeira
	var a: Vector3 = q[0]; var b: Vector3 = q[1]; var e := (b - a).normalized(); var n := Vector3.ZERO
	for i in range(1, q.size() - 1): n += (q[i] - a).cross(q[i + 1] - a)
	if n.length_squared() < 1e-9: return
	n = n.normalized(); if n.y < 0.0: n = -n
	var s := n.cross(e); var uv := func(p: Vector3) -> Vector2: return Vector2((p - a).dot(e), absf((p - a).dot(s)))
	for i in range(1, q.size() - 1):
		var x: Vector3 = q[i]; var z: Vector3 = q[i + 1]; if (x - a).cross(z - a).dot(n) < 0.0: var w := x; x = z; z = w
		m.saco(mat).tres(a, x, z, n, e, c, uv.call(a), uv.call(x), uv.call(z))
func laje(p: PackedVector2Array, y: float, c: Color, h := .55, longe := false) -> void:
	m.paredes("concreto", p, y, y + h, c); m.tampa("laje_longe" if longe else "laje", p, y + h * (.55 if not longe else 1.0), Color("#cfcac0"))
	if not longe:      # platibanda com espessura: o parapeito visto de cima
		var i := Geometry2D.offset_polygon(p, -.16, Geometry2D.JOIN_MITER)
		if i.size() == 1 and i[0].size() == p.size():
			var q: PackedVector2Array = i[0]; if Geometry2D.is_polygon_clockwise(q): q.reverse()
			var r := q.duplicate(); r.reverse(); m.paredes("concreto", r, y + h * .5, y + h, c)
func caixa_agua(p: Vector2, y: float) -> void: m.torno("plastico", PackedVector2Array([Vector2(.62, 0), Vector2(.78, .75), Vector2(.84, .80), Vector2(.3, 1.02), Vector2(0, 1.05)]), Vector3(p.x, y, p.y), Color("#2d6fc4"), 12)

# ---------------------------------------------------------------- torre de apartamentos
func torre(p: PackedVector2Array, y: float, nf: int, cp: Color, cd: Color, det: bool, varandas: Array) -> float:
	const AN := 2.95; var pe := 3.6 if nf < 9 else 6.4; var alt := nf * AN; var st := minf(.35 + .1 * rg.randi_range(0, 3), .55); var TT := y + pe; var n := p.size(); var mi := Geometry2D.offset_polygon(p, -1.6, Geometry2D.JOIN_MITER); var cc := sombreia(cd, .92)
	if det and mi.size():
		var dentro: PackedVector2Array = mi[0]; if Geometry2D.is_polygon_clockwise(dentro): dentro.reverse()
		m.paredes("concreto", dentro, y - 1.0, y + 3.1, Color("#6f6c66")); m.paredes("concreto", p, y + 3.0, y + 3.5, cd); m.tampa("concreto", p, y + 3.0, cd, true)
		for i in n:
			var a := p[(i + 1) % n]; var b := p[i]; var l := a.distance_to(b); if l < 1.2: continue
			m.aresta(a, b, y); var k := maxi(1, int(l / 5.2))
			for j in k + 1: m.caixa("parede_nova", Vector3(clampf(j * l / k, .3, l - .3), 1.0, -.3), Vector3(.55, 4.0, .55), cp, "xXzZ")
			if l > 6.0:
				for j in k:
					var xa := (j + .5) * l / k; var w := l / k - .75; var t := acaso()
					if t < .34: m.caixa("metal_velho", Vector3(xa, 1.25, -.32), Vector3(w, 2.5, .06), Color("#d6d3ca"), "zZ")
					elif t < .62: esquadria(xa - w * .5, xa + w * .5, .05, 2.9, -.4, Color("#2c3136"), false, maxi(2, int(w / 1.1)), 1)
					else: m.caixa("parede_nova", Vector3(xa, .55, -.32), Vector3(w, 1.3, .16), cp, "xXYzZ")
			if pe > 4.0:
				m.caixa("parede_nova", Vector3(l * .5, 3.92, -.06), Vector3(l, .85, .12), cp, "xXYzZ"); m.caixa("concreto", Vector3(l * .5, 4.95, -.3), Vector3(l, 2.9, .02), Color("#4b4a47"), "Z")
				for j in 4: m.caixa("concreto", Vector3(l * .5, 4.65 + j * .42, -.10), Vector3(l, .09, .26), cd, "YyZ")
				m.caixa("concreto", Vector3(l * .5, pe - .1, .05), Vector3(l + .1, .3, .3), cd, "xXYyZ")
			m.solta()
	else: m.paredes("fachada", p, y - 1.0, y + pe, Color(cc, .05))
	m.paredes("fachada", p, TT, TT + alt, Color(cp, st)); m.paredes("concreto", p, TT + alt - .1, TT + alt + 1.1, cd); m.tampa("laje", p, TT + alt + .5, Color("#cfcac0"))
	var tp: String = um(["vidro", "vidro", "alvenaria", "alvenaria"]); var ord := range(n); ord.sort_custom(func(a, b): return p[a].distance_to(p[(a + 1) % n]) > p[b].distance_to(p[(b + 1) % n]))
	for i: int in ord.slice(0, 3 if det else 2):
		var a := p[(i + 1) % n]; var b := p[i]; var l := a.distance_to(b); if l < 5.0: continue
		var nv := 1 if l < 15.0 else 2 if l < 34.0 else 3; var w := minf(l * .82 / nv, rg.randf_range(4.2, 7.2)); var pr := 1.5; m.aresta(a, b, TT)
		for iv in nv:
			var x := l * (iv + .5) / nv
			for s: float in [-1.0, 1.0]: m.caixa("parede_nova", Vector3(x + s * w * .5, alt * .5, pr * .38), Vector3(.22, alt, pr * .76), cd if tp == "alvenaria" else cp, "xXYyZ")
			for f in nf:
				var yy := f * AN; if det: esquadria(x - w * .5 + .25, x + w * .5 - .25, yy + .12, yy + 2.45, .03, Color("#cfd2d2") if tp == "vidro" else Color("#3c4146"), false, maxi(2, int(w / 1.3)), 1)
				m.caixa("concreto", Vector3(x, yy + .02, pr * .5), Vector3(w, .2, pr), cd, "xXYyZ")
				if tp == "vidro": m.caixa("vidro_simples", Vector3(x, yy + .62, pr - .05), Vector3(w - .05, .95, .03), Color("#9fc4c4"), "zZ"); m.caixa("metal", Vector3(x, yy + 1.12, pr - .05), Vector3(w, .05, .06), Color("#d9dcdc"), "YyzZ")
				else: m.caixa("parede_nova", Vector3(x, yy + .56, pr - .07), Vector3(w, .9, .13), sombreia(cp, .97), "xXYzZ")
				if det and f < 9 and w > 2.4 and acaso() < .16: var e := (b - a) / l; var nn := Vector2(-e.y, e.x); var q := a + e * x + nn * pr * .45; varandas.append([q.x, TT + yy + .12, q.y, atan2(nn.x, nn.y), w * .5 - .55])
				if det and acaso() < .14: ar_cond(x + rg.randf_range(-.3, .3) * w, yy + .45, .2)
		m.solta()
	var cob := Geometry2D.offset_polygon(p, -2.6, Geometry2D.JOIN_MITER)
	if cob.size():
		var q: PackedVector2Array = cob[0]; if Geometry2D.is_polygon_clockwise(q): q.reverse()
		var c := Vector2.ZERO; for v in q: c += v / q.size()
		if Geometry2D.is_point_in_polygon(c, q): m.caixa("parede_nova", Vector3(c.x, TT + alt + 3.4, c.y), Vector3(4.6, 5.8, 3.6), cp, "xXYzZ"); m.caixa("concreto", Vector3(c.x, TT + alt + 6.4, c.y), Vector3(5.1, .22, 4.1), cd); m.torno("ferro", PackedVector2Array([Vector2(.06, 0), Vector2(.02, 5)]), Vector3(c.x + 1.6, TT + alt + 6.5, c.y), Color("#c94f3a"), 5)
	return pe + alt + 1.1

# ---------------------------------------------------------------- muro de casa, com portão
## O feitio do que separa a calçada do terreno. Muro de rua nunca é uma chapa lisa: tem pilar a cada três metros, rodapé, tampa, portão; muito terreno tem só mureta com grade, cerca de mourão ou pilarete.
class Feitio:
	enum {CHEIO, MURETA, COBOGO, GRADE, CERCA, PILARETE}
	var jeito := CHEIO; var h := 2.1; var c := Color.WHITE; var cg := Color("#2c3238"); var cp := Color.WHITE
	var rodape := Color(0, 0, 0, 0); var paineis := []; var telha := false; var colunas := true
	func alto() -> float: return h if jeito == CHEIO or jeito == COBOGO else minf(h, 1.9)      # por cima do que é vazado a câmera enxerga
	func vazado() -> bool: return jeito == MURETA or jeito == GRADE
const FERRO := ["#2c3238", "#f0ede4", "#3b5a4a", "#6b3b2a", "#20262b", "#27527a", "#8a8f92"]
const COLUNA := ["#f0b82e", "#f6f1e4", "#c8452f", "#2f6f8f", "#f6f1e4", "#3f7f5a"]
## Sorteia cores e acabamento; quem chama escolhe o jeito, a altura e a cor.
func feitio(jeito: int, h: float, c: Color) -> Feitio:
	var f := Feitio.new(); f.jeito = jeito; f.h = h; f.c = c; f.cg = cor(FERRO); var r := acaso(); f.cp = c if r < .45 else cor(COLUNA) if r < .8 else sombreia(c, .8)
	if acaso() < .55: f.rodape = sombreia(c, .62) if acaso() < .6 else Color("#8d8a82")
	return f
## Entre dois pontos da calçada; a frente fica à direita de quem vai de a para b. portao: 1 garagem de chapa, 2 garagem de grade, mais 4 quando há também a porta de quem chega a pé.
func muro(a: Vector2, b: Vector2, ya: float, yb: float, f: Feitio, portao := 0) -> void:
	var l := a.distance_to(b); if l < .15: return
	var e := (b - a) / l; var ex := Vector3(e.x, (yb - ya) / l, e.y); var ez := Vector3(e.x, 0, e.y).cross(Vector3.UP); m.T = Transform3D(Basis(ex, Vector3.UP, ez), Vector3(a.x, ya, a.y)); var h := f.h
	if f.jeito == Feitio.CERCA: _cerca(l, f); m.solta(); return
	if f.jeito == Feitio.PILARETE: _pilaretes(l, f); m.solta(); return
	var vaos := []; var pe := 1.57 if portao & 4 else 0.0      # a porta de gente, com a coluna entre ela e a garagem
	if portao & 3 and l > 4.6:
		var w := minf(3.0 if portao & 1 else 3.3, l - 1.4); if l - w < pe + 1.0: pe = 0.0
		var g0 := rg.randf_range(.45, maxf(.5, l - w - pe - .45)); vaos.append([g0, w, portao & 3]); if pe > 0.0: vaos.append([g0 + w + .62, .95, 4])
	elif pe > 0.0 and l > 2.6: vaos.append([rg.randf_range(.5, l - 1.5), .95, 4])
	var x0 := 0.0
	for v: Array in vaos:
		var g0: float = v[0]; var w: float = v[1]; var xm := g0 + w * .5; _muro(x0, g0, f, x0 > 0.0); x0 = g0 + w
		match v[2]:
			1:
				m.caixa("metal_velho", Vector3(xm, h * .5 - .02, -.02), Vector3(w, h - .1, .06), f.cg, "zZ")
				for i in int(w / .5): m.caixa("metal", Vector3(g0 + .25 + i * .5, h * .5, .02), Vector3(.05, h - .14, .03), sombreia(f.cg, .8), "xXZ")
			2: grade(g0, x0, .04, h - .04, 0.0, f.cg); m.caixa("ferro", Vector3(xm, h - .03, 0), Vector3(w, .06, .05), f.cg, "YyzZ")
			4:
				var hp := minf(h, 2.1); m.caixa("metal_velho", Vector3(xm, hp * .5, -.01), Vector3(w, hp - .06, .05), f.cg, "zZ"); m.caixa("metal", Vector3(x0 - .14, hp * .48, .035), Vector3(.05, .16, .05), Color("#c9c4b6"), "xXYyZ")
				if h > 2.3 and not f.vazado(): m.caixa("parede", Vector3(xm, (h + hp) * .5, 0), Vector3(w, h - hp, .18), f.c, "yzZ")
		for x: float in [g0 - .13, x0 + .13]: m.caixa("parede", Vector3(x, h * .5 + .1, 0), Vector3(.28, h + .2, .28), f.cp, "xXYzZ"); m.caixa("concreto", Vector3(x, h + .24, 0), Vector3(.36, .08, .36), Color("#e7e2d6"))
	_muro(x0, l, f, x0 > 0.0); m.solta()
## Um pano de muro, dividido por pilares. do_vao: começa na coluna de um portão, que já faz as vezes de pilar.
func _muro(x0: float, x1: float, f: Feitio, do_vao := false) -> void:
	var w := x1 - x0; if w < .05: return
	var h := f.h; var hm: float = [h, .85, h - .62, .25][f.jeito]; var xm := (x0 + x1) * .5; var np := maxi(1, roundi(w / 3.1)) if f.colunas or f.paineis.size() else 1; var pw := w / np
	for i in np:
		var a := x0 + i * pw; var b := a + pw; var c: Color = f.paineis[rg.randi() % f.paineis.size()] if f.paineis.size() else f.c
		m.quad_uv("parede", Vector3(a, -.4, .09), Vector3(b, -.4, .09), Vector3(b, hm, .09), Vector3(a, hm, .09), c, Vector2(a, .4), Vector2(b, .4), Vector2(b, -hm), Vector2(a, -hm)); m.quad_uv("parede", Vector3(b, -.4, -.09), Vector3(a, -.4, -.09), Vector3(a, hm, -.09), Vector3(b, hm, -.09), c, Vector2(a, .4), Vector2(b, .4), Vector2(b, -hm), Vector2(a, -hm))
		if f.colunas and (i > 0 or not do_vao):
			var mu := f.jeito != Feitio.GRADE; var hp := h + .07; m.caixa("parede" if mu else "ferro", Vector3(a + .13, hp * .5 - .1, 0), Vector3(.27, hp + .2, .27) if mu else Vector3(.08, hp + .2, .08), f.cp if mu else f.cg, "xXYzZ")
			if mu and not f.telha: m.caixa("concreto", Vector3(a + .13, hp + .03, 0), Vector3(.35, .07, .35), Color("#e7e2d6"), "xXYyzZ")
	if f.rodape.a > 0.0 and hm > .6: m.caixa("parede", Vector3(xm, .12, .102), Vector3(w, .62, .03), f.rodape, "YZ")
	if f.telha and not f.vazado():      # capa de telha, que escorre a chuva para os dois lados
		var y0 := h + .02; var y1 := h + .17
		m.quad_uv("telha", Vector3(x0, y0, .24), Vector3(x1, y0, .24), Vector3(x1, y1, 0), Vector3(x0, y1, 0), Color("#f3dccb"), Vector2(x0, .3), Vector2(x1, .3), Vector2(x1, 0), Vector2(x0, 0)); m.quad_uv("telha", Vector3(x1, y0, -.24), Vector3(x0, y0, -.24), Vector3(x0, y1, 0), Vector3(x1, y1, 0), Color("#f3dccb"), Vector2(x1, .3), Vector2(x0, .3), Vector2(x0, 0), Vector2(x1, 0))
	else: m.caixa("concreto", Vector3(xm, hm + .04, 0), Vector3(w, .09, .26), Color("#efeae0"), "xXYyzZ")
	if f.jeito == Feitio.COBOGO:
		for z: float in [1.0, -1.0]: m.quad_uv("cobogo", Vector3(x0 if z > 0 else x1, hm + .08, .05 * z), Vector3(x1 if z > 0 else x0, hm + .08, .05 * z), Vector3(x1 if z > 0 else x0, h - .06, .05 * z), Vector3(x0 if z > 0 else x1, h - .06, .05 * z), Color("#f4f1e8"), Vector2(x0, .48), Vector2(x1, .48), Vector2(x1, 0), Vector2(x0, 0))
		if not f.telha: m.caixa("concreto", Vector3(xm, h, 0), Vector3(w, .12, .24), Color("#efeae0"), "xXYyzZ")
	elif f.vazado(): grade(x0, x1, hm + .08, h, 0.0, f.cg); m.caixa("ferro", Vector3(xm, h, 0), Vector3(w, .05, .05), f.cg, "YyzZ")
## Mourão de concreto com quatro fios: a cerca dos terrenos de beira de avenida.
func _cerca(l: float, f: Feitio) -> void:
	var n := maxi(1, roundi(l / 2.4)); for i in n: m.caixa("concreto", Vector3((i + .5) * l / n, f.h * .5 - .15, 0), Vector3(.12, f.h + .3, .12), Color("#d5cfc3"), "xXYzZ")
	for i in 4: m.caixa("ferro", Vector3(l * .5, f.h * (.22 + .24 * i), .065), Vector3(l, .022, .022), Color("#77736b"), "YZz")
## Pilaretes: fecham para carro e deixam passar gente. São de estacionamento e de posto.
func _pilaretes(l: float, f: Feitio) -> void:
	var n := maxi(1, roundi(l / 1.5)); for i in n: var x := (i + .5) * l / n; m.caixa("concreto", Vector3(x, f.h * .5 - .1, 0), Vector3(.14, f.h + .2, .14), f.c, "xXYzZ"); m.caixa("concreto", Vector3(x, f.h * .72, 0), Vector3(.155, f.h * .2, .155), f.cp, "xXzZ")
## Guarita de prédio: cabine de vidro na linha do muro.
func guarita(p: Vector2, olha: Vector2, y: float, c: Color) -> void:
	var v := (olha - p).normalized(); var ex := Vector3(v.y, 0, -v.x); m.T = Transform3D(Basis(ex, Vector3.UP, Vector3(v.x, 0, v.y)), Vector3(p.x, y, p.y))
	m.caixa("parede_nova", Vector3(0, .5, 0), Vector3(2.0, 1.2, 1.9), c, "xXzZ"); m.caixa("vidro_escuro", Vector3(0, 1.72, 0), Vector3(1.9, 1.24, 1.8), Color("#3c4b52"), "xXzZ"); m.caixa("concreto", Vector3(0, 2.46, 0), Vector3(2.7, .22, 2.6), Color("#f2eee4"))
	for x: float in [-.95, .95]: for z: float in [-.9, .9]: m.caixa("parede_nova", Vector3(x, 1.72, z), Vector3(.14, 1.26, .14), c, "xXzZ")
	m.solta()

# ---------------------------------------------------------------- igreja de bairro
func igreja(p: PackedVector2Array, frente: Vector2, y: float, cp: Color) -> float:
	var c := Vector2.ZERO; for v in p: c += v / p.size()
	var n := p.size(); var k := 0; var md := -INF      # a fachada é o lado curto que olha para a rua
	for i in n:
		var a := p[(i + 1) % n]; var b := p[i]; var l := a.distance_to(b); if l < 4.0: continue
		var e := (b - a) / l; var nn := Vector2(-e.y, e.x); var s := nn.dot((frente - (a + b) * .5).normalized()) - l * .02
		if s > md: md = s; k = i
	var a := p[(k + 1) % n]; var b := p[k]; var L := a.distance_to(b); var H := clampf(L * .75, 6.5, 11.0); var cd := Color("#d9c39a"); m.paredes("reboco", p, y - 1.0, y + H * .82, cp); if not telhado(p, y + H * .82, cor(TELHA), .25, .5): laje(p, y + H * .82, cd)
	m.aresta(a, b, y); var w := minf(L, 15.0); var x := L * .5; m.caixa("reboco", Vector3(x, H * .5 - .5, .05), Vector3(w, H + 1.0, .5), cp, "xXYzZ")
	m.perfil("reboco", PackedVector2Array([Vector2(-w * .5, 0), Vector2(w * .5, 0), Vector2(w * .40, H * .12), Vector2(w * .22, H * .2), Vector2(w * .12, H * .36), Vector2(0, H * .42), Vector2(-w * .12, H * .36), Vector2(-w * .22, H * .2), Vector2(-w * .40, H * .12)]), Vector3(x, H, -.1), .4, cp)
	m.caixa("pedra", Vector3(x, H + .02, .2), Vector3(w + .3, .28, .5), cd, "xXYyZ"); m.caixa("pedra", Vector3(x, H * 1.42 + .7, .1), Vector3(.14, 1.4, .14), cd); m.caixa("pedra", Vector3(x, H * 1.42 + 1.0, .1), Vector3(.7, .14, .14), cd)
	for s: float in [-1.0, 1.0]: m.caixa("pedra", Vector3(x + s * (w * .5 - .25), H * .5, .32), Vector3(.5, H, .12), cd, "xXZ")
	esquadria(x - 1.0, x + 1.0, .02, 3.3, .32, Color("#2d5a3f"), true, 2, 4); moldura(x - 1.0, x + 1.0, .02, 3.3, cd, .24, .74, false)
	for s: float in ([-1.0, 0.0, 1.0] if w > 8.0 else [0.0]): esquadria(x + s * w * .28 - .55, x + s * w * .28 + .55, H * .58, H * .78, .32, Color("#efe8d8"), false, 2, 3); moldura(x + s * w * .28 - .55, x + s * w * .28 + .55, H * .58, H * .78, cd, .18, .70)
	if w > 8.0:
		var s := 1.0 if acaso() < .5 else -1.0; var tx := x + s * (w * .5 - 1.3); m.caixa("reboco", Vector3(tx, H * .72, -1.1), Vector3(2.6, H * 1.5, 2.6), cp, "xXYzZ"); m.caixa("pedra", Vector3(tx, H * 1.47, -1.1), Vector3(3.0, .3, 3.0), cd)
		m.painel("esq_escura", tx - .5, tx + .5, H * 1.16, H * 1.36, .22, Color("#15110d")); m.torno("reboco", PackedVector2Array([Vector2(1.2, 0), Vector2(1.05, .8), Vector2(.5, 1.6), Vector2(0, 2.3)]), Vector3(tx, H * 1.48, -1.1), cp, 10)
	m.solta(); return H * 1.45
