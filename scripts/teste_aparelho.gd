class_name TesteAparelho extends CanvasLayer
## Teste do aparelho (Opções, Vídeo): a máquina corre sozinha numa rua cheia, uns segundos em cada qualidade e sempre no mesmo trecho, e o jogo fica com a maior que o aparelho segura.
## O relatório que a pessoa pode mandar leva o modelo do aparelho e números: nenhum nome, conta ou lugar.
const RUA := "recife_antigo"; const ONDE := 600.0
var assenta := 2.5; var mede := 7.0      # segundos para a troca de qualidade se acomodar e segundos medidos
var linhas := []; var _q := 0; var _t := 0.0; var _d := PackedFloat32Array(); var _s := {}; var _corre := false; var _antes := {}; var _t0 := 0; var _abriu := 0.0; var _calor0 := -1.0; var _pl: Control; var _bt: Button
## Marca a hora em que os outros começam a trabalhar no quadro e no passo; o teste, que é o último da fila, vê quanto demorou. Os monitores do motor misturam a espera pela placa de vídeo.
class Marco extends Node:
	var q := 0; var f := 0
	func _process(_d: float) -> void: q = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void: f = Time.get_ticks_usec()
var _marco := Marco.new(); var _pq := 0; var _pf := 0; var _pn := 0
func _physics_process(_d: float) -> void: _pf += Time.get_ticks_usec() - _marco.f; _pn += 1
func _ready() -> void:
	process_priority = 4096; process_physics_priority = 4096; _marco.process_priority = -4096; _marco.process_physics_priority = -4096; add_child(_marco)
	layer = 45; process_mode = PROCESS_MODE_ALWAYS; _antes = {"cfg": Jogo.cfg.duplicate(), "pista": Jogo.pista, "modo": Jogo.modo, "dois": Jogo.dois, "hora": Jogo.hora}; Jogo.medindo = true; Jogo.args["auto"] = "1"
	Jogo.cfg.fluidez = false; Jogo.cfg.qualidade = 0; Jogo.modo = "rapida"; Jogo.pista = RUA; Jogo.dois = false; Jogo.hora = ""; Jogo.na_carreira = false; Jogo.na_rua = false; _calor0 = Jogo._le_calor(); _t0 = Time.get_ticks_msec(); Jogo.ir_corrida()
	_pl = Control.new(); _pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _pl.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pl.theme = Visual.tema(); _pl.visible = false; _pl.draw.connect(_pinta); add_child(_pl)
	_bt = BotaoFrevo.new("Cancelar", 200, 52); _bt.pressed.connect(func(): _fecha(false)); _pl.add_child(_bt); _bt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _bt.offset_left = -100; _bt.offset_right = 100; _bt.offset_top = -76; _bt.offset_bottom = -24
func _process(d: float) -> void:
	var c := get_tree().current_scene; var rua: bool = c != null and c.get("karts") != null and c.karts.size() > 1
	if not _corre:
		if not rua or is_instance_valid(Jogo._tela): return
		if not _pl.visible: _pl.visible = true; _abriu = (Time.get_ticks_msec() - _t0) / 1000.0; RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
		if c.estado in ["intro", "contagem"]: c._tc = minf(c._tc, .1)
		elif c.valendo and c.t > .5: _corre = true; _comeca(0)
		return
	if not rua or Jogo._tela != null and is_instance_valid(Jogo._tela): _fecha(false); return      # saiu pela pausa
	if get_tree().paused or d > 2.0: return      # parou ou foi para outro aplicativo
	_t += d; _pl.queue_redraw()
	if _t > assenta: _d.append(d); _pq += Time.get_ticks_usec() - _marco.q; _soma()
	else: _pq = 0; _pf = 0; _pn = 0
	if _t < assenta + mede: return
	linhas.append(_resume()); var u: Dictionary = linhas[-1]
	if _q < 3 and u.fps >= 45.0 and Jogo._le_calor() < .95: _comeca(_q + 1)
	else: _fecha(true)
func _comeca(q: int) -> void:
	var c := get_tree().current_scene; _q = q; _t = 0.0; _d.clear(); _s = {}; Jogo.cfg.qualidade = q; Jogo.troca_qualidade(); Engine.max_fps = 0
	var o: Array = c.karts.duplicate(); o.erase(c.eu); o.insert(mini(4, o.size()), c.eu)
	for i in o.size(): o[i].posiciona((c.pista.L if c.pista.J.fechado else 0.0) + ONDE - i * 6.0, [0.0, 2.3, -2.2, 1.2, .4, 2.6, -2.6, .6][i % 8]); o[i].vel = 24.0
