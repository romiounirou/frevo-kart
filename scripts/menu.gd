extends Control
## Menu: modos, escolha de piloto (com kart em 3D), pista, opções, ajuda, créditos e pódio da copa.
const CREDITOS := """Ruas, rios, contornos dos prédios e pontes: © colaboradores do OpenStreetMap (licença ODbL), via Overture Maps Foundation.
Relevo: AWS Terrain Tiles (Mapzen/Tilezen). Na cidade aberta e em Corra na sua rua, Copernicus WorldDEM-30 © DLR e.V. 2010-2014 e © Airbus Defence and Space GmbH 2014-2018, cedido no programa COPERNICUS pela União Europeia e pela ESA; todos os direitos reservados.
Altura dos prédios e das árvores, na cidade aberta e em Corra na sua rua: Google Open Buildings 2.5D Temporal; Meta e World Resources Institute, Canopy Height Maps v2 (ambos CC BY 4.0, adaptados).
Fotos de rua, só como referência: colaboradores do Mapillary (CC BY-SA 4.0) e do Wikimedia Commons.
Céu da noite: estrelas do catálogo do d3-celestial (© Olaf Frohn, BSD), Via Láctea de ESO/S. Brunier (CC BY 4.0, adaptada), Lua da NASA/GSFC/ASU.
Fontes: Lilita One e Barlow Semi Condensed (SIL OFL).

Quackbo é personagem original do autor do jogo, com modelo 3D feito em Gemini Nano Banana e Hyper3D. Tung Tung Tung Sahur é um meme da internet, aqui como homenagem. Vozes: sintéticas, da ElevenLabs. As do narrador, da Passista e da La Ursa foram criadas para este jogo; a do menino e parte do coro são do próprio serviço.

Os demais modelos, texturas, sons e músicas foram criados para este jogo. O traçado das ruas é real. A altura dos prédios é a do mapa quando existe; nos demais casos, e nas fachadas, é uma estimativa. Na Ladeira da Sé, as fachadas foram medidas em fotos sempre que havia foto. Os monumentos são interpretações.

Feito com Godot Engine (licença MIT)."""
## ação, teclado, teclado do jogador 2, controle
const AJUDA := [["Acelerar", "W", "↑", "RT ou A"], ["Frear e ré", "S", "↓", "LT ou B"], ["Virar", "A  D", "←  →", "Analógico esquerdo"], ["Derrapar e pular", "Espaço  Shift", ",", "RB"], ["Usar item", "E", ".", "LB ou X"], ["Golpe especial", "F", "N", "Apertar o analógico esquerdo"], ["Olhar para trás", "Q", "/", "Y"], ["Trocar a câmera", "C", "M", "Apertar o analógico direito"], ["Música e mapa, no mundo aberto", "R  M", "", "Select e direcional para baixo"], ["Falar com a sala, em rede", "G  1 a 8", "", "Direcional para baixo"], ["Pausa", "Esc", "Esc", "Start"]]
var _pag: Control
var _t := 0.0
var _prato: Node3D
var _vp: SubViewport
var _kart: Node3D
var _voltar := Callable()
var _pr := 1.0                  # os karts olham para -z: meia volta os põe de frente
var _fundo := "frevo"            # frevo (fitas) ou foto (cartões-postais passando)
var _corte: Control; var _tc := 1.0

func _ready() -> void:
	if Jogo.falta_montar(): Jogo.monta_shaders.call_deferred(); return
	if not Jogo.cfg.viu_abertura and Jogo.args.is_empty() and DisplayServer.get_name() != "headless": Jogo.cfg.viu_abertura = true; Jogo.salva(); Jogo.ir_abertura.call_deferred(); return      # primeira vez: a abertura vem antes do menu. Marca antes de tocar: se o aparelho não aguentar, na próxima abre direto no menu
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Visual.tema()
	RenderingServer.global_shader_parameter_set("noite", 0.0); RenderingServer.global_shader_parameter_set("molhado", 0.0)
	_cria_vitrine(); Som.musica("menu"); _corte = Control.new(); _corte.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _corte.mouse_filter = MOUSE_FILTER_IGNORE; _corte.z_index = 50; _corte.draw.connect(_des_corte); add_child(_corte)
	Rede.entrou.connect(sala); Rede.caiu.connect(_rede_caiu)
	if Jogo.args.has("podio"): Jogo.args.erase("podio"); podio()
	elif Jogo.args.has("tela"): call(Jogo.args.tela)
	elif Rede.ativa(): sala()
	elif Rede.ultimo != "": rede()
	elif Jogo.medida.get("novo", false): aparelho()
	elif Jogo.carreira.x >= 0 and Jogo.na_carreira: Jogo.na_carreira = false; carreira()
	elif Jogo.no_mapa: Jogo.no_mapa = false; ruas()
	else: inicio()
	if Jogo.args.has("fotomenu"): _foto()
func _foto() -> void:
	for i in 40: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Jogo.args.fotomenu); Jogo.sai()
func _process(d: float) -> void:
	_t += d; queue_redraw(); if _vitrine and _vp.get_parent().visible: _traz_karts()
	if _tc < 1.0: _tc = minf(1.0, _tc + d * 2.6); _corte.queue_redraw()
	for g: Gesto in _gestos: g.anima(d)
	_tg = maxf(0.0, _tg - d); if _gestos.size() == 1: _gestos[0].quer = _tg > 0.0
	if _dizer != "": _t_dizer -= d; if _t_dizer <= 0.0: Som.narra("piloto_" + _dizer, 3); _dizer = ""      # só o piloto em que a escolha parou: passar depressa por eles não vira uma fila de falas
	if _prato: _prato.rotation.y = .62 + sin(_t * .5) * .75 + PI * _pr
