extends Node
## Helicópteros, lanchas e gente nas varandas: monta cada pista, passeia a câmera pela rua com o tempo acelerado e confere distâncias e limites.
## godot --headless --audio-driver Dummy res://testes/ceu_mar.tscn -- [--ver=novo_cais,pontes] [--ate=300] [--dois] [--movel] [--q=1]
class Ouvinte extends Logger:
	var n := 0; var ex := []
	func _log_error(fn: String, arq: String, lin: int, cod: String, just: String, _ed: bool, tipo: int, _p: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_WARNING: return
		n += 1; if ex.size() < 5: ex.append("%s:%d %s %s %s" % [arq, lin, fn, cod, just])
const DT := 1.0 / 30.0
var ouv := Ouvinte.new(); var falhas := 0; var c: Node; var s: CeuMar; var p: Pista; var n := {}; var ex := {}
func _nota(q: String, det := "") -> void:
	n[q] = n.get(q, 0) + 1; if n[q] < 3: ex[q] = ex.get(q, []) + [det]
## is_point_in_polygon erra, muito de vez em quando, um ponto alinhado com um vértice: só vale "fora" se os vizinhos a 5 cm concordarem
func _agua(q: Vector2) -> bool: return p.na_agua(q) or p.na_agua(q + Vector2(.05, .03)) or p.na_agua(q + Vector2(-.04, -.05))
func _ready() -> void:
	OS.add_logger(ouv); var ids := String(Jogo.args.get("ver", "novo_cais,pontes,boa_viagem,jaqueira")).split(",")
	for id in ids: await _pista(id)
	if ouv.n: falhas += 1; print("ERROS NO REGISTRO: ", ouv.n, " ", ouv.ex)
	OS.remove_logger(ouv); print("CÉU E MAR: ", "PASSOU" if falhas == 0 else "FALHOU em %d" % falhas); get_tree().quit(0 if falhas == 0 else 1)
func _pista(id: String) -> void:
	n = {}; ex = {}; Jogo.pista = id; Jogo.args["pista"] = id; Jogo.args["auto"] = "1"; c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); await get_tree().process_frame
	c.set_physics_process(false); s = c.viva.ceu; p = c.pista; s.set_process(false); for q in c.jogs: q.cam.set_process(false)
	var falsas := []; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in range(0, p.n, 4):
		for l: float in [-1.0, 1.0]:
			var o := p.pts[i] + p.nrm[i] * l * (p.hw[i] + 11.0); for a in 3: falsas.append([o.x, o.y + 4.0 + a * 6.0, o.z, atan2(-p.nrm[i].x * l, -p.nrm[i].z * l), r.randf_range(.3, 3.2)])
	falsas.append([1.0, 2.0]); falsas.append("lixo"); var t0 := Time.get_ticks_usec(); s.poe_varandas(falsas); var tv := Time.get_ticks_usec() - t0
	var ate := float(Jogo.args.get("ate", "300")); var t := 0.0; var gasto := 0; var pior := 0; var passos := 0; var anda := 0.0; var topo := 0; var hmin := 1e9; var dmin := 1e9; var visto := 1e9; var xant := {}; var andou := 0; var virou := 0; var dant := {}; var vmax := 0.0; var salto := {}
	while t < ate:
		t += DT; passos += 1; anda += 24.0 * DT
		for j in c.jogs.size():
			var sj := p.enrola(anda + j * 90.0) if p.fechado else fmod(anda + j * 90.0, p.L); var o := p.ponto(sj) + Vector3.UP * 2.4; var cam: Camera3D = c.jogs[j].cam; cam.global_position = o; cam.look_at(o + p.direcao(sj)); c.humanos[j].global_position = p.ponto(p.enrola(sj + 6.0))
		t0 = Time.get_ticks_usec(); s.passo(DT); var g := Time.get_ticks_usec() - t0; gasto += g; pior = maxi(pior, g)
		var no_ar := 0
		for h in s.helis:
			if not h.on: continue
			no_ar += 1; var o: Vector3 = h.no.position; if not o.is_finite(): _nota("helicóptero inválido")
			if passos % 6 == 0:
				var d := 1e9; var chao := -1e9
				for q in p.pts: var dq := Vector2(q.x - o.x, q.z - o.z).length_squared(); d = minf(d, dq); chao = maxf(chao, q.y) if dq < 90000.0 else chao
				if chao > -1e8: hmin = minf(hmin, o.y - chao)
				dmin = minf(dmin, sqrt(d)); visto = minf(visto, c.jogs[0].cam.global_position.distance_to(o))
		if no_ar > 2: _nota("helicópteros demais", str(no_ar))
		for i in s.barcos.size():
			var b: Dictionary = s.barcos[i]; var tr: Transform3D = b.tr; vmax = maxf(vmax, b.v)
			for a: float in [-3.9, 0.0, 3.4]: var q := tr * Vector3(0, 0, a); if not _agua(Vector2(q.x, q.z)): _nota("lancha fora d'água", "%d em %s" % [i, q])
			if salto.has(i) and tr.origin.distance_to(salto[i]) > 13.5 * DT * 1.6: _nota("lancha saltou", "%.2f m" % tr.origin.distance_to(salto[i]))
			salto[i] = tr.origin
			for k in range(i): if tr.origin.distance_to(s.barcos[k].tr.origin) < 8.0: _nota("lanchas batendo", "t=%.0f" % t)
		topo = maxi(topo, s.ativos.size()); if s.ativos.size() > s._teto_gente(): _nota("gente demais na varanda", str(s.ativos.size()))
		for i in s.ativos:
			var o: Vector3 = s._vo[i]; var x: float = s._vx[i]; var larg: float = s._vl[i] + .32; var k: int = s._vv[i] * 12; var b: PackedFloat32Array = s._bg[s._vm[i]]; var q := Vector3(b[k + 3], b[k + 7], b[k + 11])
			if absf(x) > maxf(larg, .33): _nota("saiu da varanda", "%.2f de %.2f" % [x, larg])
			if q.distance_to(o) > maxf(larg, .33) + .01: _nota("desenhado fora da varanda", "%.2f de %.2f" % [q.distance_to(o), larg])
			if c.jogs.all(func(j): return j.cam.global_position.distance_to(o) > CeuMar.ALCANCE + 12.0): _nota("animou gente longe demais")
			if xant.has(i) and s._vm[i] > 2 and absf(x - xant[i]) > .001:
				andou += 1; var sd := signf(x - xant[i]); virou += int(dant.get(i, sd) != sd); dant[i] = sd; if absf(x - xant[i]) > .2: _nota("pessoa saltou")
			xant[i] = x
	for f in s.fundeadas:
		var ang: float = f.g; var d := Vector3(-sin(ang), 0, -cos(ang)); var beira := false
		for a: float in [-3.3, 0.0, 3.9]: var q: Vector3 = f.o + d * a; if not _agua(Vector2(q.x, q.z)): _nota("fundeada fora d'água", str(q))
		for a in 24: var q := Vector2(f.o.x, f.o.z) + Vector2.from_angle(a * TAU / 24.0) * 20.5; beira = beira or not p.na_agua(q)
		if not beira: _nota("fundeada longe da margem", str(f.o))
	if s.voos == 0: _nota("nenhum helicóptero")
	elif hmin < 40.0 or dmin < 60.0: _nota("helicóptero perto demais", "altura %.0f, rua a %.0f" % [hmin, dmin])
	if CeuMar.LANCHAS.has(id) and s.barcos.is_empty(): _nota("nenhuma lancha")
	if CeuMar.FUNDEADAS.has(id) and s.fundeadas.is_empty(): _nota("nenhuma fundeada")
	if s._teto_gente() > 0 and (topo == 0 or andou == 0 or virou == 0): _nota("varandas sem vida", "%d %d %d" % [topo, andou, virou])
	if n.size(): falhas += 1
	print("%s: %s  voos %d (altura mín. %.0f m, rua a %.0f m, câmera a %.0f m)  lanchas %d em percursos de %s m, até %.0f m/s  fundeadas %d  varandas %d, até %d à vista, meias-voltas %d  passo %.0f us, pior %.1f ms, varandas %.1f ms" % [id, "PASSOU" if n.is_empty() else "FALHOU %s %s" % [n, ex], s.voos, hmin, dmin, visto, s.barcos.size(), s.barcos.map(func(b): return int(b.r.l)), vmax, s.fundeadas.size(), s._vo.size(), topo, virou, float(gasto) / passos, pior / 1000.0, tv / 1000.0])
	c.queue_free(); await get_tree().process_frame; await get_tree().process_frame
