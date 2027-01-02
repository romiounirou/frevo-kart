extends Node
## Mundo aberto: quem para na rua não pode ficar com um carro do trânsito em cima da câmera, nem ver os carros de trás pararem uns dentro dos outros.
## Larga o kart parado na frente de um carro que vem vindo, várias vezes, e conta quanto tempo a câmera passa dentro dele e quanto tempo há carro dentro de carro.
## godot --headless --fixed-fps 60 res://testes/parado.tscn [-- --de="rua do sol;recife_antigo" --vezes=6]
const ESPERA := 9.0
var ruins := 0
func ok(n: String, v: bool, x := "") -> void: print(("ok     " if v else "FALHOU ") + n + ("  " + x if x != "" else "")); ruins += 0 if v else 1
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	Jogo.modo = "livre"; Jogo.cfg.livre = {}; Jogo.cfg.conquistas = {}
	for de: String in String(Jogo.args.get("de", "rua da aurora;avenida agamenon magalhaes;rua do sol;recife_antigo;treze_maio")).split(";"): await _lugar(de)
	print("PARADO: " + ("PASSOU" if ruins == 0 else "FALHOU %d" % ruins)); Jogo.sai(0 if ruins == 0 else 1)
func _lugar(de: String) -> void:
	var feito := de in Jogo.LIVRES; Jogo.pista = de if feito else "cidade"
	if not feito:
		Jogo.lugar = CidadeAberta.lugar_de(de); Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar})
		while not Jogo.aberta.pronto and Jogo.aberta.erro == "": await get_tree().process_frame
		Jogo.aberta.espera()
	var c: Node = load("res://cenas/corrida.tscn").instantiate(); add_child(c); c._tc = .05; var w: Mundo = c.pista.mundo; var vida: Node = c.pista.vida
	while not c.valendo: await get_tree().process_frame
	var dentro := 0; var feitas := 0; var juntos := 0; var quadros := 0; var perto := INF
	for vez in 40:
		if feitas >= int(Jogo.args.get("vezes", "6")): break
		for i in 90: await get_tree().process_frame
		var alvo := _escolhe(c, w); if alvo.is_empty(): continue
		feitas += 1; var u: Vector3 = alvo[1]; var q: Vector3 = alvo[0] + u * 24.0; q.y = w.chao(q.x, q.z); w.poe(c.eu, q, atan2(-u.x, -u.z))
		for i in int(ESPERA * 60.0):
			await get_tree().process_frame
			if i > 90 and _na_camera(vida.carros_agora, c.cam.global_position): dentro += 1
			if i > 90: quadros += 1; juntos += _juntos(vida.carros_agora, c.eu.global_position)
			for x: Array in vida.carros_agora: var b: Vector3 = c.eu.global_position - x[0]; if absf(b.dot((x[1] as Vector3).cross(Vector3.UP).normalized())) < 1.6 and b.dot(x[1]) > 0.0: perto = minf(perto, b.dot(x[1]) - float(x[2]))
	ok(de, feitas > 2 and dentro < feitas * 30 and juntos < quadros * .1, "%d vezes; câmera dentro de um carro %.1f s ao todo; o mais perto parou a %.1f m; carro dentro de carro em %.1f%% dos quadros" % [feitas, dentro / 60.0, perto, 100.0 * juntos / maxi(1, quadros)])
	c.queue_free(); for i in 3: await get_tree().process_frame
## Um carro em movimento, com rua livre 24 m à frente dele.
func _escolhe(c: Node, w: Mundo) -> Array:
	for x: Array in c.pista.vida.carros_agora:
		var q: Vector3 = x[0] + x[1] * 24.0; if float(x[4]) < 3.0 or float(x[2]) < 1.6 or w.dist(q.x, q.z) < 1.2 or w.tipo(q.x, q.z) != 0: continue
		if c.pista.vida.carros_agora.any(func(y): return y != x and (y[0] as Vector3).distance_to(q) < 20.0): continue
		return x
	return []
## Há dois carros do mesmo sentido ocupando o mesmo lugar, à vista de quem joga?
func _juntos(l: Array, o: Vector3) -> int:
	for a in l.size():
		if (l[a][0] as Vector3).distance_to(o) > 45.0: continue
		for b in a:
			var v: Vector3 = l[b][0] - l[a][0]; var u: Vector3 = l[a][1]; if u.dot(l[b][1]) > .8 and absf(v.dot(u)) < (float(l[a][2]) + float(l[b][2])) * .85 and absf(v.dot(u.cross(Vector3.UP).normalized())) < 1.1: return 1
	return 0
func _na_camera(l: Array, o: Vector3) -> bool:
	for x: Array in l:
		if x[5]: continue      # escondido: a câmera está dentro, mas não o vê
		var v: Vector3 = o - x[0]; var u: Vector3 = x[1]; var co := float(x[2]); if absf(v.dot(u)) < co + .4 and absf(v.dot(u.cross(Vector3.UP).normalized())) < 1.35 and v.y < (3.4 if co > 3.0 else 2.1): return true
	return false
