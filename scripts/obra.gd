class_name Obra extends RefCounted
## Ergue, na hora, qualquer rua do Recife e de Olinda: recebe a volta escolhida por Tracado e devolve os mesmos dados de dados/pista_*.json e um cenário com as mesmas peças das outras pistas.
## Contorno e altura dos prédios, árvores, água e relevo vêm de dados/cidade.bin. Cor, janela, portão e letreiro são inventados (Fachadas), sempre iguais para a mesma casa.
## A conta roda fora da linha principal, repartida entre os núcleos. A principal só entrega as malhas à placa de vídeo, um pouco por quadro: entrega().
const CALC := 2.2                 # calçada de cada lado da pista
const LAT := CALC + .12
const R1 := 118.0                 # até aqui, a contar do eixo: chão, ruas e casas completas
const CT := 16.0                  # malha do chão
const BL := 6                     # células de chão por bloco
const LR := [14.0, 12.0, 11.0, 9.0, 7.0, 6.5, 7.0, 7.0, 5.0, 4.5, 2.2, 2.0, 1.6, 2.5, 2.0, 6.0]      # largura das ruas vizinhas, por classe (Cidade: textos.classes). A última é o calçadão colado numa avenida: calçada larga, e não rua
class Casa:
	var p: PackedVector2Array; var h := 3.4; var tipo := 0; var id := 0; var c := Vector2.ZERO; var a := 0.0; var d := 0.0; var i := 0; var y := 0.0; var yb := 0.0
	var est := "centro"; var nf := 1; var cp := Color.WHITE; var cd := Color.WHITE; var ce := Color.WHITE; var ct := Color.WHITE; var telha := true; var loja := false; var vao := INF; var zona := 0; var marco := -1
## Um ponto famoso, com o modelo feito para as pistas prontas.
class Marco:
	var id := ""; var nome := ""; var texto := ""; var c := Vector2.ZERO; var ps: Array = []; var cx := Rect2(); var alto := 0.0; var raio := 0.0; var g := Rect2(); var gw := 0; var gh := 0; var v: Array = []; var y := 0.0; var fora := false; var d := INF; var foi := 0.0
	func muda(m: Vector2) -> void: c += m; cx.position += m; for p: PackedVector2Array in ps: for i in p.size(): p[i] += m
	## Em volta dele o terreno acompanha o da pista de onde o modelo veio, e nos últimos oito metros volta ao do mapa.
	func chao(x: float, z: float, h: float) -> float:
		var a := (x - c.x - g.position.x) / 4.0; var b := (z - c.y - g.position.y) / 4.0; if a <= 0.0 or b <= 0.0 or a >= gw - 1 or b >= gh - 1: return h
		return lerpf(h, meu_chao(a, b) + y, smoothstep(0.0, 2.0, minf(minf(a, b), minf(gw - 1 - a, gh - 1 - b))))
	func meu_chao(a: float, b: float) -> float: var i := clampi(int(a), 0, gw - 2); var j := clampi(int(b), 0, gh - 2); var k := j * gw + i; return lerpf(lerpf(v[k], v[k + 1], a - i), lerpf(v[k + gw], v[k + gw + 1], a - i), b - j)
var marcos: Array[Marco] = []; var _pm := {}      # célula de 64 m -> os marcos que mexem no terreno dali
var c: Cidade; var trac: Tracado
var receita := {}; var J := {}
var erro := ""; var pronto := false; var andamento := 0.0; var etapa := "Abrindo o mapa"
var O := Vector2.ZERO             # centro da volta, em metros da cidade: aqui dentro tudo é contado a partir dele
var n := 0; var L := 0.0
var C := PackedVector2Array(); var D := PackedVector2Array(); var NR := PackedVector2Array(); var hw := PackedFloat32Array(); var yt := PackedFloat32Array(); var kk := PackedFloat32Array()
var nap := PackedByteArray(); var mu := PackedByteArray(); var nome := PackedInt32Array(); var arco := PackedInt32Array()
var casas: Array[Casa] = []; var longe: Array[Casa] = []; var vias: Array = []; var chaos: Array = []; var aguas: Array = []
var prontos: Array[Molde] = []
var base := 0.0                   # o ponto mais baixo em volta fica logo acima do nível da água
var longe_r := 700.0; var muitas := true; var velho := false; var morro := false
var tempos := {}
var aberta := false; var il := 0; var ic := 0      # de ponta a ponta: a fita tem começo e fim, com a largada e a chegada nestes índices
const ANTES := 46.0; const DEPOIS := 62.0          # metros de pista antes da largada, para a grade, e depois da chegada, para frear
var _linha_propria: Thread; var _t0 := 0

# ---------------------------------------------------------------- começo, fila de trabalho e entrega
## Chame na linha principal. receita: {arcos, nome (índice da rua escolhida), semente}.
static func comeca(r: Dictionary) -> Obra:
	var o := Obra.new(); o.receita = r; Fachadas.prepara_letras(); Fachadas.letra(String(r.get("titulo", "")).to_upper()); Fachadas.letra("LARGADA"); Fachadas.letra("CHEGADA"); for q in "0123456789%": Fachadas.letra(q)
	o.longe_r = r.get("longe", 700.0 if Jogo.avancado() else 420.0); o.muitas = Jogo.avancado(); o._linha_propria = Thread.new(); o._linha_propria.start(o._conta); return o
func espera() -> void:
	if _linha_propria and _linha_propria.is_started(): _linha_propria.wait_to_finish()
	_linha_propria = null
## Desiste no meio: quem está trabalhando acaba a peça que tem na mão e para.
var _desiste := false
func larga() -> void: _desiste = true; espera()
func _marca(q: String) -> void: var t := Time.get_ticks_msec(); tempos[q] = t - _t0; _t0 = t
static var baralho := false      # só nos testes: cada aparelho acaba as tarefas numa ordem, e a rua tem de sair a mesma
var _fila: Array = []; var _prox := 0; var _feitas := 0; var _trava := Mutex.new(); var _de := 0.0; var _ate := 1.0
func _roda(l: Array, ate: float) -> void:
	if l.is_empty(): andamento = ate; return
	if baralho: l.shuffle()
	_fila = l; _prox = 0; _feitas = 0; _de = andamento; _ate = ate; var ts: Array[Thread] = []
	for k in clampi(OS.get_processor_count() - 2, 0, 6): var t := Thread.new(); t.start(_operario); ts.append(t)
	_operario()
	for t in ts: t.wait_to_finish()
	andamento = ate; _fila = []
func _operario() -> void:
	while not _desiste:
		_trava.lock(); var i := _prox; _prox += 1; _trava.unlock()
		if i >= _fila.size(): return
		_fila[i].call(); _trava.lock(); _feitas += 1; andamento = lerpf(_de, _ate, float(_feitas) / _fila.size()); _trava.unlock()
func guarda(m: Molde) -> void:
	if m.sacos.is_empty(): return
	_trava.lock(); prontos.append(m); _trava.unlock()
func _conta() -> void:
	_t0 = Time.get_ticks_msec(); c = Cidade.eu()
	if c == null: erro = "sem mapa"; return
	_marca("mapa"); trac = Tracado.new(c); etapa = "Desenhando a volta"; andamento = .05; _eixo(); _indexa(); _marca("eixo")
	etapa = "Juntando as quadras"; _junta(); _marca("quadras"); if _desiste: erro = "largada no meio"; return
	_acha_altas(); _centra(); _indexa(); _perfil(); _assenta_marcos(); _marca("centro")
	etapa = "Assentando o chão"; _vizinhas(); var q := Quarteirao.new(self); q.prepara(); _marca("frentes")
	var t := []; for r in altas + meus_altos: t.append(_viaduto.bind(r, q))
	for r in altas_longe: t.append(_viaduto.bind(r, null))
	for k: Vector2i in _blocos(): t.append(_bloco.bind(k))
	if not velho: _verdes(q)
	for i in range(0, n, 48): t.append(_fitas.bind(i, mini(i + 48, n - 1 if aberta else n)))
	t.append(_cais); t.append(_pontes); t.append(_racing); t.append(_sombras); t.append(_itens); _roda(t, .45); _marca("chão"); if _desiste: erro = "largada no meio"; return
	etapa = "Erguendo as casas"; _roda(q.tarefas(), .98); _marca("casas"); if _desiste: erro = "largada no meio"; return
	q.fecha(); _fecha(); _marca("dados"); andamento = 1.0; pronto = true
## Na linha principal, a cada quadro: entrega as malhas prontas à placa de vídeo por alguns milésimos. Devolve true quando não falta mais nada.
var pecas: Array = []; var _pos := 0; var _nos: Array = []
func parte() -> float: return float(_pos) / maxi(1, _nos.size()) if _nos.size() else 0.0
func entrega(ms := 6.0) -> bool:
	if not pronto: return false
	if _nos.is_empty():
		for m in prontos: for k: String in m.sacos: _nos.append([k, m.sacos[k]])
		prontos = []; espera()
	var t := Time.get_ticks_usec()
	while _pos < _nos.size():
		var e: Array = _nos[_pos]; _nos[_pos] = []; _pos += 1; var a := ArrayMesh.new()
		for mat: String in e[1]:
			var s: Molde.Saco = e[1][mat]; if s.i.is_empty(): continue
			a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays()); var b := Visual.material(mat); a.surface_set_material(a.get_surface_count() - 1, b); if b and b.resource_name == "": b.resource_name = mat
		if a.get_surface_count(): pecas.append([e[0], a])
		if (Time.get_ticks_usec() - t) / 1000.0 > ms: return false
	for m in marcos:      # os modelos prontos, um por quadro
		if m.fora or _cenas.has(m.id): continue
		_cenas[m.id] = load("res://modelos/marcos/%s.glb" % m.id); if ms < 500.0: return false
	return true
var _cenas := {}
## O cenário montado. As malhas ficam guardadas aqui: recomeçar a corrida não ergue a rua de novo.
func cenario() -> Node3D:
	var r := Node3D.new(); r.name = "Cenario"
	for e in pecas: var o := MeshInstance3D.new(); o.mesh = e[1]; o.name = e[0]; r.add_child(o)
	for m in marcos:
		if m.fora or _cenas.get(m.id) == null: continue
		var o: Node3D = _cenas[m.id].instantiate(); o.name = "marco_" + m.id; o.position = Vector3(m.c.x, m.y, m.c.y); r.add_child(o); Visual.veste(o)
	return r

