extends Node
## Monta e corre um pedaço de etapas da carreira, com a moto e o rival de cada uma.  -- --caps=0,1,2 (padrão: os duelos de todos) [--todas]
func _ready() -> void:
	var guarda: Dictionary = Jogo.cfg.duplicate(true); var ruim := 0; var L: Array = Array(String(Jogo.args.caps).split(",")).map(func(x): return int(x)) if Jogo.args.has("caps") else range(Carreira.CAPS.size()); Jogo.args["auto"] = "1"
	for c: int in L: for e: int in (range(4) if Jogo.args.has("todas") else [3]):
		Carreira.prepara(c, e); Jogo.piloto = "mel"; Jogo.args["pista"] = Jogo.pista; var o: Node = load("res://cenas/corrida.tscn").instantiate(); add_child(o); o._tc = .05; var t0 := Time.get_ticks_msec(); var q: Array = Carreira.etapa()
		while o.t < 12.0 and Time.get_ticks_msec() - t0 < 30000: await get_tree().process_frame
		var esp := 2 if q[1] == "duelo" else 1 if q[1] == "tempo" else 8; var ok: bool = o.karts.size() == esp and o.t >= 12.0 and o.karts.all(func(k): return k.prog > 20.0 and k.vmax > float(Jogo.VEL[Jogo.classe]) * .9) and (q[1] != "duelo" or (o.karts.any(func(k): return k.id == q[6]) and o.karts.all(func(k): return k.humano or (k.hab >= .92 and k.hab <= 1.0))))
		if not ok: ruim += 1
		if c == L[0]:      # a chegada: câmeras, depois o painel com quem dança. Também pega travamento no preparo do dançarino
			for k in o.karts: k.fim = true; k.tempo_final = o.t
			o._terminou(); var t1 := Time.get_ticks_msec(); var achou := false
			while not achou and Time.get_ticks_msec() - t1 < 20000: await get_tree().process_frame; achou = o.find_children("*", "SubViewportContainer", true, false).any(func(x): return x.get_meta("danca", "") == "mel")
			if not achou: ok = false; ruim += 1; print("FALHOU: o painel do resultado não trouxe o dançarino")
			else: print("ok     resultado com o piloto dançando")
		print("%s cap %d.%d %s, %s em %s, %d karts, %s" % ["ok    " if ok else "FALHOU", c + 1, e + 1, q[0], Jogo.modo, Jogo.pista, o.karts.size(), Jogo.CLASSES[Jogo.classe]]); o.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	Jogo.carreira = Vector2i(-1, -1); Jogo.cfg = guarda; Jogo.salva(); print("DUELOS: ", "PASSOU" if ruim == 0 else "FALHOU"); get_tree().quit(0 if ruim == 0 else 1)
