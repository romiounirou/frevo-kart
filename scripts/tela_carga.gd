extends Control
## Tela de carregamento: cartão-postal da pista, traçado real que se completa com o progresso e uma dica.
var titulo := ""; var sub := ""; var pista := ""; var pediu := ""; var progresso := 0.0
var etapa := ""      # Corra na sua rua: o que está sendo erguido agora
var _pts := PackedVector2Array(); var _t := 0.0; var _p := 0.0
const DICAS := ["Segure Espaço numa curva para derrapar e solte quando a faísca mudar de cor.", "Acelere no segundo exato em que o 1 aparece para largar com turbo.", "Nas lombadas, aperte Espaço no ar para ganhar um empurrão.", "A sombrinha de frevo apara qualquer ataque.", "Ao meio-dia o asfalto passa dos 50 graus: pneu quente demais escorrega.", "A sombra dos prédios refresca os pneus e o motor.", "O caldo de cana dá turbo e ainda esfria o motor.", "O toró derruba a temperatura de todo mundo, e a aderência também.", "Moedas aumentam a velocidade máxima.", "Aperte C para trocar a câmera e ver o volante de perto."]
var _dica: String = DICAS[randi() % DICAS.size()]
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if pista == "rua": for p: Vector2 in Jogo.receita.linha: _pts.append(p)
	elif pista != "":
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pista_%s.json" % pista))
		for i in j.x.size(): _pts.append(Vector2(j.x[i], j.z[i]))
		if j.fechado: _pts.append(_pts[0])
## O menu continua vivo por baixo desta tela: sem isto, um Enter ou um Voltar apertado durante a carga ainda valeria lá.
func _input(e: InputEvent) -> void: if not e is InputEventMouse: get_viewport().set_input_as_handled()
func _process(d: float) -> void: _t += d; _p = lerpf(_p, progresso, 1.0 - exp(-6.0 * d)); queue_redraw()
func _draw() -> void:
	if size.y < 60.0: return
	var z := size; var k := z.y / 720.0; draw_rect(Rect2(Vector2.ZERO, z), Des.NOITE)
	if pista == "rua" and Jogo.foto_mapa: Des.foto(self, Jogo.foto_mapa, Rect2(Vector2.ZERO, z), Color.WHITE, 0.0, 1.0 + minf(_t * .012, .10))      # o mapa em que se escolheu a rua continua no fundo
	elif pista != "": Des.foto(self, Des.postal(pista), Rect2(Vector2.ZERO, z), Color.WHITE, 0.0, 1.05 + minf(_t * .006, .08), Vector2(sin(_t * .1) * .1, 0))
	else: Des.fitas(self, z, _t, .20)
	var es := Color(Des.TINTA, .92); var li := Color(Des.TINTA, 0)
	Des.quad(self, [Vector2.ZERO, Vector2(z.x * .55, 0), Vector2(z.x * .40, z.y), Vector2(0, z.y)], [Color(es, .85), li, li, es]); Des.quad(self, [Vector2(0, z.y * .55), Vector2(z.x, z.y * .55), z, Vector2(0, z.y)], [li, li, es, es])
	var e := Des.mola(_t * 2.2); var x := 60.0 * k - (1.0 - e) * 200.0
	if sub != "": var w := Des.larg(Des.g(), sub, int(24 * k)) + 60 * k; Des.quadro(self, Rect2(x - 80 * k, z.y * .30, w + 60 * k, 42 * k), Des.BRASA, Des.VERM); Des.texto(self, Des.g(), Vector2(x, z.y * .30 + 30 * k), sub, int(24 * k), Color.WHITE, {ow = int(7 * k)})
	var tam := int(92 * k); var L := Des.linhas(Des.t(), titulo.to_upper(), tam, z.x * .62)
	for i in L.size(): Des.letreiro(self, Vector2(x, z.y * .30 + (142 + i * 98) * k), L[i], tam)
	if pediu != "": Des.texto(self, Des.t(), Vector2(x, z.y * .30 + (196 + (L.size() - 1) * 98) * k), "Pista sorteada, a pedido de " + pediu, int(32 * k), Des.OURO, {ow = int(10 * k), inc = .12})      # sala aberta a qualquer pessoa
	if etapa != "": Des.texto(self, Des.t(), Vector2(x, z.y * .30 + (196 + (L.size() - 1) * 98) * k), etapa + ".".repeat(1 + int(_t * 2.5) % 3), int(34 * k), Des.OURO, {ow = int(10 * k), inc = .12})
	if _pts.size() > 2:
		var r := Rect2(_pts[0], Vector2.ZERO)
		for p in _pts: r = r.expand(p)
		var q := PackedVector2Array(); var es2: float = minf(z.x * .20 / r.size.x, z.y * .34 / r.size.y); var c := Vector2(z.x * .86, z.y * .25)
		for p in _pts: q.append((p - r.get_center()) * es2 + c)
		draw_polyline(q, Des.TINTA, 17 * k, true); draw_polyline(q, Color(1, 1, 1, .55), 8 * k, true); var n := int(clampf(_p, .01, 1.0) * q.size())
		if n > 1: draw_polyline(q.slice(0, n), Des.OURO, 9 * k, true); Des.disco(self, q[n - 1], 11 * k, Des.TINTA); Des.disco(self, q[n - 1], 7 * k, Des.VERM)
	Des.texto(self, Des.t(), Vector2(60 * k, z.y * .845), "Dica", int(26 * k), Des.OURO, {ow = int(8 * k), inc = .12}); Des.texto(self, Des.g(), Vector2(60 * k, z.y * .89), _dica, int(24 * k), Color.WHITE, {ow = int(7 * k)})
	var b := Rect2(60 * k, z.y * .925, z.x - 120 * k, 20 * k); Des.placa(self, b.grow(6 * k), Des.TINTA); Des.placa(self, b, Color(1, 1, 1, .22)); var bw := b.size.x * clampf(_p, .01, 1.0); Des.placa(self, Rect2(b.position, Vector2(bw, b.size.y)), Des.OURO, Des.BRASA)
	Des.rosto(self, Jogo.piloto, Rect2(b.position.x + bw - 26 * k, b.position.y - 34 * k, 52 * k, 52 * k), Color.WHITE, 0.0)
