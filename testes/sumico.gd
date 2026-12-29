extends Node
## Procura kart ou piloto que some, pisca, salta ou fica em posição inválida, com a câmera de verdade atrás de um jogador no piloto automático.
## godot --headless --fixed-fps 60 res://testes/sumico.tscn -- --ver=olinda [--ate=90]
var c: Node; var pos := {}; var vis := {}; var ult := {}; var n := {}; var ex := {}; var some := {}; var ant := {}
func _nota(q: String, k: Kart, det := "") -> void:
	n[q] = n.get(q, 0) + 1
	if not ex.has(q): ex[q] = []
	if ex[q].size() < 4: ex[q].append("%s t=%.1f %s" % [k.id, c.t, det])
func _ready() -> void:
	Jogo.pista = Jogo.args.ver; Jogo.args["pista"] = Jogo.args.ver; Jogo.args["auto"] = "1"; if Jogo.args.has("movel"): Engine.physics_ticks_per_second = 60
	c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); c._tc = .05
func _process(_d: float) -> void:
	_olha(_d); if c.valendo: ant["cam"] = c.cam.global_position
func _olha(_d: float) -> void:
	if not c.valendo or c.t < .5: return
	var cam: Camera3D = c.cam; var fr := -cam.global_basis.z
	for k: Kart in c.karts:
		if k.fora_jogo: continue
		var o := k.global_position
		if not o.is_finite() or not k.corpo.transform.is_finite(): _nota("transformação inválida", k)
		for p in [k.gesto.piloto, k.gesto.cabeca, k.gesto.volante]:
			if p and (not p.transform.is_finite() or absf(p.transform.basis.determinant()) < .2 or p.position.length() > 3.0): _nota("peça do piloto fora do lugar", k, "%s %s" % [p.name, p.transform])
		for m: Dictionary in k.gesto._b:
			for q in ["b", "a", "m"]: if m[q] and (not m[q].transform.is_finite() or absf(m[q].transform.basis.determinant()) < .2): _nota("braço inválido", k, q)
		if pos.has(k) and o.distance_to(pos[k]) > maxf(1.6, absf(k.vel) * .06): _nota("salto", k, "%.1f m em %s@%d" % [o.distance_to(pos[k]), c.pista.rua(k.s), int(k.s)])
		pos[k] = o
		var y: float = c.pista.ponto(k.s, k.lat).y; if o.y < y - .35: _nota("afundou na rua", k, "%.2f m em %s@%d" % [y - o.y, c.pista.rua(k.s), int(k.s)])
		var r := o - cam.global_position; var na_frente := r.dot(fr) > .3 and (r + Vector3.UP * .75).length() > 2.2 and r.length() < 60.0 and cam.is_position_in_frustum(o + Vector3.UP * .6); var v: bool = k.corpo.is_visible_in_tree()
		if vis.has(k) and v != vis[k]:
			if na_frente: _nota("apareceu ou sumiu à vista da câmera", k, "%s a %.1f m, câmera andou %.1f m (kart %.1f m), era %.1f m, atraso do quadro %.2f" % ["apareceu" if v else "sumiu", r.length(), cam.global_position.distance_to(ant.get("cam", cam.global_position)), c.cam.alvo.vel * _d, ant.get(k, 0.0), _d])
			if c.t - ult.get(k, -9.0) < .5 and na_frente: _nota("piscou", k, "a %.1f m" % r.length())
			ult[k] = c.t
		vis[k] = v; ant[k] = r.length()
		if not v and na_frente: some[k.id] = some.get(k.id, 0) + 1
	if c.t > float(Jogo.args.get("ate", "90")) or c.karts.all(func(k): return k.fim):
		print("SUMIÇO %s: %s  quadros escondido à vista %s" % [Jogo.pista, "PASSOU" if n.is_empty() else "FALHOU %s" % n, some]); for q in ex: print("   ", q, ": ", ex[q])
		get_tree().quit(0 if n.is_empty() else 1)
