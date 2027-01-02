class_name Quarteirao extends RefCounted
## As casas e a beira da rua de uma Obra: o estilo de cada prédio, muros e portões, barreiras, postes e fiação, árvores, placas, carros parados, trânsito e gente.
const HISTORICO := ["Carmo", "Amparo", "Varadouro", "Bonsucesso", "Guadalupe", "Monte", "Amaro Branco", "Santa Tereza"]      # a Olinda antiga
const CENTRO := ["Bairro do Recife", "Santo Antônio", "São José", "Boa Vista", "Soledade", "Coelhos", "Paissandu", "Ilha do Leite", "Santo Amaro", "Cabanga"]
const PRAIA := ["Boa Viagem", "Pina", "Brasília Teimosa", "Bairro Novo", "Casa Caiada", "Rio Doce", "Jardim Atlântico", "Piedade", "Janga"]
const NOBRE := ["Aflitos", "Graças", "Espinheiro", "Jaqueira", "Casa Forte", "Parnamirim", "Poço da Panela", "Santana", "Monteiro", "Apipucos", "Derby", "Tamarineira", "Rosarinho", "Encruzilhada", "Madalena", "Torre", "Ilha do Retiro", "Torreão", "Hipódromo", "Ponto de Parada"]
enum {SUBURBIO, ANTIGO, DOWNTOWN, ORLA, CHIQUE, LADEIRA}
enum {VAZIO, COLADA, RECUO, BOCA, ABERTO, AGUA}      # o que há na beira da calçada, ponto a ponto
const FITAS := ["#e4262c", "#ffc713", "#1f64d6", "#1fa34a", "#f26a1b"]
const FRASES := ["FREVO", "MARACATU", "CIRANDA", "CAVALO-MARINHO", "COCO DE RODA", "VIVA O MANGUE", "OXENTE!", "ARRETADO", "VISSE?", "É FESTA NA RUA"]
var o: Obra; var n := 0
var st := [PackedByteArray(), PackedByteArray()]; var quem := [PackedInt32Array(), PackedInt32Array()]; var vao := [PackedFloat32Array(), PackedFloat32Array()]
var postes := []
var _saida := {}      # por tarefa: o que ela acrescenta a inst, publico, varandas e placas; junta-se em ordem no fim
func _init(obra: Obra) -> void: o = obra
func zona_em(p: Vector2) -> int: return _zona(int(o.perto(p).y))
func _sai(k: String) -> Dictionary: var d := {"inst": [], "publico": [], "varandas": [], "placas": []}; o._trava.lock(); _saida[k] = d; o._trava.unlock(); return d

# ---------------------------------------------------------------- estilo de cada casa
func _zona(i: int) -> int:
	var t := o.arco[i] >> 1; var b := o.c.bairro(t); var ol := o.c.marca[t] & Cidade.OLINDA != 0
	if ol and b in HISTORICO: return ANTIGO
	if b in PRAIA: return ORLA
	if not ol and b in CENTRO: return DOWNTOWN
	if not ol and b in NOBRE: return CHIQUE
	return LADEIRA if o.morro else SUBURBIO
func _estilo(k: Obra.Casa) -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = k.id * 7919 + 13; var h := k.h; var A := k.a; var z := _zona(k.i); var t := o.arco[k.i] >> 1; var cl := o.c.classe[t]; k.zona = z; var s := func(l: Array) -> Color: return Color(l[rg.randi() % l.size()])
	var nf := 1 if h < 5.2 else 2 if h < 8.2 else 3 if h < 11.0 else maxi(3, roundi(h / 3.2)); k.nf = nf; k.cd = Color("#f6f1e4"); k.ce = s.call(Fachadas.POR); k.ct = s.call(Fachadas.TELHA); k.est = "centro"
	if nf >= 7 and A > 130.0 and (z != DOWNTOWN or nf > 13): k.est = "torre"; k.nf = maxi(5, roundi((h - (3.6 if nf < 9 else 6.4) - 1.0) / 2.95)); k.cp = s.call(Fachadas.ALTA); k.cd = Color.WHITE; k.telha = false; return
	match z:
		ANTIGO: k.est = "colonial" if nf < 4 else "centro"; k.cp = s.call(Fachadas.OLI); k.cd = Color("#fbf7ec"); k.telha = true; k.h = nf * 3.6 + .35; if nf > 3: k.h = h; k.telha = false
		DOWNTOWN:
			if nf < 4 and rg.randf() < .5: k.est = "ecletico"; k.nf = mini(nf, 3); k.h = k.nf * 4.0 + .6; k.cp = s.call(Fachadas.REC); k.cd = Color("#fdf8ec"); k.telha = true
			else: k.cp = s.call(Fachadas.REC + Fachadas.ALTA); k.h = maxf(h, nf * 3.2 + .5) if nf > 3 else nf * 3.3 + .5; k.telha = nf < 3 and rg.randf() < .35
		CHIQUE:
			if nf < 3 and A > 150.0 and rg.randf() < .30: k.est = "ecletico"; k.h = nf * 4.0 + .6; k.cp = s.call(Fachadas.CASA); k.cd = Color("#fdf8ec"); k.telha = true
			else: k.cp = s.call(Fachadas.CASA); k.h = h if nf > 3 else nf * 3.1 + .4; k.telha = nf < 4 and rg.randf() < .78
		LADEIRA: var r := rg.randf(); k.cp = s.call(Fachadas.COL) if r < .52 else s.call(Fachadas.CASA) if r < .86 else Color("#b9795a"); k.h = h if nf > 3 else nf * 2.95 + .35; k.telha = nf < 3 and rg.randf() < .42
		_: k.cp = s.call(Fachadas.COL) if rg.randf() < .40 else s.call(Fachadas.CASA); k.h = h if nf > 3 else nf * 3.0 + .4; k.telha = nf < 3 and rg.randf() < (.50 if z == ORLA else .62)
	if nf > 3: k.telha = false; k.cp = s.call(Fachadas.CASA + Fachadas.ALTA)
	if A > 420.0 or k.tipo == 3: k.telha = k.tipo == 3 and A < 2600.0 and k.p.size() < 7; k.ct = Color("#b9beb9") if k.tipo == 3 else k.ct
	k.loja = k.est != "colonial" and k.tipo in [0, 3] and rg.randf() < (.78 if cl < 3 else .62 if cl == 3 or cl == 6 else .80 if z == DOWNTOWN else .12)

# ---------------------------------------------------------------- o que há de cada lado, ponto a ponto
func prepara() -> void:
	for k in o.casas: _estilo(k)
	for k in o.longe: _estilo(k)
	frentes()
func frentes() -> void:
	n = o.n
	for q in 2:
		var s := -1.0 if q == 0 else 1.0; var e := PackedByteArray(); var w := PackedInt32Array(); var v := PackedFloat32Array()
		for i in n:
			var W := o.hw[i] + Obra.CALC; var p := o.borda(i, s * (W + 1.3)); var r := o.na_rua(p, .2); var g := o.raio(o.borda(i, s * (W - .4)), o.NR[i] * s, 30.0); var vv: float = g[0] - .4; var t := RECUO if g[1] >= 0 else VAZIO
			if o.nap[i] or o.coberto(p, .3): t = AGUA      # embaixo do viaduto e ao lado da rampa não há casa nem muro
			elif r.size() and o.c.classe[r[0]] < 9: t = BOCA
			elif g[1] >= 0 and vv < 1.5: t = COLADA
			elif g[1] >= 0 and o.casas[g[1]].tipo == 9: t = ABERTO      # diante de um monumento não há muro: há gente
			else:
				var ch := o.tipo_chao(o.borda(i, s * (W + 2.4)))
				if ch == "agua": t = AGUA
				elif ch in ["praca", "campo", "areia", "mangue"] or ch == "verde" and vv > 11.0: t = ABERTO
			e.append(t); w.append(g[1]); v.append(vv)
		for volta in 2:      # o que dura menos de três pontos é fresta entre duas casas: segue o vizinho
			var i := 0
			while i < n:
				var j := i + 1
				while j < n and e[j] == e[i] and w[j] == w[i]: j += 1
				if j - i < 3 and i > 0 and not e[i] in [BOCA, AGUA]:
					var d := i - 1 if e[i - 1] < BOCA or j >= n else j
					for x in range(i, j): e[x] = e[d]; w[x] = w[d]; v[x] = v[d]
				i = j
		st[q] = e; quem[q] = w; vao[q] = v
	_postes()
