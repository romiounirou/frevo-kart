class_name Mundo extends Node3D
## Mundo aberto: o bairro inteiro sem contenções. Lê dados/livre_<id>.json (onde bate, que chão é, por onde dá para andar), veste modelos/livre_<id>.glb
## e cuida do que há para fazer: sombrinhas escondidas, entregas com hora marcada, pontos famosos e a passagem para o bairro vizinho.
const NOS := ["plano", "barreira", "portico"]      # só fazem sentido na corrida
const ALTO := [0.0, .10, .09, .10, 0.0, 0.0]          # rua, calçada, grama, praça, água
const RAIO := .82
var p: Pista; var c: Node; var J := {}; var L := 0; var A := 0; var x0 := 0.0; var z0 := 0.0; var res := .5; var base := 0.0
var m := PackedByteArray()          # três valores por ponto: distância até o obstáculo, tipo de chão (+16 onde a parede tampa a câmera), alcançável
var rua := ""; var nomes := []; var _tr := 0.0
var sombr := []; var moedas := []; var entrega := {}; var destino := Vector3.INF; var restam := 0.0; var feitas := 0; var passagem := Vector3.ZERO; var saindo := false
var _seguros := []; var _ts := 0.0; var _agua := 0.0; var _bat := 0.0; var _fch := Vector3.ZERO; var _farol: MeshInstance3D; var _coleta: Array[MeshInstance3D] = []; var _t := 0.0
var _balde := {}; var vivo: MundoVivo
const MB := 12.0

static func existe(id: String) -> bool: return FileAccess.file_exists("res://dados/livre_%s.json" % id)
## o que já se achou em cada bairro fica guardado
static func guardado(id: String) -> Dictionary:
	if not Jogo.cfg.get("livre") is Dictionary: Jogo.cfg.livre = {}
	var g: Dictionary = Jogo.cfg.livre
	if not g.get(id) is Dictionary: g[id] = {}
	var q: Dictionary = g[id]
	for k in ["sombrinhas", "lugares", "saltos", "rodas"]: if not q.get(k) is Dictionary: q[k] = {}
	for k in ["entregas", "rachas"]: if not q.has(k): q[k] = 0
	return q

## O que já se fez num bairro: [nome, feito, total]. As entregas e os rachas contam até uma meta, para dar para completar.
static func contas(id: String) -> Array:
	if id == "cidade": return MundoCidade.contas_daqui()
	var g := guardado(id); var V: Dictionary = _vivos.get(id, {})
	if V.is_empty(): var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/vivo_%s.json" % id)); var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pista_%s.json" % id)); V = {"rampas": v.rampas.size(), "rodas": v.rodas.size(), "marcos": j.marcos.size()}; _vivos[id] = V
	return [["Sombrinhas", g.sombrinhas.size(), 20], ["Lugares famosos", mini(g.lugares.size(), V.marcos), V.marcos], ["Rampas", g.saltos.size(), V.rampas], ["Rodas de frevo", g.rodas.size(), V.rodas], ["Entregas", mini(int(g.entregas), META_ENT), META_ENT], ["Rachas vencidos", mini(int(g.rachas), META_RAC), META_RAC]]
static var _vivos := {}
const META_ENT := 12; const META_RAC := 5
static func porcento(id: String) -> int:
	var a := 0.0; var l := contas(id)
	for q in l: a += float(q[1]) / float(q[2])
	return int(a / l.size() * 100.0 + .001)
func confere() -> void:
	if porcento(p.id) >= 100 and not guardado(p.id).has("tudo"): guardado(p.id)["tudo"] = 1; paga(50); c.hud.marco("O bairro é seu!", "Você fez tudo o que havia por aqui e ganhou 50 moedas."); Conquistas.coleciona("bairros", p.id); Jogo.salva()

