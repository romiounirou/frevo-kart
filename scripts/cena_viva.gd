class_name CenaViva extends Node3D
## O que acontece sozinho em volta da corrida e o que responde a quem passa: objetos que tombam, pombos que levantam voo, o vira-lata que corre atrás,
## capivaras, guaiamuns e tainhas, cocos que caem, fogos, rajadas de vento e papel picado. Nada disto muda o resultado da prova: é cenário.
const MEIO := {"cone": .36, "coco": .20, "caixote": .23, "papelao": .22, "cadeira": .42, "bola": .24, "alfaia": .27}      # altura do meio do corpo
const PULA := {"cone": .30, "coco": .38, "caixote": .16, "papelao": .22, "cadeira": .28, "bola": .74, "alfaia": .34}
const SOM := {"cone": "tomba_plastico", "coco": "tomba_coco", "caixote": "tomba_madeira", "papelao": "tomba_plastico", "cadeira": "tomba_plastico", "bola": "bola", "alfaia": "alfaia"}
## arrumações: tipo, avanço ao longo da rua, afastamento do meio-fio, altura
const GRUPOS := {
	"obra": [["cone", -2.4, .5, 0.0], ["cone", -.8, .45, 0.0], ["cone", .8, .45, 0.0], ["cone", 2.4, .5, 0.0]],
	"feira": [["caixote", -.38, 1.5, 0.0], ["caixote", .38, 1.5, 0.0], ["caixote", 0.0, 1.5, .44], ["papelao", 1.25, 1.35, 0.0]],
	"bar": [["cadeira", -.75, 1.35, 0.0], ["cadeira", .0, .75, 0.0], ["cadeira", .75, 1.35, 0.0]],
	"cocos": [["coco", -.36, 1.3, 0.0], ["coco", .0, 1.35, 0.0], ["coco", .36, 1.3, 0.0], ["coco", -.18, 1.33, .33], ["coco", .18, 1.33, .33], ["coco", .0, 1.33, .64]],
	"praia": [["bola", -.5, 1.0, 0.0], ["cadeira", .7, 1.4, 0.0], ["bola", 1.6, .8, 0.0]],
	"maracatu": [["alfaia", -.8, 1.3, 0.0], ["alfaia", .0, 1.45, 0.0], ["alfaia", .8, 1.3, 0.0]],
	"mudanca": [["papelao", -.35, 1.4, 0.0], ["papelao", .35, 1.45, 0.0], ["papelao", .0, 1.42, .45], ["cadeira", 1.2, 1.3, 0.0]]}
const QUAIS := {"recife_antigo": ["maracatu", "bar", "feira", "obra"], "olinda": ["maracatu", "bar", "feira", "cocos"], "ladeira_se": ["maracatu", "feira", "bar", "mudanca"], "boa_viagem": ["praia", "cocos", "bar", "obra"], "bairro_novo": ["praia", "cocos", "bar", "feira"], "via_mangue": ["obra"], "retornos": ["obra"], "casa_forte": ["feira", "bar", "obra", "mudanca"], "jaqueira": ["bar", "cocos", "feira", "obra"], "derby": ["feira", "obra", "mudanca", "bar"], "pontes": ["obra", "bar", "maracatu"], "caxanga": ["obra", "feira", "mudanca", "bar"], "agamenon": ["obra", "bar", "feira"], "universitaria": ["feira", "obra", "cocos"], "apipucos": ["bar", "mudanca", "feira", "obra"], "teimosa": ["praia", "cocos", "bar", "feira"], "travessia": ["obra", "feira", "bar", "cocos", "maracatu"], "ilha": ["obra", "maracatu", "bar", "feira"], "treze_maio": ["cocos", "feira", "mudanca"], "rosa_silva": ["feira", "obra", "mudanca", "bar"], "novo_cais": ["cocos", "obra", "bar"], "santo_amaro": []}
const BICHOS := {"via_mangue": "guaiamum", "retornos": "guaiamum", "jaqueira": "capivara", "casa_forte": "capivara", "pontes": "guaiamum", "travessia": "guaiamum", "apipucos": "capivara", "universitaria": "capivara", "rosa_silva": "capivara", "novo_cais": "guaiamum"}
const GARCAS := ["via_mangue", "retornos", "apipucos"]
const NADA := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -60, 0))
var c: Node; var p: Pista; var _r := RandomNumberGenerator.new(); var _t := 0.0
var _mm := {}; var _soltos := []; var _balde := {}; var _mexe := []; var _bolas := []; var _cocos := []
var _bandos := []; var _bichos := []; var _cao := {}; var _aguas := []; var _peixes := []; var _palmas := []
var _prox := 9.0; var _raj := 0.0; var _raj_t := 0.0; var _fila := []; var _ult := ""; var tombos := 0; var eventos := {}; var ceu: CeuMar
func _init(corrida: Node) -> void: c = corrida; p = corrida.pista; name = "CenaViva"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _q() -> int: return int(Jogo.cfg.qualidade)
func _novo(nome: String, malha: String, n: int, tipo := -1, extra := {}) -> void:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = tipo >= 0; m.mesh = Visual.malha("obj_" + malha); m.instance_count = maxi(1, n)
	for i in m.instance_count: m.set_instance_transform(i, NADA)
	m.custom_aabb = AABB(Vector3(-9000, -60, -9000), Vector3(18000, 400, 18000)); var o := MultiMeshInstance3D.new(); o.name = "viva_" + nome; o.multimesh = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _q() > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if tipo >= 0:
		var mt: ShaderMaterial = Visual.material("bicho").duplicate(); mt.set_shader_parameter("tipo", tipo)
		for k in extra: mt.set_shader_parameter(k, extra[k])
		o.material_override = mt
	add_child(o); _mm[nome] = m