var _dizer := ""; var _t_dizer := 0.0
## Modo secreto: sete toques seguidos no nome do jogo abrem a senha.
var _no_titulo := false; var _toques := 0; var _toque_t := -9.0; var senha: Senha = null
func _segredo(p: Vector2) -> void:
	if not _no_titulo or senha != null or not Senha.NOME.has_point(p): _toques = 0; return
	_toques = _toques + 1 if _t - _toque_t < Senha.JANELA else 1; _toque_t = _t
	if _toques < Senha.TOQUES: return
	_toques = 0; Som.toca("item", 1.2, -6.0); senha = Senha.new(); add_child(senha); senha.entrou.connect(func(): preload("res://scripts/inspecao.gd").entra()); senha.saiu.connect(func(): senha = null)
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _segredo(e.position)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _voltar.is_valid(): Som.toca("clique", .8, -6.0); _voltar.call()
func _draw() -> void:
	var z := size; draw_rect(Rect2(Vector2.ZERO, z), Des.NOITE)
	if _fundo == "foto":
		var n := Jogo.PISTAS.size(); var c := 6.5; var k := int(_t / c) % n; var f := fmod(_t, c)
		for q in ([[posmod(k - 1, n), f + c, 1.0]] if f < .8 and _t > c else []) + [[k, f, clampf(f / .8, 0, 1) if _t > c else 1.0]]: Des.foto(self, Des.postal(Jogo.PISTAS[q[0]]), Rect2(Vector2.ZERO, z), Color(1, 1, 1, q[2]), 0.0, 1.04 + q[1] * .010, Vector2(sin(q[0] * 2.0) * .2, 0))
		var T := Des.TINTA; var li := Color(T, 0); Des.quad(self, [Vector2.ZERO, Vector2(z.x * .62, 0), Vector2(z.x * .40, z.y), Vector2(0, z.y)], [Color(T, .80), li, li, Color(T, .88)]); Des.quad(self, [Vector2(0, z.y * .7), Vector2(z.x, z.y * .7), z, Vector2(0, z.y)], [li, li, Color(T, .75), Color(T, .75)])
	else:
		Des.quad(self, [Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)], [Color("#2b6be0"), Color("#1a4fc0"), Color("#0f1f57"), Color("#17307f")]); Des.fitas(self, z, _t, .16); var c := z * Vector2(.70, .52)
		for i in 10:
			var a := i * TAU / 10 + _t * .10; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * z.length(), c + Vector2.from_angle(a + TAU / 20) * z.length()]), Color(1, 1, 1, .05))
	if _pag and not _pag.get_child_count() == 0 and not _fundo == "foto": Des.bandeirolas(self, z, _t)
## Corte de fitas coloridas na troca de página.
func _des_corte() -> void:
	if _tc >= 1.0: return
	var z := size; var w := z.x + z.y * .6
	for i in 4: var f := clampf(_tc * 1.35 - i * .09, 0, 1); var a := lerpf(-w * .2, w * 1.15, ease(f, .7)); var l := w * .30 * sin(f * PI); Des.placa(_corte, Rect2(a - l - z.y * .2, -10, l, z.y + 20), Des.FREVO[i], Des.FREVO[i].darkened(.15), .5)

# ------------------------------------------------------------------ peças
## lado: afasta o kart para a direita, quando a página usa mais espaço à esquerda ou embaixo
func _vitrine_visivel(v: bool, lado := false) -> void:
	_vp.get_parent().visible = v; var c: Camera3D = _vp.get_child(0); c.h_offset = -1.05 if lado else 0.0; c.v_offset = -.35 if lado else 0.0; c.fov = 40.0 if lado else 34.0
func _cria_vitrine() -> void:
	var sc := SubViewportContainer.new(); sc.stretch = true; add_child(sc); sc.anchor_left = .40; sc.anchor_right = 1.0; sc.anchor_top = .02; sc.anchor_bottom = .98; sc.mouse_filter = MOUSE_FILTER_IGNORE
	_vp = SubViewport.new(); _vp.transparent_bg = true; _vp.own_world_3d = true; sc.add_child(_vp); var fraco: bool = not Jogo.avancado(); _vp.msaa_3d = Viewport.MSAA_2X if fraco else Viewport.MSAA_4X; _vp.scaling_3d_scale = [.62, .8, 1.0, 1.0][int(Jogo.cfg.qualidade)] if fraco else 1.0
	var cam := Camera3D.new(); cam.fov = 34; _vp.add_child(cam); cam.position = Vector3(0, 2.2, 6.4); cam.look_at_from_position(cam.position, Vector3(0, .72, 0))
	var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-.85, .7, 0); sol.light_energy = 1.05; sol.light_color = Color(1, .95, .85); sol.shadow_enabled = not fraco or int(Jogo.cfg.qualidade) > 0; sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sol.directional_shadow_max_distance = 12.0; _vp.add_child(sol)
	var contra := DirectionalLight3D.new(); contra.rotation = Vector3(-.4, 3.6, 0); contra.light_energy = .8; contra.light_color = Color(.6, .8, 1); _vp.add_child(contra)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.86, .91, 1); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0
	var sk := ProceduralSkyMaterial.new(); sk.sky_top_color = Color(.2, .45, .9); sk.sky_horizon_color = Color(.95, .95, .9); sk.ground_horizon_color = Color(.8, .7, .5); var ceu := Sky.new(); ceu.sky_material = sk; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var w := WorldEnvironment.new(); w.environment = e; _vp.add_child(w)
	_prato = Node3D.new(); _vp.add_child(_prato)
	var b := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.75; cm.bottom_radius = 1.9; cm.height = .22; cm.radial_segments = 64; b.mesh = cm; b.position.y = -.11
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#17307f"); mt.roughness = .32; mt.metallic = .25; b.material_override = mt; _prato.add_child(b)
	for q in [[1.80, .05, Color("#ffd21a"), -.02], [1.62, .02, Color("#e4262c"), .005], [1.50, .02, Color("#234bb8"), .012]]: var an := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = q[0]; c2.bottom_radius = q[0]; c2.height = q[1]; c2.radial_segments = 64; an.mesh = c2; an.position.y = q[3] - q[1] * .5; var m2 := StandardMaterial3D.new(); m2.albedo_color = q[2]; m2.roughness = .4; an.material_override = m2; _prato.add_child(an)
	_poe_kart(Jogo.piloto); _vitrine = true; _falta = Jogo.PILOTOS.keys() if Jogo.avancado() else []; _falta.erase(Jogo.piloto)
var _vitrine := false
var _gestos: Array[Gesto] = []; var _tg := 0.0      # comemorações na vitrine e no pódio
## Os karts chegam do disco em segundo plano, um por vez, e ficam prontos e escondidos: trocar de piloto é só mostrar outro.
var _karts := {}; var _pede := ""; var _vem := ""; var _falta: Array = []
func _arq_kart(id: String) -> String: return "res://modelos/kart_%s.glb" % id
func _monta_kart(id: String) -> void:
	if _karts.has(id): return
	var k: Node3D = (load(_arq_kart(id)) as PackedScene).instantiate(); Visual.veste(k); _prato.add_child(k); k.scale = Vector3.ONE * 1.12; k.visible = false; _karts[id] = [k, Gesto.new(k, id)]
func _poe_kart(id: String) -> void:
	_pede = id
	if not _karts.has(id):
		if _kart == null: _monta_kart(id)
		else: _falta.erase(id); _falta.push_front(id); return      # continua o anterior até este chegar
	_troca_kart()
func _troca_kart() -> void:
	if _kart and _kart != _karts[_pede][0]: _kart.visible = false; for g in _gestos: g.festa = 0.0
	_kart = _karts[_pede][0]; _kart.visible = true; _gestos = [_karts[_pede][1]]; _veste_kart()
## o kart da vitrine leva as peças escolhidas por quem está montando
var _conf = null
func _veste_kart() -> void:
	if _kart: Garagem.monta(_kart, _kart_id(), _conf if _conf != null else Jogo.cfg.kart)
func _kart_id() -> String:
	for k in _karts: if _karts[k][0] == _kart: return k
	return Jogo.piloto
