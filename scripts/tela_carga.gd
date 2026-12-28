extends Control
## Tela de carregamento com o traçado real da pista.
var titulo := ""; var sub := ""; var pista := ""; var progresso := 0.0
var _pts := PackedVector2Array(); var _t := 0.0
const DICAS := ["Segure Espaço numa curva para derrapar; solte quando a faísca mudar de cor.", "Acelere no segundo exato em que o 1 aparece para largar com turbo.", "Nas lombadas, aperte Espaço no ar para ganhar um empurrão.", "A sombrinha de frevo apara qualquer ataque.", "Moedas aumentam a velocidade máxima, até dez.", "Fique no vácuo do adversário da frente para embalar.", "Quem está em último tira os melhores itens."]
var _dica: String = DICAS[randi() % DICAS.size()]
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if pista != "":
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pista_%s.json" % pista))
		for i in j.x.size(): _pts.append(Vector2(j.x[i], j.z[i]))
		if j.fechado: _pts.append(_pts[0])
func _process(d: float) -> void: _t += d; queue_redraw()
func _draw() -> void:
	if size.y < 60.0: return
	draw_rect(Rect2(Vector2.ZERO, size), Visual.AZ)
	var c := size * Vector2(.70, .48)
	for i in 8: 
		var a := i * PI / 4 + _t * .15; var pl := PackedVector2Array([c])
		for k in 9: pl.append(c + Vector2.from_angle(a + k * PI / 32) * size.y * 1.6)
		draw_colored_polygon(pl, Color(1, 1, 1, .045 if i % 2 else .0))
	if _pts.size() > 2:
		var r := Rect2(_pts[0], Vector2.ZERO)
		for p in _pts: r = r.expand(p)
		var e: float = min(size.x * .46 / r.size.x, size.y * .66 / r.size.y); var q := PackedVector2Array()
		for p in _pts: q.append((p - r.get_center()) * e + c)
		draw_polyline(q, Color("#0a2a66"), 22, true); draw_polyline(q, Color(1, 1, 1, .28), 14, true)
		var n := int(clampf(progresso, .01, 1.0) * q.size()); if n > 1: draw_polyline(q.slice(0, n), Visual.AM, 14, true)
		draw_circle(q[0], 13, Visual.VM); draw_circle(q[0], 6, Color.WHITE)
	var f := Visual.fonte_titulo(); var g := Visual.fonte_texto(); var x := size.x * .06
	draw_multiline_string(f, Vector2(x, size.y * .40), titulo, HORIZONTAL_ALIGNMENT_LEFT, size.x * .42, int(size.y * .095), 3, Color.WHITE)
	draw_string(g, Vector2(x, size.y * .29), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x * .42, int(size.y * .036), Visual.AM)
	draw_multiline_string(g, Vector2(x, size.y * .80), _dica, HORIZONTAL_ALIGNMENT_LEFT, size.x * .42, int(size.y * .031), 3, Color(1, 1, 1, .9))
	draw_rect(Rect2(x, size.y * .92, size.x * .88, 8), Color(1, 1, 1, .2)); draw_rect(Rect2(x, size.y * .92, size.x * .88 * progresso, 8), Visual.AM)
