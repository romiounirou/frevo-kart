class_name Tracado extends RefCounted
## Desenha uma volta fechada que passa pela rua escolhida, só com ruas de verdade, e a transforma em fita de pista: eixo, largura, pontes, nomes e mão única.
## Rua sem saída não tem volta: ali a corrida larga no fundo da rua e vai de ponta a ponta até outro lugar do bairro.
## Não toca em nada da tela: pode rodar em outra linha de execução. A mesma receita dá a mesma pista em qualquer aparelho.
const LARG := [14.0, 14.0, 12.5, 12.0, 10.5, 10.0, 10.5, 10.5, 10.0]      # largura jogável por classe de rua, a mesma das outras pistas (tools/rotas.py)
const PESO := [1.0, .96, .95, .94, 1.0, 1.1, 1.35, 1.05, 1.5]             # quanto a busca gosta de cada classe (menor é melhor)
const PASSO := 2.0
const CAIXA := 5.0
var c: Cidade
var teto := Cidade.CORRE      # classes de rua em que a busca entra; só sobe para tirar de lá quem mora onde só chega viela ou rua de serviço
var _ini := {}; var _fim := {}
func _init(cidade: Cidade) -> void: c = cidade

# um arco é um trecho com sentido: trecho * 2, mais um se vai de trás para a frente
func cauda(a: int) -> int: return c.para[a >> 1] if a & 1 else c.de[a >> 1]
func cabeca(a: int) -> int: return c.de[a >> 1] if a & 1 else c.para[a >> 1]
func _ponta(a: int, fim: bool) -> Vector2:
	var t := a >> 1; var i := c.ini[t]; var j := c.ini[t + 1] - 1; var de_tras := (a & 1 == 1) != fim; var o := c.vert[j] if de_tras else c.vert[i]; var p := o; var q := 1
	while q <= j - i:      # a direção vem de uns nove metros de rua, não do primeiro caco do desenho
		p = c.vert[j - q] if de_tras else c.vert[i + q]
		if p.distance_squared_to(o) > 81.0: break
		q += 1
	return (o - p).normalized() if fim else (p - o).normalized()
func sai(a: int) -> Vector2:
	if not _ini.has(a): _ini[a] = _ponta(a, false)
	return _ini[a]
func chega(a: int) -> Vector2:
	if not _fim.has(a): _fim[a] = _ponta(a, true)
	return _fim[a]
static func _dobra(x: float) -> float:      # custo de uma esquina, pelo ângulo em radianos; quase meia-volta não vale
	return 0.0 if x < .45 else 12.0 + 10.0 * x if x < 1.85 else 90.0 if x < 2.25 else -1.0
func _custo(a: int) -> float:
	var t := a >> 1; var m := c.marca[t]; var contra := (m & Cidade.MAO and a & 1) or (m & Cidade.CONTRA and not a & 1)
	return c.comp[t] * (PESO[c.classe[t]] if c.classe[t] < Cidade.CORRE else 2.0) * (1.22 if contra else 1.0)
func _entra(t: int) -> bool: return c.classe[t] < teto and c.classe[t] != 11 and c.de[t] != c.para[t]      # escadaria não
## Menor caminho por arcos, com filas por faixa de custo (em GDScript, bem mais rápido que um monte). Devolve [custos, de onde veio, arco de chegada].
func _busca(ini: int, maximo: float, alvo := -1, fecha := -1, proib := {}) -> Array:
	var d := {ini: 0.0}; var pai := {ini: -1}; var f := []; var n := int(maximo / CAIXA) + 2; f.resize(n); f[0] = [ini]; var po := c.nos[alvo] if alvo >= 0 else Vector2.ZERO; var h0 := c.nos[cabeca(ini)].distance_to(po) * .93 if alvo >= 0 else 0.0
	for k in n:
		if f[k] == null: continue
		var i := 0
		while i < f[k].size():
			var a: int = f[k][i]; i += 1; var da: float = d[a]; var v := cabeca(a); var hv := c.nos[v].distance_to(po) * .93 - h0 if alvo >= 0 else 0.0
			if int((da + maxf(hv, 0.0)) / CAIXA) < k: continue
			if v == alvo and absf(chega(a).angle_to(sai(fecha))) < 2.25 and a != ini: return [d, pai, a]
			var da_ := chega(a)
			for q in range(c.viz_ini[v], c.viz_ini[v + 1]):
				var t := c.viz[q]
				if t == a >> 1 or not _entra(t): continue
				var b := t * 2 + (0 if c.de[t] == v else 1); var w := cabeca(b)
				if proib.has(w) and w != alvo: continue
				var x := _dobra(absf(da_.angle_to(sai(b))))
				if x < 0.0: continue
				var nd := da + x + _custo(b); var e := nd + (maxf(c.nos[w].distance_to(po) * .93 - h0, 0.0) if alvo >= 0 else 0.0)
				if e >= maximo or nd >= d.get(b, INF): continue
				d[b] = nd; pai[b] = a; var z := maxi(int(e / CAIXA), k)
				if f[z] == null: f[z] = [b]
				else: f[z].append(b)
	return [d, pai, -1]
