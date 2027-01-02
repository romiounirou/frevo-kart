class_name MapaCidade extends Control
## O mapa inteiro do Recife e de Olinda: água, verde, ruas, casas e nomes, tirados de dados/cidade.bin. Arrasta, aproxima com a roda, com dois dedos ou com o controle.
## As malhas nascem em outra linha de execução, só as do pedaço que está na tela. Quem usa decide o que fazer com o toque: tocou.
signal tocou(p: Vector2)
const FUNDO := Color("#18306f"); const AGUA := Color("#2f86d6"); const CORES := {"verde": Color("#1f5a63"), "mangue": Color("#1b4d52"), "areia": Color("#c9ab74"), "agua": AGUA}
const TELHA := 1024.0      # lado, em metros, de cada pedaço das ruas pequenas
const LARG := [13.0, 11.0, 10.0, 8.5, 6.5, 6.0, 6.5, 6.5, 5.0, 4.0]
const ZMIN := .034; const ZMAX := 3.2
var c: Cidade
var centro := Vector2(1500, -500); var escala := .045      # o que está no meio da tela, em metros da cidade, e quantos pontos vale um metro
var volta := PackedVector2Array(); var rua := PackedVector2Array()      # a volta acesa e a rua escolhida
var caminho := PackedVector2Array():      # a linha até o destino, em metros da cidade: passa por baixo dos nomes
	set(v):
		if v != caminho: caminho = v; _redes()
var livre := Rect2(0, 0, 1, 1)      # parte da tela que os painéis não cobrem, em frações: é nela que a volta se enquadra
var mexe := true      # aceita arrastar e aproximar
var largada := Vector2.INF; var _t := 0.0
var _alvo := []; var _mat: Array[ShaderMaterial] = []; var _cam: Array[Control] = []; var _grande := {}; var _chao := {}; var _ruas := {}; var _casas := {}; var _bairros := []; var _nomes := []
var _fila: Array = []; var _trava := Mutex.new(); var _sinal := Semaphore.new(); var _fio: Thread; var _fim := false; var _prontos: Array = []; var _pedidos := {}
func _ready() -> void:
	clip_contents = true; focus_mode = FOCUS_NONE; texture_filter = TEXTURE_FILTER_LINEAR
	for i in 7:      # chão, casas, contorno das ruas, ruas pequenas, ruas grandes, volta ou caminho, e letras
		var k := Control.new(); k.mouse_filter = MOUSE_FILTER_IGNORE; k.set_anchors_and_offsets_preset(PRESET_FULL_RECT); k.draw.connect(_des.bind(i)); add_child(k); _cam.append(k); var m: ShaderMaterial = null
		if i in [2, 3, 4]: m = ShaderMaterial.new(); m.shader = preload("res://shaders/mapa_linha.gdshader"); k.material = m
		_mat.append(m)
	_fio = Thread.new(); _fio.start(_trabalha)
func _exit_tree() -> void:
	_fim = true; _sinal.post()
	if _fio and _fio.is_started(): _fio.wait_to_finish()
	_fio = null
func pronto() -> bool: return c != null and _grande.size() > 0

# ---------------------------------------------------------------- em outra linha: malhas
func _trabalha() -> void:
	var k := Cidade.eu()
	if k == null: return
	for q: String in ["agua", "verde", "mangue", "areia"]: var v := k.secao("mapa_" + q).to_vector2_array(); _entrega("chao", q, [v if q != "agua" else _mar(v)])
	var g := [[], []]
	for t in k.de.size(): if k.classe[t] < 4: g[0 if k.classe[t] < 2 else 1].append(t)
	_entrega("grande", 0, _linhas(k, g[0])); _entrega("grande", 1, _linhas(k, g[1])); _lugares(k); _trava.lock(); _prontos.append(["cidade", k]); _trava.unlock()
	while not _fim:
		_sinal.wait(); _trava.lock(); var p = _fila.pop_front() if _fila.size() else null; _trava.unlock()
		if p == null or _fim: continue
		if p[0] == "ruas":
			var r := Rect2(Vector2(p[1]) * TELHA, Vector2.ONE * TELHA); var l := []; var fino := []
			for t in k.trechos_em(r):
				if k.classe[t] < 4 or not r.has_point(k.vert[k.ini[t]]): continue      # cada rua pertence a um pedaço só: o do primeiro ponto dela
				(l if k.classe[t] < 9 else fino).append(t)
			_entrega("ruas", p[1], [_linhas(k, l), _linhas(k, fino)])
		else: _entrega("casas", p[1], [_predios(k, p[1])])
