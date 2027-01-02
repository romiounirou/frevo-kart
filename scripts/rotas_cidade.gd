class_name RotasCidade extends Rotas
## Caminhos pela cidade inteira: a busca corre pelos trechos de rua do mapa, com a mão de cada um, e devolve a linha por onde o kart passa, na faixa da direita.
## Prefere avenida a beco e foge de esquina muito fechada, que de kart é quase uma volta inteira.
var mc: MundoCidade
func _init(mu: Mundo) -> void: mc = mu as MundoCidade; super(mu)
## As ruas já estão no mapa. Falta saber quais se ligam: umas poucas ficam em ilhas, aonde só se chega a pé. Cada esquina recebe o número da sua.
var ilha := PackedInt32Array(); var maior := -1
func _monta() -> void:
	var c := mc.cid; var l := PackedInt32Array(); l.resize(c.nos.size()); l.fill(-1); var n := 0; var mt := 0; var qual := -1
	for i in l.size():
		if l[i] >= 0: continue
		var fila := PackedInt32Array([i]); l[i] = n; var k := 0
		while k < fila.size():
			var x := fila[k]; k += 1
			for j in range(c.viz_ini[x], c.viz_ini[x + 1]):
				var u := c.viz[j]; if c.classe[u] >= Cidade.CORRE: continue
				var y := c.para[u] if c.de[u] == x else c.de[u]; if l[y] < 0: l[y] = n; fila.append(y)
		if k > mt: mt = k; qual = n
		n += 1
	maior = qual; ilha = l
## Esta rua se liga ao resto da cidade?
func liga(t: int) -> bool: return ilha.is_empty() or ilha[mc.cid.de[t]] == maior
## A rua mais perto de um ponto, das que se ligam ao resto da cidade: [trecho, distância, ponto].
func _ligada(p: Vector2) -> Array:
	var c := mc.cid; var r := []; var md := INF
	for t in c.trechos_em(Rect2(p - Vector2.ONE * 500.0, Vector2.ONE * 1000.0)):
		if c.classe[t] >= Cidade.CORRE or not liga(t) or mc.ac.tapadas.has(t): continue
		for k in range(c.ini[t], c.ini[t + 1] - 1): var q := Geometry2D.get_closest_point_to_segment(p, c.vert[k], c.vert[k + 1]); var d := q.distance_squared_to(p); if d < md: md = d; r = [t, d, q]
	return r

## A fila de quem ainda falta olhar, sempre com o mais promissor na frente.
class Fila:
	var k := PackedFloat32Array(); var v := PackedInt32Array()
	func poe(a: float, b: int) -> void:
		var i := k.size(); k.append(a); v.append(b)
		while i > 0:
			var p := (i - 1) >> 1; if k[p] <= a: break
			k[i] = k[p]; v[i] = v[p]; i = p
		k[i] = a; v[i] = b
	func tira() -> int:
		var r := v[0]; var n := k.size() - 1; var a := k[n]; var b := v[n]; k.resize(n); v.resize(n); if n == 0: return r
		var i := 0
		while true:
			var c := i * 2 + 1; if c >= n: break
			if c + 1 < n and k[c + 1] < k[c]: c += 1
			if k[c] >= a: break
			k[i] = k[c]; v[i] = v[c]; i = c
		k[i] = a; v[i] = b; return r

const PESO := [.9, .9, .92, .95, 1.0, 1.05, 1.15, 1.5, 1.8]
## Não se passa por ela: entra num monumento, ou uma das peças de um bairro feito à mão está na faixa.
func _tapada(t: int) -> bool: return mc.ac.tapadas.has(t) or mc.ac.presas.has(t)
## Contra a mão?
func _contra(t: int, volta: bool) -> bool: var m := mc.cid.marca[t]; return not volta if m & Cidade.CONTRA else volta and m & Cidade.MAO != 0
## Para onde a rua aponta numa das pontas, no sentido de quem anda nela.
func _aponta(t: int, volta: bool, chegada: bool) -> Vector2:
	var c := mc.cid; var i := c.ini[t]; var f := c.ini[t + 1] - 1; var fim := chegada != volta; var p := c.vert[f if fim else i]; var q := p; var d := -1 if fim else 1; var j := (f if fim else i) + d
	while j >= i and j <= f:
		q = c.vert[j]; if q.distance_squared_to(p) > 100.0: break
		j += d
	var u := p - q if fim else q - p; return (-u if volta else u).normalized()
