class_name VidaCidade extends Vida
## O trânsito e a gente da cidade inteira. Carro, ônibus e moto seguem as ruas do mapa, na mão certa e na faixa da direita, e escolhem uma saída em cada esquina.
## A gente anda nas calçadas das quadras que estão de pé. Quem fica longe volta a surgir adiante, onde ninguém está olhando.
var mc: MundoCidade; var _ruas := []; var _soma := 0.0; var _tp := 0.0; var _onde := Vector2.INF; var _ant := Vector2.INF; var _muda := []; var _raio := 200.0
func _init(pista: Pista) -> void: super(pista); mc = pista.mundo as MundoCidade
func _ready() -> void:
	super(); _r.randomize(); _raio = mc.ob.rp + 45.0; for m in _mm.values(): m.custom_aabb = AABB(Vector3(-14000, -20, -14000), Vector3(28000, 400, 28000))
	for k: Vector2i in mc.ob.vivas: _muda.append([k, mc.ob.vivas[k].calcadas])
	mc.ob.chegou.connect(func(k, q): _muda.append([k, q.calcadas])); mc.ob.saiu.connect(func(k): _muda.append([k, null]))
	for e in mc.enx:      # as calçadas de um bairro feito à mão entram e saem junto com ele
		if e.a.ligado: _muda.append([_chave(e.a), e.a.caminhos])
		e.ligou.connect(func(a): _muda.append([_chave(a), a.caminhos])); e.desligou.connect(func(a): _muda.append([_chave(a), null]))
func _chave(a: Enxerto.Area) -> Vector2i: return Vector2i(1 << 24, mc.ac.areas.find(a))
func _transito(q: int, _d: Dictionary) -> void:
	var n: int = ([14, 22, 32, 44] if Jogo.avancado() else [8, 12, 18, 26])[q]; var conta := {}
	for i in n:
		var m: String = FROTA[i % FROTA.size()]; conta[m] = conta.get(m, 0) + 1
		_carros.append({"m": m, "i": conta[m] - 1, "r": null, "ida": true, "s": 0.0, "v": 0.0, "vel": _r.randf_range(8.0, 12.5) * (.8 if m.begins_with("onibus") else 1.0), "u": Vector3.FORWARD, "e": 0.0, "lat": 0.0, "d": Vector3.ZERO, "prox": [], "quina": 99.0, "p": Vector3.ZERO, "co": 5.6 if m.begins_with("onibus") else 1.15 if m.begins_with("moto") else 2.15})
	for m in conta: _mm[m] = _novo(m, conta[m], null, q > 1)
func _passeio(q: int, _d: Dictionary) -> void:
	var np: int = ([20, 40, 90, 140] if Jogo.avancado() else [14, 26, 48, 80])[q]; for i in 5: _mm["g%d" % i] = _novo("passante_%d" % i, ceili(np / 5.0), _mat_gente(), q > 1)
	for i in np: _gente.append({"m": "g%d" % (i % 5), "i": i / 5, "g": null, "s": 0.0, "dir": 1.0, "vel": _r.randf_range(1.05, 1.6), "on": false})
## As calçadas mudam quando uma quadra sobe ou desce; a troca se faz aqui, com a conta do quadro anterior já terminada.
func _process(dt: float) -> void:
	if _muda.size():
		_espera()
		for e: Array in _muda:
			_calc = _calc.filter(func(v): return v.k != e[0]); if e[1] == null: continue
			for w: Array in e[1]:
				var pts: PackedVector2Array = w[0]; var ac := PackedFloat32Array([0.0]); var ce := Vector2.ZERO; for i in range(1, pts.size()): ac.append(ac[i - 1] + pts[i].distance_to(pts[i - 1]))
				for v in pts: ce += v
				_calc.append({"p": pts, "y": w[1], "a": ac, "l": ac[-1], "c": ce / pts.size(), "k": e[0]})
		_muda.clear(); _perto_c.clear()
	super(dt)

