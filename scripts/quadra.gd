class_name Quadra extends Obra
## Uma quadra da cidade aberta, de 96 m de lado, erguida fora da linha principal enquanto se dirige. As peças são as do Corra na sua rua (chão, casas, muros, postes),
## mas sem pista: todas as ruas valem, e cada parede olha para a rua que tem na frente. Duas quadras vizinhas se encontram sem emenda, seja qual for a que ficou pronta primeiro.
const LADO := CT * BL
const MARGEM := 36.0
const SG := 24.0
var ac: Acervo; var k := Vector2i.ZERO; var R := Rect2(); var ruas: Array = []; var minhas: Array[Casa] = []; var hist := false
var batem := []            # [a, b, alto]: o que para o kart. alto: também para a câmera
var redondos := []         # [centro, raio]: postes e troncos
var parados := []          # carros no meio-fio: [lugar, frente, meio comprimento, meia largura]
var calcadas := []         # por onde a gente anda
var pecas_inst := []       # [modelo, x, z, y, escala, giro]
var nomes_rua := []        # placas de esquina: [nome, x, y, z, giro]
var luzes := PackedVector3Array()
var gente_varanda := []
var vez := 0; var gasto := 0
var areas: Array[Enxerto.Area] = []; var coberta := false      # os bairros feitos à mão que entram nesta quadra; coberta: ela fica inteira dentro de um
func _init(a: Acervo, q: Vector2i, detalhe := true) -> void:
	ac = a; k = q; c = a.c; O = a.O; base = a.base; marcos = a.marcos; muitas = detalhe; R = Rect2(Vector2(q) * LADO, Vector2.ONE * LADO)
	for e in a.areas: if e.cx.intersects(R.grow(MARGEM)): areas.append(e); coberta = coberta or e.cobre(R.grow(1.0))
## O ponto cai num bairro feito à mão? Ali a cidade só ergue as pontes.
func feito(p: Vector2) -> bool:
	for e in areas: if e.dentro(p): return true
	return false
func alt(x: float, z: float) -> float: return ac.alt(x, z)

# ---------------------------------------------------------------- de perto
func ergue() -> void:
	_le(); _niveis(); _junta_casas(); _solo(); _margens(); _pontilhoes(); _viadutos(); if _desiste: return
	var d := _casario(); if _desiste: return
	_beiradas(); _plantas(); _estaciona(); gente_varanda = d.varandas; _indice(); _enfeites(); _malhas(); _limpa(); pronto = true
## Depois de pronta, fica só o que o jogo consulta enquanto se dirige: as ruas, o tipo do chão e as alturas.
func _limpa() -> void: _rb = {}; _cb = {}; _gb = {}; _ar = {}; _vd = {}; casas = []; minhas = []; C = PackedVector2Array(); D = C; NR = C; batem = []; redondos = []; pecas_inst = []; _alt = {}; _cel = {}

var _sg := {}      # célula de 24 m -> pedaços de rua: [a, b, altura em a, em b, meia largura, calçada, rua, modo (Acervo.Rua.modo)]
func _le() -> void:
	var g := R.grow(MARGEM); var l := Array(c.trechos_em(Rect2(g.position + O, g.size))); var hs := 0; var tot := 0; l.sort_custom(func(x, y): return c.classe[x] < c.classe[y] if c.classe[x] != c.classe[y] else x < y)
	for t: int in l:
		if ac.tapadas.has(t): continue
		var r: Acervo.Rua = ac.rua(t); if not r.cx.intersects(g): continue
		ruas.append(r); var nm := c.nome_de[t]; var antiga := c.marca[t] & Cidade.OLINDA and c.bairro(t) in Quarteirao.HISTORICO
		if r.cl < 10: tot += r.n; hs += r.n if antiga else 0
		for i in r.n:
			if r.cl >= 10 or r.ponte[i] > 1 or not g.has_point(r.C[i]) or areas.size() and r.ponte[i] == 0 and feito(r.C[i]): continue      # casa nenhuma olha para o viaduto
			C.append(r.C[i]); D.append(r.D[i]); NR.append(r.NR[i]); hw.append(r.hw[i] + r.ca - CALC); yt.append(r.y[i]); arco.append(t * 2); nome.append(nm); nap.append(r.ponte[i])
		var i := 0
		while i < r.n - 1:
			var j := mini(i + 4, r.n - 1); var md := r.modo(i); if r.sobe: for x in range(i + 1, j): if r.modo(x) != md: j = x; break      # onde a rampa começa, o pedaço acaba
			var a := r.C[i]; var b := r.C[j]; var q := i; i = j; if not g.grow(8.0).has_point(a) and not g.grow(8.0).has_point(b): continue
			if areas.size() and r.ponte[q] == 0 and r.ponte[j] == 0 and feito(a) and feito(b): continue
			if not r.sobe: md = int(r.ponte[q] != 0 and r.ponte[j] != 0)
			_sg.get_or_add(Vector2i(((a + b) * .5 / SG).floor()), []).append([a, b, r.y[q], r.y[j], (r.hw[q] + r.hw[j]) * .5, r.ca, ruas.size() - 1, md])
	if C.is_empty(): _empresta()
	n = C.size(); hist = hs * 2 > tot; velho = hist; aberta = true; chaos = ac.chao_em(g)
	for e: Array in chaos: if e[0] == "agua": aguas.append(e[1])
## Quadra sem rua por perto (mata, rio, pátio grande): a mais próxima empresta o jeito do bairro às casas que houver.
func _empresta() -> void:
	var v := []
	for r: float in [300.0, 900.0, 3000.0]:
		if v.is_empty(): v = c.perto(R.get_center() + O, r, false)
	if v.is_empty(): return
	var r := ac.rua(v[0]); var i := r.n / 2; C.append(r.C[i]); D.append(r.D[i]); NR.append(r.NR[i]); hw.append(r.hw[i]); yt.append(r.y[i]); arco.append(r.t * 2); nome.append(c.nome_de[r.t]); nap.append(0)
func perto(p: Vector2) -> Vector2:
	var md := INF; var mi := 0
	if n == 0: return Vector2(999.0, 0)
	for i in n: var d := C[i].distance_squared_to(p); if d < md: md = d; mi = i
	return Vector2(sqrt(md), mi)
func trechos_perto(_p: Vector2, _r: float) -> Array: return []
func na_rua(p: Vector2, folga := 0.0) -> Array:
	var m := INF; var r := []; var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []):
			var d := Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p); if d < e[4] + folga and d < m: m = d; r = [ruas[e[6]].t, d]
	return r
## A altura de um ponto: o terreno, que em volta das ruas se acerta ao nível delas. Onde duas se encontram vale a mistura das duas, para não abrir degrau.
func _altura_em(x: float, z: float) -> float:
	var h := alt(x, z); var p := Vector2(x, z); var q := Vector2i((p / SG).floor()); var mel := {}
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []):
			if e[7]: continue      # a ponte passa por cima: o chão embaixo dela é a margem e o rio
			var a: Vector2 = e[0]; var ab: Vector2 = e[1] - a; var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), .01), 0.0, 1.0); var d := p.distance_to(a + ab * u)
			if d > e[4] + e[5] + 11.0: continue
			var v = mel.get(e[6]); if v == null or d < v[0]: mel[e[6]] = [d, lerpf(e[2], e[3], u), e[4] + e[5]]
	if mel.is_empty(): return h
	var sw := 0.0; var sy := 0.0; var fm := 0.0
	for v: Array in mel.values(): var f := 1.0 - smoothstep(v[2] + .5, v[2] + 11.0, v[0]); if f > 0.0: var w := f / pow(v[0] * v[0] + 1.0, 1.5); sw += w; sy += w * v[1]; fm = maxf(fm, f)
	return lerpf(h, sy / sw, fm) if sw > 0.0 else h
