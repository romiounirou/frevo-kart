extends Node
## Estado global: escolhas do jogador, copa, recordes, qualidade gráfica e troca de cenas.

const PISTAS: Array[String] = ["recife_antigo", "pontes", "via_mangue", "boa_viagem", "olinda", "travessia", "jaqueira", "casa_forte", "derby", "bairro_novo", "retornos", "caxanga", "agamenon", "universitaria", "apipucos", "teimosa", "santo_amaro", "rosa_silva", "novo_cais", "treze_maio", "ilha", "ladeira_se"]
## pistas que usam o cenário de outra
const MODELO := {"retornos": "via_mangue"}
const COPAS := [
	["Copa Pernambuco", ["recife_antigo", "pontes", "via_mangue", "boa_viagem", "olinda", "travessia"]],
	["Copa dos Bairros", ["retornos", "jaqueira", "casa_forte", "derby", "bairro_novo", "ladeira_se"]],
	["Copa Reta Grande", ["caxanga", "agamenon", "universitaria", "apipucos", "teimosa"]],
	["Copa Coração do Recife", ["ilha", "treze_maio", "rosa_silva", "novo_cais", "santo_amaro"]],
]
const INFO := {
	"recife_antigo": ["Marco Zero", "Recife Antigo", "Fim de tarde pela Alfredo Lisboa, Rua do Bom Jesus e Cais da Alfândega.", 3, 1.8],
	"pontes": ["Pontes do Capibaribe", "Centro do Recife", "Noite de Carnaval sobre quatro pontes, passando por baixo do Galo gigante.", 2, 2.7],
	"via_mangue": ["Via Mangue", "Do Pina a Boa Viagem", "Da Ponte Estaiada aos viadutos da Antônio Falcão, colada no manguezal.", 1, 4.9],
	"boa_viagem": ["Orla de Boa Viagem", "Boa Viagem", "Retas longas entre os arrecifes e os espigões da Conselheiro Aguiar.", 2, 2.7],
	"olinda": ["Ladeiras de Olinda", "Cidade Alta", "Sobe a São Francisco até a Sé e despenca pela Rua do Amparo.", 3, 2.0],
	"travessia": ["Travessia Recife–Olinda", "Marco Zero ao Alto da Sé", "Quase 8 km num fôlego só, de uma cidade à outra, ao pôr do sol.", 1, 7.9],
	"jaqueira": ["Volta da Jaqueira", "Jaqueira e Parnamirim", "Em torno do parque: a beira do Capibaribe, a Rosa e Silva e a Padre Roma.", 2, 2.3],
	"casa_forte": ["Casa Forte e Poço", "Casa Forte e Poço da Panela", "Da praça de Burle Marx às ruas estreitas do Poço, sob as árvores.", 2, 3.2],
	"derby": ["Boa Vista ao Derby", "Boa Vista e Derby", "Do Cinema São Luiz à Praça do Derby pela Conde da Boa Vista.", 1, 2.6],
	"bairro_novo": ["Bairro Novo e Casa Caiada", "Olinda, beira-mar", "Orla, avenida Getúlio Vargas e um desvio por dentro do shopping.", 2, 3.1],
	"retornos": ["Volta do Mangue", "Via Mangue", "Vai por uma mão e volta pela outra, pelos dois retornos do canteiro.", 3, 1.5],
	"caxanga": ["Avenida Caxangá", "Cordeiro e Iputinga", "A reta mais famosa da cidade, com volta pela Maurício de Nassau.", 1, 6.2],
	"agamenon": ["Avenida Agamenon", "Derby e Espinheiro", "Vai de um lado do canal, vira na João de Barros e volta pelo outro.", 2, 3.2],
	"universitaria": ["Cidade Universitária", "Campus da UFPE, na Várzea", "Quatro retas largas e quatro esquinas em volta do campus.", 2, 3.6],
	"apipucos": ["Açude de Apipucos", "Apipucos e Macaxeira", "Atravessa o açude, desce a Avenida Norte e sobe o morro de volta.", 3, 2.6],
	"teimosa": ["Brasília Teimosa", "Entre o Pina e o mar", "Orla aberta de um lado, rua de pescador do outro.", 2, 3.5],
	"santo_amaro": ["Alamedas de Santo Amaro", "Cemitério de Santo Amaro", "Noite de lua entre palmeiras-imperiais e capelinhas, à luz de velas.", 3, 1.1],
	"rosa_silva": ["Rosa e Silva", "Das Graças à Jaqueira", "Da saída do Entroncamento ao parque, sob mangueiras e edifícios.", 1, 2.5],
	"novo_cais": ["Novo Cais", "Cais José Estelita", "A orla da Bacia do Pina e as torres novas, com os velhos galpões ao lado.", 3, 1.4],
	"treze_maio": ["Parque 13 de Maio", "Santo Amaro e Boa Vista", "Por dentro do parque e em volta da Faculdade de Direito.", 2, 1.5],
	"ilha": ["Ilha do Porto Digital", "Recife Antigo", "Duas pontes, os armazéns do porto e os casarões que viraram tecnologia.", 2, 2.8],
	"ladeira_se": ["Ladeira da Sé", "Carmo, Sé e Varadouro", "Sobe do Carmo ao Alto da Sé, despenca na Misericórdia e volta pelo Varadouro.", 2, 2.8],
}
## nome, descrição, velocidade, aceleração, manobra, peso (1 a 5)
const PILOTOS := {
	"passista": ["Passista", "Ferve em qualquer curva", 3, 4, 5, 2],
	"amandinha": ["Amandinha", "Bailarina na ponta do pedal", 4, 4, 5, 1],
	"mel": ["Mel Cabrita", "Pelo ao vento, patas no volante", 3, 5, 4, 1],
	"passinho": ["MC Passinho", "Solta o brega funk", 4, 5, 4, 1],
	"governo": ["Zé do Governo", "Ganhou a camisa e nunca mais tirou", 3, 4, 4, 3],
	"caboclo": ["Caboclo de Lança", "Rei do maracatu rural", 4, 3, 3, 4],
	"boneco": ["Boneco Gigante", "Desce ladeira sem freio", 5, 1, 2, 5],
	"ursa": ["La Ursa", "Quer dinheiro e pódio", 4, 2, 3, 5],
	"galo": ["Galo da Madrugada", "Madruga na largada", 3, 5, 3, 3],
	"tubarao": ["Tubarão", "Dono da orla", 5, 2, 3, 4],
	"caranguejo": ["Caranguejo", "Manguebeat sobre rodas", 2, 5, 5, 1],
	"papangu": ["Papangu", "Ninguém sabe quem é", 3, 3, 4, 3],
	"quackbo": ["Quackbo", "O pato Rambo entrou em missão", 4, 4, 2, 4],
	"sahur": ["Tung Tung Tung Sahur", "Se ouvir o taco, acelere", 5, 3, 2, 3],
	"capivara": ["Capivara do Capibaribe", "Calma até a largada", 2, 4, 4, 4],
	"maestro": ["Maestro", "Rege no compasso do motor", 4, 3, 4, 3],
	"boi": ["Bumba Meu Boi", "Quando ele vem, a rua abre", 4, 2, 2, 5],
	"cangaceira": ["Cangaceira", "Não pede passagem", 5, 3, 4, 2],
}
## Cilindradas: a moto escolhida manda na velocidade da corrida e em quanto os rivais apertam. Só a Cinquentinha tem nome de verdade.
const CLASSES := ["Cinquentinha", "Pipoca 100", "Leque 150", "Barro 300"]
const CLASSES_CC := ["50 cc", "100 cc", "150 cc", "300 cc"]
const CLASSES_TX := ["De ir na padaria. Devagar, sem pressa e boa para aprender.", "Barulhenta e valente. O ritmo de uma corrida normal.", "De quem entrega antes da hora. Rápida, e os rivais não perdoam.", "Só para quem já caiu e gostou. Velocidade de sobra e rival mordendo."]
const VEL := [20.0, 25.0, 30.0, 35.0]
const PONTOS := [15, 12, 10, 8, 6, 4, 3, 1]
const QUALIDADES := ["Baixa", "Média", "Alta", "Ultra"]

