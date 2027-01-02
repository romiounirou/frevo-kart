class_name Acervo extends RefCounted
## O que a cidade aberta já leu do mapa, dividido entre as quadras que se erguem ao mesmo tempo: casas, chão e árvores em gavetas de 64 m, os monumentos,
## e cada trecho de rua como uma fita de pontos, no meio do vão que há entre as casas e com a largura que cabe. Tudo sai igual em qualquer ordem de pedido.
const GV := 64.0
const PASSO := 2.0
## Uma rua, de esquina a esquina.
class Rua:
	var t := 0; var n := 0; var cl := 0; var ca := 1.9; var L := 0.0; var cx := Rect2()
	var C := PackedVector2Array(); var D := PackedVector2Array(); var NR := PackedVector2Array(); var hw := PackedFloat32Array(); var y := PackedFloat32Array(); var ponte := PackedByteArray()
	## A que distância do meio vai quem dirige pela direita: longe dos carros parados na beira.
	func faixa(i: int) -> float: return clampf(hw[i] - 3.1, 0.0, 1.9)
	## Como vai o pedaço entre um ponto e o seguinte: 0 no chão, 1 ponte rente à água, 2 tabuleiro de viaduto em cima de pilares, 3 rampa com parede dos dois lados.
	func modo(i: int) -> int: return 0 if ponte[i] == 0 or ponte[i + 1] == 0 else maxi(ponte[i], ponte[i + 1])
	var sobe := false      # tem algum pedaço de viaduto ou de rampa
	var pista := false      # é a pista da corrida em cima do viaduto (Obra): quem desenha o asfalto é ela
	func copia() -> Rua:
		var r := Rua.new(); r.t = t; r.n = n; r.cl = cl; r.ca = ca; r.L = L; r.cx = cx; r.C = C.duplicate(); r.D = D.duplicate(); r.NR = NR.duplicate(); r.hw = hw.duplicate(); r.y = y.duplicate(); r.ponte = ponte.duplicate(); r.sobe = sobe; r.pista = pista; return r
	var presa := false      # passa por um bairro feito à mão em que alguma peça está na faixa de quem dirige: o trânsito não a usa
var c: Cidade; var O := Vector2.ZERO; var base := -.9
var areas: Array[Enxerto.Area] = []; var de_area := {}      # os bairros feitos à mão, e os monumentos que eles já trazem
var marcos: Array[Obra.Marco] = []; var pm := {}; var tapadas := {}      # pistas de serviço que ficam dentro de um monumento: não existem aqui
## Dois monumentos saem um pouco do lugar medido, para a rua ao lado caber inteira.
const DESVIO := {"cinema": Vector2(2.0, 3.5), "misericordia": Vector2(-1.0, -4.5)}
var presas := {}      # ruas com peça de um bairro feito à mão na faixa de quem dirige: os caminhos passam por outra (dados/presas.json, de testes/presas.gd)
var so_mapa := false      # a rua com a linha e a largura do mapa, sem medir o vão entre as casas: é o que pede o Corra na sua rua, que já mediu as dele
var _t := {}; var _r := {}; var _tr := Mutex.new(); var _uso := 0
func _init(cidade: Cidade, o: Vector2, piso := -.9, com_bairros := true) -> void:
	c = cidade; O = o; base = piso
	if com_bairros: for id: String in Enxerto.TODOS: if Enxerto.existe(id): var a := Enxerto.le(id, o); if a: areas.append(a)
	if areas.size(): var l = Enxerto._le("res://dados/presas.json"); for a in areas: for t in l.get(a.id, []): presas[int(t)] = true
	for t: int in c.tocos: tapadas[t] = 1; presas[t] = true
	_marcos()
## O bairro feito à mão em que o ponto cai, ou nada.
func area_em(p: Vector2) -> Enxerto.Area:
	for a in areas: if a.dentro(p): return a
	return null