## Os dados acabam alguns quilômetros mar adentro: daí em diante, e ao norte e ao sul do recorte, o mar continua.
func _mar(v: PackedVector2Array) -> PackedVector2Array:
	var b := Obra.caixa(v); var l := []; var lon := 60000.0; var tira := func(x0: float, y0: float, x1: float, y1: float) -> void: for p in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y0), Vector2(x1, y1), Vector2(x0, y1)]: v.append(p)
	for lado in [b.position.y, b.end.y]:
		var xs := []
		for i in range(0, v.size(), 3): for j in 3: if absf(v[i + j].y - lado) < 1.0 and absf(v[i + (j + 1) % 3].y - lado) < 1.0: xs.append([maxf(v[i + j].x, v[i + (j + 1) % 3].x), minf(v[i + j].x, v[i + (j + 1) % 3].x)])
		xs.sort(); xs.reverse(); var x := b.end.x
		for e in xs: if e[0] > x - 3.0: x = minf(x, e[1])
		l.append([x, lado, signf(lado - b.get_center().y)])
	for e in l: tira.call(e[0], e[1], b.end.x, e[1] + e[2] * lon)
	tira.call(b.end.x, b.position.y - lon, b.end.x + lon, b.end.y + lon); return v
func _entrega(o: String, q: Variant, a: Array) -> void: _trava.lock(); _prontos.append([o, q, a]); _trava.unlock()
func _linhas(k: Cidade, l: Array) -> Array:
	var v := PackedVector2Array(); var u := PackedVector2Array(); var cor := PackedColorArray(); var ix := PackedInt32Array()
	for t: int in l:
		var p := k.linha(t); var n := p.size(); if n < 2: continue
		var b := v.size(); var meia := float(LARG[mini(k.classe[t], 9)]) * .5; var a := Color(1, 1, 1, meia / 32.0)
		for i in n:
			var d0 := (p[i] - p[i - 1]).normalized() if i else Vector2.ZERO; var d1 := (p[i + 1] - p[i]).normalized() if i < n - 1 else Vector2.ZERO; var d := (d0 + d1).normalized(); var w := Vector2(-d.y, d.x); var e := 1.0
			if i and i < n - 1: e = 1.0 / maxf(w.dot(Vector2(-d1.y, d1.x)), .5)
			var q := p[i] - (d1 if i == 0 else -d0 if i == n - 1 else Vector2.ZERO) * meia * .8      # a ponta avança um pouco e fecha a esquina
			v.append(q); v.append(q); u.append(-w * e); u.append(w * e); cor.append(a); cor.append(a)
			if i: var z := b + i * 2; ix.append_array([z - 2, z - 1, z, z - 1, z + 1, z])
	return [v, u, cor, ix]
func _predios(k: Cidade, q: Vector2i) -> PackedVector2Array:
	var v := PackedVector2Array()
	for e: Array in k.predios(q):
		var p: PackedVector2Array = e[0]
		for i in Obra.triangula(p): v.append(p[i])
	return v
## Centro de cada bairro, pela média das ruas, e quantos metros de rua ele tem.
func _lugares(k: Cidade) -> void:
	var s := []; var m := PackedFloat32Array(); m.resize(k.bairros.size()); s.resize(k.bairros.size()); s.fill(Vector2.ZERO)
	for t in k.de.size(): if k.classe[t] < 9: var b := k.bairro_de[t]; s[b] += k.vert[k.ini[t]] * k.comp[t]; m[b] += k.comp[t]
	var l := []
	for b in m.size(): if m[b] > 1500.0 and k.bairros[b] != "": l.append([k.bairros[b], s[b] / m[b], m[b]])
	l.sort_custom(func(x, y): return x[2] > y[2]); _entrega("lugares", 0, l)