# ---------------------------------------------------------------- eixo da pista
static func caixa(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p: r = r.expand(v)
	return r
static func ret(r: Rect2) -> PackedVector2Array: return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
## Índice dentro da fita: a volta fechada continua no começo; a aberta para na ponta.
func vz(i: int) -> int: return clampi(i, 0, n - 1) if aberta else posmod(i, n)
func _roda_lista(a: Variant, k: int) -> Variant: var b = a.slice(k); b.append_array(a.slice(0, k)); return b
func _eixo() -> void:
	var f := trac.fita(receita.arcos); C = f.C; n = f.n; L = f.L; aberta = f.aberta; hw = f.w; arco = f.arco; nap = f.ponte; mu = f.mu; nome = f.nome
	if not aberta:
		var cv := PackedFloat32Array(); cv.resize(n)
		for i in n: cv[i] = absf((C[i] - C[i - 1]).angle_to(C[(i + 1) % n] - C[i]))
		var tapa := _tapados()
		var melhor := INF; var k0 := 0; var meu := int(receita.get("nome", -1))      # a largada fica na rua escolhida, no pedaço mais reto dela
		for i in n:
			var s := 0.0
			for j in range(-20, 27): s += cv[posmod(i + j, n)]
			if f.nome[i] != meu: s += 3.0
			if f.ponte[i]: s += 1.5
			if tapa.has(i): s += 2.0
			if s < melhor - .002: melhor = s; k0 = i
		C = _roda_lista(C, k0); hw = _roda_lista(hw, k0); arco = _roda_lista(arco, k0); nap = _roda_lista(nap, k0); mu = _roda_lista(mu, k0); nome = _roda_lista(nome, k0)
	var b := caixa(C); O = b.get_center().round()
	for i in n: C[i] -= O; hw[i] *= .5
	_dirs()
## Pontos da volta que ficam em cima de uma rampa ou embaixo de um viaduto: a largada, que tem um pórtico de oito metros, procura outro lugar. Aqui a fita ainda está em metros da cidade.
func _tapados() -> Dictionary:
	var s := {}; var g := {}
	for i in n:
		if c.sobe(arco[i] >> 1): s[i] = true
		g.get_or_add(Vector2i((C[i] / 32.0).floor()), []).append(i)
	for t in c.trechos_em(caixa(C).grow(24.0)):
		if not c.sobe(t) or c.tocos.has(t): continue
		var l := c.linha(t); var de := 0.0
		for j in range(1, l.size()):
			var d := l[j].distance_to(l[j - 1]); var q := ceili(d / 8.0)
			for k in q + 1:
				var p := l[j - 1].lerp(l[j], float(k) / maxi(q, 1)); if c.altura_de(t, (de + d * k / maxi(q, 1)) / maxf(c.comp[t], 1.0)) < .35: continue
				var v := Vector2i((p / 32.0).floor())
				for x in range(-1, 2): for z in range(-1, 2): for i: int in g.get(v + Vector2i(x, z), []): if C[i].distance_squared_to(p) < 484.0: s[i] = true
			de += d
	return s
func _dirs() -> void:
	D.resize(n); NR.resize(n)
	for i in n: D[i] = (C[vz(i + 1)] - C[vz(i - 1)]).normalized(); NR[i] = Vector2(-D[i].y, D[i].x)
	if aberta: il = clampi(roundi(ANTES / L * (n - 1)), 1, n - 2); ic = clampi(roundi((L - DEPOIS) / L * (n - 1)), 1, n - 2)
## Índice do ponto da pista mais perto de cada nó de uma malha de 4 m: responde em poucos passos a que distância do eixo fica qualquer coisa.
const GR := 4.0; const RG := 30.0
var _gx := 0.0; var _gz := 0.0; var _gw := 0; var _gh := 0; var _gi := PackedInt32Array()
func _indexa() -> void:
	var b := caixa(C).grow(RG + 8.0); _gx = floorf(b.position.x / GR) * GR; _gz = floorf(b.position.y / GR) * GR; _gw = ceili(b.size.x / GR) + 2; _gh = ceili(b.size.y / GR) + 2; var gi := PackedInt32Array(); gi.resize(_gw * _gh); gi.fill(-1); var md := PackedFloat32Array(); md.resize(_gw * _gh); md.fill(INF)
	for i in n:
		var p := C[i]; var x0 := ceili((p.x - RG - _gx) / GR); var x1 := floori((p.x + RG - _gx) / GR)
		for z in range(ceili((p.y - RG - _gz) / GR), floori((p.y + RG - _gz) / GR) + 1):
			var dz := _gz + z * GR - p.y; dz *= dz; var k := z * _gw + x0
			for x in range(x0, x1 + 1):
				var dx := _gx + x * GR - p.x; var d := dx * dx + dz
				if d < md[k]: md[k] = d; gi[k] = i
				k += 1
	_gi = gi
func perto(p: Vector2) -> Vector2:      # (distância ao eixo, índice)
	var x := roundi((p.x - _gx) / GR); var z := roundi((p.y - _gz) / GR); var i := -1; var md := INF; var mi := 0
	if x >= 0 and z >= 0 and x < _gw and z < _gh: i = _gi[z * _gw + x]
	if i < 0:
		for k in range(0, n, 6):
			var d := C[k].distance_squared_to(p)
			if d < md: md = d; mi = k
		i = mi; md = INF
	for k in range(i - 3, i + 4):
		var j := clampi(k, 0, n - 1) if aberta else posmod(k, n); var d := C[j].distance_squared_to(p)
		if d < md: md = d; mi = j
	return Vector2(sqrt(md), mi)
func lado(p: Vector2, i: int) -> float: return (p - C[i]).dot(NR[i])
func na_pista(p: Vector2, folga: float) -> bool: var q := perto(p); return q.x < hw[int(q.y)] + CALC + folga
func borda(i: int, lat: float) -> Vector2:
	var j := vz(i); return C[j] + NR[j] * lat if j == i or not aberta else C[j] + NR[j] * lat + D[j] * (i - j) * 2.0      # além da ponta, a fita aberta segue reta
## Faixa da pista entre dois índices, com a largura pedida além da borda (contorno simples).
func faixa(i0: int, i1: int, fora: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(i0, i1 + 1): p.append(borda(i, -(hw[vz(i)] + fora)))
	for i in range(i1, i0 - 1, -1): p.append(borda(i, hw[vz(i)] + fora))
	return p
## Pedaços seguidos da pista que passam a menos de r do ponto: [[início, fim]...]
func trechos_perto(p: Vector2, r: float) -> Array:
	var s := []; var r2 := r * r; var a := -1
	for i in n:
		if C[i].distance_squared_to(p) < r2:
			if a < 0: a = i
		elif a >= 0: s.append([a, i - 1]); a = -1
	if a >= 0: s.append([a, n - 1])
	if not aberta and s.size() > 1 and s[0][0] == 0 and s[-1][1] == n - 1: s[0][0] = s[-1][0] - n; s.pop_back()
	return s

# ---------------------------------------------------------------- o que o mapa tem em volta
static func area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i - 1].cross(p[i])
	return absf(s) * .5
static func meio(p: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for v in p: s += v
	return s / maxf(p.size(), 1.0)
func _junta() -> void:
	var b := caixa(C); b.position += O; var g := b.grow(longe_r); var t := []; morro = false; var hs := []
	for i in range(0, n, 20): hs.append(c.altura(C[i].x + O.x, C[i].y + O.y))
	morro = hs.max() > 14.0; base = INF; var gb := b.grow(700.0)      # sempre o mesmo raio: em rede, a rua tem de sair na mesma altura no celular e no computador
	for x in range(int(gb.position.x), int(gb.end.x), 40): for z in range(int(gb.position.y), int(gb.end.y), 40): base = minf(base, c.altura(x, z))
	base -= .9
	_acha_marcos()
	for x in range(floori(g.position.x / c.tam), floori(g.end.x / c.tam) + 1): for z in range(floori(g.position.y / c.tam), floori(g.end.y / c.tam) + 1): _quadras[Vector2i(x, z)] = []; t.append(_junta_quadra.bind(Vector2i(x, z)))
	for q: Vector2i in _quadras:
		if not _costas.has(q.y): _costas[q.y] = c.costa(q.y)
		if not mar: mar = _ve_mar(q, b.grow(260.0))
	_roda(t, .15)
	# cada núcleo acaba na sua hora: junta-se sempre na mesma ordem, para a rua sair igual em todos os aparelhos da sala
	for q: Array in _quadras.values():
		casas.append_array(q[0]); longe.append_array(q[1]); chaos.append_array(q[2]); aguas.append_array(q[3]); areias.append_array(q[4]); for k: Vector2i in q[5]: cobre[k] = cobre.get(k, 0.0) + q[5][k]
	for i in marcos.size():
		for p: PackedVector2Array in marcos[i].ps: var o := Casa.new(); o.p = p; o.h = marcos[i].alto; o.tipo = 9; o.marco = i; o.id = 2000000 + i * 10 + marcos[i].ps.find(p); _mede(o); marcos[i].d = minf(marcos[i].d, o.d); if o.d < R1: casas.append(o)
	_quadras.clear(); var ordem := func(x: Casa, y: Casa) -> bool: return x.id < y.id or x.id == y.id and (x.c.x < y.c.x or x.c.x == y.c.x and x.c.y < y.c.y)
	casas.sort_custom(ordem); longe.sort_custom(ordem)
var _quadras := {}; var areias := []; var cobre := {}      # areia [contorno, caixa]; metros quadrados de casa em cada célula de 64 m
var mar := false; var _costas := {}      # linha de quadras do mapa -> onde a terra acaba (Cidade.costa)
## A volta passa perto do mar? Nesse caso, a água da rua ganha a cor e as ondas dele.
func _ve_mar(q: Vector2i, b: Rect2) -> bool:
	var r := Rect2(Vector2(q) * c.tam, Vector2.ONE * c.tam); if q.x < _costas[q.y] or not r.intersects(b): return false
	if q.x > _costas[q.y]: return true
	for e: Array in c.chao(q): if e[0] == "agua" and caixa(e[1]).end.x > r.end.x - 2.0 and caixa(e[1]).intersects(b): return true
	return false
## Os pontos famosos que aparecem daqui, na ordem do arquivo.
func _acha_marcos() -> void:
	for id: String in c.marcos:
		var e: Dictionary = c.marcos[id]; var m := Marco.new(); m.c = Vector2(e.x, e.z) - O; m.raio = e.raio; if perto(m.c).x - m.raio > minf(longe_r, 700.0): continue
		m.id = id; m.nome = e.nome if e.nome else ""; m.texto = e.texto if e.texto else ""; m.alto = e.alto; m.cx = Rect2(m.c, Vector2.ZERO)
		for q: Array in e.get("p", []):
			var p := PackedVector2Array(); for i in range(0, q.size(), 2): p.append(m.c + Vector2(q[i], q[i + 1]))
			if not Geometry2D.is_polygon_clockwise(p): p.reverse()
			m.ps.append(p); m.cx = m.cx.merge(caixa(p))
		if e.has("grade"): m.g = Rect2(e.grade[0], e.grade[1], 0, 0); m.gw = int(e.grade[2]); m.gh = int(e.grade[3]); m.v = e.chao
		marcos.append(m)
## A casa do mapa que está no lugar de um marco sai; a que só encosta nele é aparada.
func _no_marco(o: Casa) -> bool:
	var cx := caixa(o.p)
	for m in marcos:
		if not m.cx.grow(1.0).intersects(cx): continue
		for p: PackedVector2Array in m.ps:
			var a := 0.0; for q in Geometry2D.intersect_polygons(o.p, p): a += area(q)
			if a < .5: continue
			if a > .22 * area(o.p) or Geometry2D.is_point_in_polygon(meio(o.p), p): return true
			var melhor := PackedVector2Array(); for q: PackedVector2Array in tira(o.p, p): if area(q) > area(melhor): melhor = q
			if area(melhor) < 15.0: return true
			o.p = melhor
	return false
## Área, meio e distância da casa até a pista.
func _mede(o: Casa) -> void:
	o.c = meio(o.p); o.a = area(o.p); var v := perto(o.c); o.i = int(v.y); o.d = v.x; var r := 0.0
	for w in o.p: r = maxf(r, w.distance_to(o.c))
	if v.x - r >= R1:
		if v.x - r > longe_r: o.d = INF
		return
	o.d = INF; var m := o.p.size()
	for i in m:
		var w := perto((o.p[i] + o.p[(i + 1) % m]) * .5); var z := Geometry2D.get_closest_point_to_segment(C[int(w.y)], o.p[i], o.p[(i + 1) % m]).distance_to(C[int(w.y)])
		if z < o.d: o.d = z; o.i = int(w.y)
	if Geometry2D.is_point_in_polygon(C[o.i], o.p): o.d = 0.0
## Um marco não se apara: se a rua alargada encosta nele, ele recua inteiro. Mais de oito metros já seria outro lugar: aí não aparece.
func _recua_marcos() -> void:
	for m in marcos:
		if m.d > 30.0 or m.ps.is_empty(): continue
		var foi := Vector2.ZERO
		for vez in 6:
			var pior := .02; var para := Vector2.ZERO
			for p: PackedVector2Array in m.ps:
				for i in p.size():
					var a := p[i]; var b := p[(i + 1) % p.size()]; var q := ceili(a.distance_to(b) / 1.5) + 1
					for j in q: var w := a.lerp(b, float(j) / q); var z := perto(w); var falta := hw[int(z.y)] + CALC + .45 - z.x; if falta > pior: pior = falta; para = (w - C[int(z.y)]).normalized() * falta
				for s: Array in trechos_perto(m.c, m.raio + 12.0): for i in range(s[0], s[1] + 1): if Geometry2D.is_point_in_polygon(C[vz(i)], p): pior = 99.0
			if pior > 90.0: foi = Vector2(99, 0); break
			if para == Vector2.ZERO: break
			m.muda(para); foi += para
		m.foi = foi.length(); m.fora = m.foi > 8.0
## Depois do perfil da pista: a altura em que cada um assenta e o terreno em volta dele.
func _assenta_marcos() -> void:
	for m in marcos:
		if m.fora or m.gw == 0: continue
		var l := []; var tudo := 0.0; var longe_ := m.d > R1
		for j in m.gh: for i in m.gw:
			var x := m.c.x + m.g.position.x + i * 4.0; var z := m.c.y + m.g.position.y + j * 4.0; var h := _alt_longe(x, z) - .12 if longe_ else H(x, z); var w := 1.0 if longe_ else 1.0 / (3.0 + maxf(perto(Vector2(x, z)).x - 8.0, 0.0)); l.append([h - m.v[j * m.gw + i], w]); tudo += w
		l.sort_custom(func(a, b): return a[0] < b[0]); var s := 0.0
		for e: Array in l: s += e[1]; if s >= tudo * .5: m.y = e[0]; break
	for m in marcos:
		if m.fora or m.gw == 0 or m.d > R1: continue
		var a := ((m.c + m.g.position) / 64.0).floor(); var b := ((m.c + m.g.position + Vector2(m.gw, m.gh) * 4.0) / 64.0).floor()
		for x in range(int(a.x), int(b.x) + 1): for z in range(int(a.y), int(b.y) + 1): _pm.get_or_add(Vector2i(x, z), []).append(m)
func _alt_longe(x: float, z: float) -> float:
	var k := Vector2(floorf(x / 64.0), floorf(z / 64.0)) * 64.0; return _plano([k.x, k.y, 64.0, alt(k.x, k.y), alt(k.x + 64.0, k.y), alt(k.x, k.y + 64.0), alt(k.x + 64.0, k.y + 64.0)], Vector2(x, z))
func _junta_quadra(q: Vector2i) -> void:
	var cs: Array[Casa] = []; var lg: Array[Casa] = []; var ch := []; var ag := []; var ar := []; var cob := {}; var quadro := Rect2(Vector2(q) * c.tam - O, Vector2.ONE * c.tam); var perto_ := quadro.grow(R1 + 30.0).intersects(caixa(C))
	for e: Array in c.predios(q):
		var o := Casa.new(); o.p = e[0]; o.h = e[1]; o.tipo = e[2]; o.id = absi(hash([q.x, q.y, e[3]])) % 1000003
		for i in o.p.size(): o.p[i] -= O
		if marcos.size() and _no_marco(o): continue
		var k64 := Vector2i((meio(o.p) / 64.0).floor()); _mede(o); cob[k64] = cob.get(k64, 0.0) + o.a
		if o.d > longe_r: continue
		if o.d < R1: cs.append(o)
		elif o.a >= (38.0 if morro and o.d < 420.0 else (55.0 if muitas else 95.0) if o.d < R1 + 350.0 else 190.0 if muitas else 330.0): lg.append(o)
	for e: Array in c.chao(q):
		var p: PackedVector2Array = e[1]
		for i in p.size(): p[i] -= O
		if e[0] == "agua": ag.append(p)
		elif e[0] == "areia": ar.append([p, caixa(p)])
		if perto_: ch.append([e[0], p, caixa(p)])
	if q.x > _costas[q.y] and not c.tem_quadra(q): ag.append(ret(quadro))
	_trava.lock(); _quadras[q] = [cs, lg, ch, ag, ar, cob]; _trava.unlock()
## Arestas das casas num índice de células de 8 m, para medir o que está livre de cada lado da rua.
var _ar := {}
func _arestas() -> void:
	_ar = {}
	for k in casas.size():
		var o := casas[k]; if o.d > 48.0: continue
		var m := o.p.size()
		for i in m:
			var a := o.p[i]; var b := o.p[(i + 1) % m]; var q := ceili(a.distance_to(b) / 5.0) + 1; var ult := Vector2i(1 << 30, 0)
			for j in q + 1:
				var w := Vector2i((a.lerp(b, float(j) / q) / 8.0).floor())
				if w != ult: ult = w; _ar.get_or_add(w, []).append([a, b, k])
## Distância até a primeira parede numa direção: [metros, casa], ou [r, -1].
func raio(o: Vector2, v: Vector2, r: float) -> Array:
	var m := r; var q := -1; var ja := {}; var s := 0.0
	while s < r + 4.0:
		var w := Vector2i(((o + v * s) / 8.0).floor()); s += 4.0
		for dx in range(-1, 2): for dz in range(-1, 2):
			var k := w + Vector2i(dx, dz)
			if ja.has(k): continue
			ja[k] = true
			for e: Array in _ar.get(k, []):
				var f: Vector2 = e[1] - e[0]; var den := v.cross(f); if absf(den) < 1e-5: continue
				var z: Vector2 = e[0] - o; var t := z.cross(f) / den; var u := z.cross(v) / den
				if t > 0.0 and t < m and u >= 0.0 and u <= 1.0: m = t; q = e[2]
		if q >= 0 and s > m + 8.0: break
	return [m, q]
func livre(p: Vector2, r: float) -> bool:
	var a := Vector2i(((p - Vector2.ONE * r) / 8.0).floor()); var b := Vector2i(((p + Vector2.ONE * r) / 8.0).floor()); var ks := {}
	for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1):
		for e: Array in _ar.get(Vector2i(x, z), []):
			if Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < r: return false
			ks[e[2]] = true
	for k: int in ks: if Geometry2D.is_point_in_polygon(p, casas[k].p): return false
	return true
## Põe a pista no meio do vão que existe entre as casas e acerta a largura ao que cabe. O que ainda sobrar dentro dela é aparado.
func _centra() -> void:
	_arestas(); _poe_rampas(); var e := PackedFloat32Array(); var d := PackedFloat32Array(); e.resize(n); d.resize(n)
	for i in n: e[i] = raio(C[i], -NR[i], 16.0)[0]; d[i] = raio(C[i], NR[i], 16.0)[0]
	var sh := PackedFloat32Array(); sh.resize(n); var e2 := _menor(e, 3, aberta); var d2 := _menor(d, 3, aberta)
	for i in n: var falta := hw[i] + CALC + .5 - minf(e2[i], d2[i]); sh[i] = clampf((d2[i] - e2[i]) * .5, -3.2, 3.2) * clampf(falta / 1.5, 0.0, 1.0)
	sh = Tracado.borra(_maior_modulo(sh, 2, aberta), 7.0, aberta); var W := PackedFloat32Array(); W.resize(n)
	for i in n: C[i] += NR[i] * sh[i]; var vao := e2[i] + d2[i]; W[i] = clampf(vao * .5 - CALC - .2, 4.1, hw[i])
	W = Tracado.borra(_menor(W, 3, aberta), 5.0, aberta)
	for i in n: hw[i] = minf(hw[i], W[i])
	var q := Tracado.anel(C, Tracado.PASSO, aberta); var nn: int = q[0].size(); var ix: PackedInt32Array = q[1]; L = q[2]; var h2 := PackedFloat32Array(); var a2 := PackedInt32Array(); var p2 := PackedByteArray(); var m2 := PackedByteArray(); var n2 := PackedInt32Array()
	for i in nn: var j := ix[i]; h2.append(hw[j]); a2.append(arco[j]); p2.append(nap[j]); m2.append(mu[j]); n2.append(nome[j])
	var esc := float(nn) / n      # a volta tem outro número de pontos: quem apontava para um deles acompanha
	for o in casas + longe: o.i = mini(int(o.i * esc), nn - 1)
	C = q[0]; n = nn; hw = h2; arco = a2; nap = p2; mu = m2; nome = n2; _dirs(); _indexa(); _recua_marcos(); var boas: Array[Casa] = []
	for o in casas:
		if o.tipo == 9:
			if not marcos[o.marco].fora: _mede(o); boas.append(o)
			continue
		if o.d < 24.0:
			o.d = INF; var m := o.p.size()
			for i in m:
				var w := perto((o.p[i] + o.p[(i + 1) % m]) * .5)
				for t: float in [0.0, .25, .5, .75]: var z := perto(o.p[i].lerp(o.p[(i + 1) % m], t)); if z.x - hw[int(z.y)] < w.x - hw[int(w.y)]: w = z
				if w.x < o.d: o.d = w.x; o.i = int(w.y)
			if o.d < hw[o.i] + CALC + .45 or Geometry2D.is_point_in_polygon(C[o.i], o.p):
				var r := 0.0
				for v in o.p: r = maxf(r, v.distance_to(o.c))
				var g: Array = [o.p]
				for s: Array in trechos_perto(o.c, r + 16.0):
					var nv := []
					for h: PackedVector2Array in g: nv.append_array(tira(h, _faixa(s, CALC + .32)))
					g = nv
				var melhor := PackedVector2Array(); var ma := 15.0
				for h: PackedVector2Array in g: var a := area(h); if a > ma: ma = a; melhor = h
				if melhor.is_empty(): continue
				o.p = alisa(melhor, .32); if o.p.size() < 3: continue
				o.a = area(o.p); o.c = meio(o.p); o.d = hw[o.i] + CALC + .32
		boas.append(o)
	casas = boas; _arestas()
## O corredor de um trecho de trechos_perto(), com um ponto de folga em cada ponta; no fim da fita aberta, sem folga.
func _faixa(s: Array, fora: float) -> PackedVector2Array: return faixa(s[0] - 1, s[1] + 1, fora) if not aberta else faixa(maxi(s[0] - 1, 0), mini(s[1] + 1, n - 1), fora)
static func _menor(a: PackedFloat32Array, r: int, ab := false) -> PackedFloat32Array:
	var o := a.duplicate(); var m := a.size()
	for i in m: for j in range(-r, r + 1): o[i] = minf(o[i], a[clampi(i + j, 0, m - 1) if ab else posmod(i + j, m)])
	return o
static func _maior_modulo(a: PackedFloat32Array, r: int, ab := false) -> PackedFloat32Array:
	var o := a.duplicate(); var m := a.size()
	for i in m: for j in range(-r, r + 1): var v := a[clampi(i + j, 0, m - 1) if ab else posmod(i + j, m)]; if absf(v) > absf(o[i]): o[i] = v
	return o
## Tira os cantos que não fazem falta a um contorno fechado.
static func alisa(p: PackedVector2Array, tol: float) -> PackedVector2Array:
	var q := p.duplicate(); var mudou := true
	while mudou and q.size() > 3:
		mudou = false; var m := q.size(); var pior := tol; var onde := -1
		for i in m:
			var a := q[i - 1]; var b := q[(i + 1) % m]; var d := Geometry2D.get_closest_point_to_segment(q[i], a, b).distance_to(q[i])
			if d < pior: pior = d; onde = i
		if onde >= 0: q.remove_at(onde); mudou = true
	return q

# ---------------------------------------------------------------- recortes
## a menos b, sem furos: um furo parte o contorno em dois.
static func tira(a: PackedVector2Array, b: PackedVector2Array, prof := 0) -> Array:
	var r := Geometry2D.clip_polygons(a, b); var furo := PackedVector2Array()
	for p in r: if Geometry2D.is_polygon_clockwise(p): furo = p; break
	if furo.is_empty(): return r
	if prof > 7: return r.filter(func(p): return not Geometry2D.is_polygon_clockwise(p))
	var x := caixa(furo).get_center().x; var k := caixa(a).grow(1.0); var s := []
	for w: Rect2 in [Rect2(k.position, Vector2(x - k.position.x, k.size.y)), Rect2(x, k.position.y, k.end.x - x, k.size.y)]:
		for q in Geometry2D.intersect_polygons(a, ret(w)): s.append_array(tira(q, b, prof + 1))
	return s

# ---------------------------------------------------------------- altura
## Limita a inclinação mexendo só onde ela passa do limite: fica no meio entre o perfil mais alto e o mais baixo que o respeitam.
static func _modera(y: PackedFloat32Array, passo: float, ab: bool) -> PackedFloat32Array:
	var m := y.size(); var a := y.duplicate(); var b := y.duplicate(); var q := m if ab else m * 2
	for k in range(1, q): var i := k % m; var h := (k - 1) % m; a[i] = minf(a[i], a[h] + passo); b[i] = maxf(b[i], b[h] - passo)
	for k in range(q - 2, -1, -1): var i := k % m; var h := (k + 1) % m; a[i] = minf(a[i], a[h] + passo); b[i] = maxf(b[i], b[h] - passo)
	for i in m: a[i] = (a[i] + b[i]) * .5
	return a
func _perfil() -> void:
	var y := PackedFloat32Array(); y.resize(n); kk.resize(n)
	for i in n: y[i] = alt(C[i].x, C[i].y); kk[i] = (C[i] - C[vz(i - 1)]).angle_to(C[vz(i + 1)] - C[i]) / 2.0
	kk = Tracado.borra(kk, 3.0, aberta)
	for i in n: kk[i] = clampf((absf(kk[i]) - 1.0 / 60.0) * 60.0, 0.0, 1.0)
	kk = Tracado.borra(kk, 3.0, aberta); y = Tracado.borra(y, 8.0, aberta)
	var g := 0.0; for i in n: g = maxf(g, absf(y[i] - y[vz(i - 1)]) / 2.0)
	if g > .24: y = Tracado.borra(_modera(y, .24 * 2.0, aberta), 4.0, aberta)      # a ladeira mais forte medida em Olinda tem 24%; em alguns morros do Recife o satélite dá mais de 35%, e aí o kart pararia
	y = _sobe_pista(y)
	for i in n:
		if nap[i] or anda[i]: continue
		for p: PackedVector2Array in aguas: if Geometry2D.is_point_in_polygon(C[i], p): nap[i] = 1; break
	var mm := nap.duplicate()
	for i in n: if nap[i]: for j in range(-2, 3): mm[vz(i + j)] = 1
	for i in n: if anda[i]: mm[i] = 0      # o viaduto tem o desenho dele
	nap = mm; pontes = []; var a := 0 if aberta else nap.find(0)
	if a >= 0:
		var i := 0
		while i < n:
			if nap[(a + i) % n]:
				var j := i
				while j < n and nap[(a + j) % n]: j += 1
				if j - i > 5:
					pontes.append([a + i, a + j - 1]); var s := minf(1.9, (j - i) * .036) * (1.0 - smoothstep(2.5, 4.5, y[(a + (i + j) / 2) % n]))      # lombada só sobre a água parada: num riacho de morro a rua já passa por cima
					for k in range(i, j): y[(a + k) % n] += s * pow(sin(PI * float(k - i) / (j - i)), 2.0)
				else: for k in range(i, j): nap[(a + k) % n] = 0
				i = j
			i += 1
	yt = y; for i in n: if anda[i]: nap[i] = 1
	_junta_altas()
var pontes: Array = []; var rampas: Array = []      # ladeiras com placa: [começo, fim, inclinação em %, negativa quando desce]
## Altura do chão num ponto qualquer: o relevo do mapa, que perto da pista se ajusta a ela.
func alt(x: float, z: float) -> float:
	var h := c.altura(x + O.x, z + O.y) - base; if _pm.is_empty(): return h
	for m: Marco in _pm.get(Vector2i(floori(x / 64.0), floori(z / 64.0)), []): h = m.chao(x, z, h)
	return h
func H(x: float, z: float) -> float:
	var b := alt(x, z); var gx := roundi((x - _gx) / GR); var gz := roundi((z - _gz) / GR)
	if gx < 0 or gz < 0 or gx >= _gw or gz >= _gh or _gi[gz * _gw + gx] < 0: return b
	var q := perto(Vector2(x, z)); var i := int(q.y); var e := hw[i] + CALC
	if q.x > e + 15.0 or nap[i]: return b
	var av := clampf((Vector2(x, z) - C[i]).dot(D[i]) / 2.0, -1.0, 1.0); var y := lerpf(yt[i], yt[vz(i + (1 if av > 0.0 else -1))], absf(av)); return lerpf(y, b, smoothstep(e + 1.0, e + 15.0, q.x))
func Hp(p: Vector2) -> float: return H(p.x, p.y)
# --- o que o desenho de um viaduto pergunta a quem o pede (scripts/viaduto.gd)
func v_zero() -> Vector2: return Vector2.ZERO      # de onde se contam as medidas da textura do asfalto
func v_perto(_p: Vector2) -> bool: return true
func v_dentro(_p: Vector2) -> bool: return true      # este pedaço é meu?
func v_chao(p: Vector2) -> float: return H(p.x, p.y)
func v_vizinha(r: Acervo.Rua, p: Vector2, y: float) -> bool:      # outra rua na mesma altura: ali as duas se juntam e não há mureta. A pista da corrida tem sempre a dela
	if r.pista: return false
	var q := perto(p); var j := int(q.y); if q.x < hw[j] + LAT + .15 and absf(yt[j] + .16 - y) < .5: return true
	for e: Array in _alto_em(p):
		if e[6] == r.t: continue
		var w := Geometry2D.get_closest_point_to_segment(p, e[0], e[1]); if w.distance_to(p) >= e[4] + .1: continue
		var dy := absf(lerpf(e[2], e[3], w.distance_to(e[0]) / maxf((e[0] as Vector2).distance_to(e[1]), .01)) - y); if dy < .36 or dy < 1.5 and _mesma_esquina(r.t, e[6], p): return true
	return false
func _mesma_esquina(a: int, b: int, p: Vector2) -> bool:
	for no: int in [c.de[a], c.para[a]]: if (no == c.de[b] or no == c.para[b]) and (c.nos[no] - O).distance_to(p) < 17.0: return true
	return false
func v_livre(r: Acervo.Rua, p: Vector2, raio_: float, y: float) -> bool:      # cabe um pilar aqui, fora da pista e do leito das ruas que passam embaixo?
	if not r.pista: var q := perto(p); if q.x < hw[int(q.y)] + LAT + raio_ + .2: return false
	for e: Array in _alto_em(p): if e[6] != r.t and minf(e[2], e[3]) < y - 1.0 and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + raio_: return false
	return true
func v_coluna(_p: Vector2, _raio: float, _topo: float) -> void: pass

# ---------------------------------------------------------------- viadutos
## Os trechos que o mapa ergue, na mesma altura da cidade aberta (Acervo) e com o mesmo desenho (Viaduto). Os da corrida levam a pista dela em cima; os outros passam por cima, por baixo ou ao lado dela.
var elev: Acervo; var anda := PackedByteArray()      # por ponto da pista: 0 no chão, 2 em cima de pilares, 3 rampa com parede
var altas: Array[Acervo.Rua] = []; var altas_longe: Array[Acervo.Rua] = []; var meus_altos: Array[Acervo.Rua] = []
var _sv := {}      # por célula de 16 m, perto de um viaduto: [a, b, altura em a, altura em b, meia largura, modo, trecho]
const PASSA := 4.7      # com essa diferença de altura, o tabuleiro já passa por cima da pista sem encostar em ninguém
func _acha_altas() -> void:
	var b := caixa(C); b.position += O; var l := []
	for t in c.trechos_em(b.grow(minf(longe_r, 700.0))): if c.sobe(t) and c.classe[t] < 10 and not c.tocos.has(t): l.append(t)
	if l.is_empty(): return
	l.sort(); elev = Acervo.new(c, O, base, false); elev.so_mapa = true
	for t: int in l:
		var r := elev.rua(t); if not r.sobe: continue
		var d := perto(r.C[r.n - 1]).x
		for i in range(0, r.n, 6): d = minf(d, perto(r.C[i]).x)
		if d < R1 + 60.0: altas.append(r)
		elif d < longe_r: altas_longe.append(r)
## Onde a pista corre por um trecho que sobe: (altura, modo). Fora deles, o modo é -1.
func _no_alto(i: int) -> Vector2:
	var t := arco[i] >> 1; if elev == null or not c.sobe(t) or c.classe[t] > 9 or c.tocos.has(t): return Vector2(0, -1)
	var r := elev.rua(t); if not r.sobe: return Vector2(0, -1)
	var k := 0; var m := INF
	for j in r.n:
		var d := r.C[j].distance_squared_to(C[i])
		if d < m: m = d; k = j
	var av := (C[i] - r.C[k]).dot(r.D[k]) / 2.0; var v := clampi(k + (1 if av > 0.0 else -1), 0, r.n - 1); return Vector2(lerpf(r.y[k], r.y[v], clampf(absf(av), 0.0, 1.0)), r.ponte[k])
## Na hora de achar o meio da rua, a parede de uma rampa vizinha conta como casa: a pista se afasta dela.
func _poe_rampas() -> void:
	var meus := {}; for a in arco: meus[a >> 1] = true
	for r in altas:
		if meus.has(r.t): continue
		for i in r.n - 1:
			if r.modo(i) < 2: continue
			var q := perto((r.C[i] + r.C[i + 1]) * .5); if q.x > 40.0: continue
			var j := int(q.y); var eu := _no_alto(j); var dy := (r.y[i] + r.y[i + 1]) * .5 - (eu.x if eu.y >= 0.0 else alt(C[j].x, C[j].y)); if dy < -2.2 or dy > PASSA or absf(dy) < 1.0: continue
			for s: float in [-1.0, 1.0]:
				var a := r.C[i] + r.NR[i] * s * (r.hw[i] + Viaduto.MURETA); var b := r.C[i + 1] + r.NR[i + 1] * s * (r.hw[i + 1] + Viaduto.MURETA); _ar.get_or_add(Vector2i((a / 8.0).floor()), []).append([a, b, -1]); var w := Vector2i((b / 8.0).floor()); if w != Vector2i((a / 8.0).floor()): _ar.get_or_add(w, []).append([a, b, -1])
## A pista sobe com o viaduto, e a rua antes e depois dele chega na altura certa em trinta metros.
func _sobe_pista(y: PackedFloat32Array) -> PackedFloat32Array:
	anda.resize(n); anda.fill(0); if elev == null: return y
	var dif := PackedFloat32Array(); dif.resize(n); var tem := PackedByteArray(); tem.resize(n)
	for i in n:
		var q := _no_alto(i); if q.y < 0.0: continue
		tem[i] = 1; dif[i] = q.x - y[i]
		if q.y >= 2.0: anda[i] = int(q.y)
		elif q.y < 1.0: nap[i] = 0      # o mapa pode chamar de ponte, mas neste ponto ela já vai no chão
	if tem.count(1) == 0: return y
	var s := y.duplicate(); var mexe := tem.duplicate()
	for i in n:
		if tem[i]: s[i] = y[i] + dif[i]; continue
		var v := 0.0; var w := 0.0
		for l: int in [-1, 1]:
			for k in range(1, 15):
				if aberta and (i + l * k < 0 or i + l * k >= n): break
				var j := vz(i + l * k); if tem[j] == 0: continue
				var p := 1.0 - smoothstep(0.0, 1.0, k / 15.0); v += dif[j] * p * p; w += p; break
		if w > 0.0: s[i] = y[i] + v / w; mexe[i] = 1
	var z := Tracado.borra(s, 1.5, aberta); for i in n: if mexe[i]: s[i] = z[i]
	return s
## Pedaço da pista, de um ponto ao seguinte: 0 no chão, 2 em cima de pilares, 3 entre as paredes de uma rampa.
func alto(i: int) -> int: var a := anda[vz(i)] if anda.size() else 0; var b := anda[vz(i + 1)] if anda.size() else 0; return 0 if a == 0 or b == 0 else maxi(a, b)
## Com a altura da pista decidida: os viadutos dela viram fitas, com a calçada dentro da mureta, e os vizinhos se afastam dela.
func _junta_altas() -> void:
	if elev == null: return
	var a := 0 if aberta else maxi(anda.find(0), 0); var i := 0
	while i < n:
		if anda[(a + i) % n] == 0: i += 1; continue
		var j := i; while j < n and anda[(a + j) % n]: j += 1
		var r := Acervo.Rua.new(); r.t = arco[(a + (i + j) / 2) % n] >> 1; r.cl = 4; r.ca = 0.0; r.sobe = true; r.pista = true
		for k in range(i - 1, j + 1):
			if aberta and (k < 0 or k >= n): continue
			var x := vz(a + k); r.C.append(C[x]); r.D.append(D[x]); r.NR.append(NR[x]); r.hw.append(hw[x] + LAT - Viaduto.MURETA); r.y.append(yt[x] + .16); r.ponte.append(anda[x])
		r.n = r.C.size(); r.cx = caixa(r.C).grow(12.0); i = j; if r.n > 3: meus_altos.append(r)
	for k in altas.size(): altas[k] = _encosta(altas[k])
	for r in altas + meus_altos: for k in r.n - 1: if r.modo(k) >= 2: _poe_alto(r.C[k], r.C[k + 1], r.y[k], r.y[k + 1], (r.hw[k] + r.hw[k + 1]) * .5, r.modo(k), r.t)
## O vizinho que encostaria na pista é estreitado pelo lado dela. Onde não sobra largura para um carro, ele some: a pista já ocupa o lugar dele.
func _encosta(r: Acervo.Rua) -> Acervo.Rua:
	var o: Acervo.Rua = null
	for i in r.n:
		if r.ponte[i] < 2: continue
		var q := perto(r.C[i]); var j := int(q.y); var dy := r.y[i] - yt[j]; if q.x > hw[j] + LAT + r.hw[i] + 1.0 or absf(dy) > PASSA: continue
		var la := (r.C[i] - C[j]).dot(NR[j]); var s := 1.0 if la > 0.0 else -1.0; var junto := absf(r.NR[i].dot(NR[j])); var ext := r.hw[i] * junto; var lim := hw[j] + LAT + (.03 if absf(dy) < .6 else Viaduto.MURETA + .06); var fora := absf(la) + ext
		if absf(la) - ext >= lim: continue
		if o == null: o = r.copia()
		if fora < lim + 2.6 or junto < .5: o.ponte[i] = 0; continue
		o.C[i] = r.C[i] + NR[j] * s * ((lim + fora) * .5 - absf(la)); o.hw[i] = (fora - lim) * .5 / junto
	return o if o else r
func _poe_alto(a: Vector2, b: Vector2, ya: float, yb: float, h: float, md: int, t: int) -> void:
	var q := ceili(a.distance_to(b) / 12.0); var ult := Vector2i(1 << 30, 0)
	for j in q + 1:
		var k := Vector2i((a.lerp(b, float(j) / maxi(q, 1)) / CT).floor())
		if k != ult: ult = k; _sv.get_or_add(k, []).append([a, b, ya, yb, h, md, t])
func _alto_em(p: Vector2) -> Array:
	var s := []; if _sv.is_empty(): return s
	var q := Vector2i((p / CT).floor())
	for dx in range(-1, 2): for dz in range(-1, 2): s.append_array(_sv.get(q + Vector2i(dx, dz), []))
	return s
## Embaixo ou dentro de um viaduto ou de uma rampa: ali não cabe poste, fio nem copa.
func coberto(p: Vector2, folga := 0.0) -> bool:
	for e: Array in _alto_em(p): if e[5] > 1 and Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < e[4] + Viaduto.MURETA + folga: return true
	return false
func _viaduto(r: Acervo.Rua, q: Quarteirao) -> void:
	var m := Molde.new()
	if q == null: m.no("viaduto"); Viaduto.longe(self, m, r); guarda(m); return
	Viaduto.faz(self, m, r, q._sai("viaduto_%d_%d" % [r.t, int(r.pista)]).inst); Viaduto.pintura(self, m, r); guarda(m)
## Os pedaços de uma rua que sobe em que ela ainda vai no chão.
func _no_solo(r: Acervo.Rua) -> Array:
	var s := []; var a := PackedVector2Array()
	for i in r.n - 1:
		if r.modo(i) < 2:
			if a.is_empty(): a.append(r.C[i])
			if i % 4 == 3 or i == r.n - 2 or r.modo(i + 1) > 1: a.append(r.C[i + 1])
		elif a.size(): s.append(a); a = PackedVector2Array()
	if a.size() > 1: s.append(a)
	return s
## Os corredores da pista que passam a menos de r do ponto, para recortar do chão. Embaixo do tabuleiro de pilares o terreno continua inteiro.
func _corredores(p: Vector2, r: float) -> Array:
	var s := []
	for e: Array in trechos_perto(p, r):
		if meus_altos.is_empty(): s.append(_faixa(e, LAT)); continue
		var i: int = e[0] - 1; var fim: int = e[1] + 1; if aberta: i = maxi(i, 0); fim = mini(fim, n - 1)
		while i < fim:
			if alto(i) == 2: i += 1; continue
			var j := i + 1; while j < fim and alto(j) != 2: j += 1
			s.append(faixa(i, j, LAT)); i = j
	return s

# ---------------------------------------------------------------- ruas vizinhas
var _rb := {}; var _cb := {}; var _seg := {}      # por bloco: [contorno, material, cor, altura, caixa]; por célula de 16 m: [a, b, meia largura, trecho]
var mapa: Array = []
func _vizinhas() -> void:
	var b := caixa(C); b.position += O; var hist := 0; var nosso := {}
	for a in arco: nosso[a >> 1] = true; if c.marca[a >> 1] & Cidade.OLINDA and c.bairro(a >> 1) in Quarteirao.HISTORICO: hist += 1
	velho = hist > n / 2; var l := Array(c.trechos_em(b.grow(R1 + 40.0))); l.sort_custom(func(x, y): return c.classe[x] < c.classe[y] if c.classe[x] != c.classe[y] else x < y)
	for t: int in l:
		var p := c.linha(t); var cl := c.classe[t]; var perto_ := false
		for i in p.size(): p[i] -= O; perto_ = perto_ or perto(p[i]).x < R1 + 60.0
		if cl < 10: mapa.append(Array(p).map(func(v): return [snappedf(v.x, .1), snappedf(v.y, .1)]))
		if not perto_ and p.size() < 3: perto_ = perto((p[0] + p[-1]) * .5).x < R1 + 60.0
		if not perto_: continue
		if c.tocos.has(t): continue
		var w: float = LR[cl]; var ru: Acervo.Rua = elev.rua(t) if elev and c.sobe(t) and cl < 10 else null; if ru and not ru.sobe: ru = null
		var mat := "calcada" if cl >= 10 and cl != 13 else "areia" if cl == 13 else "paralelo" if c.bairro(t) in Quarteirao.HISTORICO and c.marca[t] & Cidade.OLINDA or c.bairro(t) == "Bairro do Recife" and cl in [4, 5, 6, 7] else "asfalto_rua"
		if ru: for i in ru.n - 1: if ru.modo(i) == 3: _poe_seg(ru.C[i], ru.C[i + 1], ru.hw[i] + Viaduto.MURETA, t)      # dentro da rampa nada se planta
		for g0: PackedVector2Array in ([p] if ru == null else _no_solo(ru)):
			vias.append({"p": g0, "w": w, "cl": cl, "t": t, "nosso": nosso.has(t), "sobe": ru != null})
			for i in g0.size() - 1:
				_poe_seg(g0[i], g0[i + 1], w * .5, t)
				if altas.size() and cl < 10: _poe_alto(g0[i], g0[i + 1], Hp(g0[i]), Hp(g0[i + 1]), w * .5, 0, t)
			for q: PackedVector2Array in _pedacos(g0, 60.0):
				for g in Geometry2D.offset_polyline(q, w * .5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND): if not Geometry2D.is_polygon_clockwise(g): _poe(_rb, [alisa(g, .05), mat, Color.WHITE, 0.0 if cl < 10 else .07, caixa(g)])
				if cl < 8:
					for g in Geometry2D.offset_polyline(q, w * .5 + 1.9, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND): if not Geometry2D.is_polygon_clockwise(g): _poe(_cb, [alisa(g, .08), "calcada", Color("#e9dccb") if velho else Color.WHITE, .1, caixa(g)])
	const COMO := {"campo": ["grama", "#dfe8c8", .05], "praca": ["calcada", "#efe6d4", .07], "mangue": ["lama", "#ffffff", .0], "areia": ["areia", "#ffffff", .02], "verde": ["grama", "#ffffff", .04], "cemiterio": ["grama", "#e8e6d8", .04]}
	for e: Array in chaos:
		if e[0] == "agua": _poe(_gb, [e[1], "", Color.WHITE, 0.0, e[2]])
		else: var q: Array = COMO[e[0]]; _poe(_gb, [e[1], q[0], Color(q[1]), q[2], e[2], e[0]])
var _gb := {}
func _poe_seg(a: Vector2, b: Vector2, h: float, t: int) -> void:
	var q := ceili(a.distance_to(b) / 12.0); var ult := Vector2i(1 << 30, 0)
	for j in q + 1:
		var k := Vector2i((a.lerp(b, float(j) / maxi(q, 1)) / CT).floor())
		if k != ult: ult = k; _seg.get_or_add(k, []).append([a, b, h, t])
func _poe(g: Dictionary, e: Array) -> void:
	var r: Rect2 = e[4]; var t := CT * BL
	for x in range(floori(r.position.x / t), floori(r.end.x / t) + 1): for z in range(floori(r.position.y / t), floori(r.end.y / t) + 1): g.get_or_add(Vector2i(x, z), []).append(e)
static func _pedacos(p: PackedVector2Array, lim: float) -> Array:      # em partes curtas nenhuma rotatória fecha em anel
	var r := []; var a := PackedVector2Array([p[0]]); var s := 0.0
	for i in range(1, p.size()):
		s += p[i].distance_to(p[i - 1]); a.append(p[i])
		if s > lim and i < p.size() - 1: r.append(a); a = PackedVector2Array([p[i]]); s = 0.0
	if a.size() > 1: r.append(a)
	return r
## A rua vizinha que passa num ponto: [trecho, distância ao eixo dela], ou vazio.
func na_rua(p: Vector2, folga := 0.0) -> Array:
	var m := INF; var r := []
	for dx in range(-1, 2): for dz in range(-1, 2):
		for e: Array in _seg.get(Vector2i((p / CT).floor()) + Vector2i(dx, dz), []):
			var d := Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p)
			if d < e[2] + folga and d < m: m = d; r = [e[3], d]
	return r