func monta(pista: Pista) -> void:
	p = pista; name = "Mundo"; J = JSON.parse_string(FileAccess.get_file_as_string("res://dados/livre_%s.json" % p.id)); x0 = J.x0; z0 = J.z0; res = J.res; L = J.larg; A = J.alt; base = J.base
	var im := Image.new(); im.load_png_from_buffer(Marshalls.base64_to_raw(J.mapa)); im.convert(Image.FORMAT_RGB8); m = im.get_data(); J.erase("mapa")
	vivo = MundoVivo.new(self); add_child(vivo); vivo.monta()
	for n: Node in p.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).split("_")[0] in NOS or String(n.name).begins_with("pontes_vizinhas"): n.visible = false
	var g: Node3D = (load("res://modelos/livre_%s.glb" % p.id) as PackedScene).instantiate(); add_child(g); Visual.veste(g)
	for n: MeshInstance3D in g.find_children("lisa*", "MeshInstance3D", true, false): var s := MeshInstance3D.new(); s.mesh = n.mesh; s.name = "sombra_" + String(n.name); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(s)
	_alcances(); _fecha_ruas()
	for q in J.ruas:
		var l := PackedVector2Array()
		for v in q[1]: l.append(Vector2(v[0], v[1]))
		nomes.append([q[0], l])
static func troca_em(q: int, av: bool) -> float: return ([60.0, 85.0, 125.0, 260.0] if av else [30.0, 55.0, 95.0, 160.0])[q]
static func beira(q: int, av: bool) -> float: return ([140.0, 220.0, 380.0, 600.0] if av else [80.0, 130.0, 220.0, 360.0])[q]
## Perto, a fachada com janela, varanda e cobogó; longe, só a parede com a textura. A miudeza da rua some com a distância.
func _alcances() -> void:
	var q := int(Jogo.cfg.qualidade); var av := Jogo.avancado(); var troca := troca_em(q, av); var pe := beira(q, av)
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		match String(n.name).split("_")[0]:
			"fach": n.visibility_range_end = troca; n.visibility_range_end_margin = 4.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q > 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"lisa": n.visibility_range_begin = troca; n.visibility_range_begin_margin = 4.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"sombra": n.visible = q < 3; n.visibility_range_end = troca      # perto, quem faz sombra é a parede simples: a fachada inteira só na Ultra
			"meiofio", "pintura": n.visibility_range_end = pe; n.visibility_range_end_margin = 15.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func arvores() -> Array: return J.inst + vivo.V.barracas.map(func(b): return [b[0], b[1], b[2], base + .08, 1.0, b[3]])

# ------------------------------------------------------------------ consulta do mapa
## A altura de quem pergunta. Na cidade aberta há viaduto: o mesmo ponto do mapa tem o andar de cima e o de baixo (MundoCidade). Sem dizer nada, vale o de baixo.
var ry := -INF
func teto(_x: float, _z: float) -> float: return INF
func _k(x: float, z: float) -> int: return (clampi(int((z - z0) / res), 0, A - 1) * L + clampi(int((x - x0) / res), 0, L - 1)) * 3
func tipo(x: float, z: float) -> int: return m[_k(x, z) + 1] & 15
func alcanca(x: float, z: float) -> bool: return m[_k(x, z) + 2] > 127
func alto(x: float, z: float) -> bool: return m[_k(x, z) + 1] & 16 != 0
## distância em metros até o obstáculo mais próximo; negativa dentro dele
func dist(x: float, z: float) -> float:
	var u := clampf((x - x0) / res - .5, 0.0, L - 1.001); var v := clampf((z - z0) / res - .5, 0.0, A - 1.001); var i := int(u); var j := int(v); var fx := u - i; var fz := v - j; var a := (j * L + i) * 3; var b := a + L * 3
	return (lerpf(lerpf(m[a], m[a + 3], fx), lerpf(m[b], m[b + 3], fx), fz) - 128.0) * .1
## quadros de 32 m que têm água por perto (até uns 110 m), para saber se vale desenhar o reflexo
var _aguas := {}
func agua_perto(x: float, z: float) -> bool:
	if _aguas.is_empty():
		_aguas[Vector2i(99999, 0)] = true; var ps := maxi(1, int(8.0 / res))
		for j in range(0, A, ps):
			for i in range(0, L, ps):
				if m[(j * L + i) * 3 + 1] & 15 != 5: continue
				var c := Vector2i(int(i * res / 32.0), int(j * res / 32.0))
				_aguas[c] = true
		for c: Vector2i in _aguas.keys():
			for a in range(-3, 4): for b in range(-3, 4): if not _aguas.has(c + Vector2i(a, b)): _aguas[c + Vector2i(a, b)] = true
	return _aguas.has(Vector2i(int((x - x0) / 32.0), int((z - z0) / 32.0)))