func _malha2(v: PackedVector2Array, u := PackedVector2Array(), cor := PackedColorArray(), ix := PackedInt32Array()) -> ArrayMesh:
	if v.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v
	if u.size(): a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = cor; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func _recebe() -> void:
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 4000:
		_trava.lock(); var e = _prontos.pop_front() if _prontos.size() else null; _trava.unlock()
		if e == null: return
		match e[0]:
			"cidade": c = e[1]
			"chao": _chao[e[1]] = _malha2(e[2][0])
			"grande": _grande[e[1]] = _malha2(e[2][0], e[2][1], e[2][2], e[2][3])
			"lugares": _bairros = e[2]
			"ruas": _ruas[e[1]] = [_malha2(e[2][0][0], e[2][0][1], e[2][0][2], e[2][0][3]), _malha2(e[2][1][0], e[2][1][1], e[2][1][2], e[2][1][3])]
			"casas": _casas[e[1]] = _malha2(e[2][0])
		_redes()
func _pede(o: String, k: Vector2i) -> void:
	var ch := [o, k]; if _pedidos.has(ch): return
	_pedidos[ch] = true; _trava.lock(); _fila.append(ch); _trava.unlock(); _sinal.post()

# ---------------------------------------------------------------- vista
func meio() -> Vector2: return size * .5
func na_tela(p: Vector2) -> Vector2: return (p - centro) * escala + meio()
func no_mapa(q: Vector2) -> Vector2: return (q - meio()) / escala + centro
func janela() -> Rect2: return Rect2(centro - meio() / escala, size / escala)
func aproxima(f: float, q: Vector2) -> void:
	var p := no_mapa(q); _alvo = []; escala = clampf(escala * f, ZMIN, ZMAX); centro = p - (q - meio()) / escala; _segura(); _redes()
func anda(d: Vector2) -> void: _alvo = []; centro -= d / escala; _segura(); _redes()
func _segura() -> void: centro = centro.clamp(Vector2(-8200, -11500), Vector2(8200, 10500))
## Voa até enquadrar um retângulo da cidade na parte livre da tela.
func voa(r: Rect2, folga := 1.25) -> void:
	var z := size * livre.size; var e := clampf(minf(z.x / maxf(r.size.x, 60.0), z.y / maxf(r.size.y, 60.0)) / folga, ZMIN, ZMAX); _alvo = [r.get_center() - (livre.get_center() - Vector2(.5, .5)) * size / e, e]
## arcos: os trechos da volta, para os nomes dessas ruas ficarem do lado de fora dela.
var _acesos := {}; var _miolo := Vector2.ZERO; var _minha := 0
func acende(v: PackedVector2Array, r: PackedVector2Array, l: Vector2, arcos := [], nome := 0) -> void:
	volta = v; rua = r; largada = l; _acesos = {}; _minha = nome; _tn = 0.0
	for a: int in arcos: _acesos[a >> 1] = true
	if v.size(): _miolo = Obra.caixa(v).get_center()
	_redes()
func _redes() -> void: for k in _cam: k.queue_redraw()
var _tn := 0.0
func _process(d: float) -> void:
	_t += d; _recebe()
	if _alvo.size():
		var f := 1.0 - exp(-4.2 * d); var e := exp(lerpf(log(escala), log(_alvo[1]), f)); var p0 := na_tela(_alvo[0]); escala = e; centro = _alvo[0] - (p0.lerp(meio(), f) - meio()) / escala
		if absf(escala / float(_alvo[1]) - 1.0) < .002 and na_tela(_alvo[0]).distance_to(meio()) < .6: escala = _alvo[1]; centro = _alvo[0]; _alvo = []
		_redes()
	var w := janela().grow(40.0 / escala)
	if c:
		if escala > .11: for x in range(floori(w.position.x / TELHA), floori(w.end.x / TELHA) + 1): for y in range(floori(w.position.y / TELHA), floori(w.end.y / TELHA) + 1): if not _ruas.has(Vector2i(x, y)): _pede("ruas", Vector2i(x, y))
		if escala > .55: for x in range(floori(w.position.x / c.tam), floori(w.end.x / c.tam) + 1): for y in range(floori(w.position.y / c.tam), floori(w.end.y / c.tam) + 1): if c.tem_quadra(Vector2i(x, y)) and not _casas.has(Vector2i(x, y)): _pede("casas", Vector2i(x, y))
	_tn -= d
	if _tn <= 0.0 and c: _tn = .12; _escolhe_nomes()
	if volta.size() or largada != Vector2.INF: _cam[5].queue_redraw()
	for k in [[2, 1.5, Color("#0f2052")], [3, 0.0, Color("#6c86dc")], [4, 0.0, Color("#dfe7ff")]]:
		_mat[k[0]].set_shader_parameter("escala", escala); _mat[k[0]].set_shader_parameter("extra", k[1]); _mat[k[0]].set_shader_parameter("cor", Color(k[2], clampf((escala - .11) / .07, 0.0, 1.0) if k[0] == 3 else 1.0)); _mat[k[0]].set_shader_parameter("minimo", .85 if k[0] == 4 else .55)