# ---------------------------------------------------------------- monumentos
func _marcos() -> void:
	for id: String in c.marcos:
		var e: Dictionary = c.marcos[id]; var m := Obra.Marco.new(); m.c = Vector2(e.x, e.z) - O + DESVIO.get(id, Vector2.ZERO); m.raio = e.raio; m.id = id; m.nome = e.nome if e.nome else ""; m.texto = e.texto if e.texto else ""; m.alto = e.alto; m.cx = Rect2(m.c, Vector2.ZERO)
		for q: Array in e.get("p", []):
			var p := PackedVector2Array(); for i in range(0, q.size(), 2): p.append(m.c + Vector2(q[i], q[i + 1]))
			if not Geometry2D.is_polygon_clockwise(p): p.reverse()
			m.ps.append(p); m.cx = m.cx.merge(Obra.caixa(p))
		if area_em(m.c): de_area[id] = true; m.ps.clear(); m.y = c.altura(e.x, e.z) - base; marcos.append(m); continue      # o bairro já traz este: fica só o nome, para quem o visita
		if e.has("grade"):
			m.g = Rect2(e.grade[0], e.grade[1], 0, 0); m.gw = int(e.grade[2]); m.gh = int(e.grade[3]); m.v = e.chao; var l := []
			for j in m.gh: for i in m.gw: l.append(c.altura(e.x + m.g.position.x + i * 4.0, e.z + m.g.position.y + j * 4.0) - base - float(m.v[j * m.gw + i]))
			l.sort(); m.y = l[l.size() / 2]; var a := ((m.c + m.g.position) / GV).floor(); var b := ((m.c + m.g.position + Vector2(m.gw, m.gh) * 4.0) / GV).floor()
			for x in range(int(a.x), int(b.x) + 1): for z in range(int(a.y), int(b.y) + 1): pm.get_or_add(Vector2i(x, z), []).append(m)
		else: m.y = c.altura(e.x, e.z) - base
		marcos.append(m)
		for t in c.trechos_em(Rect2(m.cx.position + O, m.cx.size)) if m.ps.size() else []:
			if c.classe[t] < 7: continue
			var me := c.meio(t) - O; if m.ps.any(func(p): return Geometry2D.is_point_in_polygon(me, p)): tapadas[t] = 1
## Altura do terreno: o relevo do mapa e, em volta dos monumentos, o chão com que eles foram feitos.
func alt(x: float, z: float) -> float:
	var h := c.altura(x + O.x, z + O.y) - base
	for m: Obra.Marco in pm.get(Vector2i(floori(x / GV), floori(z / GV)), []): h = m.chao(x, z, h)
	for a in areas: if a.cx.grow(Enxerto.EMENDA).has_point(Vector2(x, z)): h = a.alt(Vector2(x, z), h)
	return h

# ---------------------------------------------------------------- quadras do mapa, de 512 m
func _quadra(q: Vector2i) -> Dictionary:
	_tr.lock(); var e = _t.get(q); _uso += 1
	if e != null: e.uso = _uso
	_tr.unlock(); if e != null: return e
	var d := {"g": {}, "grandes": [], "chao": [], "arv": {}, "uso": _uso}
	for b: Array in c.predios(q):
		var p: PackedVector2Array = b[0]; for i in p.size(): p[i] -= O
		var ce := Obra.meio(p); if marcos.size():
			p = _sem_marco(p, ce); if p.is_empty(): continue
			ce = Obra.meio(p)
		var r := 0.0; for v in p: r = maxf(r, v.distance_to(ce))
		var w := [p, b[1], b[2], absi(hash([q.x, q.y, b[3]])) % 1000003, ce, Obra.area(p), r, areas.any(func(a): return a.feita(p))]      # o último: o bairro feito à mão já traz esta casa
		if r > GV * .5: d.grandes.append(w)
		else: d.g.get_or_add(Vector2i((ce / GV).floor()), []).append(w)
	for e2: Array in c.chao(q):
		var p: PackedVector2Array = e2[1]; for i in p.size(): p[i] -= O
		d.chao.append([e2[0], p, Obra.caixa(p)])
	if not c.tem_quadra(q) and q.x > _costa(q.y): var r := Rect2(Vector2(q) * c.tam - O, Vector2.ONE * c.tam); d.chao.append(["agua", Obra.ret(r), r])      # os dados acabaram, o mar não
	var v := c.arvores(q)
	for i in range(0, v.size(), 4): var u := Vector2(v[i], v[i + 1]) - O; d.arv.get_or_add(Vector2i((u / GV).floor()), []).append([u, v[i + 2], v[i + 3]])
	_tr.lock(); _t[q] = d; _tr.unlock(); return d
