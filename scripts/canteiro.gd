class_name Canteiro extends Node3D
## O canteiro de obras da cidade aberta: ergue as quadras à frente de quem dirige, em outras linhas de execução, e desmonta as que ficaram para trás.
## De perto, a quadra inteira: parede, janela, calçada, árvore e poste. De longe, o volume das casas e o chão.
var ac: Acervo; var p: Pista
var vivas := {}             # quadra de perto já pronta: Vector2i -> Quadra (o que se consulta enquanto se dirige)
var _nos := {}              # o que está na tela: Vector3i(x, z, detalhe) -> nó
var _quero := {}; var _fila := []; var _obra := {}; var _feitas := []; var _trava := Mutex.new(); var _sinal := Semaphore.new(); var _fios: Array[Thread] = []; var _fim := false
var rp := 210.0; var rl := 640.0; var _pend := []; var _t := 0.0; var _centro := Vector2.INF
var erguidas := 0; var ms_fora := 0; var ms_aqui := 0.0; var pior := 0.0      # para os testes
const LADO := Quadra.LADO
signal chegou(k: Vector2i, q: Quadra); signal saiu(k: Vector2i)
var gw := {}; var gc := {}; var gr := {}      # célula de 8 m -> [[quadra, lista]...]: paredes, o que é fechado, e postes. Uma parede na divisa vale dos dois lados dela
func _entra(k: Vector2i, q: Quadra) -> void:
	vivas[k] = q
	for e: Array in [[gw, q.bw], [gc, q.bc], [gr, q.br]]: for b: Vector2i in e[1]: e[0].get_or_add(b, []).append([k, e[1][b]])
	chegou.emit(k, q)
func _sai(k: Vector2i) -> void:
	var q: Quadra = vivas.get(k); if q == null: return
	vivas.erase(k)
	for e: Array in [[gw, q.bw], [gc, q.bc], [gr, q.br]]:
		for b: Vector2i in e[1]:
			var l: Array = e[0].get(b, []); for i in l.size(): if l[i][0] == k: l.remove_at(i); break
			if l.is_empty(): e[0].erase(b)
	saiu.emit(k)

func _init(a: Acervo, perto_m := 210.0, longe_m := 640.0) -> void: ac = a; rp = perto_m; rl = longe_m; name = "Canteiro"
## Quantos operários: no computador sobram núcleos; no celular um ou dois, para a corrida não perder quadros.
func abre(quantos := 0) -> void:
	if quantos <= 0: quantos = clampi(OS.get_processor_count() - 3, 1, 2 if Jogo.movel() else 3)
	for i in quantos: var t := Thread.new(); t.start(_operario, Thread.PRIORITY_LOW); _fios.append(t)
func fecha() -> void:
	_fim = true; for i in _fios.size(): _sinal.post()
	for t in _fios: if t.is_started(): t.wait_to_finish()
	_fios.clear()
func _exit_tree() -> void: fecha()
func _operario() -> void:
	while true:
		_sinal.wait(); if _fim: return
		_trava.lock(); var k = _fila.pop_front(); if k != null: _obra[k] = true
		_trava.unlock(); if k == null: continue
		var q := ergue(ac, k); _trava.lock(); _obra.erase(k); _feitas.append([k, q]); _trava.unlock()
static func ergue(a: Acervo, k: Vector3i) -> Quadra:
	var t := Time.get_ticks_usec(); var q := Quadra.new(a, Vector2i(k.x, k.y), k.z == 1)
	if k.z == 1: q.ergue()
	else: q.de_longe()
	q.gasto = Time.get_ticks_usec() - t; return q
static func celula(x: float, z: float) -> Vector2i: return Vector2i(floori(x / LADO), floori(z / LADO))

# ---------------------------------------------------------------- o que tem de existir agora
## As quadras que fazem falta para quem está em o e vai na velocidade v, da mais urgente para a menos.
func lista(o: Vector2, v := Vector2.ZERO) -> Array:
	var l := []; var f := o + v * 1.6; var m := maxf(rp, rl); var a := celula(o.x - m, o.y - m); var b := celula(o.x + m, o.y + m)
	for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1):
		var r := Rect2(Vector2(x, z) * LADO, Vector2.ONE * LADO); var d := _ate(r, o); var df := minf(d, _ate(r, f))
		if df < rp: l.append([d * .6 + df * .4, Vector3i(x, z, 1)])
		if d < rl and not _coberta(Vector2i(x, z), r): l.append([200.0 + d * 1.5, Vector3i(x, z, 0)])
	l.sort_custom(func(x, y): return x[0] < y[0]); return l.map(func(e): return e[1])
## A quadra fica inteira dentro de um bairro feito à mão? De longe, quem aparece é ele.
var _cob := {}
func _coberta(k: Vector2i, r: Rect2) -> bool:
	if ac.areas.is_empty(): return false
	var v = _cob.get(k); if v == null: v = ac.areas.any(func(a): return a.cobre(r)); _cob[k] = v
	return v