func grad(x: float, z: float) -> Vector3:
	var g := Vector3(dist(x + .4, z) - dist(x - .4, z), 0, dist(x, z + .4) - dist(x, z - .4)); return g.normalized() if g.length_squared() > .0001 else Vector3.ZERO
func chao(x: float, z: float) -> float:
	var h := 0.0; for o in [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3)]: h += ALTO[mini(5, tipo(x + o.x, z + o.y))]
	return base + h * .25 + vivo.altura(x, z)
## puxa a câmera para perto quando há parede entre ela e o kart
func camera(o: Vector3, q: Vector3) -> Vector3:
	var d := Vector2(q.x - o.x, q.z - o.z); var n := maxi(2, int(d.length() / .35))
	for i in range(2, n + 2):
		var f := float(i) / n
		if alto(o.x + d.x * f, o.z + d.y * f): f = maxf(.22, f - 1.6 / n); return Vector3(o.x + d.x * f, q.y + (1.0 - f) * .9, o.z + d.y * f)
	return q

# ------------------------------------------------------------------ o kart solto na rua
## Corrige a posição pedida pelo kart: empurra para fora do que é sólido, dá a altura do chão e resolve o banho de rio. Atualiza também a posição na pista, usada pelo calor e pela luz.
func anda(k: Kart, q: Vector3, dt: float) -> Vector3:
	var meu: bool = k == c.eu
	if meu: _bat = maxf(0.0, _bat - dt)
	if meu and _agua > 0.0: return _boia(k, q, dt)
	q = _encosta(k, q, meu)
	if not meu:      # os conhecidos seguem uma rota: se saírem do mapa, voltam ao meio da rua
		if dist(q.x, q.z) < -.6 or tipo(q.x, q.z) == 5: desvira(k); return k.global_position
		k.fora_piso = tipo(q.x, q.z) == 2; return Vector3(q.x, chao(q.x, q.z), q.z)
	# preso dentro de alguma coisa: volta ao último ponto bom
	if dist(q.x, q.z) < -1.0: _volta_ao_bom(k); return k.global_position
	_ts += dt; var tp := tipo(q.x, q.z)
	if tp == 5 and not k.ar and dist(q.x, q.z) > .3: _mergulha(k, q); return q
	if _ts > .45 and tp != 5 and dist(q.x, q.z) > 1.5 and alcanca(q.x, q.z): _ts = 0.0; _seguros.append([q, k.yaw]); if _seguros.size() > 5: _seguros.pop_front()
	k.fora_piso = tp == 2
	if k._vez % 20 == 0: k.idx = p.indice_global(q)
	var r := p.projeta(q, k.idx, 9); k.s = r.x; k.lat = r.y; k.idx = p.ind(r.x); k.prog = r.x; k.contramao = 0.0
	return Vector3(q.x, chao(q.x, q.z), q.z)
func _mergulha(k: Kart, q: Vector3) -> void:
	_agua = 1.5; var ya := nivel_agua(q.x, q.z) + .3; Som.toca("agua", .8); c.efe.estoura("agua", Vector3(q.x, ya, q.z)); c.efe.estoura("agua", Vector3(q.x, ya, q.z), k.frente(k.mov) * .6 + Vector3.UP); c.treme(k, .8); c.avisa(k, "Banho de rio!"); Conquistas.soma("mergulhos")
## Empurra para fora do que é sólido e faz a batida.
func _encosta(k: Kart, q: Vector3, meu: bool) -> Vector3:
	var f := k.frente(k.yaw) * .52; var nor := Vector3.ZERO
	for it in 3:
		var pior := 0.0; var g := Vector3.ZERO
		for s in [1.0, -1.0]:
			var x: float = q.x + f.x * s; var z: float = q.z + f.z * s; var falta := RAIO - dist(x, z)
			if falta > pior: pior = falta; g = grad(x, z)
		if pior <= 0.02 or g == Vector3.ZERO: break
		q += g * minf(pior, 1.2); nor += g
	var cc := _carro(k, q)
	if cc != Vector3.ZERO: q += cc; nor += cc.normalized()
	if nor != Vector3.ZERO: _bateu(k, nor.normalized(), meu)
	return q
