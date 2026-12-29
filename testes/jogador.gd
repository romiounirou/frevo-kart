extends Node
## Joga como uma pessoa, só por teclas: copa, etapa 1 inteira, pausa, itens, derrapagem, chegada e passagem à etapa 2.
var ev := {}; var ok := {}; var passo := 0; var pausou := 0; var t0 := 0; var piso := 0; var fora := 0; var ds := 0.0; var usados := 0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; process_physics_priority = -10; await get_tree().process_frame
	reparent(get_tree().root); get_tree().current_scene = null; t0 = Time.get_ticks_msec(); Jogo.args.erase("pista"); Jogo.inicia_copa(); Jogo.ir_corrida()
func tecla(a: String, v: bool) -> void:
	if v and not Input.is_action_pressed(a): Input.action_press(a)
	elif not v and Input.is_action_pressed(a): Input.action_release(a)
func botao(txt: String) -> bool:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.text == txt and b.is_visible_in_tree(): b.pressed.emit(); return true
	return false
func _physics_process(dt: float) -> void:
	var c = get_tree().current_scene
	if Time.get_ticks_msec() - t0 > 100000: print("TEMPO ESGOTADO passo ", passo); fim()
	if c == null or not "karts" in c or c.karts.is_empty(): return
	var k = c.eu
	if passo == 0:
		passo = 1; k.evento.connect(func(_q, tp): ev[tp] = ev.get(tp, 0) + 1); print("corrida montada: ", Jogo.pista, " humano=", k.humano, " auto=", k.auto)
	if passo == 1 and not k.fim:
		var p = k.pista; var q: Vector3 = p.base_em(p.enrola(k.s + 7.0 + k.vel * .42), clampf(0.0, -2, 2)).origin; var d: Vector3 = q - k.global_position; var dif := wrapf(atan2(-d.x, -d.z) - k.mov, -PI, PI)
		tecla("acelerar", c.t > 0.0 or c._tc < 1.0); tecla("frear", absf(dif) > .75 and k.vel > 17.0); tecla("esquerda", dif > .05); tecla("direita", dif < -.05); tecla("derrapar", absf(dif) > .30 or (k.der != 0 and k.carga < 1.2 and absf(dif) > .08))
		var tem: bool = k.item != "" and k.sorteio <= 0.0 and Engine.get_physics_frames() % 90 == 0
		if tem: usados += 1
		tecla("item", tem)
		if c.t > 20.0 and pausou == 0: pausou = 1; ds = c.t; tecla("pausa", true); await get_tree().create_timer(.5).timeout; ok["pausado"] = get_tree().paused; ok["relogio_parado"] = absf(c.t - ds) < .1; tecla("pausa", false); await get_tree().process_frame; ok["continuar"] = botao("Continuar"); await get_tree().process_frame; ok["despausado"] = not get_tree().paused
		piso += 1; fora += int(absf(k.lat) > p.meia(k.s))
	if passo == 1 and k.fim:
		passo = 2; print("chegou: ", Jogo.tempo(k.tempo_final), " lugar ", k.lugar, " eventos ", ev, " itens usados ", usados, " fora da faixa ", 100 * fora / piso, "%"); for a in ["acelerar", "frear", "esquerda", "direita", "derrapar", "item"]: tecla(a, false)
		await get_tree().create_timer(11.0).timeout; ok["pontos"] = Jogo.copa_pontos.values().reduce(func(x, y): return x + y); ok["botao_proxima"] = botao("Próxima etapa"); passo = 3
	if passo == 3 and Jogo.pista == Jogo.PISTAS[1] and c.karts[0].pista.id == Jogo.PISTAS[1]: passo = 4; ok["etapa2"] = Jogo.pista; fim()
func fim() -> void: print("resultado ", ok, " em ", (Time.get_ticks_msec() - t0) / 1000.0, "s"); get_tree().quit()