## A conta de cada quadro desenhado. A corrida anda em passos fixos, e um quadro lento pede vários de uma vez: se cada passo gastasse a cota inteira, o quadro seguinte sairia mais lento ainda. Canteiro e bairros dividem a mesma cota.
static var _qd := -1; static var _usado := 0.0; static var pior_quadro := 0.0
static func sobra(ms: float) -> float:
	var f := Engine.get_process_frames(); if f != _qd: _qd = f; _usado = 0.0
	return ms - _usado
static func gastou(desde: int) -> float: var g := (Time.get_ticks_usec() - desde) * .001; _usado += g; pior_quadro = maxf(pior_quadro, _usado); return g
static func _ate(r: Rect2, o: Vector2) -> float: return o.distance_to(Vector2(clampf(o.x, r.position.x, r.end.x), clampf(o.y, r.position.y, r.end.y)))
## A cada quadro, na linha principal: pede o que falta, pendura o que ficou pronto e larga o que ficou para trás. ms: quanto tempo pode gastar.
func passo(o: Vector3, v: Vector3, dt: float, ms := 2.5) -> void:
	_t -= dt; var q := Vector2(o.x, o.z); var tem := sobra(ms); var t0 := Time.get_ticks_usec()
	if _t <= 0.0 or _centro.distance_squared_to(q) > 900.0: _t = .35; _centro = q; _pede(q, Vector2(v.x, v.z)); pior_pede = maxf(pior_pede, (Time.get_ticks_usec() - t0) * .001)
	_recolhe()
	while _pend.size() and (Time.get_ticks_usec() - t0) * .001 < tem: if _pendura(): _pend.pop_front()
	var g := gastou(t0); ms_aqui += g; pior = maxf(pior, g)
var pior_pede := 0.0
func _pede(o: Vector2, v: Vector2) -> void:
	var l := lista(o, v); _quero = {}; for k: Vector3i in l: _quero[k] = true
	var pen := {}; for e: Array in _pend: pen[e[0]] = true
	_trava.lock(); var feitas := {}; for e: Array in _feitas: feitas[e[0]] = true
	_fila = l.filter(func(k): return not (_nos.has(k) or _obra.has(k) or feitas.has(k) or pen.has(k))); var n := _fila.size(); _trava.unlock()
	for i in mini(n, 64): _sinal.post()
	for k: Vector3i in _nos.keys():      # largar só um pouco além do raio, para quem anda na divisa não ficar montando e desmontando
		var r := Rect2(Vector2(k.x, k.y) * LADO, Vector2.ONE * LADO); if _ate(r, o) > (rp if k.z == 1 else rl) + 110.0 and not _quero.has(k): _larga(k)
	ac.poda(o, rl + 500.0)
func _recolhe() -> void:
	_trava.lock(); var l := _feitas; _feitas = []; _trava.unlock()
	for e: Array in l: erguidas += 1; ms_fora += e[1].gasto / 1000; if _quero.has(e[0]): _pend.append([e[0], e[1], null, 0])
func _larga(k: Vector3i) -> void:
	var n: Node3D = _nos[k]; _nos.erase(k); n.queue_free(); if k.z == 1: _sai(Vector2i(k.x, k.y)); _mostra_longe(k, true)
## Uma peça da quadra da vez por chamada: uma malha, ou uma família de árvores e postes. Devolve true quando a quadra ficou inteira.
func _pendura() -> bool:
	var e: Array = _pend[0]; var k: Vector3i = e[0]; var q: Quadra = e[1]
	if e[2] == null: var r := Node3D.new(); r.name = "q_%d_%d_%d" % [k.x, k.y, k.z]; r.position = q.meio_3d(); e[2] = r; r.visible = false; add_child(r); if k.z == 1: _entra(Vector2i(k.x, k.y), q)
	var i: int = e[3]; e[3] += 1
	if i < q.malhas.size():
		var m: Array = q.malhas[i]; var a: ArrayMesh = m[1]; for j in m[2].size(): var mt := Visual.material(m[2][j]); a.surface_set_material(j, mt); if mt and mt.resource_name == "": mt.resource_name = m[2][j]
		var o := MeshInstance3D.new(); o.mesh = a; o.name = m[0]; veste(o, k.z == 1); e[2].add_child(o); return false
	i -= q.malhas.size(); var nomes := q.instancias.keys()
	if i < nomes.size(): _plantas(e[2], nomes[i], q.instancias[nomes[i]]); return false
	e[2].visible = true; _nos[k] = e[2]; q.malhas = []; q.instancias = {}
	if k.z == 1: _mostra_longe(k, false)
	elif _nos.has(Vector3i(k.x, k.y, 1)): e[2].visible = false
	return true