func tipo_chao(p: Vector2) -> String:
	for e: Array in _gb.get(Vector2i((p / (CT * BL)).floor()), []): if e[4].has_point(p) and Geometry2D.is_point_in_polygon(p, e[0]): return "agua" if e[1] == "" else e[5]
	return ""

# ---------------------------------------------------------------- chão
var _cel := {}; var _alt := {}      # célula de 16 m -> precisa de malha fina; canto -> altura
func _blocos() -> Dictionary:
	var v := {}; _cel = {}; _alt = {}; var r := ceili(R1 / CT); var ult := Vector2i(1 << 30, 0)
	for i in n:
		var k := Vector2i((C[i] / CT).floor()); if k == ult: continue
		ult = k
		for dx in range(-r, r + 1): for dz in range(-r, r + 1): if dx * dx + dz * dz <= r * r: _cel[k + Vector2i(dx, dz)] = false
	var l := _cel.keys(); var fino := {}
	for k: Vector2i in l:
		for q: Vector2i in [k, k + Vector2i.RIGHT, k + Vector2i.DOWN, k + Vector2i.ONE]: if not _alt.has(q): _alt[q] = H(q.x * CT, q.y * CT)
		v[Vector2i(floori(float(k.x) / BL), floori(float(k.y) / BL))] = true; var x := k.x * CT; var z := k.y * CT; var h00: float = _alt[k]; var h10: float = _alt[k + Vector2i.RIGHT]; var h01: float = _alt[k + Vector2i.DOWN]; var h11: float = _alt[k + Vector2i.ONE]
		for t: Vector2 in [Vector2(.5, .5), Vector2(.25, .5), Vector2(.75, .5), Vector2(.5, .25), Vector2(.5, .75)]:
			var a := h00 + (h10 - h00) * t.x + (h11 - h10) * t.y if t.x >= t.y else h00 + (h11 - h01) * t.x + (h01 - h00) * t.y
			if absf(H(x + t.x * CT, z + t.y * CT) - a) > .035: fino[k] = true; break
	for k: Vector2i in fino: _cel[k] = true
	return v