func _ready() -> void:
	_r.seed = hash(p.id) + 5; _arruma(); _pombos(); _bicharada(); _agua_perto()
	ceu = CeuMar.new(c); add_child(ceu)      # helicópteros, lanchas e gente nas varandas (anda sozinho, em _process)
	for q in p.J.inst: if q[0] == "coqueiro": _palmas.append(Vector3(q[1], q[3], q[2]))
	_prox = _r.randf_range(5.0, 9.0)
## calçada livre daquele lado: a da Via Mangue, junto à mureta, não tem espaço
func _cabe(lado: float) -> bool: return float(p.calc[0 if lado < 0.0 else 1]) > 1.5
func _chao(s: float, lat: float) -> Vector3:
	var o := p.ponto(p.enrola(s), lat); if absf(lat) > p.meia(p.enrola(s)): o.y += .16
	return o
# ------------------------------------------------------------------ objetos soltos
func _arruma() -> void:
	var tipos: Array = QUAIS.get(p.id, ["obra"]); var salto: float = [62.0, 44.0, 34.0, 28.0][_q()]; var ini := float(p.J.largada) + 45.0; var fim := (float(p.J.largada) + p.L - 40.0) if p.fechado else float(p.J.chegada); var conta := {}; var i := 0; var s := ini
	while s < fim and tipos.size():      # no cemitério não há nada solto
		var lado := 1.0 if _r.randf() < .5 else -1.0; if not _cabe(lado): lado = -lado
		var g: Array = GRUPOS[tipos[(i + _r.randi() % 2) % tipos.size()]]; i += 1; var gi := i
		for o in g: _poe(o[0], s + o[1], lado, o[2], o[3], gi, conta)
		s += salto * _r.randf_range(.7, 1.35)
	# reservas para os acontecimentos: bolas que atravessam e cocos que caem
	for k in 3: _bolas.append(_solta("bola", conta))
	for k in 4: _cocos.append(_solta("coco", conta))
	for t in conta: _novo(t, "solto_" + t, conta[t])
	for o in _soltos: _mostra(o)
func _solta(t: String, conta: Dictionary) -> Dictionary:
	var o := {"t": t, "i": conta.get(t, 0), "casa": NADA, "tr": NADA, "s": -1.0, "lat": 0.0, "v": Vector3.ZERO, "w": Vector3.ZERO, "on": false, "tm": 0.0, "g": -1, "e": 1.0, "fixo": false, "k": 0}; conta[t] = o.i + 1; _soltos.append(o); return o