const MODOS := {
	"carreira": ["Carreira", "Dez capítulos, duelos, pilotos novos e peças para o kart."],
	"rapida": ["Corrida", "Uma pista, oito karts, itens liberados."],
	"rua": ["Corra na sua rua", "Escolha no mapa uma rua do Recife ou de Olinda: o jogo monta a pista ali."],
	"copa": ["Copa", "Quatro copas, das pontes ao Coração do Recife."],
	"tempo": ["Contra o relógio", "Só você, três caldos de cana e o fantasma do seu recorde."],
	"eliminacao": ["Eliminação", "A cada 20 segundos o último colocado sai da rua."],
	"batalha": ["Batalha de balões", "Três balões por kart. Acerte os outros e proteja os seus."],
	"moedas": ["Caça às moedas", "Dois minutos para juntar mais moedas do que todo mundo."],
	"passeio": ["Passeio", "Sem rivais e sem pressa: visite os pontos famosos do circuito."],
	"livre": ["Mundo aberto", "Recife e Olinda inteiros, sem contenções. Vá para onde quiser."],
}
const MODOS_DUPLA := ["rapida", "rua", "eliminacao", "batalha", "moedas"]
var modo := "rapida"
var dois := false
var hora := ""                   # vazio = horário próprio de cada circuito
var piloto2 := "quackbo"
var carreira := Vector2i(-1, -1)      # capítulo e etapa em jogo; -1 = fora da carreira
var na_carreira := false             # o menu abre direto no mapa
var kart2 := {}                    # peças do segundo jogador, só para esta sessão
var piloto := "passista"
var pista := "recife_antigo"
var classe := 1
var copa_etapa := 0
var copa_qual := 0
func copa_pistas() -> Array: return COPAS[copa_qual][1]
var copa_pontos := {}
var copa_vit := {}              # etapas vencidas por cada um
var copa_ult := {}              # lugar de cada um na última etapa
var cfg := {"qualidade": 2, "radio": true, "musica": 0.7, "efeitos": 0.9, "narracao": 0.9, "desfoque": true, "fluidez": true, "camera": 0, "direcao": 1, "tela_cheia": false, "quadros": 1, "medidor": false, "feito": 2, "acelera": false, "dirige": 0, "incl": 0.5, "incl_zero": 0.0, "incl_inv": false, "ajuda": false, "vibra": true, "recordes": {}, "copas": {}, "carreira": {}, "apelido": "", "sala_ip": "", "sala_porta": false, "sala_reserva": 0, "agora_visto": false, "sala_acesso": "codigo", "servico": "", "servico_visto": "", "aparelho": "", "kart": {}, "tudo": false, "viu_abertura": false, "livre": {}, "conquistas": {}}
var args := {}
var _tela: CanvasLayer
var na_rua := false                 # Corra na sua rua: em vez da lista de pistas, o mapa da cidade
var aberta: CidadeAberta; var lugar := Vector2.ZERO      # a cidade inteira aberta e de onde se sai nela, em metros do mapa
var obra: Obra; var receita := {}; var foto_mapa: Texture2D      # a rua erguida na hora, o que a define (scripts/tela_rua.gd) e o mapa que fica no fundo enquanto ela sobe
var no_mapa := false                # o menu abre direto no mapa da cidade
func chave() -> String: return pista if pista != "rua" else "rua_" + String(receita.get("chave", ""))      # recorde e fantasma são de cada traçado
## Sem a tela de carga (testes, ou o jogo aberto direto numa rua): acha a rua pelo nome, ergue e entrega de uma vez.
func ergue_ja() -> void:
	if receita.is_empty(): receita = TelaRua.por_nome(String(args.get("rua", "Rua do Futuro")), int(args.get("traco", 0)))
	if obra == null or obra.receita.get("chave", "") != receita.chave: obra = Obra.comeca(receita)
	while not obra.pronto and obra.erro == "": OS.delay_msec(4)
	while obra.erro == "" and not obra.entrega(1000.0): pass
## O nome que pode aparecer para quem não escolheu a rua: numa lista de salas ou no diário, ela fica sem nome.
func nome_pista(id: String) -> String: return INFO[id][0] if INFO.has(id) else "Uma rua do mapa"
## Nome, lugar, descrição, voltas e quilômetros de uma pista, feita à mão ou montada na hora.
func info(id: String) -> Array: return INFO[id] if INFO.has(id) else ["A cidade inteira", "Recife e Olinda", "", 1, 0.0] if id == "cidade" else [receita.get("titulo", "Sua rua"), Cidade.lugar(receita.get("bairro", ""), receita.get("cidade", "Recife")), "", int(receita.get("voltas", 2)), float(receita.get("m", 1000.0)) / 1000.0]
const LIVRES := ["recife_antigo", "treze_maio", "cidade"]      # bairros do mundo aberto
var chegou_a_pe := false            # veio do bairro vizinho pela passagem
var tinha_recorde := false