## Quanto de quintal há em cada canto de 16 m. Longe das casas, ou debaixo de uma árvore medida, o chão é de terra e capim; colado nelas, cimento. Positivo: quintal.
var _vd := {}
func _verdes(z: Quarteirao) -> void:
	var d := {}; var a := {}; for k: Vector2i in _alt: d[k] = 26.0
	for h in casas:
		var r := caixa(h.p); var i0 := ((r.position - Vector2(24, 24)) / CT).ceil(); var i1 := ((r.end + Vector2(24, 24)) / CT).floor()
		for x in range(int(i0.x), int(i1.x) + 1): for y in range(int(i0.y), int(i1.y) + 1):
			var k := Vector2i(x, y); if not d.has(k): continue
			var u := Vector2(k) * CT; d[k] = minf(d[k], Vector2(maxf(maxf(r.position.x - u.x, u.x - r.end.x), 0.0), maxf(maxf(r.position.y - u.y, u.y - r.end.y), 0.0)).length())
	var b := caixa(C).grow(R1 + 20.0); b.position += O
	for x in range(floori(b.position.x / c.tam), floori(b.end.x / c.tam) + 1): for y in range(floori(b.position.y / c.tam), floori(b.end.y / c.tam) + 1):
		var v := c.arvores(Vector2i(x, y))
		for i in range(0, v.size(), 4):
			var u := Vector2(v[i], v[i + 1]) - O; var k := Vector2i((u / CT).round()); if d.has(k): a[k] = minf(a.get(k, 99.0), u.distance_to(Vector2(k) * CT))
	for k: Vector2i in d:
		var centro := z.zona_em(Vector2(k) * CT) in [Quarteirao.DOWNTOWN, Quarteirao.ANTIGO]; var g: float = (d[k] - 9.0) / 8.0 - (1.4 if centro else 0.0)
		_vd[k] = maxf(g, (9.5 - a.get(k, 99.0)) / 7.0 - (.5 if d[k] < 2.0 else 0.0)) + float(absi(hash(k)) % 1000) / 2500.0 - .2