func _poe(t: String, s: float, lado: float, af: float, alt: float, g: int, conta: Dictionary) -> void:
	s = p.enrola(s); var o := _solta(t, conta); o.s = s; o.lat = lado * (p.meia(s) + af); o.g = g; o.fixo = true; o.k = p.ind(s); var gi := _r.randf_range(-.5, .5) + (PI if t == "cadeira" and _r.randf() < .5 else 0.0) if t != "caixote" else _r.randf_range(-.08, .08)
	o.casa = Transform3D(p.base_em(s).basis * Basis(Vector3.UP, gi), _chao(s, o.lat) + Vector3.UP * (MEIO[t] + alt)); o.tr = o.casa
	var b := int(s / 8.0); if not _balde.has(b): _balde[b] = []
	_balde[b].append(o)
func _mostra(o: Dictionary) -> void: (_mm[o.t] as MultiMesh).set_instance_transform(o.i, Transform3D(o.tr.basis * Basis.from_scale(Vector3.ONE * o.e), o.tr.origin))
func _joga(o: Dictionary, v: Vector3) -> void:
	if not o.on: _mexe.append(o)
	o.on = true; o.tm = 0.0; o.v = v; o.w = Vector3(_r.randf_range(-9, 9), _r.randf_range(-5, 5), _r.randf_range(-9, 9)); o.e = 1.0
func _perto_de_gente(q: Vector3) -> float:
	var m := 1e9; for h in c.humanos: m = minf(m, h.global_position.distance_to(q))
	return m
func _ouve(n: String, q: Vector3, db := -4.0, tom := 1.0) -> void:
	var d := _perto_de_gente(q); if d < 70.0: Som.toca(n, tom * _r.randf_range(.92, 1.08), db - d * .32)
func _bate(k: Kart) -> void:
	if k.fora_jogo or absf(k.vel) < 4.0: return
	var b := int(k.s / 8.0); var ult := int(p.L / 8.0); var fr := -k.global_basis.z; var kp := k.global_position
	for d in [-1, 0, 1]:
		for o: Dictionary in _balde.get(posmod(b + d, ult + 1) if p.fechado else b + d, []):
			if o.on: continue
			var q: Vector3 = o.tr.origin - kp; if q.y > 1.6 or Vector2(q.x, q.z).length_squared() > (4.4 if k.gigante > 0.0 else 1.75): continue
			_tomba(o, k, fr)
	for o: Dictionary in _mexe:      # o que já está rolando também leva pancada
		var q: Vector3 = o.tr.origin - kp; if o.tm > .35 and Vector2(q.x, q.z).length_squared() < 1.5 and absf(q.y) < 1.1: _joga(o, fr * absf(k.vel) * .8 + Vector3.UP * _r.randf_range(2.5, 4.5) + Vector3(q.x, 0, q.z) * 2.0); _ouve(SOM[o.t], o.tr.origin, -7.0)
func _tomba(o: Dictionary, k: Kart, fr: Vector3) -> void:
	var vel := absf(k.vel); var lado := signf((o.tr.origin - k.global_position).dot(k.global_basis.x)); var n := 0
	for d in [-1, 0, 1]:      # a pilha inteira vem abaixo
		for x in _balde.get(int(o.s / 8.0) + d, []):
			if x.on or x.g != o.g or x.tr.origin.distance_to(o.tr.origin) > 1.5: continue
			n += 1; var leve: float = 1.0 if x == o else .55; _joga(x, fr * vel * _r.randf_range(.45, .85) * leve + k.global_basis.x * (lado if lado != 0.0 else 1.0) * _r.randf_range(.5, 3.4) + Vector3.UP * (2.2 + vel * _r.randf_range(.07, .17)))
	tombos += n; _ouve(SOM[o.t], o.tr.origin, -3.0)
	if o.t in ["caixote", "papelao"] and _perto_de_gente(o.tr.origin) < 60.0: c.efe.estoura("folhas" if o.t == "caixote" else "pouso", o.tr.origin)
	if k.humano: k.ferve(.03, "Derrubou tudo" if n > 2 else ""); Jogo.treme_mao(.25, .3, .1, k.suf)
