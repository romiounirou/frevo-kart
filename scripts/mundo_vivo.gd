class_name MundoVivo extends Node3D
## O que dá vida ao mundo aberto além do mapa: rampas, rodas de frevo, os conhecidos que passeiam pelas ruas e os rachas contra eles.
## Os lugares vêm de dados/vivo_<id>.json (tools/livre_vivo.py), que os tira do mapa de colisão.
const ALT := 1.35            # altura da rampa
const ABA := 1.0             # largura do chanfro de cada lado
var m: Mundo; var c: Node; var V := {}; var rotas: Rotas
var gente := []              # os conhecidos: {k, rota, i, para, preso, espera, desvio}
var racha := {}; var segura := false      # racha: {k, alvo, fase, t, rota, tot}; segura: contagem, ninguém anda
var gps := PackedVector2Array(); var _gps_i := 0; var _gps_t := 0.0; var _gps_alvo := Vector3.INF; var _gps_pediu := false
var _pontos := PackedVector2Array(); var _r := RandomNumberGenerator.new(); var _tv := 0.0; var _salto := {}; var _roda_t := 0.0; var _roda := -1; var _tent := 0; var perto_de: Kart = null; var _ncont := 9
func _init(mu: Mundo) -> void: m = mu; name = "MundoVivo"
func monta() -> void:
	V = JSON.parse_string(FileAccess.get_file_as_string("res://dados/vivo_%s.json" % m.p.id)); _r.randomize()
	var T := []; for q in V.rampas: T.append(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], m.base, q[1])))
	m._multi(_malha_rampa(), T, 300.0); for b in V.barracas: _carimba(b[1], b[2], .85)
## põe um obstáculo redondo no mapa de colisão, para o que não estava lá quando ele foi feito
func _carimba(x: float, z: float, r: float) -> void:
	for j in range(int((z - 9.0 - m.z0) / m.res), int((z + 9.0 - m.z0) / m.res)):
		for i in range(int((x - 9.0 - m.x0) / m.res), int((x + 9.0 - m.x0) / m.res)):
			if i < 0 or j < 0 or i >= m.L or j >= m.A: continue
			var d := Vector2(m.x0 + (i + .5) * m.res - x, m.z0 + (j + .5) * m.res - z).length() - r; var k := (j * m.L + i) * 3; m.m[k] = mini(m.m[k], clampi(int(d * 10.0 + 128.0), 0, 255))
func comeca(corrida: Node) -> void:
	c = corrida; rotas = Rotas.new(m)
	for q in m.nomes:
		var l: PackedVector2Array = q[1]
		for i in l.size() - 1:
			var n := maxi(1, int(l[i].distance_to(l[i + 1]) / 9.0))
			for j in n: var o := l[i].lerp(l[i + 1], float(j) / n); if m.alcanca(o.x, o.y) and m.tipo(o.x, o.y) == 0 and m.dist(o.x, o.y) > 2.4: _pontos.append(o)
	for k: Kart in c.karts:
		if k != c.eu: gente.append({"k": k, "rota": PackedVector2Array(), "i": 0, "preso": 0.0, "espera": 0.0, "desvio": 0.0, "pede": false, "total": 0.0})
	for n in gente: _aparece(n, 30.0, 120.0)
func _exit_tree() -> void: if rotas: rotas.fecha()
func _de(k: Kart) -> Dictionary:
	for n in gente: if n.k == k: return n
	return {}

# ------------------------------------------------------------------ rampas
func altura(x: float, z: float) -> float:
	var h := 0.0
	for q in V.get("rampas", []):
		var dx: float = x - q[0]; var dz: float = z - q[1]
		if dx * dx + dz * dz > 64.0: continue
		var g: float = q[2]; var s := absf(-dx * sin(g) - dz * cos(g)); var t := absf(dx * cos(g) - dz * sin(g)); h = maxf(h, ALT * clampf((V.meia - s) / V.meia, 0.0, 1.0) * clampf((V.larg + ABA - t) / ABA, 0.0, 1.0))
	return h