## O pedaço de uma célula em que o valor dos cantos é positivo: entre um canto e outro o contorno passa onde a conta dá zero, e por isso sai liso.
static func _corte(r: Rect2, g: Vector4) -> PackedVector2Array:
	var v := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]); var w := PackedFloat32Array([g.x, g.y, g.w, g.z]); var p := PackedVector2Array()
	for i in 4:
		var j := (i + 1) % 4
		if w[i] > 0.0: p.append(v[i])
		if (w[i] > 0.0) != (w[j] > 0.0): p.append(v[i].lerp(v[j], w[i] / (w[i] - w[j])))
	return p
func _h4(k: Vector2i, a: int, b: int) -> float:      # altura num nó de 4 m; na divisa com uma célula lisa segue a reta dela, para não abrir fresta
	if a % 4 == 0 and b % 4 == 0: return _alt[k + Vector2i(a / 4, b / 4)]
	if a % 4 == 0 and not (_cel.get(k + Vector2i(a / 4 - 1, 0), true) and _cel.get(k + Vector2i(a / 4, 0), true)): return lerpf(_alt[k + Vector2i(a / 4, 0)], _alt[k + Vector2i(a / 4, 1)], b / 4.0)
	if b % 4 == 0 and not (_cel.get(k + Vector2i(0, b / 4 - 1), true) and _cel.get(k + Vector2i(0, b / 4), true)): return lerpf(_alt[k + Vector2i(0, b / 4)], _alt[k + Vector2i(1, b / 4)], a / 4.0)
	return H(k.x * CT + a * 4.0, k.y * CT + b * 4.0)