func tarefas() -> Array:
	var t := [_beira.bind(0), _beira.bind(1), _pontas, _fios, _festa, _arvores, _carros, _placas, _ladeiras]; var g := {}; var l := {}
	for k in o.casas: g.get_or_add(Vector2i((k.c / 85.0).floor()), []).append(k)
	for k in o.longe: l.get_or_add(Vector2i((k.c / 300.0).floor()), []).append(k)
	for k in g: t.append(_casas.bind(k, g[k]))
	for k in l: t.append(_longe.bind(k, l[k]))
	t.append_array(_chao_longe()); return t
func fecha() -> void:
	var ks := _saida.keys(); ks.sort()
	for k in ks: var d: Dictionary = _saida[k]; o.inst.append_array(d.inst); o.publico.append_array(d.publico); o.varandas.append_array(d.varandas); o.placas.append_array(d.placas)

# ---------------------------------------------------------------- casas
func _casas(k: Vector2i, l: Array) -> void:
	var m := Molde.new(); var fa := Fachadas.new(m); var d := _sai("casa_%d_%d" % [k.x, k.y])
	for q: Obra.Casa in l: _casa(q, m, fa, d)
	o.guarda(m)
func _casa(k: Obra.Casa, m: Molde, fa: Fachadas, d: Dictionary) -> void:
	if k.tipo == 9: return      # o modelo vem pronto (Obra.cenario)
	fa.rg.seed = k.id * 31 + 7; m.predio(k.c.x, k.c.y); var p := k.p; var mm := p.size(); var ymin := INF; var y := 0.0; var fr := []
	for v in p: var h := o.Hp(v); ymin = minf(ymin, h); y += h / mm
	var melhor := INF; var mf := Vector2.ZERO
	for i in mm:      # a parede que olha para a pista diz o nível do térreo
		var a := p[(i + 1) % mm]; var b := p[i]; var l := a.distance_to(b); if l < .05: continue
		var e := (b - a) / l; var mi := (a + b) * .5; var q := o.perto(mi); var j := int(q.y); var fc := Vector2(-e.y, e.x).dot((o.C[j] - mi) / maxf(q.x, .01)); var dd := q.x - o.hw[j] - Obra.CALC; fr.append([a, b, l, fc, dd])
		if fc > .45 and l > 1.2 and dd < melhor: melhor = dd; mf = mi
	if melhor < 30.0: y = o.Hp(mf)
	y += .14; var yb := ymin - .8; k.y = y; var H := k.h; var est := k.est
	if k.tipo == 1 and k.a > 70.0 and k.a < 2200.0: fa.igreja(p, o.C[k.i], y, Color("#f7f3e8")); return
	if k.tipo == 6: _coberta(p, y, minf(H, 6.0), m, k); return
	if est == "torre": fa.torre(p, y, k.nf, k.cp, k.cd, k.d < 62.0, d.varandas); return
	var al: float = Fachadas.ALFA[est]; var nf := k.nf
	for f: Array in fr:
		var a: Vector2 = f[0]; var b: Vector2 = f[1]; var l: float = f[2]; var dd: float = f[4]
		if f[3] > .05 and dd < 24.0 and l > .9: m.aresta(a, b, y); fa.fachada(l, H, nf, est, k.cp, k.cd, k.ce, yb - y, dd < 11.0, k.loja and dd < 7.0 and f[3] > .6); m.solta()
		else: var h := y + H - yb; m.quad_uv("fachada", Vector3(a.x, yb, a.y), Vector3(b.x, yb, b.y), Vector3(b.x, y + H, b.y), Vector3(a.x, y + H, a.y), Color(k.cp, al), Vector2.ZERO, Vector2(l, 0), Vector2(l, -h), Vector2(0, -h))
	if k.telha and fa.telhado(p, y + H, k.ct, .5 if est == "colonial" else .12 if est == "ecletico" and melhor < 24.0 else .38, .46 if k.tipo != 3 else .2): return
	fa.laje(p, y + H, k.cd); var dentro := Geometry2D.is_point_in_polygon(k.c, p)
	if dentro and k.a > 40.0 and fa.acaso() < .55: fa.caixa_agua(k.c, y + H + .35)
	if nf < 3 and melhor < 15.0 and fa.acaso() < .42: _laje_cheia(k, fr, y + H + .30, fa, d)
## Gente vendo a corrida de cima da laje, encostada no parapeito da frente.
func _laje_cheia(k: Obra.Casa, fr: Array, y: float, fa: Fachadas, d: Dictionary) -> void:
	for f: Array in fr:
		if f[3] < .6 or f[2] < 3.0: continue
		var e: Vector2 = (f[1] - f[0]) / f[2]; var nn := Vector2(-e.y, e.x)
		for j in clampi(int(f[2] / 1.6), 1, 5):
			if fa.acaso() < .3: continue
			var p: Vector2 = f[0] + e * (1.0 + j * 1.5 + fa.rg.randf_range(-.3, .3)) - nn * .75
			if Geometry2D.is_point_in_polygon(p, k.p) and Geometry2D.is_point_in_polygon(p - nn * .3, k.p): d.publico.append([p.x, y, p.y, atan2(nn.x, nn.y)])
## Posto, quiosque ou garagem: só a laje e os pilares.
func _coberta(p: PackedVector2Array, y: float, h: float, m: Molde, k: Obra.Casa) -> void:
	h = maxf(h, 3.4); m.paredes("concreto", p, y + h, y + h + .7, k.cp); m.tampa("laje", p, y + h + .7, Color("#e2ded4")); m.tampa("concreto", p, y + h, Color("#efece4"), true); var i := Geometry2D.offset_polygon(p, -.5)
	if i.size(): for v in Obra.alisa(i[0], 2.5): m.caixa("parede_nova", Vector3(v.x, y + h * .5 - .2, v.y), Vector3(.35, h + .4, .35), Color("#e9e5da"), "xXzZ")
func _longe(k: Vector2i, l: Array) -> void:
	var m := Molde.new(); m.no("longe_%d_%d" % [k.x, k.y])
	for q: Obra.Casa in l:
		var p := Obra.alisa(q.p, 1.2); var y := INF; var ys := 0.0
		for v in p: var h := o.alt(v.x, v.y); y = minf(y, h); ys += h / p.size()
		var topo := ys + (q.nf * 2.95 + 5.0 if q.est == "torre" else q.h); m.paredes("fachada", p, y - .8, topo, Color(q.cp, Fachadas.ALFA[q.est])); m.tampa("telha_longe" if q.telha else "laje_longe", p, topo, q.ct if q.telha else Color("#d5cfc2"))
	o.guarda(m)
func _chao_longe() -> Array:
	var t := []; var v := {}; var r := o.longe_r; var b := Obra.caixa(o.C).grow(r); const T := 64.0; const G := 8
	for x in range(floori(b.position.x / T), ceili(b.end.x / T)): for z in range(floori(b.position.y / T), ceili(b.end.y / T)): if o.perto(Vector2(x + .5, z + .5) * T).x < r: v.get_or_add(Vector2i(floori(float(x) / G), floori(float(z) / G)), []).append(Vector2i(x, z))
	for k in v: t.append(_bloco_longe.bind(k, v[k]))
	return t
## Entre verde e cimento, num canto de 64 m: conta quanto de casa há nas quatro células em volta.
func _verde_longe(k: Vector2i) -> float:
	var a := 0.0; for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]: a += o.cobre.get(k + d, 0.0) / 16384.0
	return ((.30 if o.velho else .15) - a) / .08 + float(absi(hash(k)) % 1000) / 1400.0 - .35