# ------------------------------------------------------------------ carros
func _rodam(dt: float, o: Vector3, fr: Vector3, _aberto: bool) -> Array:
	var perto := []; var o2 := Vector2(o.x, o.z); var f2 := Vector2(fr.x, fr.z).normalized(); var novo := _ant.distance_to(o2) > 60.0; _ant = o2; _tp -= dt
	if novo or _tp <= 0.0 or _onde.distance_to(o2) > 90.0: _tp = 2.5; _onde = o2; _colhe(o2)
	for k in _carros.size():
		var c: Dictionary = _carros[k]
		if c.r == null:
			if novo or (k + _quadro) % 10 == 0: _surge(c, o2, f2, novo)
			continue
		var r: Acervo.Rua = c.r; c.s = maxf(0.0, c.s + c.v * dt)
		if c.s >= r.L:
			if c.prox.is_empty(): _some(c); continue
			var era: Vector3 = c.p; var sobra: float = c.s - r.L; _entra(c, c.prox[0], c.prox[1]); c.s = sobra; r = c.r; c.d = era - (_ponto(c)[0] as Vector3); if c.d.length() > 9.0: c.d = Vector3.ZERO
		var q := _ponto(c); c.d *= exp(-2.6 * dt); var pos: Vector3 = q[0] + c.d; var dq := Vector2(pos.x - o.x, pos.z - o.z).length_squared()
		if dq > _raio * _raio: _some(c); continue
		var anda: Vector3 = pos - c.p; var dir: Vector3 = q[1]; if c.e > .2 and c.v > .3 and anda.length() > .02: dir = anda.normalized()
		if dir.dot(c.u) < -.9: dir = (dir + (c.u as Vector3).cross(Vector3.UP)).normalized()      # meia-volta: vira para um lado, sem passar pelo nada
		c.u = (c.u as Vector3).lerp(dir, 1.0 - exp(-7.0 * dt)).normalized(); c.p = pos; c.e = minf(1.0, c.e + dt * 3.0); var u: Vector3 = c.u; var x := u.cross(Vector3.UP).normalized(); var some := dq < 160.0 and _tapa(c, o - pos, u, x, dt)
		_grava(c.m, c.i, Transform3D(Basis(x, x.cross(u).normalized(), -u).scaled(Vector3.ONE * (.001 if some else maxf(.01, c.e))), pos)); if dq < 3600.0 and c.e > .5: perto.append([pos, u, c.co, 1.25 if c.co > 3.0 else .5 if c.co < 1.5 else .9, c.v, some])
		if (k + _quadro) % 2: continue
		var alvo: float = c.vel; var falta: float = r.L - c.s; if c.quina > .5: alvo = minf(alvo, sqrt(30.0 + 7.0 * maxf(0.0, falta - 3.0)))      # devagar na esquina
		# Quem joga está na frente: o carro para longe o bastante para a câmera, que vem atrás do kart, não ficar dentro dele. Se ficou assim mesmo, dá ré até sair.
		var w := eu - pos; var na := w.dot(u); var vg: float = na - c.co
		var ali: bool = na > 0.0 and vg < 24.0 and absf(w.dot(x)) < 2.4 and absf(w.y - u.y * na) < 2.4; var re: bool = ali and vg < 7.6 and c.v < .4 and c.s > .6 and absf((o - pos).dot(u)) < c.co + 1.5
		if not ali and falta < 24.0 and not c.prox.is_empty():      # quem joga está parado logo depois da esquina que este carro vai dobrar
			var pr: Acervo.Rua = c.prox[0]; var vai: bool = c.prox[1]; var ep: Vector2 = pr.D[0] if vai else -pr.D[pr.n - 1]; var rk: Vector2 = Vector2(eu.x, eu.z) - pr.C[0 if vai else pr.n - 1]; var ak := rk.dot(ep)
			if ak > -1.0 and ak < 16.0 and absf(rk.cross(ep)) < 3.4 and absf(eu.y - pr.y[0 if vai else pr.n - 1]) < 2.4 + ak * .1: ali = true; vg = falta + ak - c.co
		if ali: alvo = minf(alvo, sqrt(24.0 * maxf(0.0, vg - 8.4)))
		# O carro da frente: na mesma rua, pela distância andada; na rua em que este vai entrar, já antes da esquina; vindo de outra rua para a mesma, quem está mais perto passa; no cruzamento, pelo que se vê em linha reta (e só um dos dois cede).
		for j in _carros.size():
			var cj: Dictionary = _carros[j]; if j == k or cj.r == null: continue
			var w2: Vector3 = cj.p - pos; if w2.length_squared() > 1300.0: continue
			var n2 := w2.dot(u); var ve: bool = absf(w2.dot(x)) < 1.7 and absf(w2.y - u.y * n2) < 2.4 and (u.dot(cj.u) > .5 or (u.dot(cj.u) > -.3 and j < k))      # quem passa no viaduto não faz parar quem vai por baixo
			if is_same(cj.r, c.r) and cj.ida == c.ida: n2 = cj.s - c.s; ve = absf(cj.lat - c.lat) < 1.8
			elif not c.prox.is_empty():
				if is_same(cj.r, c.prox[0]) and cj.ida == c.prox[1]: n2 = falta + cj.s; ve = true
				elif falta < 22.0 and not cj.prox.is_empty() and is_same(cj.prox[0], c.prox[0]) and cj.prox[1] == c.prox[1]: n2 = falta - cj.r.L + cj.s; ve = true
			var fo: float = n2 - c.co - cj.co - 2.2
			if ve and (n2 > 0.0 or (n2 == 0.0 and j < k)) and fo < 24.0: var vj := maxf(0.0, cj.v) * clampf(1.0 + fo * .3, 0.0, 1.0); alvo = minf(alvo, sqrt(vj * vj + 24.0 * maxf(0.0, fo)))
			elif n2 < 0.0 and -n2 < c.co + cj.co + 1.4 and absf(w2.dot(x)) < 1.9: re = false      # sem espaço atrás
		if re: alvo = -2.6
		c.v = move_toward(c.v, alvo, dt * 2.0 * (9.0 if alvo < c.v else 3.2))
	return perto