static func _volta(pai: Dictionary, a: int) -> Array:
	var r := []
	while a >= 0: r.push_front(a); a = pai[a]
	return r
## Caminhos que passam pelo trecho t, do melhor para o pior: [{arcos, m (metros), nota, ruas}]. Se a rua não fecha volta nenhuma, vêm primeiro os de ponta a ponta (ponta), que largam nela, e depois as voltas pela esquina (desvio).
func acha(t: int, alvo := 1250.0, quantos := 6) -> Array:
	if c.de[t] == c.para[t]:      # laço: a praça no fim de uma rua entra pelo trecho que chega nela
		var u := -1
		for q in range(c.viz_ini[c.de[t]], c.viz_ini[c.de[t] + 1]): var e := c.viz[q]; if c.corre(e) and c.de[e] != c.para[e] and (u < 0 or c.nome_de[e] == c.nome_de[t]): u = e
		if u >= 0: t = u
	var r := _voltas(t, alvo, quantos); if r.size(): return r
	r = _pontas(t); var visto := {t: true}; var fila := [t]; var i := 0; var nvz := 0
	while i < fila.size() and i < 400 and nvz < (4 if r.size() else 60):
		var e: int = fila[i]; i += 1
		if i > 1 and c.corre(e) and not c.marca[e] & Cidade.RAMO:
			nvz += 1; var v := _voltas(e, alvo, maxi(1, quantos - r.size()))
			if v.size(): return r + _marca_desvio(v)
		for no in [c.de[e], c.para[e]]: for q in range(c.viz_ini[no], c.viz_ini[no + 1]): if not visto.has(c.viz[q]): visto[c.viz[q]] = true; fila.append(c.viz[q])
	if r.size(): return r
	# vila ou loteamento sem ligação com o resto: vale a rua mais perto que aceite uma corrida
	var me := c.meio(t); var l := []; var ja := {}
	for raio: float in [250.0, 700.0, 1600.0, 3200.0]:
		l.clear()
		for e in c.trechos_em(Rect2(me - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)): if c.corre(e) and c.nome_de[e] and not visto.has(e) and not ja.has(c.nome_de[e]): l.append([c.meio(e).distance_squared_to(me), e])
		l.sort()
		for q in l:
			if ja.has(c.nome_de[q[1]]): continue
			ja[c.nome_de[q[1]]] = true; r = _voltas(q[1], alvo, quantos); if r.is_empty(): r = _pontas(q[1])
			if r.size(): return _marca_desvio(r)
			if ja.size() > 40: return []
	return []
func _marca_desvio(r: Array) -> Array:
	for v in r: v["desvio"] = true
	return r
func _voltas(t: int, alvo: float, quantos: int) -> Array:
	var todas := []; var me := c.meio(t); var meu := c.nome_de[t]; if c.de[t] == c.para[t] or c.marca[t] & Cidade.RAMO: return []
	for s: int in ([t * 2 + 1] if c.marca[t] & Cidade.CONTRA else [t * 2, t * 2 + 1] if not c.marca[t] & Cidade.MAO else [t * 2]):
		var b := _busca(s, alvo * .74); var d: Dictionary = b[0]; var pai: Dictionary = b[1]; var setor := {}
		for a: int in d:      # o ponto mais longe de cada direção, em três distâncias
			var da: float = d[a]; if da < alvo * .22: continue
			var v := c.nos[cabeca(a)] - me; var k := int((v.angle() + PI) / TAU * 11.99) * 3 + clampi(int((da / alvo - .22) / .17), 0, 2); var m := v.length() / (da + 60.0)
			if not setor.has(k) or m > setor[k][0]: setor[k] = [m, a]
		for k in setor:
			var ida := _volta(pai, setor[k][1]); var proib := {}; var fim := cabeca(ida[-1])
			for a: int in ida: proib[cabeca(a)] = true; proib[cauda(a)] = true
			proib.erase(fim); proib.erase(cauda(s)); var w := _busca(ida[-1], alvo * 1.15, cauda(s), s, proib)
			if w[2] < 0: continue
			var vt := _volta(w[1], w[2]); var arcos := ida + vt.slice(1); var nota := _nota(arcos, alvo, meu)
			if nota.nota > 0.0: nota["arcos"] = arcos; todas.append(nota)
	return _diversas(todas, quantos)