## Os prédios grandes já aparados pela rua, pelo meio deles: o contorno, ou vazio se não sobrou nada.
var _ap := {}
func aparado(m: Vector2) -> Variant: _tr.lock(); var v = _ap.get(m); _tr.unlock(); return v
func guarda_aparado(m: Vector2, p: PackedVector2Array) -> void: _tr.lock(); _ap[m] = p; _tr.unlock()
var _co := {}
func _costa(z: int) -> int:
	_tr.lock(); var v = _co.get(z); _tr.unlock(); if v != null: return v
	var x := c.costa(z); _tr.lock(); _co[z] = x; _tr.unlock(); return x
## Onde se para para ver um monumento: o ponto de rua mais perto dele. [trecho, distância, ponto, em metros do mapa]
func porta(m: Obra.Marco) -> Array: return c.de_kart(m.c + O, 420.0, tapadas)
## A casa do mapa que está no lugar de um monumento sai; a que só encosta nele é aparada.
func _sem_marco(p: PackedVector2Array, ce: Vector2) -> PackedVector2Array:
	var cx := Obra.caixa(p)
	for m in marcos:
		if not m.cx.grow(1.0).intersects(cx): continue
		for w: PackedVector2Array in m.ps:
			var a := 0.0; for q in Geometry2D.intersect_polygons(p, w): a += Obra.area(q)
			if a < .5: continue
			if a > .22 * Obra.area(p) or Geometry2D.is_point_in_polygon(ce, w): return PackedVector2Array()
			var melhor := PackedVector2Array(); for q: PackedVector2Array in Obra.tira(p, w): if Obra.area(q) > Obra.area(melhor): melhor = q
			if Obra.area(melhor) < 15.0: return PackedVector2Array()
			p = melhor
	return p
func _quadras_em(r: Rect2) -> Array:
	var s := []; var a := ((r.position + O) / c.tam).floor(); var b := ((r.end + O) / c.tam).floor()
	for x in range(int(a.x), int(b.x) + 1): for z in range(int(a.y), int(b.y) + 1): s.append(_quadra(Vector2i(x, z)))
	return s
## Casas que encostam num retângulo: [contorno, altura, tipo, número, meio, área, raio]. Só leitura.
func casas_em(r: Rect2) -> Array:
	var s := []; var g := r.grow(GV * .5); var a := Vector2i((g.position / GV).floor()); var b := Vector2i((g.end / GV).floor())
	for d: Dictionary in _quadras_em(r.grow(GV * .5)):
		for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1): for w: Array in d.g.get(Vector2i(x, z), []): if r.grow(w[6]).has_point(w[4]): s.append(w)
	for d: Dictionary in _quadras_em(r.grow(260.0)): for w: Array in d.grandes: if r.grow(w[6]).has_point(w[4]): s.append(w)
	return s
func chao_em(r: Rect2) -> Array:
	var s := []; for d: Dictionary in _quadras_em(r): for e: Array in d.chao: if e[2].intersects(r): s.append(e)
	return s
func arvores_em(r: Rect2) -> Array:
	var s := []; var a := Vector2i((r.position / GV).floor()); var b := Vector2i((r.end / GV).floor())
	for d: Dictionary in _quadras_em(r): for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1): for w: Array in d.arv.get(Vector2i(x, z), []): if r.has_point(w[0]): s.append(w)
	return s
## Larga o que ficou para trás: as quadras do mapa usadas há mais tempo e as ruas longe dali.
func poda(eu: Vector2, longe: float) -> void:
	_tr.lock(); if _preso > 0: _tr.unlock(); return
	for q: Vector2i in _t.keys(): if Rect2(Vector2(q) * c.tam - O, Vector2.ONE * c.tam).grow(longe).has_point(eu) == false: _t.erase(q)
	for t: int in _r.keys(): if not _r[t].cx.grow(longe).has_point(eu): _r.erase(t)
	_tr.unlock()

## Enquanto se procura um caminho longo, o que já foi aberto fica: senão o mapa de um bairro distante seria relido a cada rua dele.
var _preso := 0
func segura(sim: bool) -> void: _tr.lock(); _preso += 1 if sim else -1; _tr.unlock()