## Quantos metros a mais vale uma curva.
static func _curva(a: float) -> float: return 0.0 if a < .5 else (a - .5) * 12.0 + maxf(0.0, a - 2.0) * 95.0
## Até aqui da partida, em metros, a linha segue a rua como ela foi erguida, com o desvio de cada casa; dali em diante basta o risco do mapa, que no minimapa dá no mesmo e sai dez vezes mais depressa.
const PERTO := 900.0
var exata := false; var _de := Vector2.ZERO
func _rua(t: int) -> Acervo.Rua: return mc.ac.rua(t) if exata or mc.cid.meio(t).distance_squared_to(_de) < PERTO * PERTO else mc.ac.risco(t)
func _nivel(o: Vector3) -> float: return mc.acima(o)
func _acha(de: Vector2, para: Vector2, sai: Dictionary, rumo := Vector2.ZERO) -> void: mc.ac.segura(true); _de = de + mc.O; _procura(de, para, sai, rumo); mc.ac.segura(false)
func _procura(de: Vector2, para: Vector2, sai: Dictionary, rumo: Vector2) -> void:
	var c := mc.cid; var a := c.de_kart(de + mc.O, 260.0, mc.ac.tapadas, sai.get("na", 0.0)); var b := c.de_kart(para + mc.O, 260.0, mc.ac.tapadas, sai.get("nb", 0.0)); if a.is_empty() or b.is_empty(): return
	if ilha.size() and ilha[c.de[a[0]]] != ilha[c.de[b[0]]]:      # uma das pontas é ilha: vai até onde a rua chega
		if not liga(a[0]): a = _ligada(de + mc.O)
		if not liga(b[0]): b = _ligada(para + mc.O)
		if a.is_empty() or b.is_empty(): return
	var ta: int = a[0]; var tb: int = b[0]; if ta == tb: sai.rota = _trecho(ta, de, para); return
	var l := _busca(ta, tb, _metros(ta, a[2]), _metros(tb, b[2]), para + mc.O, rumo, false); if l.is_empty(): l = _busca(ta, tb, _metros(ta, a[2]), _metros(tb, b[2]), para + mc.O, rumo, true)
	if l.is_empty(): return
	var p := _meia(ta, de, _ponta(l[0], true), true)
	for i in range(1, l.size() - 1): p.append_array(_fita(l[i] >> 1, l[i] & 1 == 0))
	p.append_array(_meia(tb, para, _ponta(l[-1], false), false)); sai.rota = _regua(p)
## Os trechos do caminho, na ordem: o número de cada um vezes dois, mais um se é percorrido ao contrário do mapa. solto: sem caminho pela mão certa, aceita um pedaço na contramão.
func _busca(ta: int, tb: int, sa: float, sb: float, alvo: Vector2, rumo: Vector2, solto: bool) -> Array[int]:
	var c := mc.cid; var l: Array[int] = []
	var fila := Fila.new(); var custo := {}; var pai := {}; var feito := {}
	for volta: bool in [false, true]:
		var id := ta * 2 + int(volta); var s := (sa if volta else c.comp[ta] - sa) + (60.0 if _contra(ta, volta) else 0.0); if rumo != Vector2.ZERO and _aponta(ta, volta, true).dot(rumo) < 0.0: s += 45.0
		custo[id] = s; pai[id] = -1; fila.poe(s + c.nos[c.de[ta] if volta else c.para[ta]].distance_to(alvo) * .9, id)
	var achou := -1
	while fila.k.size():
		var x := fila.tira(); if feito.has(x): continue
		feito[x] = true; var t := x >> 1; if t == tb: achou = x; break
		var volta := x & 1 == 1; var no := c.de[t] if volta else c.para[t]; var d := _aponta(t, volta, true); var g: float = custo[x]; var so := true
		for k in range(c.viz_ini[no], c.viz_ini[no + 1]):
			var u := c.viz[k]; if u == t or c.classe[u] >= Cidade.CORRE or c.de[u] == c.para[u] or (u != tb and _tapada(u)): continue
			var v2 := c.de[u] != no; var ct := _contra(u, v2); if ct and u != tb and not solto: continue
			so = false; var y := u * 2 + int(v2); if feito.has(y): continue
			var s := g + _curva(absf(d.angle_to(_aponta(u, v2, false)))); if u == tb: s += (c.comp[u] - sb if v2 else sb) + (60.0 if ct else 0.0)
			else: s += c.comp[u] * PESO[c.classe[u]] * (4.0 if ct else 1.0)
			if s < custo.get(y, INF): custo[y] = s; pai[y] = x; fila.poe(s + (0.0 if u == tb else c.nos[c.de[u] if v2 else c.para[u]].distance_to(alvo) * .9), y)
		if so and not _contra(t, not volta): var y := t * 2 + int(not volta); var s := g + 250.0 + c.comp[t]; if s < custo.get(y, INF): custo[y] = s; pai[y] = x; feito.erase(y); fila.poe(s + c.nos[c.para[t] if volta else c.de[t]].distance_to(alvo) * .9, y)      # rua sem saída: volta por onde veio
	while achou >= 0: l.append(achou); achou = pai[achou]
	l.reverse(); return l