func _init() -> void:   # texturas em alta num pacote opcional ao lado do executável
	if OS.has_feature("mobile"): cfg.qualidade = 0; cfg.desfoque = false; cfg.acelera = true
	if OS.has_feature("macos") or RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: cfg.qualidade = 1      # primeira abertura no Mac ou em PC com vídeo integrado: começa em Média; quem quiser sobe em Opções
	var b := OS.get_executable_path().get_base_dir()
	for hd: String in [b.path_join("hd.pck"), b.path_join("../../../hd.pck")]:      # no Mac o executável fica dentro do .app
		if OS.has_feature("template") and FileAccess.file_exists(hd): ProjectSettings.load_resource_pack(hd, false); break
## No celular: o botão voltar pausa ou volta uma tela, e sair do jogo pausa a corrida.
func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_GO_BACK_REQUEST:
		for a in ["pausa", "ui_cancel"]:
			var e := InputEventAction.new(); e.action = a; e.pressed = true; Input.parse_input_event(e); var s := e.duplicate(); s.pressed = false; Input.parse_input_event.call_deferred(s)
	elif q == NOTIFICATION_WM_CLOSE_REQUEST: salva(); sai()
	elif q == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree():
		var c := get_tree().current_scene; salva()
		if c != null and c.get("hud") != null and not get_tree().paused and c.estado == "corrida" and c.rd == null: c.hud.pausa()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().auto_accept_quit = false
	if OS.has_feature("mobile") or args.has("movel"): Engine.physics_ticks_per_second = 60; Engine.max_physics_steps_per_frame = 4      # metade dos passos da simulação, e sem bola de neve quando um quadro atrasa
	Input.joy_connection_changed.connect(func(_i: int, on: bool): controle = on and Input.get_connected_joypads().size() > 0; mudou_controle.emit(on))
	controle = Input.get_connected_joypads().size() > 0 and not OS.has_feature("mobile")
	var d = _le_guardado()
	if d is Dictionary:
		for k in d:
			if cfg.has(k): cfg[k] = d[k]
		if OS.has_feature("mobile") and not d.has("feito"): _palpite()      # quem vem da versão antiga estava preso na Baixa
	elif OS.has_feature("mobile"): _palpite()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("q"): cfg.qualidade = int(args.q)
	if args.has("dirige"): cfg.dirige = int(args.dirige)
	if args.has("acelera"): cfg.acelera = args.acelera == "1"
	if args.has("piloto"): piloto = args.piloto
	if args.has("modo"): modo = args.modo
	if args.has("hora"): hora = args.hora
	if args.has("dois"): dois = true; piloto2 = args.get("piloto2", "quackbo")
	if args.has("classe"): classe = int(args.classe)
	_controle_menu()
	aplica_tela(); _acorda_motor()
	Conquistas.ouvinte = _avisa_conquista; Lojas.inicia()
	if args.has("pista"):
		pista = args.pista; if pista == "cidade": lugar = CidadeAberta.lugar_de(String(args.get("lugar", "")))
		if pista == "rua": receita = TelaRua.por_nome(String(args.get("rua", "Rua do Futuro")), int(args.get("traco", 0))); na_rua = true
		if falta_montar(): await monta_shaders(false)      # só nos testes, com --monta
		ir_corrida.call_deferred()

## Fechar no meio de uma carga podia deixar o programa preso na memória, sem janela: para sair, o motor espera as linhas de trabalho ficarem vazias, e a que dormiu
## com a fila de tarefas lentas ainda cheia nunca mais é acordada. Aqui a fila anda até o fim antes de sair: a tarefa que não faz nada entra por último e só termina
## depois das outras; na terceira volta não sobrou nada. Se a placa ainda está preparando os desenhos da rua, a fila leva uns segundos: a janela some logo e o resto acaba
## escondido. No celular não há janela para esconder, e quem fechou quer sair já: passados três segundos, fecha de vez (tudo já foi salvo). Prova: testes/saida.tscn (com --direto, sai como antes).
var _saindo := false
## Trabalho largado no meio em outra linha de execução. Esperar parado por ele pode dar impasse: para abrir um material, ele aguarda a vez numa fila do motor que só anda com a linha principal.
## Fica aqui até acabar sozinho, e então `fim` desfaz o que sobrou. fios: linhas de execução (Thread) ou números de tarefa.
var _soltos := []
func solta(fios: Array, fim := Callable()) -> void: _soltos.append([fios.filter(func(f): return f != null), fim])
func _recolhe_soltos() -> void:
	for e: Array in _soltos.duplicate():
		if e[0].any(func(f): return f.is_alive() if f is Thread else not WorkerThreadPool.is_task_completed(f)): RenderingServer.force_sync(); continue
		for f in e[0]:
			if f is Thread: f.wait_to_finish()
			else: WorkerThreadPool.wait_for_task_completion(f)
		_soltos.erase(e); if e[1].is_valid(): e[1].call()
func sai(codigo := 0) -> void:
	if _saindo: return
	_saindo = true; if obra: obra.larga()
	if aberta: aberta.larga()
	get_tree().paused = true; RenderingServer.render_loop_enabled = false; AudioServer.set_bus_mute(0, true); var t0 := Time.get_ticks_msec(); var celular := OS.get_name() in ["Android", "iOS"]; var some := not celular
	while _soltos.size() and Time.get_ticks_msec() - t0 < (3000 if celular else 20000):
		if some and Time.get_ticks_msec() - t0 > 250: some = false; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		_recolhe_soltos(); await get_tree().process_frame
	for i in 3:
		var t := WorkerThreadPool.add_task(func() -> void: pass)
		while not WorkerThreadPool.is_task_completed(t):
			var d := Time.get_ticks_msec() - t0
			if some and d > 250: some = false; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
			if d > (3000 if celular else 25000): OS.kill(OS.get_process_id())
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(t)
	get_tree().quit(codigo)

## O borrão de movimento e os efeitos da Ultra usam um segundo grupo de shaders do motor. Se ele só é pedido no primeiro quadro da corrida, com centenas de peças na fila,
## o jogo pode congelar para sempre: a linha principal espera uma compilação que ninguém pega, porque as outras estão paradas na trava que ela segura.
## Um quadradinho fora da tela pede o grupo já na abertura, com a fila vazia. Prova: testes/granulado.tscn com a pasta de dados vazia (--sem_acorda mostra o congelamento).
var _acordado := true
func _acorda_motor() -> void:
	if not avancado() or DisplayServer.get_name() == "headless" or args.has("sem_acorda"): return
	_acordado = false
	var v := SubViewport.new(); v.size = Vector2i(16, 16); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var c := Camera3D.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.ssr_enabled = true; c.environment = e
	var co := Compositor.new(); co.compositor_effects = [EfeitoDesfoque.new()]; c.compositor = co; v.add_child(c); c.current = true; var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.position.z = -2.0; v.add_child(m); add_child(v)
	for i in 4: await get_tree().process_frame
	v.queue_free(); _acordado = true

