class_name Enxerto extends Node3D
## Um bairro feito à mão no meio da cidade inteira: o modelo da pista e o do mundo aberto dele, no lugar exato do mapa (dados/enxerto_<id>.json, de tools/livre.py).
## Ali dentro a cidade não ergue nada, fora as pontes. O terreno em volta vem até o nível dele, e as ruas de um continuam nas do outro.
const TODOS := ["recife_antigo", "treze_maio"]
const EMENDA := 130.0      # em quantos metros o terreno de fora chega ao nível do bairro
const FAIXA_CASA := 230.0  # o bairro traz toda casa que fica a menos disto da volta da corrida: a mesma medida de tools/02_gerar_pistas.py
const CB := 8.0

## O que se pergunta ao bairro sem abrir os modelos. Lido uma vez, fora da linha principal; depois, só leitura.
class Area:
	var id := ""; var o := Vector2.ZERO; var reg := PackedVector2Array(); var cx := Rect2(); var bx := Rect2(); var base := 2.2; var ligado := false
	var m := PackedByteArray(); var x0 := 0.0; var z0 := 0.0; var res := .5; var L := 0; var A := 0; var volta := PackedVector2Array(); var br := {}; var inst := {}; var luzes := PackedVector3Array(); var caminhos := []
	func dentro(p: Vector2) -> bool: return cx.has_point(p) and Geometry2D.is_point_in_polygon(p, reg)
	func longe(p: Vector2) -> float:
		if dentro(p): return 0.0
		var d := INF; var n := reg.size(); for i in n: d = minf(d, Geometry2D.get_closest_point_to_segment(p, reg[i], reg[(i + 1) % n]).distance_squared_to(p))
		return sqrt(d)
	## O terreno: dentro, o nível do bairro; fora, chega a ele aos poucos.
	func alt(p: Vector2, h: float) -> float: return lerpf(base, h, smoothstep(0.0, EMENDA, longe(p)))
	## A casa do mapa é uma das que o bairro já traz?
	func feita(p: PackedVector2Array) -> bool:
		if not cx.grow(6.0).intersects(Obra.caixa(p)): return false
		var d := INF; var n := p.size(); var ce := Obra.meio(p); if ce.distance_squared_to(volta[0]) > 9e6: return false
		for v in volta:
			if v.distance_squared_to(ce) > 160000.0: continue
			for i in n: d = minf(d, Geometry2D.get_closest_point_to_segment(v, p[i], p[(i + 1) % n]).distance_squared_to(v))
			if d < FAIXA_CASA * FAIXA_CASA: return true
		return false
	## O retângulo fica inteiro do lado de dentro?
	func cobre(r: Rect2) -> bool:
		if not cx.encloses(r): return false
		for v: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]: if not Geometry2D.is_point_in_polygon(v, reg): return false
		for v in reg: if r.has_point(v): return false
		return true
	func _k(x: float, z: float) -> int: return (clampi(int((z - o.y - z0) / res), 0, A - 1) * L + clampi(int((x - o.x - x0) / res), 0, L - 1)) * 3
	## 0 rua, 1 calçada, 2 mato, 3 praça, 5 água; 15, do lado de fora.
	func tipo(x: float, z: float) -> int: return m[_k(x, z) + 1] & 15
	func alto(x: float, z: float) -> bool: return m[_k(x, z) + 1] & 16 != 0
	func dist(x: float, z: float) -> float:
		var u := clampf((x - o.x - x0) / res - .5, 0.0, L - 1.001); var v := clampf((z - o.y - z0) / res - .5, 0.0, A - 1.001); var i := int(u); var j := int(v); var fx := u - i; var fz := v - j; var a := (j * L + i) * 3; var b := a + L * 3
		var d := (lerpf(lerpf(m[a], m[a + 3], fx), lerpf(m[b], m[b + 3], fx), fz) - 128.0) * .1
		for e: Array in br.get(Vector2i(floori(x / CB), floori(z / CB)), []): d = minf(d, e[0].distance_to(Vector2(x, z)) - e[1])
		return d
	## Árvores, postes, carros parados e barracas, juntos por espécie e por quadra de 96 m: doze números por peça.
	## tira: os carros que fechavam as ruas de lado na corrida, no meio da pista. Na cidade inteira essas ruas estão abertas.
	func _pecas(l: Array, tira: Array) -> void:
		for q: Array in l:
			if String(q[0]).begins_with("carro") and tira.any(func(t): return absf(t[0] - q[1]) < .1 and absf(t[1] - q[2]) < .1): continue
			var w := Vector3(o.x + q[1], q[3], o.y + q[2]); var nm: String = q[0]; var s := Vector3(q[1], q[3], q[2]); if Pista.ESPECIES.has(nm): var e: Array = Pista.ESPECIES[nm]; nm = e[Pista._sorte(s) % e.size()]
			var es: float = q[4]; var b := Basis(Vector3.UP, q[5]).scaled(Vector3(es, es, es)); var k := Vector2i(floori(w.x / 96.0), floori(w.z / 96.0)); var g: Dictionary = inst.get_or_add(k, {}); var f: Quadra.Lista = g.get(nm)
			if f == null: f = Quadra.Lista.new(); g[nm] = f
			var c := w - Vector3((k.x + .5) * 96.0, 0, (k.y + .5) * 96.0); f.f.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, c.x, b.x.y, b.y.y, b.z.y, c.y, b.x.z, b.y.z, b.z.z, c.z]))
			match String(q[0]):
				"poste": luzes.append(w + b * Vector3(1.9, 7.6, 0))
				"poste_colonial": luzes.append(w + Vector3(0, 3.6, 0))
				"poste_ponte": luzes.append(w + Vector3(0, 4.6, 0))
				"poste_duplo": luzes.append(w + b * Vector3(1.9, 8.7, 0))

