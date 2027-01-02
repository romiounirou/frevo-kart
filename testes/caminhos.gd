extends Node
## Cem caminhos sorteados pela cidade inteira: quanto demora achar cada um, quanto dá a mais que a linha reta e quantas esquinas fechadas tem. Com --de="rua x" --ate="rua y", só esse.
func _ready() -> void:
	var cid := Cidade.eu(); var O: Vector2 = (cid.meio(cid.acha("rua da aurora", 1)[0].t) / Canteiro.LADO).round() * Canteiro.LADO; var ac := Acervo.new(cid, O); var w := MundoCidade.new(); w.ac = ac; w.cid = cid; w.O = O
	var r := RotasCidade.new(w); var rg := RandomNumberGenerator.new(); rg.seed = int(Jogo.args.get("semente", "1")); print("trechos ", cid.de.size(), " esquinas ", cid.nos.size()); var l := []; var nada := 0; var ruins := []; var t0 := Time.get_ticks_msec()
	if Jogo.args.has("de"):
		r._monta(); var a := cid.meio(cid.acha(String(Jogo.args.de), 1)[0].t); var b := cid.meio(cid.acha(String(Jogo.args.ate), 1)[0].t)
		for v in 2: var s := {"rota": PackedVector2Array()}; var u := Time.get_ticks_usec(); r._acha(a - O, b - O, s); print("caminho de %d m (linha reta %d m) em %d ms" % [Rotas.comp(s.rota), a.distance_to(b), (Time.get_ticks_usec() - u) / 1000])
		r.fecha(); w.free(); get_tree().quit(); return
	for faixa: Array in [[200.0, 500.0], [500.0, 1500.0], [2000.0, 5000.0], [6000.0, 14000.0]]:
		var ms := []; var ra := []; var fe := 0; var km := 0.0; var falhou := 0
		for i in int(Jogo.args.get("n", "25")):
			var a := Vector2.INF; var b := Vector2.INF
			while a == Vector2.INF:
				var t := rg.randi() % cid.de.size(); if not cid.corre(t): continue
				var p := cid.meio(t); var q := cid.perto(p + Vector2.from_angle(rg.randf() * TAU) * rg.randf_range(faixa[0], faixa[1]), 120.0); if q.size(): a = p; b = q[2]
			var s := {"rota": PackedVector2Array()}; var u := Time.get_ticks_usec(); r._acha(a - O, b - O, s); ms.append((Time.get_ticks_usec() - u) * .001)
			if s.rota.size() < 2: falhou += 1; var ta: int = cid.perto(a, 260.0)[0]; var tb: int = cid.perto(b, 260.0)[0]; print("   sem caminho: ", [_ilha(cid, ta), cid.rua(ta), cid.bairro(ta), cid.classe[ta], _ilha(cid, tb), cid.rua(tb), cid.bairro(tb), cid.classe[tb]]); continue
			var c := Rotas.comp(s.rota); ra.append(c / maxf(1.0, a.distance_to(b))); km += c * .001; var p: PackedVector2Array = s.rota
			for k in range(6, p.size() - 6, 3): if absf((p[k] - p[k - 5]).angle_to(p[k + 5] - p[k])) > 2.1: fe += 1; if ruins.size() < 6: ruins.append([Vector2i(p[k] + O), cid.rua(cid.perto(p[k] + O, 60.0)[0])])
		ms.sort(); ra.sort(); print("de %d a %d m: %d caminhos, %d sem caminho, meio %.0f ms, pior %.0f ms; %.2f vezes a linha reta; %.1f km, %d esquinas muito fechadas" % [faixa[0], faixa[1], ms.size(), falhou, ms[ms.size() / 2], ms[-1], ra[ra.size() / 2] if ra.size() else 0.0, km, fe])
	print(ruins, "  ", Time.get_ticks_msec() - t0, " ms"); r.fecha(); w.free(); get_tree().quit()

## Quantos trechos se alcança a partir deste, sem olhar a mão.
func _ilha(c: Cidade, t: int) -> int:
	var visto := {c.de[t]: 1, c.para[t]: 1}; var fila := [c.de[t], c.para[t]]
	while fila.size() and visto.size() < 400:
		var n: int = fila.pop_back(); for k in range(c.viz_ini[n], c.viz_ini[n + 1]): var u := c.viz[k]; if c.classe[u] < Cidade.CORRE: for v: int in [c.de[u], c.para[u]]: if not visto.has(v): visto[v] = 1; fila.append(v)
	return visto.size()