func _visiveis(d: Dictionary, lado: float) -> Array:
	var r := []; var w := janela(); for k: Vector2i in d: if d[k] and w.intersects(Rect2(Vector2(k) * lado, Vector2.ONE * lado).grow(260.0)): r.append(d[k])
	return r
func _des(i: int) -> void:
	var k := _cam[i]; var z := size; if z.x < 10.0: return
	var tr := Transform2D(Vector2(escala, 0), Vector2(0, escala), meio() - centro * escala)
	if i == 0: k.draw_rect(Rect2(Vector2.ZERO, z), FUNDO)
	if i < 5: k.draw_set_transform_matrix(tr)
	match i:
		0:
			for q: String in ["areia", "verde", "mangue", "agua"]: if _chao.get(q): k.draw_mesh(_chao[q], null, Transform2D.IDENTITY, CORES[q])
		1:
			if escala > .55: for m in _visiveis(_casas, c.tam): k.draw_mesh(m, null, Transform2D.IDENTITY, Color(Color("#3f5bb5"), clampf((escala - .55) / .2, 0.0, 1.0)))
		2:      # contorno escuro: separa as ruas do chão e umas das outras
			if escala > .3: for m in _visiveis(_ruas, TELHA): if m[0]: k.draw_mesh(m[0], null)
			for g in [1, 0]: if _grande.get(g): k.draw_mesh(_grande[g], null)
		3:
			if escala > .11: for m in _visiveis(_ruas, TELHA): if m[0]: k.draw_mesh(m[0], null)
			if escala > .8: for m in _visiveis(_ruas, TELHA): if m[1]: k.draw_mesh(m[1], null)
		4:
			for g in [1, 0]: if _grande.get(g): k.draw_mesh(_grande[g], null)
		5: _des_caminho(k); _des_volta(k); _des_alfinete(k)
		6: _des_nomes(k)
func _des_caminho(k: Control) -> void:
	var v := PackedVector2Array(); var ult := Vector2(-999, -999)
	for p in caminho: var q := na_tela(p); if q.distance_to(ult) > 3.0: v.append(q); ult = q
	if v.size() > 1: k.draw_polyline(v, Des.TINTA, 10.0, true); k.draw_polyline(v, Des.OURO, 6.0, true)
func _grossa() -> float: return clampf(escala * 9.0, 5.0, 16.0)
func _des_volta(k: Control) -> void:
	if volta.size() < 2: return
	var v := PackedVector2Array(); for p in volta: v.append(na_tela(p))
	var w := _grossa(); k.draw_polyline(v, Des.TINTA, w + 8.0, true); k.draw_polyline(v, Color.WHITE, w + 3.5, true); k.draw_polyline(v, Des.BRASA, w, true)
	if rua.size() > 1:
		var r := PackedVector2Array(); for p in rua: r.append(na_tela(p))
		k.draw_polyline(r, Des.OURO, w, true)
	var tot := 0.0; for i in range(1, v.size()): tot += v[i].distance_to(v[i - 1])
	var vez := [Color.TRANSPARENT, Des.AZUL, Des.VERDE]
	for j in [2, 1, 0]:      # o piloto escolhido puxa a fila
		var s := fposmod(_t * .055 - j * .022, 1.0) * tot
		for i in range(1, v.size()):
			var d := v[i].distance_to(v[i - 1])
			if s > d: s -= d; continue
			var p := v[i - 1].lerp(v[i], s / maxf(d, .01)); var g := 17.0 if j == 0 else w * .7 + 2.0; Des.disco(k, p, g + 3.0, Des.TINTA); Des.disco(k, p, g + .5, vez[j] if j else Color.WHITE)
			if j == 0: Des.disco(k, p, g - 2.0, Des.AZUL); Des.rosto(k, Jogo.piloto, Rect2(p - Vector2(16, 17), Vector2(32, 32)), Color.WHITE, 0.0)
			break
	if volta[0].distance_to(volta[-1]) > 1.0:      # de ponta a ponta: a bandeira da chegada
		var p := v[-1]; var g := clampf(w * .62 + 4.0, 9.0, 15.0); Des.disco(k, p, g + 4.0, Des.TINTA); Des.disco(k, p, g + 1.5, Color.WHITE); var q := g * .62
		for i in 3: for j in 3: if (i + j) % 2 == 0: k.draw_rect(Rect2(p + Vector2(i - 1.5, j - 1.5) * q, Vector2(q, q)), Des.TINTA)