static func existe(id: String) -> bool: return FileAccess.file_exists("res://dados/enxerto_%s.json" % id)
static func _le(p: String) -> Dictionary: var d = JSON.parse_string(FileAccess.get_file_as_string(p)); return d if d is Dictionary else {}
## Lê o bairro. o: de onde se contam as medidas da cidade aberta, em metros do mapa.
static func le(id: String, o: Vector2) -> Area:
	var d := _le("res://dados/enxerto_%s.json" % id); if d.is_empty(): return null
	var a := Area.new(); a.id = id; a.o = Vector2(d.origem[0], d.origem[1]) - o; a.x0 = d.x0; a.z0 = d.z0; a.res = d.res; a.L = int(d.larg); a.A = int(d.alt); a.base = d.base
	for v: Array in d.reg: a.reg.append(a.o + Vector2(v[0], v[1]))
	a.cx = Obra.caixa(a.reg); a.bx = Rect2(a.o + Vector2(a.x0, a.z0), Vector2(a.L, a.A) * a.res)
	var im := Image.new(); im.load_png_from_buffer(Marshalls.base64_to_raw(d.mapa)); im.convert(Image.FORMAT_RGB8); a.m = im.get_data()
	var j := _le("res://dados/pista_%s.json" % id); var l := _le("res://dados/livre_%s.json" % id); var v := _le("res://dados/vivo_%s.json" % id)
	for i in range(0, j.x.size(), 4): a.volta.append(a.o + Vector2(j.x[i], j.z[i]))
	a._pecas(j.inst + l.inst + v.barracas.map(func(b): return [b[0], b[1], b[2], a.base + .1, 1.0, b[3]]), d.get("tira", []))
	for b: Array in v.barracas:
		var p := a.o + Vector2(b[1], b[2]); var r := Rect2(p, Vector2.ZERO).grow(5.0)
		for x in range(floori(r.position.x / CB), floori(r.end.x / CB) + 1): for z in range(floori(r.position.y / CB), floori(r.end.y / CB) + 1): a.br.get_or_add(Vector2i(x, z), []).append([p, .85])
	for w: Array in v.caminhos:
		if w.size() < 4: continue
		var p := PackedVector2Array(); var y := PackedFloat32Array(); for q: Array in w: p.append(a.o + Vector2(q[0], q[1])); y.append(a.base + .12)
		a.caminhos.append([p, y])
	return a

# ------------------------------------------------------------------ o que aparece
const FORA := ["plano", "barreira", "portico", "longe", "pontes"]      # contenções da corrida, o horizonte de mentira e as pontes, que aqui são as da cidade
enum {LONGE, LENDO, MONTANDO, ESQUENTANDO, PENDURANDO, PRONTO}
var a: Area; var ob: Canteiro; var _est := LONGE; var _fila := []; var _pecas := []
signal ligou(a: Area); signal desligou(a: Area)
func _init(area: Area, canteiro: Canteiro) -> void: a = area; ob = canteiro; name = "bairro_" + a.id
## Está montando ou pendurando? Enquanto isso o canteiro deixa metade da cota para ele.
func ocupado() -> bool: return _est == MONTANDO or _est == PENDURANDO
func modelos() -> Array: return ["res://modelos/pista_%s.glb" % a.id, "res://modelos/livre_%s.glb" % a.id]
## Chame a cada quadro. Abre os modelos bem antes de o bairro entrar na vista e os larga depois que ele ficou para trás. ms: quanto tempo o quadro inteiro pode gastar, contando o que o canteiro já usou.
## Uma coisa por quadro: ler (em outra linha de execução), montar um modelo, ler as peças e os materiais que faltam (também fora daqui) e pendurar aos poucos.
var _modelos := []; var _tar := -1; var _quente := []
func passo(eu: Vector2, ms := 2.5) -> void:
	var d := eu.distance_to(Vector2(clampf(eu.x, a.cx.position.x, a.cx.end.x), clampf(eu.y, a.cx.position.y, a.cx.end.y))); if _lixo.size(): _varre(ms)
	match _est:
		LONGE:
			if d < ob.rl + 380.0: _est = LENDO; for c: String in modelos(): Jogo.pede_modelo(c)
		LENDO:
			for c: String in modelos(): if ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
			_modelos = modelos().map(func(c): return ResourceLoader.load_threaded_get(c)); _est = MONTANDO
		MONTANDO:
			if _modelos.size():
				if Canteiro.sobra(ms) > 0.0: var t0 := Time.get_ticks_usec(); _monta(_modelos.pop_back()); Canteiro.gastou(t0)
				return
			_junta_pecas(); _tar = WorkerThreadPool.add_task(_le_pecas.bind(a, int(Jogo.cfg.qualidade), _materiais(), _quente), false, "bairro"); _est = ESQUENTANDO
		ESQUENTANDO:
			if WorkerThreadPool.is_task_completed(_tar): WorkerThreadPool.wait_for_task_completion(_tar); _tar = -1; _est = PENDURANDO
		PENDURANDO: _pendura(ms)
		PRONTO: if d > ob.rl + 720.0: larga()