# ---------------------------------------------------------------- ruas
## Uma rua distante só com a linha do meio e a largura do mapa, sem abrir as casas em volta: serve para desenhar caminho longo.
func risco(t: int) -> Rua:
	_tr.lock(); var p = _r.get(t); _tr.unlock(); if p: return p
	var r := Rua.new(); r.t = t; r.cl = c.classe[t]; var l := c.linha(t); for i in l.size(): l[i] -= O
	var C: PackedVector2Array = Tracado.anel(l, PASSO, true)[0]; if C.size() < 2: C = PackedVector2Array([l[0], l[-1]])
	r.C = C; r.n = C.size(); r.D = _dirs(C); r.NR.resize(r.n); r.hw.resize(r.n); r.hw.fill(Obra.LR[r.cl] * .5)
	for i in r.n: r.NR[i] = Vector2(-r.D[i].y, r.D[i].x)
	return r
func rua(t: int) -> Rua:
	_tr.lock(); var r = _r.get(t); _tr.unlock(); if r: return r
	r = _faz(t); _tr.lock(); _r[t] = r; _tr.unlock(); return r
## Distância até a primeira parede, dos dois lados, num índice de arestas de 8 m.
static func _bate(ar: Dictionary, o: Vector2, v: Vector2, r: float) -> float:
	var m := r; var s := 0.0; var ja := {}
	while s < r + 4.0:
		var w := Vector2i(((o + v * s) / 8.0).floor()); s += 6.0
		for dx in range(-1, 2): for dz in range(-1, 2):
			var k := w + Vector2i(dx, dz); if ja.has(k): continue
			ja[k] = true
			for e: Array in ar.get(k, []):
				var f: Vector2 = e[1] - e[0]; var den := v.cross(f); if absf(den) < 1e-5: continue
				var z: Vector2 = e[0] - o; var q := z.cross(f) / den; var u := z.cross(v) / den; if q > 0.0 and q < m and u >= 0.0 and u <= 1.0: m = q
		if m < s - 6.0: break
	return m
static func poe_arestas(ar: Dictionary, p: PackedVector2Array, k: int) -> void:
	var n := p.size()
	for i in n:
		var a := p[i]; var b := p[(i + 1) % n]; var q := ceili(a.distance_to(b) / 5.0) + 1; var ult := Vector2i(1 << 30, 0)
		for j in q + 1:
			var w := Vector2i((a.lerp(b, float(j) / q) / 8.0).floor())
			if w != ult: ult = w; ar.get_or_add(w, []).append([a, b, k])
func _faz(t: int) -> Rua:
	var r := Rua.new(); r.t = t; r.cl = c.classe[t]; var l := c.linha(t); for i in l.size(): l[i] -= O
	var q := Tracado.anel(l, PASSO, true); var C: PackedVector2Array = q[0]
	if C.size() < 2: C = PackedVector2Array([l[0], l[-1]])
	var n := C.size(); var w: float = Obra.LR[r.cl]; var meia := w * .5; r.n = n; r.L = q[2]; r.ca = 1.9 if r.cl < 8 else 0.0; r.hw.resize(n); r.hw.fill(meia); r.ponte.resize(n); var dir := _dirs(C)
	var po := c.marca[t] & Cidade.PONTE != 0
	if r.cl < 10 and not po and not so_mapa:      # no meio do vão entre as casas, com a largura que cabe
		var cx := Obra.caixa(C).grow(16.0); var ar := {}
		for h: Array in casas_em(cx): poe_arestas(ar, h[0], 0)
		for m in marcos: if m.cx.intersects(cx): for p: PackedVector2Array in m.ps: poe_arestas(ar, p, 0)
		if ar.size():
			var e := PackedFloat32Array(); var d := PackedFloat32Array(); e.resize(n); d.resize(n); var vaos := []
			for i in n: var nr := Vector2(-dir[i].y, dir[i].x); e[i] = _bate(ar, C[i], -nr, 14.0); d[i] = _bate(ar, C[i], nr, 14.0); vaos.append(e[i] + d[i])
			vaos.sort(); var vm: float = vaos[vaos.size() / 3]; if r.ca > 0.0 and vm < w + 2.0 * r.ca + .4: r.ca = clampf((vm - minf(w, maxf(vm - 2.0, 4.0))) * .5, .8, r.ca)
			var e2 := Obra._menor(e, 2, true); var d2 := Obra._menor(d, 2, true); var sh := PackedFloat32Array(); sh.resize(n); var W := PackedFloat32Array(); W.resize(n)
			for i in n:
				var falta := meia + r.ca + .3 - minf(e2[i], d2[i]); var pta := minf(i, n - 1 - i) * PASSO; sh[i] = clampf((d2[i] - e2[i]) * .5, -3.0, 3.0) * clampf(falta / 1.5, 0.0, 1.0) * smoothstep(0.0, 12.0, pta)
				W[i] = clampf((e2[i] + d2[i]) * .5 - r.ca - .15, minf(2.1, meia), meia)
			if c.sobe(t): sh.fill(0.0); for i in n: W[i] = clampf(minf(e2[i], d2[i]) - r.ca - .15, minf(2.1, meia), meia)      # ao lado de uma rampa não há para onde se afastar
			sh = Tracado.borra(sh, 4.0, true); W = Tracado.borra(Obra._menor(W, 2, true), 3.0, true)
			for i in n: var nr := Vector2(-dir[i].y, dir[i].x); C[i] += nr * sh[i] * smoothstep(0.0, 8.0, minf(i, n - 1 - i) * PASSO); r.hw[i] = minf(W[i], meia)
	r.C = C; r.D = _dirs(C); r.NR.resize(n); for i in n: r.NR[i] = Vector2(-r.D[i].y, r.D[i].x)
	r.cx = Obra.caixa(C).grow(meia + 2.5); _altura(r, po); _ergue(r)
	for a in areas:
		if r.cl < 10 and a.cx.intersects(r.cx): _ajeita(a, r); r.presa = r.presa or _presa(a, r)
	return r
