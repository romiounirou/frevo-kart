extends SceneTree
## Confere a cidade e a busca de voltas, sem tela: godot --headless --script res://testes/cidade.gd [-- --n=60 --semente=1 --desenha=pasta]
func _initialize() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): var p := q.trim_prefix("--").split("="); a[p[0]] = p[1] if p.size() > 1 else "1"
	var t0 := Time.get_ticks_msec(); var c := Cidade.eu()
	if c == null: print("CIDADE: FALHOU, sem dados/cidade.bin"); quit(1); return
	print("aberta em %d ms: %d trechos, %d nós, %d nomes, %d quadras" % [Time.get_ticks_msec() - t0, c.de.size(), c.nos.size(), c.nomes.size(), c._q.size()])
	for s in ["av boa viagem", "Rua do Futuro", "rua do amparo olinda", "sao mateus iputinga", "Estr. do Arraial", "rua da hora", "17 de agosto", "dezessete de agosto", "15 de novembro", "dez de novembro", "rua 24 de junho", "conselheiro aguiar"]:
		t0 = Time.get_ticks_usec(); var r := c.acha(s, 3); print("  ", s, " -> ", r.map(func(q): return "%s (%s, %s) %d m" % [q.rua, q.bairro, q.cidade, q.m]), " ", (Time.get_ticks_usec() - t0) / 1000, " ms")
	var ok := []; for i in c.de.size(): if c.corre(i): ok.append(i)
	var rng := RandomNumberGenerator.new(); rng.seed = int(a.get("semente", "1")); var n := int(a.get("n", "60")); var sem := 0; var desv := 0; var tempos := []; var notas := []; var metros := []; var raio := []; var dese := []
	for k in n:
		var t: int = ok[rng.randi() % ok.size()]; t0 = Time.get_ticks_usec(); var tr := Tracado.new(c); var v := tr.acha(t); tempos.append((Time.get_ticks_usec() - t0) / 1000.0)
		if v.is_empty(): sem += 1; print("  sem volta: ", c.rua(t), ", ", c.bairro(t)); continue
		if v[0].has("desvio"): desv += 1
		notas.append(v[0].nota); metros.append(v[0].m); var f := tr.fita(v[0].arcos); var C: PackedVector2Array = f.C; var kmax := 0.0; var ab: bool = f.aberta
		for i in range(1 if ab else 0, C.size() - (1 if ab else 0)): var d1 := (C[(i + 1) % C.size()] - C[i - 1]) * .25; var dd := (C[(i + 1) % C.size()] - C[i] * 2.0 + C[i - 1]) * .25; kmax = maxf(kmax, absf(d1.cross(dd)) / maxf(pow(d1.length(), 3), 1e-6))
		raio.append(1.0 / kmax); dese.append([c.rua(t), c.bairro(t), v])
		if k < 8: print("  ", c.rua(t), ", ", c.bairro(t), ": ", v.size(), " voltas; a melhor tem ", int(v[0].m), " m, ", v[0].esquinas, " esquinas, nota ", snappedf(v[0].nota, .01), " ", v[0].ruas)
	tempos.sort(); metros.sort(); raio.sort(); notas.sort(); print("busca: mediana %.0f ms, pior %.0f ms; volta: mediana %d m (%d a %d); raio mínimo %.1f m; nota mediana %.2f; sem volta %d, por rua vizinha %d de %d" % [tempos[n / 2], tempos[-1], metros[metros.size() / 2], metros[0], metros[-1], raio[0], notas[notas.size() / 2], sem, desv, n])
	if a.has("desenha"): _desenha(c, dese, a.desenha)
	print("CIDADE: ", "PASSOU" if sem == 0 and raio[0] > 8.0 else "FALHOU"); quit(0 if sem == 0 else 1)
func _desenha(c: Cidade, L: Array, onde: String) -> void:
	var lado := 360; var col := 6; var lin := ceili(minf(L.size(), 24) / float(col)); var im := Image.create(lado * col, lado * lin, false, Image.FORMAT_RGB8); im.fill(Color("#f3efe6"))
	for k in mini(L.size(), 24):
		var v: Dictionary = L[k][2][0]; var P := PackedVector2Array()
		for a in v.arcos:
			var l := c.linha(a >> 1)
			if a & 1: l.reverse()
			P.append_array(l)
		var b := Rect2(P[0], Vector2.ZERO); for p in P: b = b.expand(p)
		b = b.grow(90); var e := lado / maxf(b.size.x, b.size.y); var o := Vector2(k % col, k / col) * lado; var g := func(p: Vector2) -> Vector2: return o + (p - b.get_center()) * e + Vector2.ONE * lado * .5
		for t in c.trechos_em(b): if c.classe[t] < 10: var l := c.linha(t); for i in range(1, l.size()): _risca(im, g.call(l[i - 1]), g.call(l[i]), Color("#b9b2a4") if c.corre(t) else Color("#dad4c8"), 1, o, lado)
		for i in range(1, P.size()): _risca(im, g.call(P[i - 1]), g.call(P[i]), Color("#e0262c"), 2, o, lado)
		var t0: PackedVector2Array = c.linha(v.arcos[0] >> 1); for i in range(1, t0.size()): _risca(im, g.call(t0[i - 1]), g.call(t0[i]), Color("#0f3f94"), 3, o, lado)
	im.save_png(onde + "/voltas.png")
func _risca(im: Image, a: Vector2, b: Vector2, cor: Color, esp: int, o: Vector2, lado: int) -> void:
	var n := maxi(1, int(a.distance_to(b))); for i in n + 1: var p := a.lerp(b, float(i) / n); if p.x > o.x + 3 and p.y > o.y + 3 and p.x < o.x + lado - 3 and p.y < o.y + lado - 3: im.fill_rect(Rect2i(int(p.x) - esp / 2, int(p.y) - esp / 2, esp, esp), cor)