## Android, Windows e Linux levam os shaders prontos no pacote. No Mac, que não aceita os feitos aqui, e com o projeto aberto no editor, o aparelho monta tudo na primeira vez, e se isso
## acontece com a rua carregando o motor pode travar para sempre: quem pede um shader segura a trava dos materiais e espera as linhas de trabalho, e elas estão paradas na mesma trava,
## cada uma com uma peça da rua na mão. Montados antes de tudo, um por quadro e sem peça nenhuma na fila, não há quem pare; depois eles vêm do disco, até a próxima versão.
const MONTADOS := "user://shaders_montados.txt"
func _marca_shaders() -> String: return "%s %s %s" % [Engine.get_version_info().hash, ProjectSettings.get_setting("application/config/version"), RenderingServer.get_current_rendering_method()]
func falta_montar() -> bool:
	if not args.is_empty() and not args.has("monta") or DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null: return false
	if RenderingServer.get_current_rendering_driver_name() == "vulkan" and DirAccess.dir_exists_absolute("res://.godot/shader_cache"): return false
	return not FileAccess.file_exists(MONTADOS) or FileAccess.get_file_as_string(MONTADOS) != _marca_shaders()
## Em dois tempos. Primeiro os materiais são abertos sem desenhar nada: cada um põe as suas versões na fila, e todos os núcleos trabalham nelas ao mesmo tempo. Com a fila vazia,
## eles são desenhados num cantinho, oito por vez, com os efeitos da qualidade escolhida: é o desenho que monta a parte da placa de vídeo e guarda tudo no disco. Como nenhum shader
## está mais por montar quando o desenho começa, a linha principal não espera por ninguém. Os de celular (cel_*) ficam de fora no computador.
func monta_shaders(volta := true) -> void:
	var t0 := Time.get_ticks_msec(); var arv := get_tree(); var nada := func() -> void: pass
	var cl := CanvasLayer.new(); cl.layer = 60; add_child(cl); var c: Control = preload("res://scripts/tela_carga.gd").new(); c.titulo = "Frevo Kart"; c.sub = "Preparando os desenhos"; c.primeira = true; cl.add_child(c)
	while not _acordado: await arv.process_frame
	for i in 3: await arv.process_frame      # a própria tela aparece antes de a fila encher
	if volta: Som.musica("menu")
	var l := Array(DirAccess.get_files_at("res://materiais/codigo")).filter(func(a: String) -> bool: return not (avancado() and a.begins_with("cel_"))); var g := []; var fila := []; var n := float(l.size())
	for a: String in l:
		g.append(load("res://materiais/codigo/" + a.trim_suffix(".remap"))); await arv.process_frame
		fila.append(WorkerThreadPool.add_task(nada, true)); c.progresso = .2 * g.size() / n      # a marca entra atrás das versões deste material: quando ela passa, elas passaram
	await arv.process_frame; for i in OS.get_processor_count(): fila.append(WorkerThreadPool.add_task(nada, true))
	while fila.size():
		while fila.size() and WorkerThreadPool.is_task_completed(fila[0]): WorkerThreadPool.wait_for_task_completion(fila.pop_front())
		c.progresso = maxf(c.progresso, .2 + .3 * (1.0 - fila.size() / n)); await arv.process_frame
	var t1 := Time.get_ticks_msec(); var q := int(cfg.qualidade); var v := SubViewport.new(); v.size = Vector2i(32, 32); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = arv.root.msaa_3d
	var ca := Camera3D.new(); var am := Environment.new(); am.background_mode = Environment.BG_SKY; am.sky = Sky.new(); am.ssao_enabled = q > 0; am.ssil_enabled = q > 2; am.ssr_enabled = q > 2; ca.environment = am; v.add_child(ca); ca.current = true
	if avancado() and q > 0: var co := Compositor.new(); co.compositor_effects = [EfeitoDesfoque.new()]; ca.compositor = co
	var so := DirectionalLight3D.new(); so.shadow_enabled = true; so.rotation = Vector3(-.9, .4, 0); v.add_child(so); var cubos: Array[MeshInstance3D] = []; var caixa := BoxMesh.new(); caixa.size = Vector3.ONE * .5
	for i in 8: var cu := MeshInstance3D.new(); cu.mesh = caixa; cu.position = Vector3(-.9 + .6 * (i % 4), .3 - .6 * (i / 4), -2.0); v.add_child(cu); cubos.append(cu)
	var po := GPUParticles3D.new(); po.amount = 1; po.draw_pass_1 = QuadMesh.new(); po.position.z = -2.0; v.add_child(po); var pano := ColorRect.new(); pano.size = Vector2(16, 16); v.add_child(pano); add_child(v); var usados := {}; var k := 0
	for m: Material in g + [null]:
		var modo: int = m.shader.get_mode() if m is ShaderMaterial else -1; var lugar: Variant = "fim" if m == null else "po" if m is ParticleProcessMaterial or modo == Shader.MODE_PARTICLES else "ceu" if modo == Shader.MODE_SKY else "pano" if modo == Shader.MODE_CANVAS_ITEM or m is CanvasItemMaterial else k % 8
		if usados.has(lugar) or m == null:
			for x in 2: await arv.process_frame
			usados.clear(); c.progresso = .5 + .5 * minf(1.0, float(g.find(m) if m else g.size()) / n)
		if m == null: break
		usados[lugar] = true
		match lugar:
			"po": po.process_material = m
			"ceu": am.sky.sky_material = m
			"pano": pano.material = m
			_: cubos[lugar].material_override = m; k += 1
	v.queue_free(); montagem = [l.size(), (t1 - t0) / 1000.0, (Time.get_ticks_msec() - t1) / 1000.0]
	var f := FileAccess.open(MONTADOS, FileAccess.WRITE); if f: f.store_string(_marca_shaders()); f.close()
	print("Primeira abertura: %d desenhos preparados em %.1f s (%.1f nos núcleos, %.1f na placa de vídeo)" % [montagem[0], montagem[1] + montagem[2], montagem[1], montagem[2]]); args.erase("monta")
	if volta: arv.reload_current_scene(); await arv.process_frame; await arv.process_frame
	cl.queue_free()
var montagem := []

func salva() -> void:
	if args.has("pista") or medindo: return
	var t := "%s.%d" % [GUARDADO, OS.get_process_id()]; var f := FileAccess.open(t, FileAccess.WRITE); if f == null: return
	f.store_string(JSON.stringify(cfg)); f.close()
	if DirAccess.rename_absolute(t, GUARDADO) == OK: return
	f = FileAccess.open(GUARDADO, FileAccess.WRITE); if f: f.store_string(JSON.stringify(cfg)); f.close(); DirAccess.remove_absolute(t)      # um antivírus segurando o arquivo: escreve por cima, como antes