## As melhores, sem repetir quase a mesma.
func _diversas(todas: Array, quantos: int) -> Array:
	todas.sort_custom(func(a, b): return a.nota > b.nota); var r := []
	for q in todas:
		var g := {}; for a in q.arcos: g[a >> 1] = true
		var igual := false
		for o in r:
			var m := 0.0; for a in o.arcos: if g.has(a >> 1): m += c.comp[a >> 1]
			if m > .62 * minf(q.m, o.m): igual = true; break
		if not igual: r.append(q)
		if r.size() >= quantos: break
	return r
## De ponta a ponta: larga no fundo da rua escolhida e segue, sem repetir lugar, até uma chegada a quase dois quilômetros.
func _pontas(t: int, alvo := 1750.0, quantos := 3) -> Array:
	var todas := []; var meu := c.nome_de[t]; if c.de[t] == c.para[t]: return []
	for jeito: Array in [[480.0, Cidade.CORRE], [0.0, Cidade.CORRE], [480.0, 10], [480.0, 14]]:      # largando no fundo da rua; largando no próprio trecho; e, só se preciso, saindo por rua de serviço ou por viela
		teto = jeito[1]
		for s: int in [t * 2, t * 2 + 1]: todas.append_array(_saidas(s, _fundo(s ^ 1, meu, jeito[0]), alvo, meu))
		teto = Cidade.CORRE; if todas.size(): break
	return _diversas(todas, quantos)
## Os caminhos abertos que seguem pelo arco s, depois de vir do fundo da rua (tras, de costas).
func _saidas(s: int, tras: Array, alvo: float, meu: int) -> Array:
	var r := []; var ida := []; var proib := {}; var m0 := 0.0
	for i in range(tras.size() - 1, -1, -1): ida.append(tras[i] ^ 1); m0 += c.comp[tras[i] >> 1]; proib[cauda(ida[-1])] = true      # o avesso do que foi até o fundo, na ordem da corrida
	var b := _busca(s, alvo * 1.2, -1, -1, proib); var d: Dictionary = b[0]; var pai: Dictionary = b[1]; var setor := {}; var dm := 0.0
	for a: int in d: dm = maxf(dm, d[a])
	var piso := minf(alvo * .5, dm * .62); var me := c.nos[cabeca(s)]
	for a: int in d:      # o ponto mais longe de cada direção, em três distâncias
		var da: float = d[a]; if da < piso: continue
		var v := c.nos[cabeca(a)] - me; var k := int((v.angle() + PI) / TAU * 11.99) * 3 + clampi(int((da - piso) / maxf(alvo * 1.2 - piso, 1.0) * 3.0), 0, 2); var m := v.length() / (da + 60.0)
		if not setor.has(k) or m > setor[k][0]: setor[k] = [m, a]
	for k in setor:
		var arcos := ida + _volta(pai, setor[k][1]).slice(1); var nota := _nota(arcos, alvo + minf(m0, 300.0), meu, true)
		if nota.nota > 0.0: nota["arcos"] = arcos; nota["ponta"] = true; r.append(nota)
	return r
## Da boca até o fundo da rua: enquanto o nome for o mesmo, ou a rua não tiver outro jeito de seguir.
func _fundo(a: int, meu: int, lim: float) -> Array:
	var r := [a]; var visto := {cauda(a): true, cabeca(a): true}; var m := c.comp[a >> 1]
	while m < lim:
		var v := cabeca(r[-1]); var da := chega(r[-1]); var melhor := -1; var mx := 1.4; var saidas := 0
		for q in range(c.viz_ini[v], c.viz_ini[v + 1]):
			var t := c.viz[q]; if t == r[-1] >> 1 or not _entra(t): continue
			saidas += 1; var b := t * 2 + (0 if c.de[t] == v else 1); if visto.has(cabeca(b)): continue
			var x := absf(da.angle_to(sai(b))) + (0.0 if c.nome_de[t] == meu and meu else 1.0)
			if x < mx: mx = x; melhor = b
		if melhor < 0 or (c.nome_de[melhor >> 1] != meu or meu == 0) and (saidas > 1 or m > 160.0): break
		r.append(melhor); visto[cabeca(melhor)] = true; m += c.comp[melhor >> 1]
	return r