func _bloco_longe(k: Vector2i, l: Array) -> void:
	var m := Molde.new(); m.no("chaolonge_%d_%d" % [k.x, k.y]); const T := 64.0; var ag := []; var R := Rect2(Vector2(k) * T * 8.0, Vector2.ONE * T * 8.0); var quadro := Obra.ret(R.grow(1.0)); var faz := []      # [contorno, caixa, material]: ruas e areia, que de longe também aparecem
	for p: PackedVector2Array in o.aguas: if Obra.caixa(p).intersects(R): for q in Geometry2D.intersect_polygons(p, quadro): ag.append([q, Obra.caixa(q)])
	for e: Array in o.areias: if e[1].intersects(R): for q in Geometry2D.intersect_polygons(e[0], quadro): faz.append([q, Obra.caixa(q), "areia"])
	for t in o.c.trechos_em(Rect2(R.position + o.O, R.size).grow(8.0)):
		var alto: bool = o.elev and o.c.sobe(t) and not o.c.tocos.has(t) and o.elev.rua(t).sobe
		if o.c.classe[t] > 8 or o.c.marca[t] & Cidade.PONTE and not alto: continue
		var q := o.c.linha(t); for i in q.size(): q[i] -= o.O
		for l2: PackedVector2Array in ([q] if not alto else o._no_solo(o.elev.rua(t))):
			for g in Geometry2D.offset_polyline(l2, Obra.LR[o.c.classe[t]] * .5 + .6, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT): if not Geometry2D.is_polygon_clockwise(g): faz.append([g, Obra.caixa(g), "asfalto_rua"])
	for q: Vector2i in l:
		var x := q.x * T; var z := q.y * T; var rc := Rect2(x, z, T, T); var livres := []; var tem := 0
		for a in 4: for b in 4: if o._cel.has(Vector2i(q.x * 4 + a, q.y * 4 + b)): tem += 1
		if tem == 16: continue
		if tem == 0: livres = [Obra.ret(rc)]
		else: for a in 4: for b in 4: if not o._cel.has(Vector2i(q.x * 4 + a, q.y * 4 + b)): livres.append(Obra.ret(Rect2(x + a * 16.0, z + b * 16.0, 16.0, 16.0)))
		var pl := [x, z, T, o.alt(x, z), o.alt(x + T, z), o.alt(x, z + T), o.alt(x + T, z + T)] + o.cantos_longe(x, z, T)
		for e: Array in ag:
			if not e[1].intersects(rc): continue
			var nv := []
			for p: PackedVector2Array in livres: o._riacho(m, p, e[0], pl); nv.append_array(Obra.tira(p, e[0]))
			livres = nv
		for e: Array in faz:
			if not e[1].intersects(rc): continue
			var nv := []
			for p: PackedVector2Array in livres:
				for g in Geometry2D.intersect_polygons(p, e[0]): o._chapa(m, e[2], g, pl, -.12, Color.WHITE)
				nv.append_array(Obra.tira(p, e[0]))
			livres = nv
		var g := Vector4(_verde_longe(q), _verde_longe(q + Vector2i.RIGHT), _verde_longe(q + Vector2i.DOWN), _verde_longe(q + Vector2i.ONE)); var mi := minf(minf(g.x, g.y), minf(g.z, g.w)); var ma := maxf(maxf(g.x, g.y), maxf(g.z, g.w)); var f := PackedVector2Array() if mi > 0.0 or ma <= 0.0 else Obra._corte(rc, g)
		for p: PackedVector2Array in livres:
			if f.is_empty(): o._chapa(m, "chao_longe" if mi > 0.0 else "cimento", p, pl, -.12, Color.WHITE); continue
			for h in Geometry2D.intersect_polygons(p, f): o._chapa(m, "chao_longe", h, pl, -.12, Color.WHITE)
			for h in Obra.tira(p, f): o._chapa(m, "cimento", h, pl, -.12, Color.WHITE)
	o.guarda(m)

# ---------------------------------------------------------------- muros, portões e barreiras
## Na cidade aberta cada muro também vira parede para o kart: [a, b, altura].
var segs = null; var dobra := true
func _ergue_muro(fa: Fachadas, a: Vector2, b: Vector2, ya: float, yb: float, f: Fachadas.Feitio, portao := 0) -> void:
	if segs != null: segs.append([a, b, f.alto()])
	fa.muro(a, b, ya, yb, f, portao)
func _beira(q: int) -> void:
	var s := -1.0 if q == 0 else 1.0; var m := Molde.new(); var fa := Fachadas.new(m); var d := _sai("beira_%d" % q); var e: PackedByteArray = st[q]; var w: PackedInt32Array = quem[q]; var i0 := 0; var rr := RandomNumberGenerator.new(); rr.seed = 7 + q
	if not o.aberta: for i in n: if e[i] != e[i - 1] or w[i] != w[i - 1]: i0 = i; break
	var i := i0; var ant := -1; var P := func(k: int) -> Vector2: return o.borda(k, s * (o.hw[o.vz(k)] + Obra.CALC + .30))
	while i < i0 + n:
		var t := e[i % n]; var c := w[i % n]; var j := i + 1
		while j < i0 + n and e[j % n] == t and (t == BOCA or t == ABERTO or t == AGUA and o.nap[j % n] == o.nap[i % n] or w[j % n] == c): j += 1
		var k: Obra.Casa = o.casas[c] if c >= 0 else null; fa.rg.seed = (k.id if k else i % n) * 17 + 5; var aberta: bool = k != null and t == RECUO and k.loja and vao[q][((i + j) / 2) % n] < 14.0
		if t == RECUO and not aberta: _muro_casa(k, i, j, s, q, m, fa, P, d)
		elif t == VAZIO: _terreno(i, j, s, q, m, fa, P, d, rr)
		elif t != COLADA and not (t == AGUA and o.nap[i % n]): _barreira(i - 1, j, s, q, m, d, rr, 3 if t == BOCA else 2 if t == ABERTO else 1)
		elif aberta: _barreira(i, j, s, q, m, d, rr, 1)
		if t == BOCA and dobra:      # o muro dobra a esquina
			for x: Array in [[i, ant], [j, e[j % n] if not o.aberta or j < n else -1]]:
				if x[1] != RECUO and x[1] != VAZIO: continue
				var a: Vector2 = P.call(x[0]); var fim := minf(11.0, maxf(3.0, vao[q][o.vz(x[0] + (-1 if x[0] == i else 1))] + 1.0)); var b: Vector2 = a + o.NR[o.vz(x[0])] * s * fim
				m.no("muro_%d_%d" % [o.vz(x[0]) / 48, q]); _ergue_muro(fa, a, b, o.Hp(a), o.Hp(b), fa.feitio([0, 1, 2, 1][int(fa.acaso() * 3.99)], 2.2, fa.cor(Fachadas.MURO)))
		ant = t; i = j
	o.guarda(m)
## Ergue o trecho de i a j em pedaços de até tantos metros; portao: o que abrir no pedaço do meio; porta: a de quem chega a pé, num pedaço ao lado.
func _corre(i: int, j: int, s: float, q: int, m: Molde, fa: Fachadas, P: Callable, f: Fachadas.Feitio, passo: float, portao := 0) -> void:
	var curvo := false; for x in range(i, j): curvo = curvo or o.kk[o.vz(x)] > .02
	var seg := maxi(1, roundi((j - i) * 2.0 / (2.2 if curvo else passo))); var onde := seg / 2; if curvo: portao = 0
	for x in seg:
		var a0 := i + (j - i) * x / seg; var b0 := i + (j - i) * (x + 1) / seg; if b0 <= a0: continue
		var a: Vector2 = P.call(a0); var b: Vector2 = P.call(b0); if s > 0.0: var z := a; a = b; b = z
		var vao_ := 0
		if x == onde: vao_ = portao if seg < 2 else portao & 3
		elif x == onde - 1: vao_ = portao & 4
		m.no("muro_%d_%d" % [o.vz(a0) / 48, q]); _ergue_muro(fa, a, b, o.Hp(a), o.Hp(b), f, vao_)