func _rola(dt: float) -> void:
	var i := 0
	while i < _mexe.size():
		var o: Dictionary = _mexe[i]; o.tm += dt; var t: Transform3D = o.tr; var q := p.projeta(t.origin, o.k, 4); o.k = p.ind(q.x); var lim := p.meia(q.x) + float(p.calc[0 if q.y < 0.0 else 1]) - .25; var fundo: float = q.z + (.16 if absf(q.y) > p.meia(q.x) else .0)
		if o.v != Vector3.ZERO:
			o.v.y -= 15.0 * dt; t.origin += o.v * dt; var m: float = MEIO[o.t] * (1.0 if o.t in ["bola", "coco"] else .72)
			if t.origin.y < fundo + m:
				t.origin.y = fundo + m; var ch: float = -o.v.y; o.v.y = ch * PULA[o.t] if ch > 1.6 else 0.0; var at := .985 if o.t == "bola" else .965 if o.t == "coco" else .84; o.v.x *= at; o.v.z *= at; if ch > 2.6: _ouve(SOM[o.t], t.origin, -9.0, 1.1); o.w *= .55
			if o.t in ["bola", "coco"] and o.v.y <= 0.0 and t.origin.y < fundo + m + .05: o.w = Vector3(o.v.z, 0, -o.v.x) / m      # rola de verdade
			if absf(q.y) > lim and t.origin.y < fundo + 1.25:      # volta da barreira
				var nr := p.nrm[o.k] * signf(q.y); var vn: float = o.v.dot(nr); if vn > 0.0: o.v -= nr * vn * 1.45
			var a: float = o.w.length(); if a > .05: t.basis = (Basis(o.w / a, a * dt) * t.basis).orthonormalized()
			if o.v.length_squared() < .12 and t.origin.y < fundo + m + .06: o.v = Vector3.ZERO
			o.tr = t; _mostra(o)
		var longe: bool = o.tm > 16.0 and _perto_de_gente(t.origin) > 75.0
		if longe or o.tm > 60.0 or (not o.fixo and o.tm > 12.0):
			if longe or o.e < .06: o.tr = o.casa; o.e = 1.0; o.on = false; _mostra(o); _mexe.remove_at(i); continue
			o.e = maxf(.05, o.e - dt * 2.0); _mostra(o)
		i += 1
# ------------------------------------------------------------------ pombos e garças
func _pombos() -> void:
	var nb: int = maxi(3, int(p.L / [420.0, 300.0, 230.0, 190.0][_q()])); var por: int = [6, 8, 10, 12][_q()]; var branca := 1.0 if p.id in GARCAS else 0.0; _novo("pombo", "pombo", nb * por, 1)
	for b in nb:
		var s: float = p.enrola(float(p.J.largada) + p.L * (b + _r.randf_range(.25, .75)) / nb); var o := {"s": s, "voa": false, "t": 0.0, "i": b * por, "a": [], "lat": _r.randf_range(-.6, .6) * p.meia(s), "c": p.ponto(s)}
		for k in por: o.a.append({"o": Vector3.ZERO, "p": Vector3.ZERO, "v": Vector3.ZERO, "f": _r.randf(), "g": 0.0, "b": branca, "at": 0.0})
		_bandos.append(o); _pousa(o)
func _ave(o: Dictionary, k: int, mv: float, e := 1.0) -> void:
	var a: Dictionary = o.a[k]; var m: MultiMesh = _mm.pombo; var bs := Basis(Vector3.UP, a.g); if mv > .5 and a.v.length_squared() > .1: bs = Basis.looking_at(a.v.normalized(), Vector3.UP)
	m.set_instance_transform(o.i + k, Transform3D(bs * Basis.from_scale(Vector3.ONE * e * (1.25 if a.b < .5 else 1.9)), a.p)); m.set_instance_custom_data(o.i + k, Color(mv, a.f, 0, a.b))
func _pousa(o: Dictionary) -> void:
	o.voa = false; o.t = 0.0
	for k in o.a.size(): var a: Dictionary = o.a[k]; var s := p.enrola(o.s + _r.randf_range(-3.2, 3.2)); a.p = _chao(s, clampf(o.lat + _r.randf_range(-2.0, 2.0), -p.meia(s) + .4, p.meia(s) - .4)); a.p.y += .03; a.g = _r.randf() * TAU; a.v = Vector3.ZERO; a.at = _r.randf_range(0.0, .28); _ave(o, k, 0.0)
	o.c = p.ponto(o.s, o.lat)
func _revoa(o: Dictionary, de: Vector3, fr: Vector3) -> void:
	o.voa = true; o.t = 0.0; _ouve("revoada", o.c, -5.0); eventos["revoada"] = eventos.get("revoada", 0) + 1
	for a in o.a: var d: Vector3 = a.p - de; d.y = 0.0; a.v = (d.normalized() * .6 + fr * .75 + Vector3(_r.randf_range(-.6, .6), 0, _r.randf_range(-.6, .6))).normalized() * _r.randf_range(6.0, 10.0) + Vector3.UP * _r.randf_range(3.2, 6.0)