## O progresso é escrito ao lado e só depois troca de nome: faltar luz no meio, ou outra cópia do jogo aberta no mesmo computador, não o deixa pela metade.
const GUARDADO := "user://frevo_kart.json"
func _le_guardado():
	var l := [GUARDADO]; for a in DirAccess.get_files_at("user://"): if a.begins_with("frevo_kart.json."): l.append("user://" + a)
	for a: String in l:
		var j := JSON.new(); if FileAccess.file_exists(a) and j.parse(FileAccess.get_file_as_string(a)) == OK and j.data is Dictionary: return j.data
	return null

## Primeira abertura no celular: placas recentes começam em Média, as outras em Baixa. Depois disso vale o que a pessoa escolher.
func _palpite() -> void:
	var g := RenderingServer.get_video_adapter_name(); var r := RegEx.create_from_string("(?i)adreno.*?(\\d{3})").search(g); var m := RegEx.create_from_string("(?i)mali-g(\\d+)").search(g)
	cfg.qualidade = 1 if (r and int(r.get_string(1)) >= 640) or (m and (int(m.get_string(1)) in [76, 77, 78] or int(m.get_string(1)) >= 710)) or g.containsn("immortalis") or g.containsn("xclipse") else 0

func aplica_tela() -> void:
	if DisplayServer.get_name() == "headless": return
	if not OS.has_feature("mobile"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	var v := get_tree().root
	var q := int(cfg.qualidade)
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_4X if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else Viewport.MSAA_2X][q] if avancado() else Viewport.MSAA_2X
	v.anisotropic_filtering_level = ([Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X, Viewport.ANISOTROPY_16X] if avancado() else [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X])[q]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if avancado() else Viewport.SCREEN_SPACE_AA_DISABLED      # nos celulares o MSAA sai quase de graça
	_vistas = _vistas.filter(func(x): return is_instance_valid(x) and x != v); _vistas.append(v); _fluido = 1.0; _inutil = 0; _alivio = 0; _teste = 0.0; _poe_escala()
	RenderingServer.global_shader_parameter_set("detalhe", float(q)); RenderingServer.sub_surface_scattering_set_quality([0, 0, 1, 2][q] as RenderingServer.SubSurfaceScatteringQuality)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED); _ritmo()      # telas de 120 Hz fariam a placa trabalhar o dobro
	if not v.size_changed.is_connected(_mudou_janela): v.size_changed.connect(_mudou_janela)
	v.mesh_lod_threshold = ([4.0, 2.2, 1.2, 0.7] if avancado() else [5.0, 3.0, 1.8, 1.0])[q]
	RenderingServer.directional_shadow_atlas_set_size(([1536, 2048, 4096, 8192] if avancado() else [1024, 1536, 2048, 4096])[q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(sombra()[0])

## Filtro e borrão da sombra do sol em cada qualidade. O motor amacia a beira da sombra lendo pontos sorteados, outros a cada pixel: com poucos pontos ou borrão largo a beira vira granulado.
## Um ponto só (o "muito baixo" do motor) é o pior de todos e custa mais que a sombra seca, que a própria placa já alisa. Por isso: ou seca, ou bastante ponto num borrão curto.
const SOMBRA := [[RenderingServer.SHADOW_QUALITY_HARD, 1.0], [RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, .6], [RenderingServer.SHADOW_QUALITY_SOFT_HIGH, .6], [RenderingServer.SHADOW_QUALITY_SOFT_ULTRA, .9]]
const SOMBRA_CEL := [[RenderingServer.SHADOW_QUALITY_HARD, 1.0], [RenderingServer.SHADOW_QUALITY_HARD, 1.0], [RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, .6], [RenderingServer.SHADOW_QUALITY_SOFT_HIGH, .5]]
func sombra() -> Array: return (SOMBRA if avancado() else SOMBRA_CEL)[int(cfg.qualidade)]

## Resolução do 3D. Em telas muito densas (Retina, 4K) ele é desenhado em menos linhas e ampliado com nitidez; a interface continua na resolução cheia.
## Com a fluidez automática ligada, a resolução desce um pouco quando o jogo não segura os 60 quadros e volta a subir quando sobra folga.
var _vistas: Array[Viewport] = []; var _fluido := 1.0; var _tq := 0.0; var _nq := 0; var _bom := 0; var _espera := 6; var _ruim := 0; var _alivio := 0
var _teste := 0.0; var _inutil := 0      # quadros antes da última queda de resolução; quantas quedas não ajudaram em nada
## Linhas do 3D no celular em cada qualidade: é a diferença que mais se vê entre um nível e outro.
const LINHAS := [540.0, 660.0, 864.0, 1080.0]
## Troca de qualidade na hora, também no meio da corrida.
func troca_qualidade() -> void:
	aplica_tela(); Visual.troca_qualidade(); var c := get_tree().current_scene
	if c and c.has_method("muda_qualidade"): c.muda_qualidade()
## Último aparelho usado: some com os botões da tela quando a pessoa pega o controle, e eles voltam no primeiro toque.
signal mudou_controle(ligou: bool)
var controle := false
func _input(e: InputEvent) -> void:
	_parado = 0.0; if Engine.max_fps == 30 and movel(): _tr = 0.0      # tocou: o menu volta a 60 na hora
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .5): controle = true
	elif e is InputEventScreenTouch or e is InputEventKey: controle = false
## Nome da tecla ou do botão, conforme o que está na mão.
func tecla(a: String, dupla := false) -> String:
	if controle and not dupla: return {"especial": "L3  ", "item": "LB  ", "acelerar": "RT  "}.get(a, "")
	return "" if Som.toque.size() else ({"especial": "N  "} if dupla else {"especial": "F  "}).get(a, "")
## Como se fala com a sala durante a corrida.
func tecla_fala() -> String: return "direcional para baixo" if controle else "o botão do balão" if Som.toque.size() else "G, ou de 1 a %d" % Rede.FALAS.size()
func tecla_item() -> String: return "X" if controle else "Item" if Som.toque.size() else "E"
## Vibração no controle ou no próprio celular.
func treme_mao(fraco: float, forte: float, t: float, suf := "") -> void:
	if not cfg.vibra or args.has("pista"): return
	var J := Input.get_connected_joypads()
	if J.size() and (controle or dois): Input.start_joy_vibration(J[0] if suf == "" or J.size() < 2 else J[1], fraco, forte, t)
	elif OS.has_feature("mobile") and suf == "": Input.vibrate_handheld(int(t * 220.0), clampf(maxf(fraco, forte) * .7, .1, 1.0))
func _folga(altura: int) -> float: return clampf([900.0 if avancado() else 760.0, 1080.0, 1440.0, 2160.0][int(cfg.qualidade)] / maxf(1.0, altura), .35, 1.0)
func _mudou_janela() -> void: _poe_escala()
func _poe_escala() -> void:
	var altura: int = get_tree().root.size.y; var q := int(cfg.qualidade); var rd := RenderingServer.get_rendering_device()
	for v in _vistas:
		if not is_instance_valid(v): continue
		if not avancado(): v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = clampf(LINHAS[q] / maxf(1.0, altura) * _fluido * [1.0, .9, .82, .74][frio], .25, 1.0); continue
		var e: float = ([.7, .85, 1.0, 1.0] if v == get_tree().root else [.6, .75, .95, 1.0])[q] * _folga(altura) * _fluido
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if e > .99 or rd == null or not avancado() else Viewport.SCALING_3D_MODE_METALFX_SPATIAL if rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL) else Viewport.SCALING_3D_MODE_FSR; v.fsr_sharpness = .6; v.texture_mipmap_bias = .25
		v.scaling_3d_scale = clampf(e, .3, 1.0)