## O alfinete do lugar escolhido: a largada da volta, o destino ou o ponto de onde sair.
func _des_alfinete(k: Control) -> void:
	if largada == Vector2.INF: return
	var p := na_tela(largada) + Vector2(0, -4.0 - absf(sin(_t * 3.0)) * 5.0)
	for q in [[3.0, Des.TINTA], [0.0, Des.VERM]]: var g: float = q[0]; Des.tri(k, PackedVector2Array([p + Vector2(0, g * 1.6), p + Vector2(-9.5 - g, -17), p + Vector2(9.5 + g, -17)]), q[1]); Des.disco(k, p + Vector2(0, -21), 12.0 + g, q[1])
	Des.disco(k, p + Vector2(0, -21), 5.0, Color.WHITE)

# ---------------------------------------------------------------- nomes de bairro e de rua
func _escolhe_nomes() -> void:
	var l := []; var ja: Array[Rect2] = []; var w := janela(); var f := Des.g(); var cabe := func(r: Rect2) -> bool:
		for q in ja: if q.intersects(r): return false
		return true
	var es := []
	if escala > .062:      # os pontos famosos vêm primeiro: uma estrela e, se couber, o nome
		var tam := int(clampf(12.0 + escala * 9.0, 14.0, 21.0))
		for k: String in _famosos():
			var m: Dictionary = c.marcos[k]; var q := Vector2(m.x, m.z); if not w.has_point(q): continue
			var p := na_tela(q); var r := Rect2(p - Vector2(12, 12), Vector2(24, 24)); if not cabe.call(r): continue
			ja.append(r); es.append([k, q])
			if escala > .16: var lg := Des.larg(f, m.nome, tam); var rn := Rect2(p.x - lg * .5 - 4, p.y + 12, lg + 8, tam * 1.15); if cabe.call(rn): ja.append(rn); l.append([m.nome, q + Vector2(0, 14.0 + tam * .48) / escala, 0.0, tam, Des.OURO])
	if es != _estrelas: _estrelas = es; _cam[6].queue_redraw()
	if escala < .55:
		var tam := int(clampf(13.0 + escala * 24.0, 14.0, 24.0))
		for b in _bairros:
			if not w.has_point(b[1]): continue
			var p := na_tela(b[1]); var lg := Des.larg(f, b[0], tam); var r := Rect2(p.x - lg * .5 - 5, p.y - tam * .8, lg + 10, tam * 1.25)
			if cabe.call(r): ja.append(r); l.append([b[0], b[1], 0.0, tam, Color(1, 1, 1, .95)])
			if l.size() > 46: break
	if escala > .30:
		var g := {}; var ts := c.trechos_em(w); if ts.size() < 6000:
			for t in ts:
				if c.classe[t] > 8 or c.nome_de[t] == 0 or (escala < .55 and c.classe[t] > 2) or (escala < .9 and c.classe[t] > 3 and c.comp[t] * escala < 60.0): continue
				var nm := c.nome_de[t]; var m := c.meio(t); if not w.has_point(m): continue
				var v: float = c.comp[t] + (9 - c.classe[t]) * 22.0 + (9000.0 if nm == _minha else 5000.0 if _acesos.has(t) else 0.0)
				if not g.has(nm) or v > g[nm][0]: g[nm] = [v, t, m]
		var ks := g.keys(); ks.sort_custom(func(x, y): return g[x][0] > g[y][0]); var tam := int(clampf(12.0 + escala * 5.0, 14.0, 22.0))
		for nm: int in ks:
			if l.size() > 60: break
			var e: Array = g[nm]; var p := c.linha(e[1]); var m: Vector2 = e[2]; var i := 1; var md := INF
			for q in range(1, p.size()): var d := Geometry2D.get_closest_point_to_segment(m, p[q - 1], p[q]).distance_to(m); if d < md: md = d; i = q
			var a := (p[i] - p[i - 1]).angle(); if a > PI * .5 + .05: a -= PI
			elif a < -PI * .5 + .05: a += PI
			var s: String = c.nomes[nm]; var lg := Des.larg(f, s, tam); var ac: bool = _acesos.has(e[1]); if not ac and lg > maxf(c.comp[e[1]] * escala * 3.0, 90.0): continue
			if ac: var fora := Vector2(-sin(a), cos(a)); m += fora * (signf(fora.dot(m - _miolo)) * (_grossa() * .5 + 9.0 + tam * .55) / escala)      # as ruas da volta escrevem o nome do lado de fora: o traço laranja fica inteiro
			var h := Vector2(absf(cos(a)) * lg + absf(sin(a)) * tam, absf(sin(a)) * lg + absf(cos(a)) * tam); var r := Rect2(na_tela(m) - h * .5, h)
			if cabe.call(r): ja.append(r); l.append([s, m, a, tam, Des.OURO if nm == _minha and ac else Color.WHITE])
	if l != _nomes: _nomes = l; _cam[6].queue_redraw()