var _vez_a := 0; var _vez_b := 0
func _aves(dt: float) -> void:
	_vez_a = (_vez_a + 1) % 4; var n := -1
	for o: Dictionary in _bandos:
		n += 1
		if not o.voa:
			if n % 4 != _vez_a: continue      # pousado: conferido a cada quatro passos
			for k: Kart in c.karts:
				if k.fora_jogo or absf(k.vel) < 3.0: continue
				var d: float = c.dist_s(o.s, k.s)
				if d < 15.0 and d > -4.0: _revoa(o, k.global_position, -k.global_basis.z); break
			continue
		o.t += dt
		if o.t > 7.0:
			if o.t < 90.0: o.t = 90.0; for k in o.a.size(): _mm.pombo.set_instance_transform(o.i + k, NADA)
			if o.t > 96.0 and _perto_de_gente(o.c) > 95.0: _pousa(o)
			continue
		var e := clampf((7.0 - o.t) / 1.2, .02, 1.0)
		for k in o.a.size():
			var a: Dictionary = o.a[k]; if o.t < a.at: continue
			var curva: float = (a.f - .5) * 1.6 * dt; a.v = a.v.rotated(Vector3.UP, curva); a.v.y = lerpf(a.v.y, 1.6, dt * .7); a.v.x *= 1.0 + .10 * dt; a.v.z *= 1.0 + .10 * dt; a.p += a.v * dt; _ave(o, k, 1.0, e)
# ------------------------------------------------------------------ capivaras, guaiamuns e o caramelo
func _bicharada() -> void:
	_novo("cao", "caramelo_corre", 1, 0, {"quadril": .45, "pescoco": Vector3(0, .58, -.27)}); _cao = {"on": false, "t": 0.0}; _peixes = []
	if not BICHOS.has(p.id): return
	var capi: bool = BICHOS[p.id] == "capivara"; var ng: int = maxi(3, int(p.L / (430.0 if capi else 260.0))); var por := 3 if capi else 5
	if capi: _novo("bicho", "capivara", ng * por, 0, {"quadril": .42, "pescoco": Vector3(0, .62, -.30)})
	else: _novo("bicho", "guaiamum", ng * por, 2)
	for g in ng:
		var s := p.enrola(float(p.J.largada) + 60.0 + (p.L - 120.0) * (g + _r.randf_range(.1, .9)) / ng); var lado := 1.0 if _r.randf() < .5 else -1.0; if not _cabe(lado): lado = -lado
		for k in por:
			var s1 := p.enrola(s + (k - 1) * (1.5 if capi else 1.3) + _r.randf_range(-.3, .3)); var h := p.meia(s1); var l := lado * (h + 1.75) if capi else _r.randf_range(-h * .5, h * .8) * lado
			var o := {"capi": capi, "s": s1, "lat0": l, "lat": l, "lado": lado, "i": g * por + k, "f": _r.randf(), "e": (.62 if capi and k > 0 else 1.0) * (1.0 if capi else 1.5), "g": _r.randf_range(-.6, .6), "m": 0.0, "y": 0.0, "vy": 0.0}
			_bichos.append(o); _poe_bicho(o, 0.0)
func _poe_bicho(o: Dictionary, olhar: float) -> void:
	var b := p.base_em(o.s); var gi: float = (-o.lado * PI * .5 + o.g if o.capi else o.g) if o.m < .5 or not o.capi else PI + o.g * .2; var m: MultiMesh = _mm.bicho
	m.set_instance_transform(o.i, Transform3D(Basis(Vector3.UP, atan2(b.basis.z.x, b.basis.z.z) + gi) * Basis.from_scale(Vector3.ONE * o.e), _chao(o.s, o.lat) + Vector3.UP * (o.y + .02))); m.set_instance_custom_data(o.i, Color(o.m, o.f, olhar, 1.0))