## quanto o chão sobe na direção do kart (seno da ladeira)
func ladeira(k: Kart) -> float:
	var o := k.global_position; var f := k.frente(k.yaw); var a := altura(o.x + f.x * .8, o.z + f.z * .8); var b := altura(o.x - f.x * .8, o.z - f.z * .8); return 0.0 if a == b else clampf((a - b) / 1.6, -.6, .6)
func _malha_rampa() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var L: float = V.larg; var C: float = V.meia; var tri := func(a: Vector3, b: Vector3, d: Vector3, cor: Color) -> void:
		var n := (d - a).cross(b - a).normalized()
		for v in [a, b, d]: st.set_color(cor); st.set_normal(n); st.set_uv(Vector2(v.x, v.z) * .5); st.add_vertex(v)
	var quad := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, cor: Color) -> void: tri.call(a, b, d, cor); tri.call(a, d, e, cor)
	var y := func(s: float) -> float: return ALT * (1.0 - absf(s) / C) + .015
	for lado in [1.0, -1.0]:
		var nt := 9
		for i in nt:      # tábuas atravessadas, com um friso escuro entre elas
			var s0 := C * i / nt; var s1 := C * (i + .93) / nt; var s2 := C * (i + 1.0) / nt; var cor := Color("#d9a566") if i % 2 else Color("#c98f4e")
			for f in [[s0, s1, cor], [s1, s2, Color("#5b3a1c")]]:
				var P := [Vector3(-L * lado, y.call(f[0]), f[0] * lado), Vector3(-L * lado, y.call(f[1]), f[1] * lado), Vector3(L * lado, y.call(f[1]), f[1] * lado), Vector3(L * lado, y.call(f[0]), f[0] * lado)]; quad.call(P[3], P[2], P[1], P[0], f[2])
				for x in [1.0, -1.0]:      # chanfro listrado de vermelho e amarelo
					var a := Vector3(L * x, y.call(f[0]), f[0] * lado); var b := Vector3(L * x, y.call(f[1]), f[1] * lado); var a2 := Vector3((L + ABA) * x, .0, f[0] * lado); var b2 := Vector3((L + ABA) * x, .0, f[1] * lado); var cl := Color("#e4262c") if i % 2 else Color("#ffd21a")
					if x * lado > 0.0: quad.call(a, a2, b2, b, cl)
					else: quad.call(b, b2, a2, a, cl)
		for i in 3:      # setas que apontam para o alto
			var s := C * (.80 - i * .24); var e := .75; var P := [Vector3(0, y.call(s - e) + .012, (s - e) * lado), Vector3(.95, y.call(s) + .012, s * lado), Vector3(0, y.call(s - .32) + .012, (s - .32) * lado), Vector3(-.95, y.call(s) + .012, s * lado)]
			for w in [[0, 1, 2], [0, 2, 3]]:
				if lado > 0.0: tri.call(P[w[0]], P[w[2]], P[w[1]], Color("#fff7e0"))
				else: tri.call(P[w[0]], P[w[1]], P[w[2]], Color("#fff7e0"))
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = .72; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.normal_enabled = true; mt.normal_texture = load("res://texturas/madeira_nor.png"); mt.normal_scale = .6; st.generate_tangents(); st.set_material(mt); return st.commit()
func _qual_rampa(o: Vector3) -> int:
	for i in V.rampas.size(): if Vector2(o.x - V.rampas[i][0], o.z - V.rampas[i][1]).length() < V.meia + 1.5: return i
	return -1
func _saltos(k: Kart) -> void:
	var o := k.global_position
	if k.ar:
		if _salto.is_empty(): var i := _qual_rampa(o); if i >= 0: _salto = {"i": i, "o": o}
		return
	if not _salto.is_empty():
		var d := Vector2(o.x - _salto.o.x, o.z - _salto.o.z).length(); var i: int = _salto.i; _salto = {}
		if d < 5.0 or k.rodando > 0.0: return
		var g: Dictionary = Mundo.guardado(m.p.id).saltos; var ch := str(i); var antes := float(g.get(ch, 0.0)); k.ferve(.08, "Salto")
		if antes == 0.0: g[ch] = snappedf(d, .1); m.paga(3); Som.toca("item"); c.hud.marco("Salto de %d metros!" % roundi(d), "Rampa %d de %d deste bairro." % [g.size(), V.rampas.size()]); Conquistas.soma("rampas"); Jogo.salva(); m.confere()
		elif d > antes + .5: g[ch] = snappedf(d, .1); m.paga(1); c.hud.marco("Salto de %d metros!" % roundi(d), "Seu recorde nesta rampa era de %d." % roundi(antes)); Jogo.salva()