func _mostra_longe(k: Vector3i, sim: bool) -> void: var n = _nos.get(Vector3i(k.x, k.y, 0)); if n: n.visible = sim
func veste(o: MeshInstance3D, detalhe: bool) -> void:
	var s := GeometryInstance3D.SHADOW_CASTING_SETTING_ON; var b := String(o.name).split("_")[0]
	if not detalhe or b in ["chao", "cais", "miudo", "pintura", "meiofio"]: s = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.cast_shadow = s; if not detalhe: return
	var q := int(Jogo.cfg.qualidade); var cel := not Jogo.avancado(); var v: float = ALC.get(b, SEM)[q + (4 if cel else 0)]
	if v > 0.0: o.visibility_range_end = v; o.visibility_range_end_margin = 8.0
	if cel and q < 2 and b in ["miudo", "medio", "letra", "muro", "predio"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if b != "predio" else s
## Até onde cada família aparece: quatro qualidades no computador, quatro no celular.
const SEM := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const ALC := {"miudo": [90.0, 120.0, 170.0, 260.0, 45.0, 60.0, 90.0, 140.0], "medio": [130.0, 170.0, 230.0, 320.0, 70.0, 90.0, 120.0, 180.0], "letra": [120.0, 160.0, 220.0, 300.0, 70.0, 90.0, 120.0, 170.0], "pintura": [130.0, 170.0, 220.0, 300.0, 70.0, 90.0, 120.0, 170.0], "fios": [80.0, 110.0, 150.0, 240.0, 40.0, 60.0, 90.0, 130.0]}
func alcances() -> void:
	for k: Vector3i in _nos: _realca(_nos[k], k)
	for e: Array in _pend: if e[2]: _realca(e[2], e[0])      # a que estava sendo pendurada nessa hora também
func _realca(n: Node3D, k: Vector3i) -> void:
	for o in n.get_children():
		if o is MeshInstance3D: o.visibility_range_end = 0.0; veste(o, k.z == 1)
		elif o is MultiMeshInstance3D: _ate_onde(o)
## Mato e moita são muitos e pequenos: cada qualidade os mostra até uma distância, contada do meio da quadra.
const ALCP := {"capim": [110.0, 130.0, 160.0, 220.0, 85.0, 95.0, 110.0, 130.0], "arbusto": [130.0, 160.0, 220.0, 300.0, 90.0, 105.0, 125.0, 170.0]}
func _ate_onde(o: MultiMeshInstance3D) -> void:
	var nm := String(o.name).split("_")[0]; if not ALCP.has(nm): return
	o.visibility_range_end = ALCP[nm][int(Jogo.cfg.qualidade) + (0 if Jogo.avancado() else 4)]; o.visibility_range_end_margin = 8.0; if nm == "capim" or not Jogo.avancado(): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## Outra qualidade, outro raio: o que passou do novo limite sai já na próxima conta, e o que falta entra na fila.
func raio(r: Vector2) -> void: rp = r.x; rl = r.y; _t = 0.0
func _plantas(r: Node3D, nm: String, b: PackedFloat32Array) -> void:
	var ma: Mesh = Visual.malha("obj_" + nm); if ma == null: return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ma; mm.instance_count = b.size() / 12; mm.buffer = b
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.name = nm; _ate_onde(o); r.add_child(o)

# ---------------------------------------------------------------- na tela de carga
## Ergue tudo o que se vê do ponto de partida antes de a cidade aparecer, com todos os núcleos. Roda fora da linha principal; diz quanto falta em andamento.
var andamento := 0.0
func prepara(o: Vector2, ate := 1.0) -> void:
	var l := lista(o); l = l.slice(0, int(l.size() * ate)); for k: Vector3i in l: _quero[k] = true
	var tam := maxi(1, l.size()); var pos := [0]; var tr := Mutex.new(); var ts: Array[Thread] = []
	var f := func() -> void:
		while not _fim:
			tr.lock(); var i: int = pos[0]; pos[0] += 1; tr.unlock(); if i >= l.size(): return
			var q := ergue(ac, l[i]); _trava.lock(); _feitas.append([l[i], q]); andamento = float(_feitas.size()) / tam; _trava.unlock()
	for i in clampi(OS.get_processor_count() - 2, 0, 6): var t := Thread.new(); t.start(f); ts.append(t)
	f.call(); for t in ts: t.wait_to_finish()
	andamento = 1.0
## Pendura tudo o que já está pronto, sem pressa de quadro.
func pendura_tudo() -> void:
	_recolhe(); while _pend.size(): if _pendura(): _pend.pop_front()
func falta() -> int: _trava.lock(); var n := _fila.size() + _obra.size() + _feitas.size(); _trava.unlock(); return n + _pend.size()
func quadra(x: float, z: float) -> Quadra: return vivas.get(Vector2i(floori(x / LADO), floori(z / LADO)))
