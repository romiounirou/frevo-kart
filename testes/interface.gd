extends Node
## Percorre a interface só por teclado e depois por mouse, como uma pessoa faria, e confere onde chegou.
var ok := {}
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null; get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _q(20)
	_guarda = Jogo.cfg.duplicate(true); Jogo.cfg.carreira = {}; Jogo.cfg.kart = {}; Jogo.piloto = "passista"; Jogo.pista = "recife_antigo"; Jogo.hora = ""; Jogo.classe = 1
	await _t(KEY_ENTER); ok["modos"] = _m()._titulo_atual == "Escolha o modo"; await _t(KEY_DOWN); await _t(KEY_DOWN); await _t(KEY_UP); await _t(KEY_UP); await _t(KEY_ENTER)
	ok["motos"] = _m()._titulo_atual == "Escolha a moto" and _m()._moto != null and Jogo.modo == "rapida"; await _t(KEY_DOWN); ok["moto_escolhida"] = Jogo.classe; await _t(KEY_ENTER); ok["moto_guardada"] = _m()._moto == null
	var p: Control = _tela("TelaPilotos"); ok["pilotos"] = p != null and Jogo.modo == "rapida"; await _t(KEY_RIGHT); await _t(KEY_RIGHT); await _t(KEY_LEFT); ok["piloto"] = Jogo.piloto; await _t(KEY_ENTER); await _garagem("garagem")
	var s: Control = _tela("TelaPistas"); ok["pistas"] = s != null; await _t(KEY_RIGHT); await _t(KEY_RIGHT); ok["pista"] = s.atual(); await _t(KEY_UP); await _t(KEY_RIGHT); ok["ritmo"] = Jogo.classe; await _t(KEY_UP); await _t(KEY_RIGHT); ok["hora"] = Jogo.hora; await _t(KEY_ESCAPE); ok["volta_garagem"] = _tela("TelaGaragem") != null; await _t(KEY_ESCAPE); ok["voltou"] = _tela("TelaPilotos") != null
	# mouse: segundo cartão, clique de novo confirma
	p = _tela("TelaPilotos"); await _q(30); await _c(p._cartao(4).get_center()); await _q(30); ok["mouse_piloto"] = Jogo.piloto; await _c(p._cartao(4).get_center()); await _q(20); var g: Control = _tela("TelaGaragem"); await _c(g._r_ok().get_center()); await _q(10); s = _tela("TelaPistas"); await _q(30); await _c(s._cartao(4).get_center()); await _q(40); ok["mouse_pista"] = s.atual(); ok["cartoes_largos"] = s._cartao(7).size.x >= 100.0; for i in 3: await _puxa(Vector2(1000, 600), Vector2(80, 600))
	ok["arrastar_nao_troca"] = s.atual() == "olinda"; ok["ultimo_na_tela"] = _cabe(s._cartao(Jogo.PISTAS.size()), s); await _c(s._cartao(Jogo.PISTAS.size()).get_center()); await _q(60); ok["sorteio"] = s.ids()[s.sel]; for i in 3: await _puxa(Vector2(80, 600), Vector2(1000, 600))
	await _c(s._cartao(4).get_center()); await _q(40); await _c(s._r_correr().get_center()); await _q(5); ok["correr"] = Jogo.pista
	# a corrida substitui o menu: espera ela entrar e volta pelo caminho normal do jogo
	ok["corrida_abriu"] = await _ate("Corrida"); await _q(30); var cena := get_tree().current_scene; ok["corrida_montada"] = cena != null and cena.get_script() != null and (cena.get_script() as GDScript).can_instantiate() and cena.get("karts") != null and cena.get("karts").size() == 8; Jogo.ir_menu(); ok["voltou_ao_menu"] = await _ate("Menu"); await _espera_cortina()
	# dois jogadores
	Jogo.dois = true; _m().pilotos(); await _q(30); await _t(KEY_ENTER); await _q(20); await _t(KEY_ENTER); await _q(20); p = _tela("TelaPilotos"); ok["p1"] = _m()._p1; ok["ocupado"] = p.ocupado.keys()[0] if p and p.ocupado.size() else "sem tela"; await _t(KEY_ENTER); await _q(20); await _t(KEY_ENTER); await _q(20); ok["p2"] = Jogo.piloto2; ok["p1_ficou"] = Jogo.piloto; ok["dupla_pistas"] = _tela("TelaPistas") != null
	# carreira: abre o mapa, entra na primeira etapa, escolhe piloto e volta
	Jogo.dois = false; _m().modos(); await _q(20); for i in 10:
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and f.text == Jogo.MODOS["carreira"][0]: break
		await _t(KEY_UP)
	await _t(KEY_ENTER); await _q(20); var m: Control = _tela("TelaCarreira"); ok["carreira"] = m != null
	if m:
		ok["capitulos_na_tela"] = range(Carreira.CAPS.size()).all(func(i): return _cabe(m._r_cap(i), m)); await _c(m._r_cap(Carreira.CAPS.size() - 1).get_center()); ok["ultimo_capitulo"] = m.cap == Carreira.CAPS.size() - 1; await _c(m._r_cap(0).get_center())
		await _t(KEY_DOWN); await _t(KEY_ENTER); ok["trancada"] = _tela("TelaCarreira") != null; await _t(KEY_UP); await _t(KEY_ENTER); await _q(20); ok["etapa"] = "%s %s %d" % [Jogo.pista, Jogo.modo, Jogo.classe]; p = _tela("TelaPilotos"); p._troca(p._ids.find("capivara")); await _q(5); await _t(KEY_ENTER); await _q(10); ok["piloto_trancado"] = _tela("TelaPilotos") != null; await _t(KEY_ESCAPE); await _q(10); ok["volta_mapa"] = _tela("TelaCarreira") != null; Jogo.carreira = Vector2i(-1, -1)
	Jogo.cfg = _guarda; Jogo.salva(); _confere()