func _bateu(k: Kart, n: Vector3, meu := true) -> void:
	var dv := k.frente(k.mov) * signf(k.vel + .001); var imp := -dv.dot(n) * absf(k.vel); k.bate_lado = signf(-n.dot(k.global_basis.x))
	if imp <= 0.0: return
	if imp > 2.5:
		if meu and _bat <= 0.0: _bat = .28; k.evento.emit(k, "parede")
		k.vel *= clampf(1.0 - imp / 30.0, .30, 1.0); k.emp += n * minf(imp * .22, 3.6)
	if imp > 8.0: k.der = 0; k.carga = 0.0
	var de_frente := -dv.dot(n)
	if de_frente < .86:      # de raspão, escorrega ao longo da parede; de frente, para
		var t := (dv + n * de_frente).normalized() * signf(k.vel + .001); var a := atan2(-t.x, -t.z); k.mov = lerp_angle(k.mov, a, .45); k.yaw = lerp_angle(k.yaw, a, .08)
	elif k.vel > 0.0: k.vel = minf(k.vel, 2.0)
func _boia(k: Kart, q: Vector3, dt: float) -> Vector3:
	_agua -= dt; k.vel = move_toward(k.vel, 0.0, 30.0 * dt); k.ar = false
	if _agua <= 0.0: _volta_ao_bom(k); c.efe.estoura("pouso", k.global_position); return k.global_position
	return Vector3(k.global_position.x, move_toward(k.global_position.y, nivel_agua(q.x, q.z) + .1 + sin(_agua * 9.0) * .12, dt * 3.4), k.global_position.z)
## Altura da água naquele ponto. Nos bairros feitos à mão ela é sempre zero.
func nivel_agua(_x: float, _z: float) -> float: return 0.0
func _volta_ao_bom(k: Kart) -> void:
	var s: Array = _seguros[0] if _seguros.size() else [passagem, k.yaw]; poe(k, s[0], s[1]); k.imune = 1.5; _agua = 0.0
## O facho amarelo mostra para onde ir. Acabou a entrega ou o racha, ele some; na cidade inteira, volta para o destino que a pessoa marcou no mapa.
func _apaga_farol() -> void: _farol.visible = false
## Há entregas para pegar agora?
func oferece() -> bool: return entrega.is_empty() and vivo.racha.is_empty()
## Larga a entrega no meio (botão da pausa).
func desiste() -> void: if not entrega.is_empty(): c.hud.marco("Entrega cancelada", "Há outros fachos azuis esperando por aí."); _acaba(c.eu.global_position)
func poe(k: Kart, q: Vector3, a: float) -> void:
	if c == null or k == c.eu: _agua = 0.0; vivo._salto = {}      # quem foi posto em outro lugar não saltou até lá
	k.global_position = Vector3(q.x, chao(q.x, q.z), q.z); k.yaw = a; k.mov = a; k.vel = 0.0; k.emp = Vector3.ZERO; k.der = 0; k.ar = false; k.vy = 0.0; k._chao_ant = k.global_position.y; k._gv = 0.0; k.idx = p.indice_global(q); k.rotation = Vector3(0, a, 0); k.reset_physics_interpolation(); var cm: CameraKart = c.cam_de(k) if c.jogs.size() else null; if cm: cm.ini = true
## Volta para o meio da rua mais próxima (botão da pausa).
func desvira(k: Kart) -> void: na_rua(k, k.global_position)
## põe o kart na rua mais perto de um lugar
func na_rua(k: Kart, o: Vector3) -> void:
	var melhor := Vector3.INF; var md := 1e9; var a := k.yaw
	for q in nomes:
		var l: PackedVector2Array = q[1]
		for i in l.size() - 1:
			var w := Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.z), l[i], l[i + 1]); var d := w.distance_squared_to(Vector2(o.x, o.z))
			if d < md and alcanca(w.x, w.y) and dist(w.x, w.y) > 1.6 and tipo(w.x, w.y) == 0: md = d; melhor = Vector3(w.x, 0, w.y); var u := l[i + 1] - l[i]; a = atan2(-u.x, -u.y)
	if melhor != Vector3.INF: poe(k, melhor, a)
