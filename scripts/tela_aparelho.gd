class_name TelaAparelho extends TelaZonas
## Resultado do teste do aparelho: uma fita por qualidade, com os quadros que ela segurou, e a que o jogo escolheu.
signal testa
var _copiou := -9.0
func _ready() -> void: super(); foco = "voltar"
func volta() -> void: voltar.emit()
func _r_b(i: int) -> Rect2: var w := (size.x - 192.0 - 28.0) / 2.0; return Rect2(92 + i * (w + 28.0), 566 + desce(), w, 62)
func zonas() -> Array: return [["voltar", _r_voltar()], ["testa", _r_b(0)], ["manda", _r_b(1)]]
func aperta(id: String, _p: Vector2) -> void:
	Som.toca("clique", .9, -5.0)
	match id:
		"voltar": voltar.emit()
		"testa": testa.emit()
		"manda": _copiou = _t; Rede.compartilha(TesteAparelho.relatorio(Jogo.medida), "Mandar o relatório")
func pinta() -> void:
	topo("Teste do aparelho"); var m: Dictionary = Jogo.medida; var y0 := 104.0 + desce(); var meta := minf(60.0, m.hz if m.hz > 20.0 else 60.0); var e: Array = m.escolha
	for i in 4:
		var x := {}; for q: Dictionary in m.linhas: if int(q.q) == i: x = q
		var on: bool = e[0] == i; var ent := Des.mola(_t * 2.6 - i * .14); var r := Rect2(96 + (3 - i) * 12.0 - (1.0 - ent) * 700.0, y0 + i * 76, size.x - 240.0, 64); var f := clampf((x.fps if x.size() else 0.0) / meta, 0.0, 1.0) * clampf(_t * 1.6 - i * .2, 0.0, 1.0)
		Des.quadro(self, r, Des.VERM.lightened(.08) if on else Color("#2b4fae"), Des.BRASA if on else Color("#16296b"), Des.OURO if on else Color(1, 1, 1, .5), 3.5 if on else 2.0); var c := r.get_center().y
		Des.texto(self, Des.t(), Vector2(r.position.x + 30, c + 11), Jogo.QUALIDADES[i], 31, Color.WHITE, {ow = 10, inc = .12})
		if x.is_empty(): Des.texto(self, Des.g(), Vector2(r.position.x + 200, c + 8), "Não precisou testar: a de baixo já pesava.", 21, Color(1, 1, 1, .7), {ow = 6}); continue
		var b := Rect2(r.position.x + 200, c - 10, 330, 20); Des.placa(self, b.grow(3), Des.TINTA); Des.placa(self, b, Color("#2b3a86")); Des.placa(self, Rect2(b.position, Vector2(maxf(4.0, b.size.x * f), b.size.y)), Des.VERDE if x.fps >= meta * .95 else Des.OURO if x.fps >= meta * .6 else Des.VERM)
		Des.texto(self, Des.t(), Vector2(b.end.x + 26, c + 10), "%d quadros" % roundi(x.fps), 27, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), Vector2(r.end.x - 30, c + 8), "%s   processador %.0f ms" % ["placa %.0f ms" % x.placa if x.placa > 0.0 else "pior %d" % roundi(x.pior), x.jogo + x.passo + x.desenho], 19, Color(1, 1, 1, .9), {al = 2, ow = 6})
	var y := y0 + 348.0; Des.letreiro(self, Vector2(size.x * .5, y), "O jogo ficou na %s" % Jogo.QUALIDADES[e[0]], 40, Color.WHITE, Des.VERM, 1, maxf(.01, Des.mola(clampf(_t * 2.0 - .8, 0.0, 1.0)))); y += 14.0
	var tx := "É a maior que este aparelho segura a %d quadros sem tropeçar. Em Opções você muda quando quiser." % roundi(meta) if e[1] == 1 and m.linhas[0].fps >= meta * .95 else "Este aparelho não chega a 60 quadros nem na Baixa. O jogo vai baixar a nitidez sozinho para ficar o mais liso possível." if e[1] == 1 else "Este aparelho não chega perto de 60 quadros. O jogo vai correr a 30, firme, que cansa menos que 40 aos trancos."
	for l in Des.linhas(Des.g(), tx, 22, size.x - 240.0): y += 28.0; Des.texto(self, Des.g(), Vector2(size.x * .5, y), l, 22, Color.WHITE, {al = 1, ow = 7})
	botao(_r_b(0), "Testar de novo", foco == "testa"); botao(_r_b(1), "Mandar o relatório", foco == "manda")
	Des.texto(self, Des.g(), Vector2(size.x * .5, 676 + desce()), "Relatório copiado. Cole numa mensagem para quem faz o jogo: só leva o modelo do aparelho e estes números." if _t - _copiou < 6.0 else "O relatório ajuda quem faz o jogo a acertar o desempenho no seu modelo.", 19, Des.OURO if _t - _copiou < 6.0 else Color(1, 1, 1, .85), {al = 1, ow = 6})