# ------------------------------------------------------------------ rodas de frevo
## derrapar perto da roda faz o povo gostar; cada roda conquistada conta uma vez
func _rodas(k: Kart, dt: float) -> void:
	var o := k.global_position; var i := -1
	for j in V.rodas.size(): if Vector2(V.rodas[j][0] - o.x, V.rodas[j][1] - o.z).length() < 13.0: i = j; break
	if i != _roda: _roda = i; _roda_t = 0.0
	if i < 0 or k.der == 0 or k.ar: return
	_roda_t += dt; k.frevo = minf(1.0, k.frevo + dt * .12)
	if _roda_t < .7: return
	_roda_t = -6.0; var g: Dictionary = Mundo.guardado(m.p.id).rodas; var q := Vector3(V.rodas[i][0], m.base + 1.6, V.rodas[i][1]); c.efe.estoura("chegada", q); Som.toca("passinho", 1.0, -5.0); k.vibra = 1.4; k.ferve(.08, "O povo gostou")
	if not g.has(str(i)): g[str(i)] = 1; m.paga(3); c.hud.marco("A roda abriu para você!", "Roda de frevo %d de %d." % [g.size(), V.rodas.size()]); Conquistas.soma("rodas"); Jogo.salva(); m.confere()

# ------------------------------------------------------------------ passeio dos conhecidos
func _na_vista(o: Vector2) -> bool:
	var e: Vector3 = c.eu.global_position; var d := Vector2(o.x - e.x, o.y - e.z); var n := maxi(2, int(d.length() / 2.0))
	for i in range(1, n): var f := float(i) / n; if m.alto(e.x + d.x * f, e.z + d.y * f): return false
	return true
## surge numa rua por perto, onde ninguém está olhando, e toma o rumo de quem joga
func _aparece(n: Dictionary, de := 90.0, ate := 190.0) -> void:
	var e: Vector3 = c.eu.global_position; var k: Kart = n.k
	for t in 40:
		var o := _pontos[_r.randi() % _pontos.size()]; var d := o.distance_to(Vector2(e.x, e.z))
		if d < de or d > ate or (t < 30 and _na_vista(o)) or gente.any(func(x): return x.k != k and x.k.global_position.distance_to(Vector3(o.x, x.k.global_position.y, o.y)) < 12.0): continue
		m.poe(k, Vector3(o.x, 0, o.y), _r.randf() * TAU); n.rota = PackedVector2Array(); n.i = 0; n.espera = 0.0; n.vira = true; return
func _novo_rumo(n: Dictionary) -> void:
	if n.pede: return
	var e: Vector3 = c.eu.global_position; var k: Kart = n.k; var o := k.global_position; var alvo := Vector2.INF; var nota := -1e9
	for t in 14:      # prefere um ponto que passe perto de quem joga, mas longe de onde já está
		var q := _pontos[_r.randi() % _pontos.size()]; var v := minf(q.distance_to(Vector2(o.x, o.z)), 160.0) - q.distance_to(Vector2(e.x, e.z)) * .5 + _r.randf() * 60.0; if v > nota: nota = v; alvo = q
	n.pede = true; rotas.pede(o, Vector3(alvo.x, 0, alvo.y), _recebe.bind(n))
func _recebe(r: PackedVector2Array, n: Dictionary) -> void:
	n.pede = false; if not racha.is_empty() and racha.k == n.k: return
	n.rota = r; n.i = 0; n.espera = 1.5 if r.size() < 6 else 0.0; var k: Kart = n.k
	if n.get("vira", false) and r.size() > 3: n.vira = false; var u := r[2] - r[0]; k.yaw = atan2(-u.x, -u.y); k.mov = k.yaw; k.reset_physics_interpolation()