func _soma() -> void:
	var v := get_tree().root; var id := v.get_viewport_rid(); var P := Performance
	var x := {"desenho": RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu(), "placa": RenderingServer.viewport_get_measured_render_time_gpu(id), "ch": P.get_monitor(P.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "tri": P.get_monitor(P.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6}
	for k: String in x: _s[k] = _s.get(k, 0.0) + x[k]
func _resume() -> Dictionary:
	var o := Array(_d); o.sort(); var tt := 0.0; for x: float in o: tt += x
	var r := {"q": _q, "fps": o.size() / maxf(.001, tt), "pior": 1.0 / maxf(.001, o[clampi(int(o.size() * .99), 0, o.size() - 1)]), "jogo": _pq / 1000.0 / o.size(), "passo": _pf / 1000.0 / o.size(), "passos": float(_pn) / o.size(), "mem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, "linhas": roundi(get_tree().root.size.y * get_tree().root.scaling_3d_scale)}
	for k: String in _s: r[k] = _s[k] / o.size()
	return r
## A maior qualidade que segura os 60 quadros (ou a tela, se ela for mais lenta) quase sem tropeço. Se nenhuma segura, a Baixa; e, se nem ela chega perto, 30 quadros firmes em vez de 40 aos trancos.
static func escolhe(R: Array, hz: float) -> Array:
	var meta := minf(60.0, hz if hz > 20.0 else 60.0); var q := -1
	for x: Dictionary in R: if x.fps >= meta * .95 and x.pior >= meta * .60 and x.placa <= 1000.0 / meta * .85: q = maxi(q, int(x.q))
	return [maxi(q, 0), 1 if q >= 0 or R.is_empty() or R[0].fps >= meta * .72 else 0]
func _fecha(valeu: bool) -> void:
	set_process(false); Jogo.medindo = false; Jogo.args.erase("auto"); var hz: float = Jogo._hz; Jogo.cfg = _antes.cfg
	for k in ["pista", "modo", "dois", "hora"]: Jogo.set(k, _antes[k])
	if valeu:
		var e := escolhe(linhas, hz); Jogo.cfg.qualidade = e[0]; Jogo.cfg.quadros = maxi(int(Jogo.cfg.quadros), 1) if e[1] == 1 else 0
		Jogo.medida = {"linhas": linhas, "hz": hz, "abriu": _abriu, "calor": [_calor0, Jogo._le_calor()], "escolha": e, "novo": true}
	Jogo.aplica_tela(); get_tree().paused = false; Jogo.ir_menu(); _pl.visible = false; await get_tree().create_timer(.5).timeout; queue_free()
func _pinta() -> void:
	var z := _pl.size; var r := Rect2(z.x * .5 - 250, 66, 500, 84); Des.quadro(_pl, r, Color("#2b4fae"), Color("#16296b"), Des.OURO, 3.0, true, .04)
	Des.texto(_pl, Des.t(), Vector2(z.x * .5, r.position.y + 36), "Teste do aparelho: %s" % Jogo.QUALIDADES[_q], 28, Color.WHITE, {al = 1, ow = 9, inc = .12})
	var b := Rect2(r.position.x + 34, r.position.y + 54, r.size.x - 68, 12); Des.placa(_pl, b.grow(3), Des.TINTA); var f := clampf((_q + _t / (assenta + mede)) / 4.0, .01, 1.0); Des.placa(_pl, Rect2(b.position, Vector2(b.size.x * f, b.size.y)), Des.OURO)
static func relatorio(m: Dictionary) -> String:
	var v := Engine.get_version_info(); var s := PackedStringArray(["Frevo Kart %s, teste do aparelho" % ProjectSettings.get_setting("application/config/version")])
	s.append("%s, %s %s, %d núcleos, %d MB de memória" % [OS.get_model_name(), OS.get_name(), OS.get_version(), OS.get_processor_count(), int(OS.get_memory_info().physical / 1048576)])
	s.append("%s, %s %s, tela %dx%d a %d Hz, motor %s.%s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version(), DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y, roundi(m.hz), v.major, v.minor])
	for x: Dictionary in m.linhas: s.append("%s: %.1f quadros por segundo, pior %.1f; jogo %.1f ms, passo %.1f ms (%.1f por quadro), desenho %.1f ms, placa %.1f ms; %d desenhos, %.2f mi de triângulos, %d MB de vídeo, %d linhas" % [Jogo.QUALIDADES[x.q], x.fps, x.pior, x.jogo, x.passo, x.passos, x.desenho, x.placa, x.ch, x.tri, x.mem, x.linhas])
	s.append("rua aberta em %.1f s; calor %.2f no começo e %.2f no fim; escolhida: %s" % [m.abriu, m.calor[0], m.calor[1], Jogo.QUALIDADES[m.escolha[0]]]); return "\n".join(s)
