extends SceneTree
## Toda rua que a busca oferece, no Recife e em Olinda, tem de render uma corrida: uma volta, ou, na rua sem saída, de ponta a ponta. Divide-se em partes, para rodar várias ao mesmo tempo:
##   for k in 0 1 2 3; do godot --headless --script res://testes/todas_ruas.gd -- --parte=$k --de=4 --saida=/pasta & done; wait      e depois: python3 testes/todas_ruas.py /pasta
func _initialize() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): var p := q.trim_prefix("--").split("="); a[p[0]] = p[1] if p.size() > 1 else "1"
	var c := Cidade.eu(); var k := int(a.get("parte", "0")); var de := int(a.get("de", "1")); var n := c.procura.size() / 5; var tr := Tracado.new(c); var r := []; var t0 := Time.get_ticks_msec(); var ate := int(a.get("ate", str(n)))
	for i in range(k, mini(n, ate), de):
		var t := c.procura[i * 5 + 2]; var ti := Time.get_ticks_usec(); var v := tr.acha(t); var ms := (Time.get_ticks_usec() - ti) / 1000.0; var me := c.meio(t); var longe := -1.0
		if v.size():      # a quantos metros da rua pedida passa a volta escolhida
			longe = INF
			for x: int in v[0].arcos: for p in c.linha(x >> 1): longe = minf(longe, p.distance_to(me))
		r.append([c.nomes[c.procura[i * 5]], c.bairros[c.procura[i * 5 + 1]], c.procura[i * 5 + 3], v.size(), int(v.size() > 0 and v[0].has("desvio")), snappedf(longe, .1), int(v[0].m) if v.size() else 0, snappedf(ms, .1), int(v.size() > 0 and v[0].has("ponta"))])
		if r.size() % 400 == 0: print("parte %d: %d de %d em %.0f s" % [k, r.size(), (n - k + de - 1) / de, (Time.get_ticks_msec() - t0) / 1000.0])
	var f := FileAccess.open(String(a.get("saida", ".")).path_join("ruas_%d.json" % k), FileAccess.WRITE); f.store_string(JSON.stringify(r)); f.close(); print("parte %d: FIM, %d ruas em %.0f s" % [k, r.size(), (Time.get_ticks_msec() - t0) / 1000.0]); quit()