## guia um kart pela sua rota; chamado no lugar da IA do circuito
func pilota(k: Kart, dt: float) -> void: m.ry = k.global_position.y; _pilota(k, dt); m.ry = -INF
## A altura da pista ao longo de um caminho, seguida ponto a ponto a partir de quem está nele: só assim se sabe se ele vai por cima ou por baixo do viaduto.
func _altura_em(r: PackedVector2Array, ate: int, y: float) -> float:
	for j in mini(ate + 1, r.size()): m.ry = y; y = m.chao(r[j].x, r[j].y)
	m.ry = -INF; return y
func _pilota(k: Kart, dt: float) -> void:
	var n := _de(k); k.e_ac = 0.0; k.e_fr = 0.0; k.e_vi = 0.0; k.e_de = false
	if n.is_empty() or segura: return
	var r: PackedVector2Array = n.rota; n.espera = maxf(0.0, n.espera - dt); var corre: bool = not racha.is_empty() and racha.k == k
	if r.size() < 6 or n.i >= r.size() - 4:
		k.e_fr = 1.0 if k.vel > 1.0 else 0.0; if not corre and n.espera <= 0.0 and rotas.pronto: _novo_rumo(n)
		return
	var o := Vector2(k.global_position.x, k.global_position.z); var md := 1e9; var mi: int = n.i
	for j in range(maxi(0, n.i - 2), mini(n.i + 16, r.size())): var d := r[j].distance_squared_to(o); if d < md: md = d; mi = j
	n.i = mi; var fr := clampf(4.0 + k.vel * .36, 5.0, 14.0); var ia := mini(mi + int(fr / 2.0) + 1, r.size() - 1); var u := (r[ia] - r[maxi(0, ia - 2)]).normalized(); var la := Vector2(-u.y, u.x)
	# contorna carro e kart que estejam no caminho: a escolha se refaz algumas vezes por segundo
	n.olha = int(n.get("olha", 0)) + 1; if n.olha % 4 == 1: n.passa = _por_onde(k, n.desvio, r, mi, r[ia], la, o)
	n.desvio = move_toward(n.desvio, n.passa[0], dt * 7.0); var alvo: Vector2 = r[ia] + la * float(n.desvio); if m.dist(alvo.x, alvo.y) < 1.2: alvo = r[ia]
	var d2 := alvo - o; var er := wrapf(atan2(-d2.x, -d2.y) - k.yaw, -PI, PI); k.e_vi = clampf(er * 3.2, -1, 1); var vs := 99.0
	for q in [3, 5, 8, 12, 16]:
		var j := mini(mi + q, r.size() - 3); if j < 2: continue
		var g := absf((r[j] - r[j - 2]).angle_to(r[j + 2] - r[j])); var rr := 4.0 / maxf(g, .02); var vc := sqrt(rr * (27.0 if corre else 20.0)); vs = minf(vs, sqrt(vc * vc + 2.0 * 14.0 * maxf(0.0, q * 2.0 - 4.0)))
	vs = minf(vs, n.passa[1])      # sem lugar para passar: acompanha quem vai à frente
	k.e_ac = 1.0; if k.vel > vs + .8: k.e_ac = 0.0; k.e_fr = clampf((k.vel - vs) * .2, 0, 1)
	if absf(er) > 1.3 and k.vel > 6.0: k.e_ac = 0.0; k.e_fr = 1.0
	if absf(k.vel) < 1.6 and k.rodando <= 0.0: n.preso += dt; n.total += dt
	else: n.preso = maxf(0.0, n.preso - dt * 2.0); n.total = maxf(0.0, n.total - dt)
	if n.preso > 1.1: k.e_ac = 0.0; k.e_fr = 1.0; k.e_vi = -k.e_vi; if n.preso > 2.2: n.preso = 0.0
	if n.i > n.get("ult", -1) or n.i < n.ult - 30: n.ult = n.i; n.sem = 0.0
	else: n.sem += dt
	if n.total > 5.0 or n.sem > 6.0:      # enroscou de vez, parado ou indo e vindo no mesmo lugar: volta ao meio da rua um pouco adiante
		n.total = 0.0; n.sem = 0.0; n.preso = 0.0; var j := mini(mi + 3, r.size() - 2); var v := r[j + 1] - r[j]; m.poe(k, Vector3(r[j].x, k.global_position.y, r[j].y), atan2(-v.x, -v.y))