func _muro_casa(k: Obra.Casa, i: int, j: int, s: float, q: int, m: Molde, fa: Fachadas, P: Callable, d: Dictionary) -> void:
	var r := fa.acaso(); var c := fa.cor(Fachadas.MURO) if fa.acaso() < .45 else Color(k.cp, 1.0); var jeito := 0 if r < .28 else 1 if r < .62 else 2 if r < .80 else 3; var h := fa.rg.randf_range(1.8, 2.4); var torre := k.est == "torre" or k.nf > 3; var verde := .45 if fa.acaso() < .55 else 0.0; var publico_ := k.tipo == 2 or k.tipo == 4
	if torre: jeito = 1 if r < .55 else 3 if r < .80 else 0; h = 2.5; c = Color("#efe9dc") if r < .5 else k.cp; verde = .8
	elif k.tipo == 1: jeito = 3; h = 1.6
	elif publico_: jeito = 0 if r < .35 else 1 if r < .85 else 2; h = 2.3
	elif k.tipo == 3: jeito = 0 if r < .7 else 1; h = 2.8
	elif k.zona == LADEIRA: jeito = [0, 1, 1, 2, 3][int(r * 4.99)]; h = fa.rg.randf_range(1.4, 2.0)
	var f := fa.feitio(jeito, h, c); f.telha = jeito != 1 and not torre and k.tipo != 3 and k.telha and fa.acaso() < .5
	var mid := (i + j) / 2; var curvo := false; for x in range(i, j): curvo = curvo or o.kk[o.vz(x)] > .02
	var mural := publico_ and jeito == 0 and not curvo and j - i > 7; if mural: f.colunas = false; f.rodape.a = 0.0
	_corre(i, j, s, q, m, fa, P, f, 7.5, (1 if fa.acaso() < .55 else 2) + (4 if fa.acaso() < .75 else 0))
	if torre and j - i > 6 and not curvo: var g := i + 2; var v: float = vao[q][o.vz(g)]; if v > 3.6: var p: Vector2 = o.borda(g, s * (o.hw[o.vz(g)] + Obra.CALC + 1.6)); if o.livre(p, 1.2): fa.guarita(p, o.C[o.vz(g)], o.Hp(p), c)
	if mural: _mural(mid, s, h, m, fa)
	if verde > 0.0: _moita(i, j, s, f, verde, d, fa)
	if k.zona == SUBURBIO or k.zona == LADEIRA: _mato(i, j, s, .10 if fa.acaso() < .6 else .35, d, fa)
## Terreno sem casa no mapa. O que há ali o mapa não diz; as fotos de rua mostram o que costuma haver: mureta com grade e planta atrás, muro com pilares e moita por cima, cobogó, painéis pintados um de cada cor, cerca de mourão, terreno aberto com mato, estacionamento. Os pesos são por zona.
enum {T_GRADE, T_MURO, T_COBOGO, T_PAINEIS, T_CERCA, T_MATO, T_CARROS}
const TERRENO := [[22, 18, 10, 10, 12, 20, 8], [26, 38, 20, 0, 0, 12, 4], [30, 16, 12, 6, 0, 12, 24], [34, 14, 14, 2, 0, 18, 18], [36, 20, 14, 2, 0, 14, 14], [14, 18, 12, 12, 16, 26, 2]]      # na ordem de SUBURBIO a LADEIRA
const AVENIDA := [16, 12, 4, 0, 24, 40, 4]      # beira de via expressa
const ALEGRE := ["#e9574a", "#f2b632", "#4f9fc4", "#62ad78", "#ef8f4d", "#d9708f", "#f7f0df", "#f7f0df", "#35a39d", "#8fc46a"]
func _sorteia(l: Array, r: float, fora: int) -> int:
	var tot := 0.0; for i in l.size(): tot += 0.0 if i == fora else float(l[i])
	r *= tot
	for i in l.size():
		if i == fora: continue
		r -= l[i]; if r < 0.0: return i
	return T_GRADE
func _terreno(i: int, j: int, s: float, q: int, m: Molde, fa: Fachadas, P: Callable, d: Dictionary, rr: RandomNumberGenerator) -> void:
	var x := i; var ant := -1; var meio := o.vz((i + j) / 2); var z := _zona(meio); var l: Array = AVENIDA if o.c.classe[o.arco[meio] >> 1] < 2 else TERRENO[z]
	while x < j:
		var y := mini(j, x + fa.rg.randi_range(6, 13)); if j - y < 4: y = j
		var t := _sorteia(l, fa.acaso(), ant); var curto := y - x < 5; if curto and t >= T_CERCA: t = T_GRADE if fa.acaso() < .6 else T_COBOGO
		if t == T_CARROS and not _cabe_carro(x, y, s): t = T_MATO
		ant = t; var c := fa.cor(Fachadas.MURO); var reto := true; for w in range(x, y): reto = reto and o.kk[o.vz(w)] <= .02
		match t:
			T_GRADE: var f := fa.feitio(Fachadas.Feitio.MURETA if fa.acaso() < .72 else Fachadas.Feitio.GRADE, fa.rg.randf_range(1.8, 2.3), c); _corre(x, y, s, q, m, fa, P, f, 6.0, 2 if fa.acaso() < .35 else 0); _moita(x, y, s, f, .85, d, fa)
			T_MURO:
				var f := fa.feitio(Fachadas.Feitio.CHEIO, fa.rg.randf_range(1.8, 2.3), c); f.telha = z != DOWNTOWN and fa.acaso() < .35; var mural := reto and y - x > 6 and fa.acaso() < .5; if mural: f.colunas = false; f.rodape.a = 0.0
				_corre(x, y, s, q, m, fa, P, f, 6.0, 0 if mural else 5 if fa.acaso() < .5 else 0); if mural: _mural((x + y) / 2, s, f.h, m, fa)
				_moita(x, y, s, f, .55, d, fa)
			T_COBOGO: var f := fa.feitio(Fachadas.Feitio.COBOGO, fa.rg.randf_range(2.0, 2.3), c); _corre(x, y, s, q, m, fa, P, f, 6.0, 1 if fa.acaso() < .3 else 0); _moita(x, y, s, f, .35, d, fa)
			T_PAINEIS: var f := fa.feitio(Fachadas.Feitio.CHEIO, fa.rg.randf_range(1.9, 2.2), c); f.paineis = [fa.cor(ALEGRE), fa.cor(ALEGRE), fa.cor(ALEGRE), fa.cor(ALEGRE)]; f.cp = Color("#f3ecdb"); _corre(x, y, s, q, m, fa, P, f, 6.0); _moita(x, y, s, f, .25, d, fa)
			T_CERCA: var f := fa.feitio(Fachadas.Feitio.CERCA, fa.rg.randf_range(1.4, 1.6), c); _corre(x, y, s, q, m, fa, P, f, 6.0); _moita(x, y, s, f, .45, d, fa); _mato(x, y, s, .6, d, fa); _vende(x, y, s, m, fa, reto)
			T_MATO: _barreira(x, y, s, q, m, d, rr, 1); _moita(x, y, s, null, .40, d, fa); _mato(x, y, s, .8, d, fa); _vende(x, y, s, m, fa, reto)
			T_CARROS: var f := fa.feitio(Fachadas.Feitio.PILARETE, .62, Color("#f2efe6")); f.cp = Color("#e8b21f"); _corre(x, y, s, q, m, fa, P, f, 6.0); _barreira(x, y, s, q, m, d, rr, 1); _patio(x, y, s, m, d, fa)
		if t < T_CERCA and (z == SUBURBIO or z == LADEIRA): _mato(x, y, s, .30, d, fa)
		x = y
## Planta do lado de dentro: fecha a grade, ou passa por cima do muro cheio. Sem muro (f nulo), moitas soltas no terreno.
const RAIO := [.76, .86, .95]      # dos três arbustos, no tamanho em que foram feitos: nenhuma folha atravessa o muro
func _moita(i: int, j: int, s: float, f: Fachadas.Feitio, quanto: float, d: Dictionary, fa: Fachadas) -> void:
	var cheio: bool = f != null and not f.vazado() and f.jeito < Fachadas.Feitio.CERCA; var flor := fa.acaso() < .34; var qual := fa.rg.randi_range(0, 2)
	for x in range(i, j):
		if fa.acaso() > quanto: continue
		var qn := 1 if flor and fa.acaso() < .7 else 0 if cheio or qual == 1 else qual; var e := fa.rg.randf_range(1.05, 1.55); var k := o.vz(x)
		var lat: float = o.hw[k] + Obra.CALC + .30 + (RAIO[0 if cheio else qn] * e if f else 1.6 + fa.acaso() * 6.0) + fa.acaso() * .25; var p := o.borda(x, s * lat) + o.D[k] * fa.rg.randf_range(-.8, .8); if not o.livre(p, .75) or o.na_rua(p, 1.1).size() or o.tipo_chao(p) == "agua": continue
		var y := o.Hp(p); d.inst.append(["arbusto_%d" % (0 if cheio else qn), p.x, p.y, y, e, fa.acaso() * TAU])
		if cheio: d.inst.append(["arbusto_%d" % qn, p.x, p.y, y + f.h - .62 + fa.acaso() * .2, fa.rg.randf_range(1.05, 1.4), fa.acaso() * TAU])