## Alturas de quatro em quatro metros, com uma volta de folga em torno da quadra.
const NH := BL * 4 + 9
var hh := PackedFloat32Array(); var _hx := 0.0; var _hz := 0.0
func _niveis() -> void:
	hh.resize(NH * NH); _hx = R.position.x - 16.0; _hz = R.position.y - 16.0
	for j in NH: for i in NH: hh[j * NH + i] = _altura_em(_hx + i * 4.0, _hz + j * 4.0)
	for a in range(-1, BL + 2): for b in range(-1, BL + 2): var q := k * BL + Vector2i(a, b); _alt[q] = _no(a * 4, b * 4); if a <= BL and b <= BL: _cel[q] = false
	for a in range(-1, BL + 1): for b in range(-1, BL + 1):
		var h00 := _no(a * 4, b * 4); var h10 := _no(a * 4 + 4, b * 4); var h01 := _no(a * 4, b * 4 + 4); var h11 := _no(a * 4 + 4, b * 4 + 4)
		for t: Vector2i in [Vector2i(2, 2), Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)]:
			var u := t.x * .25; var w := t.y * .25; var v := h00 + (h10 - h00) * u + (h11 - h10) * w if u >= w else h00 + (h11 - h01) * u + (h01 - h00) * w
			if absf(_no(a * 4 + t.x, b * 4 + t.y) - v) > .035: _cel[k * BL + Vector2i(a, b)] = true; break
func _no(i: int, j: int) -> float: return hh[(j + 4) * NH + i + 4]
func H(x: float, z: float) -> float:
	var u := (x - _hx) * .25; var v := (z - _hz) * .25; if u < 0.0 or v < 0.0 or u >= NH - 1 or v >= NH - 1: return _altura_em(x, z)
	var i := int(u); var j := int(v); var a := j * NH + i; u -= i; v -= j; return hh[a] + (hh[a + 1] - hh[a]) * u + (hh[a + NH + 1] - hh[a + 1]) * v if u >= v else hh[a] + (hh[a + NH + 1] - hh[a + NH]) * u + (hh[a + NH] - hh[a]) * v

# ---------------------------------------------------------------- casas
func _junta_casas() -> void:
	for w: Array in ac.casas_em(R.grow(MARGEM)):
		if w[7]: continue
		var o := Casa.new(); o.p = w[0]; o.h = w[1]; o.tipo = w[2]; o.id = w[3]; o.c = w[4]; o.a = w[5]
		if w[6] > 36.0:      # prédio que passa por várias quadras: a conta é longa e dá sempre o mesmo, então só a primeira a faz
			var pr = ac.aparado(w[4])
			if pr == null: var fica := _apara(o, w[6]); pr = o.p if fica else PackedVector2Array(); ac.guarda_aparado(w[4], pr)
			if pr.is_empty(): continue
			o.p = pr; o.a = area(pr); o.c = meio(pr)
		elif not _apara(o, w[6]): continue
		_mede_c(o); casas.append(o); if R.has_point(w[4]): minhas.append(o)
	for i in marcos.size():
		if not marcos[i].cx.intersects(R.grow(MARGEM)): continue
		for p: PackedVector2Array in marcos[i].ps: var o := Casa.new(); o.p = p; o.h = marcos[i].alto; o.tipo = 9; o.marco = i; o.id = 2000000 + i; o.c = meio(p); o.a = area(p); o.d = 0.0; casas.append(o)
	_arestas(); morro = _no_morro()
## Ladeira é o terreno que diz, e não as ruas lidas: a quadra vista de longe tem de dar a mesma resposta, senão a casa mudaria de cor e de telhado quando se chega perto.
func _no_morro() -> bool:
	for a in 3: for b in 3: if alt(R.position.x + a * LADO * .5, R.position.y + b * LADO * .5) > 15.0: return true
	return false
## A rua mais perto do meio da casa e quanto falta, no máximo, entre ela e a parede: num prédio enorme o meio fica longe de tudo.
func _mede_c(o: Casa) -> void:
	var v := perto(o.c); var r := 0.0; for w in o.p: r = maxf(r, w.distance_to(o.c))
	o.i = int(v.y); o.d = maxf(0.0, v.x - r)
## As ruas que podem encostar numa casa. Bastam as da quadra quando a casa cabe na margem dela; para um prédio enorme pergunta-se ao mapa, e assim ele sai igual em todas as quadras em que toca.
func _ruas_da_casa(cx: Rect2) -> Array:
	if R.grow(MARGEM).encloses(cx.grow(4.0)): return ruas
	var l := Array(c.trechos_em(Rect2(cx.position + O, cx.size).grow(6.0))).filter(func(t): return c.classe[t] < 10 and not ac.tapadas.has(t)); l.sort_custom(func(x, y): return c.classe[x] < c.classe[y] if c.classe[x] != c.classe[y] else x < y); return l.map(func(t): return ac.rua(t))
## A rua tem de passar: a casa que invade a calçada é aparada, e a que sobra menor que um quartinho sai.
func _apara(o: Casa, r: float) -> bool:
	var cx := caixa(o.p); var g: Array = [o.p]; var mexeu := false
	for ru: Acervo.Rua in _ruas_da_casa(cx):
		if ru.cl >= 10 or not ru.cx.intersects(cx.grow(2.0)): continue
		var a := -1; var b := -1; var lim: float = r + 9.0
		for i in ru.n: if ru.C[i].distance_squared_to(o.c) < (lim + ru.hw[i]) * (lim + ru.hw[i]): a = i if a < 0 else a; b = i
		if a < 0: continue
		a = maxi(0, a - 1); b = mini(ru.n - 1, b + 1); var encosta := false
		for i in range(a, b + 1):
			var z := ru.hw[i] + ru.ca + .15; if not cx.grow(z).has_point(ru.C[i]): continue
			if Geometry2D.is_point_in_polygon(ru.C[i], o.p): encosta = true; break
			for j in o.p.size(): if Geometry2D.get_closest_point_to_segment(ru.C[i], o.p[j], o.p[(j + 1) % o.p.size()]).distance_squared_to(ru.C[i]) < z * z: encosta = true; break
			if encosta: break
		if not encosta: continue
		mexeu = true
		for f: PackedVector2Array in _corredor(ru, a, b, ru.ca + .25):
			var nv := []; for h: PackedVector2Array in g: nv.append_array(tira(h, f))
			g = nv
	if not mexeu: return true
	var melhor := PackedVector2Array(); var ma := 15.0
	for h: PackedVector2Array in g: var a := area(h); if a > ma: ma = a; melhor = h
	if melhor.is_empty(): return false
	o.p = alisa(melhor, .32); if o.p.size() < 3: return false
	if Geometry2D.is_polygon_clockwise(o.p): o.p.reverse()      # o motor conta o sentido com y para cima, e no mapa z cresce para baixo: virado ao contrário, a casa sai do avesso
	o.a = area(o.p); o.c = meio(o.p); return true
## O leito de uma rua entre dois pontos dela, mais uma folga de cada lado, em pedaços curtos de largura igual.
func _corredor(ru: Acervo.Rua, a: int, b: int, fora: float) -> Array:
	var s := []; var i := a
	while i < b:
		var j := mini(b, i + 12); if b - j < 4: j = b
		var w := 0.0; for x in range(i, j + 1): w += ru.hw[x] / (j - i + 1)
		for g in Geometry2D.offset_polyline(ru.C.slice(i, j + 1), w + fora, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND): if not Geometry2D.is_polygon_clockwise(g): s.append(alisa(g, .05))
		i = j
	return s
func _casario() -> Dictionary:
	var m := Molde.new(); m.g1 = LADO; m.g2 = LADO; var fa := Fachadas.new(m); var q := Beira.new(self); var d := q._sai("casas")
	for o in minhas: q._estilo(o); q._casa(o, m, fa, d)
	guarda(m); return d