func _ponta(x: int, chegada: bool) -> Vector2: var t := x >> 1; return mc.cid.nos[mc.cid.para[t] if (x & 1 == 0) == chegada else mc.cid.de[t]] - mc.O
## A que distância do começo da rua fica um ponto dela.
func _metros(t: int, p: Vector2) -> float:
	var c := mc.cid; var s := 0.0; var md := INF; var r := 0.0
	for k in range(c.ini[t], c.ini[t + 1] - 1):
		var q := Geometry2D.get_closest_point_to_segment(p, c.vert[k], c.vert[k + 1]); var d := q.distance_squared_to(p); if d < md: md = d; r = s + c.vert[k].distance_to(q)
		s += c.vert[k].distance_to(c.vert[k + 1])
	return r
## A faixa da direita de um trecho inteiro, no sentido do mapa (ida) ou no contrário.
func _fita(t: int, ida: bool) -> PackedVector2Array:
	var q := PackedVector2Array(); var c := mc.cid; var r := _rua(t); var unica := c.marca[t] & (Cidade.MAO | Cidade.CONTRA) != 0
	for i in r.n: var j := i if ida else r.n - 1 - i; var lat := 0.0 if unica else r.faixa(j) * (1.0 if ida else -1.0); q.append(r.C[j] + r.NR[j] * lat)
	return q
## Do ponto em que se está até a esquina, ou da esquina até o ponto de chegada.
func _meia(t: int, o: Vector2, esquina: Vector2, saindo: bool) -> PackedVector2Array:
	var r := _rua(t); var mi := 0; var md := INF; for i in r.n: var d := r.C[i].distance_squared_to(o); if d < md: md = d; mi = i
	var ini := r.C[0].distance_squared_to(esquina) < r.C[r.n - 1].distance_squared_to(esquina); var q := PackedVector2Array(); var l := range(mi, -1, -1) if ini else range(mi, r.n); var s := -1.0 if ini else 1.0
	for i: int in l: q.append(r.C[i] + r.NR[i] * s * r.faixa(i))
	if not saindo:
		q = PackedVector2Array(); l.reverse(); for i: int in l: q.append(r.C[i] - r.NR[i] * s * r.faixa(i))
	return q
func _trecho(t: int, de: Vector2, para: Vector2) -> PackedVector2Array:
	var r := _rua(t); var a := 0; var b := 0; var ma := INF; var mb := INF
	for i in r.n: var d := r.C[i].distance_squared_to(de); var e := r.C[i].distance_squared_to(para); if d < ma: ma = d; a = i
	for i in r.n: var e := r.C[i].distance_squared_to(para); if e < mb: mb = e; b = i
	var q := PackedVector2Array(); var s := 1.0 if b >= a else -1.0; for i in range(a, b + int(s), int(s)): q.append(r.C[i] + r.NR[i] * s * r.faixa(i))
	return _regua(q)
## Um ponto a cada dois metros, com as esquinas arredondadas.
static func _regua(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() < 2: return p
	var r := PackedVector2Array([p[0]]); var falta := CEL
	for k in p.size() - 1:
		var d := p[k].distance_to(p[k + 1]); var t := falta
		while t <= d: r.append(p[k].lerp(p[k + 1], t / d)); t += CEL
		falta = t - d
	for v in 3:
		var n := r.duplicate(); for k in range(1, r.size() - 1): var b := mini(2, mini(k, r.size() - 1 - k)); n[k] = (r[k - b] + r[k + b] + r[k]) / 3.0
		r = n
	return r