## Mato no pé do muro e na beira do terreno: nasce na junta da calçada.
func _mato(i: int, j: int, s: float, quanto: float, d: Dictionary, fa: Fachadas) -> void:
	for x in range(i, j):
		if fa.acaso() > quanto: continue
		for v in 2:
			var k := o.vz(x); var p := o.borda(x, s * (o.hw[k] + Obra.CALC + fa.rg.randf_range(.02, .18) + (fa.acaso() * 3.5 if v and quanto > .5 else 0.0))) + o.D[k] * fa.rg.randf_range(-1.0, 1.0)
			if o.na_rua(p, .9).is_empty() and o.tipo_chao(p) != "agua" and o.livre(p, .2): d.inst.append(["capim_%d" % fa.rg.randi_range(0, 1), p.x, p.y, o.Hp(p), fa.rg.randf_range(.9, 1.9), fa.acaso() * TAU])
## Cabem carros parados de frente para a rua neste terreno?
func _cabe_carro(i: int, j: int, s: float) -> bool:
	if j - i < 6: return false
	for x in range(i, j + 1, 2):
		var k := o.vz(x); var p := o.borda(x, s * (o.hw[k] + Obra.CALC + 4.2)); if not o.livre(p, 3.0) or o.na_rua(p, 3.4).size() or o.tipo_chao(p) == "agua" or absf(o.Hp(p) - o.yt[k]) > .7: return false
	return true
func _patio(i: int, j: int, s: float, m: Molde, d: Dictionary, fa: Fachadas) -> void:
	var l := (j - i) * 2.0; var nc := int((l - 2.0) / 2.8); var vira := 1.0 if fa.acaso() < .5 else -1.0
	for x in nc:
		if fa.acaso() > .74: continue
		var u := i + (1.0 + (x + .5) * 2.8) / 2.0; var k := o.vz(int(u)); var p := o.borda(int(u), s * (o.hw[k] + Obra.CALC + 4.1)) + o.D[k] * (u - int(u)) * 2.0; var v := o.NR[k] * s * vira
		if o.livre(p, 2.3): d.inst.append(["carro_%d" % fa.rg.randi_range(0, 5), p.x, p.y, o.Hp(p) + .03, 1.0, atan2(-v.x, -v.y)])
	_placa(i + 1, s, "ESTACIONAMENTO", Color("#1f5fae"), m)
func _vende(i: int, j: int, s: float, m: Molde, fa: Fachadas, reto: bool) -> void: if reto and j - i > 6 and fa.acaso() < .4: _placa((i + j) / 2, s, "VENDE-SE", Color("#b8322b"), m)
## Placa de madeira em dois pés, dentro do terreno.
func _placa(i: int, s: float, t: String, c: Color, m: Molde) -> void:
	var k := o.vz(i); var p := o.borda(k, s * (o.hw[k] + Obra.CALC + 1.1)); if not Fachadas.letras.has(t) or not o.livre(p, 1.3) or o.na_rua(p, 1.6).size() or o.tipo_chao(p) == "agua": return
	var v := -o.NR[k] * s; m.no("miudo_%d_%d" % [k / 48, 0 if s < 0 else 1]); m.T = Transform3D(Basis(Vector3(v.y, 0, -v.x), Vector3.UP, Vector3(v.x, 0, v.y)), Vector3(p.x, o.Hp(p), p.y)); var l: Array = Fachadas.letras[t]; var e := minf(.34, 2.0 / l[1])
	for x: float in [-.85, .85]: m.caixa("madeira", Vector3(x, 1.1, -.05), Vector3(.09, 2.5, .07), Color("#a98a63"), "xXzZ")
	m.caixa("tinta", Vector3(0, 1.95, 0), Vector3(2.3, .74, .05), Color("#f6f1e4"), "xXYyzZ"); m.copia("tinta", l[0], Transform3D(Basis.from_scale(Vector3(e, e, .10)), Vector3(0, 1.95, .03)), c); m.solta()
func _mural(i: int, s: float, h: float, m: Molde, fa: Fachadas) -> void:
	var j := o.vz(i); var p := o.borda(j, s * (o.hw[j] + Obra.CALC + .30 - .10)); var v := -o.NR[j] * s; var t: String = fa.um(FRASES); if not Fachadas.letras.has(t): return
	m.T = Transform3D(Basis(Vector3(v.y, 0, -v.x), Vector3.UP, Vector3(v.x, 0, v.y)), Vector3(p.x, o.Hp(p), p.y)); var l: Array = Fachadas.letras[t]; var e := minf(1.0, 7.5 / l[1]); var cs := FITAS.duplicate()
	for z in 4: m.caixa("tinta", Vector3(0, .32 + z * .10, .012), Vector3(8.5, .09, .012), Color(cs[z]), "Z")
	m.copia("tinta", l[0], Transform3D(Basis.from_scale(Vector3(e, e, .12)), Vector3(0, minf(h * .5 + .35, 1.45), .0)), fa.cor(FITAS)); m.solta()
## Dois metros de faixa impressa, com o cano de cima e um pé. Aparece dos dois lados.
func _pano(m: Molde, A: Vector2, B: Vector2, y0: float, y1: float, u0: float) -> void:
	var v := (B - A).normalized(); var nn := Vector2(-v.y, v.x) * .05; var u1 := u0 + 2.0 / 12.0; const H := .95
	m.quad_uv("faixa", Vector3(A.x + nn.x, y0 + .12, A.y + nn.y), Vector3(B.x + nn.x, y1 + .12, B.y + nn.y), Vector3(B.x + nn.x, y1 + H, B.y + nn.y), Vector3(A.x + nn.x, y0 + H, A.y + nn.y), Color.WHITE, Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0))
	m.quad_uv("faixa", Vector3(B.x - nn.x, y1 + .12, B.y - nn.y), Vector3(A.x - nn.x, y0 + .12, A.y - nn.y), Vector3(A.x - nn.x, y0 + H, A.y - nn.y), Vector3(B.x - nn.x, y1 + H, B.y - nn.y), Color.WHITE, Vector2(1 - u1, 1), Vector2(1 - u0, 1), Vector2(1 - u0, 0), Vector2(1 - u1, 0))
	m.tubo("ferro", PackedVector3Array([Vector3(A.x, y0 + H, A.y), Vector3(B.x, y1 + H, B.y)]), .045, Color("#d7dbe0"), 6); m.tubo("ferro", PackedVector3Array([Vector3(A.x, y0 - .1, A.y), Vector3(A.x, y0 + H, A.y)]), .04, Color("#d7dbe0"), 6)
## As duas pontas da corrida aberta: a barreira atravessa a rua, com a torcida atrás.
func _pontas() -> void:
	if not o.aberta: return
	var m := Molde.new(); var d := _sai("pontas"); var rr := RandomNumberGenerator.new(); rr.seed = 41
	for e: Array in [[0, -1.0], [n - 1, 1.0]]:
		var i: int = e[0]; var f: Vector2 = o.D[i] * e[1]; var W := o.hw[i] + Obra.CALC - .18; var k := maxi(4, roundi(W)); m.no("barreira_%d_9" % (i / 48)); var y := o.yt[i] + .05
		for x in k: var A := o.C[i] + f * .25 + o.NR[i] * (-W + 2.0 * W * x / k); var B := o.C[i] + f * .25 + o.NR[i] * (-W + 2.0 * W * (x + 1) / k); _pano(m, A, B, y, y, (x % 6) * 2.0 / 12.0)
		for x in int(W * 2.0 / .75):
			var p := o.C[i] + f * rr.randf_range(1.1, 3.6) + o.NR[i] * (-W + .5 + x * .75)
			if rr.randf() < .82 and o.livre(p, .45) and o.tipo_chao(p) != "agua": d.publico.append([p.x, o.Hp(p) + .08, p.y, atan2(-f.x, -f.y)])
	o.guarda(m)