## Celular frio. O que mais esquenta é a quantidade de quadros: no Equilibrado o jogo corre a 60 enquanto o aparelho está frio, passa a uma fração exata da tela quando ele amorna (120 Hz vira 40,
## 90 vira 45, 60 vira 30) e, parado na pausa ou no menu, cai para 30. Sem termômetro (Android 9 ou mais velho), fica na fração desde o começo.
## Enquanto corre, consulta a folga de temperatura do Android e alivia antes de o sistema frear o aparelho. frio: 0 normal, 1 menos nitidez e efeitos, 2 menos quadros, 3 o mínimo.
var frio := 0; var folga := -1.0; var _tc := 0.0; var _morno := 0; var _parado := 0.0; var _energia: Object = null; var _olhou := false; var _tr := 0.0
var _avisa := 0      # o aviso de calor aparece no máximo a cada cinco minutos
## Quadros sem limite: no celular é a quarta opção, no computador a terceira.
func livre() -> bool: return int(cfg.quadros) >= (3 if movel() else 2)
func movel() -> bool: return OS.has_feature("mobile") or args.has("movel")
## Quadros por segundo da corrida. hz: a frequência da tela.
var medindo := false; var medida := {}      # teste do aparelho correndo, e o último resultado
func testa_aparelho() -> void: if not medindo: add_child(TesteAparelho.new())
func teto(hz: float) -> int:
	var q := clampi(int(cfg.quadros), 0, 3); if medindo: return 0
	if not movel(): return [30, 60, 0, 0][q]
	if q == 3: return 0      # Livre: a pessoa foi avisada; o calor só mexe na imagem, nunca nos quadros
	if hz < 20.0: hz = 60.0
	var calmo := roundi(hz / ceilf((hz - 1.0) / 48.0)); var n: int = [30, 60 if folga >= 0.0 else calmo, 60][q]      # só arrisca 60 se der para vigiar a temperatura
	if frio >= 2: n = mini(n, calmo)
	return mini(n, 30) if frio >= 3 else n
var _hz := 0.0      # a maior frequência que a tela já mostrou: o Android baixa a dela para acompanhar o jogo, e a conta não pode seguir essa descida
func _ritmo() -> void:
	var h := DisplayServer.screen_get_refresh_rate(); if is_finite(h): _hz = maxf(_hz, h)
	var n := teto(_hz)
	if movel() and is_inside_tree():
		var c := get_tree().current_scene; var corre: bool = c != null and c.has_method("alivia")
		if get_tree().paused or (not corre and _parado > 4.0): n = 30
		elif not corre: n = 60
	Engine.max_fps = n      # repetido de propósito: quando a tela é refeita (girar, voltar ao jogo), o Android esquece o ritmo
## Folga de temperatura: 0 frio, 1 é quando o Android começa a frear. Sem o sensor devolve -1.
func _le_calor() -> float:
	if not OS.has_feature("android"): return -1.0
	if not _olhou:
		_olhou = true; var rt: Object = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
		var cx: Object = rt.getApplicationContext() if rt else null
		if cx: _energia = cx.getSystemService("power")
	if _energia == null: return -1.0
	var f := -1.0
	if _energia.has_java_method("getThermalHeadroom"): var h = _energia.getThermalHeadroom(10); if (h is float or h is int) and is_finite(h) and h > 0.0: f = float(h)
	if _energia.has_java_method("getCurrentThermalStatus"): var e = _energia.getCurrentThermalStatus(); if e is int: f = maxf(f, [0.0, .88, .96, 1.05][clampi(e, 0, 3)])
	return f
## Sobe um degrau quando esquenta e só desce depois de um bom tempo frio, para a imagem não ficar mudando.
func ajusta_calor(f: float) -> void:
	folga = f; if f < 0.0: return
	if f >= .84 and livre() and Time.get_ticks_msec() > _avisa:
		var h = get_tree().current_scene.get("hud") if get_tree().current_scene else null
		if h: _avisa = Time.get_ticks_msec() + 300000; h.aviso("Celular quente! Baixe os Quadros"); h._ta = 5.0
	if not cfg.fluidez: return
	var antes := frio; var pede := 3 if f >= .95 else 2 if f >= .84 else 1 if f >= .74 else 0
	if pede > frio: frio += 1; _morno = 0
	elif f < [0.0, .64, .74, .85][frio]:
		_morno += 1; if _morno >= 4: frio -= 1; _morno = 0
	else: _morno = 0
	if frio == antes: return
	_teste = 0.0; _tq = 0.0; _nq = 0; _bom = 0; _ruim = 0
	_poe_escala(); _ritmo(); var c := get_tree().current_scene
	if c and c.has_method("esfria"): c.esfria(frio)
## Modelos abertos em segundo plano pelo mundo aberto. Se ele fecha no meio da leitura, o que chegar depois é solto: não fica na memória à toa.
var _sobras := []
func pede_modelo(cam: String) -> void:
	if cam in _sobras: _sobras.erase(cam)
	else: ResourceLoader.load_threaded_request(cam)
func larga_modelo(cam: String) -> void: if not cam in _sobras: _sobras.append(cam)
func _solta_sobra() -> void:
	var e := ResourceLoader.load_threaded_get_status(_sobras[0]); if e == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	var cam: String = _sobras.pop_front(); if e == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(cam)
