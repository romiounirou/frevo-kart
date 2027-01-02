extends Node
## Que monumento está em cima de que rua, na cidade inteira. Roda por todos os monumentos.
func _ready() -> void:
	var cid := Cidade.eu(); var tot := 0
	for id: String in cid.marcos:
		var e: Dictionary = cid.marcos[id]; var O := Vector2.ZERO; var ac := Acervo.new(cid, O); var m: Obra.Marco = null
		for x in ac.marcos: if x.id == id: m = x
		if m == null: print(id, ": sem marco"); continue
		var r := {}; var cx := Rect2(m.c - Vector2.ONE * (m.raio + 30.0), Vector2.ONE * (m.raio + 30.0) * 2.0)
		for t in cid.trechos_em(cx):
			if cid.classe[t] >= Cidade.CORRE or ac.tapadas.has(t): continue
			var ru := ac.rua(t)
			for i in ru.n: for k: float in [0.0, ru.faixa(i), -ru.faixa(i)]:
				var v := ru.C[i] + ru.NR[i] * k
				for p in _contornos(m): if Geometry2D.is_point_in_polygon(v, p): var n := "%s (classe %d, %.1f m, trecho %d)" % [cid.rua(t), ru.cl, ru.hw[i] * 2.0, t]; r[n] = r.get(n, 0) + 1
		if r.size(): tot += 1; print(id, " ", r, "  basta andar ", _sugere(cid, ac, m))
	print(tot, " monumentos em cima de alguma rua"); get_tree().quit()
func _contornos(m: Obra.Marco) -> Array: return m.ps
## O menor passo que tira o monumento de cima de todas as ruas.
func _sugere(cid: Cidade, ac: Acervo, m: Obra.Marco) -> Variant:
	var l := PackedVector2Array(); var cx := Rect2(m.c - Vector2.ONE * (m.raio + 40.0), Vector2.ONE * (m.raio + 40.0) * 2.0)
	for t in cid.trechos_em(cx):
		if cid.classe[t] >= 8: continue
		var q := cid.linha(t); for i in q.size() - 1: var n := ceili(q[i].distance_to(q[i + 1]) / 1.5); for j in n: l.append(q[i].lerp(q[i + 1], float(j) / n))
	for d in range(1, 41):
		for a in 24:
			var v := Vector2.from_angle(a * TAU / 24.0) * d * .5; var bom := true
			for w: PackedVector2Array in m.ps:
				var c2 := Obra.caixa(w).grow(3.6)
				for x in l:
					var y := x - v; if not c2.has_point(y): continue
					if Geometry2D.is_point_in_polygon(y, w): bom = false; break
					for i in w.size(): if Geometry2D.get_closest_point_to_segment(y, w[i], w[(i + 1) % w.size()]).distance_to(y) < 3.5: bom = false; break
					if not bom: break
				if not bom: break
			if bom: return v.snapped(Vector2(.1, .1))
	return "não há"