func _anda_bichos(dt: float) -> void:
	_vez_b = (_vez_b + 1) % 6; var n := -1
	for o: Dictionary in _bichos:
		n += 1; if o.get("dorme", false) and n % 6 != _vez_b: continue      # longe de todos: conferido a cada seis passos
		var d := 1e9; var kk: Kart = null
		for k: Kart in c.karts:
			var x: float = c.dist_s(o.s, k.s); if x > -6.0 and x < d and absf(k.vel) > 3.0 and not k.fora_jogo: d = x; kk = k
		var dorme: bool = d > 40.0 and absf(o.lat - o.lat0) < .05 and o.m == 0.0
		o["dorme"] = dorme; if dorme: continue
		if o.capi:      # a família para, olha e corre um pouco pela calçada
			var foge := d < 13.0; o.m = move_toward(o.m, 1.0 if foge else 0.0, dt * 4.0); if o.m > .3: o.s = p.enrola(o.s + 4.6 * o.m * dt)
			var ol := 0.0; if kk and o.m < .5: var dl: Vector3 = kk.global_position - _chao(o.s, o.lat); var b := p.base_em(o.s).basis * Basis(Vector3.UP, -o.lado * PI * .5 + o.g); ol = clampf(atan2(-dl.dot(b.x), dl.dot(-b.z)), -1.2, 1.2)
			_poe_bicho(o, ol)
		else:           # o guaiamum atravessa de lado, ligeiro, e pula se o kart chega em cima
			var h := p.meia(o.s) + float(p.calc[0 if o.lado < 0.0 else 1]) - .4; var foge := d < 24.0; var al: float = o.lado * h if foge else o.lat0; var v := 6.5 if foge else 1.1; if not foge and _perto_de_gente(_chao(o.s, o.lat)) < 60.0: al = o.lat
			var ant: float = o.lat; o.lat = move_toward(o.lat, al, v * dt); o.m = 1.0 if absf(o.lat - ant) > .001 else 0.0
			if kk and absf(d) < 2.4 and absf(kk.lat - o.lat) < 1.1 and o.y <= 0.0: o.vy = 7.0; _ouve("tomba_coco", _chao(o.s, o.lat), -8.0, 1.5)
			o.vy -= 16.0 * dt; o.y = maxf(0.0, o.y + o.vy * dt); if o.y <= 0.0: o.vy = maxf(0.0, o.vy)
			_poe_bicho(o, 0.0)
## vira-lata caramelo: sai da calçada latindo atrás do kart, acompanha por alguns segundos, desiste e senta satisfeito
func _late(k: Kart) -> bool:
	var lado := signf(k.lat) if absf(k.lat) > .5 else (1.0 if _r.randf() < .5 else -1.0); if not _cabe(lado): lado = -lado
	if not _cabe(lado) or _cao.on: return false
	_cao = {"on": true, "t": 0.0, "k": k, "lado": lado, "s": p.enrola(k.s + 24.0), "v": 0.0, "f": 0, "e": .05}; return true
func _corre_cao(dt: float) -> void:
	if not _cao.on: return
	var k: Kart = _cao.k; _cao.t += dt; var d: float = c.dist_s(_cao.s, k.s); var foi: bool = d < 7.0 or _cao.t > 1.6; var alvo: float = clampf(absf(k.vel) * .96 - d * .5, 0.0, 17.0) if foi and _cao.t < 6.0 else 0.0
	_cao.v = move_toward(_cao.v, alvo, dt * (26.0 if alvo > _cao.v else 12.0)); _cao.s = p.enrola(_cao.s + _cao.v * dt); _cao.e = move_toward(_cao.e, 1.0 if _cao.t < 11.0 else 0.0, dt * 4.0); var m: MultiMesh = _mm.cao
	if _cao.t > 12.0 or _perto_de_gente(_chao(_cao.s, 0.0)) > 110.0: _cao.on = false; m.set_instance_transform(0, NADA); return
	if foi and _cao.t < 6.5 and _cao.t > 1.0 + 1.5 * _cao.f: _cao.f += 1; _ouve("latido", _chao(_cao.s, 0.0), -2.0)
	var lat: float = _cao.lado * (p.meia(_cao.s) + float(p.calc[0 if _cao.lado < 0.0 else 1]) - .38); var b := p.base_em(_cao.s).basis; m.set_instance_transform(0, Transform3D(b * Basis.from_scale(Vector3.ONE * 1.12 * _cao.e), _chao(_cao.s, lat))); m.set_instance_custom_data(0, Color(clampf(_cao.v / 8.0, 0, 1), .3, _cao.lado * -.7 if _cao.v < 5.0 else 0.0, 1))
