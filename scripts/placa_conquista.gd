extends Control
## Aviso de conquista: desce do alto, brilha e sobe.
signal acabou
var id := ""; var _t := 0.0
const DURA := 4.2
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
func _process(d: float) -> void:
	_t += d / maxf(Engine.time_scale, .01); queue_redraw()
	if _t > DURA: set_process(false); acabou.emit(); queue_free()
func _draw() -> void:
	var q: Array = Conquistas.LISTA[id]; var e := Des.mola(minf(_t * 1.8, 1.0)) if _t < 1.0 else 1.0 - smoothstep(DURA - .4, DURA, _t); var w := maxf(Des.larg(Des.t(), q[0], 32), Des.larg(Des.g(), q[1], 19)) + 150.0; var r := Rect2(size.x * .5 - w * .5, 104.0 - (1.0 - e) * 220.0, w, 86)
	Des.quadro(self, r, Color("#2456c8"), Des.NOITE, Des.OURO, 4.0); medalha(self, r.position + Vector2(56, 43), 31.0, true, _t)
	Des.texto(self, Des.g(), r.position + Vector2(104, 24), "Conquista", 17, Des.OURO, {ow = 5}); Des.texto(self, Des.t(), r.position + Vector2(104, 53), q[0], 32, Color.WHITE, {ow = 9, inc = .12}); Des.texto(self, Des.g(), r.position + Vector2(98, 77), q[1], 19, Color(1, 1, 1, .92), {ow = 5})
## Medalha em forma de sombrinha de frevo: colorida quando conquistada, apagada quando falta.
static func medalha(c: CanvasItem, p: Vector2, r: float, feita: bool, t := 0.0) -> void:
	c.draw_circle(p + Vector2(2, 4), r + 4, Color(Des.TINTA, .4)); c.draw_circle(p, r + 4, Des.TINTA); c.draw_circle(p, r + 1.5, Des.OURO if feita else Color("#5a6a9c"))
	for i in 8:
		var a := i * TAU / 8.0 + t * .6; var P := PackedVector2Array([p])
		for k in 5: P.append(p + Vector2.from_angle(a + k * TAU / 32.0) * (r - 2.0))
		var cor: Color = Des.FREVO[i % 4] if feita else [Color("#2c3a6e"), Color("#36457d")][i % 2]; c.draw_colored_polygon(P, cor)
	c.draw_circle(p, r * .17, Des.TINTA); c.draw_circle(p, r * .10, Color.WHITE if feita else Color("#8492c4"))