## O caminho fecha em volta ou vai de ponta a ponta?
func aberta(arcos: Array) -> bool: return cabeca(arcos[-1]) != cauda(arcos[0])
## Nota de um caminho. Zero descarta: curto demais, com ida e volta pela mesma avenida, ou passando duas vezes no mesmo lugar.
func _nota(arcos: Array, alvo: float, meu: int, ab := false) -> Dictionary:
	var m := 0.0; var mn := 0.0; var larga := 0.0; var contra := 0.0; var P := PackedVector2Array(); var S := PackedFloat32Array(); var falta := 0.0; var esq := 0; var aperto := 0.0; var ult := -99.0; var gira := 0.0; var ruas := []
	for i in arcos.size():
		var a: int = arcos[i]; var t := a >> 1; var l := c.linha(t); if a & 1: l.reverse()
		if c.nome_de[t] == meu and meu: mn += c.comp[t]
		if c.classe[t] < 4: larga += c.comp[t]
		if (c.marca[t] & Cidade.MAO and a & 1) or (c.marca[t] & Cidade.CONTRA and not a & 1): contra += c.comp[t]
		if c.nome_de[t] and (ruas.is_empty() or ruas[-1] != c.nome_de[t]): ruas.append(c.nome_de[t])
		for j in range(1, l.size()):
			var d := l[j].distance_to(l[j - 1]); var q := falta
			while q < d: P.append(l[j - 1].lerp(l[j], q / d)); S.append(m + q); q += 13.0
			falta = q - d; m += d
		if ab and i == arcos.size() - 1: break
		var x := chega(a).angle_to(sai(arcos[(i + 1) % arcos.size()])); gira += x
		if absf(x) > .7:
			esq += 1; if m - ult < 34.0: aperto += 1.0
			ult = m; if absf(x) > 1.95: aperto += .6
	var n := P.size(); if m < (480.0 if ab else 620.0) or m > (2500.0 if ab else 2100.0) or n < 30: return {"nota": 0.0}
	var perto := 0; var area := 0.0
	for i in n:
		area += P[i].cross(P[(i + 1) % n])
		for j in range(i + 1, n):
			var ds := S[j] - S[i]; if not ab: ds = minf(ds, m - ds)
			if ds > 62.0 and P[i].distance_squared_to(P[j]) < 625.0: perto += 1
	if perto > 0: return {"nota": 0.0}
	var forma := clampf(2.0 * TAU * absf(area) * .5 / (m * m), 0.0, 1.0) if not ab else clampf(P[0].distance_to(P[-1]) / m * 1.5, 0.0, 1.0); var nota := 1.0 - .55 * absf(m - alvo) / alvo + .30 * minf(mn / 420.0, 1.0) + .22 * minf(larga / m * 1.6, 1.0) + .35 * sqrt(forma) - .17 * aperto - .035 * absf(esq - 7.0) - .20 * contra / m
	var nomes := []; for q in ruas: if not c.nomes[q] in nomes: nomes.append(c.nomes[q])
	return {"nota": maxf(nota + 1.0, .01), "m": m, "esquinas": esq, "ruas": nomes, "contra": contra / m}

# ---------------------------------------------------------------- de trechos a fita
## Borrão de sino ao longo da volta, como o de scipy.ndimage.gaussian_filter1d.
static func _nucleo(s: float) -> PackedFloat32Array:
	var r := int(4.0 * s + .5); var k := PackedFloat32Array(); var t := 0.0
	for i in range(-r, r + 1): var v := exp(-.5 * i * i / (s * s)); k.append(v); t += v
	for i in k.size(): k[i] /= t
	return k
static func borra(a: PackedFloat32Array, s: float, ab := false) -> PackedFloat32Array:
	var k := _nucleo(s); var r := (k.size() - 1) / 2; var n := a.size(); var e := PackedFloat32Array(); e.resize(n + 2 * r); var o := PackedFloat32Array(); o.resize(n)
	for i in n + 2 * r: e[i] = a[clampi(i - r, 0, n - 1) if ab else posmod(i - r, n)]      # a fita aberta repete as pontas; a fechada dá a volta
	for i in n:
		var v := 0.0
		for j in k.size(): v += e[i + j] * k[j]
		o[i] = v
	return o
