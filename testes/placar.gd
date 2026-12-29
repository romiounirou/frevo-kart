extends Node
## -- --dois repete com a tela dividida.
## O placar tem de contar a mesma história que a pista: chegadas coladas, empate na copa e pausa no fim da corrida.
var ruim := 0
func diz(certo: bool, o: String) -> void:
	if not certo: ruim += 1
	print("ok     " if certo else "FALHOU ", o)
func _painel_aberto() -> bool: return get_tree().root.find_children("*", "Button", true, false).any(func(b): return b.text == ("Próxima etapa" if Jogo.modo == "copa" else "Correr de novo") and b.is_visible_in_tree())
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var guarda: Dictionary = Jogo.cfg.duplicate(true); seed(7); Jogo.inicia_copa(); if Jogo.dois or Jogo.args.has("dois"): Jogo.modo = "rapida"      # a copa é só para uma pessoa
	Jogo.args["pista"] = Jogo.pista
	var c: Node = load("res://cenas/corrida.tscn").instantiate(); get_tree().root.add_child.call_deferred(c); await get_tree().process_frame; await get_tree().process_frame
	c.set_physics_process(false); var eu: Kart = c.eu; var dt := 1.0 / 60.0; c.t = 100.0; c.valendo = true; c.estado = "corrida"; eu.humano = false
	# 1. trezentas chegadas em que vários karts cruzam a faixa no mesmo passo da simulação
	for h: Kart in c.humanos: h.humano = false
	var trocou := 0; var injusto := 0
	for n in 300:
		var quando := {}
		for k: Kart in c.karts:
			var v := randf_range(18.0, 34.0); var falta := randf_range(.05, .95); k.fim = false; k.set("chegada", 0); k.tempo_final = 0.0; k.vel = v; k.set("andou", v * dt); k.prog = c.total + v * dt * (1.0 - falta); quando[k] = falta      # cruza nesta fração do passo
		c.t += dt; c._classifica(); var antes: Array = c.karts.map(func(k): return k.lugar)
		var certo: Array = c.karts.duplicate(); certo.sort_custom(func(a, b): return quando[a] < quando[b])
		if range(8).any(func(i): return certo[i].lugar != i + 1): injusto += 1
		for m in 3: c.t += dt; c._classifica()
		if c.karts.map(func(k): return k.lugar) != antes or c.tabela()[0][0] != certo[0].id: trocou += 1
	diz(injusto == 0, "quem cruza antes fica na frente (%d erros em 300)" % injusto); diz(trocou == 0, "o lugar não muda depois da faixa (%d trocas em 300)" % trocou)
	# 2. chegada de verdade da pessoa, com pausa na comemoração e no resultado
	for k: Kart in c.karts: k.fim = false; k.set("chegada", 0); k.prog = c.total - 300.0; k.set("andou", 0.0)
	for h: Kart in c.humanos: if h != eu: h.humano = true; h.prog = c.total + .005; h.andou = .4
	eu.humano = true; eu.prog = c.total + .01; eu.set("andou", .4); c.t += dt; c._classifica(); diz(eu.lugar == 1, "a pessoa vence")
	await get_tree().create_timer(.5).timeout; c.hud.pausa(); diz(get_tree().paused, "dá para pausar na comemoração"); await get_tree().create_timer(10.0).timeout
	diz(not _painel_aberto() and Jogo.copa_pontos[Jogo.piloto] == 0, "em pausa, o resultado espera")
	c.hud.pausa(); var t0 := Time.get_ticks_msec()
	while not _painel_aberto() and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
	diz(Jogo.modo != "copa" or Jogo.copa_pontos[Jogo.piloto] == 15, "vitória vale 15 pontos"); c.hud.pausa(); diz(not get_tree().paused, "com o resultado na tela não há pausa nem Recomeçar"); get_tree().paused = false
	if Jogo.modo == "copa": diz(Jogo.copa_pontos.values().reduce(func(x, y): return x + y) == 59, "a etapa soma 59 pontos, uma vez só")
	# 3. empate de pontos na copa
	if Jogo.has_method("copa_ordem"):
		var ids: Array = Jogo.copa_pontos.keys(); var rival: String = ids[0] if ids[0] != Jogo.piloto else ids[1]
		for k in ids: Jogo.copa_pontos[k] = 10; Jogo.copa_vit[k] = 0; Jogo.copa_ult[k] = 5
		Jogo.copa_pontos[rival] = 40; Jogo.copa_pontos[Jogo.piloto] = 40; Jogo.copa_vit[Jogo.piloto] = 2; Jogo.copa_vit[rival] = 1; diz(Jogo.copa_ordem()[0] == Jogo.piloto, "empate na copa: quem venceu mais etapas leva")
		Jogo.copa_vit[rival] = 2; Jogo.copa_ult[rival] = 2; Jogo.copa_ult[Jogo.piloto] = 1; diz(Jogo.copa_ordem()[0] == Jogo.piloto, "e, se continuar igual, vale a última etapa")
	else: diz(false, "a copa não tem desempate")
	c.queue_free(); get_tree().paused = false; await get_tree().process_frame
	# 4. os modos sem faixa: a tabela segue o critério de cada um e não muda depois do fim
	for m: String in ["eliminacao", "batalha", "moedas"]:
		Jogo.modo = m; c = load("res://cenas/corrida.tscn").instantiate(); get_tree().root.add_child(c); c.set_physics_process(false); c.t = 60.0; c.valendo = true; c.estado = "corrida"
		for k: Kart in c.karts: k.prog = randf_range(200.0, 900.0); k.moedas = randi_range(0, 6); k.vidas = randi_range(1, 3); k.acertos = randi_range(0, 4)
		if m == "eliminacao":
			for i in 7: c.restam = 0.0; c._regras(.01); if c.encerrada: break
		else: c.restam = 0.0; c._regras(.01)
		var T: Array = c.tabela(); var L: Array = c.karts.duplicate(); L.sort_custom(func(a, b): return a.lugar < b.lugar); var bom: bool = c.encerrada
		for i in 7:
			var a: Kart = L[i]; var b: Kart = L[i + 1]
			if m == "batalha": bom = bom and a.vidas * 100 + a.acertos >= b.vidas * 100 + b.acertos
			elif m == "moedas": bom = bom and a.moedas >= b.moedas
			else: bom = bom and (not a.fora_jogo or b.fora_jogo) and (a.prog >= b.prog or a.fora_jogo != b.fora_jogo)
		for k: Kart in c.karts: k.prog += randf_range(0.0, 300.0)
		for i in 5: c._physics_process(1.0 / 60.0)
		var T2: Array = c.tabela(); diz(bom and range(8).all(func(i): return T[i][0] == T2[i][0] and T[i][0] == L[i].id), "%s: ordem certa e firme" % m); c.queue_free(); await get_tree().process_frame
	Jogo.cfg = guarda; Jogo.salva(); print("PLACAR: ", "PASSOU" if ruim == 0 else "FALHOU"); get_tree().quit(0 if ruim == 0 else 1)