# ---------------------------------------------------------------- chão
func _solo() -> void:
	if coberta: return
	var g := R.grow(12.0); for e in areas: if e.cx.intersects(R): _rb.get_or_add(k, []).append([e.reg, "", Color.WHITE, 0.0, e.cx])      # primeiro o buraco do bairro feito à mão: nada da cidade entra nele
	for ru: Acervo.Rua in ruas:
		if not ru.cx.intersects(g): continue
		var t := ru.t; var cl := ru.cl; var mat := "calcada" if cl >= 10 and cl != 13 else "areia" if cl == 13 else "paralelo" if c.bairro(t) in Quarteirao.HISTORICO and c.marca[t] & Cidade.OLINDA or c.bairro(t) == "Bairro do Recife" and cl in [4, 5, 6, 7] else "asfalto_rua"
		for e: Array in _dentro(ru, g, 1): for f: PackedVector2Array in _corredor(ru, e[0], e[1], maxf(ru.ca, .3) - .12): _poe(_gb, [f, "", Color.WHITE, 0.0, caixa(f)])      # o chão não fura o tabuleiro
		for e: Array in _dentro(ru, g, 0):
			for f: PackedVector2Array in _corredor(ru, e[0], e[1], 0.0): _poe(_rb, [f, mat, Color.WHITE, 0.0 if cl < 10 else .07, caixa(f)])
			if ru.ca > 0.0: for f: PackedVector2Array in _corredor(ru, e[0], e[1], ru.ca): _poe(_cb, [f, "calcada", Color("#e9dccb") if velho else Color.WHITE, .1, caixa(f)])
	const COMO := {"campo": ["grama", "#dfe8c8", .05], "praca": ["calcada", "#efe6d4", .07], "mangue": ["lama", "#ffffff", .0], "areia": ["areia", "#ffffff", .02], "verde": ["grama", "#ffffff", .04], "cemiterio": ["grama", "#e8e6d8", .04]}
	for e: Array in chaos:
		if e[0] == "agua": _poe(_gb, [e[1], "", Color.WHITE, 0.0, e[2]])
		else: var q: Array = COMO[e[0]]; _poe(_gb, [e[1], q[0], Color(q[1]), q[2], e[2], e[0]])
	_quintais(); _bloco(k); _marcas()
## Os pedaços de uma rua que passam dentro de um retângulo: [[início, fim]...]. so: só os que vão desse modo (0 no chão, 1 em ponte rente à água).
func _dentro(ru: Acervo.Rua, g: Rect2, so := -1) -> Array:
	var s := []; var a := -1
	for i in ru.n - 1:
		var v := (g.has_point(ru.C[i]) or g.has_point(ru.C[i + 1])) and not (areas.size() and ru.ponte[i] == 0 and ru.ponte[i + 1] == 0 and feito(ru.C[i]) and feito(ru.C[i + 1])); if so >= 0 and v: v = ru.modo(i) == so
		if v: a = i if a < 0 else a
		elif a >= 0: s.append([a, i]); a = -1
	if a >= 0: s.append([a, ru.n - 1])
	return s
func _quintais() -> void:
	var z := Quarteirao.new(self)
	for a in range(0, BL + 1): for b in range(0, BL + 1):
		var q := k * BL + Vector2i(a, b); var u := Vector2(q) * CT; var d := 26.0; var arv := 99.0
		for h in casas: var r := caixa(h.p); d = minf(d, Vector2(maxf(maxf(r.position.x - u.x, u.x - r.end.x), 0.0), maxf(maxf(r.position.y - u.y, u.y - r.end.y), 0.0)).length())
		for t: Array in ac.arvores_em(Rect2(u - Vector2.ONE * 9.0, Vector2.ONE * 18.0)): arv = minf(arv, t[0].distance_to(u))
		var centro := n > 0 and z.zona_em(u) in [Quarteirao.DOWNTOWN, Quarteirao.ANTIGO]
		_vd[q] = maxf((d - 9.0) / 8.0 - (1.4 if centro else 0.0), (9.5 - arv) / 7.0 - (.5 if d < 2.0 else 0.0)) + float(absi(hash(q)) % 1000) / 2500.0 - .2
## Faixa tracejada no meio das avenidas.
func _marcas() -> void:
	var m := Molde.new(); m.no("pintura_%d_%d" % [k.x, k.y])
	for ru: Acervo.Rua in ruas:
		if ru.cl > 5 or ru.L < 24.0: continue
		for i in range(4, ru.n - 5, 4):
			var a := ru.C[i]; if not R.has_point(a) or ru.hw[i] < 3.0 or areas.size() and ru.ponte[i] == 0 and feito(a): continue
			var b := ru.C[i + 1]; var v := ru.NR[i] * .07; var po := ru.ponte[i] != 0 and ru.ponte[i + 1] != 0; var ya := (ru.y[i] if po else H(a.x, a.y)) + .025; var yb := (ru.y[i + 1] if po else H(b.x, b.y)) + .025; m.quad("tinta", Vector3(a.x - v.x, ya, a.y - v.y), Vector3(a.x + v.x, ya, a.y + v.y), Vector3(b.x + v.x, yb, b.y + v.y), Vector3(b.x - v.x, yb, b.y - v.y), Color("#e9e4d2"))
	guarda(m)

## Onde a terra encontra a água: muro de contenção ou, na praia, a areia que entra no mar.
func _margens() -> void:
	var m := Molde.new(); m.no("cais")
	for p: PackedVector2Array in aguas:
		if not caixa(p).intersects(R): continue
		var n2 := p.size(); var np := PackedVector2Array(); np.resize(n2); var s := 1.0
		for i in n2: np[i] = ((p[(i + 1) % n2] - p[i]).normalized() + (p[i] - p[i - 1]).normalized()).orthogonal().normalized()
		for i in n2: var w := (p[i] + p[(i + 1) % n2]) * .5; var nn := (p[(i + 1) % n2] - p[i]).orthogonal().normalized(); if p[i].distance_to(p[(i + 1) % n2]) > 2.0: s = 1.0 if Geometry2D.is_point_in_polygon(w + nn * .2, p) else -1.0; break
		for i in n2:
			var a := p[i]; var b := p[(i + 1) % n2]; if not R.grow(1.0).intersects(Rect2(a, Vector2.ZERO).expand(b)): continue
			var wa := a + O; var wb := b + O; var q := ceili(a.distance_to(b) / 14.0)
			if (is_equal_approx(wa.x, wb.x) and absf(fposmod(wa.x + 1.0, c.tam) - 1.0) < .1) or (is_equal_approx(wa.y, wb.y) and absf(fposmod(wa.y + 1.0, c.tam) - 1.0) < .1): continue      # divisa de quadra do mapa, não é margem
			for j in q:
				var u := a.lerp(b, float(j) / q); var v := a.lerp(b, float(j + 1) / q); if not R.has_point((u + v) * .5) or areas.size() and feito((u + v) * .5): continue
				var nu := np[i].lerp(np[(i + 1) % n2], float(j) / q) * s; var nv := np[i].lerp(np[(i + 1) % n2], float(j + 1) / q) * s
				if s > 0.0: var tu := u; u = v; v = tu; tu = nu; nu = nv; nv = tu      # a face do muro e a da areia olham para a água
				var hu := H(u.x, u.y); var hv := H(v.x, v.y)
				if tipo_chao((u + v) * .5 - (nu + nv) * 1.5) == "areia": var ub := u + nu * 11.0; var vb := v + nv * 11.0; m.quad("areia", Vector3(ub.x, -.9, ub.y), Vector3(vb.x, -.9, vb.y), Vector3(v.x, hv + .02, v.y), Vector3(u.x, hu + .02, u.y), Color("#e9dcc2")); continue
				m.quad("cais", Vector3(u.x, minf(nivel(hu), agua_em(u.x, u.y)) - 1.5, u.y), Vector3(v.x, minf(nivel(hv), agua_em(v.x, v.y)) - 1.5, v.y), Vector3(v.x, hv + .12, v.y), Vector3(u.x, hu + .12, u.y), Color.WHITE)
	guarda(m)