## Dentro de um bairro feito à mão, a linha de quem dirige se afasta do que ele tem na rua: carro parado, barraca, canteiro. Procura o caminho mais folgado sem sair de perto do meio e sem dar guinada.
const DESV := 15; const DESV_P := .5
func _ajeita(a: Enxerto.Area, r: Rua) -> void:
	var n := r.n; var den := PackedByteArray(); den.resize(n); var tem := false
	for i in n: if r.ponte[i] == 0 and a.dentro(r.C[i]): den[i] = 1; tem = true
	if not tem: return
	var K := DESV * 2 + 1; var cu := PackedFloat32Array(); cu.resize(n * K); var de := PackedByteArray(); de.resize(n * K)
	for i in n:
		var pta := minf(i, n - 1 - i) * PASSO
		for k in K:
			var s := (k - DESV) * DESV_P; var x := absf(s) * .05 + s * s * .012
			if den[i]:
				var v := r.C[i] + r.NR[i] * s; var d := a.dist(v.x, v.y); var tp := a.tipo(v.x, v.y)
				x += maxf(0.0, 3.0 - d) * .5 + (60.0 * (1.2 - d) if d < 1.2 else 0.0) + (400.0 if tp == 5 else 25.0 if tp == 15 else 1.2 if tp != 0 else 0.0) + (s * s * 2.0 if pta < 3.0 else 0.0)
			elif k != DESV: x = 1e6      # fora do bairro e em cima da ponte, a linha é a da cidade
			if i == 0: cu[k] = x; continue
			var m := INF; var b := k
			for j in range(maxi(0, k - 2), mini(K, k + 3)): var y := cu[(i - 1) * K + j] + absf(j - k) * .35 + (k - j) * (k - j) * .5; if y < m: m = y; b = j
			cu[i * K + k] = m + x; de[i * K + k] = b
	var k := 0; for j in K: if cu[(n - 1) * K + j] < cu[(n - 1) * K + k]: k = j
	var sh := PackedFloat32Array(); sh.resize(n); for i in range(n - 1, -1, -1): sh[i] = (k - DESV) * DESV_P; k = de[i * K + k]
	sh = Tracado.borra(sh, 2.0, true); for i in n: if den[i]: r.C[i] += r.NR[i] * sh[i]
	r.D = _dirs(r.C); for i in n: r.NR[i] = Vector2(-r.D[i].y, r.D[i].x)
	for i in n: if den[i]: r.hw[i] = minf(r.hw[i], a.dist(r.C[i].x, r.C[i].y) + 1.9)      # a faixa de cada sentido só existe onde cabe
## Há uma peça do bairro em cima da faixa por onde se dirige nesta rua?
func _presa(a: Enxerto.Area, r: Rua) -> bool:
	for i in r.n:
		if r.ponte[i] or not a.dentro(r.C[i]): continue
		for s: float in ([0.0] if r.faixa(i) < .3 else [-1.0, 1.0]): var v := r.C[i] + r.NR[i] * r.faixa(i) * s; if a.dist(v.x, v.y) < .8: return true
	return false