## As alturas de um bloco de quatro em quatro metros, guardadas conforme se pede, e a inclinação em cada nó. É ela que dá luz lisa ao morro: com um tom por triângulo, ele parecia papel dobrado.
class Nos:
	const W := 27      # BL * 4, mais um nó de folga de cada lado e o da ponta
	var o: Obra; var x: float; var z: float; var h := PackedFloat32Array(); var g := {}
	func _init(ob: Obra, k: Vector2i) -> void: o = ob; x = k.x * 96.0 - 4.0; z = k.y * 96.0 - 4.0; h.resize(W * W); h.fill(INF)
	func alto(i: int, j: int) -> float:
		var q := j * W + i; if h[q] == INF: h[q] = o.H(x + i * 4.0, z + j * 4.0)
		return h[q]
	func inc(a: int, b: int) -> Vector2:
		var q := b * W + a; var v = g.get(q)
		if v == null: v = Vector2(alto(a + 2, b + 1) - alto(a, b + 1), alto(a + 1, b + 2) - alto(a + 1, b)) * .125; g[q] = v
		return v
	## Os quatro cantos de uma célula de n nós de lado. Vazio onde o terreno é um plano só: ali uma luz basta.
	func cantos(a: int, b: int, n: int) -> Array: return Obra.lisos([inc(a, b), inc(a + n, b), inc(a, b + n), inc(a + n, b + n)])
static func lisos(g: Array) -> Array: return [] if g[0].distance_squared_to(g[1]) + g[0].distance_squared_to(g[2]) + g[0].distance_squared_to(g[3]) < 3e-5 else g
## O mesmo para as células grandes da vista de longe.
func cantos_longe(x: float, z: float, t: float) -> Array:
	var d := t * .5; var f := func(a: float, b: float) -> Vector2: return Vector2(alt(a + d, b) - alt(a - d, b), alt(a, b + d) - alt(a, b - d)) / t
	return lisos([f.call(x, z), f.call(x + t, z), f.call(x, z + t), f.call(x + t, z + t)])
func _bloco(k: Vector2i) -> void:
	var m := Molde.new(); var nos := Nos.new(self, k); m.no("chao_%d_%d" % [k.x, k.y]); var R := Rect2(Vector2(k) * CT * BL, Vector2.ONE * CT * BL); var quadro := ret(R.grow(.4)); var ls := []
	for g: Dictionary in [_rb, _cb, _gb]:
		var l := []
		for e: Array in g.get(k, []):
			if not e[4].intersects(R): continue
			if R.grow(.4).encloses(e[4]): l.append(e); continue
			for p in Geometry2D.intersect_polygons(e[0], quadro): l.append([p, e[1], e[2], e[3], caixa(p)])
		ls.append(l)
	for a in BL: for b in BL:
		var q := k * BL + Vector2i(a, b); if not _cel.has(q): continue
		var x := q.x * CT; var z := q.y * CT; var rc := Rect2(x, z, CT, CT); var cor := []; var l2 := []
		cor = _corredores(rc.get_center(), 11.4 + 9.6 + 2.5)
		for l: Array in ls: l2.append(l.filter(func(e): return e[4].intersects(rc)))
		var g := Vector4.ONE if velho else Vector4(_vd[q], _vd[q + Vector2i.RIGHT], _vd[q + Vector2i.DOWN], _vd[q + Vector2i.ONE]); var gg := func(u: int, v: int) -> float: return lerpf(lerpf(g.x, g.y, u * .25), lerpf(g.z, g.w, u * .25), v * .25)
		if _cel[q]:
			for u in 4: for v in 4: _pedaco(m, x + u * 4.0, z + v * 4.0, 4.0, _h4(q, u, v), _h4(q, u + 1, v), _h4(q, u, v + 1), _h4(q, u + 1, v + 1), cor, l2, Vector4(gg.call(u, v), gg.call(u + 1, v), gg.call(u, v + 1), gg.call(u + 1, v + 1)), nos.cantos(a * 4 + u, b * 4 + v, 1))
		else: _pedaco(m, x, z, CT, _alt[q], _alt[q + Vector2i.RIGHT], _alt[q + Vector2i.DOWN], _alt[q + Vector2i.ONE], cor, l2, g, nos.cantos(a * 4, b * 4, 4))
	guarda(m)
func _pedaco(m: Molde, x: float, z: float, t: float, h00: float, h10: float, h01: float, h11: float, cor: Array, ls: Array, g: Vector4, gr := []) -> void:
	var rc := Rect2(x, z, t, t); var liv := [ret(rc)]; var pl := [x, z, t, h00, h10, h01, h11] + gr
	for f: PackedVector2Array in cor:
		var nv := []
		for p: PackedVector2Array in liv: nv.append_array(tira(p, f))
		liv = nv
	for l: Array in ls:
		for e: Array in l:
			if liv.is_empty(): return
			if t < CT and not e[4].intersects(rc): continue
			var nv := []
			for p: PackedVector2Array in liv:
				if e[1] == "": _riacho(m, p, e[0], pl)
				else:
					for q in Geometry2D.intersect_polygons(p, e[0]):
						_chapa(m, e[1], q, pl, e[3], e[2])
						if e[3] > .055: _beiral(m, q, pl, e[3])
				nv.append_array(tira(p, e[0]))
			liv = nv
	var sobe := maxf(maxf(g.x, g.y), maxf(g.z, g.w)) > 0.0; var tudo := minf(minf(g.x, g.y), minf(g.z, g.w)) > 0.0; var terra := Color("#e6dcc0") if velho else Color("#ddd3b2"); var f := PackedVector2Array() if tudo or not sobe else _corte(rc, g)
	for p: PackedVector2Array in liv:
		if f.is_empty(): _chapa(m, "grama" if tudo else "cimento", p, pl, .03, terra if tudo else Color.WHITE); continue
		for q in Geometry2D.intersect_polygons(p, f): _chapa(m, "grama", q, pl, .03, terra)
		for q in tira(p, f): _chapa(m, "cimento", q, pl, .03, Color.WHITE)
## Altura do chão dentro de uma célula: os mesmos dois planos que _chapa desenha.
static func _plano(pl: Array, v: Vector2) -> float:
	var u: float = (v.x - pl[0]) / pl[2]; var w: float = (v.y - pl[1]) / pl[2]; return pl[3] + (pl[4] - pl[3]) * u + (pl[6] - pl[4]) * w if u >= w else pl[3] + (pl[6] - pl[5]) * u + (pl[5] - pl[3]) * w