func _traz_karts() -> void:
	if _vem != "":
		var e := ResourceLoader.load_threaded_get_status(_arq_kart(_vem))
		if e == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		_monta_kart(_vem); var id := _vem; _vem = ""
		if not Jogo.avancado() and _karts.size() > 8:      # no celular a vitrine não guarda todo mundo: sai o mais longe na fila
			var l: Array = Jogo.PILOTOS.keys(); var eu := l.find(_pede); var longe := ""; var dm := -1
			for k: String in _karts: var ds := absi(l.find(k) - eu); if ds > dm and _karts[k][0] != _kart and k != id: dm = ds; longe = k
			if longe != "": (_karts[longe][0] as Node3D).queue_free(); _karts.erase(longe)
		if id == _pede and (_kart != _karts[id][0]): _troca_kart()
		return
	if _falta.is_empty(): return
	_vem = _falta.pop_front()
	if _karts.has(_vem): _vem = ""; return
	ResourceLoader.load_threaded_request(_arq_kart(_vem))
func _limpa(volta := Callable()) -> Control:
	if _pag: _pag.queue_free()
	_guarda_moto()
	_voltar = volta; _pag = Control.new(); _pag.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _pag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_pag); _fundo = "frevo"; _tc = 0.0; _no_titulo = false; return _pag
func _poe(c: Control, r: Rect2, ax := 0.0, ay := 0.0) -> Control:
	_pag.add_child(c); c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y; return c
func _botao(txt: String, f: Callable, larg := 340.0, alt := 58.0) -> BotaoFrevo:
	var b := BotaoFrevo.new(txt, larg, alt); b.focus_entered.connect(func(): if b._pronto: Som.toca("clique", 1.4, -14.0)); b.pressed.connect(func():
		Som.toca("clique", 1.0, -6.0)
		f.call()); return b
var _titulo_atual := ""
func _titulo(txt: String) -> void:
	_titulo_atual = txt
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; _poe(c, Rect2(0, 0, 10, 10)); c.draw.connect(func(): Des.letreiro(c, Vector2(196, 62), txt, 46, Color.WHITE, Des.AZUL))
func _botao_voltar(f: Callable) -> Button: return _poe(_botao("‹ Voltar", f, 164, 54), Rect2(18, 16, 164, 54)) as Button
func _coluna(x: float, y: float, larg: float, sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); _poe(v, Rect2(x, y, larg, 10)); return v
## Botões entram deslizando, um atrás do outro.
func _desliza(l: Array) -> void:
	for i in l.size(): var b: Control = l[i]; b.modulate.a = 0.0; var tw := b.create_tween(); tw.tween_interval(.05 + i * .045); tw.tween_property(b, "modulate:a", 1.0, .16)
func _quadro_pag(r: Rect2, ax := 0.0) -> void:
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; _poe(c, r, ax); c.draw.connect(func(): Des.quadro(c, Rect2(Vector2.ZERO, c.size), Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .045))

# ------------------------------------------------------------------ páginas
func inicio() -> void:
	if _prato == null: get_tree().change_scene_to_file("res://cenas/menu.tscn"); return      # volta do pódio
	_limpa(); _fundo = "foto"; _no_titulo = true; _vitrine_visivel(true); _poe_kart(Jogo.piloto)
	var lg := Control.new(); lg.mouse_filter = MOUSE_FILTER_IGNORE; _poe(lg, Rect2(0, 0, 640, 300)); lg.draw.connect(_des_logo.bind(lg)); var tw := lg.create_tween().set_loops(); tw.tween_callback(lg.queue_redraw); tw.tween_interval(.016)
	var v := _coluna(50, 300, 380, 6); var p := _botao("Jogar", func():
		Jogo.dois = false
		modos(), 390, 78)
	v.add_child(p); v.add_child(_botao("Dois jogadores", func():
		Jogo.dois = true
		modos(), 390, 62))
	if not OS.has_feature("web"): v.add_child(_botao("Jogar em rede", rede, 390, 62))
	var h0 := HBoxContainer.new(); h0.add_theme_constant_override("separation", 2); v.add_child(h0); h0.add_child(_botao("Opções", opcoes, 194, 56)); h0.add_child(_botao("Conquistas", conquistas, 194, 56))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 2); v.add_child(h); h.add_child(_botao("Controles", ajuda, 194, 54)); h.add_child(_botao("Créditos", creditos, 194, 54))
	if not OS.has_feature("web"): v.add_child(_botao("Sair", Jogo.sai, 194, 50))
	_desliza(v.get_children()); p.grab_focus()
	var ro := Control.new(); ro.mouse_filter = MOUSE_FILTER_IGNORE; _poe(ro, Rect2(0, 0, 10, 10), 1, 1); ro.draw.connect(func():
		var c: float = 6.5; var id: String = Jogo.PISTAS[int(_t / c) % Jogo.PISTAS.size()]; Des.texto(ro, Des.t(), Vector2(-36, -44), Jogo.INFO[id][0], 26, Color.WHITE, {al = 2, ow = 9, inc = .12}); Des.texto(ro, Des.g(), Vector2(-36, -20), Jogo.INFO[id][1], 18, Des.OURO, {al = 2, ow = 6})); var t2 := ro.create_tween().set_loops(); t2.tween_callback(ro.queue_redraw); t2.tween_interval(.25)
func _des_logo(c: Control) -> void: Des.logo(c, _t)