## Barreira de evento na boca das ruas, na beira das praças e da água: faixa, canos e a torcida atrás.
func _barreira(i: int, j: int, s: float, q: int, m: Molde, d: Dictionary, rr: RandomNumberGenerator, gente: int) -> void:
	for x in range(i, j):
		var a := o.vz(x); var b := o.vz(a + 1); if o.nap[a] and o.nap[b] or o.aberta and (x < 0 or b == a): continue
		var A := o.borda(a, s * (o.hw[a] + Obra.CALC - .18)); var B := o.borda(b, s * (o.hw[b] + Obra.CALC - .18)); m.no("barreira_%d_%d" % [a / 48, q]); _pano(m, A, B, o.yt[a] + .17, o.yt[b] + .17, posmod(a * 2, 12) / 12.0)
		for z in gente:
			if rr.randf() < .25: continue
			var p := A.lerp(B, rr.randf()) + o.NR[a] * s * rr.randf_range(.6, 2.8)
			if o.livre(p, .45) and o.tipo_chao(p) != "agua" and o.perto(p).x > o.hw[a] + Obra.CALC + .3: d.publico.append([p.x, o.Hp(p) + .08, p.y, atan2(-o.NR[a].x * s, -o.NR[a].y * s)])

# ---------------------------------------------------------------- postes, fios, festa e placas
func _postes() -> void:
	var bocas := [st[0].count(BOCA), st[1].count(BOCA)]; var sp := 0 if bocas[0] <= bocas[1] else 1; var larga := false; var hm := 0.0; for h in o.hw: hm += h / n
	larga = hm > 5.8; var d := _sai("postes"); var i := 7; var k := 0
	while i < n - 5:
		var q := (sp + k) % 2 if larga or o.velho else sp; var s := -1.0 if q == 0 else 1.0; var j := i
		for v: int in [0, 1, -1, 2, -2, 3, -3]: if not st[q][o.vz(i + v)] in [BOCA, AGUA]: j = o.vz(i + v); break
		var p := o.borda(j, s * (o.hw[j] + Obra.CALC - .45))
		if not o.nap[j] and not o.coberto(p, .5) and (dobra or o.na_rua(p, .4).is_empty()):      # na cidade aberta, nem na boca de outra rua
			d.inst.append(["poste_colonial" if o.velho else "poste", p.x, p.y, o.yt[j] + .16, 1.0, atan2(o.NR[j].y * s, -o.NR[j].x * s)])
			if not o.velho: postes.append([j, q, Vector3(p.x, o.yt[j] + .16, p.y)])
		i += 13 if larga or o.velho else 14; k += 1
func _fios() -> void:
	var m := Molde.new(); var ult := [null, null]; var rg := RandomNumberGenerator.new(); rg.seed = 5; var preto := Color("#1d1f22"); var linha_ := func(a: Vector3, b: Vector3, sg: float, r: float) -> void:
		var p := PackedVector3Array(); for t in 7: var u := t / 6.0; p.append(a.lerp(b, u) - Vector3(0, sg * 4.0 * u * (1.0 - u), 0))
		m.tubo("ferro", p, r, preto, 3)
	var l := postes.duplicate(); if l.size() > 2 and not o.aberta: l.append_array([[l[0][0] + n, l[0][1], l[0][2]], [l[1][0] + n, l[1][1], l[1][2]]])
	for e: Array in l:
		var a = ult[e[1]]; ult[e[1]] = e; m.no("fios_%d" % (int(e[0]) % n / 48)); var p: Vector3 = e[2]
		if a != null and p.distance_to(a[2]) < 64.0 and not [.15, .35, .5, .65, .85].any(func(u: float) -> bool: var w: Vector3 = (a[2] as Vector3).lerp(p, u); return o.coberto(Vector2(w.x, w.z), .6)):      # o fio não atravessa viaduto
			for f: Array in [[7.4, 0.0, .55, .022], [7.05, .10, .7, .022], [6.7, -.06, .85, .022], [5.75, .12, .95, .05], [5.6, .05, 1.15, .035]]: linha_.call(a[2] + Vector3(f[1], f[0], f[1]), p + Vector3(f[1], f[0], f[1]), f[2], f[3])
		if int(e[0]) >= n: continue
		for v in 3:      # ligação para as casas, dos dois lados da rua
			var q: int = e[1] if v else 1 - int(e[1]); var i := o.vz(int(e[0]) + rg.randi_range(-5, 5)); var c: int = quem[q][i]; if c < 0 or not st[q][i] in [COLADA, RECUO] or vao[q][i] > 14.0: continue
			var s := -1.0 if q == 0 else 1.0; var b := o.borda(i, s * (o.hw[i] + Obra.CALC + vao[q][i])); var h := minf(o.casas[c].h - .4, 5.6); if q != e[1]: h = maxf(h, 4.6) if o.casas[c].h > 5.0 else h
			if h < 2.6: continue
			linha_.call(p + Vector3(0, 6.2, 0), Vector3(b.x, o.Hp(b) + h, b.y), .5, .016)
	o.guarda(m)
func _festa() -> void:
	var m := Molde.new(); var meu := int(o.receita.get("nome", -1)); var rg := RandomNumberGenerator.new(); rg.seed = 9; var ult := -99
	for i in range(8, n - 6, 9):      # bandeirinhas de lado a lado na rua escolhida
		if o.nome[i] != meu or o.nap[i] or i - ult < 9 or _tampa(i, o.il) or o.aberta and _tampa(i, o.ic) or o.coberto(o.C[i], 2.0): continue
		ult = i; var W := o.hw[i] + Obra.CALC + .2; var A := o.borda(i, -W); var B := o.borda(i, W); const N := 24; var h := 6.3; var p := PackedVector3Array(); m.no("enfeite_%d" % (i / 48))
		for t in N + 1: var u := float(t) / N; var v := A.lerp(B, u); p.append(Vector3(v.x, o.yt[i] + h - .9 * 4.0 * u * (1.0 - u), v.y))
		m.tubo("ferro", p, .018, Color("#333333"), 3)
		for v: Vector2 in [A, B]: m.tubo("madeira", PackedVector3Array([Vector3(v.x, o.yt[i] - .2, v.y), Vector3(v.x, o.yt[i] + h + .15, v.y)]), .06, Color("#f3ead6"), 6)
		for t in N:
			var a := p[t]; var b := p[t + 1]; var c := (a + b) * .5 - Vector3(0, .58, 0) + Vector3(o.D[i].x, 0, o.D[i].y) * rg.randf_range(-.12, .12); var cor := Color(FITAS[(t + i) % 5]); var nn := (b - a).cross(c - a).normalized()
			m.saco("bandeirinha").tres(a, c, b, -nn, (b - a).normalized(), cor, Vector2.ZERO, Vector2(.5, 1), Vector2(1, 0))
	_portico(m, o.il, String(o.receita.get("titulo", "")).to_upper()); if o.aberta: _portico(m, o.ic, "CHEGADA")
	o.guarda(m)
## Bandeirinha logo antes do pórtico esconderia o nome da rua.
func _tampa(j: int, i: int) -> bool: var d := j - i if o.aberta else posmod(j - i + n / 2, n) - n / 2; return d > -11 and d < 3
func _portico(m: Molde, i: int, t: String) -> void:
	var w := o.hw[i] + Obra.CALC - .35; var f := Vector3(-o.D[i].x, 0, -o.D[i].y); var x := Vector3(o.NR[i].x, 0, o.NR[i].y); m.no("portico_%d" % i); m.T = Transform3D(Basis(x, Vector3.UP, f), Vector3(o.C[i].x, o.yt[i], o.C[i].y)); var az := Color("#1d4fb8"); var am := Color("#ffd21a")
	var cabe := o.nap[i] or not [-1.0, 0.0, 1.0].any(func(s: float) -> bool: return o.coberto(o.C[i] + o.NR[i] * s * w, 1.5))      # embaixo de um viaduto fica só a faixa no chão
	if cabe:
		for s: float in [-1.0, 1.0]: for q in 6: m.torno("tecido_pop", PackedVector2Array([Vector2(.42, 0), Vector2(.5, .1), Vector2(.5, 1.05), Vector2(.42, 1.15)]), Vector3(s * w, q * 1.15, 0), Color(FITAS[q % 5]), 16)
		m.caixa("plastico", Vector3(0, 7.5, 0), Vector3(2.0 * w + 1.6, 1.7, .9), az); m.caixa("plastico", Vector3(0, 6.6, 0), Vector3(2.0 * w + 1.8, .18, 1.1), am); m.caixa("plastico", Vector3(0, 8.4, 0), Vector3(2.0 * w + 1.8, .18, 1.1), am)
	if not Fachadas.letras.has(t): t = "LARGADA"
	if cabe and Fachadas.letras.has(t):
		var l: Array = Fachadas.letras[t]; var e := minf(1.15, (2.0 * w + .6) / l[1])
		for g: float in [0.0, PI]: m.copia("emissivo_letra", l[0], Transform3D(Basis(Vector3.UP, g) * Basis.from_scale(Vector3(e, e, .8)), Basis(Vector3.UP, g) * Vector3(0, 7.5, .5)), Color.WHITE)
	var N := int(2.0 * o.hw[i] / .55)
	for a in N: for b in 3: var u := -o.hw[i] + (a + .5) * 2.0 * o.hw[i] / N; var d := o.hw[i] / N; m.quad("tinta", Vector3(u - d, .062, b * .55 - .53), Vector3(u + d, .062, b * .55 - .53), Vector3(u + d, .062, b * .55 - 1.08), Vector3(u - d, .062, b * .55 - 1.08), Color("#f4f4f4") if (a + b) % 2 else Color("#141414"))
	m.solta()