## Ponte sobre a água: tabuleiro, calçadas, guarda-corpo, viga e pilares.
var vaos := []      # [a, b, altura em a, em b, meia largura, calçada, modo, rumo, comprimento]
func _vao(a: Vector2, b: Vector2, ya: float, yb: float, w: float, ca: float, md: int) -> void: var l := maxf(a.distance_to(b), .01); vaos.append([a, b, ya, yb, w, ca, md, (b - a) / l, l])
func _pontilhoes() -> void:
	var m := Molde.new(); var cl := Color("#d9d3c5")
	for ru: Acervo.Rua in ruas:
		m.no("ponte"); var ca := maxf(ru.ca, .3)
		for i in ru.n - 1:
			if ru.modo(i) != 1: continue
			var A := ru.C[i]; var B := ru.C[i + 1]; if R.grow(4.0).has_point((A + B) * .5): _vao(A, B, ru.y[i], ru.y[i + 1], (ru.hw[i] + ru.hw[i + 1]) * .5, ca, 1)
			if not R.has_point((A + B) * .5): continue
			var ya := ru.y[i]; var yb := ru.y[i + 1]; var na := ru.NR[i]; var nb := ru.NR[i + 1]; var h0 := ru.hw[i]; var h1 := ru.hw[i + 1]
			var P := func(s: float, lat0: float, lat1: float, dy: float, fim: bool) -> Vector3: var w: Vector2 = B + nb * s * lat1 if fim else A + na * s * lat0; return Vector3(w.x, (yb if fim else ya) + dy, w.y)
			m.quad("asfalto_rua" if ru.cl < 10 else "calcada", P.call(-1.0, h0, h1, 0.0, false), P.call(1.0, h0, h1, 0.0, false), P.call(1.0, h0, h1, 0.0, true), P.call(-1.0, h0, h1, 0.0, true), Color.WHITE)
			m.quad("concreto", P.call(1.0, h0 + ca, h1 + ca, -.75, false), P.call(-1.0, h0 + ca, h1 + ca, -.75, false), P.call(-1.0, h0 + ca, h1 + ca, -.75, true), P.call(1.0, h0 + ca, h1 + ca, -.75, true), cl)      # por baixo
			for s: float in [-1.0, 1.0]:
				var a0: Vector3 = P.call(s, h0, h1, .10, false); var a1: Vector3 = P.call(s, h0, h1, .10, true); var b0: Vector3 = P.call(s, h0 + ca, h1 + ca, .10, false); var b1: Vector3 = P.call(s, h0 + ca, h1 + ca, .10, true); var q := [a0, b0, b1, a1] if s > 0.0 else [b0, a0, a1, b1]
				m.quad("calcada", q[0], q[1], q[2], q[3], Color("#e6e0d4")); var v0 := a0 - Vector3(0, .10, 0); var v1 := a1 - Vector3(0, .10, 0); var f0 := b0 - Vector3(0, .85, 0); var f1 := b1 - Vector3(0, .85, 0)
				if s > 0.0: m.quad("concreto", v1, v0, a0, a1, cl); m.quad("concreto", f0, f1, b1, b0, cl)      # meio-fio e viga
				else: m.quad("concreto", v0, v1, a1, a0, cl); m.quad("concreto", f1, f0, b0, b1, cl)
				var g0 := A + na * s * (h0 + ca - .12); var g1 := B + nb * s * (h1 + ca - .12); if _noutra(ru, (g0 + g1) * .5): continue      # outra rua chega aqui: sem guarda-corpo
				var gi := atan2(-(g1 - g0).y, (g1 - g0).x); for v: Vector3 in [Vector3(.13, 1.02, .07), Vector3(.06, .52, .05)]: _barra(m, Vector3(g0.x, ya + v.y, g0.y), Vector3(g1.x, yb + v.y, g1.y), v.x, v.z, cl)
				if i % 2 == 0: m.caixa("pedra", Vector3(g0.x, ya + .55, g0.y), Vector3(.24, .92, .24), cl, "xXzZ", gi)
				batem.append([g0, g1, false, "ponte"])
			if i % 9 == 4 and ru.L > 30.0: m.caixa("concreto", Vector3(A.x, (ya - .75 - 1.6) * .5, A.y), Vector3(.9, ya - .75 + 1.6, (h0 + ca) * 1.5), cl, "xXzZ", atan2(-ru.D[i].y, ru.D[i].x))
		if ru.cl in [10, 11, 15]: _ponta(m, ru, ca, cl, false); _ponta(m, ru, ca, cl, true)
	guarda(m)
## Viadutos e rampas (scripts/viaduto.gd): o desenho, a altura em que a roda pisa e o que segura o kart. Quem está em cima bate na mureta; quem está embaixo, no pilar e na parede da rampa.
var sobe := false
func _viadutos() -> void:
	var m := Molde.new()
	for ru: Acervo.Rua in ruas:
		if not ru.sobe or ru.cl >= 10: continue
		sobe = true; Viaduto.faz(self, m, ru, pecas_inst); Viaduto.pintura(self, m, ru)
		for i in ru.n - 1:
			var md := ru.modo(i); if md < 2: continue
			var A := ru.C[i]; var B := ru.C[i + 1]; var me := (A + B) * .5; if not R.grow(4.0).has_point(me): continue
			_vao(A, B, ru.y[i], ru.y[i + 1], (ru.hw[i] + ru.hw[i + 1]) * .5 + .1, 0.0, md); if not R.has_point(me): continue
			var y := (ru.y[i] + ru.y[i + 1]) * .5; var alto := y - v_chao(me); var livre_ := false
			for s: float in [-1.0, 1.0]:
				if v_vizinha(ru, Viaduto._beira(ru, i, s), y): livre_ = true; continue
				var a := A + ru.NR[i] * s * (ru.hw[i] + .12); var b := B + ru.NR[i + 1] * s * (ru.hw[i + 1] + .12); var de := y - 1.5 if md == 2 else y - alto * .5
				batem.append([a, b, false, "mureta", de, y + 3.0]); if md == 3: batem.append([A + ru.NR[i] * s * (ru.hw[i] + Viaduto.MURETA), B + ru.NR[i + 1] * s * (ru.hw[i + 1] + Viaduto.MURETA), false, "rampa", -INF, de])
			if md == 3 and alto > .9 and not livre_: var w0 := ru.NR[i] * (ru.hw[i] + .3); var w1 := ru.NR[i + 1] * (ru.hw[i + 1] + .3); _cheios.append([PackedVector2Array([A - w0, A + w0, B + w1, B - w1]), minf(ru.y[i], ru.y[i + 1])])
	guarda(m)
var _cheios := []      # o corpo das rampas: [contorno, altura de cima]
func v_zero() -> Vector2: return R.position
func v_perto(p: Vector2) -> bool: return R.grow(30.0).has_point(p)
func v_dentro(p: Vector2) -> bool: return R.has_point(p)
func v_chao(p: Vector2) -> float: return H(p.x, p.y) if hh.size() else alt(p.x, p.y)
## O ponto cai no leito de outra rua que vai na mesma altura? Ali as duas se juntam e não há mureta.
func v_vizinha(ru: Acervo.Rua, p: Vector2, y: float) -> bool:
	var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []):
			if ruas[e[6]] == ru or ruas[e[6]].cl >= 10: continue
			var w := Geometry2D.get_closest_point_to_segment(p, e[0], e[1]); if w.distance_to(p) >= e[4] + .1: continue
			var dy := absf(lerpf(e[2], e[3], w.distance_to(e[0]) / maxf((e[0] as Vector2).distance_to(e[1]), .01)) - y); if dy < .36 or dy < 1.5 and _esquina_de(ru.t, ruas[e[6]].t, p): return true
	return false
## As duas ruas se encontram numa esquina perto deste ponto? Numa esquina em ladeira, a poucos metros dela as duas já estão em alturas um pouco diferentes.
func _esquina_de(a: int, b: int, p: Vector2) -> bool:
	for no: int in [c.de[a], c.para[a]]: if (no == c.de[b] or no == c.para[b]) and (c.nos[no] - ac.O).distance_to(p) < 17.0: return true
	return false
## Cabe uma coluna aqui, sem ficar no leito de nenhuma rua que passa embaixo?
func v_livre(ru: Acervo.Rua, p: Vector2, raio: float, y: float) -> bool:
	var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []): if ruas[e[6]] != ru and ruas[e[6]].cl < 10 and minf(e[2], e[3]) < y - 1.0 and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + raio: return false
	return true
func v_coluna(p: Vector2, raio: float, topo: float) -> void: redondos.append([p, raio, topo])
## Um pedaço de corrimão de ponta a ponta: na rampa, ele desce com ela em vez de fazer degrau. w e h: meia largura e meia altura.
func _barra(m: Molde, a: Vector3, b: Vector3, w: float, h: float, cor: Color) -> void:
	var e := Vector2(b.x - a.x, b.z - a.z).normalized(); var s := Vector3(-e.y, 0, e.x) * w; var u := Vector3(0, h, 0)
	m.quad("pedra", a + s + u, b + s + u, b - s + u, a - s + u, cor); m.quad("pedra", a + s - u, b + s - u, b + s + u, a + s + u, cor)
	m.quad("pedra", b - s - u, a - s - u, a - s + u, b - s + u, cor); m.quad("pedra", a - s - u, b - s - u, b + s - u, a + s - u, cor)
	m.quad("pedra", a - s - u, a + s - u, a + s + u, a - s + u, cor); m.quad("pedra", b + s - u, b - s - u, b - s + u, b + s + u, cor)