const MODO_FOTO := {"carreira": "jaqueira", "rapida": "recife_antigo", "rua": "rua", "copa": "travessia", "tempo": "via_mangue", "eliminacao": "pontes", "batalha": "olinda", "moedas": "boa_viagem", "passeio": "recife_antigo", "livre": "treze_maio"}
const MODO_TX := {
	"carreira": "Dez capítulos do sábado de Zé Pereira à Quarta-feira ingrata. Junte estrelas, vença os duelos e libere pilotos e peças para montar o seu kart.",
	"rapida": "Uma pista, oito karts e todos os itens liberados. Largada, derrapagem e bagunça.",
	"rua": "Ache a sua rua no mapa do Recife ou de Olinda e toque nela. O jogo ergue o lugar na hora, com os prédios e as árvores onde eles ficam de verdade, e a corrida é ali.",
	"copa": "São quatro copas: Pernambuco, Bairros, Reta Grande e Coração do Recife. Cada chegada vale pontos e quem somar mais sobe no lugar mais alto do pódio.",
	"tempo": "Só você, três caldos de cana e o fantasma do seu recorde.",
	"eliminacao": "A cada 20 segundos quem estiver em último sai da rua. Vence quem sobrar.",
	"batalha": "Três balões por kart. Acerte os outros, proteja os seus e seja o último de pé.",
	"moedas": "Dois minutos para juntar mais moedas do que todo mundo. Bateu, perdeu algumas.",
	"passeio": "Sem rivais e sem pressa. Visite os pontos famosos do circuito e veja a cidade.",
	"livre": "As contenções saem e a cidade inteira é sua: 126 bairros do Recife e de Olinda, entregas, rachas e 58 lugares famosos. No Recife Antigo e no Parque 13 de Maio há também rampas e sombrinhas escondidas.",
}
func modos() -> void:
	_limpa(inicio); _vitrine_visivel(false); _titulo("Dois jogadores" if Jogo.dois else "Escolha o modo"); var l: Array = Jogo.MODOS_DUPLA if Jogo.dois else Jogo.MODOS.keys(); var alt := 51.0 if l.size() > 9 else 57.0 if l.size() > 8 else 65.0 if l.size() > 5 else 96.0; var foco: Button
	var est := {id = "carreira" if Jogo.carreira.x >= 0 and not Jogo.dois else "rua" if Jogo.na_rua else Jogo.modo if Jogo.modo in l else l[0], t = 0.0}; var pn := Control.new(); pn.mouse_filter = MOUSE_FILTER_IGNORE; _pag.add_child(pn); pn.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var bs := []
	for i in l.size():
		var id: String = l[i]; var b := _botao(Jogo.MODOS[id][0], func():
			Jogo.carreira = Vector2i(-1, -1); _quem = 0; Jogo.na_rua = id == "rua"
			if id == "carreira": carreira(); return
			if id == "livre" and not Carreira.mundo(): Som.toca("clique", .6, -4.0); return
			if Jogo.na_rua: Jogo.modo = Jogo.modo if Jogo.modo in TelaRua.MODOS and not Jogo.dois else "rapida"; pilotos(); return      # a moto, o modo e a hora se escolhem no próprio mapa
			if Jogo.pista == "rua" or Jogo.pista == "cidade" and id != "livre": Jogo.pista = Jogo.PISTAS[0]
			Jogo.modo = id
			(pilotos if id == "passeio" else motos).call(), 430, alt)
		_poe(b, Rect2(34 + (l.size() - 1 - i) * alt * Des.INC, 106 + i * (alt + 6), 430, alt)); b.focus_entered.connect(func(): est.id = id; est.t = _t); bs.append(b)
		if id == est.id: foco = b
	pn.draw.connect(func():
		var z := pn.size; var id: String = est.id; var e := Des.mola((_t - est.t) * 3.0); var r := Rect2(620 + (1.0 - e) * 70.0, 120, z.x - 620 - 92, 380); Des.quadro(pn, r, Des.AZUL, Des.NOITE, Color.WHITE, 5.0)
		if id == "copa":
			var n := Jogo.PISTAS.size(); var w := r.size.x / n
			for i in n: Des.foto(pn, Des.postal(Jogo.PISTAS[i]), Rect2(r.position.x + i * w, r.position.y, w - 4, r.size.y), Color.WHITE, Des.INC, 1.0 + .03 * sin(_t + i))
		else: Des.foto(pn, Des.postal(MODO_FOTO[id]), r, Color.WHITE, Des.INC, 1.08 + .05 * sin(_t * .3))
		_des_emblema(pn, id, Vector2(r.end.x - 92, r.position.y + 92))
		Des.letreiro(pn, Vector2(r.position.x + 8, r.end.y + 8), Jogo.MODOS[id][0], 66); var y := r.end.y + 34
		var tx: String = MODO_TX[id]
		if id == "livre" and not Carreira.mundo(): Des.placa(pn, r, Color(Des.TINTA, .55)); _des_cadeado(pn, r.get_center()); tx = "Vença o duelo do capítulo %d da carreira, %s, para tirar as contenções da cidade." % [Carreira.CAP_LIVRE + 1, Carreira.CAPS[Carreira.CAP_LIVRE].nome]
		for s in Des.linhas(Des.g(), tx, 24, r.size.x - 40): y += 31; Des.texto(pn, Des.g(), Vector2(r.position.x - 26, y), s, 24, Color.WHITE, {ow = 8}))
	var tw := pn.create_tween().set_loops(); tw.tween_callback(pn.queue_redraw); tw.tween_interval(.016)
	_botao_voltar(inicio); _desliza(bs); (foco if foco else bs[0]).grab_focus()
func _des_cadeado(c: Control, p: Vector2) -> void:
	Des.disco(c, p, 62, Color(Des.TINTA, .8)); c.draw_arc(p + Vector2(0, -12), 20, PI, TAU, 24, Des.OURO, 9.0, true); c.draw_rect(Rect2(p + Vector2(-30, -10), Vector2(60, 42)), Des.OURO); Des.disco(c, p + Vector2(0, 7), 6.5, Des.TINTA); c.draw_rect(Rect2(p + Vector2(-2.5, 8), Vector2(5, 14)), Des.TINTA)
## Mundo aberto: a cidade inteira ou um dos dois bairros feitos à mão, e o que já se achou em cada um.
func bairros() -> void:
	_quem = 0; _limpa(garagem); _vitrine_visivel(false); _titulo("Por onde começar?"); var bs := []; var ids := ["cidade"]; ids.append_array(Jogo.LIVRES.filter(func(q): return q != "cidade"))
	for i in ids.size():
		var id: String = ids[i]; var gr := i == 0; var r := Rect2(92, 104, 560, 372) if gr else Rect2(716, 104 + (i - 1) * 284, 472, 160); var ir := (func(): saida()) if gr else (func(): Jogo.hora = ""; Jogo.pista = id; Jogo.ir_corrida())
		var b := _botao({"recife_antigo": "Recife Antigo"}.get(id, Jogo.info(id)[0]), ir, r.size.x, 72 if gr else 54); _poe(b, Rect2(r.position.x, r.end.y + (16 if gr else 8), r.size.x, 72 if gr else 54)); bs.append(b); var g := Mundo.guardado(id)
		var pn := Control.new(); pn.mouse_filter = MOUSE_FILTER_IGNORE; _poe(pn, Rect2(r.position + Vector2(14, 0), r.size - Vector2(28, 0))); pn.draw.connect(func():
			var on := b.has_focus(); Des.quadro(pn, Rect2(Vector2.ZERO, pn.size), Des.AZUL, Des.NOITE, Des.OURO if on else Color.WHITE, 5.0 if on else 3.0); Des.foto(pn, Des.postal(id), Rect2(Vector2.ZERO, pn.size), Color.WHITE, Des.INC, 1.06 + (.05 * sin(_t * .4) if on else 0.0)))
		var l := ["%d%% do bairro     Sombrinhas %d de 20     Entregas %d" % [Mundo.porcento(id), g.sombrinhas.size(), int(g.entregas)]]
		if gr: var k := Mundo.contas(id); l = ["%d%% da cidade     Bairros %d de %d" % [Mundo.porcento(id), k[0][1], k[0][2]], "Lugares famosos %d de %d     Entregas %d     Rachas %d" % [k[1][1], k[1][2], int(g.entregas), int(g.rachas)]]
		var tx := Control.new(); tx.mouse_filter = MOUSE_FILTER_IGNORE; _poe(tx, Rect2(r.position.x, r.end.y + (94 if gr else 64), r.size.x, 64)); tx.draw.connect(func():
			for n in l.size(): Des.texto(tx, Des.g(), Vector2(tx.size.x * .5, 26 + n * 30), l[n], (23 if gr else 19) if n == 0 else 20, Color.WHITE if n == 0 else Des.OURO, {al = 1, ow = 7}))
	var tw := _pag.create_tween().set_loops(); tw.tween_callback(func(): for c in _pag.get_children(): if c is Control: c.queue_redraw()); tw.tween_interval(.05)
	_botao_voltar(garagem); _desliza(bs); bs[maxi(0, ids.find(Jogo.pista))].grab_focus()