func _placas() -> void:
	var d := _sai("placas"); var visto := []
	for q in 2:
		var s := -1.0 if q == 0 else 1.0; var i := 0
		while i < n:
			if st[q][i] != BOCA: i += 1; continue
			var j := i
			while j < n and st[q][j] == BOCA: j += 1
			var r := o.na_rua(o.borda((i + j) / 2, s * (o.hw[(i + j) / 2 % n] + Obra.CALC + 2.5)), 1.0); var k := o.vz(i - 2)
			if r.size():
				var nm := o.c.rua(r[0])
				if nm != "" and nm != o.c.nomes[o.nome[k]] and not visto.any(func(v): return absi(v[1] - i) < 6 or v[0] == nm and absi(v[1] - i) < 25): visto.append([nm, i]); var p := o.borda(k, s * (o.hw[k] + Obra.CALC - .4)); d.placas.append([nm, p.x, o.yt[k] + .16, p.y, atan2(-o.D[k].x, -o.D[k].y)])
			i = j

## Sinais de aclive e declive acentuado com a inclinação da rua, um de cada lado, uns 30 m antes da ladeira; nas longas, mais um no meio.
const INCLINA := .06
func _ladeiras() -> void:
	var g := PackedFloat32Array(); g.resize(n); var m := Molde.new(); var i0 := 0
	for k in n: g[k] = (o.yt[o.vz(k + 3)] - o.yt[o.vz(k - 3)]) / 12.0
	g = Tracado.borra(g, 4.0, o.aberta)
	while not o.aberta and i0 < n - 1 and absf(g[i0]) >= INCLINA: i0 += 1      # começa num trecho plano: a ladeira que passa pela largada não se parte em duas
	var i := i0
	while i < i0 + n:
		var ga := g[o.vz(i)]; if absf(ga) < INCLINA: i += 1; continue
		var a := i; var f := i; var pior := 0.0
		while i < i0 + n and (g[o.vz(i)] * ga > 0.0 or absf(g[o.vz(i)]) < INCLINA) and i - f < 13:      # um respiro curto no meio não parte a ladeira em duas
			var gi := g[o.vz(i)]; if absf(gi) >= INCLINA and gi * ga > 0.0: f = i; pior = maxf(pior, absf(gi))
			i += 1
		i = f + 1; if f - a < 23: continue
		o.rampas.append([a, f, roundi(pior * 100.0) * (-1 if ga < 0.0 else 1)])
		for onde: int in [a - 15] + ([(a + f) / 2] if f - a > 130 else []):
			for q in 2:
				for v: int in [0, -1, -2, -3, -4, 1, 2, -5, -6]:
					var k := o.vz(onde + v); if st[q][k] in [BOCA, AGUA] or o.nap[k] or postes.any(func(e): return e[1] == q and absi(e[0] - k) < 2): continue
					_placa_ladeira(m, k, -1.0 if q == 0 else 1.0, ga < 0.0, roundi(pior * 100.0)); break
	o.guarda(m)
## O losango amarelo de 75 cm com o carro na rampa, e a plaquinha com a inclinação embaixo. O desenho exagera a rampa, como na placa de verdade.
func _placa_ladeira(m: Molde, k: int, s: float, desce: bool, pct: int) -> void:
	var p := o.borda(k, s * (o.hw[k] + Obra.CALC - .42)); var am := Color("#f6b81c"); var pt := Color("#16130f"); var cz := Color("#8d9294"); var c := Vector3(0, 2.72, 0); var los := func(r: float) -> PackedVector2Array: return PackedVector2Array([Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0)])
	m.predio(p.x, p.y); m.T = Transform3D(Basis(Vector3.UP, atan2(-o.D[k].x, -o.D[k].y) - s * .10), Vector3(p.x, o.yt[k] + .17, p.y)); m.tubo("metal", PackedVector3Array([Vector3(0, -.4, -.05), Vector3(0, 3.0, -.05)]), .036, Color("#b9bfc2"), 6)
	m.perfil("metal", los.call(.53), c - Vector3(0, 0, .02), .02, cz); m.perfil("plastico", los.call(.526), c, .006, am, false)
	for b in 4: var u: Vector2 = los.call(.50)[b]; var v: Vector2 = los.call(.50)[(b + 1) % 4]; var x := u * .94; var y := v * .94; m.perfil("plastico", PackedVector2Array([u, v, y, x]), c + Vector3(0, 0, .007), .002, pt, false)
	var w := .29; var sb := -1.0 if desce else 1.0; var alto := .05 + w * .84; var y0 := -.16 + w * .42; var inc := atan(.42) * sb
	m.perfil("plastico", PackedVector2Array([Vector2(-w, -.21), Vector2(w, -.21), Vector2(w, -.21 + (.05 if desce else alto)), Vector2(-w, -.21 + (alto if desce else .05))]), c + Vector3(0, 0, .007), .002, pt, false)
	var carro := [[Vector2(-.155, .05), Vector2(.155, .05), Vector2(.155, .105), Vector2(.095, .115), Vector2(.05, .172), Vector2(-.075, .172), Vector2(-.12, .115), Vector2(-.155, .108)]]
	for r: float in [-.088, .088]: carro.append(range(8).map(func(j): return Vector2(r, .05) + Vector2.from_angle(j * TAU / 8.0) * .04))
	for q: Array in carro: m.perfil("plastico", PackedVector2Array(q.map(func(v): return v.rotated(inc) + Vector2(0, y0))), c + Vector3(0, 0, .007), .002, pt, false)
	m.perfil("plastico", PackedVector2Array([Vector2(-.055, .124), Vector2(.064, .124), Vector2(.036, .158), Vector2(-.055, .158)].map(func(v): return v.rotated(inc) + Vector2(0, y0))), c + Vector3(0, 0, .010), .002, am, false)
	m.caixa("plastico", Vector3(0, 1.99, -.004), Vector3(.56, .30, .02), am); for q: Array in [[-.265, 1.855, .265, 1.87], [-.265, 2.11, .265, 2.125], [-.265, 1.87, -.25, 2.11], [.25, 1.87, .265, 2.11]]: m.perfil("plastico", PackedVector2Array([Vector2(q[0], q[1]), Vector2(q[2], q[1]), Vector2(q[2], q[3]), Vector2(q[0], q[3])]), Vector3(0, 0, .007), .002, pt, false)
	var tx := "%d%%" % pct; var larg := 0.0; var e: float = .17 / Fachadas.letras["0"][2]
	for h in tx: larg += Fachadas.letras[h][1] * e + .012
	var x0 := -larg * .5
	for h in tx: var l: Array = Fachadas.letras[h]; x0 += l[1] * e * .5; m.copia("plastico", l[0], Transform3D(Basis.from_scale(Vector3(e, e, e * .12)), Vector3(x0, 1.99, .010)), pt); x0 += l[1] * e * .5 + .012
	m.T.basis = m.T.basis * Basis(Vector3.UP, PI); m.perfil("metal", los.call(.53), c + Vector3(0, 0, .02), .001, cz, false); m.solta()