## Passarela que o mapa acaba no meio da água (um trapiche): a ponta se fecha com guarda-corpo, em vez de parecer cortada.
func _ponta(m: Molde, ru: Acervo.Rua, ca: float, cl: Color, fim: bool) -> void:
	var i := ru.n - 1 if fim else 0; var no := c.para[ru.t] if fim else c.de[ru.t]; var o := ru.C[i]; var y := ru.y[i] + .10
	if ru.ponte[i] == 0 or c.viz_ini[no + 1] - c.viz_ini[no] > 1 or not R.has_point(o) or not aguas.any(func(p): return Geometry2D.is_point_in_polygon(o, p)): return
	var u := ru.D[i] * (1.0 if fim else -1.0); var e := Vector2(u.y, -u.x); var w := ru.hw[i] + ca; var a := o - e * w; var b := o + e * w
	m.no("ponte"); m.quad("concreto", Vector3(a.x, y - .85, a.y), Vector3(b.x, y - .85, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y), cl)
	var g0 := a + e * .12 - u * .13; var g1 := b - e * .12 - u * .13; var mi := (g0 + g1) * .5; var gi := atan2(-e.y, e.x); var l := g0.distance_to(g1)
	m.caixa("pedra", Vector3(mi.x, y + .92, mi.y), Vector3(l + .26, .14, .26), cl, "xXyYzZ", gi); m.caixa("pedra", Vector3(mi.x, y + .42, mi.y), Vector3(l, .10, .12), cl, "yYzZ", gi)
	for g: Vector2 in [g0, mi, g1]: m.caixa("pedra", Vector3(g.x, y + .45, g.y), Vector3(.24, .92, .24), cl, "xXzZ", gi)
	batem.append([g0, g1, false, "ponte"])
## O ponto está no leito de outra rua? classes: só valem as abaixo desta. O viaduto que passa por cima não conta.
func _noutra(ru: Acervo.Rua, p: Vector2, classes := 99) -> bool:
	var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []): if e[7] != 2 and ruas[e[6]] != ru and ruas[e[6]].cl < classes and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + .1: return true
	return false
## Embaixo ou dentro de um viaduto ou de uma rampa: ali não cabe poste, fio nem copa.
func coberto(p: Vector2, folga := 0.0) -> bool:
	if not sobe: return false
	var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []): if e[7] > 1 and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + Viaduto.MURETA + folga: return true
	return false

## Água parada em todo buraco do chão, menos no do bairro feito à mão, que traz o chão dele.
func _riacho(m: Molde, p: PackedVector2Array, ag: PackedVector2Array, pl: Array) -> void:
	for e in areas: if ag.size() == e.reg.size() and ag == e.reg: return
	super(m, p, ag, pl)
# ---------------------------------------------------------------- beiras: muros, postes, fios e placas
## Um pedaço de rua tratado como a fita de uma corrida aberta: assim valem os muros, os postes e as placas do Corra na sua rua.
class Tira extends Obra:
	var mae: Quadra
	func _init(q: Quadra, ru: Acervo.Rua, a: int, b: int) -> void:
		mae = q; c = q.c; O = q.O; base = q.base; casas = q.casas; _ar = q._ar; velho = q.velho; morro = q.morro; aberta = true; il = -999; ic = 1 << 20; n = b - a + 1; L = (n - 1) * 2.0; C = ru.C.slice(a, b + 1); D = ru.D.slice(a, b + 1); NR = ru.NR.slice(a, b + 1); yt = ru.y.slice(a, b + 1); nap = ru.ponte.slice(a, b + 1)
		for i in range(a, b + 1): hw.append(ru.hw[i] + ru.ca - CALC)
		arco.resize(n); arco.fill(ru.t * 2); nome.resize(n); nome.fill(c.nome_de[ru.t]); kk.resize(n)
	func alt(x: float, z: float) -> float: return mae.alt(x, z)
	func H(x: float, z: float) -> float: return mae.H(x, z)
	func na_rua(p: Vector2, folga := 0.0) -> Array: return mae.na_rua(p, folga)
	func coberto(p: Vector2, folga := 0.0) -> bool: return mae.coberto(p, folga)
	func tipo_chao(p: Vector2) -> String: return mae.tipo_chao(p)
	func perto(p: Vector2) -> Vector2:
		var md := INF; var mi := 0
		for i in n: var d := C[i].distance_squared_to(p); if d < md: md = d; mi = i
		return Vector2(sqrt(md), mi)
class Beira extends Quarteirao:
	func _barreira(_i: int, _j: int, _s: float, _q: int, _m: Molde, _d: Dictionary, _rr: RandomNumberGenerator, _g: int) -> void: pass
	func _laje_cheia(_k: Obra.Casa, _fr: Array, _y: float, _fa: Fachadas, _d: Dictionary) -> void: pass
	## Na cidade aberta toda rua é caminho: muro nenhum atravessa o leito de outra.
	func _ergue_muro(fa: Fachadas, a: Vector2, b: Vector2, ya: float, yb: float, f: Fachadas.Feitio, portao := 0) -> void:
		var q := maxi(1, ceili(a.distance_to(b) / 1.2)); var mae := (o as Tira).mae
		for x in q + 1: var v := a.lerp(b, float(x) / q); if o.na_rua(v, .5).size() or mae.areas.size() and mae.feito(v): return      # nem entra no bairro feito à mão
		super(fa, a, b, ya, yb, f, portao)
const PASSEIO := 15      # a classe do calçadão colado numa avenida
func _beiradas() -> void:
	var m := Molde.new(); m.g1 = LADO; m.g2 = LADO
	for ru: Acervo.Rua in ruas:
		if ru.cl == PASSEIO:
			for e: Array in _dentro(ru, R, 0):
				for s: float in [-1.4, 1.4]:
					var l := PackedVector2Array(); var yy := PackedFloat32Array(); for i in range(e[0], e[1] + 1): l.append(ru.C[i] + ru.NR[i] * s); yy.append(ru.y[i] + .07)
					_passeio(ru, l, yy)
		if ru.cl > 9 or ru.ca <= 0.0: continue
		for e: Array in _dentro(ru, R, 0):
			if e[1] - e[0] < 3: continue
			var t := Tira.new(self, ru, e[0], e[1]); var q := Beira.new(t); q.segs = []; q.dobra = false; q.frentes()
			q._beira(0); q._beira(1); if muitas: q._fios()
			q._placas(); q._ladeiras(); q.fecha()
			for x: Array in q.segs: batem.append([x[0], x[1], x[2] > 2.0, "muro"])
			for x: Array in t.inst:
				if areas.size() and feito(Vector2(x[1], x[2])) or coberto(Vector2(x[1], x[2]), .5): continue
				pecas_inst.append(x); var nm := String(x[0]); var px := Vector2(x[1], x[2])
				if nm.begins_with("poste"): redondos.append([px, .16])
				elif nm.begins_with("carro"): parados.append([px, -Vector2(sin(x[5]), cos(x[5])), 2.05, .88])      # os do estacionamento também são sólidos
			nomes_rua.append_array(t.placas); for mo in t.prontos: m.soma(mo)
			for s: float in [-1.0, 1.0]:      # por onde a gente passa
				var l := PackedVector2Array(); var yy := PackedFloat32Array(); for i in t.n: l.append(t.borda(i, s * (t.hw[i] + CALC - ru.ca * .5))); yy.append(t.yt[i] + .10)
				_passeio(ru, l, yy)
	guarda(m)
## Quem anda na calçada atravessa a esquina, mas não passeia por dentro de outra rua: o que segue no leito dela por mais de vinte metros sai do caminho.
func _passeio(ru: Acervo.Rua, l: PackedVector2Array, yy: PackedFloat32Array) -> void:
	var a := 0; var i := 0; var n2 := l.size(); var poe := func(de: int, ate: int) -> void: if ate - de > 5: calcadas.append([l.slice(de, ate), yy.slice(de, ate)])
	while i < n2:
		if not _noutra(ru, l[i], 10): i += 1; continue
		var b := i; while b < n2 and _noutra(ru, l[b], 10): b += 1
		if b - i > 10: poe.call(a, i); a = b
		i = b
	poe.call(a, n2)