func _process(d: float) -> void:
	Lojas.passo(); if _sobras.size(): _solta_sobra()
	if _soltos.size(): _recolhe_soltos()
	if movel():
		_parado += d; _tr -= d; if _tr <= 0.0: _tr = .5; _ritmo()
		_tc -= d; if _tc <= 0.0 and OS.has_feature("android"): _tc = 10.0; ajusta_calor(_le_calor())      # o Android pede ao menos 10 s entre leituras
	if not cfg.fluidez or args.has("pista") or d > .3 or DisplayServer.get_name() == "headless": return
	var c := get_tree().current_scene
	if c == null or not c.has_method("alivia") or get_tree().paused or Engine.time_scale < .9 or not c.valendo: _tq = 0.0; _nq = 0; return
	_tq += d; _nq += 1
	if _tq < .8: return
	var f := _nq / _tq; _tq = 0.0; _nq = 0; ajusta_fluidez(f, c)
## f: quadros por segundo medidos no último trecho.
func ajusta_fluidez(f: float, c: Node) -> void:
	var antes := _fluido; var meta := 60.0 if Engine.max_fps == 0 else float(mini(60, Engine.max_fps)); var piso := .55 if avancado() else .75
	if _teste > 0.0:      # a última queda de resolução ajudou? se não, o gargalo é outro: devolve a nitidez e corta efeitos
		_inutil = _inutil + 1 if f < _teste * 1.05 and f < meta * .92 else 0; _teste = 0.0
		if _inutil >= 2: _fluido = 1.0; _poe_escala(); if _alivio < 2: _alivio += 1; c.alivia(_alivio)
	if _inutil >= 2: return
	if f < meta * .92:
		_bom = 0; _espera = mini(40, _espera + 4); _fluido = maxf(piso, _fluido - (.14 if f < meta * .66 else .07)); _teste = f if _fluido < antes else 0.0; _ruim = _ruim + 1 if antes <= piso + .01 else 0
		if _ruim >= 4 and _alivio < 2: _ruim = 0; _alivio += 1; c.alivia(_alivio)
	elif f > meta * .975:
		_ruim = 0; _bom += 1
		if _bom >= _espera and _fluido < 1.0: _bom = 0; _fluido = minf(1.0, _fluido + .05)
	if not is_equal_approx(antes, _fluido): _poe_escala()

## qualidade de imagem de uma vista (janela ou metade da tela dividida)
func aplica_vista(v: Viewport) -> void:
	var q := int(cfg.qualidade); v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; _vistas = _vistas.filter(func(x): return is_instance_valid(x)); _vistas.append(v); _poe_escala(); v.mesh_lod_threshold = [4.0, 2.5, 1.5, 1.0][q]; v.positional_shadow_atlas_size = 1024
## Em dupla: jogador 1 no WASD ou primeiro controle; jogador 2 nas setas ou segundo controle.
const TECLAS2 := {"acelerar": KEY_UP, "frear": KEY_DOWN, "esquerda": KEY_LEFT, "direita": KEY_RIGHT, "derrapar": KEY_COMMA, "item": KEY_PERIOD, "especial": KEY_N, "olhar_tras": KEY_SLASH, "camera": KEY_M}
## A confirma e B volta, em qualquer controle: o motor só traz as setas ligadas aos menus.
func _controle_menu() -> void:
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new(); e.device = -1; e.button_index = q[1]
		if not InputMap.action_has_event(q[0], e): InputMap.action_add_event(q[0], e)
func prepara_controles() -> void:
	InputMap.load_from_project_settings(); _controle_menu()
	if not dois:      # sozinho, qualquer controle ligado serve: no celular o primeiro nem sempre é o número 0
		for a: StringName in InputMap.get_actions():
			for e: InputEvent in InputMap.action_get_events(a): if e is InputEventJoypadButton or e is InputEventJoypadMotion: e.device = -1
	for a: String in TECLAS2:
		var b := a + "_2"
		if InputMap.has_action(b): InputMap.erase_action(b)
		InputMap.add_action(b, InputMap.action_get_deadzone(a))
		if not dois: continue
		for e: InputEvent in InputMap.action_get_events(a):
			if e is InputEventKey:
				if e.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER]: InputMap.action_erase_event(a, e)
			else: var c: InputEvent = e.duplicate(); c.device = 1; InputMap.action_add_event(b, c); var d: InputEvent = e.duplicate(); d.device = 0; InputMap.action_erase_event(a, e); InputMap.action_add_event(a, d)
		var t := InputEventKey.new(); t.physical_keycode = TECLAS2[a]; InputMap.action_add_event(b, t)

func avancado() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func inicia_copa() -> void:
	modo = "copa"; copa_etapa = 0; copa_pontos = {}; copa_vit = {}; copa_ult = {}
	var r: Array = PILOTOS.keys(); r.erase(piloto); r.shuffle(); r = r.slice(0, 7); r.append(piloto)   # os mesmos 7 rivais na copa inteira
	for k in r: copa_pontos[k] = 0
	pista = copa_pistas()[0]; hora = ""

func copa_soma(T: Array) -> void:
	for i in T.size(): var id: String = T[i][0]; copa_pontos[id] = int(copa_pontos.get(id, 0)) + int(T[i][3]); copa_ult[id] = i + 1; copa_vit[id] = int(copa_vit.get(id, 0)) + int(i == 0)
## Classificação da copa. No empate de pontos vale quem venceu mais etapas e, depois, quem chegou na frente na última.
func copa_ordem() -> Array:
	var o: Array = copa_pontos.keys()
	o.sort_custom(func(a, b):
		if copa_pontos[a] != copa_pontos[b]: return copa_pontos[a] > copa_pontos[b]
		if copa_vit.get(a, 0) != copa_vit.get(b, 0): return copa_vit.get(a, 0) > copa_vit.get(b, 0)
		return copa_ult.get(a, 9) < copa_ult.get(b, 9))
	return o
func proxima_etapa() -> bool:
	copa_etapa += 1
	if copa_etapa >= copa_pistas().size(): return false
	pista = copa_pistas()[copa_etapa]
	return true

func recorde(id: String, t: float) -> bool:
	var ch := id + ("_t" if modo == "tempo" else "")
	if not cfg.recordes.has(ch) or t < float(cfg.recordes[ch]):
		tinha_recorde = cfg.recordes.has(ch); cfg.recordes[ch] = t; salva(); return true
	return false

static func tempo(t: float) -> String:
	if t <= 0.0 or t > 5999.0: return "--:--.--"
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

var indo_correr := false        # a corrida está carregando
func ir_corrida() -> void:
	indo_correr = true
	if modo == "livre" and not pista in LIVRES: pista = LIVRES[0]
	elif modo != "livre": pista = corrivel()
	_troca("res://cenas/corrida.tscn", info(pista)[0], info(pista)[1])
