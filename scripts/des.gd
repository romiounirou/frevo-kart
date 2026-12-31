class_name Des
## Desenho da interface: placas inclinadas, letreiros com contorno duplo, retícula e fotos recortadas.
const INC := .27                # inclinação das placas (deslocamento em x por unidade de altura)
const TINTA := Color("#0a1030")
const AZUL := Color("#1d5fd0")
const NOITE := Color("#0f1f57")
const OURO := Color("#ffd21a")
const BRASA := Color("#ff7a1a")
const VERM := Color("#e4262c")
const VERDE := Color("#1fa34a")
const FREVO := [Color("#e4262c"), Color("#ffd21a"), Color("#1f64d6"), Color("#1fa34a")]
static var _ret := {}; static var _pos := {}
static func t() -> Font: return Visual.fonte_titulo()
static func g() -> Font: return Visual.fonte_texto()
static func retrato(id: String) -> Texture2D:
	if not _ret.has(id): _ret[id] = load("res://texturas/retratos/%s.png" % id)
	return _ret[id]
static func postal(id: String) -> Texture2D:
	if not _pos.has(id): _pos[id] = load("res://texturas/postais/%s.jpg" % id)
	return _pos[id]
static func cantos(r: Rect2, inc := INC) -> PackedVector2Array:
	var d := r.size.y * inc * .5; return PackedVector2Array([Vector2(r.position.x + d, r.position.y), Vector2(r.end.x + d, r.position.y), Vector2(r.end.x - d, r.end.y), Vector2(r.position.x - d, r.end.y)])
static func placa(c: CanvasItem, r: Rect2, a: Color, b := Color.TRANSPARENT, inc := INC) -> void:
	if r.size.x <= 0.5 or r.size.y <= 0.5: return
	if b == Color.TRANSPARENT: b = a
	c.draw_primitive(cantos(r, inc), PackedColorArray([a, a, b, b]), PackedVector2Array())
## moldura completa: sombra, contorno escuro, filete claro e miolo em degradê
static func quadro(c: CanvasItem, r: Rect2, a: Color, b: Color, filete := Color.WHITE, e := 3.0, sombra := true, inc := INC) -> void:
	if sombra: placa(c, Rect2(r.position + Vector2(5, 8), r.size).grow(e + 3), Color(TINTA, .38 * a.a), Color.TRANSPARENT, inc)
	placa(c, r.grow(e + 3.5), Color(TINTA, a.a), Color.TRANSPARENT, inc); placa(c, r.grow(e), Color(filete, filete.a * a.a), Color.TRANSPARENT, inc); placa(c, r, a, b, inc)
static func foto(c: CanvasItem, tx: Texture2D, r: Rect2, m := Color.WHITE, inc := INC, zoom := 1.0, desvio := Vector2.ZERO) -> void:
	if tx == null: placa(c, r, AZUL * m, NOITE * m, inc); return
	var p := cantos(r, inc); var d := absf(r.size.y * inc * .5); var b := r.grow_individual(d, 0, d, 0); var ts := tx.get_size(); var k := minf(ts.x / b.size.x, ts.y / b.size.y) / zoom; var s := b.size * k; var o := (ts - s) * (Vector2(.5, .5) + desvio); var uv := PackedVector2Array()
	for v in p: uv.append((o + (v - b.position) * k) / ts)
	c.draw_primitive(p, PackedColorArray([m, m, m, m]), uv, tx)
static func rosto(c: CanvasItem, id: String, r: Rect2, m := Color.WHITE, inc := INC) -> void: foto(c, retrato(id), r, m, inc, 1.02, Vector2(0, -.12))
static var _tret: Texture2D
## Uma textura só, repetida na largura. Antes eram mais de mil círculos desenhados um a um, em todo quadro.
static func reticula(c: CanvasItem, r: Rect2, cor: Color, inc := INC) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0: return
	if _tret == null: _tret = load("res://texturas/reticula.png")
	if c.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED: c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var u := r.size.x / (r.size.y / 12.0) / 4.0; var d := inc * .5 * 12.0 / 4.0
	c.draw_primitive(cantos(r, inc), PackedColorArray([cor, cor, cor, cor]), PackedVector2Array([Vector2(d, .004), Vector2(u + d, .004), Vector2(u - d, .996), Vector2(-d, .996)]), _tret)