## A água parada fica em y 0, até três metros abaixo da rua, como nos cais da planície. Onde o terreno é mais alto, ela sobe junto; num vale de morro, o riacho corre a menos de um metro da margem.
static func nivel(h: float) -> float: return (h - lerpf(2.6, .8, smoothstep(6.0, 14.0, h))) * smoothstep(3.1, 4.2, h)
## A altura da água segue o relevo do mapa: a rua em aterro e o chão aplainado de um monumento sobem a terra em volta deles, mas não puxam a água. Só quando o monumento rebaixa o chão é que ela desce junto.
func agua_em(x: float, z: float) -> float: return minf(nivel(c.altura(x + O.x, z + O.y) - base), nivel(alt(x, z)))
func _riacho(m: Molde, p: PackedVector2Array, ag: PackedVector2Array, pl: Array) -> void:
	var x: float = pl[0]; var z: float = pl[1]; var t: float = pl[2]; var q := [x, z, t, agua_em(x, z), agua_em(x + t, z), agua_em(x, z + t), agua_em(x + t, z + t)]
	if maxf(maxf(q[3], q[4]), maxf(q[5], q[6])) <= .001: return
	for g in Geometry2D.intersect_polygons(p, ag): _chapa(m, "agua", g, q, 0.0, Color.WHITE)
## A beirada de uma calçada ou praça, que fica uns centímetros acima do que está em volta. Sem ela, de lado, via-se pela fresta o que há por baixo.
func _beiral(m: Molde, p: PackedVector2Array, pl: Array, dy: float) -> void:
	var x: float = pl[0]; var z: float = pl[1]; var t: float = pl[2]; var s := 0.0
	for i in p.size(): s += p[i - 1].cross(p[i])
	for i in p.size():
		var a := p[i - 1]; var b := p[i]; if a.distance_squared_to(b) < .04: continue
		if absf(a.x - b.x) < .02 and (absf(a.x - x) < .02 or absf(a.x - x - t) < .02) or absf(a.y - b.y) < .02 and (absf(a.y - z) < .02 or absf(a.y - z - t) < .02): continue      # divisa de célula, não é beirada
		if s > 0.0: var q := a; a = b; b = q
		var ya := _plano(pl, a); var yb := _plano(pl, b); m.quad("concreto", Vector3(a.x, ya - .05, a.y), Vector3(b.x, yb - .05, b.y), Vector3(b.x, yb + dy, b.y), Vector3(a.x, ya + dy, a.y), Color("#bdb7ab"))
func _chapa(m: Molde, mat: String, p: PackedVector2Array, pl: Array, dy: float, cor: Color) -> void:
	if p.size() < 3 or area(p) < .015: return
	var x: float = pl[0]; var z: float = pl[1]; var t: float = pl[2]; var h00: float = pl[3]; var h10: float = pl[4]; var h01: float = pl[5]; var h11: float = pl[6]
	if absf(h00 + h11 - h10 - h01) < .0015: _plana(m, mat, p, x, z, h00 + dy, (h10 - h00) / t, (h01 - h00) / t, cor, pl); return
	var a := false; var b := false      # a diagonal parte a célula em dois planos exatos
	for v in p: var s := (v.x - x) - (v.y - z); a = a or s > .002; b = b or s < -.002
	var A := PackedVector2Array([Vector2(x, z), Vector2(x + t, z), Vector2(x + t, z + t)]); var B := PackedVector2Array([Vector2(x, z), Vector2(x + t, z + t), Vector2(x, z + t)])
	if a: for q in ([p] if not b else Geometry2D.intersect_polygons(p, A)): _plana(m, mat, q, x, z, h00 + dy, (h10 - h00) / t, (h11 - h10) / t, cor, pl)
	if b: for q in ([p] if not a else Geometry2D.intersect_polygons(p, B)): _plana(m, mat, q, x, z, h00 + dy, (h11 - h01) / t, (h01 - h00) / t, cor, pl)
func _plana(m: Molde, mat: String, p: PackedVector2Array, x: float, z: float, h: float, gx: float, gz: float, cor: Color, pl := []) -> void:
	var ix := triangula(p); if ix.is_empty(): return
	var s := m.saco(mat); var k := s.v.size(); var nn := Vector3(-gx, 1, -gz).normalized(); var tg := Vector3(1, gx, 0).normalized(); var liso := pl.size() > 7
	for v in p:
		if liso: var u := clampf((v.x - x) / pl[2], 0.0, 1.0); var g: Vector2 = pl[7].lerp(pl[8], u).lerp(pl[9].lerp(pl[10], u), clampf((v.y - z) / pl[2], 0.0, 1.0)); nn = Vector3(-g.x, 1, -g.y).normalized(); tg = Vector3(1, g.x, 0).normalized()
		s.v.append(Vector3(v.x, h + (v.x - x) * gx + (v.y - z) * gz, v.y)); s.n.append(nn); s.t.append(tg.x); s.t.append(tg.y); s.t.append(tg.z); s.t.append(1.0); s.c.append(cor); s.u.append(v)
	for j in range(0, ix.size(), 3):
		var a := p[ix[j]]; var b := p[ix[j + 1]]; var d := p[ix[j + 2]]
		if (b - a).cross(d - a) > 0.0: s.i.append(k + ix[j]); s.i.append(k + ix[j + 1]); s.i.append(k + ix[j + 2])
		else: s.i.append(k + ix[j]); s.i.append(k + ix[j + 2]); s.i.append(k + ix[j + 1])
static func triangula(p: PackedVector2Array) -> PackedInt32Array:
	if p.size() == 3: return PackedInt32Array([0, 1, 2])
	var q := Geometry2D.triangulate_polygon(p); if q.size(): return q
	q = Geometry2D.triangulate_delaunay(p); var r := PackedInt32Array()      # contorno com pontos quase iguais: fica com os triângulos de dentro
	for j in range(0, q.size(), 3): if Geometry2D.is_point_in_polygon((p[q[j]] + p[q[j + 1]] + p[q[j + 2]]) / 3.0, p): r.append(q[j]); r.append(q[j + 1]); r.append(q[j + 2])
	return r
## Onde a terra encontra a água: muro de contenção ou, na praia, a areia que entra no mar.
func _cais() -> void:
	var m := Molde.new(); var lim := caixa(C).grow(R1)
	for p: PackedVector2Array in aguas:
		if not caixa(p).intersects(lim): continue
		var np := PackedVector2Array(); np.resize(p.size()); var s := 1.0      # para dentro da água, em cada ponta
		for i in p.size(): np[i] = ((p[(i + 1) % p.size()] - p[i]).normalized() + (p[i] - p[i - 1]).normalized()).orthogonal().normalized()
		for i in p.size(): var w := (p[i] + p[(i + 1) % p.size()]) * .5; var nn := (p[(i + 1) % p.size()] - p[i]).orthogonal().normalized(); if p[i].distance_to(p[(i + 1) % p.size()]) > 2.0: s = 1.0 if Geometry2D.is_point_in_polygon(w + nn * .2, p) else -1.0; break
		for i in p.size():
			var a := p[i]; var b := p[(i + 1) % p.size()]; var wa := a + O; var wb := b + O; var q := ceili(a.distance_to(b) / 14.0)
			if (is_equal_approx(wa.x, wb.x) and absf(fposmod(wa.x + 1.0, c.tam) - 1.0) < .1) or (is_equal_approx(wa.y, wb.y) and absf(fposmod(wa.y + 1.0, c.tam) - 1.0) < .1): continue      # divisa de quadra, não é margem
			for j in q:
				var u := a.lerp(b, float(j) / q); var v := a.lerp(b, float(j + 1) / q); if perto((u + v) * .5).x > R1 + 10.0: continue
				m.no("cais_%d_%d" % [floori(u.x / 192.0), floori(u.y / 192.0)]); var nu := np[i].lerp(np[(i + 1) % p.size()], float(j) / q) * s; var nv := np[i].lerp(np[(i + 1) % p.size()], float(j + 1) / q) * s
				if s > 0.0: var tu := u; u = v; v = tu; tu = nu; nu = nv; nv = tu      # a face do muro e a da areia olham para a água
				if tipo_chao((u + v) * .5 - (nu + nv) * 1.5) == "areia": var ub := u + nu * 11.0; var vb := v + nv * 11.0; m.quad("areia", Vector3(ub.x, -.9, ub.y), Vector3(vb.x, -.9, vb.y), Vector3(v.x, Hp(v) + .02, v.y), Vector3(u.x, Hp(u) + .02, u.y), Color("#e9dcc2")); continue
				var hu := Hp(u); var hv := Hp(v); m.quad("cais", Vector3(u.x, minf(nivel(hu), agua_em(u.x, u.y)) - 1.5, u.y), Vector3(v.x, minf(nivel(hv), agua_em(v.x, v.y)) - 1.5, v.y), Vector3(v.x, hv + .12, v.y), Vector3(u.x, hu + .12, u.y), Color.WHITE)
	guarda(m)

# ---------------------------------------------------------------- pista, calçada e meio-fio
## Fita ao longo da pista. perfil: [[lateral, altura]...] da esquerda para a direita; cor: uma só ou uma por índice; u: posição na textura por coluna.
func fita(m: Molde, mat: String, i0: int, i1: int, perfil: Callable, cor: Callable, u: Callable, sentido := -1.0) -> void:
	var s := m.saco(mat); var k := s.v.size(); var cols := 0
	for i in range(i0, i1 + 1):
		var j := vz(i); var q: PackedVector2Array = perfil.call(j); cols = q.size(); var cc: Color = cor.call(j); var us: PackedFloat32Array = u.call(j, q)
		var f := Vector3(D[j].x, (yt[vz(j + 1)] - yt[vz(j - 1)]) / 4.0, D[j].y).normalized(); var r := Vector3(NR[j].x, 0, NR[j].y)
		for a in cols:
			var v := C[j] + NR[j] * q[a].x; var e := (q[mini(a + 1, cols - 1)] - q[maxi(a - 1, 0)]).normalized(); var tv := r * e.x + Vector3.UP * e.y; var nn := tv.cross(f).normalized()
			s.v.append(Vector3(v.x, yt[j] + q[a].y, v.y)); s.n.append(nn); s.t.append(tv.x); s.t.append(tv.y); s.t.append(tv.z); s.t.append(sentido); s.c.append(cc); s.u.append(Vector2(us[a], i * 2.0))
	for i in i1 - i0:
		for a in cols - 1: var p := k + i * cols + a; s.i.append(p); s.i.append(p + cols); s.i.append(p + 1); s.i.append(p + 1); s.i.append(p + cols); s.i.append(p + cols + 1)
func _u_lat(_j: int, q: PackedVector2Array) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for v in q: r.append(v.x)
	return r
func _u_mod(_j: int, q: PackedVector2Array) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for v in q: r.append(absf(v.x))
	return r
func _u_saia(_j: int, _q: PackedVector2Array) -> PackedFloat32Array: return PackedFloat32Array([0.0, .67])
func _abaulada(j: int) -> PackedVector2Array:
	var q := PackedVector2Array()
	for a in 9: var t := a / 4.0 - 1.0; q.append(Vector2(t * hw[j], .03 * (1.0 - t * t) + .02))
	return q
func _cor_pista(j: int) -> Color: return Color(1.0 if velho else 0.0, kk[j], hw[j] / 20.0, 0.0 if mu[j] else 1.0)
func _cor_de(_j: int, k: Color) -> Color: return k
func _p_calcada(j: int, s: float) -> PackedVector2Array: return _ord([Vector2(s * (hw[j] + .28), .16), Vector2(s * (hw[j] + LAT), .17)])
func _p_meiofio(j: int, s: float) -> PackedVector2Array: return _ord([Vector2(s * hw[j], 0), Vector2(s * (hw[j] + .02), .15), Vector2(s * (hw[j] + .28), .16)])
func _p_saia(j: int, s: float) -> PackedVector2Array: return _ord([Vector2(s * (hw[j] + LAT), .17), Vector2(s * (hw[j] + LAT + .01), -.5)])
func _fitas(i0: int, i1: int) -> void:
	var m := Molde.new(); m.no("pista_%d" % (i0 / 48)); fita(m, "pista", i0, i1, _abaulada, _cor_pista, _u_lat)
	for s: float in [-1.0, 1.0]:
		m.no("pista_%d" % (i0 / 48)); fita(m, "calcada_pista", i0, i1, _p_calcada.bind(s), _cor_de.bind(Color("#d2ccc0")), _u_mod, -s)
		m.no("meiofio_%d" % (i0 / 48)); fita(m, "concreto", i0, i1, _p_meiofio.bind(s), _cor_de.bind(Color("#bdb7ab")), _u_lat); var i := i0
		while i < i1:      # a saia fecha o degrau entre a calçada da pista e o terreno; no viaduto quem fecha é a viga
			if alto(i): i += 1; continue
			var j := i + 1; while j < i1 and not alto(j): j += 1
			fita(m, "concreto", i, j, _p_saia.bind(s), _cor_de.bind(Color("#b5afa3")), _u_saia); i = j
	guarda(m)