## A pista escolhida, se nela dá para correr. A cidade aberta só existe no mundo livre, e a rua do mapa, só depois de escolhida.
func corrivel() -> String: return pista if pista in PISTAS or pista == "rua" and receita.size() else PISTAS[0]
func ir_abertura() -> void:
	if modo == "livre": modo = "passeio"      # senão o Marco Zero viria com o bairro inteiro
	_troca("res://cenas/abertura.tscn", "Frevo Kart", "")
## A última imagem da abertura fica na tela enquanto o menu nasce por baixo dela.
func sai_da_abertura(im: Image, som: AudioStreamPlayer) -> void:
	get_tree().root.gui_disable_input = true; hora = ""; var cl := CanvasLayer.new(); cl.layer = 55; add_child(cl); var r := TextureRect.new(); r.texture = ImageTexture.create_from_image(im); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(r); som.reparent(cl); create_tween().tween_property(som, "volume_db", -60.0, .5)
	await get_tree().process_frame; get_tree().change_scene_to_file("res://cenas/menu.tscn"); for i in 6: await get_tree().process_frame
	var tw := create_tween(); tw.tween_property(r, "modulate:a", 0.0, .6); await tw.finished; get_tree().root.gui_disable_input = false; cl.queue_free()
func ir_menu() -> void:
	indo_correr = false; chegou_a_pe = false; salva(); _troca("res://cenas/menu.tscn", "Frevo Kart", "")

var _vez := 0      # se pedirem outra cena no meio de uma carga, a última vale
func _troca(cena: String, titulo: String, sub: String) -> void:
	_vez += 1; var v := _vez; var abre := cena.ends_with("abertura.tscn"); var correndo := not cena.ends_with("menu.tscn") and not abre
	get_tree().paused = false
	Som.para_tudo()
	if _tela: _tela.queue_free()
	_tela = CanvasLayer.new(); _tela.layer = 50; add_child(_tela)
	var c: Control = preload("res://scripts/tela_carga.gd").new()
	c.titulo = titulo; c.sub = sub; c.pista = pista if correndo else ""; if correndo and Rede.correndo(): c.pediu = Rede.pediu
	_tela.add_child(c); var velha := get_tree().current_scene
	if velha is Node3D and velha.get("karts") != null: velha.process_mode = Node.PROCESS_MODE_DISABLED; velha.hide()      # a rua que ficou para trás não corre nem se desenha por baixo desta tela: sobra máquina para carregar a próxima
	await get_tree().process_frame
	await get_tree().process_frame
	if v != _vez: return
	# carrega o modelo da pista em segundo plano, com progresso real
	var ergue := correndo and pista == "rua"; var cidade := correndo and pista == "cidade" and modo == "livre"; var alvo := "res://modelos/pista_%s.glb" % ("recife_antigo" if abre else MODELO.get(pista, pista) if correndo and not ergue else PISTAS[0])
	if ergue:      # Corra na sua rua: em vez de carregar, constrói
		if obra == null or obra.receita.get("chave", "") != receita.chave or obra.erro != "":
			if obra: obra.larga()
			obra = Obra.comeca(receita)
		while not obra.pronto and obra.erro == "":
			c.progresso = .02 + obra.andamento * .62; c.etapa = obra.etapa; await get_tree().process_frame
			if v != _vez: return
		if obra.erro != "": push_error("rua: " + obra.erro); pista = PISTAS[0]; _troca("res://cenas/menu.tscn", "Frevo Kart", ""); return
		while not obra.entrega(7.0):
			c.progresso = .64 + .2 * obra.parte(); c.etapa = "Abrindo a rua"; await get_tree().process_frame
			if v != _vez: return
	elif cidade:      # a cidade inteira: ergue o que se vê de onde se sai; o resto sobe enquanto se dirige
		if aberta: aberta.larga()
		aberta = CidadeAberta.comeca({"lugar": lugar})
		while not aberta.acabou():
			c.progresso = .02 + aberta.andamento() * .8; c.etapa = aberta.etapa; await get_tree().process_frame
			if v != _vez: return
		aberta.espera(); if aberta.erro != "": push_error("cidade: " + aberta.erro); modo = "livre"; pista = LIVRES[0]; _troca("res://cenas/menu.tscn", "Frevo Kart", ""); return
	else: ResourceLoader.load_threaded_request(alvo, "", true)      # texturas, materiais e malhas em vários núcleos
	var bairro := "res://modelos/livre_%s.glb" % pista if correndo and modo == "livre" and not cidade else ""
	if bairro != "": ResourceLoader.load_threaded_request(bairro, "", true)
	var pr := []
	while not ergue and not cidade and ResourceLoader.load_threaded_get_status(alvo, pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		c.progresso = pr[0] * 0.8; await get_tree().process_frame
		if v != _vez: return
	var guarda = [ResourceLoader.load_threaded_get(alvo) if not ergue and not cidade else null]
	if bairro != "":
		while ResourceLoader.load_threaded_get_status(bairro, pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			c.progresso = .5 + pr[0] * 0.35; await get_tree().process_frame
			if v != _vez: return
		guarda.append(ResourceLoader.load_threaded_get(bairro))
	c.progresso = 0.85; await get_tree().process_frame; await get_tree().process_frame
	if v != _vez: return
	_alivio = 0; _ruim = 0; get_tree().paused = false; get_tree().change_scene_to_file(cena)
	for i in 4: await get_tree().process_frame
	while abre and v == _vez and get_tree().current_scene and "feito" in get_tree().current_scene and get_tree().current_scene.feito < 1.0: c.progresso = .85 + .15 * float(get_tree().current_scene.feito); await get_tree().process_frame
	guarda = null
	if v != _vez: return
	c.progresso = 1.0
	var tw := create_tween(); tw.tween_property(c, "modulate:a", 0.0, 0.35)
	await tw.finished
	if v != _vez: return
	if is_instance_valid(_tela): _tela.queue_free()
	_tela = null
## Aviso de conquista: uma placa que desce no alto da tela, uma de cada vez.
var _avisos := []; var _placa_c: Control
func _avisa_conquista(id: String) -> void: _avisos.append(id); if _placa_c == null: _proxima_conquista()
func _proxima_conquista() -> void:
	if _avisos.is_empty(): _placa_c = null; return
	if _cam_c == null: _cam_c = CanvasLayer.new(); _cam_c.layer = 60; add_child(_cam_c)
	_placa_c = preload("res://scripts/placa_conquista.gd").new(); _placa_c.id = _avisos.pop_front(); _placa_c.acabou.connect(_proxima_conquista); _cam_c.add_child(_placa_c); Som.toca("manobra", 1.15, -3.0)
var _cam_c: CanvasLayer
