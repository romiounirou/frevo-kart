extends Node
## Mundo aberto na cidade: nada pode ficar no caminho. Ergue as quadras em volta de vários lugares e anda por todas as ruas delas, no meio e nas duas faixas.
## godot --headless res://testes/caminho_livre.tscn -- [--em="rua x;rua y"] [--marcos=penha,castelo] [--n=12] [--semente=1] [--raio=170]
func _ready() -> void:
	var cid := Cidade.eu(); Fachadas.prepara_letras(); for q in "0123456789%": Fachadas.letra(q)
	var l := []; var rg := RandomNumberGenerator.new(); rg.seed = int(Jogo.args.get("semente", "1")); var t0 := Time.get_ticks_msec()
	for e: String in String(Jogo.args.get("em", "")).split(";", false):
		var r := cid.acha(e, 1)
		if r.size(): l.append([e, cid.meio(r[0].t)])
	var ma: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/marcos.json"))
	for e: String in String(Jogo.args.get("marcos", "")).split(",", false): l.append([e, Vector2(ma[e].x, ma[e].z)])
	while l.size() < int(Jogo.args.get("n", "12")) and not Jogo.args.has("em") and not Jogo.args.has("marcos"):
		var t := rg.randi() % cid.de.size()
		if cid.corre(t): l.append(["%s, %s" % [cid.rua(t), cid.bairro(t)], cid.meio(t)])
	var tot := 0; var mal := 0; var tipos := {}; var quad := 0; var degr := 0; var pior := 0.0; var presas := {}
	for e: Array in l:
		var O: Vector2 = (e[1] / Canteiro.LADO).round() * Canteiro.LADO; var ac := Acervo.new(cid, O); var ob := Canteiro.new(ac, float(Jogo.args.get("raio", "170")), 0.0); ob.prepara(e[1] - O); ob._recolhe()
		for x: Array in ob._pend: ob._entra(Vector2i(x[0].x, x[0].y), x[1])
		for a in ac.areas: a.ligado = true
		var w := MundoCidade.new(); w.ac = ac; w.ob = ob; w.cid = cid; w.O = O; var n := 0; var ruins := []; quad += ob.vivas.size()
		for k: Vector2i in ob.vivas:
			var q: Quadra = ob.vivas[k]
			for r: Acervo.Rua in q.ruas:
				if r.cl >= Cidade.CORRE: continue
				if r.presa: presas[cid.rua(r.t)] = presas.get(cid.rua(r.t), 0) + 1; continue
				var ant := INF
				for i in r.n:
					if not q.R.has_point(r.C[i]): ant = INF; continue
					for lat: float in [0.0, r.faixa(i), -r.faixa(i)]:
						var v := r.C[i] + r.NR[i] * lat; if w._qd(v.x, v.y) == null: continue
						n += 1; var d := w.dist(v.x, v.y)
						if d < .85: if Jogo.args.has("retrato") and ruins.size() < 1: _retrato(w, v, r)
						if d < .85: mal += 1; var ti := _quem(ob, v); tipos[ti] = tipos.get(ti, 0) + 1; if ruins.size() < 4: ruins.append([ti, cid.rua(r.t), Vector2i(v), "larg %.1f" % (r.hw[i] * 2.0), snappedf(d, .1)])
						if w.tipo(v.x, v.y) != 0: tipos["chão %d" % w.tipo(v.x, v.y)] = tipos.get("chão %d" % w.tipo(v.x, v.y), 0) + 1
					# nos morros há rua de verdade que sobe 42 m em cada 100: degrau é o que passa disso num ponto só
					var y := w.chao(r.C[i].x, r.C[i].y); if ant < INF and absf(y - ant) > maxf(1.0, .55 * r.C[i].distance_to(r.C[i - 1])): degr += 1; if absf(y - ant) > pior: pior = absf(y - ant); if ruins.size() < 6: ruins.append(["degrau %.1f" % (y - ant), cid.rua(r.t), Vector2i(r.C[i])])
					ant = y
		tot += n; print("  ", e[0], ": ", ob.vivas.size(), " quadras, ", n, " pontos", "" if ruins.is_empty() else "  " + str(ruins)); w.free(); ob.free()
	print("%d lugares, %d quadras, %d pontos de rua, %d tapados (%.2f%%) %s, %d degraus de mais de um metro (pior %.1f), %d ms" % [l.size(), quad, tot, mal, 100.0 * mal / maxi(1, tot), tipos, degr, pior, Time.get_ticks_msec() - t0]); print("trechos em bairro feito à mão com peça na faixa (o trânsito não os usa): ", presas); print("CAMINHO: ", "LIVRE" if mal == 0 and degr == 0 else "TAPADO"); get_tree().quit()
var _nr := 0
## O lugar visto de cima: rua, calçada, o que prende (vermelho) e a linha da rua (amarelo).
func _retrato(w: MundoCidade, m: Vector2, r: Acervo.Rua) -> void:
	_nr += 1; var N := 360; var e := .2; var im := Image.create(N, N, false, Image.FORMAT_RGB8); var z := m - Vector2.ONE * N * e * .5
	for j in N: for i in N:
		var v := z + Vector2(i + .5, j + .5) * e; var d := w.dist(v.x, v.y); var tp := w.tipo(v.x, v.y); var q := w._qd(v.x, v.y); var c: Color = [Color("#707070"), Color("#b0a890"), Color("#608050"), Color("#c0b0a0"), Color("#806050"), Color("#3060a0")][mini(tp, 5)]
		if w.ac.area_em(v): c = c.lightened(.25)      # mais claro: dentro do bairro feito à mão
		im.set_pixel(i, j, Color("#401020") if q == null else Color("#101010") if d < 0.0 else Color("#803030") if d < .85 else c)
	for s: float in [0.0, 1.0, -1.0]: for i in r.n: var u := ((r.C[i] + r.NR[i] * r.faixa(i) * s - z) / e).floor(); for a in 2: for b in 2: if u.x + a >= 0 and u.y + b >= 0 and u.x + a < N and u.y + b < N: im.set_pixel(int(u.x) + a, int(u.y) + b, Color.YELLOW)
	im.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST); im.save_jpg("%s/tapado_%d.jpg" % [Jogo.args.retrato, _nr], .9); print("RETRATO ", _nr, " em ", m, " ", w.cid.rua(r.t))
func _quem(ob: Canteiro, v: Vector2) -> String:
	var b := Vector2i(floori(v.x * .125), floori(v.y * .125)); var m := INF; var s := "?"
	for l: Array in ob.gw.get(b, []): for e: Array in l[1]: var d := Geometry2D.get_closest_point_to_segment(v, e[0], e[1]).distance_to(v); if d < m: m = d; s = e[3] if e.size() > 3 else "?"
	for l: Array in ob.gr.get(b, []): for e: Array in l[1]: if v.distance_to(e[0]) - e[1] < m: m = v.distance_to(e[0]) - e[1]; s = "poste"
	for l: Array in ob.gc.get(b, []): for e: Array in l[1]: if Geometry2D.is_point_in_polygon(v, e[0]): s = "dentro de " + s
	return s