## Carros de verdade na rua: caixa contra círculo.
func _carro(k: Kart, q: Vector3) -> Vector3:
	var v: Vida = p.vida
	if v == null: return Vector3.ZERO
	for t in v.carros_agora:
		var o: Vector3 = t[0]; var dx := q.x - o.x; var dz := q.z - o.z
		if dx * dx + dz * dz > 60.0 or absf(k.global_position.y - o.y) > 2.6: continue      # o do viaduto não bate em quem passa embaixo
		var fr: Vector3 = t[1]; var a := dx * fr.x + dz * fr.z; var l := -dx * fr.z + dz * fr.x; var ha: float = t[2]; var hl: float = t[3] + .72; ha += .9
		if absf(a) < ha and absf(l) < hl:
			var sai := Vector3(fr.x, 0, fr.z) * signf(a) * (ha - absf(a)) if ha - absf(a) < hl - absf(l) else Vector3(-fr.z, 0, fr.x) * signf(l) * (hl - absf(l))
			if k == c.eu and _bat <= 0.0 and absf(k.vel) > 4.0: Som.toca("buzina", randf_range(.85, 1.15), -9.0)
			return sai
	return Vector3.ZERO

# ------------------------------------------------------------------ fim do mundo: rua em obras
func _fecha_ruas() -> void:
	var cones := []; var tab := []
	for q in J.ruas:
		var l: Array = q[1]
		for e in 2:
			var a := Vector2(l[0][0], l[0][1]) if e == 0 else Vector2(l[-1][0], l[-1][1]); var b := Vector2(l[1][0], l[1][1]) if e == 0 else Vector2(l[-2][0], l[-2][1]); var u := (b - a).normalized(); var n := Vector2(-u.y, u.x); var o := Vector2.INF
			if alcanca(a.x, a.y): continue
			for i in range(1, 40):
				var w := a + u * i * .5; if alcanca(w.x, w.y) and tipo(w.x, w.y) == 0: o = w - u * .9; break
			if o == Vector2.INF or tab.any(func(t): return t[0].distance_to(o) < 5.0): continue
			var e0 := 0.0; var e1 := 0.0
			while e0 < 9.0 and tipo((o + n * e0).x, (o + n * e0).y) == 0 and dist((o + n * e0 + u * 2.0).x, (o + n * e0 + u * 2.0).y) > -.2: e0 += .5
			while e1 < 9.0 and tipo((o - n * e1).x, (o - n * e1).y) == 0 and dist((o - n * e1 + u * 2.0).x, (o - n * e1 + u * 2.0).y) > -.2: e1 += .5
			if e0 + e1 < 2.0: continue
			tab.append([o + n * (e0 - e1) * .5, u, e0 + e1])
	if tab.is_empty(): return
	var T := []
	for t in tab:
		var o: Vector2 = t[0]; var u: Vector2 = t[1]; var w: float = t[2]; var a := atan2(-u.x, -u.y); var k := maxi(1, int(w / 2.6))
		for i in k: var d := (i + .5) / k * w - w * .5; T.append(Transform3D(Basis(Vector3.UP, a), Vector3(o.x - u.y * d, base, o.y + u.x * d)))
		for i in maxi(2, int(w / 1.9)): var d := (i + .5) / maxi(2, int(w / 1.9)) * w - w * .5; cones.append(Transform3D(Basis(), Vector3(o.x - u.y * d + u.x * 1.1, base + .36, o.y + u.x * d + u.y * 1.1)))
	_multi(_cavalete(), T, 260.0); _multi(Visual.malha("obj_solto_cone"), cones, 160.0)
