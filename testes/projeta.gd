extends Node
## Pista.projeta_perto (dois ou três testes por passo) tem de dar o mesmo lugar que Pista.projeta (quinze), em todas as pistas:
## um kart imaginário ziguezagueia de calçada a calçada, uma volta em cada pista, e as duas contas são comparadas a cada passo.
## godot --headless res://testes/projeta.tscn
func _ready() -> void:
	await get_tree().process_frame; var ruins := 0; var passos := 0; var t_a := 0; var t_b := 0
	for id: String in Jogo.PISTAS:
		var p := Pista.new(); p.id = id; p.carrega(); var s := 0.0; var idx := p.ind(0.0); var pior := 0.0; var onde := 0.0; var k := 0
		while s < p.L:
			var h := p.limite(s, 1.0 if sin(s * .05) > 0.0 else -1.0); var lat := h * sin(s * .05); var w := p.ponto(p.enrola(s), lat); var t0 := Time.get_ticks_usec(); var a := p.projeta(w, idx); var t1 := Time.get_ticks_usec(); var b := p.projeta_perto(w, idx); t_a += t1 - t0; t_b += Time.get_ticks_usec() - t1
			var d := absf(a.x - b.x); if p.fechado: d = minf(d, p.L - d)
			d = maxf(d, maxf(absf(a.y - b.y), absf(a.z - b.z))); if d > pior: pior = d; onde = s
			idx = p.ind(b.x); s += .3 + .3 * absf(sin(k * .7)); k += 1; passos += 1
		if pior > .05: ruins += 1; print("%s: diferença de %.2f m perto de %d m" % [id, pior, onde])
		p.free()
	print("%d pistas, %d passos: completa %.2f µs, rápida %.2f µs" % [Jogo.PISTAS.size(), passos, float(t_a) / passos, float(t_b) / passos]); print("PROJETA: ", "PASSOU" if ruins == 0 else "FALHOU em %d" % ruins); get_tree().quit()
