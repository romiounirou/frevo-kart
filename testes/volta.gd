extends Node
## Corre uma prova inteira sem desenhar e relata tempos, paredões e erros.  godot --headless --fixed-fps 60 res://testes/volta.tscn -- --ver=olinda --classe=1
var c: Node; var bat := {}; var p0 := 0; var lento := {}
func _ready() -> void:
	Jogo.pista = Jogo.args.ver; Jogo.args["pista"] = Jogo.args.ver; Jogo.args["auto"] = "1"
	c = load("res://cenas/corrida.tscn").instantiate(); add_child(c)
	if not "karts" in c or c.karts.is_empty(): print("FALHOU ao montar"); get_tree().quit(); set_process(false); return
	c._tc = .05; p0 = Time.get_ticks_msec()
	for k in c.karts: k.evento.connect(func(q, tp): bat[tp] = bat.get(tp, 0) + 1)
func _process(_d: float) -> void:
	for k in c.karts:
		if c.t > 6.0 and k.vel < 6.0 and not k.fim and k.rodando <= 0.0: var h := "%s@%d" % [c.pista.rua(k.s), int(k.s / 20) * 20]; lento[h] = lento.get(h, 0) + 1
	if c.karts.all(func(k): return k.fim) or c.t > 520.0 or Time.get_ticks_msec() - p0 > int(Jogo.args.get("lim", "60")) * 1000:
		var o: Array = c.karts.duplicate(); o.sort_custom(func(a, b): return a.lugar < b.lugar); var r := []
		for k in o: r.append("%s %s" % [k.id, Jogo.tempo(k.tempo_final) if k.fim else "%d%%" % int(100.0 * k.prog / c.total)])
		var L := []; for h in lento: if lento[h] > 45: L.append([lento[h], h])
		var bom: bool = c.karts.all(func(k): return k.fim) and int(bat.get("parede", 0)) < 60; print("VOLTA %s: %s  paredes %d" % [Jogo.pista, "PASSOU" if bom else "FALHOU", int(bat.get("parede", 0))])
		L.sort(); L.reverse(); print(Jogo.pista, " L=", int(c.total), " t=", snappedf(c.t, .1), " real=", (Time.get_ticks_msec() - p0) / 1000.0, "s\n  ", r, "\n  eventos ", bat, "\n  lentos ", L.slice(0, 6), "\n  cena viva: tombos ", c.viva.tombos, " ", c.viva.eventos, " soltos ", c.viva._soltos.size(), " bichos ", c.viva._bichos.size(), " mexendo ", c.viva._mexe.size()); get_tree().quit()