# ---------------------------------------------------------------- árvores e carros parados
func _plantas() -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = absi(hash(k)) % 1000003; var ja := {}; var z := Quarteirao.new(self)
	for e: Array in ac.arvores_em(R):
		var p: Vector2 = e[0]; if n:
			var q := perto(p); var i := int(q.y); var W := hw[i] + CALC
			if q.x < W + .6:      # copa por cima da rua: o tronco vai para trás da calçada
				if q.x < hw[i] * .5 or nap[i]: continue
				p = C[i] + NR[i] * signf(lado(p, i)) * (W + .75)
		var g := Vector2i((p / 2.4).floor()); if ja.has(g) or areas.size() and feito(p) or not livre(p, .75) or na_rua(p, 2.2).size() or tipo_chao(p) == "agua": continue
		ja[g] = true; var al: float = e[1]; var fina: bool = e[2] < .17 * al + .9; var zn := z.zona_em(p) if n else Quarteirao.SUBURBIO; var qual := "arvore"; var b := 6.9; var r := rg.randf()
		if al > 6.0 and r < (.60 if zn == Quarteirao.ORLA else .30 if fina else .10): qual = "coqueiro"; b = 10.25
		elif al > 13.0 and zn == Quarteirao.CHIQUE and r > .93: qual = "imperial"; b = 18.7
		elif al > 9.5: qual = "mangueira"; b = 9.6
		pecas_inst.append([qual, p.x, p.y, H(p.x, p.y), clampf(al / b, .5, 1.75), rg.randf() * TAU]); redondos.append([p, .26])
	for ru: Acervo.Rua in ruas:
		if not Quarteirao.orla(c, ru.t): continue
		for e: Array in Quarteirao.coqueiros(ru.C, ru.hw[0], ru.t):
			var p: Vector2 = e[0]; if not R.has_point(p) or na_rua(e[1], 1.0).size() or na_rua(p, 1.0).size() or areas.size() and feito(p) or not livre(p, .75) or tipo_chao(p) == "agua": continue
			var g := Vector2i((p / 2.4).floor()); if ja.has(g): continue
			ja[g] = true; pecas_inst.append(["coqueiro", p.x, p.y, H(p.x, p.y), e[2], e[3]]); redondos.append([p, .26])
func _estaciona() -> void:
	for ru: Acervo.Rua in ruas:
		if ru.cl > 7 or ru.cl == 6 or ru.L < 26.0: continue      # rua de pedestre não tem carro parado
		var rg := RandomNumberGenerator.new(); rg.seed = ru.t * 31 + 5; var lado_da := 1.0 if rg.randf() < .5 else -1.0      # rua estreita só tem carro parado de um lado
		for i in range(5, ru.n - 5, 3):
			var r := rg.randf(); var s := 1.0 if rg.randf() < .5 else -1.0; if ru.hw[i] < 4.4: s = lado_da
			var qual := rg.randi_range(0, 5); if r > .26 or ru.hw[i] < 3.1 or ru.ponte[i] or not R.has_point(ru.C[i]) or areas.size() and feito(ru.C[i]): continue
			if ru.hw[i] - maxf(ru.faixa(i - 1), ru.faixa(i + 1)) < 2.95: continue      # a rua está mudando de largura: o carro ficaria na faixa de quem passa
			var p := ru.C[i] + ru.NR[i] * s * (ru.hw[i] - 1.0); var d := ru.D[i] * s * -1.0; if not livre(p, 1.1) or parados.any(func(x): return x[0].distance_to(p) < 5.2) or _esquina(ru, p) or _na_faixa(ru, i, p, d): continue
			parados.append([p, d, 2.05, .88]); pecas_inst.append(["carro_%d" % qual, p.x, p.y, H(p.x, p.y) + .02, 1.0, atan2(-d.x, -d.y)])
## Um carro parado aqui encosta na linha de quem passa? Acontece no lado de dentro de uma curva fechada, e onde a mesma rua volta por perto.
func _na_faixa(ru: Acervo.Rua, i: int, p: Vector2, d: Vector2) -> bool:
	for j in range(0, ru.n, 2): if absi(j - i) > 6 and ru.C[j].distance_to(p) < ru.hw[j] + 1.4: return true
	for j in range(maxi(0, i - 6), mini(ru.n, i + 7)):
		for lat: float in [0.0, ru.faixa(j), -ru.faixa(j)]:
			var v := ru.C[j] + ru.NR[j] * lat - p; if Vector2(maxf(0.0, absf(v.dot(d)) - 2.05), maxf(0.0, absf(v.cross(d)) - .88)).length() < 1.05: return true
	return false
## Há outra rua cruzando aqui?
func _esquina(ru: Acervo.Rua, p: Vector2) -> bool:
	var q := Vector2i((p / SG).floor())
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []): if e[7] != 2 and ruas[e[6]] != ru and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + 3.4: return true
	return false

# ---------------------------------------------------------------- o que o jogo pergunta enquanto se dirige
const CB := 8.0; const FOLGA := 3.0
var bw := {}      # célula de 8 m -> paredes que passam a menos de três metros dela: [a, b, alta]
var bc := {}      # célula de 8 m -> o que é fechado e toca nela: [contorno, caixa, tapa a vista, altura de cima]
var br := {}      # célula de 8 m -> postes, troncos e pilares por perto: [centro, raio, altura de cima (só os pilares)]
var bt := {}      # célula de 8 m -> os vãos de ponte e de viaduto que passam nela
func _indice() -> void:
	for e: Array in parados:      # carro parado bate como uma parede baixa
		var o: Vector2 = e[0]; var f: Vector2 = e[1] * e[2]; var l: Vector2 = Vector2(-e[1].y, e[1].x) * e[3]; var p := PackedVector2Array([o - f - l, o + f - l, o + f + l, o - f + l]); _fechado(p, false)
		for i in 4: batem.append([p[i], p[(i + 1) % 4], false, "carro"])
	for e: Array in batem: _parede(e)
	for e: Array in _cheios: _fechado(e[0], true, false, e[1])
	for e: Array in vaos:
		var r := _celulas(Rect2(e[0], Vector2.ZERO).expand(e[1]).grow(float(e[4]) + float(e[5])), false); for x in range(r.position.x, r.end.x): for z in range(r.position.y, r.end.y): bt.get_or_add(Vector2i(x, z), []).append(e)
	for o in casas:      # casa e monumento param o kart em toda quadra em que tocam, cada uma com as suas células: um prédio enorme já é sólido antes de chegar a quadra do meio dele
		if not caixa(o.p).grow(FOLGA).intersects(R): continue
		_fechado(o.p, true, true, v_chao(o.c) + o.h); var q := "marco" if o.tipo == 9 else "casa"
		for i in o.p.size(): _parede([o.p[i], o.p[(i + 1) % o.p.size()], true, q], true)
	for e: Array in redondos:
		var r := Rect2(e[0], Vector2.ZERO).grow(FOLGA)
		for x in range(floori(r.position.x / CB), floori(r.end.x / CB) + 1): for z in range(floori(r.position.y / CB), floori(r.end.y / CB) + 1): br.get_or_add(Vector2i(x, z), []).append(e)
## Tudo o que uma quadra usa. Fica lido e pronto antes de a cidade aparecer: o primeiro coqueiro ou a primeira rua de paralelepípedo não seguram a tela. O teste quadras confere que não falta nenhum.
const MATERIAIS := ["agua", "areia", "asfalto_rua", "cais", "calcada", "chao_longe", "cimento", "cobogo", "concreto", "emissivo_letra", "esq_escura", "esquadria", "fachada", "ferro", "gradil", "grama", "laje", "laje_longe", "lama", "madeira", "metal", "metal_velho", "moldura", "paralelo", "parede", "parede_nova", "pedra", "plastico", "reboco", "tecido", "telha", "telha_longe", "tinta", "vidro_escuro", "vidro_simples"]
const PECAS := ["arbusto_0", "arbusto_1", "arbusto_2", "arvore", "capim_0", "capim_1", "carro_0", "carro_1", "carro_2", "carro_3", "carro_4", "carro_5", "castanhola", "coqueiro", "coqueiro_b", "coqueiro_c", "ficus", "flamboyant", "imperial", "mangueira", "poste", "poste_colonial", "poste_duplo", "poste_ponte"]
## As células de 8 m que um retângulo toca. minhas_: só as desta quadra.
const QC := int(LADO / CB)
func _celulas(r: Rect2, minhas_: bool) -> Rect2i:
	var a := Vector2i((r.position / CB).floor()); var b := Vector2i((r.end / CB).floor()) + Vector2i.ONE; if minhas_: a = a.max(k * QC); b = b.min((k + Vector2i.ONE) * QC)
	return Rect2i(a, (b - a).max(Vector2i.ZERO))