static var _form: Texture2D
const ANEIS := [.025, .045, .07, .11]      # espessura dividida pelo raio, na ordem da folha (tools/formas.py)
## Disco e anel tirados de uma folha pronta. draw_circle, draw_arc e draw_polygon criam memória de vídeo nova a cada chamada: num painel refeito em todo quadro isso custa caro, ainda mais no celular.
static func disco(c: CanvasItem, p: Vector2, r: float, cor: Color) -> void:
	if _form == null: _form = load("res://texturas/formas.png")
	var q := r * 256.0 / 248.0; c.draw_texture_rect_region(_form, Rect2(p.x - q, p.y - q, q * 2.0, q * 2.0), Rect2(0, 0, 512, 512), cor)
static func anel(c: CanvasItem, p: Vector2, r: float, e: float, cor: Color) -> void:
	if _form == null: _form = load("res://texturas/formas.png")
	var z := e / maxf(r, .01); var i := 0 if z < .035 else 1 if z < .057 else 2 if z < .09 else 3; var q := r * 128.0 / 112.0
	c.draw_texture_rect_region(_form, Rect2(p.x - q, p.y - q, q * 2.0, q * 2.0), Rect2(512 + (i % 2) * 256, (i / 2) * 256, 256, 256), cor)
## Três ou quatro cantos numa cor só.
static func tri(c: CanvasItem, p: PackedVector2Array, cor: Color) -> void: var k := PackedColorArray(); k.resize(p.size()); k.fill(cor); c.draw_primitive(p, k, PackedVector2Array())
## Polígono visto do centro, feito de fatias de quatro cantos.
static func leque(c: CanvasItem, m: Vector2, p: PackedVector2Array, cor: Color) -> void:
	for i in range(0, p.size(), 2): tri(c, PackedVector2Array([m, p[i], p[(i + 1) % p.size()], p[(i + 2) % p.size()]]), cor)
static func larg(f: Font, s: String, tam: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
## o: al (0 esq, 1 centro, 2 dir), ow/oc contorno, ow2/oc2 contorno de fora, inc inclinação da letra, e escala
static func texto(c: CanvasItem, f: Font, p: Vector2, s: String, tam: int, cor := Color.WHITE, o := {}) -> void:
	var al: int = o.get("al", 0); var w := larg(f, s, tam) if al else 0.0; var x := -w * .5 if al == 1 else -w if al == 2 else 0.0; var e: float = o.get("e", 1.0); var q := Vector2(x, 0)
	c.draw_set_transform_matrix(Transform2D(float(o.get("giro", 0.0)), p) * Transform2D(Vector2(e, 0), Vector2(-float(o.get("inc", .0)) * e, e), Vector2(0, o.get("dy", 0.0))))
	if o.get("ow2", 0) > 0: c.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, o.ow2, Color(o.get("oc2", TINTA), cor.a))
	if o.get("ow", 0) > 0: c.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, o.ow, Color(o.get("oc", TINTA), cor.a))
	c.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor); c.draw_set_transform_matrix(Transform2D.IDENTITY)
static func letreiro(c: CanvasItem, p: Vector2, s: String, tam: int, cor := Color.WHITE, fora := OURO, al := 0, e := 1.0) -> void:
	texto(c, t(), p + Vector2(tam * .05, tam * .08), s, tam, Color(TINTA, .35 * cor.a), {al = al, ow = int(tam * .42), oc = TINTA, inc = .14, e = e})
	texto(c, t(), p, s, tam, Color(cor, cor.a), {al = al, ow2 = int(tam * .42), oc2 = TINTA, ow = int(tam * .30), oc = fora, inc = .14, e = e}); texto(c, t(), p, s, tam, cor, {al = al, ow = int(tam * .17), oc = TINTA, inc = .14, e = e})
static func linhas(f: Font, s: String, tam: int, w: float) -> PackedStringArray:
	var r := PackedStringArray(); var l := ""
	for p in s.split(" "):
		var q := p if l == "" else l + " " + p
		if larg(f, q, tam) > w and l != "": r.append(l); l = p
		else: l = q
	if l != "": r.append(l)
	return r
static func quad(c: CanvasItem, p: Array, k: Array) -> void: c.draw_primitive(PackedVector2Array(p), PackedColorArray(k), PackedVector2Array())
## fitas de frevo correndo na diagonal
static func fitas(c: CanvasItem, z: Vector2, tempo: float, a := .10) -> void:
	var w := 92.0; var n := int((z.x + z.y) / w) + 6; var o := fposmod(tempo * 26.0, w * 4.0)
	for i in n: var x := i * w - w * 5.0 + o; placa(c, Rect2(x, -20, w * .5, z.y + 40), Color(FREVO[posmod(i, 4)], a), Color(FREVO[posmod(i, 4)], a * .35), .9)
