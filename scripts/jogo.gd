extends Node
## Estado global: escolhas do jogador, copa, recordes, qualidade gráfica e troca de cenas.

const PISTAS: Array[String] = ["recife_antigo", "pontes", "via_mangue", "boa_viagem", "olinda", "travessia"]
const INFO := {
	"recife_antigo": ["Marco Zero", "Recife Antigo", "Fim de tarde pela Alfredo Lisboa, Rua do Bom Jesus e Cais da Alfândega.", 3, 1.8],
	"pontes": ["Pontes do Capibaribe", "Centro do Recife", "Noite de Carnaval sobre quatro pontes, passando por baixo do Galo gigante.", 2, 2.7],
	"via_mangue": ["Via Mangue", "Do Pina a Boa Viagem", "Da Ponte Estaiada aos viadutos da Antônio Falcão, colada no manguezal.", 1, 4.9],
	"boa_viagem": ["Orla de Boa Viagem", "Boa Viagem", "Retas longas entre os arrecifes e os espigões da Conselheiro Aguiar.", 2, 2.7],
	"olinda": ["Ladeiras de Olinda", "Cidade Alta", "Sobe a São Francisco até a Sé e despenca pela Rua do Amparo.", 3, 2.0],
	"travessia": ["Travessia Recife–Olinda", "Marco Zero ao Alto da Sé", "Quase 8 km num fôlego só, de uma cidade à outra, ao pôr do sol.", 1, 7.9],
}
## nome, descrição, velocidade, aceleração, manobra, peso (1 a 5)
const PILOTOS := {
	"passista": ["Passista", "Ferve em qualquer curva", 3, 4, 5, 2],
	"caboclo": ["Caboclo de Lança", "Rei do maracatu rural", 4, 3, 3, 4],
	"boneco": ["Boneco Gigante", "Desce ladeira sem freio", 5, 1, 2, 5],
	"ursa": ["La Ursa", "Quer dinheiro e pódio", 4, 2, 3, 5],
	"galo": ["Galo da Madrugada", "Madruga na largada", 3, 5, 3, 3],
	"tubarao": ["Tubarão", "Dono da orla", 5, 2, 3, 4],
	"caranguejo": ["Caranguejo", "Manguebeat sobre rodas", 2, 5, 5, 1],
	"papangu": ["Papangu", "Ninguém sabe quem é", 3, 3, 4, 3],
	"quackbo": ["Quackbo", "O pato Rambo entrou em missão", 4, 4, 2, 4],
	"sahur": ["Tung Tung Tung Sahur", "Se ouvir o taco, acelere", 5, 3, 2, 3],
}
const CLASSES := ["Passeio", "Folia", "Arrastão"]
const VEL := [20.0, 25.0, 30.0]
const PONTOS := [15, 12, 10, 8, 6, 4, 3, 1]
const QUALIDADES := ["Baixa", "Média", "Alta", "Ultra"]

const MODOS := {
	"rapida": ["Corrida", "Uma pista, oito karts, itens liberados."],
	"copa": ["Copa Pernambuco", "As seis pistas em sequência, somando pontos."],
	"tempo": ["Contra o relógio", "Só você, três caldos de cana e o fantasma do seu recorde."],
	"eliminacao": ["Eliminação", "A cada 20 segundos o último colocado sai da rua."],
	"batalha": ["Batalha de balões", "Três balões por kart. Acerte os outros e proteja os seus."],
	"moedas": ["Caça às moedas", "Dois minutos para juntar mais moedas do que todo mundo."],
	"passeio": ["Passeio", "Sem rivais e sem pressa: visite os pontos famosos do circuito."],
}
const MODOS_DUPLA := ["rapida", "eliminacao", "batalha", "moedas"]
var modo := "rapida"
var dois := false
var hora := ""                   # vazio = horário próprio de cada circuito
var piloto2 := "quackbo"
var piloto := "passista"
var pista := "recife_antigo"
var classe := 1
var copa_etapa := 0
var copa_pontos := {}
var cfg := {"qualidade": 2, "musica": 0.7, "efeitos": 0.9, "desfoque": true, "camera": 0, "direcao": 1, "tela_cheia": false, "recordes": {}, "copas": {}}
var args := {}
var _tela: CanvasLayer