func _parede(e: Array, minhas_ := false) -> void:
	var a: Vector2 = e[0]; var b: Vector2 = e[1]; var r := _celulas(Rect2(a, Vector2.ZERO).expand(b).grow(FOLGA), minhas_); var longa := a.distance_squared_to(b) > 90.0
	for x in range(r.position.x, r.end.x): for z in range(r.position.y, r.end.y):
		if longa: var w := Vector2(x + .5, z + .5) * CB; if Geometry2D.get_closest_point_to_segment(w, a, b).distance_to(w) > FOLGA + 5.7: continue
		bw.get_or_add(Vector2i(x, z), []).append(e)
func _fechado(p: PackedVector2Array, alta := true, minhas_ := false, topo := INF) -> void:
	var cx := caixa(p); var e := [p, cx, alta, topo]; var r := _celulas(cx, minhas_)
	for x in range(r.position.x, r.end.x): for z in range(r.position.y, r.end.y): bc.get_or_add(Vector2i(x, z), []).append(e)
## O tipo do chão (0 rua, 1 calçada, 2 mato, 3 praça, 4 quintal, 5 água), descoberto só nos pontos por onde alguém passa e guardado de meio em meio metro.
const TP := int(LADO * 2.0); const ALTO := [0.0, .10, .045, .07, .03, 0.0]
var _tp := PackedByteArray()
func tipo_em(x: float, z: float) -> int:
	if _tp.is_empty(): _tp.resize(TP * TP); _tp.fill(255)
	var i := clampi(int((x - R.position.x) * 2.0), 0, TP - 1); var j := clampi(int((z - R.position.y) * 2.0), 0, TP - 1); var v := _tp[j * TP + i]
	if v == 255: v = _tipo(R.position + Vector2(i + .5, j + .5) * .5); _tp[j * TP + i] = v
	return v
func _tipo(p: Vector2) -> int:
	var q := Vector2i((p / SG).floor()); var r := 9
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _sg.get(q + Vector2i(dx, dz), []):
			if e[7] > 1: continue      # o que está embaixo do viaduto é o chão de verdade
			var d: float = Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) - e[4]
			if d < 0.0: return 0
			if d < e[5]: r = 1
	if r == 1: return 1
	for e: Array in chaos: if e[2].has_point(p) and Geometry2D.is_point_in_polygon(p, e[1]): return 5 if e[0] == "agua" else 3 if e[0] == "praca" else 2
	return 4
## A altura em que a roda pisa. Em cima de uma ponte, a do tabuleiro. ry: a altura de quem pergunta, para saber em que andar ele está; sem ela, vale o andar de baixo.
func piso(x: float, z: float, ry := -INF) -> float:
	if vaos.size(): var y := _tabuleiro(Vector2(x, z), ry); if y > -90.0: return y
	return H(x, z) + ALTO[tipo_em(x, z)]
## O tabuleiro em que se pisa neste ponto, ou -99. A ponte rente à água e a rampa valem sempre, porque embaixo delas não se passa; o viaduto, só para quem já está à altura dele.
const PASSO_ALTO := 1.2
func _tabuleiro(p: Vector2, ry := -INF) -> float: return _leito(p, ry).x
## A altura e o modo do tabuleiro. Um pedaço responde pelo que está ao lado dele; além da ponta, só se nenhum outro cobrir o ponto (a beira de fora de uma curva): senão, na ladeira, valeria a altura de alguns metros adiante.
func _leito(p: Vector2, ry: float) -> Vector2:
	var l = bt.get(Vector2i((p / CB).floor())); if l == null: return Vector2(-99, 0)
	var r := Vector2(-99, 0); var s := r
	for e: Array in l:
		var v: Vector2 = p - e[0]; var u: Vector2 = e[7]; var t := v.dot(u); var c: float = e[8]; var f := clampf(t, 0.0, c); var d := (v - u * f).length(); if d > e[4] + e[5]: continue
		var y := lerpf(e[2], e[3], f / c) + (.10 if d > e[4] else 0.0); if e[6] == 2 and y > ry + PASSO_ALTO: continue
		if t > -.2 and t < c + .2:
			if y > r.x: r = Vector2(y, e[6])
		elif y > s.x: s = Vector2(y, e[6])
	return r if r.x > -90.0 else s
## A face de baixo do tabuleiro que passa por cima deste ponto, para quem está à altura ry.
func teto(p: Vector2, ry: float) -> float:
	var l = bt.get(Vector2i((p / CB).floor())); var r := INF; if l == null: return r
	for e: Array in l:
		if e[6] != 2: continue
		var w := Geometry2D.get_closest_point_to_segment(p, e[0], e[1]); if p.distance_to(w) > e[4] + .35: continue
		var y := lerpf(e[2], e[3], e[0].distance_to(w) / maxf(e[0].distance_to(e[1]), .01)); if y > ry + PASSO_ALTO: r = minf(r, y - Viaduto.GROSSO)
	return r
## Em que andar se está: 0 no chão, 1 em ponte rente à água, 2 em cima de um viaduto, 3 numa rampa.
func andar(p: Vector2, ry := -INF) -> int: return int(_leito(p, ry).y)

# ---------------------------------------------------------------- o que vai para a tela
var malhas := []       # [nome, malha, materiais], com as medidas a partir do meio da quadra
var instancias := {}   # modelo -> doze números por peça
var tris := 0
func meio_3d() -> Vector3: var v := R.get_center(); return Vector3(v.x, 0, v.y)
## As malhas são montadas aqui mesmo, fora da linha principal: lá só falta dar os materiais e pendurar.
func _malhas() -> void:
	var t := Transform3D(Basis.IDENTITY, -meio_3d()); var t2 := Transform2D(0.0, -R.position)
	for m in prontos:
		for nm: String in m.sacos:
			var a := ArrayMesh.new(); var mats := []
			for mat: String in m.sacos[nm]:
				var s: Molde.Saco = m.sacos[nm][mat]; if s.i.is_empty(): continue
				s.v = t * s.v; if nm.begins_with("chao"): s.u = t2 * s.u
				a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays()); mats.append(mat); tris += s.i.size() / 3
			if mats.size(): malhas.append([nm, a, mats])
	prontos = []
class Lista: var f := PackedFloat32Array()
func _enfeites() -> void:
	var ce := meio_3d(); var g := {}
	for q: Array in pecas_inst:
		var o := Vector3(q[1], q[3], q[2]); var nm: String = q[0]; if Pista.ESPECIES.has(nm): var l: Array = Pista.ESPECIES[nm]; nm = l[Pista._sorte(o) % l.size()]
		var e: float = q[4]; var b := Basis(Vector3.UP, q[5]).scaled(Vector3(e, e, e)); var w := o - ce; var s: Lista = g.get(nm); if s == null: s = Lista.new(); g[nm] = s
		s.f.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, w.x, b.x.y, b.y.y, b.z.y, w.y, b.x.z, b.y.z, b.z.z, w.z]))
		match String(q[0]):
			"poste": luzes.append(o + b * Vector3(1.9, 7.6, 0))
			"poste_colonial": luzes.append(o + Vector3(0, 3.6, 0))
			"poste_ponte": luzes.append(o + Vector3(0, 4.6, 0))
			"poste_duplo": luzes.append(o + b * Vector3(1.9, 8.7, 0))
	for nm: String in g: instancias[nm] = g[nm].f