## Por onde passar entre carros e karts: a quantos metros da linha, para a direita, e com que velocidade. Conta onde cada um está em relação à linha, e não a quem dirige: numa ultrapassagem só volta para a faixa depois de passar.
func _por_onde(k: Kart, atual: float, r: PackedVector2Array, mi: int, ali: Vector2, la: Vector2, o: Vector2) -> Array:
	var f3 := k.frente(k.yaw); var fv := Vector2(f3.x, f3.z); var fl := Vector2(-fv.y, fv.x); var viz := []; var l := []; var longe := 8.0 + k.vel * .85
	for t in m.p.vida.carros_agora: l.append([t[0], t[2], t[3], t[1], t[4] if t.size() > 4 else 8.0])
	for x: Kart in c.karts: if x != k: l.append([x.global_position, .9, .72, x.frente(x.mov), x.vel])
	for t in l:
		var w := Vector2(t[0].x, t[0].z) - o; var na := w.dot(fv); var vem: bool = Vector2(t[3].x, t[3].z).dot(fv) < -.3
		if absf(t[0].y - k.global_position.y) > 2.0 + absf(na) * .14 or na < -t[1] - 1.5 or na > longe + t[1] + (12.0 if vem else 0.0) or absf(w.dot(fl)) > 8.0: continue
		var j := clampi(mi + int(na * .5), 1, r.size() - 2); var md := INF; for q in range(maxi(1, j - 3), mini(r.size() - 1, j + 4)): var d := r[q].distance_squared_to(o + w); if d < md: md = d; j = q
		var u := (r[j + 1] - r[j - 1]).normalized(); viz.append([(o + w - r[j]).dot(Vector2(-u.y, u.x)), na, t[2] + 1.05, vem, t[4], t[1]])      # [lado, à frente, folga de que precisa, vem de encontro, velocidade, meio comprimento]
	if viz.is_empty(): return [0.0, 99.0]
	var cand := [0.0, atual]; for v: Array in viz: cand.append(v[0] + v[2] + .05); cand.append(v[0] - v[2] - .05)
	var menor := INF; var s := 0.0; var lim := 99.0
	for x: float in cand:
		if absf(x) > 6.0: continue
		var cu := absf(x - atual) * .3 + absf(x) * .22; var li := 99.0
		for v: Array in viz:
			if absf(v[0] - x) >= v[2]: continue
			var vao: float = maxf(0.0, v[1] - v[5] - 1.0); cu += (30.0 if v[3] else 14.0) / (1.0 + vao * .06); li = minf(li, (3.0 + vao * .5) if v[3] else maxf(3.0, v[4] + (vao - 2.0) * .7))
		if x != 0.0: var q := ali + la * x; if m.dist(q.x, q.y) < 1.25: cu += 40.0
		if cu < menor: menor = cu; s = x; lim = li
	return [s, lim]
## quanto da velocidade máxima cada um usa: passeio tranquilo ou racha
func ritmo(k: Kart) -> float:
	if racha.is_empty() or racha.k != k: return .56
	var d := _falta_minha() - _falta_dele(); return [.80, .86, .91, .96][Jogo.classe] * (1.0 - clampf(d / 160.0, -.13, .12))

# ------------------------------------------------------------------ racha
func pode() -> bool: return racha.is_empty() and m.entrega.is_empty() and not m.saindo and m._agua <= 0.0 and rotas.pronto
func desafia(k: Kart) -> void:
	racha = {"k": k, "fase": "procura", "alvo": Vector3.ZERO, "t": 0.0, "rota": PackedVector2Array(), "tot": 0.0}; _tent = 0; _procura()
