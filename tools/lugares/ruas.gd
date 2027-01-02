extends SceneTree
## Ruas do jogo em volta de um ponto, em metros a partir dele (x para leste, z para o sul). Chamado por tools/17_lugares.py --ruas
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var v := Vector2(float(a[0]), float(a[1])); var r := float(a[2]); var c := Cidade.eu()
	for t: int in c.trechos_em(Rect2(v - Vector2.ONE * r, Vector2.ONE * r * 2.0)):
		var l: PackedVector2Array = c.linha(t); var s := ""
		for p in l: s += "(%.1f, %.1f) " % [p.x - v.x, p.y - v.y]
		print(c.rua(t) if c.nome_de[t] else "-", " | classe ", c.classe[t], " | ", s)
	quit()