# ---------------------------------------------------------------- árvores, carros e trânsito
func _arvores() -> void:
	var d := _sai("arvores"); var ja := {}; var rg := RandomNumberGenerator.new(); rg.seed = 12; var b := Obra.caixa(o.C).grow(Obra.R1 + 40.0); b.position += o.O; var l := []
	for x in range(floori(b.position.x / o.c.tam), floori(b.end.x / o.c.tam) + 1): for z in range(floori(b.position.y / o.c.tam), floori(b.end.y / o.c.tam) + 1):
		var v := o.c.arvores(Vector2i(x, z))
		for i in range(0, v.size(), 4):
			var p := Vector2(v[i], v[i + 1]) - o.O; var q := o.perto(p); var j := int(q.y); var W := o.hw[j] + Obra.CALC; if q.x > Obra.R1 + 30.0 or q.x < W + 7.5 and (_boca(j, o.il) or o.aberta and _boca(j, o.ic)): continue      # nada na frente do pórtico e da largada
			if q.x < W + 1.1:      # copa por cima da rua: o tronco vai para trás da calçada
				if q.x < o.hw[j] * .5 or o.nap[j]: continue
				var la := o.lado(p, j); p = o.borda(j, signf(la) * (W + 1.15))
			var g := Vector2i((p / 2.4).floor()); if ja.has(g): continue
			if not o.livre(p, .75) or o.na_rua(p, .5).size() or o.tipo_chao(p) == "agua" or o.perto(p).x < o.hw[j] + Obra.CALC + .9 or o.coberto(p, 1.2): continue
			ja[g] = true; l.append([q.x, p, v[i + 2], v[i + 3], j])
	l.sort_custom(func(x, y): return x[0] < y[0])
	for v: Dictionary in o.vias:
		if not orla(o.c, v.t): continue
		for e: Array in coqueiros(v.p, v.w * .5, v.t):
			var p: Vector2 = e[0]; var q := o.perto(p); var g := Vector2i((p / 2.4).floor()); if ja.has(g) or q.x > Obra.R1 + 30.0 or q.x < o.hw[int(q.y)] + Obra.CALC + 1.4 or o.na_rua(e[1], 1.0).size() or o.na_rua(p, 1.0).size() or not o.livre(p, .75) or o.tipo_chao(p) == "agua": continue
			ja[g] = true; d.inst.append(["coqueiro", p.x, p.y, o.Hp(p), e[2], e[3]])
	for e: Array in l.slice(0, 1500):
		var p: Vector2 = e[1]; var alt: float = e[2]; var fina: bool = e[3] < .17 * alt + .9; var z := _zona(e[4]); var k := "arvore"; var base := 6.9; var r := rg.randf()
		if alt > 6.0 and r < (.60 if z == ORLA else .30 if fina else .10): k = "coqueiro"; base = 10.25
		elif alt > 13.0 and z == CHIQUE and r > .93: k = "imperial"; base = 18.7
		elif alt > 9.5: k = "mangueira"; base = 9.6
		d.inst.append([k, p.x, p.y, o.Hp(p), clampf(alt / base, .5, 1.75), rg.randf() * TAU])
## O calçadão da praia tem coqueiro do lado do mar, mas o mapa das copas quase não os pega. A fileira é de verdade; o lugar de cada um é estimado, e sempre o mesmo.
static func orla(c: Cidade, t: int) -> bool: return c.classe[t] == 15 and c.rua(t).begins_with("Calçadão")
## Dos dois lados do passeio: [lugar, ponto que não pode cair em rua, tamanho, giro]. Quem chama fica só com o lado do mar.
static func coqueiros(l: PackedVector2Array, meia: float, t: int) -> Array:
	var rg := RandomNumberGenerator.new(); rg.seed = t * 31 + 11; var r := []; var s := 4.0
	for i in l.size() - 1:
		var d := l[i].distance_to(l[i + 1]); if d < .01: continue
		var u := (l[i + 1] - l[i]) / d; var nr := Vector2(-u.y, u.x)
		while s < d:
			var p := l[i] + u * s; var a := meia + rg.randf_range(1.8, 7.0); var tm := rg.randf_range(.74, 1.14); var gi := rg.randf() * TAU; s += rg.randf_range(5.0, 12.0)
			for q: float in [-1.0, 1.0]: r.append([p + nr * q * a, p + nr * q * (meia + 6.0), tm, gi])
		s -= d
	return r
func _boca(j: int, i: int) -> bool: var d := j - i if o.aberta else posmod(j - i + n / 2, n) - n / 2; return d > -22 and d < 9
func _carros() -> void:
	var d := _sai("carros"); var rg := RandomNumberGenerator.new(); rg.seed = 31; var ja := []; var tr := []
	for r in o.altas:      # o trânsito que sobe pelos viadutos vizinhos, e segue no chão depois deles
		if r.cl > 5 or r.L < 70.0 or o.arco.has(r.t * 2) or o.arco.has(r.t * 2 + 1): continue
		var g := []; var w := INF
		for i in range(1, r.n + 4, 4):
			var ok := i < r.n
			if ok: var q := o.perto(r.C[i]); var j := int(q.y); ok = q.x > o.hw[j] + Obra.LAT + r.hw[i] + .6 or absf(r.y[i] - o.yt[j]) > Obra.PASSA      # onde ele se junta com a pista, o trânsito para
			if ok: g.append([snappedf(r.C[i].x, .1), snappedf(r.y[i] + .03, .01), snappedf(r.C[i].y, .1)]); w = minf(w, r.hw[i] * 2.0); continue
			if g.size() > 7: tr.append({"w": w, "lat": snappedf(w * .25, .01), "p": g})
			g = []; w = INF
	for v: Dictionary in o.vias:
		if v.nosso or v.cl > 7 or v.w < 6.0: continue
		var p: PackedVector2Array = v.p; var w: float = v.w; var ac := PackedFloat32Array([0.0]); for i in range(1, p.size()): ac.append(ac[i - 1] + p[i].distance_to(p[i - 1]))
		var em := func(s: float) -> Array: var i := clampi(ac.bsearch(s) - 1, 0, p.size() - 2); return [p[i].lerp(p[i + 1], clampf((s - ac[i]) / maxf(ac[i + 1] - ac[i], .01), 0, 1)), (p[i + 1] - p[i]).normalized()]
		var s := 9.0
		while s < ac[-1] - 8.0:      # carros parados no meio-fio das ruas vizinhas
			if rg.randf() < .40:
				var a: Array = em.call(s); var t: Vector2 = a[1]; var c: Vector2 = a[0] + Vector2(-t.y, t.x) * (w * .5 - 1.05) * (1.0 if rg.randf() < .5 else -1.0); var q := o.perto(c)
				if q.x < 75.0 and q.x > o.hw[int(q.y)] + Obra.CALC + 4.0 and o.livre(c, 1.15) and not v.sobe and not o.coberto(c, 1.4) and not ja.any(func(x): return x.distance_to(c) < 4.9): ja.append(c); d.inst.append(["carro_%d" % rg.randi_range(0, 5), c.x, c.y, o.Hp(c) + .02, 1.0, atan2(-t.x, -t.y)])
			s += 6.2
		if v.cl < 6 and ac[-1] > 70.0 and not v.sobe:
			var g := []; s = 0.0
			while s < ac[-1]:
				var a: Vector2 = em.call(s)[0]; var q := o.perto(a)
				if q.x > o.hw[int(q.y)] + Obra.CALC + 3.5: g.append([snappedf(a.x, .1), snappedf(o.Hp(a) + .03, .01), snappedf(a.y, .1)])
				else:
					if g.size() > 7: tr.append({"w": w, "lat": snappedf(w * .25, .01), "p": g})
					g = []
				s += 9.0
			if g.size() > 7: tr.append({"w": w, "lat": snappedf(w * .25, .01), "p": g})
	tr.sort_custom(func(x, y): return x.p.size() > y.p.size()); var pas := []
	for q in 2:
		var s := -1.0 if q == 0 else 1.0; var i := 0
		while i < n:
			var j := i
			while j < n and st[q][j] == ABERTO: j += 1
			if j - i > 7: pas.append([i + 1, j - 2, s * (Obra.CALC + 3.0)])
			i = j + 1
	o.vida = {"passeio": pas, "transito": tr.slice(0, 26)}
