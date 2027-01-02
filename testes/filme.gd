extends Node
## Filma um trecho do jogo quadro a quadro, como quem joga vê, para a página de lançamento. Sem placa de vídeo, cada quadro leva alguns segundos.
## godot --fixed-fps 30 res://testes/filme.tscn -- --ver=ladeira_se --piloto=passista --pos=1000 --fila=3 --quadros=105 --saida=pasta [--hora=noite] [--painel] [--limpo] [--q=2]
## Na cidade aberta: --ver=cidade --de="avenida boa viagem" --ate="rua da aurora" --pos=6 (aqui, segundos de viagem antes de começar a filmar)
## Saem pasta/q_00000.jpg… Para juntar: ffmpeg -framerate 30 -i pasta/q_%05d.jpg saida.mp4
var c: Node
func _ready() -> void:
	var a := Jogo.args; var n := int(a.get("quadros", "90")); var s0 := float(a.get("pos", "0")); var pasta := String(a.get("saida", ".")); RenderingServer.render_loop_enabled = false
	Jogo.pista = String(a.get("ver", "olinda")); Jogo.modo = "livre" if Jogo.pista == "cidade" else "corrida"
	if Jogo.pista == "cidade":
		Jogo.lugar = CidadeAberta.lugar_de(String(a.get("de", ""))); Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar})
		while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await get_tree().process_frame
		Jogo.aberta.espera()
	c = load("res://cenas/corrida.tscn").instantiate(); add_child(c); c._tc = .05; c.eu.auto = true; c.eu.hab = .97
	if Jogo.pista == "cidade":
		var w: Node = c.pista.mundo; var g := {"k": c.eu, "rota": PackedVector2Array(), "i": 0, "preso": 0.0, "espera": 99999.0, "desvio": 0.0, "pede": true, "total": 0.0}; w.vivo.gente.append(g)
		while not w.vivo.rotas.pronto: await get_tree().process_frame
		var fim: Vector2 = CidadeAberta.lugar_de(String(a.get("ate", "rua da aurora"))) - w.O; w.vivo.rotas.pede(c.eu.global_position, Vector3(fim.x, 0, fim.y), func(r): g.rota = r; g.i = 0)
		for i in int(s0 * 30.0): await get_tree().process_frame
	else:
		while c.t < 1.2: await get_tree().process_frame
		var fl := int(a.get("fila", "2")); var ps := float(a.get("passo", "5.4"))
		for i: int in c.karts.size():      # o pelotão junto, com quem se filma atrás de alguns
			var k: Kart = c.karts[(i + c.karts.find(c.eu)) % c.karts.size()]; var at := i - fl if i > fl else -i; k.posiciona((c.pista.L if c.pista.fechado else 0.0) + s0 - at * ps, [0.0, 2.3, -2.2, 1.2, -1.4, 2.6, -2.6, .6][i % 8]); k.vel = k.vmax * .82
		for i in int(float(a.get("antes", "1.0")) * 30.0): await get_tree().process_frame
	c.hud.visible = a.has("painel"); RenderingServer.render_loop_enabled = true; print("montado em ", Time.get_ticks_msec() / 1000, " s")
	for i in 8: await RenderingServer.frame_post_draw
	for i in n:
		if a.has("limpo"): for k: Kart in c.karts: k.item = ""; k.sorteio = 0.0; k.frevo = 0.0      # ninguém joga nada: só a corrida
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/q_%05d.jpg" % [pasta, i], .93)
		if i % 15 == 0: print("quadro ", i, " em ", Time.get_ticks_msec() / 1000, " s  s=", snappedf(c.eu.s, .1), " vel ", snappedf(c.eu.vel, .1))
	print("FIM"); Jogo.sai()