## Na tela de carga: o bairro em que se vai nascer já chega inteiro. O que ele usa veio lido de CidadeAberta.
func abre_ja() -> void:
	for c: String in modelos(): _monta(load(c))
	_junta_pecas(); _est = PENDURANDO; while _est == PENDURANDO: _pendura(INF)
func _monta(s: PackedScene) -> void:
	if s == null: return
	var g: Node3D = s.instantiate(); _solta(g, Transform3D(Basis.IDENTITY, Vector3(a.o.x, 0, a.o.y))); g.free()
func _junta_pecas() -> void: _pecas = []; for k: Vector2i in a.inst: for nm: String in a.inst[k]: _pecas.append([k, nm])
## Os materiais que os modelos pedem e que o jogo ainda não abriu.
func _materiais() -> Array:
	var d := {}; for n: Node in _fila: _nomes(n, d)
	return d.keys().filter(func(x): return not Visual._mat.has(x))
static func _nomes(n: Node, d: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh: for i in n.mesh.get_surface_count(): var m: Material = n.mesh.surface_get_material(i); if m and m.resource_name != "": d[m.resource_name] = true
	for f in n.get_children(): _nomes(f, d)
## Roda em outra linha de execução: só lê do disco e guarda em l, para nada ser lido na hora de pendurar.
static func _le_pecas(ar: Area, q: int, mats: Array, l: Array) -> void:
	for n: String in mats: l.append(Visual.aquece(n))
	var ja := {}
	for k: Vector2i in ar.inst: for nm: String in ar.inst[k]:
		if ja.has(nm): continue
		ja[nm] = true; var leve := "res://modelos/obj_%s_l.glb" % nm; var tem := ResourceLoader.exists(leve); if tem: l.append(load(leve))
		if q > 1 or not tem: l.append(load("res://modelos/obj_%s.glb" % nm))
## Tudo o que um bairro usa, lido de uma vez fora da linha principal: é o que a tela de carga faz quando se nasce nele.
static func esquenta(ar: Area, q: int) -> Array:
	var l := []; var d := {}
	for c: String in ["res://modelos/pista_%s.glb" % ar.id, "res://modelos/livre_%s.glb" % ar.id]: var s: PackedScene = load(c); l.append(s); if s: var g := s.instantiate(); _nomes(g, d); g.free()
	_le_pecas(ar, q, d.keys(), l); return l
## As partes do modelo, uma a uma e já no lugar da cidade: penduradas aos poucos, não seguram a tela.
func _solta(g: Node3D, t: Transform3D) -> void:
	for n in g.get_children():
		var b := String(n.name).split("_")[0]; if b in FORA: continue
		g.remove_child(n); n.owner = null
		if n is Node3D: n.transform = t * n.transform
		_fila.append(n)
func _pendura(ms: float) -> void:
	var t0 := Time.get_ticks_usec(); var tem := Canteiro.sobra(ms)
	while (_fila.size() or _pecas.size()) and (Time.get_ticks_usec() - t0) * .001 < tem:
		if _fila.is_empty(): var e: Array = _pecas.pop_back(); _planta(e[0], e[1]); continue
		var n: Node = _fila.pop_back(); Visual.veste(n); add_child(n); _ajusta(n)
		if String(n.name).begins_with("lisa") and n is MeshInstance3D: var s := MeshInstance3D.new(); s.mesh = n.mesh; s.transform = n.transform; s.name = "sombra_" + String(n.name); add_child(s); _ajusta(s)
	Canteiro.gastou(t0); if _fila.size() or _pecas.size(): return
	_est = PRONTO; a.ligado = true; _quente.clear(); ligou.emit(a); if _mudou: alcances()
## O que saiu de cena some na hora, mas só é desfeito aos poucos.
var _lixo := []
func larga() -> void:
	_est = LONGE; a.ligado = false; desligou.emit(a); _lixo = get_children(); for n in _lixo: if n is Node3D: n.visible = false
func _varre(ms: float) -> void:
	var t0 := Time.get_ticks_usec(); var tem := Canteiro.sobra(ms); while _lixo.size() and (Time.get_ticks_usec() - t0) * .001 < tem: (_lixo.pop_back() as Node).free()
	Canteiro.gastou(t0)
func _exit_tree() -> void:
	if _tar >= 0: Jogo.solta([_tar]); _tar = -1      # não se espera parado por quem está abrindo materiais: acaba sozinho
	for n in _fila: n.free()
	_fila.clear(); if _est == LENDO: for c: String in modelos(): Jogo.larga_modelo(c)
func _planta(k: Vector2i, nm: String) -> void:
	var b: PackedFloat32Array = a.inst[k][nm].f; var q := int(Jogo.cfg.qualidade); var o := Vector3((k.x + .5) * 96.0, 0, (k.y + .5) * 96.0); var leve := "res://modelos/obj_%s_l.glb" % nm
	var bota := func(ma: Mesh, de: float, ate: float, sombra: bool) -> void:
		if ma == null: return
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ma; mm.instance_count = b.size() / 12; mm.buffer = b
		var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.position = o; i.name = "pe_%s_%d_%d" % [nm, k.x, k.y]; i.visibility_range_begin = de; i.visibility_range_end = ate; i.visibility_range_end_margin = 8.0 if ate > 0.0 else 0.0
		if not sombra: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(i)
	if not ResourceLoader.exists(leve): bota.call(Visual.malha("obj_" + nm), 0.0, [140.0, 190.0, 260.0, 300.0][q], q > 1); return
	if q < 2: bota.call(Visual.malha("obj_%s_l" % nm), 0.0, ob.rl + 60.0, false); return
	var p: float = 150.0 if q == 2 else 220.0; bota.call(Visual.malha("obj_" + nm), 0.0, p, true); bota.call(Visual.malha("obj_%s_l" % nm), p, ob.rl + 60.0, q > 2)
## Até onde cada parte aparece e quem faz sombra: as regras do mundo aberto do bairro somadas às da corrida. Nada passa do fim da vista da cidade.
func _ajusta(n: Node) -> void:
	for f in n.get_children(): _ajusta(f)
	if n is Node3D and String(n.name).begins_with("marco_cristal"): n.visible = String(n.name).ends_with("_leve") == (not Jogo.avancado() and int(Jogo.cfg.qualidade) < 2)      # a torre de Brennand vem em dois detalhes no mesmo modelo
	if not n is GeometryInstance3D: return
	var g: GeometryInstance3D = n; var q := int(Jogo.cfg.qualidade); var av := Jogo.avancado(); var k := String(g.name).split("_")[0].rstrip("0123456789L"); var som := GeometryInstance3D.SHADOW_CASTING_SETTING_ON; var nao := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var ate := ob.rl + 60.0; var troca := Mundo.troca_em(q, av)
	if k == "pe": return
	if k in ["miudo", "medio", "letra"]: ate = minf(ate, Pista.PERTO[k][q + (0 if av else 4)]); g.cast_shadow = som if av or q > 1 else nao
	elif not av and Pista.CEL.has(k): var v: float = Pista.CEL[k][q]; ate = minf(ate, v) if v > 0.0 else ate; if k in ["muro", "enfeite", "fios", "meiofio", "chao"]: g.cast_shadow = som if q > 1 and k != "chao" else nao
	match k:
		"fach": ate = troca; g.cast_shadow = som if q > 2 else nao
		"lisa": g.visibility_range_begin = troca; g.visibility_range_begin_margin = 4.0; g.cast_shadow = nao
		"sombra": g.visible = q < 3; ate = troca; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		"meiofio", "pintura": ate = minf(ate, Mundo.beira(q, av)); g.cast_shadow = nao
	g.visibility_range_end = ate; g.visibility_range_end_margin = 4.0 if k == "fach" else 10.0
## A pessoa trocou de qualidade: as plantas se refazem, o resto só muda de alcance.
var _mudou := false
func alcances() -> void:
	_mudou = _est != PRONTO; if _mudou: return      # ainda abrindo: acerta tudo quando acabar
	_varre(INF)
	for n in get_children():
		if n is MultiMeshInstance3D: n.queue_free()
		else: _ajusta(n)
	for k: Vector2i in a.inst: for nm: String in a.inst[k]: _planta(k, nm)