func _multi(malha: Mesh, T: Array, vis: float) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha; mm.instance_count = T.size()
	for i in T.size(): mm.set_instance_transform(i, T[i])
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.name = "obras"; add_child(o)
## cavalete de obra: duas tábuas listradas e pés, com uma luz de aviso
func _cavalete() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caixa := func(o: Vector3, t: Vector3, cor: Color) -> void:
		var b := BoxMesh.new(); b.size = t; var ar := b.get_mesh_arrays()
		for i in ar[Mesh.ARRAY_INDEX]: st.set_color(cor); st.set_normal(ar[Mesh.ARRAY_NORMAL][i]); st.add_vertex(ar[Mesh.ARRAY_VERTEX][i] + o)
	for h in [.55, .95]:
		for i in 6: caixa.call(Vector3(-1.0 + i * .4, h, 0), Vector3(.4, .26, .05), Color("#f26a1b") if i % 2 == 0 else Color("#f6f2e6"))
	for x in [-1.05, 1.05]: caixa.call(Vector3(x, .55, 0), Vector3(.09, 1.1, .09), Color("#4a4d55")); caixa.call(Vector3(x, .05, 0), Vector3(.12, .1, .7), Color("#4a4d55")); caixa.call(Vector3(x, 1.18, 0), Vector3(.16, .16, .16), Color("#ffb21a"))
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = .6; st.set_material(mt); return st.commit()

# ------------------------------------------------------------------ o que há para fazer
func comeca(corrida: Node) -> void:
	c = corrida; var g := guardado(p.id); feitas = int(g.entregas); passagem = Vector3(J.passagem[0], base, J.passagem[1])
	for i in J.sombrinhas.size():
		if g.sombrinhas.has(str(i)): continue
		var q: Array = J.sombrinhas[i]; var no := MeshInstance3D.new(); no.mesh = Visual.malha("item_sombrinha"); no.scale = Vector3.ONE * 1.5; no.position = Vector3(q[0], chao(q[0], q[1]) + .5, q[1]); no.visibility_range_end = 170.0; add_child(no); sombr.append({"i": i, "p": no.position, "no": no})
	var mq := MultiMesh.new(); mq.transform_format = MultiMesh.TRANSFORM_3D; mq.mesh = Visual.malha("item_moeda"); mq.instance_count = J.moedas.size(); _moe = mq
	for i in J.moedas.size():
		var q: Array = J.moedas[i]; var o := Vector3(q[0], chao(q[0], q[1]) + .15, q[1]); moedas.append({"i": i, "p": o, "t": 0.0}); mq.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * .4), o)); var b := Vector2i(floori(o.x / MB), floori(o.z / MB)); if not _balde.has(b): _balde[b] = []
		_balde[b].append(moedas[-1])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mq; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "moedas_livres"; add_child(mi)
	_farol = _faz_farol(Color("#ffd21a")); _farol.visible = false
	for i in 3: _coleta.append(_faz_farol(Color("#35c8ff")))
	Som.ambiente({"rio": .30 if p.id == "recife_antigo" else 0.0, "aves": .55 if p.id == "treze_maio" and p.noite < .4 else .08 if p.noite < .4 else 0.0, "grilos": .5 if p.noite >= .4 else 0.0, "rua": .28})
	_perto_coleta(c.eu.global_position); vivo.comeca(c); var pa := _faz_farol(Color("#ff4fa0"), 1.5); pa.position = Vector3(passagem.x, base, passagem.z)