var _guarda := {}
## na garagem: olha uma peça trancada (não pode sair com ela), volta à inicial e segue
func _garagem(ch: String) -> void:
	await _q(10); var g: Control = _tela("TelaGaragem"); ok[ch] = g != null
	if g == null: return
	await _t(KEY_RIGHT); await _t(KEY_ENTER); ok["peca_trancada"] = _tela("TelaGaragem") != null; await _t(KEY_LEFT); await _t(KEY_ENTER)
const ESPERADO := {"modos": true, "pilotos": true, "garagem": true, "peca_trancada": true, "volta_garagem": true, "carreira": true, "trancada": true, "etapa": "recife_antigo rapida 0", "piloto_trancado": true, "volta_mapa": true, "motos": true, "moto_escolhida": 2, "moto_guardada": true, "piloto": "amandinha", "pistas": true, "pista": "via_mangue", "ritmo": 3, "voltou": true, "mouse_piloto": "governo", "mouse_pista": "olinda", "sorteio": "?", "correr": "olinda", "corrida_abriu": true, "corrida_montada": true, "voltou_ao_menu": true, "dupla_pistas": true, "cartoes_largos": true, "arrastar_nao_troca": true, "ultimo_na_tela": true, "capitulos_na_tela": true, "ultimo_capitulo": true}
func _confere() -> void:
	var ruim := []
	for k in ["p1", "ocupado", "p1_ficou"]:
		if str(ok.get(k)) != str(ok.get("mouse_piloto")): ruim.append("%s: veio %s, esperado o piloto já escolhido (%s)" % [k, ok.get(k), ok.get("mouse_piloto")])
	print("resultado ", ok)
	for k in ESPERADO:
		if str(ok.get(k)) != str(ESPERADO[k]): ruim.append("%s: veio %s, esperado %s" % [k, ok.get(k), ESPERADO[k]])
	if str(ok.get("p2")) == str(ok.get("p1_ficou")): ruim.append("os dois jogadores ficaram com o mesmo piloto")
	for r in ruim: print("  FALHOU ", r)
	print("INTERFACE: ", "PASSOU" if ruim.is_empty() else "FALHOU"); get_tree().quit(0 if ruim.is_empty() else 1)
func _ate(nome: String) -> bool:      # espera a cena pedida, até 90 s de relógio
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and c.scene_file_path == "res://cenas/%s.tscn" % nome.to_lower(): return true
	return false
func _espera_cortina() -> void:       # a tela de carga precisa sair da frente
	while Jogo._tela: await get_tree().process_frame
	await _q(20)
func _m() -> Node: return get_tree().current_scene
func _tela(n: String) -> Control:
	for c in _m().find_children("*", "Control", true, false):
		if c.get_script() and c.get_script().get_global_name() == n and not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion(): return c
	return null
func _q(n: int) -> void:
	for i in n: await get_tree().process_frame
func _t(k: int) -> void:
	for v in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = v; Input.parse_input_event(e); await _q(4)
	await _q(6)
func _c(p: Vector2) -> void:
	for v in [true, false]: var e := InputEventMouseButton.new(); e.position = get_tree().root.get_final_transform() * p; e.global_position = e.position; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = v; Input.parse_input_event(e); await _q(4)

func _cabe(r: Rect2, c: Control) -> bool: return Rect2(Vector2.ZERO, c.size).encloses(r)
func _puxa(a: Vector2, b: Vector2) -> void:      # arrasta com o dedo ou com o mouse
	var x := get_tree().root.get_final_transform()
	for i in 12:
		var p := a.lerp(b, clampf((i - 1) / 9.0, 0.0, 1.0)); var e: InputEventMouse = InputEventMouseButton.new() if i in [0, 11] else InputEventMouseMotion.new(); e.position = x * p; e.global_position = e.position
		if e is InputEventMouseButton: e.button_index = MOUSE_BUTTON_LEFT; e.pressed = i == 0
		else: e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e); await _q(2)
	await _q(40)