# ------------------------------------------------------------------ peixes
func _agua_perto() -> void:
	if p.J.agua.is_empty(): return
	for i in range(0, p.n, 7):
		for l: float in [16.0, -16.0, 28.0, -28.0]:
			var o := p.pts[i] + p.nrm[i] * l; var ok := true
			for a in 4: ok = ok and p.na_agua(Vector2(o.x, o.z) + Vector2.from_angle(a * PI * .5) * 5.0)
			if ok: _aguas.append({"p": Vector3(o.x, .05, o.z), "s": i * p.passo, "d": p.dir[i]}); break
	if _aguas.size(): _novo("tainha", "tainha", 5, 3)
func _salta_peixes(k: Kart) -> bool:
	var l := _aguas.filter(func(a): var d: float = c.dist_s(a.s, k.s); return d > 22.0 and d < 62.0)
	if l.is_empty() or _peixes.size(): return false
	var a: Dictionary = l[_r.randi() % l.size()]
	for i in 5: _peixes.append({"i": i, "p": a.p + Vector3(_r.randf_range(-3, 3), -.4, _r.randf_range(-3, 3)), "v": a.d * _r.randf_range(1.5, 3.5) + Vector3.UP * _r.randf_range(5.0, 7.2), "at": i * .28, "fora": false})
	return true
func _nada(dt: float) -> void:
	for i in range(_peixes.size() - 1, -1, -1):
		var o: Dictionary = _peixes[i]; o.at -= dt; if o.at > 0.0: continue
		o.v.y -= 9.8 * dt; o.p += o.v * dt
		if not o.fora and o.p.y > 0.0: o.fora = true; c.efe.estoura("agua", Vector3(o.p.x, .1, o.p.z)); _ouve("agua", o.p, -8.0, 1.3)
		if o.fora and o.p.y < -.2: c.efe.estoura("agua", Vector3(o.p.x, .1, o.p.z)); _mm.tainha.set_instance_transform(o.i, NADA); _peixes.remove_at(i); continue
		_mm.tainha.set_instance_transform(o.i, Transform3D(Basis.looking_at(o.v.normalized(), Vector3.UP) * Basis.from_scale(Vector3.ONE * 1.5), o.p)); _mm.tainha.set_instance_custom_data(o.i, Color(1, o.i * .13, 0, 1))