func _procura() -> void:
	var o: Vector3 = c.eu.global_position; _tent += 1
	for t in 200:
		var q := _pontos[_r.randi() % _pontos.size()]; var d := q.distance_to(Vector2(o.x, o.z)); if d > 230.0 and d < 480.0: racha.alvo = Vector3(q.x, m.base, q.y); rotas.pede(o, racha.alvo, _achou); return
	racha = {}; c.avisa(c.eu, "Agora não dá")
func _achou(r: PackedVector2Array) -> void:
	if racha.is_empty() or racha.fase != "procura": return
	var cp := Rotas.comp(r)
	if cp < 260.0 or cp > 900.0:
		if _tent < 12: _procura()
		else: racha = {}; c.avisa(c.eu, "Agora não dá")
		return
	var i := 1; var y := _altura_em(r, 1, c.eu.global_position.y); m.ry = y      # larga num trecho reto da rua, com lugar para os dois lado a lado
	while i < mini(30, r.size() - 60) and (m.dist(r[i].x, r[i].y) < 2.7 or m.tipo(r[i].x, r[i].y) != 0 or absf((r[i + 1] - r[i]).angle_to(r[i + 5] - r[i + 4])) > .2): i += 1; y = m.chao(r[i].x, r[i].y); m.ry = y
	r = r.slice(i); var u := (r[2] - r[0]).normalized(); var la := Vector2(-u.y, u.x); var a := atan2(-u.x, -u.y); var L := minf(1.35, m.dist(r[0].x, r[0].y) - 1.0); var eu: Kart = c.eu; var k: Kart = racha.k
	m.poe(eu, Vector3(r[0].x - la.x * L, y + .1, r[0].y - la.y * L), a); m.poe(k, Vector3(r[0].x + la.x * L, y + .1, r[0].y + la.y * L), a); var n := _de(k); n.rota = r; n.i = 0; n.desvio = 0.0; n.preso = 0.0; n.total = 0.0; n.pede = false
	racha.rota = r; racha.fase = "conta"; racha.t = 5.7; racha.tot = Rotas.comp(r); racha.meu = 0; var fim := r[-1]; racha.alvo = Vector3(fim.x, m.base, fim.y); segura = true; _ncont = 9; m._poe_farol(m._farol, racha.alvo); for f in m._coleta: f.visible = false
	gps = r; _gps_i = 0; _gps_alvo = racha.alvo; Som.toca("sineta", 1.0, -4.0); Som.narra("racha", 2); c.hud.marco("Racha com %s" % Jogo.PILOTOS[k.id][0], "Chegada: %s. Vale qualquer caminho; a linha dourada mostra um." % m._acha_rua(fim, 40.0))
func _falta_dele() -> float: return (racha.rota.size() - 1 - _de(racha.k).i) * Rotas.CEL
func _falta_minha() -> float: return (racha.rota.size() - 1 - int(racha.get("meu", 0))) * Rotas.CEL
func _anda_racha(dt: float) -> void:
	var eu: Kart = c.eu; var k: Kart = racha.k
	if racha.fase == "conta":
		racha.t -= dt; var q := ceili(racha.t)
		if q != _ncont and q <= 3: _ncont = q; c.hud.contagem(q); Som.toca("bipe" if q > 0 else "largou", 1.0, -2.0); Som.narra(["vai", "um", "dois", "tres"][maxi(0, q)], 3)
		if racha.t <= 0.0: segura = false; racha.fase = "vale"; racha.t = 0.0
		return
	if racha.fase != "vale": return
	racha.t += dt; var o := Vector2(eu.global_position.x, eu.global_position.z); var md := 1e9; var r: PackedVector2Array = racha.rota; var mi: int = racha.meu
	for j in r.size(): var d := r[j].distance_squared_to(o); if d < md: md = d; mi = j
	racha.meu = mi; var f := Vector2(racha.alvo.x, racha.alvo.z); var ko := Vector2(k.global_position.x, k.global_position.z); var du := o.distance_to(f); var dk := ko.distance_to(f); var dele: bool = dk < 5.5 or _de(k).i >= r.size() - 5
	if du < 5.5 and (not dele or du <= dk): _acaba_racha(true)
	elif dele: _acaba_racha(false)