var _moe: MultiMesh
func _faz_farol(cor: Color, esc := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 2.1 * esc; cy.bottom_radius = 2.1 * esc; cy.height = 26.0; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 28; cy.rings = 1; n.mesh = cy
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/farol.gdshader"); mt.set_shader_parameter("cor", cor); n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func _poe_farol(n: MeshInstance3D, q: Vector3) -> void: n.position = Vector3(q.x, base + 13.0, q.z); n.visible = true
func ent(i: int) -> Vector3: var q: Array = J.entregas[posmod(i, J.entregas.size())]; return Vector3(q[0], base, q[1])
## as três coletas mais próximas ficam acesas
var _ords := []
func _perto_coleta(o: Vector3) -> void:
	_ords = range(J.entregas.size()); _ords.sort_custom(func(a, b): return ent(a).distance_squared_to(o) < ent(b).distance_squared_to(o)); _ords = _ords.slice(0, 3)
	for i in 3: _poe_farol(_coleta[i], ent(_ords[i])); _coleta[i].visible = oferece()
const FRETES := ["um bolo de rolo", "vinte tapiocas", "a sombrinha da porta-bandeira", "um caldo de cana gelado", "o trombone da orquestra", "a fantasia do Homem da Meia-Noite", "um caranguejo cevado", "a cola da prova", "o bolo de casamento", "a máscara do Papangu", "um queijo coalho", "o estandarte do bloco"]
func passo(dt: float) -> void:
	_t += dt; var k: Kart = c.eu; var o := k.global_position
	if saindo: return
	vivo.passo(dt)
	if _agua > 0.0: return
	for s in sombr: if is_instance_valid(s.no) and s.p.distance_squared_to(o) < 40000.0: s.no.rotation.y = _t * 1.6; s.no.position.y = s.p.y + .25 + sin(_t * 2.2 + s.i) * .14
	for i in range(sombr.size() - 1, -1, -1):
		var s: Dictionary = sombr[i]; if Vector2(s.p.x - o.x, s.p.z - o.z).length_squared() > 5.3: continue
		s.no.queue_free(); sombr.remove_at(i); var g := guardado(p.id); g.sombrinhas[str(s.i)] = 1; paga(5); c.efe.estoura("chegada", s.p); Som.toca("vitoria" if sombr.is_empty() else "item"); k.impulso(.8, 1.25); var n: int = J.sombrinhas.size()
		c.hud.marco("Sombrinha %d de %d" % [n - sombr.size(), n], "Todas as sombrinhas deste bairro são suas!" if sombr.is_empty() else "Ainda faltam %d por aqui." % sombr.size()); Conquistas.marca("sombrinhas_" + p.id, n - sombr.size()); Jogo.salva(); confere()
	var b := Vector2i(floori(o.x / MB), floori(o.z / MB))
	for i in [-1, 0, 1]:
		for j in [-1, 0, 1]:
			for q in _balde.get(b + Vector2i(i, j), []):
				if q.t > _t: continue
				var d := Vector2(q.p.x - o.x, q.p.z - o.z).length_squared(); _moe.set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, _t * 3.0 + q.i), q.p))
				if d < 1.9: q.t = _t + 120.0; _volta_moeda.append(q); _moe.set_instance_transform(q.i, Transform3D(Basis.from_scale(Vector3.ZERO), q.p)); k.moedas += 1; Som.toca("moeda", 1.0, -8.0); c.efe.estoura("moeda", q.p + Vector3.UP * .4); k.ferve(.018); Conquistas.soma("moedas"); if k.moedas % 5 == 0: paga(1)
	while _volta_moeda.size() and _volta_moeda[0].t < _t: var q: Dictionary = _volta_moeda.pop_front(); _moe.set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, 0), q.p))
	if vivo.racha.is_empty(): _entregas(k, o, dt)
	_lugares(o)
	_tr -= dt
	if _tr <= 0.0: _tr = .4; rua = _acha_rua(Vector2(o.x, o.z)); if entrega.is_empty(): _perto_coleta(o)
	var dp := Vector2(passagem.x - o.x, passagem.z - o.z).length()
	if dp > 14.0: _pode_passar = true
	elif dp < 3.2 and _pode_passar and vivo.racha.is_empty():
		if entrega.is_empty(): _atravessa()
		else: _pode_passar = false; c.hud.marco("Entrega em andamento", "Entregue antes de mudar de bairro.")
var _volta_moeda := []; var _pode_passar := false
func paga(n: int) -> void: var e := Carreira.est(); e.moedas = Carreira.moedas() + n; k_ganho += n
var k_ganho := 0
func _entregas(k: Kart, o: Vector3, dt: float) -> void:
	if entrega.is_empty():
		if _larguei != Vector3.INF and Vector2(_larguei.x - o.x, _larguei.z - o.z).length() > 12.0: _larguei = Vector3.INF
		for i in _ords:
			var a := ent(i); if a.is_equal_approx(_larguei) or Vector2(a.x - o.x, a.z - o.z).length() > 3.4 or absf(k.vel) > 26.0: continue
			var para := posmod(i + 4 + feitas % 5, J.entregas.size()); if para == i: para = posmod(i + 1, J.entregas.size())
			destino = ent(para); var d := a.distance_to(destino); restam = d * 1.75 / 13.0 + 12.0; entrega = {"de": i, "para": para, "que": FRETES[(i + feitas) % FRETES.size()], "tot": restam}; _poe_farol(_farol, destino); for f in _coleta: f.visible = false
			Som.toca("item"); Som.narra("entrega", 1, true); c.hud.marco("Entrega!", "Leve %s até %s." % [entrega.que, _artigo(_acha_rua(Vector2(destino.x, destino.z), 40.0))]); break
		return
	restam -= dt; var dd := Vector2(destino.x - o.x, destino.z - o.z).length()
	if dd < 3.8:
		feitas += 1; guardado(p.id).entregas = feitas; paga(8); k.moedas += 8; Som.toca("vitoria"); Som.narra("entregue", 1, true); c.efe.estoura("chegada", Vector3(destino.x, base + 1.0, destino.z)); k.impulso(1.2, 1.3); c.hud.marco("Entregue!", "Sobraram %d segundos. Você ganhou 8 moedas." % int(restam)); Conquistas.soma("entregas"); Jogo.salva(); confere(); _acaba(o)
	elif restam <= 0.0: Som.toca("clique", .6); Som.narra("atrasou", 1, true); c.hud.marco("Chegou tarde", "Já esfriou. Pegue outra entrega num facho azul."); _acaba(o)