var _estrelas := []; var _ordem := []
## Na ordem do arquivo, que é a de importância: quando duas estrelas caem no mesmo lugar, fica a primeira.
func _famosos() -> Array:
	if _ordem.is_empty() and c: _ordem = c.marcos.keys().filter(func(k): return c.marcos[k].nome)
	return _ordem
## A estrela debaixo do dedo, ou "".
func estrela(p: Vector2) -> String:
	var q := na_tela(p); var m := 24.0; var r := ""
	for e: Array in _estrelas: var d := na_tela(e[1]).distance_to(q); if d < m: m = d; r = e[0]
	return r
func _des_nomes(k: Control) -> void:
	for e: Array in _estrelas:
		var p := na_tela(e[1])
		for z: Array in [[13.5, Color("#0d1c49")], [9.5, Des.OURO]]:
			var v := PackedVector2Array(); for i in 10: v.append(p + Vector2.from_angle((i - 1) * TAU / 10.0 - PI * .5) * (z[0] * (.47 if i % 2 == 0 else 1.0)))
			Des.leque(k, p, v, z[1])
	for e in _nomes: Des.texto(k, Des.g(), na_tela(e[1]) + Vector2(-sin(e[2]), cos(e[2])) * e[3] * .34, e[0], e[3], e[4], {al = 1, ow = 7, giro = e[2], oc = Color("#0d1c49")})

# ---------------------------------------------------------------- dedos, mouse
var _dedos := {}; var _arr := false; var _p0 := Vector2.ZERO; var _t0 := 0.0; var _foi := false; var _vel := Vector2.ZERO
func _gui_input(e: InputEvent) -> void:
	if not mexe: return
	if e is InputEventMagnifyGesture: aproxima(e.factor, e.position); accept_event()
	elif e is InputEventPanGesture: anda(-e.delta * 18.0); accept_event()
	elif e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed: aproxima(1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, e.position); accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if e.pressed: _arr = true; _foi = false; _p0 = e.position; _t0 = _t
			elif _arr:
				_arr = false
				if not _foi and _t - _t0 < .6 and _dedos.size() < 2: tocou.emit(no_mapa(e.position))
	elif e is InputEventMouseMotion and _arr and _dedos.size() < 2:
		if _foi or e.position.distance_to(_p0) > 9.0: _foi = true; anda(e.relative); accept_event()
func _input(e: InputEvent) -> void:
	if not mexe or not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed: _dedos[e.index] = e.position
		else: _dedos.erase(e.index)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		if _dedos.size() == 2:      # dois dedos: afastar aproxima
			var o: Vector2 = Vector2.ZERO; for k in _dedos: if k != e.index: o = _dedos[k]
			var d0: float = _dedos[e.index].distance_to(o); var d1: float = e.position.distance_to(o); _foi = true; var inv := get_global_transform_with_canvas().affine_inverse()
			if d0 > 8.0: aproxima(clampf(d1 / d0, .8, 1.25), inv * ((e.position + o) * .5)); anda((e.position - _dedos[e.index]) * .5)
		_dedos[e.index] = e.position
