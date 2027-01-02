extends Node
## Os viadutos da cidade inteira, só nas contas: a ladeira das rampas, a folga sobre cada rua que passa embaixo, parede no meio de rua, e se tudo que se encontra numa esquina está na mesma altura.
## godot --headless res://testes/viadutos.tscn -- [--lista=30]      O que fica no caminho de quem dirige: testes/caminho_livre.tscn -- --viadutos
var _mal := 0
func ok(certo: bool, tx: String) -> void: print("  certo  " if certo else "  ERRO   ", tx); if not certo: _mal += 1
func _ready() -> void:
	var c := Cidade.eu(); var ac := Acervo.new(c, Vector2.ZERO, -.9, true); var t0 := Time.get_ticks_msec(); var m := [0, 0, 0, 0]; var rs: Array[Acervo.Rua] = []; var ing := []; var lim := int(Jogo.args.get("lista", "8"))
	for t: int in c.que_sobem():
		if ac.tapadas.has(t) or c.classe[t] >= Cidade.CORRE: continue
		var r := ac.rua(t); if not r.sobe: continue
		rs.append(r); for i in r.n - 1: m[r.modo(i)] += 1; if r.modo(i) > 1: ing.append([absf(r.y[i + 1] - r.y[i]) / r.C[i].distance_to(r.C[i + 1]), t, r.C[i]])
	ing.sort_custom(func(a, b): return a[0] > b[0]); var km := [snappedf(m[2] * .002, .1), snappedf(m[3] * .002, .1)]
	ok(rs.size() > 150 and km[0] > 15.0, "%d ruas que saem do chão: %s km em cima de pilares, %s km de rampa com parede" % [rs.size(), km[0], km[1]])
	var ing50 := ing.filter(func(q): return q[0] > .16); ok(ing50.size() <= 30, "a rampa mais íngreme tem %.1f%% (%s); %d metros passam de 16%%" % [ing[0][0] * 100.0, c.rua(ing[0][1]), ing50.size() * 2])
	# por cima de outra rua: folga para ônibus; e parede de rampa nenhuma no meio de uma rua
	var folga := []; var tampa := []
	for r in rs:
		for t in c.trechos_em(Rect2(r.cx.position, r.cx.size)):
			if t == r.t or ac.tapadas.has(t) or c.classe[t] >= Cidade.CORRE or c.de[t] in [c.de[r.t], c.para[r.t]] or c.para[t] in [c.de[r.t], c.para[r.t]]: continue
			var z := ac.rua(t); if not z.cx.intersects(r.cx): continue
			for i in r.n - 1:
				var md := r.modo(i); if md < 2: continue
				for j in z.n - 1:
					var p = Geometry2D.segment_intersects_segment(r.C[i], r.C[i + 1], z.C[j], z.C[j + 1]); if p == null: continue
					var d: float = r.y[i] - z.y[j]; if md == 3 and z.modo(j) != 2: tampa.append([c.rua(z.t), "por", c.rua(r.t), p, snappedf(d, .1)])
					elif d > 0.0: folga.append([snappedf(d, .01), c.rua(r.t), c.rua(z.t), p])
	folga.sort_custom(func(a, b): return a[0] < b[0]); ok(folga.size() > 100 and folga[0][0] >= 5.4, "%d cruzamentos em dois andares; do asfalto de baixo ao de cima há pelo menos %.2f m" % [folga.size(), folga[0][0]]); ok(tampa.is_empty(), "%d ruas com parede de rampa no meio %s" % [tampa.size(), tampa.slice(0, lim)])
	# nas pontas, quem chega e quem sai estão na mesma altura
	var deg := []; var tot := 0
	for r in rs:
		for e: Array in [[c.de[r.t], 0], [c.para[r.t], r.n - 1]]:
			for k in range(c.viz_ini[e[0]], c.viz_ini[e[0] + 1]):
				var t := c.viz[k]; if t == r.t or ac.tapadas.has(t) or c.classe[t] >= Cidade.CORRE: continue
				var z := ac.rua(t); tot += 1; var d := absf((z.y[0] if c.de[t] == e[0] else z.y[z.n - 1]) - r.y[e[1]]); if d > .12: deg.append([snappedf(d, .01), c.rua(r.t), c.rua(t), r.C[e[1]], "classes %d e %d" % [r.cl, z.cl]])
	deg.sort_custom(func(a, b): return a[0] > b[0]); ok(deg.is_empty(), "%d encontros de rua nas pontas, %d com degrau %s" % [tot, deg.size(), "" if deg.is_empty() else "\n      " + "\n      ".join(deg.slice(0, lim).map(func(x): return str(x)))])
	print(Time.get_ticks_msec() - t0, " ms"); print("VIADUTOS: ", "PASSOU" if _mal == 0 else "FALHOU em %d" % _mal); get_tree().quit(1 if _mal else 0)