static func _estica(a: PackedVector2Array, r: int, ab: bool) -> PackedVector2Array:
	var n := a.size(); var e := PackedVector2Array(); e.resize(n + 2 * r)
	for i in n + 2 * r:
		var j := i - r
		e[i] = a[posmod(j, n)] if not ab else a[j] if j >= 0 and j < n else a[0] * 2.0 - a[mini(-j, n - 1)] if j < 0 else a[n - 1] * 2.0 - a[maxi(2 * n - 2 - j, 0)]      # aberta: o avesso da ponta, que assim não sai do lugar
	return e
static func borra2(a: PackedVector2Array, s: float, ab := false) -> PackedVector2Array:
	var k := _nucleo(s); var r := (k.size() - 1) / 2; var n := a.size(); var e := _estica(a, r, ab); var o := PackedVector2Array(); o.resize(n)
	for i in n:
		var v := Vector2.ZERO
		for j in k.size(): v += e[i + j] * k[j]
		o[i] = v
	return o
## Pontos a passo igual ao longo da fita: [pontos, índice do ponto antigo de cada um, comprimento].
static func anel(a: PackedVector2Array, passo := PASSO, ab := false) -> Array:
	var n := a.size(); var s := PackedFloat32Array([0.0]); var nt := n - 1 if ab else n
	for i in nt: s.append(s[i] + a[i].distance_to(a[(i + 1) % n]))
	var L := s[nt]; var nv := roundi(L / passo); var o := PackedVector2Array(); var ix := PackedInt32Array(); var j := 0
	for i in (nv + 1 if ab else nv):
		var q := L * i / nv
		while j < nt - 1 and s[j + 1] <= q: j += 1
		o.append(a[j].lerp(a[(j + 1) % n], (q - s[j]) / maxf(s[j + 1] - s[j], 1e-6))); ix.append(j)
	return [o, ix, L]
## O eixo da pista: pontos a cada dois metros, largura jogável, trecho de cada ponto, ponte e mão única.
func fita(arcos: Array) -> Dictionary:
	var P := PackedVector2Array(); var T := PackedInt32Array(); var ab := aberta(arcos)
	for a: int in arcos:
		var l := c.linha(a >> 1); if a & 1: l.reverse()
		for i in l.size() - 1: P.append(l[i]); T.append(a)
		if ab and a == arcos[-1]: P.append(l[-1]); T.append(a)
	var q := anel(P, PASSO, ab); var C: PackedVector2Array = q[0]; var de := PackedInt32Array(); for i: int in q[1]: de.append(T[i])
	C = borra2(C, 3.6, ab); q = anel(C, PASSO, ab); C = q[0]; var d2 := PackedInt32Array(); for i: int in q[1]: d2.append(de[i])
	for volta in 60:      # abre as curvas fechadas demais: alisa só onde o raio é menor que dez metros
		var n := C.size(); var m := PackedFloat32Array(); m.resize(n); var ruim := false
		for i in range(1, n - 1) if ab else range(n):
			var a := C[posmod(i - 1, n)]; var b := C[i]; var e := C[(i + 1) % n]; var d1 := (e - a) * .25; var dd := (e - b * 2.0 + a) * .25; var k := absf(d1.cross(dd)) / maxf(pow(d1.length(), 3.0), 1e-6)
			if k > .1: ruim = true
			m[i] = 1.0 if k > 1.0 / 10.5 else 0.0
		if not ruim: break
		m = borra(m, 3.0, ab); C = _alisa(C, m, ab)
	q = anel(C, PASSO, ab); C = q[0]; de = PackedInt32Array(); for i: int in q[1]: de.append(d2[i])
	var n := C.size(); var w := PackedFloat32Array(); var po := PackedByteArray(); var mu := PackedByteArray(); var nm := PackedInt32Array()
	for a in de: var t := a >> 1; w.append(LARG[mini(c.classe[t], 8)]); po.append(1 if c.marca[t] & Cidade.PONTE else 0); mu.append(1 if c.marca[t] & (Cidade.MAO | Cidade.CONTRA) else 0); nm.append(c.nome_de[t])
	return {"C": C, "w": borra(w, 7.0, ab), "arco": de, "ponte": po, "mu": mu, "nome": nm, "L": float(q[2]), "n": n, "aberta": ab}
static func _alisa(C: PackedVector2Array, m: PackedFloat32Array, ab := false) -> PackedVector2Array:
	var k := _nucleo(2.2); var r := (k.size() - 1) / 2; var n := C.size(); var e := _estica(C, r, ab); var o := C.duplicate()
	for i in n:
		var f := clampf(m[i] * 4.0, 0.0, 1.0); if f < .002: continue
		var v := Vector2.ZERO
		for j in k.size(): v += e[i + j] * k[j]
		o[i] = C[i].lerp(v, f)
	return o
