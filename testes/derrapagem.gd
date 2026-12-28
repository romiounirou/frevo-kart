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
				var q: Vector3 = k.pista.base_em(k.s + 18.0, 0.0).origin; var d: Vector3 = q - k.global_position; var dif := wrapf(atan2(-d.x, -d.z) - k.mov, -PI, PI); var v := clampf((dif * 4.0 / (k.giro * .7) - .98 * k.der) / 1.02, -1, 1)
				Input.action_release("esquerda"); Input.action_release("direita"); Input.action_press("esquerda" if v > 0 else "direita", absf(v))
		for a in ["derrapar", "esquerda", "direita"]: Input.action_release(a)
		var v0: float = k.vel; var vm := 0.0
		for i in 60: await get_tree().physics_frame; vm = maxf(vm, k.vel)
		print("segurou ", seg, "s nivel=", niv, " vel ", snappedf(v0 / k.vmax, .01), "x -> ", snappedf(vm / k.vmax, .01), "x eventos=", ev)
	get_tree().quit()