static func mola(x: float) -> float:
	x = clampf(x, 0, 1); return 1.0 + 2.2 * pow(x - 1.0, 3) + 1.2 * pow(x - 1.0, 2) if x < 1.0 else 1.0
static func bandeirolas(c: CanvasItem, z: Vector2, tempo: float) -> void:
	for k in 2:
		var a := Vector2(-20 + k * z.x * .42, -6); var b := Vector2(z.x * (.62 + k * .45), -6); var n := 22
		for i in n:
			var f := (i + .5) / n; var p := a.lerp(b, f) + Vector2(0, sin(f * PI) * (38 + k * 16) + sin(tempo * 1.6 + i * .5) * 1.6); var s := 11.0; tri(c, PackedVector2Array([p + Vector2(-s, 0), p + Vector2(s, 0), p + Vector2(sin(tempo * 2.2 + i) * 2.0, s * 1.9)]), FREVO[i % 4])
## FREVO KART: letras pulando no compasso, cada uma de uma cor da sombrinha.
static func logo(c: Control, _t: float, o0 := Vector2.ZERO, k0 := 1.0) -> void:
	c.draw_set_transform(o0, 0.0, Vector2.ONE * k0)
	var f := Des.t(); var ent := clampf(_t * 1.6, 0, 1.4)
	var gi := _t * .9; var u := Vector2(498, 104); var R := 80.0
	for bd in [[9.0, Des.TINTA], [4.0, Color.WHITE]]:
		var pb := PackedVector2Array()
		for k in 96: var an := k * TAU / 96; pb.append(u + Vector2.from_angle(gi + an) * (R - 9.0 * absf(sin(an * 4.0)) * 1.0 + bd[0]))
		leque(c, u, pb, bd[1])
	for i in 8:
		var pl := PackedVector2Array([u])
		for k in 7: pl.append(u + Vector2.from_angle(gi + (i + k / 6.0) * TAU / 8) * (R - 9.0 * sin(k / 6.0 * PI)))
		var luz := .5 + .5 * cos(gi + (i + .5) * TAU / 8 + 2.3); var cb: Color = Des.FREVO[i % 4]; var pc := PackedColorArray([cb.lightened(.22)]); pc.resize(8)
		for k in 7: pc[k + 1] = cb.darkened(.05 + .32 * (1.0 - luz))
		for k in [1, 3, 5]: c.draw_primitive(PackedVector2Array([u, pl[k], pl[k + 1], pl[k + 2]]), PackedColorArray([pc[0], pc[k], pc[k + 1], pc[k + 2]]), PackedVector2Array())
		c.draw_line(u, u + Vector2.from_angle(gi + i * TAU / 8) * R, Color(Des.TINTA, .5), 2.5, true)
	disco(c, u, 9, Des.TINTA); disco(c, u, 5.5, Color.WHITE)
	for w in [["Frevo", 142, Vector2(58, 150), 0], ["Kart", 142, Vector2(150, 268), 5]]:
		var x := 0.0; var P := []
		for i in String(w[0]).length():
			var ch: String = w[0][i]; var a: float = _t * 3.4 + (i + w[3]) * .55; var e: float = Des.mola((ent - (i + w[3]) * .07) * 1.7); P.append([ch, w[2] + Vector2(x, -maxf(0.0, sin(a)) * 7.0), sin(a * .5 + i) * .05 + [-.05, .04, -.03, .05, -.04][i % 5], e, Des.FREVO[(i + w[3]) % 4] if w[3] == 0 else Color.WHITE]); x += Des.larg(f, ch, w[1]) - 3
		for p in 3:
			for q in P:
				if q[3] <= .01: continue
				var m: float = Des.larg(f, q[0], w[1]) * .5; c.draw_set_transform(o0 + (q[1] + Vector2(m, -w[1] * .35) + (Vector2(7, 10) if p == 0 else Vector2.ZERO)) * k0, q[2], Vector2(q[3], q[3]) * k0); var o := Vector2(-m, w[1] * .35)
				if p == 0: c.draw_string_outline(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], 50, Color(Des.TINTA, .55))
				elif p == 1: c.draw_string_outline(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], 50, Des.TINTA)
				else: c.draw_string_outline(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], 34, Color.WHITE if w[3] == 0 else Des.VERM); c.draw_string_outline(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], 12, Des.TINTA); c.draw_string(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1], q[4])
	c.draw_set_transform(Vector2.ZERO)