# ---------------------------------------------------------------- de longe
## A mesma quadra vista de longe: paredes lisas com a textura das janelas, telhados planos, o chão em quatro pedaços e uma saia na borda, para não abrir fresta com a vizinha.
func de_longe() -> void:
	var m := Molde.new(); m.no("longe"); const T := 48.0; var q := Quarteirao.new(self); _le_ruas_longe(); morro = _no_morro(); _pontes_longe(m)
	for w: Array in ac.casas_em(R):
		if w[7] or not R.has_point(w[4]) or w[5] < (34.0 if muitas else 60.0): continue
		var o := Casa.new(); o.p = w[0]; o.h = w[1]; o.tipo = w[2]; o.id = w[3]; o.c = w[4]; o.a = w[5]; if n: _mede_c(o); q._estilo(o)
		else: o.cp = Color(Fachadas.CASA[o.id % Fachadas.CASA.size()])
		var p := alisa(o.p, 1.0); if p.size() < 3: continue
		var y := INF; var ys := 0.0; for v in p: var h := alt(v.x, v.y); y = minf(y, h); ys += h / p.size()
		var topo := ys + (o.nf * 2.95 + 5.0 if o.est == "torre" else o.h); m.paredes("fachada", p, y - .8, topo, Color(o.cp, Fachadas.ALFA[o.est])); m.tampa("telha_longe" if o.telha else "laje_longe", p, topo, o.ct if o.telha else Color("#d5cfc2"))
	var ag := []; var faz := []; var quadro := ret(R.grow(.5)); for e in areas: for g in Geometry2D.intersect_polygons(e.reg, quadro): ag.append([e.reg, caixa(g), ""])
	for e: Array in ac.chao_em(R):
		if not e[0] in ["agua", "areia", "campo", "verde", "mangue", "cemiterio"]: continue
		for g in Geometry2D.intersect_polygons(e[1], quadro): (ag if e[0] == "agua" else faz).append([g, caixa(g), "margem" if e[0] == "agua" else "areia" if e[0] == "areia" else "chao_longe"])
	for ru: Acervo.Rua in ruas:
		if ru.cl > 8: continue
		for e: Array in _dentro(ru, R.grow(8.0), 0): for f: PackedVector2Array in _corredor(ru, e[0], e[1], .6): faz.push_front([f, caixa(f), "asfalto_rua"])
	for a in 2: for b in 2:
		var x := R.position.x + a * T; var z := R.position.y + b * T; var rc := Rect2(x, z, T, T); var pl := [x, z, T, alt(x, z), alt(x + T, z), alt(x, z + T), alt(x + T, z + T)] + cantos_longe(x, z, T); var liv := [ret(rc)]
		for e: Array in ag:
			if not e[1].intersects(rc): continue
			var nv := []; for p: PackedVector2Array in liv: _riacho(m, p, e[0], pl); nv.append_array(tira(p, e[0]))
			liv = nv
		for e: Array in faz:
			if not e[1].intersects(rc): continue
			var nv := []
			for p: PackedVector2Array in liv:
				for g in Geometry2D.intersect_polygons(p, e[0]): _chapa(m, e[2], g, pl, 0.0, Color.WHITE)
				nv.append_array(tira(p, e[0]))
			liv = nv
		for p: PackedVector2Array in liv: _chapa(m, "cimento", p, pl, 0.0, Color.WHITE)
		for e: Array in [[0, 0, 1, 0, b == 0], [1, 1, 0, 1, b == 1], [0, 1, 0, 0, a == 0], [1, 0, 1, 1, a == 1]]:      # a saia, menos onde há água: ali ela seria um muro no meio do rio
			if not e[4]: continue
			var p := Vector2(x + e[0] * T, z + e[1] * T); var v := Vector2(x + e[2] * T, z + e[3] * T); var bo := Rect2(p, Vector2.ZERO).expand(v).grow(.1); var seg := [PackedVector2Array([p, v])]
			for g: Array in ag:
				if seg.is_empty() or not g[1].intersects(bo): continue
				var ns := []; for s: PackedVector2Array in seg: ns.append_array(Geometry2D.clip_polyline_with_polygon(s, g[0]))
				seg = ns
			for s: PackedVector2Array in seg:
				var s0 := s[0]; var s1 := s[s.size() - 1]; if (s1 - s0).dot(v - p) < 0.0: s0 = s[s.size() - 1]; s1 = s[0]
				var y0 := _plano(pl, s0); var y1 := _plano(pl, s1); m.quad("cimento", Vector3(s1.x, y1 - 4.0, s1.y), Vector3(s0.x, y0 - 4.0, s0.y), Vector3(s0.x, y0, s0.y), Vector3(s1.x, y1, s1.y), Color.WHITE)
		for g: Array in ag: if g[2] == "margem" and g[1].intersects(rc): _cais_longe(m, g[0], rc, pl)
	guarda(m); _malhas(); _limpa(); ruas = []; aguas = []; pronto = true
## De longe, a beira da água é só o muro: um painel por pedaço de margem, da altura do chão até abaixo da água.
func _cais_longe(m: Molde, p: PackedVector2Array, rc: Rect2, pl: Array) -> void:
	var s := 0.0; for i in p.size(): s += p[i - 1].cross(p[i])
	var q := R.grow(.5); var ce := ret(rc)
	for i in p.size():
		var a := p[i - 1]; var b := p[i]; if s < 0.0: a = p[i]; b = p[i - 1]
		if a.distance_squared_to(b) < 1.0 or not rc.grow(1.0).intersects(Rect2(a, Vector2.ZERO).expand(b)): continue
		if absf(a.x - b.x) < .05 and (absf(a.x - q.position.x) < .1 or absf(a.x - q.end.x) < .1 or absf(fposmod(a.x + O.x + 1.0, c.tam) - 1.0) < .1): continue      # divisa de quadra, não é margem
		if absf(a.y - b.y) < .05 and (absf(a.y - q.position.y) < .1 or absf(a.y - q.end.y) < .1 or absf(fposmod(a.y + O.y + 1.0, c.tam) - 1.0) < .1): continue
		for l: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), ce):
			var u := l[0]; var v := l[l.size() - 1]; if (v - u).dot(b - a) < 0.0: u = l[l.size() - 1]; v = l[0]
			if areas.size() and feito((u + v) * .5): continue
			var hu := _plano(pl, u); var hv := _plano(pl, v); m.quad("cais", Vector3(u.x, minf(nivel(hu), agua_em(u.x, u.y)) - 1.5, u.y), Vector3(v.x, minf(nivel(hv), agua_em(v.x, v.y)) - 1.5, v.y), Vector3(v.x, hv, v.y), Vector3(u.x, hu, u.y), Color.WHITE)
## De longe a ponte é só o tabuleiro com as duas vigas, de seis em seis metros.
func _pontes_longe(m: Molde) -> void:
	var cl := Color("#d9d3c5")
	for ru: Acervo.Rua in ruas:
		if ru.sobe and ru.cl < 10: Viaduto.longe(self, m, ru)
		var i := 0; var ca := maxf(ru.ca, .3)
		while i < ru.n - 1:
			var j := mini(i - i % 3 + 3, ru.n - 1); if ru.ponte[i] != 1 or ru.ponte[j] != 1: j = i + 1
			var a := i; i = j; if ru.ponte[a] != 1 or ru.ponte[j] != 1 or not R.has_point((ru.C[a] + ru.C[j]) * .5): continue
			var na := ru.NR[a] * (ru.hw[a] + ca); var nb := ru.NR[j] * (ru.hw[j] + ca); var ya := ru.y[a]; var yb := ru.y[j]; var A := ru.C[a]; var B := ru.C[j]
			m.quad("asfalto_rua", Vector3(A.x - na.x, ya, A.y - na.y), Vector3(A.x + na.x, ya, A.y + na.y), Vector3(B.x + nb.x, yb, B.y + nb.y), Vector3(B.x - nb.x, yb, B.y - nb.y), Color.WHITE)
			m.quad("concreto", Vector3(A.x + na.x, ya - .85, A.y + na.y), Vector3(B.x + nb.x, yb - .85, B.y + nb.y), Vector3(B.x + nb.x, yb + 1.0, B.y + nb.y), Vector3(A.x + na.x, ya + 1.0, A.y + na.y), cl)
			m.quad("concreto", Vector3(B.x - nb.x, yb - .85, B.y - nb.y), Vector3(A.x - na.x, ya - .85, A.y - na.y), Vector3(A.x - na.x, ya + 1.0, A.y - na.y), Vector3(B.x - nb.x, yb + 1.0, B.y - nb.y), cl)
func _le_ruas_longe() -> void:
	var g := R.grow(10.0); var l := Array(c.trechos_em(Rect2(g.position + O, g.size))); l.sort()
	for t: int in l:
		if c.classe[t] > 8 or ac.tapadas.has(t): continue
		var r: Acervo.Rua = ac.rua(t); if not r.cx.intersects(g): continue
		ruas.append(r); for i in range(0, r.n, 3): if g.has_point(r.C[i]): C.append(r.C[i]); arco.append(t * 2); hw.append(r.hw[i])
	if C.is_empty(): _empresta()
	n = C.size()
