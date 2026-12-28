extends Node
## Derrapa na reta da Via Mangue corrigindo o volante, por tempos diferentes, e confere faísca, nível do turbo e velocidade.
func _ready() -> void:
	Jogo.pista = "via_mangue"; Jogo.args["n"] = "1"; var c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); c._tc = .05; var k = c.eu; var ev := []
	k.evento.connect(func(_q, tp): ev.append(tp))
	while c.t < .3: await get_tree().physics_frame
	for seg in [.5, .9, 1.7, 3.0]:
		Input.action_press("acelerar"); k.posiciona(3300.0, 0.0); k.vel = k.vmax * .95; k.turbo = 0.0; k.der = 0; k.carga = 0.0; ev.clear(); Input.action_press("derrapar"); Input.action_press("direita", 1.0); var niv := 0
		for i in int(seg * 120):
			await get_tree().physics_frame; niv = maxi(niv, k.nivel())
			if i > 9:
				var q: Vector3 = k.pista.base_em(k.s + 18.0, 0.0).origin; var d: Vector3 = q - k.global_position; var dif := wrapf(atan2(-d.x, -d.z) - k.mov, -PI, PI); var v := clampf((dif * 4.0 / (k.giro * .85) - .56 * k.der) / .8, -1, 1)
				Input.action_release("esquerda"); Input.action_release("direita"); Input.action_press("esquerda" if v > 0 else "direita", absf(v))
		for a in ["derrapar", "esquerda", "direita"]: Input.action_release(a)
		var v0: float = k.vel; var vm := 0.0
		for i in 60: await get_tree().physics_frame; vm = maxf(vm, k.vel)
		print("segurou ", seg, "s nivel=", niv, " vel ", snappedf(v0 / k.vmax, .01), "x -> ", snappedf(vm / k.vmax, .01), "x eventos=", ev)
	# quanto o kart escorrega de lado e quanto vira em 0,6 s, com o volante para dentro, solto e para fora
	for v in [1.0, 0.0, -1.0]:
		k.posiciona(3300.0, 0.0); k.vel = k.vmax * .9; k.turbo = 0.0; k.der = 0; Input.action_press("acelerar"); Input.action_press("derrapar"); Input.action_press("direita"); var esc := 0.0; var y0: float = k.mov
		for i in 72:
			await get_tree().physics_frame
			if i == 14: Input.action_release("direita")
			if i == 14 and v != 0.0: Input.action_press("direita" if v > 0 else "esquerda")
			esc = maxf(esc, absf(wrapf(k.yaw - k.mov, -PI, PI)))
		print("volante ", v, ": escorregou ", snappedf(rad_to_deg(esc), .1), " graus, virou ", snappedf(rad_to_deg(absf(wrapf(k.mov - y0, -PI, PI))), .1), " graus")
		for a in ["derrapar", "esquerda", "direita"]: Input.action_release(a)
		for i in 60: await get_tree().physics_frame
	# segura a derrapagem 3 s na reta só com toques de tecla, reagindo com 0,15 s de atraso, como uma pessoa
	k.posiciona(3300.0, 0.0); k.vel = k.vmax * .95; k.der = 0; k.carga = 0.0; ev.clear(); Input.action_press("derrapar"); Input.action_press("direita"); var fila := []; var pior := 0.0; var soma := 0.0
	for i in 360:
		await get_tree().physics_frame; var q: Vector3 = k.pista.base_em(k.s + 16.0, 0.0).origin; var d: Vector3 = q - k.global_position; fila.append(wrapf(atan2(-d.x, -d.z) - k.mov, -PI, PI)); pior = maxf(pior, absf(k.lat)); soma += absf(k.lat)
		if i > 18:
			var dif: float = fila[i - 18]
			for a in [["esquerda", dif > .03], ["direita", dif < -.03]]:
				if a[1]: Input.action_press(a[0])
				else: Input.action_release(a[0])
	print("no teclado: desvio médio ", snappedf(soma / 360.0, .01), " m, maior ", snappedf(pior, .01), " m, paredes ", ev.count("parede"))
	get_tree().quit()