# ------------------------------------------------------------------ acontecimentos
func _depois(x: float, f: Callable) -> void: _fila.append([x, f])
func acontece(qual := "") -> String:
	var k: Kart = c.humanos[_r.randi() % c.humanos.size()]; var lista := ["fogos", "papel", "bola", "rajada", "caramelo", "caramelo", "peixes", "cocos", "buzina", "bola"]
	if p.id == "santo_amaro": lista = ["rajada", "caramelo"]      # sem festa nem barulho
	var solta := p.id == "cidade"      # aqui não há circuito: as coisas acontecem à frente de quem joga
	if p.mundo and (solta or absf(k.lat) > p.meia(k.s) + 4.0): lista = ["fogos", "rajada", "buzina"]      # longe do circuito
	if qual != "": lista = [qual]
	for t in 8:
		var e: String = lista[_r.randi() % lista.size()]; if e == _ult and qual == "": continue
		var ok := false; var fr := p.enrola(k.s + clampf(absf(k.vel) * 2.4, 26.0, 66.0)); var o := p.ponto(fr) if not solta else k.global_position + k.frente(k.mov) * clampf(absf(k.vel) * 2.4, 26.0, 66.0)
		match e:
			"fogos":
				for i in 4: var q := o + Vector3(_r.randf_range(-26, 26), _r.randf_range(24, 38), _r.randf_range(-26, 26)); _depois(i * .55 + _r.randf() * .25, func(): _ouve("rojao", q - Vector3.UP * 24.0, -6.0)); _depois(i * .55 + .62, func(): c.efe.estoura("fogos", q))
				ok = true
			"papel":
				for i in 3: var q := p.ponto(p.enrola(fr + i * 9.0), _r.randf_range(-2.5, 2.5)) + Vector3.UP * 5.5; _depois(i * .22, func(): c.efe.estoura("chegada", q))
				ok = true
			"bola":
				var l := _bolas.filter(func(x): return not x.on)
				if l.size():
					var b: Dictionary = l[0]; var lado := 1.0 if _r.randf() < .5 else -1.0; b.k = p.ind(fr); b.tr = Transform3D(Basis(), _chao(fr, lado * (p.meia(fr) + 1.0)) + Vector3.UP * 1.4); _joga(b, -p.nrm[b.k] * lado * _r.randf_range(4.5, 6.5) + Vector3.UP * 3.0 + p.dir[b.k] * _r.randf_range(-1.0, 2.5)); _ouve("bola", b.tr.origin, -6.0); ok = true
			"cocos":
				var l := _palmas.filter(func(q): return q.distance_to(o) < 24.0); var liv := _cocos.filter(func(x): return not x.on)
				if l.size() and liv.size() > 1:
					for i in 2: var b: Dictionary = liv[i]; var q: Vector3 = l[_r.randi() % l.size()]; var pr := p.projeta(q, p.ind(fr), 16); b.k = p.ind(pr.x); var lt := signf(pr.y) * (p.meia(pr.x) + _r.randf_range(.2, 1.4)); b.tr = Transform3D(Basis(), _chao(pr.x, lt) + Vector3.UP * (7.5 + i * 2.0)); _joga(b, -p.nrm[b.k] * signf(pr.y) * _r.randf_range(.5, 2.0))
					ok = true
			"rajada": _raj_t = 4.2; ok = true; for i in 3: var q := (p.ponto(p.enrola(fr - 10.0 + i * 10.0), _r.randf_range(-4, 4)) if not solta else o + Vector3(_r.randf_range(-6, 6), 0, _r.randf_range(-6, 6))) + Vector3.UP * 1.5; _depois(i * .3, func(): c.efe.estoura("folhas", q, Vector3(1, .5, .3)))
			"caramelo": ok = not p.id in ["via_mangue", "retornos"] and _late(k)
			"peixes": ok = _salta_peixes(k)
			"buzina": ok = true; for i in 2: _depois(i * .5, func(): Som.toca("buzina", _r.randf_range(.85, 1.15), -15.0))
		if ok and e == "caramelo" and qual == "": Conquistas.soma("caramelo")
		if ok: _ult = e; eventos[e] = eventos.get(e, 0) + 1; return e
	return ""
func passo(dt: float) -> void:
	_t += dt
	# quem empurra o ar: a primeira pessoa e, a seguir, a segunda pessoa ou o kart mais próximo dela
	var a: Kart = c.humanos[0]; var b: Kart = c.humanos[1] if c.humanos.size() > 1 else null
	if b == null:
		var md := 1e9
		for k: Kart in c.karts: if k != a and not k.fora_jogo: var d := k.global_position.distance_squared_to(a.global_position); if d < md: md = d; b = k
	for q in [["sopro_a", a], ["sopro_b", b]]:
		if q[1] == null: continue
		var k: Kart = q[1]; var o := k.global_position + k.global_basis.z * clampf(absf(k.vel) * .075, 0.0, 2.4); RenderingServer.global_shader_parameter_set(q[0], Vector4(o.x, o.y, o.z, clampf((absf(k.vel) - 5.0) / 17.0, 0.0, 1.0)))
	_raj_t = maxf(0.0, _raj_t - dt); var ar := move_toward(_raj, 1.0 if _raj_t > 0.0 else 0.0, dt * .9); if ar != _raj: _raj = ar; RenderingServer.global_shader_parameter_set("rajada", smoothstep(0.0, 1.0, _raj))
	for k in c.karts: _bate(k)
	_rola(dt); _aves(dt); _anda_bichos(dt); _corre_cao(dt); _nada(dt)
	for i in range(_fila.size() - 1, -1, -1):
		_fila[i][0] -= dt; if _fila[i][0] <= 0.0: var f: Callable = _fila[i][1]; _fila.remove_at(i); f.call()
	if not c.valendo: return
	_prox -= dt
	if _prox <= 0.0: _prox = _r.randf_range(9.0, 17.0) if acontece() != "" else 2.0
func _exit_tree() -> void:
	for g in ["sopro_a", "sopro_b"]: RenderingServer.global_shader_parameter_set(g, Vector4(0, -99, 0, 0))
	RenderingServer.global_shader_parameter_set("rajada", 0.0)
