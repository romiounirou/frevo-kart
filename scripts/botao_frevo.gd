class_name BotaoFrevo extends Button
## Botão inclinado da interface, com salto ao receber o foco.
var _e := 0.0
var cor := Des.VERM
var _pronto := false
func _init(txt := "", larg := 330.0, alt := 58.0) -> void:
	text = txt; custom_minimum_size = Vector2(larg, alt); add_theme_font_size_override("font_size", 1)
	for k in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(k, StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]: add_theme_color_override(k, Color.TRANSPARENT)
	mouse_entered.connect(grab_focus)
func _process(d: float) -> void:
	var a := _e; _e = move_toward(_e, 1.0 if has_focus() else 0.0, d * 7.0); if a != _e or not _pronto: queue_redraw()
	_pronto = true
func _draw() -> void:
	var on := has_focus(); var d := size.y * Des.INC * .5; var r := Rect2(Vector2(d + 6, 5), size - Vector2(d * 2 + 12, 10)).grow(_e * 2.5)
	Des.quadro(self, r, (cor.lightened(.12) if on else Color("#2b4fae")), (Des.BRASA if on else Color("#16296b")), Des.OURO if on else Color(1, 1, 1, .75), 3.0)
	if on: Des.reticula(self, Rect2(r.position + Vector2(0, r.size.y * .4), Vector2(r.size.x, r.size.y * .6)), Color(Des.OURO, .22))
	var tam := int(size.y * .52)
	while tam > 12 and Des.larg(Des.t(), text, tam) > r.size.x - 30: tam -= 1
	Des.texto(self, Des.t(), r.get_center() + Vector2(0, tam * .34), text, tam, Color.WHITE, {al = 1, ow = 10, inc = .12})
