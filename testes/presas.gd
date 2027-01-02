extends Node
## As ruas da cidade que passam pelos bairros feitos à mão: quantas ficam livres para o trânsito e o que prende as outras.
## Confere também dados/presas.json, a lista que os caminhos longos consultam sem abrir esses bairros. Refez um deles? godot --headless res://testes/presas.tscn -- --grava
func _ready() -> void:
	var cid := Cidade.eu(); var t0 := Time.get_ticks_msec(); var pr := {}
	for id: String in Enxerto.TODOS:
		var d := Enxerto._le("res://dados/enxerto_%s.json" % id); var O: Vector2 = (Vector2(d.origem[0], d.origem[1]) / Canteiro.LADO).round() * Canteiro.LADO; var ac := Acervo.new(cid, O); var a: Enxerto.Area = ac.areas.filter(func(x): return x.id == id)[0]; var l := []; var tot := 0; var ms := Time.get_ticks_usec()
		pr[id] = []
		for t in cid.trechos_em(Rect2(a.cx.position + O, a.cx.size).grow(400.0)):
			if cid.classe[t] >= Cidade.CORRE: continue
			var cx := Obra.caixa(cid.linha(t)); cx.position -= O; if not a.cx.intersects(cx): continue
			var r := ac.rua(t); if r.presa: pr[id].append(t)
			var n := 0; var mal := 0; var pior := INF; var ond := Vector2.ZERO; var ag := 0; var calc := 0
			for i in r.n:
				if r.ponte[i] or not a.dentro(r.C[i]): continue
				n += 1; var ruim := false
				for s: float in ([0.0] if r.faixa(i) < .3 else [-1.0, 1.0]):
					var v := r.C[i] + r.NR[i] * r.faixa(i) * s; var x := a.dist(v.x, v.y); if a.tipo(v.x, v.y) == 5: ag += 1
					if a.tipo(v.x, v.y) in [1, 2, 3]: calc += 1
					if x < .95: ruim = true
					if x < pior: pior = x; ond = v - a.o
				if ruim: mal += 1
			if n: tot += 1; if mal or ag: l.append([cid.rua(t), int(r.L), "%d de %d" % [mal, n], snappedf(pior, .1), Vector2i(ond), "agua %d" % ag, "calcada %d" % calc, "classe %d" % r.cl])
		print(id, ": ", tot, " ruas, ", l.size(), " presas; ", (Time.get_ticks_usec() - ms) / 1000, " ms"); for e in l: print("   ", e)
	var arq := "res://dados/presas.json"; var ja = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else {}; var igual := true
	for id: String in pr: pr[id].sort(); var v: Array = ja.get(id, []).map(func(x): return int(x)); igual = igual and v == pr[id]; print(id, ": ", pr[id].size(), " trechos fora dos caminhos, ", v.size(), " no arquivo")
	if Jogo.args.has("grava"): var f := FileAccess.open(ProjectSettings.globalize_path(arq), FileAccess.WRITE); f.store_string(JSON.stringify(pr)); f.close(); print("gravado")
	print(Time.get_ticks_msec() - t0, " ms"); print("PRESAS: ", "PASSOU" if igual else "FALHOU: rode de novo com --grava"); get_tree().quit()