static func _dirs(C: PackedVector2Array) -> PackedVector2Array:
	var n := C.size(); var D := PackedVector2Array(); D.resize(n)
	for i in n: D[i] = (C[mini(i + 1, n - 1)] - C[maxi(i - 1, 0)]).normalized()
	return D
## A altura de uma esquina: a do terreno. Emenda de ponte no meio do rio fica na altura do tabuleiro.
func _alt_no(v: int) -> float:
	var p := c.nos[v] - O; var h := alt(p.x, p.y)
	for e: Array in chao_em(Rect2(p - Vector2.ONE, Vector2.ONE * 2.0)): if e[0] == "agua" and Geometry2D.is_point_in_polygon(p, e[1]): return maxf(h, 2.3)
	return h
## O nível da rua: o terreno, amaciado ao longo dela e preso nas duas esquinas. Sobre a água vai um tabuleiro reto de uma margem à outra, com uma lombada leve.
## Só o pedaço molhado é ponte: assim duas pistas lado a lado, que no mapa começam em lugares diferentes, ficam no mesmo nível.
func _altura(r: Rua, po: bool) -> void:
	var n := r.n; r.y.resize(n); for i in n: r.y[i] = alt(r.C[i].x, r.C[i].y)
	var a := r.y[0]; var b := r.y[n - 1]; var w := _molha(r) if po else Vector2i(-1, -1)
	if w.x >= 0:
		if w.x == 0: a = _alt_no(c.de[r.t])
		if w.y == n - 1: b = _alt_no(c.para[r.t])
		var ya := a if w.x == 0 else r.y[w.x]; var yb := b if w.y == n - 1 else r.y[w.y]; for i in range(w.x, w.y + 1): r.y[i] = lerpf(ya, yb, float(i - w.x) / maxi(1, w.y - w.x))
	if n > 6: r.y = Tracado.borra(r.y, 4.0, true)
	var a2 := a - r.y[0]; var b2 := b - r.y[n - 1]; for i in n: var s := i * PASSO; var z := (n - 1 - i) * PASSO; r.y[i] += a2 * maxf(0.0, 1.0 - s / 16.0) + b2 * maxf(0.0, 1.0 - z / 16.0)
	if w.x < 0: return
	var l := (w.y - w.x) * PASSO
	for i in range(w.x, w.y + 1): var u := float(i - w.x) / maxi(1, w.y - w.x); r.ponte[i] = 1; r.y[i] += minf(maxf(minf(.9, l * .0075), 1.0 - r.y[i]), l * .03) * smoothstep(0.0, 1.0, minf(u, 1.0 - u) * 2.5)
## Sobe a rua até a altura que o mapa guarda para ela (Cidade.perfil). O que lá é ponte vira tabuleiro em cima de pilares; o resto é rampa, com uma parede de cada lado até o chão.
## A ponte rente à água continua como era, a menos que no meio dela já se esteja subindo.
const RENTE := .35; const VAO := 3.4      # a partir de que altura há vão embaixo; menos que isso é aterro com parede, como nas cabeceiras de verdade
func _ergue(r: Rua) -> void:
	var pf := c.perfil(r.t); if pf.is_empty(): return
	var n := r.n; var U: PackedFloat32Array = pf[0]; var A: PackedFloat32Array = pf[1]; var W: PackedFloat32Array = pf[2]; var E: PackedByteArray = pf[3]; var h := PackedFloat32Array(); h.resize(n); var e := PackedByteArray(); e.resize(n); var k := 0; var meia: float = Obra.LR[r.cl] * .5; var w := PackedFloat32Array(); w.resize(n); var alta := false; var aperta := false; var moi := false
	for i in n:
		var u := float(i) / (n - 1)
		while k < U.size() - 2 and U[k + 1] < u: k += 1
		var f := clampf((u - U[k]) / maxf(U[k + 1] - U[k], 1e-6), 0.0, 1.0); h[i] = lerpf(A[k], A[k + 1], f); e[i] = E[k] if f < .5 else E[k + 1]; w[i] = lerpf(W[k] if W[k] > 0.0 else meia, W[k + 1] if W[k + 1] > 0.0 else meia, f)
		alta = alta or h[i] >= 1.0 or e[i] and h[i] >= RENTE; aperta = aperta or w[i] < meia - .05; moi = moi or r.ponte[i] == 1 and h[i] >= 1.0
	for i in n:
		r.y[i] += h[i]; if h[i] > RENTE: r.y[i] += (_planura(r.C[i]) - alt(r.C[i].x, r.C[i].y)) * smoothstep(RENTE, 2.6, h[i])
		if not alta: continue
		if h[i] >= RENTE and (r.ponte[i] == 0 or moi): r.ponte[i] = 2 if (e[i] or r.ponte[i] == 1) and h[i] >= VAO else 3; r.sobe = true; r.hw[i] = meia
	if aperta: for i in n: r.hw[i] = minf(r.hw[i], w[i])
	if r.sobe: _costura(r, 0); _costura(r, n - 1)
	if aperta or r.sobe: var z := Tracado.borra(r.hw, 2.0, true); z[0] = r.hw[0]; z[n - 1] = r.hw[n - 1]; r.hw = z
