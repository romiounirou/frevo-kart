extends Node
## Mede quanto custa cada quadro das telas do menu e o tranco ao trocar de piloto.  godot res://testes/menu_tempo.tscn
var m: Control
func _mede(nome: String, n := 330) -> void:
	for i in 150: await get_tree().process_frame
	var t0 := Time.get_ticks_usec(); var cpu := 0.0
	for i in n: await get_tree().process_frame; cpu += Performance.get_monitor(Performance.TIME_PROCESS)
	print("%-10s quadro %6.2f ms   script+desenho 2D %6.2f ms   chamadas %d" % [nome, (Time.get_ticks_usec() - t0) / 1000.0 / n, cpu * 1000.0 / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func _ready() -> void:
	m = load("res://cenas/menu.tscn").instantiate(); add_child(m); var qs := String(Jogo.args.get("telas", "inicio,modos,pilotos,pistas")).split(",")
	for q in qs:
		m.call(q); await _mede(q)
		if q == "pilotos":
			var s: TelaPilotos = null
			for f in m._pag.get_children(): if f is TelaPilotos: s = f
			var pior := 0.0; var soma := 0.0; var l := []
			for i in 10:
				var t0 := Time.get_ticks_usec(); s._troca(s.sel + 1); var p := 0.0
				for k in 14: await get_tree().process_frame; var t1 := Time.get_ticks_usec(); p = maxf(p, (t1 - t0) / 1000.0); t0 = t1
				l.append(snappedf(p, .1)); pior = maxf(pior, p); soma += p
			print("  troca de piloto: pior quadro %.1f ms, média %.1f ms  %s" % [pior, soma / 10.0, l])
	get_tree().quit()