func _init() -> void:   # texturas em alta num pacote opcional ao lado do executável
	if OS.has_feature("macos"): cfg.qualidade = 1      # primeira abertura no Mac: começa em Média; quem quiser sobe em Opções
	var b := OS.get_executable_path().get_base_dir()
	for hd: String in [b.path_join("hd.pck"), b.path_join("../../../hd.pck")]:      # no Mac o executável fica dentro do .app
		if OS.has_feature("template") and FileAccess.file_exists(hd): ProjectSettings.load_resource_pack(hd, false); break
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open("user://frevo_kart.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				if cfg.has(k): cfg[k] = d[k]
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("q"): cfg.qualidade = int(args.q)
	if args.has("piloto"): piloto = args.piloto
	if args.has("modo"): modo = args.modo
	if args.has("hora"): hora = args.hora
	if args.has("dois"): dois = true; piloto2 = args.get("piloto2", "quackbo")
	if args.has("classe"): classe = int(args.classe)
	aplica_tela()
	if args.has("pista"):
		pista = args.pista
		ir_corrida.call_deferred()

func salva() -> void:
	if args.has("pista"): return
	var f := FileAccess.open("user://frevo_kart.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(cfg))

func aplica_tela() -> void:
	if DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	var v := get_tree().root
	var q := int(cfg.qualidade)
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	v.scaling_3d_scale = [0.7, 0.9, 1.0, 1.0][q] * _folga(v.size.y)
	if not v.size_changed.is_connected(_mudou_janela): v.size_changed.connect(_mudou_janela)
	v.mesh_lod_threshold = [3.0, 1.5, 1.0, 0.7][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])

## Em telas muito densas (Retina, 4K) o 3D é desenhado em menos linhas; a interface continua na resolução cheia.
func _folga(altura: int) -> float: return clampf([900.0, 1080.0, 1440.0, 2160.0][int(cfg.qualidade)] / maxf(1.0, altura), .35, 1.0)
func _mudou_janela() -> void: var v := get_tree().root; v.scaling_3d_scale = [0.7, 0.9, 1.0, 1.0][int(cfg.qualidade)] * _folga(v.size.y)

## qualidade de imagem de uma vista (janela ou metade da tela dividida)
func aplica_vista(v: Viewport) -> void:
	var q := int(cfg.qualidade); v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; v.scaling_3d_scale = [.65, .8, 1.0, 1.0][q] * _folga(get_tree().root.size.y); v.mesh_lod_threshold = [4.0, 2.5, 1.5, 1.0][q]; v.positional_shadow_atlas_size = 1024
## Em dupla: jogador 1 no WASD ou primeiro controle; jogador 2 nas setas ou segundo controle.
const TECLAS2 := {"acelerar": KEY_UP, "frear": KEY_DOWN, "esquerda": KEY_LEFT, "direita": KEY_RIGHT, "derrapar": KEY_COMMA, "item": KEY_PERIOD, "olhar_tras": KEY_SLASH, "camera": KEY_M}
func prepara_controles() -> void:
	InputMap.load_from_project_settings()
	for a: String in TECLAS2:
		var b := a + "_2"
		if InputMap.has_action(b): InputMap.erase_action(b)
		InputMap.add_action(b, InputMap.action_get_deadzone(a))
		if not dois: continue
		for e: InputEvent in InputMap.action_get_events(a):
			if e is InputEventKey: if e.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER]: InputMap.action_erase_event(a, e)
			else: var c: InputEvent = e.duplicate(); c.device = 1; InputMap.action_add_event(b, c); var d: InputEvent = e.duplicate(); d.device = 0; InputMap.action_erase_event(a, e); InputMap.action_add_event(a, d)
		var t := InputEventKey.new(); t.physical_keycode = TECLAS2[a]; InputMap.action_add_event(b, t)

func avancado() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func inicia_copa() -> void:
	modo = "copa"; copa_etapa = 0; copa_pontos = {}
	var r: Array = PILOTOS.keys(); r.erase(piloto); r.shuffle(); r = r.slice(0, 7); r.append(piloto)   # os mesmos 7 rivais na copa inteira
	for k in r: copa_pontos[k] = 0
	pista = PISTAS[0]; hora = ""

func proxima_etapa() -> bool:
	copa_etapa += 1
	if copa_etapa >= PISTAS.size(): return false
	pista = PISTAS[copa_etapa]
	return true

func recorde(id: String, t: float) -> bool:
	var ch := id + ("_t" if modo == "tempo" else "")
	if not cfg.recordes.has(ch) or t < float(cfg.recordes[ch]):
		cfg.recordes[ch] = t; salva(); return true
	return false

static func tempo(t: float) -> String:
	if t <= 0.0 or t > 5999.0: return "--:--.--"
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

func ir_corrida() -> void: _troca("res://cenas/corrida.tscn", INFO[pista][0], INFO[pista][1])
func ir_menu() -> void: _troca("res://cenas/menu.tscn", "Frevo Kart", "")

func _troca(cena: String, titulo: String, sub: String) -> void:
	get_tree().paused = false
	Som.para_tudo()
	if _tela: _tela.queue_free()
	_tela = CanvasLayer.new(); _tela.layer = 50; add_child(_tela)
	var c: Control = preload("res://scripts/tela_carga.gd").new()
	c.titulo = titulo; c.sub = sub; c.pista = pista if cena.ends_with("corrida.tscn") else ""
	_tela.add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	# carrega o modelo da pista em segundo plano, com progresso real
	var alvo := "res://modelos/pista_%s.glb" % (pista if cena.ends_with("corrida.tscn") else PISTAS[0])
	ResourceLoader.load_threaded_request(alvo)
	var pr := []
	while ResourceLoader.load_threaded_get_status(alvo, pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		c.progresso = pr[0] * 0.8; await get_tree().process_frame
	var guarda = ResourceLoader.load_threaded_get(alvo)
	c.progresso = 0.85; await get_tree().process_frame; await get_tree().process_frame
	get_tree().change_scene_to_file(cena)
	for i in 4: await get_tree().process_frame
	guarda = null
	c.progresso = 1.0
	var tw := create_tween(); tw.tween_property(c, "modulate:a", 0.0, 0.35)
	await tw.finished
	if is_instance_valid(_tela): _tela.queue_free()
	_tela = null