## O terreno em volta de um ponto, na média de cem metros: o viaduto passa por cima do buraco e do morrinho em vez de seguir os dois.
func _planura(p: Vector2) -> float:
	var s := alt(p.x, p.y)
	for k in 8: var u := Vector2.from_angle(k * TAU / 8.0); var a := p + u * 24.0; var b := p + u * 50.0; s += alt(a.x, a.y) + alt(b.x, b.y)
	return s / 17.0
## Para onde um trecho sai de uma esquina: o rumo dos dois primeiros metros dele.
func _sai(t: int, v: int) -> Vector2:
	var l := c.linha(t); if c.de[t] != v: l.reverse()
	var q: PackedVector2Array = Tracado.anel(l, PASSO, true)[0]; return (q[1] - q[0]).normalized() if q.size() > 1 else (l[-1] - l[0]).normalized()
## Dois trechos altos que se continuam numa emenda do mapa acabam na mesma linha e com a mesma largura: sem isso sobraria uma cunha vazia entre os tabuleiros.
func _costura(r: Rua, i: int) -> void:
	if r.ponte[i] < 2: return
	var v := c.de[r.t] if i == 0 else c.para[r.t]; var l := []
	for k in range(c.viz_ini[v], c.viz_ini[v + 1]): var t := c.viz[k]; if c.classe[t] < 10 and c.sobe(t) and not tapadas.has(t): l.append([t, _sai(t, v)])
	var melhor := func(t: int) -> Array:      # quem sai mais de frente para este
		var d: Vector2 = l.filter(func(x): return x[0] == t)[0][1]; var m := -.64; var q := []
		for x: Array in l: if x[0] != t and d.dot(x[1]) < m: m = d.dot(x[1]); q = x
		return q
	var par: Array = melhor.call(r.t); if par.is_empty(): return
	var volta: Array = melhor.call(par[0]); if volta.is_empty() or volta[0] != r.t: return
	var d1 := _sai(r.t, v); var d2: Vector2 = par[1]; var u := (d1 - d2).normalized() * (1.0 if i == 0 else -1.0); r.D[i] = u; r.NR[i] = Vector2(-u.y, u.x) / maxf(.7, sqrt((1.0 - d1.dot(d2)) * .5))
	var pf := c.perfil(par[0]); var w2: float = pf[2][0 if c.de[par[0]] == v else -1]; var m2: float = Obra.LR[c.classe[par[0]]] * .5; if w2 <= 0.0: w2 = m2
	r.hw[i] = minf(r.hw[i], w2); for j in range(1, mini(12, r.n)): var q := i + j if i == 0 else i - j; r.hw[q] = minf(r.hw[q], r.hw[i] + j * .18)
## O primeiro e o último ponto do pedaço que passa por cima da água, com dois metros de margem; -1 se não passa.
func _molha(r: Rua) -> Vector2i:
	var a := -1; var b := -1; var ag := chao_em(r.cx).filter(func(e): return e[0] == "agua"); if ag.is_empty(): return Vector2i(-1, -1)
	for i in r.n:
		for e: Array in ag:
			if e[2].has_point(r.C[i]) and Geometry2D.is_point_in_polygon(r.C[i], e[1]): a = i if a < 0 else a; b = i; break
	return Vector2i(-1, -1) if a < 0 else Vector2i(maxi(0, a - 1), mini(r.n - 1, b + 1))