static func _ord(q: Array) -> PackedVector2Array:
	if q[0].x > q[-1].x: q.reverse()
	return PackedVector2Array(q)
func _pontes() -> void:
	var m := Molde.new(); var cl := Color("#d9d3c5")
	for r: Array in pontes:
		for i in range(r[0], r[1]):
			var a := vz(i); var b := vz(a + 1)
			for s: float in [-1.0, 1.0]:
				var A := C[a] + NR[a] * s * (hw[a] + LAT); var B := C[b] + NR[b] * s * (hw[b] + LAT); if s > 0.0: var x := A; A = B; B = x
				var ya := yt[b] if s > 0.0 else yt[a]; var yb := yt[a] if s > 0.0 else yt[b]; m.no("ponte_%d" % (i / 48)); m.quad("concreto", Vector3(B.x, yb - 1.5, B.y), Vector3(A.x, ya - 1.5, A.y), Vector3(A.x, ya + .17, A.y), Vector3(B.x, yb + .17, B.y), cl); m.quad("concreto", Vector3(A.x, ya - 1.5, A.y), Vector3(B.x, yb - 1.5, B.y), Vector3(B.x, yb + .17, B.y), Vector3(A.x, ya + .17, A.y), cl)
				var P := C[a] + NR[a] * s * (hw[a] + CALC - .12); var Q := C[b] + NR[b] * s * (hw[b] + CALC - .12); var mi := (P + Q) * .5; var l := P.distance_to(Q); var g := atan2(-(Q - P).y, (Q - P).x); var ym := (yt[a] + yt[b]) * .5 + .16
				m.no("guarda_%d_%d" % [i / 48, int(s)]); m.caixa("pedra", Vector3(mi.x, ym + .98, mi.y), Vector3(l + .06, .16, .34), cl, "xXyYzZ", g); m.caixa("pedra", Vector3(mi.x, ym + .1, mi.y), Vector3(l + .06, .2, .3), cl, "xXYzZ", g)
				for t: float in [.125, .375, .625, .875]: var w := P.lerp(Q, t); m.torno("pedra", PackedVector2Array([Vector2(.07, 0), Vector2(.11, .2), Vector2(.05, .42), Vector2(.08, .72)]), Vector3(w.x, ym + .18, w.y), cl, 6)
				if i % 4 == 0: m.caixa("pedra", Vector3(P.x, ym + .6, P.y), Vector3(.46, 1.2, .46), cl, "xXyYzZ", g)
	guarda(m)

# ---------------------------------------------------------------- dados da corrida
var linha := PackedFloat32Array(); var curva := PackedFloat32Array()
## Linha de corrida de menor curvatura e raio dela, como em tools/linha.py.
func _racing() -> void:
	var o := PackedFloat32Array(); o.resize(n); var lim := PackedFloat32Array(); for i in n: lim.append(hw[i] - 1.5)
	for p: int in [16, 8, 4, 2, 1]:
		var vai := PackedInt32Array(); var vem := PackedInt32Array()
		for i in n: vai.append(vz(i + p)); vem.append(vz(i - p))
		for v in 110:
			var P := PackedVector2Array(); P.resize(n)
			for i in n: P[i] = C[i] + NR[i] * o[i]
			for i in n: o[i] = clampf(o[i] + .5 * ((P[vai[i]] + P[vem[i]]) * .5 - P[i]).dot(NR[i]), -lim[i], lim[i])
	var R := PackedFloat32Array()
	for i in n: var u := clampi(i, 4, n - 5) if aberta else i; var h := vz(u - 4); var j := vz(u + 4); var a := C[h] + NR[h] * o[h]; var b := C[u] + NR[u] * o[u]; var e := C[j] + NR[j] * o[j]; R.append(clampf(a.distance_to(b) * b.distance_to(e) * e.distance_to(a) / maxf(2.0 * absf((b - a).cross(e - a)), 1e-3), 5.0, 400.0))
	linha = o; curva = R
var sombra := {}
## Onde a rua está na sombra de um prédio em cada horário: três letras (esquerda, centro, direita) a cada quatro metros.
func _sombras() -> void:
	var b := caixa(C).grow(150.0); var w := ceili(b.size.x / 4.0) + 1; var hh := ceili(b.size.y / 4.0) + 1; var t := PackedFloat32Array(); t.resize(w * hh)
	for o in casas:
		var r := caixa(o.p); var topo := alt(o.c.x, o.c.y) + o.h
		for x in range(maxi(0, floori((r.position.x - b.position.x) / 4.0)), mini(w - 1, ceili((r.end.x - b.position.x) / 4.0)) + 1): for z in range(maxi(0, floori((r.position.y - b.position.y) / 4.0)), mini(hh - 1, ceili((r.end.y - b.position.y) / 4.0)) + 1):
			if topo > t[z * w + x] and Geometry2D.is_point_in_polygon(b.position + Vector2(x, z) * 4.0, o.p): t[z * w + x] = topo
	var vt := PackedFloat32Array(); var vb := PackedFloat32Array()      # os viadutos vizinhos fazem sombra, mas a luz passa por baixo deles
	if altas.size(): vt.resize(w * hh); vb.resize(w * hh)
	for r in altas:
		for i in range(0, r.n - 1, 2):
			if r.modo(i) < 2: continue
			var e := int(r.hw[i] / 4.0) + 1; var cx := roundi((r.C[i].x - b.position.x) / 4.0); var cz := roundi((r.C[i].y - b.position.y) / 4.0)
			for x in range(maxi(0, cx - e), mini(w - 1, cx + e) + 1):
				for z in range(maxi(0, cz - e), mini(hh - 1, cz + e) + 1):
					if absf((b.position + Vector2(x, z) * 4.0 - r.C[i]).dot(r.NR[i])) < r.hw[i] + .5: vt[z * w + x] = r.y[i] + Viaduto.ALTO; vb[z * w + x] = r.y[i] - Viaduto.GROSSO if r.modo(i) == 2 else -INF
	for e: Array in [["manha", 36.0, -80.0], ["meio", 57.0, 15.0], ["tarde", 24.0, 100.0], ["por", 9.5, 104.0]]:
		var az := deg_to_rad(e[2]); var u := Vector2(-sin(az), cos(az)); var tg := tan(deg_to_rad(e[1])); var s := ""; var al := minf(140.0, 70.0 / tg)
		for i in range(0, n, 2):
			for f: float in [-.55, 0.0, .55]:
				var p := C[i] + NR[i] * hw[i] * f - b.position; var y := yt[i] + .5; var d := 4.0; var so := "0"
				while d < al:
					var q := p + u * d; var x := roundi(q.x / 4.0); var z := roundi(q.y / 4.0)
					if x < 0 or z < 0 or x >= w or z >= hh: break
					var k := z * w + x; var yy := y + d * tg; if t[k] > yy or vt.size() and vt[k] > yy and vb[k] < yy: so = "1"; break
					d += 3.5
				s += so
		sombra[e[0]] = s
var itens := {}
func _itens() -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = int(receita.get("semente", 1)) + 3; var passo := L / (n - 1 if aberta else n); var s0 := il * passo if aberta else 0.0; var comp := (ic - il) * passo if aberta else L; var oc := [s0] if not aberta else [s0, ic * passo]
	var cx := []; var tu := []; var mo := []; var po := []; var lo := []; var reto := []; var nq := maxi(4, roundi(comp / 360.0)); var i0 := il if aberta else 0; var i1 := ic if aberta else n
	for q in nq: var s := s0 + comp * (q + .45) / nq; cx.append(snappedf(s, .1)); oc.append(s)
	for i in range(i0, i1): if kk[i] < .05: reto.append(i)
	if reto.is_empty(): reto = range(i0, i1)
	var livre_ := func(s: float, d: float) -> bool: return oc.all(func(q): return (absf(s - q) if aberta else minf(absf(s - q), L - absf(s - q))) > d)
	for q in maxi(4, roundi(comp / 300.0)): for v in 80:
		var i: int = reto[rg.randi() % reto.size()]; var s := i * passo
		if livre_.call(s, 45.0 if v < 50 else 30.0) and range(14).all(func(j): return kk[vz(i + j)] < .1): tu.append([s, snappedf(rg.randf_range(-.5, .5) * hw[i], .01)]); oc.append(s); break
	for q in maxi(5, roundi(comp / 190.0)): for v in 80:
		var i := i0 + rg.randi() % (i1 - i0); var s := i * passo
		if livre_.call(s, 26.0): mo.append([s, snappedf(rg.randf_range(-.55, .55) * hw[i], .01), rg.randi_range(5, 7)]); oc.append(s); break
	for q in maxi(3, roundi(comp / 420.0)): for v in 80:
		var i: int = reto[rg.randi() % reto.size()]; var s := i * passo
		if livre_.call(s, 30.0) and not nap[i]: (po if rg.randf() < .6 else lo).append([s, snappedf(rg.randf_range(-.5, .5) * hw[i], .01)]); oc.append(s); break
	itens = {"caixas": cx, "turbos": tu, "moedas": mo, "pocas": po, "lombadas": lo}
var placas: Array = []; var publico: Array = []; var inst: Array = []; var varandas: Array = []; var vida := {"passeio": [], "transito": []}
func _fecha() -> void:
	var x := []; var y := []; var z := []; var w := []; var rs := []
	for i in n: x.append(C[i].x); y.append(yt[i] + .04); z.append(C[i].y); w.append(hw[i])
	for i in n: if rs.is_empty() or rs[-1][1] != c.nomes[nome[i]]: if nome[i] or rs.is_empty(): rs.append([i, c.nomes[nome[i]]])
	var par := []; par.resize(n); par.fill(1.0 if velho else 0.0); var ag := []
	for p: PackedVector2Array in aguas: if area(p) > 250.0: ag.append(Array(p).map(func(v): return [v.x, v.y]))
	J = {"id": "rua", "passo_sombra": 2, "sombra": sombra, "nome": receita.get("titulo", ""), "bairro": receita.bairro if receita.get("bairro", "") != "" else receita.get("cidade", ""), "voltas": 1 if aberta else receita.get("voltas", 2), "calc": [CALC, CALC], "fechado": not aberta, "comprimento": L, "largada": il * L / (n - 1) if aberta else 0.0, "chegada": ic * L / (n - 1) if aberta else 0.0, "passo": L / (n - 1 if aberta else n), "x": x, "y": y, "z": z, "hw": w, "par": par, "linha": Array(linha), "raio": Array(curva), "ruas": rs, "placas": placas, "marcos": [], "publico": publico, "inst": inst, "mapa": mapa, "varandas": varandas, "vida": vida, "agua": ag, "mar": mar, "ilhas": []}
	var fam := []
	for m in marcos:
		if m.fora or m.nome == "": continue
		var v := perto(m.c); if v.x - m.raio > 130.0 or aberta and (int(v.y) <= il or int(v.y) >= ic): continue
		fam.append({"nome": m.nome, "texto": m.texto, "s": snappedf(v.y * J.passo, .1), "x": snappedf(m.c.x, .1), "z": snappedf(m.c.y, .1)})
	fam.sort_custom(func(a, b): return a.s < b.s); J.marcos = fam
	J.merge(itens)