func _some(c: Dictionary) -> void: c.r = null; _grava(c.m, c.i, NADA)
## Posição e direção num trecho, na faixa da direita; na rua de mão única, na faixa que o carro escolheu.
func _ponto(c: Dictionary) -> Array:
	var r: Acervo.Rua = c.r; var t: float = clampf(c.s if c.ida else r.L - c.s, 0.0, r.L) / maxf(r.L, .01) * (r.n - 1); var i := clampi(int(t), 0, r.n - 2); var f := t - i; var v := r.C[i].lerp(r.C[i + 1], f) + r.NR[i].lerp(r.NR[i + 1], f) * float(c.lat); var d := (r.C[i + 1] - r.C[i]).normalized(); var s := 1.0 if c.ida else -1.0
	return [Vector3(v.x, lerpf(r.y[i], r.y[i + 1], f) + .02, v.y), Vector3(d.x * s, (r.y[i + 1] - r.y[i]) * .5 * s, d.y * s).normalized()]
## Cabe aqui? Dois carros não se cruzam numa rua estreita de mão dupla, e ônibus precisa de folga. Moto passa em qualquer uma.
func _cabe(c: Dictionary, r: Acervo.Rua) -> bool:
	if c.co < 1.5: return true
	var fx := r.faixa(r.n / 2); if mc.cid.marca[r.t] & (Cidade.MAO | Cidade.CONTRA): return c.co < 3.0 or fx > .4
	return fx > (1.5 if c.co > 3.0 else 1.05)