var _larguei := Vector3.INF      # o ponto da última entrega só vira coleta depois que a pessoa se afasta
func _acaba(o: Vector3) -> void: _larguei = destino; entrega = {}; destino = Vector3.INF; _apaga_farol(); _perto_coleta(o)
func _lugares(o: Vector3) -> void:
	var g: Dictionary = guardado(p.id).lugares
	for q in p.J.marcos:
		var d := Vector2(q.x - o.x, q.z - o.z).length(); var ja: bool = c.vistos.has(q.nome)
		if d < 48.0 and not ja:
			c.vistos[q.nome] = 1; c.hud.marco(q.nome, q.texto)
			if not g.has(q.nome): g[q.nome] = 1; paga(3); Jogo.salva(); confere()
			return
const MASC := ["Cais", "Beco", "Largo", "Parque", "Pátio", "Viaduto", "Córrego", "Corrego", "Alto", "Acesso", "Corredor", "Caminho", "Ramal", "Pontilhão", "Calçadão", "Conjunto", "Loteamento", "Campo", "Terminal", "TI", "T.I", "T.I.", "Mercado", "Girador", "Dique", "Camelódromo", "Curado", "Trecho", "Desembarque", "Retorno", "Túnel", "Elevado", "Jardim", "Sítio", "Engenho", "Passeio", "Bairro"]
static func _artigo(n: String) -> String: return ("o " if n.split(" ")[0] in MASC else "a ") + n
## O nível do chão sem calçada nem ponte, o que o painel conta e o nome do que a seta mostra: cada mundo tem os seus.
func solo(_x: float, _z: float) -> float: return base
func placar() -> String: var n: int = J.sombrinhas.size(); return "Sombrinhas: %d de %d" % [n - sombr.size(), n]
func rotulo() -> String: return "Entrega"
func _acha_rua(o: Vector2, ate := 16.0) -> String:
	var n := ""; var md := ate * ate
	for q in nomes:
		var l: PackedVector2Array = q[1]
		for i in l.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(o, l[i], l[i + 1]).distance_squared_to(o)
			if d < md: md = d; n = q[0]
	return n if n != "" else rua if rua != "" else String(p.J.bairro)
func _atravessa() -> void:
	saindo = true; Conquistas.soma("passagens"); Jogo.salva(); Som.toca("turbo"); Jogo.pista = J.vizinho; Jogo.chegou_a_pe = true; Jogo.ir_corrida()
## por onde se entra: pelo meio do bairro ou, vindo do vizinho, pela passagem
func entrada(k: Kart) -> void:
	if not Jogo.chegou_a_pe: _pode_passar = true; return
	Jogo.chegou_a_pe = false; var a := Vector2(J.passagem[0], J.passagem[1]); var melhor := 0.0; var md := -1.0
	for i in 16:      # olha para o lado mais livre
		var g := TAU * i / 16.0; var f := k.frente(g); var t := 0.0
		while t < 45.0 and dist(a.x + f.x * t, a.y + f.z * t) > 1.1 and tipo(a.x + f.x * t, a.y + f.z * t) == 0: t += 1.0
		if t > md: md = t; melhor = g
	poe(k, Vector3(a.x, 0, a.y), melhor)
