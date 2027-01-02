extends SceneTree
## O céu não sai do lugar quando a câmera anda, e acompanha quando ela gira. É a conta que o desfoque de movimento usa onde nada grava vetor (céu, nuvens e estrelas).
##     godot --headless --script res://testes/ceu_borrao.gd
func _anda(antes: Transform3D, agora: Transform3D, uv: Vector2) -> Vector2:
	# a projeção como o motor a entrega aos efeitos: y para baixo, profundidade de 1 (perto) a 0 (longe)
	var p := Projection(Vector4(1, 0, 0, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, -.5, 0), Vector4(0, 0, .5, 1)) * Projection.create_perspective(70.0, 16.0 / 9.0, .05, 4000.0)
	var q := EfeitoDesfoque.volta(p, antes, p, agora) * Vector4(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, 1e-6, 1.0); return (Vector2(q.x, q.y) / q.w * .5 + Vector2(.5, .5) - uv) * Vector2(1280, 720)
func _init() -> void:
	var ruim := 0
	for o: Vector3 in [Vector3(20, 3, -20), Vector3(5200, 30, -8100), Vector3(-11000, 60, 9000)]:
		var a := Transform3D(Basis.from_euler(Vector3(0, .7, 0)), o)
		for uv: Vector2 in [Vector2(.5, .1), Vector2(.8, .2), Vector2(.1, .4)]:
			for v: float in [0.0, .2, .6]: if _anda(a, a.translated_local(Vector3(0, 0, -v)), uv).length() > .2: ruim += 1; print("andando ", v, " m por quadro, o céu anda ", _anda(a, a.translated_local(Vector3(0, 0, -v)), uv), " em ", uv, " a partir de ", o)
			# girar meio grau para a esquerda: o que se vê vai para a direita, e o lugar antigo fica à esquerda
			var g := _anda(a, a.rotated_local(Vector3.UP, deg_to_rad(.5)), uv); if g.x > -3.0 or g.x < -14.0 or absf(g.y) > absf(g.x): ruim += 1; print("girando meio grau, o céu anda ", g, " em ", uv)
			# levantar o nariz: o que se vê desce, e o lugar antigo fica acima
			var s := _anda(a, a.rotated_local(Vector3.RIGHT, deg_to_rad(.5)), uv); if s.y > -3.0 or s.y < -14.0: ruim += 1; print("levantando meio grau, o céu anda ", s, " em ", uv)
	print("CÉU: ", "PASSOU" if ruim == 0 else "%d erros" % ruim); quit(1 if ruim else 0)