func _entra(c: Dictionary, r: Acervo.Rua, ida: bool) -> void:
	c.r = r; c.ida = ida; var m: int = mc.cid.marca[r.t]; var unica := m & (Cidade.MAO | Cidade.CONTRA) != 0; var fx := r.faixa(r.n / 2); c.lat = clampf(c.lat, -fx, fx) if unica else maxf(fx, .8 if c.co < 1.5 else 0.0) * (1.0 if ida else -1.0); if unica and absf(c.lat) < .6: c.lat = (fx if _r.randf() < .5 else -fx) * .8
	c.prox = _saida(c, r, ida); c.quina = 9.0 if c.prox.is_empty() else c.prox[2]
## Na esquina: de preferência em frente ou por rua grande, nunca contra a mão nem de volta pelo mesmo caminho. [rua, ida, ângulo]
func _saida(quem: Dictionary, r: Acervo.Rua, ida: bool) -> Array:
	var c := mc.cid; var no := c.para[r.t] if ida else c.de[r.t]; var d := r.D[r.n - 1] if ida else -r.D[0]; var melhor := []; var nota := -INF
	for k in range(c.viz_ini[no], c.viz_ini[no + 1]):
		var t := c.viz[k]; if t == r.t or c.classe[t] > 5 or c.de[t] == c.para[t]: continue
		var vai := c.de[t] == no; var m := c.marca[t]; if (vai and m & Cidade.CONTRA) or (not vai and m & Cidade.MAO and not m & Cidade.CONTRA): continue
		var q := mc.ac.rua(t); if q.presa: continue
		var e := q.D[0] if vai else -q.D[q.n - 1]; var a := absf(d.angle_to(e)); var v := _r.randf() * 2.2 - a * 1.1 - c.classe[t] * .18; if a > 2.7: v -= 6.0
		if not _cabe(quem, q): v -= 12.0
		if v > nota: nota = v; melhor = [q, vai, a]
	if nota < -9.0 and not c.marca[r.t] & (Cidade.MAO | Cidade.CONTRA): return [r, not ida, PI]      # dali em diante não cabe: volta pela mesma rua
	return melhor
## Rua de pedestre (classe 6) não tem trânsito: por ela só passa gente, e o kart.
func _colhe(o: Vector2) -> void:
	_raio = mc.ob.rp + 45.0; _ruas = []; _soma = 0.0; var c := mc.cid
	for t in c.trechos_em(Rect2(o + mc.O - Vector2.ONE * _raio, Vector2.ONE * _raio * 2.0)):
		if c.classe[t] > 5 or c.comp[t] < 16.0: continue
		_soma += c.comp[t] * [4.0, 4.0, 3.2, 2.4, 1.0, .7][c.classe[t]]; _ruas.append([_soma, t])
func _surge(c: Dictionary, o: Vector2, f: Vector2, novo: bool) -> void:
	if _ruas.is_empty(): return
	for z in 6:
		var x := _r.randf() * _soma; var a := 0; var b := _ruas.size() - 1
		while a < b:
			var mm := (a + b) / 2
			if _ruas[mm][0] < x: a = mm + 1
			else: b = mm
		var r := mc.ac.rua(_ruas[a][1]); if r.presa or not _cabe(c, r): continue
		var m := mc.cid.marca[r.t]; var ida := _r.randf() < .5; if m & Cidade.CONTRA: ida = false
		elif m & Cidade.MAO: ida = true
		c.lat = 0.0; _entra(c, r, ida); c.s = _r.randf_range(.05, .9) * r.L; var q := _ponto(c); var v := Vector2(q[0].x, q[0].z); var d := v - o; var l := d.length(); c.r = null
		if l > _raio - 12.0 or l < 20.0 or (not novo and l < _raio * .62 and d.dot(f) > -20.0) or _carros.any(func(k): return k.r != null and Vector2(k.p.x, k.p.z).distance_to(v) < 7.0 + c.co + k.co): continue
		c.r = r; c.p = q[0]; c.u = q[1]; c.d = Vector3.ZERO; c.v = c.vel * .8; c.e = 1.0 if novo else .05; return