func _acaba_racha(venci: bool) -> void:
	var k: Kart = racha.k; var nome: String = Jogo.PILOTOS[k.id][0]; racha = {}; segura = false; gps = PackedVector2Array(); _gps_alvo = Vector3.INF; m._apaga_farol(); m._perto_coleta(c.eu.global_position); var n := _de(k); n.rota = PackedVector2Array(); n.espera = 4.0
	if venci:
		var g := Mundo.guardado(m.p.id); g.rachas = int(g.rachas) + 1; m.paga(15); c.eu.moedas += 15; c.eu.vibra = 2.0; Som.toca("vitoria"); Som.narra("venceu", 2); c.efe.estoura("chegada", c.eu.global_position + Vector3.UP); c.hud.marco("Você venceu o racha!", "%s ficou para trás. Você ganhou 15 moedas." % nome); Conquistas.soma("rachas"); Jogo.salva(); m.confere()
	else: k.vibra = 2.5; Som.toca("derrota", 1.0, -4.0); Som.narra("perdeu", 2); c.hud.marco("%s chegou primeiro" % nome, "Encoste em alguém e peça outro racha.")
func desiste() -> void:
	if racha.is_empty(): return
	var k: Kart = racha.k; racha = {}; segura = false; gps = PackedVector2Array(); _gps_alvo = Vector3.INF; m._apaga_farol(); m._perto_coleta(c.eu.global_position); var n := _de(k); n.rota = PackedVector2Array(); c.hud.marco("Racha cancelado", "Fica para outro dia.")

# ------------------------------------------------------------------ laço
func passo(dt: float) -> void:
	rotas.passo(); var k: Kart = c.eu; _saltos(k); _rodas(k, dt); _tv -= dt
	if not racha.is_empty(): _anda_racha(dt)
	perto_de = null
	if pode():
		var md := 121.0
		for n in gente:
			var d: float = n.k.global_position.distance_squared_to(k.global_position)
			if n.k != k and d < md: md = d; perto_de = n.k
		if perto_de and Input.is_action_just_pressed("item") and k.item == "": desafia(perto_de)
	if _tv <= 0.0:
		_tv = 1.0
		for n in gente:
			if not racha.is_empty() and racha.k == n.k: continue
			if n.k.global_position.distance_to(k.global_position) > 270.0: _aparece(n)
	_linha(k, dt)
## linha do minimapa até a entrega: refeita quando se sai dela
func _linha(k: Kart, dt: float) -> void:
	if not racha.is_empty(): return
	var alvo := m.destino; var o := Vector2(k.global_position.x, k.global_position.z)
	if alvo == Vector3.INF: gps = PackedVector2Array(); _gps_alvo = alvo; return
	_gps_t -= dt; var longe := false
	if gps.size():
		var md := 1e9; for j in range(_gps_i, mini(_gps_i + 20, gps.size())): var d := gps[j].distance_squared_to(o); if d < md: md = d; _gps_i = j
		longe = md > 200.0
	if _gps_pediu or _gps_t > 0.0 or not (alvo != _gps_alvo or longe or gps.is_empty()): return
	_gps_t = 1.2; _gps_pediu = true
	if alvo != _gps_alvo: gps = PackedVector2Array()
	_gps_alvo = alvo; rotas.pede(k.global_position, alvo, _chega_gps.bind(alvo), k.frente(k.yaw))
func _chega_gps(r: PackedVector2Array, alvo: Vector3) -> void:
	_gps_pediu = false; if r.size() < 2: _gps_t = 15.0      # não há caminho: pergunta de novo daqui a pouco, e não sem parar
	if m.destino == alvo and racha.is_empty(): gps = r; _gps_i = 0
func resta_gps() -> PackedVector2Array: return gps.slice(mini(int(racha.meu) if racha.has("meu") else _gps_i, gps.size()))