## De onde sair na cidade inteira: um lugar pronto, o último ponto ou qualquer rua do mapa.
func saida() -> void:
	_limpa(); _vitrine_visivel(false); _fundo = "nada"; var s := TelaSaida.new(); s.fechou.connect(bairros); s.sai.connect(func(): Jogo.hora = ""; Jogo.pista = "cidade"; Jogo.ir_corrida()); _pag.add_child(s)
func conquistas() -> void:
	_limpa(inicio); _vitrine_visivel(false); _fundo = "nada"; var s := TelaConquistas.new(); s.voltar.connect(inicio); _pag.add_child(s)
## A cilindrada: quatro motos no lugar da dificuldade. Cada uma muda a velocidade da prova e o quanto os rivais apertam.
var _motos := {}; var _moto: Node3D
func _poe_moto(i: int) -> void:
	if not _motos.has(i): var m: Node3D = (load("res://modelos/moto_%s.glb" % ["50", "100", "150", "300"][i]) as PackedScene).instantiate(); Visual.veste(m); _prato.add_child(m); m.scale = Vector3.ONE * 1.5; _motos[i] = m
	if _kart: _kart.visible = false
	for q in _motos: _motos[q].visible = q == i
	if _moto != _motos[i]: _moto = _motos[i]; _prato.scale = Vector3.ONE * .82; create_tween().tween_property(_prato, "scale", Vector3.ONE, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _guarda_moto() -> void:
	if _moto == null: return
	for q in _motos: _motos[q].visible = false
	_moto = null
	if _kart: _kart.visible = true
func motos() -> void:
	_limpa(modos); _vitrine_visivel(true); var cam: Camera3D = _vp.get_child(0); cam.v_offset = -.30; cam.h_offset = -.10; _titulo("Escolha a moto"); var bs := []; var est := {t = _t}; var pn := Control.new(); pn.mouse_filter = MOUSE_FILTER_IGNORE; _pag.add_child(pn); pn.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var alt := 92.0
	for i in 4:
		var b := _botao(Jogo.CLASSES[i], func(): Jogo.classe = i; _quem = 0; pilotos(), 470, alt); _poe(b, Rect2(34 + (3 - i) * alt * Des.INC, 122 + i * (alt + 12), 470, alt)); bs.append(b)
		b.focus_entered.connect(func(): Jogo.classe = i; est.t = _t; _poe_moto(i))
	pn.draw.connect(func():
		var z := pn.size; var i: int = Jogo.classe; var e := Des.mola((_t - est.t) * 3.0)
		for k in 4:
			var r: Rect2 = bs[k].get_rect(); var p := Vector2(r.end.x + 46, r.get_center().y); var eu: bool = k == i; Des.disco(pn, p + Vector2(3, 5), 41, Color(Des.TINTA, .4)); Des.disco(pn, p, 40, Des.TINTA); Des.disco(pn, p, 36, [Color("#12b5a6"), Des.VERM, Des.AZUL, Color("#f07a1a")][k] if eu else Color("#2b4fae")); var cc: PackedStringArray = Jogo.CLASSES_CC[k].split(" "); Des.texto(pn, Des.t(), p + Vector2(0, 9), cc[0], 34 if eu else 30, Color.WHITE, {al = 1, ow = 9}); Des.texto(pn, Des.g(), p + Vector2(0, 27), cc[1], 17, Color.WHITE, {al = 1, ow = 6})
		var q := Rect2(z.x - 600 + (1.0 - e) * 60.0, z.y - 172, 560, 128); Des.quadro(pn, q, Des.AZUL, Des.NOITE, Color.WHITE, 4.0); var y := q.position.y + 34
		for s in Des.linhas(Des.g(), Jogo.CLASSES_TX[i], 22, 500): Des.texto(pn, Des.g(), Vector2(q.position.x + 30, y), s, 22, Color.WHITE, {ow = 7}); y += 28
		for j in 2:
			var x := q.position.x + 18 + j * 268; var yb := q.end.y - 24; Des.texto(pn, Des.g(), Vector2(x, yb + 7), ["Velocidade", "Rivais"][j], 19, Des.OURO, {ow = 6})
			for k in 4: var c := Rect2(x + (106 if j == 0 else 66) + k * 34, yb - 9, 30, 17); pn.draw_rect(c.grow(2), Des.TINTA); pn.draw_rect(c, ([Des.VERDE, Des.OURO, Color("#f07a1a"), Des.VERM][k]) if k <= i else Color(1, 1, 1, .16)))
	var tw := pn.create_tween().set_loops(); tw.tween_callback(pn.queue_redraw); tw.tween_interval(.016)
	_botao_voltar(modos); _desliza(bs); bs[Jogo.classe].grab_focus()
## Emblema redondo de cada modo, desenhado na hora.
func _des_emblema(c: Control, id: String, p: Vector2) -> void:
	var T := Des.TINTA; Des.disco(c, p + Vector2(4, 6), 66, Color(T, .4)); Des.disco(c, p, 64, T); Des.disco(c, p, 58, Color.WHITE); Des.disco(c, p, 51, {"carreira": Color("#c2185b"), "rapida": Des.VERM, "rua": Color("#1f9d55"), "copa": Des.AZUL, "tempo": Des.VERDE, "eliminacao": Color("#7a1fa3"), "batalha": Des.BRASA, "moedas": Color("#0c8f8f"), "passeio": Color("#2f86d6"), "livre": Color("#ff4fa0")}[id])
	match id:
		"carreira": TelaCarreira.estrela(c, p, 38, true)
		"rua":      # o alfinete do mapa, com uma casa dentro
			var o := p + Vector2(0, -10 - absf(sin(_t * 2.4)) * 4.0); Des.disco(c, p + Vector2(0, 34), 9.0, Color(T, .45))
			for q in [[4.0, T], [0.0, Des.VERM]]: var g: float = q[0]; c.draw_colored_polygon(PackedVector2Array([o + Vector2(-20 - g, 12), o + Vector2(20 + g, 12), o + Vector2(0, 42 + g * 1.6)]), q[1]); Des.disco(c, o, 25.0 + g, q[1])
			c.draw_rect(Rect2(o + Vector2(-10, -3), Vector2(20, 14)), Color.WHITE); Des.tri(c, PackedVector2Array([o + Vector2(-15, -2), o + Vector2(15, -2), o + Vector2(0, -16)]), Color.WHITE); c.draw_rect(Rect2(o + Vector2(-3, 2), Vector2(6, 9)), Des.VERM)
		"rapida":
			c.draw_line(p + Vector2(-22, -30), p + Vector2(-22, 34), Color.WHITE, 6)
			for i in 12: c.draw_rect(Rect2(p + Vector2(-18 + (i % 4) * 12, -30 + (i / 4) * 12), Vector2(12, 12)), T if (i % 4 + i / 4) % 2 == 0 else Color.WHITE)
		"copa": c.draw_colored_polygon(PackedVector2Array([p + Vector2(-22, -28), p + Vector2(22, -28), p + Vector2(16, 4), p + Vector2(5, 12), p + Vector2(5, 22), p + Vector2(16, 30), p + Vector2(-16, 30), p + Vector2(-5, 22), p + Vector2(-5, 12), p + Vector2(-16, 4)]), Des.OURO); c.draw_arc(p + Vector2(-22, -14), 10, PI * .5, PI * 1.5, 12, Des.OURO, 5, true); c.draw_arc(p + Vector2(22, -14), 10, -PI * .5, PI * .5, 12, Des.OURO, 5, true)
		"tempo": Des.disco(c, p + Vector2(0, 3), 31, Color.WHITE); c.draw_rect(Rect2(p + Vector2(-5, -40), Vector2(10, 10)), Color.WHITE); c.draw_line(p + Vector2(0, 3), p + Vector2(0, 3) + Vector2.from_angle(_t * 2.0) * 24, Des.VERM, 5, true); Des.disco(c, p + Vector2(0, 3), 4.5, T)
		"eliminacao": Des.texto(c, Des.t(), p + Vector2(0, 21), str(20 - int(_t * 2.0) % 20), 58, Color.WHITE, {al = 1, ow = 12})
		"batalha":
			for q in [[Vector2(-20, -6), Des.OURO], [Vector2(20, -6), Des.AZUL], [Vector2(0, -16), Des.VERM]]: var b: Vector2 = p + q[0] + Vector2(0, sin(_t * 2.0 + q[0].x) * 2.0); c.draw_line(b, p + Vector2(0, 38), Color.WHITE, 2, true); Des.disco(c, b, 18, T); Des.disco(c, b, 15.5, q[1]); Des.disco(c, b + Vector2(-5, -6), 3.6, Color(1, 1, 1, .7))
		"moedas":
			for i in 3: var b := p + Vector2(-14 + i * 14, 14 - i * 13); Des.disco(c, b, 23, T); Des.disco(c, b, 20, Des.OURO); Des.disco(c, b, 14, Color("#f2a900")); Des.texto(c, Des.t(), b + Vector2(0, 9), "F", 24, Color.WHITE, {al = 1})
		"livre":      # rosa dos ventos
			for i in 8: var a := i * PI / 4.0 + sin(_t * .8) * .12; var g := 38.0 if i % 2 == 0 else 22.0; var w := Vector2.from_angle(a + PI * .5) * 8.0; var o := Vector2.from_angle(a) * g; c.draw_colored_polygon(PackedVector2Array([p, p + w, p + o]), Color.WHITE); c.draw_colored_polygon(PackedVector2Array([p, p + o, p - w]), T)
			Des.disco(c, p, 7, Des.OURO)
		"passeio": c.draw_rect(Rect2(p + Vector2(-30, -16), Vector2(60, 42)), Color.WHITE); c.draw_rect(Rect2(p + Vector2(-13, -26), Vector2(26, 12)), Color.WHITE); Des.disco(c, p + Vector2(0, 5), 16, T); Des.disco(c, p + Vector2(0, 5), 11, Color("#7fd0ff"))
var _p1 := "passista"
var _quem := 0                  # qual jogador está escolhendo
func pilotos() -> void:
	if Rede.ativa(): _piloto_rede(); return
	var tras: Callable = (carreira if Jogo.carreira.x >= 0 else modos if Jogo.modo == "passeio" or Jogo.na_rua else motos) if _quem == 0 else func(): _quem = 0; pilotos()
	_limpa(tras); _vitrine_visivel(true); (_vp.get_child(0) as Camera3D).v_offset = -.62; var s := TelaPilotos.new(); s.jogador = _quem; s.ocupado = {_p1: "J1"} if Jogo.dois and _quem == 1 else {}; s.mostra.connect(_mostra); s.voltar.connect(tras); s.escolheu.connect(func(id: String):
		Jogo.piloto = id; garagem())
	_pag.add_child(s)
func garagem() -> void:
	var tras: Callable = sala if Rede.ativa() else pilotos; var id := Jogo.piloto; _limpa(tras); _vitrine_visivel(true); (_vp.get_child(0) as Camera3D).v_offset = -.30; (_vp.get_child(0) as Camera3D).h_offset = -.25; _poe_kart(id); var s := TelaGaragem.new(); s.jogador = _quem; s.piloto = id; s.conf = Jogo.cfg.kart if _quem == 0 else Jogo.kart2; s.voltar.connect(tras)
	s.mostra.connect(func(c: Dictionary): _conf = c.duplicate(); _veste_kart())
	s.pronto.connect(func(c: Dictionary):
		if _quem == 0: Jogo.cfg.kart = c.duplicate(); Jogo.salva()
		else: Jogo.kart2 = c.duplicate()
		if Rede.ativa(): Rede.muda_eu({"pecas": Jogo.cfg.kart}); sala(); return
		if Jogo.dois and _quem == 0: _p1 = id; _quem = 1; Jogo.piloto = "mel" if id != "mel" else "passista"; pilotos(); return
		if Jogo.dois: Jogo.piloto2 = id; Jogo.piloto = _p1; (ruas if Jogo.na_rua else pistas).call(); return
		if Jogo.carreira.x >= 0: Jogo.ir_corrida()
		elif Jogo.na_rua: ruas()
		elif Jogo.modo == "copa": classes()
		elif Jogo.modo == "livre": bairros()
		else: pistas())
	_pag.add_child(s)
# ------------------------------------------------------------------ jogo em rede
func rede() -> void:
	_quem = 0; Jogo.dois = false; Jogo.carreira = Vector2i(-1, -1); _limpa(); _vitrine_visivel(false); _fundo = "nada"; _titulo_atual = "Jogar em rede"; var s := TelaRede.new(); _voltar = s.volta; s.voltar.connect(inicio); s.quer_teste.connect(internet); _pag.add_child(s)
func internet() -> void: _limpa(rede); _vitrine_visivel(false); _fundo = "nada"; _titulo_atual = "Conferir a internet"; var s := TelaInternet.new(); _voltar = s.volta; s.voltar.connect(rede); _pag.add_child(s)
func sala() -> void:
	if not Rede.ativa(): rede(); return
	_quem = 0; Jogo.dois = false; Jogo.carreira = Vector2i(-1, -1); _limpa(); _vitrine_visivel(false); _fundo = "nada"; _titulo_atual = "Sala"; var s := TelaSala.new(); _voltar = s.pede_sair; s.voltar.connect(func(): Rede.sai(); rede()); s.quer_piloto.connect(pilotos); s.quer_kart.connect(garagem); s.quer_pista.connect(_pista_rede); _pag.add_child(s)
func _rede_caiu(_m: String) -> void: rede()      # a tela conta o motivo, que fica em Rede.ultimo
func _piloto_rede() -> void:
	Rede.muda_eu({"pronto": false}); _limpa(sala); _vitrine_visivel(true); (_vp.get_child(0) as Camera3D).v_offset = -.62; var s := TelaPilotos.new(); s.mostra.connect(_mostra); s.voltar.connect(sala); s.escolheu.connect(func(id: String):
		if Jogo.indo_correr: return      # a largada foi dada enquanto a pessoa escolhia
		Jogo.piloto = id; Rede.muda_eu({"piloto": id}); sala())
	_pag.add_child(s)
func _pista_rede() -> void:
	var q := Rede.sala; Jogo.modo = q.modo; Jogo.pista = q.pista; Jogo.hora = q.hora; Jogo.classe = q.classe; Jogo.copa_qual = q.copa; _limpa(sala); _vitrine_visivel(false); _fundo = "nada"; var s := TelaPistas.new(); s.copa = q.modo == "copa"; s.so_pista = Rede.sorteia(); s.rotulo = "Pedir" if s.so_pista else "Escolher"; if s.so_pista: Jogo.hora = ""; if Rede.gente[Rede.eu()].pede != "": Jogo.pista = Rede.gente[Rede.eu()].pede
	s.quer_rua.connect(_rua_rede); s.voltar.connect(sala); s.correr.connect(func():
		if Jogo.indo_correr: return      # a largada foi dada enquanto a pessoa escolhia
		if s.so_pista: Rede.muda_eu({"pede": Jogo.pista}); sala(); return
		Rede.ajusta({"pista": Jogo.pista, "hora": Jogo.hora, "classe": Jogo.classe, "copa": Jogo.copa_qual}); sala()); _pag.add_child(s)
## O mapa da cidade, para a sala: a rua escolhida vai para todo mundo.
func _rua_rede() -> void:
	_limpa(_pista_rede); _vitrine_visivel(false); _fundo = "nada"; var s := TelaRua.new(); s.sala = true; s.voltar.connect(_pista_rede); s.correr.connect(func():
		if Jogo.indo_correr: return
		Rede.ajusta({"pista": "rua", "rua": TelaRua.ficha(Jogo.receita), "hora": Jogo.hora, "classe": Jogo.classe}); sala()); _pag.add_child(s)
func carreira() -> void:
	_quem = 0; Jogo.dois = false; _limpa(modos); _vitrine_visivel(false); _fundo = "nada"; var s := TelaCarreira.new(); s.voltar.connect(modos); s.corre.connect(func(c: int, e: int): Carreira.prepara(c, e); pilotos()); _pag.add_child(s)
func _mostra(id: String) -> void:
	_conf = Jogo.kart2 if _quem == 1 else Jogo.cfg.kart; var viz: Array = Jogo.PILOTOS.keys(); var eu := viz.find(id)
	for d: int in [2, -1, 1]: var q: String = viz[posmod(eu + d, viz.size())]; if not _karts.has(q): _falta.erase(q); _falta.push_front(q)
	if Jogo.piloto != id or _kart == null: Jogo.piloto = id; _poe_kart(id); _tg = 2.2; Som.afasta(); _dizer = id; _t_dizer = .25; _prato.scale = Vector3.ONE * .82; create_tween().tween_property(_prato, "scale", Vector3.ONE, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _tela_pistas(copa: bool, ir: Callable) -> void:
	_quem = 0; _limpa(garagem); _vitrine_visivel(false); _fundo = "nada"; var s := TelaPistas.new(); s.copa = copa; s.voltar.connect(garagem); s.correr.connect(ir); s.quer_rua.connect(func(): Jogo.na_rua = true; ruas()); _pag.add_child(s)
func classes() -> void: _tela_pistas(true, func(): Jogo.inicia_copa(); Jogo.ir_corrida())
func pistas() -> void: _tela_pistas(false, func(): Jogo.ir_corrida())
## Corra na sua rua: o mapa da cidade no lugar da lista de pistas.
func ruas() -> void:
	_quem = 0; _limpa(garagem); _vitrine_visivel(false); _fundo = "nada"; var s := TelaRua.new(); s.voltar.connect(garagem); s.correr.connect(func(): Jogo.ir_corrida()); _pag.add_child(s)

func opcoes() -> void:
	_limpa(inicio); _vitrine_visivel(true, true); _titulo_atual = "Opções"; var o := TelaOpcoes.new(); o.voltar.connect(inicio); _pag.add_child(o)
func aparelho() -> void:
	Jogo.medida.novo = false; _limpa(opcoes); _vitrine_visivel(false); _fundo = "nada"; _titulo_atual = "Teste do aparelho"; var s := TelaAparelho.new(); _voltar = s.volta; s.voltar.connect(opcoes); s.testa.connect(Jogo.testa_aparelho); _pag.add_child(s)
func ajuda() -> void:
	_limpa(inicio); _vitrine_visivel(false); _titulo("Controles"); var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; _pag.add_child(c); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.draw.connect(func():
		var z := c.size; Des.quadro(c, Rect2(76, 102, z.x - 152, 382), Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .045); var X := [120.0, 420.0, 640.0, 850.0]
		for i in 4: Des.texto(c, Des.t(), Vector2(X[i], 142), ["Ação", "Teclado", "Jogador 2", "Controle"][i], 26, Des.OURO, {ow = 8, inc = .12})
		for k in AJUDA.size():
			var y := 148.0 + k * 30.0
			if k % 2 == 0: Des.placa(c, Rect2(96, y, z.x - 192, 30), Color(1, 1, 1, .07), Color(1, 1, 1, .07), 0.0)
			Des.texto(c, Des.g(), Vector2(X[0], y + 23), AJUDA[k][0], 21, Color.WHITE, {ow = 6})
			for q in [1, 2]:
				var x: float = X[q]
				for s: String in String(AJUDA[k][q]).split("  ", false): var w := maxf(34.0, Des.larg(Des.g(), s, 20) + 20); c.draw_style_box(Visual.caixa(Color("#aab4d6"), 6), Rect2(x, y + 3, w, 26)); c.draw_style_box(Visual.caixa(Color.WHITE, 6), Rect2(x, y + 2, w, 24)); Des.texto(c, Des.g(), Vector2(x + w * .5, y + 21), s, 19, Des.TINTA, {al = 1}); x += w + 8
			Des.texto(c, Des.g(), Vector2(X[3], y + 23), AJUDA[k][3], 21, Color.WHITE, {ow = 6})
		var D := [["Turbo", "Derrape numa curva até a faísca mudar de cor e solte. São três níveis."], ["Largada e ladeira", "Pise no acelerador quando o 1 aparecer. Na subida o kart perde força; na descida, dispara."], ["Calor", "Pneu bom fica entre 60 e 90 graus. Sombra e caldo de cana refrescam."], ["Golpe especial", "Derrape, ultrapasse e acerte para encher o frevômetro. Cheio, solta o golpe do piloto."], ["Quem está perto", "No alto, a placa azul é de quem está à frente e a vermelha, de quem vem atrás, com a diferença em segundos."], ["Mundo aberto", "Mapa: M ou pausa. Toque numa rua e marque o destino. Luz azul é entrega. Encoste num conhecido e aperte Item: racha!"], ["Jogar em rede", "Uma pessoa abre a sala. No mesmo Wi-Fi ela aparece na lista; de outra casa, entre com o código ou cole o convite."], ["Dois na mesma tela", "Teclado dividido ou dois controles. Funciona em Corrida, Eliminação, Batalha e Caça às moedas."]]
		if DisplayServer.is_touchscreen_available() or Jogo.args.has("toque"): D[7] = ["Na tela de toque", "Em Opções, Controles: vire deslizando, com setas ou inclinando o aparelho, e escolha se o kart acelera sozinho."]
		for i in 8:
			var p := Vector2(78 + (i % 4) * (z.x - 140) / 4.0, 516 + (i / 4) * 104); Des.texto(c, Des.t(), p, D[i][0], 25, Des.OURO, {ow = 9, inc = .12}); var L := Des.linhas(Des.g(), D[i][1], 18, (z.x - 140) / 4.0 - 22.0)
			for q in L.size(): Des.texto(c, Des.g(), p + Vector2(0, 23 + q * 20), L[q], 18, Color.WHITE, {ow = 6}))
	_poe(_botao("Rever a abertura", Jogo.ir_abertura, 280, 54), Rect2(-300, 16, 280, 54), 1); _botao_voltar(inicio).grab_focus()
func creditos() -> void:
	_limpa(inicio); _vitrine_visivel(false); _quadro_pag(Rect2(76, 102, 1128, 560)); _titulo("Créditos"); var l := Visual.rotulo(CREDITOS, 18); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _poe(l, Rect2(134, 118, 1010, 530)); _botao_voltar(inicio).grab_focus()

func podio() -> void:
	var gente := {}; for q in Rede.gente: gente[Rede.gente[q].piloto] = q      # em rede: de quem é cada piloto
	_limpa(func(): get_tree().reload_current_scene()); var o: Array = Jogo.copa_ordem()      # o palco do pódio desmonta a vitrine dos pilotos: só recarregando ela volta
	if o.size() and o[0] == Jogo.piloto: Conquistas.coleciona("copas", str(Jogo.copa_qual))
	if o.is_empty(): o = Jogo.PILOTOS.keys().slice(0, 8); for k in o: Jogo.copa_pontos[k] = 90 - o.find(k) * 9
	var l: int = o.find(Jogo.piloto) + 1; _vitrine_visivel(true); _vitrine = false
	var _escond := _prato.get_children(); _gestos = []
	for i in 3:
		var n := Node3D.new(); _prato.add_child(n); var x: float = [0.0, -2.1, 2.1][i]; var alt: float = [1.0, .62, .34][i]; n.position = Vector3(x, 0, 0); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.95, alt, 2.3); b.mesh = bm; b.position.y = alt / 2; var mt := StandardMaterial3D.new(); mt.albedo_color = [Visual.AM, Color("#dfe6ef"), Color("#d8894a")][i]; mt.roughness = .4; b.material_override = mt; n.add_child(b)
		var k: Node3D = (load("res://modelos/kart_%s.glb" % o[i]) as PackedScene).instantiate(); Visual.veste(k); n.add_child(k); Garagem.monta(k, o[i], Jogo.cfg.kart if o[i] == Jogo.piloto else Rede.gente[gente[o[i]]].pecas if gente.has(o[i]) else {}); k.position.y = alt; k.rotation.y = PI + .35; var g := Gesto.new(k, o[i]); g.quer = true; g.t = i * .4; _gestos.append(g)
	_prato.rotation.y = 0.0
	for x: Node3D in _escond: x.visible = false
	_prato = null; var c: Camera3D = _vp.get_child(0); c.position = Vector3(0, 2.9, 10.4); c.look_at_from_position(c.position, Vector3(0, 1.15, 0))
	Jogo.cfg.copas[str(Jogo.classe)] = mini(l, int(Jogo.cfg.copas.get(str(Jogo.classe), 9))); Jogo.salva(); Som.toca("vitoria" if l <= 3 else "derrota"); if l == 1: Som.narra("copa", 2)
	var nomes := {}; for p in gente: nomes[p] = Rede.nome_de(gente[p])
	_titulo("Você venceu a %s!" % Jogo.COPAS[Jogo.copa_qual][0] if l == 1 else "%dº lugar na copa" % l); var pn := Control.new(); pn.mouse_filter = MOUSE_FILTER_IGNORE; _pag.add_child(pn); pn.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var t0 := _t
	pn.draw.connect(func():
		for i in o.size():
			var eu: bool = o[i] == Jogo.piloto; var e := Des.mola((_t - t0) * 1.8 - (o.size() - 1 - i) * .16)
			if e <= .01: continue
			var r := Rect2(96 - (1.0 - e) * 480.0 + (7 - i) * 6, 104 + i * 62, 430, 52); Des.quadro(pn, r, Des.OURO if eu else Color("#2b4fae"), Des.BRASA if eu else Color("#16296b"), Color(1, 1, 1, .9 if eu else .45), 3.0 if eu else 1.5); Des.rosto(pn, o[i], Rect2(r.position.x + 62, r.position.y, 58, r.size.y))
			Des.texto(pn, Des.t(), Vector2(r.position.x + 32, r.position.y + 38), str(i + 1), 34, [Des.OURO, Color("#e6ecf5"), Color("#f0a35c")][i] if i < 3 and not eu else Color.WHITE, {al = 1, ow = 9, inc = .12}); Des.texto(pn, Des.g(), Vector2(r.position.x + 138, r.position.y + 35), nomes.get(o[i], Jogo.PILOTOS[o[i]][0]), 24, Color.WHITE, {ow = 7}); Des.texto(pn, Des.t(), Vector2(r.end.x - 16, r.position.y + 36), str(Jogo.copa_pontos[o[i]]), 28, Color.WHITE, {al = 2, ow = 8}))
	var tw := pn.create_tween().set_loops(); tw.tween_callback(pn.queue_redraw); tw.tween_interval(.016)
	(_poe(_botao("Voltar para a sala" if Rede.ativa() else "Menu", func(): get_tree().reload_current_scene(), 240, 64), Rect2(60, -96, 340 if Rede.ativa() else 240, 64), 0, 1) as Button).grab_focus()
