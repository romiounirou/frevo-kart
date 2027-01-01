extends Node
## Jogo em rede: a sala, quem está nela e o caminho das mensagens.
## Quem cuida da sala é o juiz (o "dono"); os outros falam só com ele. Cada aparelho dirige o próprio kart e decide o que acontece com ele;
## o dono cuida dos rivais da máquina, da largada, da ordem de chegada e do placar. Se ele sai ou some, a próxima pessoa assume e a corrida continua: scripts/resgate.gd.
## O fio é scripts/tomada.gd: UDP direto, na rede local ou por endereço digitado; pela internet, por um código, com scripts/tunel.gd e o serviço da pasta servico/.

signal mudou                    # a sala ou as pessoas mudaram
signal achou                    # a lista de salas por perto mudou
signal entrou                   # a sala aceitou este aparelho
signal virou(recado: String)    # a sala mudou de mãos, ou este aparelho perdeu ou reencontrou a ligação com ela
signal caiu(motivo: String)     # acabou sem que ninguém daqui tenha pedido
signal falou(q: int, i: int)    # alguém da sala soltou uma das frases de FALAS

const PORTA := Porteiro.PORTA   # a partida
const PROCURA := 24811          # a pergunta "tem sala aí?"
const PROTOCOLO := 3            # muda quando as mensagens mudam
const MAX := 8
const PERGUNTA := "FREVOKART?"
const MODOS := ["rapida", "copa", "eliminacao", "batalha", "moedas"]
const ACESSOS := ["casa", "codigo", "todos"]      # quem entra: só quem está nesta rede; também quem tiver o código; ou qualquer pessoa, pela lista de salas abertas
const VIAS := ["casa", "direta", "turno", "posto"]      # por onde vai a conversa com cada um: scripts/tunel.gd
const LARGA_EM := 5.8           # segundos entre todos prontos e o "É frevo!"
const ESPERA_CARGA := 75.0      # passado isto, a corrida larga sem quem ainda está carregando
## quanto silêncio ainda não é queda, em ms: na sala a pessoa pode sair do jogo para mandar o código a alguém; correndo, sete segundos já são queda
const PACIENCIA := {"sala": 30000, "carga": 25000, "corrida": 7000}
const SONO := {"sala": 90000, "carga": 60000, "corrida": 1200}      # por quanto tempo o jogo de alguém pode ficar parado, com outro aplicativo na frente, e a pessoa ainda contar como presente. Na carga é a rua que o para
const GUARDA := {"sala": 20000, "corrida": 12000}      # na sala, por quanto tempo se guarda a vaga de quem caiu; na corrida, por quanto tempo a chegada espera por ele
const GUARDADA := "user://sala.json"      # a última sala, para voltar a ela se o jogo fechar sozinho

var papel := ""                 # "", "dono" ou "convidado"
var porta := PORTA
var sala := {}                  # modo, classe, pista, hora, copa, maquina, fase ("sala" ou "corrida"), nome, acesso, codigo, heranca (com ela outra pessoa assume o código), larga (a hora em que a corrida começa sozinha, ou 0)
var era := 0                    # quantas vezes a sala mudou de mãos
var gente := {}                 # aparelho → {nome, piloto, pecas, pronto, movel, rtt, via, longe (caiu e pode voltar), corre, ip, selo}; o 1 é o dono
var grade := []                 # quem larga nesta corrida, na ordem: {id, dono, pessoa, nome, pecas, selo}; dono é quem dirige agora, selo é de quem é o kart
var numero := 0                 # conta as corridas da sala: mensagem de corrida passada é descartada
var t0 := INF                   # hora da largada, no relógio do dono
var corrida: CorridaRede        # a corrida em andamento, quando já está montada
var porta_procura := PROCURA    # os testes trocam, para caber mais de uma sala na mesma máquina
var ultimo := ""                # por que a última sala acabou, para o menu contar
var salas := {}                 # salas achadas por perto: id → {nome, ip, porta, gente, modo, pista, fase, era, quem, v, visto}
var resgate: Resgate            # procurando a sala perdida, ou as pessoas dela
var _eu := 1; var _dentro := false; var _longe := {}; var _barrados := []; var _marcas := {}; var _id_sala := ""; var _c := {}; var _ja := false; var _guardado := {}      # _longe: quem caiu, e quando; _c: a última corrida que o dono mandou montar; _ja: a rua daqui já apareceu
var meu_kart := -1; var _disse := false; var _devo := {}; var _mudo := false      # meu_kart: o lugar deste aparelho na grade, que não muda durante a corrida; _disse: quem cuida da sala já sabe que a rua daqui apareceu; _devo: o que mudou aqui depois da apresentação e antes da resposta; _mudo: voltei à sala, e ainda não sei onde está o meu kart

func ativa() -> bool: return papel != ""
func dono() -> bool: return papel == "dono"
func eu() -> int: return _eu if ativa() else 1
## Quem é quem. De um segredo sorteado sai uma corrente de contas sem volta, e a ponta dela é a assinatura deste aparelho, que todos conhecem. Cada vez que ele se apresenta, mostra o elo anterior.
## Quem já cuidou da sala viu os elos gastos, mas não sabe achar o próximo: não pode voltar no lugar de outra pessoa.
const ELOS := 300
var _segredo := ""; var _gasto := 0; var _corrente := PackedStringArray(); var _elos := {}      # _elos: assinatura → o último elo que cada um mostrou
static func _elo(x: String) -> String: return x.sha256_text().left(32)
func _poe_segredo(s: String, gasto := 0) -> void:
	_segredo = s; _gasto = gasto; _elos = {}; _corrente = PackedStringArray([s])
	for i in ELOS: _corrente.append(_elo(_corrente[i]))
func selo() -> String: return _corrente[ELOS].left(16) if _corrente.size() else ""
## De quem é este elo, ou "" se ele não vale: já foi mostrado, ou é de outra corrente.
func _de_quem(v: Dictionary) -> String:
	var x := Crivo.txt(v.get("elo"), 32); var n := Crivo.num(v.get("gasto"), 0, 0, ELOS); if x.length() != 32 or n < 1: return ""
	var y := x; var antes := {}; for i in n: y = _elo(y); antes[y] = true
	var s := y.left(16); if s == selo() or _elos.has(s) and not antes.has(_elos[s]): return ""
	_elos[s] = x; return s
## Os outros aparelhos ligados agora.
func _aqui() -> Array: return gente.keys().filter(func(q): return q != 1 and not gente[q].longe)
func versao() -> String: return str(ProjectSettings.get_setting("application/config/version", "?"))
func _m() -> SceneMultiplayer: return multiplayer as SceneMultiplayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var m := _m(); m.server_relay = false; m.auth_callback = _apresenta; m.auth_timeout = 12.0
	m.peer_authenticating.connect(func(q: int): _m().send_auth(q, _cartao().to_utf8_buffer()))
	m.peer_disconnected.connect(_foi_embora)
	m.connected_to_server.connect(_cheguei)
	m.connection_failed.connect(func(): _sem_fio.call_deferred(_tom)); m.server_disconnected.connect(func(): _sem_fio.call_deferred(_tom))

# ------------------------------------------------------------------ transporte
var _tom: Tomada
func _fase_do_fio() -> String: return "sala" if grade.is_empty() else "carga" if t0 == INF else "corrida"
func _acerta_sono() -> void: if _tom: var f := _fase_do_fio(); _tom.sono = 8000 if f == "sala" and publica() else SONO[f]
var _longe_da_tela := false     # outro aplicativo está na frente deste jogo
var _saiu_em := 0.0             # desde que hora do sistema: o relógio do jogo pode parar com a tela apagada
var _ficou := {}                # aparelhos que não estavam na tela quando a corrida começou: recebem a rua quando voltarem
## O celular avisa quando outro aplicativo toma a tela, e o jogo avisa a sala antes de parar: ninguém espera uma largada por quem não está ali.
func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_PAUSED and _tom and _dentro:
		_saiu_em = Time.get_unix_time_from_system()
		if t0 != INF or dono() and grade.size(): _tom.sono = SONO.corrida      # correndo, o silêncio diz tudo; e quem cuida da sala não pode parar a corrida dos outros
		if t0 == INF: _longe_da_tela = true; muda_eu({"ausente": true})      # antes da largada, a ligação continua de pé: na volta é só pegar o kart
	elif q == NOTIFICATION_APPLICATION_RESUMED:
		if _saiu_em > 0.0: Diario.anota("saí da tela por %d s" % roundi(clampf(Time.get_unix_time_from_system() - _saiu_em, 0.0, 86400.0))); _saiu_em = 0.0
		_acerta_sono(); if _longe_da_tela: _longe_da_tela = false; muda_eu({"ausente": false})
func _paciencia(qual: String) -> void: if _tom: _tom.sono = SONO[qual]; _tom.paciencia(PACIENCIA[qual], PACIENCIA.sala if qual == "sala" and dono() else PACIENCIA.corrida, 3000 if dono() else 8000 if qual == "sala" else 2000); _tom.passo = (5 if Jogo.movel() else 3) if qual == "corrida" else 16 if Jogo.movel() else 8      # no celular, menos olhadas: cada uma acorda o processador
## Há quantos segundos o aparelho não dá sinal de vida.
func mudo(q: int) -> float: return _tom.mudo(q) if _tom and q != eu() else 0.0
var _saindo := []               # fios antigos se despedindo, cada um na sua linha de execução: a tela de quem corre não espera por eles
func _liga(x: Tomada) -> void: _larga_fio(); _tom = x; _paciencia(_fase_do_fio()); _m().auth_timeout = 12.0 if x._is_server() else 200.0; multiplayer.multiplayer_peer = x      # quem bate espera mais: do outro lado, a pessoa pode ter ido mandar o código
func _larga_fio() -> void:
	_dentro = false; var v := _tom; _tom = null; if v == null: return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); solta(v)
func solta(v: Tomada) -> void: var t := Thread.new(); t.start(func(): v.close()); _saindo.append(t)
func _varre(espera := false) -> void:
	for t: Thread in _saindo.duplicate(): if espera or not t.is_alive(): t.wait_to_finish(); _saindo.erase(t)
	Porteiro.varre(espera)

# ------------------------------------------------------------------ abrir, entrar e sair
var _entrando := 0.0; var _alvo := ""; var _batendo := 0.0
var rtt: float: get = _volta
func _volta() -> float: return _tom.volta if _tom else 0.0
## Este aparelho está numa corrida da sala?
func correndo() -> bool: return ativa() and grade.size() > 0
func fase_atual() -> String: return "" if not ativa() else "entrando" if _entrando > 0.0 else str(sala.get("fase", "sala"))
func abre(onde := PORTA, anuncia := true, acesso := "") -> bool:
	sai(); var p: MultiplayerPeer = null; for t: Thread in _saindo: t.wait_to_finish()      # a sala anterior pode ainda estar com a porta
	_saindo.clear()
	for i in 6:      # outra cópia do jogo pode estar usando a porta de sempre
		porta = onde + i * 10; var x := Tomada.new(); if _livre(porta) and x.serve(porta, MAX + 2): p = x; break      # duas vagas a mais, para poder dizer "está cheia"
	if p == null: ultimo = "Não consegui abrir a sala. Outro programa pode estar usando a porta %d." % onde; return false
	_poe_segredo(_novo_segredo()); papel = "dono"; _eu = 1; _liga(p); _dentro = true; ultimo = ""; _dif = 0.0; gente = {1: _ficha()}
	var modo: String = Jogo.modo if Jogo.modo in MODOS else "rapida"
	sala = {"id": "%08x" % (randi() ^ Time.get_ticks_usec()), "nome": nome_de(1), "modo": modo, "classe": Jogo.classe, "pista": Jogo.pista if Jogo.pista != "rua" or Jogo.receita.size() else Jogo.PISTAS[0], "rua": TelaRua.ficha(Jogo.receita) if Jogo.pista == "rua" else {}, "hora": "", "copa": Jogo.copa_qual, "maquina": true, "fase": "sala", "acesso": ("codigo" if Jogo.cfg.sala_porta else "casa") if servico() == "" else Jogo.cfg.sala_acesso if Jogo.cfg.sala_acesso in ACESSOS else "codigo", "codigo": "", "heranca": "", "larga": 0.0, "resta": 0.0, "anonima": false, "fora": []}
	if acesso != "": sala.acesso = acesso
	sala.anonima = publica(); _sem_rua()
	Diario.anota("abri uma sala para %s" % {"casa": "quem está no mesmo Wi-Fi", "codigo": "quem tiver o código", "todos": "qualquer pessoa"}[sala.acesso])
	_ouve(anuncia); _poe_na_internet(); _guarda_sala(); entrou.emit(); mudou.emit(); return true
static func _livre(p: int) -> bool: var u := PacketPeerUDP.new(); var r := u.bind(p) == OK; u.close(); return r
func entra(ip: String, p: int) -> bool:
	sai(); _poe_segredo(_novo_segredo())
	if not _bate_casa(ip, p): ultimo = "Não entendi o endereço %s." % _alvo; return false
	papel = "convidado"; ultimo = ""; _entrando = 9.0; _dif = 0.0; _acertado = false; return true
## Entra numa sala da internet pelas letras dela. onde: o serviço que veio no convite, se não for o deste jogo.
func entra_codigo(cod: String, onde := "") -> bool:
	sai(); _srv = onde if onde != servico() else ""; _poe_segredo(_novo_segredo()); sala = {"codigo": cod}; _alvo = cod
	if not _bate_codigo(): sala = {}; ultimo = SEM_SERVICO; return false
	papel = "convidado"; ultimo = ""; _entrando = 12.0 if direta() else 25.0; _batendo = 0.0; _dif = 0.0; _acertado = false; return true
const SEM_SERVICO := "O código de cinco letras precisa do serviço de salas, que este jogo ainda não tem ligado. Se ele veio num convite, copie a mensagem inteira e toque em Colar."
func _bate_casa(ip: String, p: int) -> bool:
	_alvo = "%s:%d" % [ip, p]; var x := Tomada.new(); if not x.bate(ip, p): return false
	porta = p; _liga(x); return true
func _bate_codigo() -> bool:
	var e := Porteiro.le(sala.codigo); if e.size(): return _bate_casa(e.ip, e.porta)
	if servico() == "": return false
	var x := Tomada.new(); if not x.bate_tunel(Tunel.new(servico(), false, sala.codigo, {"p": PROTOCOLO, "v": versao()})): return false
	_liga(x); return true
func sai(guarda := false) -> void:
	_buscando = false; avulsa = false; _srv = ""; _ouve(false); if resgate: fim_do_resgate()
	if papel == "": return
	if _dentro: Diario.anota("saí da sala")
	_dz = {}; var segue := _aqui().size() > 0; papel = ""; _eu = 1; era = 0; _entrando = 0.0; sala = {}; gente = {}; grade = []; t0 = INF; corrida = null; _espera = -1.0; _c = {}; _ja = false; _longe = {}; _barrados = []; _guardado = {}; _mudo = false; _devo = {}; _dentro = false
	_fecha_portao(); _chave = -1; _marcas = {}; _tfala = {}; _npres = 0; _tplacar = 0.0; if _tom: _tom.segue = segue; _larga_fio()
	_calados = {}; _erradas = {}; pergunta_porta = false; _sem_servico = 0; _longe_da_tela = false; _ficou = {}; if not guarda and FileAccess.file_exists(GUARDADA): DirAccess.remove_absolute(GUARDADA)
func _exit_tree() -> void: sai(); _varre(true)
func _nao_achei() -> String:
	if resgate and resgate.volta: return "Aquela sala não está mais aberta."
	if direta(): return "Não achei a sala %s. Confira as letras e se quem a abriu ainda está nela. No mesmo Wi-Fi ela aparece sozinha na lista." % escrito(sala.codigo)
	if sala.get("codigo", "") != "":
		var n := _tom.na_internet() if _tom else {}; if n.get("fim", 0) > 0: return n.erro
		if n.get("estado", "") != "dentro": return "Não consegui falar com o serviço de salas. Confira se este aparelho está com internet."
		return "Os dois aparelhos se acharam, mas as redes não deixaram a conversa passar. Tente pelo 4G ou por outro Wi-Fi." if n.get("conhece", false) else "A sala %s existe, mas quem a abriu não está com o jogo na tela. Peça para voltar ao jogo e tente de novo." % sala.codigo
	return "Não achei a sala em %s. Confira o endereço e se os aparelhos estão no mesmo Wi-Fi." % _alvo + (" Se o Wi-Fi estiver sem internet, desligue os dados móveis deste celular." if Jogo.movel() else "")
## Esperando quem abriu a sala voltar para a tela do jogo?
func espera_dono() -> bool:
	if _entrando <= 0.0 or _tom == null or _batendo < 5.0: return false
	if _tom.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: return true      # o aparelho atende, mas o jogo dele não responde
	var n := _tom.na_internet(); return n.get("estado", "") == "dentro" and not n.get("conhece", false)
func _cai(m: String) -> void:
	if papel == "": return
	var busca := _buscando; sai(resgate != null and resgate.volta); if busca: _busca_sala(); return      # "Jogar agora": aquela sala não deu, tenta a próxima
	ultimo = m; caiu.emit(m); Diario.anota("fiquei de fora: " + _sem_rastro(m))
	var c := get_tree().current_scene; if (c and c.get("karts") != null) or Jogo.indo_correr: Jogo.ir_menu()

# ------------------------------------------------------------------ a sala continua: quem cai volta, e se o dono some alguém assume
static func _novo_segredo() -> String: return Crypto.new().generate_random_bytes(16).hex_encode()
## Quem assume se o dono sumir: primeiro quem está correndo; entre eles, quem os outros alcançam sem desvio, quem está em outra casa (a queda pode ter sido da casa inteira), quem responde depressa e computador antes de celular; no empate, a ordem da lista. Todos fazem a mesma conta, com a última lista que o dono mandou.
func fila() -> Array:
	var l := _aqui(); var dir := direta(); var fora := l.any(func(q): return gente[q].via != "casa"); var p := func(q: int) -> int: return l.find(q) * .5 + (6 if fora and gente[q].via == "casa" else 0) + (0 if gente[q].corre else 100) + (10 if gente[q].movel else 0) + (15 if gente[q].via in ["turno", "posto"] else 0) + roundi(minf(gente[q].rtt, .4) * 40.0) + (1000 if dir and gente[q].porta == "" else 0)      # sem serviço, quem não tem porta aberta não pode ser achado pelos outros
	var o := l.duplicate(); o.sort_custom(func(a, b): return p.call(a) < p.call(b)); return o
## O fio se rompeu, ou nem chegou a se formar.
func _sem_fio(x: Tomada) -> void:
	if papel != "convidado" or x == null or x != _tom: return
	if resgate == null and not _dentro: _cai(_nao_achei()); return
	if resgate == null:
		resgate = Resgate.new(fila().find(_eu), x.adeus); procura(true); if x.dormiu: resgate.vez += 6.0      # foi este aparelho que parou: a sala deve continuar lá, com outra pessoa
		virou.emit("" if x.adeus else "Sua ligação com a sala caiu."); _tcaiu = Time.get_ticks_msec(); Diario.anota("quem cuidava da sala saiu" if x.adeus else "caiu a ligação com a sala" + (": este jogo ficou parado" if x.dormiu else ""))
	_larga_fio(); mudou.emit()
func fim_do_resgate() -> void: resgate = null; procura(false)
## Só, mas cuidando da sala, este aparelho achou outra pessoa que também cuida dela: volta a ser convidado.
func viro_convidado() -> void:
	_ouve(false); if _tom: _tom.segue = true
	_larga_fio(); papel = "convidado"; _acertado = false; resgate = Resgate.new(1); _tcaiu = Time.get_ticks_msec(); Diario.anota("outra pessoa já cuida da sala"); mudou.emit(); virou.emit("")
## Este aparelho passa a cuidar da sala. O relógio, a pista e o placar continuam; os karts de quem ainda não voltou ficam com a máquina daqui.
func assume() -> void:
	var x: Tomada = null
	for p in ([_reserva] if _reserva else []) + range(PORTA, PORTA + 120, 10): var y := Tomada.new(); porta = p; if _livre(porta) and y.serve(porta, MAX + 2): x = y; break
	if x == null: resgate.vez += 5.0; return
	var velho := _eu; var saiu := nome_de(1) if velho != 1 else ""; var foi := resgate.adeus; var g := {1: gente[velho]}; var ag := Time.get_ticks_msec(); _longe = {}
	for q in gente: if q != velho and q != 1: g[q] = gente[q]
	if velho != 1 and not foi: g[-1 - era] = gente[1]      # quem cuidava da sala também pode voltar, como qualquer pessoa
	for q in g: if q != 1: g[q].longe = true; _longe[q] = ag
	gente = g; gente[1].longe = false; gente[1].pronto = false; gente[1].ausente = false; _ficou = {}; era += 1; papel = "dono"; _eu = 1; _mudo = false; x.base = _dif; _liga(x); _dentro = true; _ouve(true); _carregou = {1: true} if _ja and grade.size() else {}
	for q in grade: q.dono = 1; q.pessoa = q.selo != "" and q.selo == selo()      # o daqui volta a ser daqui, mesmo se a máquina o segurava
	if grade.is_empty(): sala.fase = "sala"
	elif t0 == INF and _ja: _espera = 12.0; _curta = true; esperando = _longe.keys().filter(func(q): return gente[q].corre).map(func(q): return nome_de(q))      # quem caiu durante a carga tem este tempo para voltar; depois a corrida larga sem ele
	_barrados = Crivo.lista(sala.get("fora"), 32).duplicate(); if direta(): _chave = Porteiro.le(sala.codigo).chave; sala.codigo = gente[1].porta      # o código passa a ser o da porta daqui
	_poe_na_internet(); resgate = Resgate.new(-1, false, true) if gente.size() > 1 else null; if resgate == null: procura(false)
	if corrida: corrida.virou()
	Diario.anota("passei a cuidar da sala, %.1f s depois" % [(Time.get_ticks_msec() - _tcaiu) * .001])
	_publica(); _guarda_sala(); virou.emit("" if saiu == "" else ("%s saiu. Agora a sala é sua." if foi else "%s caiu. Agora a sala é sua.") % saiu)
## O kart que é desta pessoa na corrida de agora, ou -1.
func _kart_de(s: String) -> int:
	for i in grade.size(): if s != "" and grade[i].selo == s: return i
	return -1
## Alguém que acabou de cair ainda pode voltar para esta corrida?
func volta_ja() -> bool: var ag := Time.get_ticks_msec(); return _longe.keys().any(func(q): return gente.has(q) and gente[q].corre and ag - int(_longe[q]) < GUARDA.corrida)
## Quem chegou é quem caiu há pouco: fica com o mesmo lugar na lista.
func _de_volta(q: int, antes: int, d: Dictionary) -> void:
	if not gente[antes].longe: _tom.tira(antes)      # a ligação antiga ainda nem tinha sido dada como perdida
	_longe.erase(antes); _carregou.erase(antes); _marcas.erase(antes); var g := {}
	for x in gente: g[q if x == antes else x] = gente[x]
	gente = g; gente[q] = _confere(d, gente[q]); gente[q].longe = false; _sem_repetir(q)
## Cada um no seu lugar: na corrida, se há um kart esperando por ele; na sala, se não há.
func _situa(q: int, v: Dictionary) -> void:
	var i := _kart_de(gente[q].selo); var la: bool = v.get("n") is int; var mesma: bool = la and v.n == numero and grade.size() > 0
	if mesma and i >= 0 and era > 0 and t0 == INF and v.get("t0") is float and is_finite(v.t0) and absf(v.t0 - agora()) < 120.0:      # a largada foi dada enquanto este aparelho ainda carregava
		t0 = v.t0; esperando = []; _espera = -1.0; _paciencia("corrida"); for x in _carregou: if x != 1: _larga.rpc_id(x, numero, t0)
	if sala.fase != "corrida" or i < 0:
		if la: _leva.rpc_id(q, "sala")
	elif mesma and t0 != INF and not Crivo.sim(v.get("ja")): _segura(i); _poe_a_par(q, -1)      # todos já correm, e a rua dele ainda está sendo montada: recebe o kart quando avisar que ela apareceu
	elif mesma:      # quem dormiu, ou não estava aqui na hora desta largada, tem o kart no lugar errado
		_entrega(q, i, Crivo.sim(v.get("dormi")) or t0 != INF and not (v.get("t0") is float and absf(v.t0 - t0) < .01)); if Crivo.sim(v.get("ja")): _carregou[q] = true; if t0 == INF: _confere_carga()
	else:      # o jogo fechou e abriu de novo: monta a rua e só então recebe o kart. Até lá, quem guia é a máquina
		_segura(i); var c := _c.duplicate(true); c.grade[i].dono = q; c.grade[i].pessoa = true; _comeca.rpc_id(q, Crivo.espreme(c))
## A máquina guia o kart até a pessoa voltar.
func _segura(i: int) -> void: if grade[i].pessoa: var f := ["segura", i]; _na_grade(f); fatos([f]); if corrida: corrida.fato(f, 1)
## O kart volta para as mãos de quem é dele. do_zero: o que o aparelho tem na memória não vale, e ele recebe junto onde o kart está.
func _entrega(q: int, i: int, do_zero: bool) -> void:
	grade[i].dono = q; grade[i].pessoa = true; gente[q].corre = true; var f := ["volta", i, q]
	for x in _outros(q): _fatos.rpc_id(x, numero, [f])
	if corrida: corrida.fato(f, 1)
	_poe_a_par(q, i if do_zero else -1)
## Conta a alguém como está a corrida. i: o kart que vai junto, inteiro, no lugar em que está agora; -1, nenhum.
func _poe_a_par(q: int, i: int) -> void:
	var r := {"quem": grade.map(func(g): return [g.dono, g.pessoa]), "t0": t0}; if corrida: r.merge(corrida.resumo(i))
	_retoma.rpc_id(q, numero, Crivo.espreme(r))
@rpc("authority", "call_remote", "reliable")
func _retoma(n: int, b: PackedByteArray) -> void:
	var r = Crivo.abre(b); if not r is Dictionary: return
	var l = r.get("quem"); if n != numero or grade.is_empty() or not (l is Array and l.size() == grade.size()): return
	for i in l.size(): if l[i] is Array and l[i].size() == 2 and l[i][0] is int and l[i][1] is bool: grade[i].dono = l[i][0]; grade[i].pessoa = l[i][1]
	if r.get("t0") is float and is_finite(r.t0): t0 = r.t0; esperando = []; _paciencia("corrida")
	_mudo = false
	if corrida: corrida.retoma(r)
	else: _guardado = r
## O que o dono conta sobre quem dirige cada kart vale também para a grade: é dela que sai a próxima sala, se ele sumir.
func _na_grade(f: Array) -> void:
	match f[0]:
		"assume": grade[f[1]].dono = 1; grade[f[1]].pessoa = false; grade[f[1]].selo = ""
		"segura": grade[f[1]].dono = 1; grade[f[1]].pessoa = false
		"volta": grade[f[1]].dono = f[2]; grade[f[1]].pessoa = true
		"selo": grade[f[1]].selo = f[2]      # a mesma pessoa, com outra senha
var _pguarda := ""
## O jogo pode fechar sozinho (bateria, falta de memória). Com isto guardado, ao abrir de novo ele sabe voltar para o mesmo lugar.
func _guarda_sala() -> void:
	_pguarda = gente[_eu].piloto if gente.has(_eu) else ""; var f := FileAccess.open(GUARDADA, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"id": sala.get("id", ""), "segredo": _segredo, "gasto": _gasto, "piloto": gente[_eu].piloto if gente.has(_eu) else Jogo.piloto, "codigo": sala.get("codigo", ""), "servico": _srv, "alvo": "" if dono() else _alvo, "portas": gente.values().map(func(f): return f.porta).filter(func(x): return x != ""), "nome": sala.get("nome", ""), "quando": int(Time.get_unix_time_from_system())}))
## A sala de onde este aparelho caiu há menos de dez minutos, ou {}.
func guardada() -> Dictionary:
	if ativa() or not FileAccess.file_exists(GUARDADA): return {}
	var d = Crivo.json(FileAccess.get_file_as_string(GUARDADA)); if not d is Dictionary or Crivo.txt(d.get("segredo")).length() != 32 or str(d.get("id", "")) == "": return {}
	return d if absf(Time.get_unix_time_from_system() - Crivo.num(d.get("quando"), 0, 0, 1 << 40)) < 600.0 else {}
func retorna() -> bool:
	var g := guardada(); if g.is_empty(): return false
	sai(true); _srv = url_servico(Crivo.txt(g.get("servico"), 120)); _poe_segredo(g.segredo, Crivo.num(g.get("gasto"), 0, 0, ELOS)); if Jogo.PILOTOS.has(g.get("piloto")): Jogo.piloto = g.piloto
	sala = {"id": str(g.id), "codigo": _codigo(g.get("codigo"))}; _alvo = str(g.get("alvo", "")); papel = "convidado"; ultimo = ""; _entrando = 20.0; _batendo = 0.0; _dif = 0.0; _acertado = false
	resgate = Resgate.new(-1); resgate.volta = true; resgate.portas = Crivo.lista(g.get("portas"), MAX).map(func(x): return Crivo.txt(x, 10)); procura(true); var e := endereco(_alvo) if ":" in _alvo else []; if e.size(): resgate._alvo = _alvo; resgate._tent = Time.get_ticks_msec(); _bate_casa(e[0], e[1])
	return true
## Endereço digitado: "192.168.0.12", "192.168.0.12:24810", "nome.exemplo", "[2804::1]:24810". Devolve [ip, porta] ou [].
static func endereco(x: String) -> Array:
	x = x.strip_edges().replace(" ", "").replace(",", ".").trim_prefix("http://").trim_suffix("/"); if x == "": return []
	var p := PORTA; var h := x
	if x.begins_with("["):
		var f := x.find("]"); if f < 0: return []
		h = x.substr(1, f - 1); x = x.substr(f + 1)
	elif x.count(":") == 1: h = x.get_slice(":", 0); x = ":" + x.get_slice(":", 1)
	else: x = ""
	if x != "": p = int(x.substr(1)) if x[0] == ":" and x.substr(1).is_valid_int() else 0
	if h == "" or p < 1 or p > 65535: return []
	var so_num := true
	for l in h: so_num = so_num and l in "0123456789."
	if so_num and not h.is_valid_ip_address(): return []
	return [h, p]
## Endereços deste aparelho na rede, o mais provável primeiro. Placas de máquina virtual, VPN e dados do celular vão para o fim.
static func meus_ips() -> Array:
	var r := []
	for i: Dictionary in IP.get_local_interfaces():
		var n := (str(i.get("friendly", "")) + " " + str(i.get("name", ""))).to_lower(); var k := 0
		for f in ["docker", "veth", "br-", "virbr", "vmnet", "vbox", "virtualbox", "vethernet", "hyper-v", "wsl", "tun", "tap", "utun", "zerotier", "tailscale", "hamachi", "rmnet", "ccmni", "pdp_ip", "bridge", "awdl", "llw", "p2p", "loopback"]: if n.contains(f): k = -50
		for f in ["wlan", "wi-fi", "wifi", "wlp", "wlo", "swlan", "ap0"]: if n.contains(f): k += 6
		for a: String in i.get("addresses", []):
			if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."): continue
			var b := int(a.get_slice(".", 1)); r.append([k + (30 if a.begins_with("192.168.") else 24 if a.begins_with("10.") else 20 if a.begins_with("172.") and b > 15 and b < 32 else 0), a])
	r.sort_custom(func(x, y): return x[0] > y[0]); var s := []
	for x in r: if not x[1] in s: s.append(x[1])
	return s

# ------------------------------------------------------------------ apresentação: jogo e versão conferem antes de qualquer outra mensagem
func _cartao(mais := {}) -> String:
	var d := {"jogo": "frevokart", "p": PROTOCOLO, "v": versao(), "cheia": dono() and _aqui().size() + 1 >= MAX}
	if dono(): d.merge({"id": sala.id, "era": era, "gente": 1 + _aqui().size(), "quem": selo()})      # é por aqui que quem ficou só reconhece a sala: scripts/resgate.gd
	elif por_portas(): d.k = _chave if _chave >= 0 else Porteiro.le(sala.codigo).chave
	d.merge(mais); return JSON.stringify(d)
func _recusa(d) -> String:
	if not d is Dictionary or Crivo.txt(d.get("jogo")) != "frevokart": return "Este endereço não é de uma sala do Frevo Kart."
	if Crivo.num(d.get("p")) != PROTOCOLO or Crivo.txt(d.get("v")) != versao(): return "A sala está na versão %s do jogo e este aparelho, na %s. Deixem os dois iguais." % [Crivo.versao(d.get("v")), versao()]
	if papel == "convidado" and Crivo.sim(d.get("sem_chave")): return "Esta sala só abre com o código. Peça a quem a abriu."
	if papel == "convidado" and Crivo.sim(d.get("so_casa")): return "Esta sala está aberta só para quem está na mesma rede. Quem a abriu pode mudar isso na linha Entra."
	return "A sala está cheia." if papel == "convidado" and Crivo.sim(d.get("cheia")) and resgate == null else ""      # quem caiu tem o lugar guardado
func _apresenta(q: int, dados: PackedByteArray) -> void:
	var d = Crivo.le(dados) if dados.size() < 600 else null; var e := _recusa(d)
	if e != "":
		if papel == "convidado" and resgate: _sem_fio.call_deferred(_tom)      # não era esta a porta: segue procurando nas outras
		elif papel == "convidado": _cai.call_deferred(e)
		return      # o dono só deixa o prazo vencer: quem chegou já leu o motivo
	var x := _tom.pela_porta(q) if dono() else ""; var nao := "" if x == "" else "so_casa" if sala.acesso == "casa" else "sem_chave" if portao() == "abriu" and not _tem_chave(Crivo.num(d.get("k"), -1, -1, 511), x) else ""
	if nao != "": _m().send_auth(q, _cartao({nao: true}).to_utf8_buffer()); return
	_id_sala = Crivo.txt(d.get("id"), 12); _m().complete_auth(q)

# ------------------------------------------------------------------ quem está na sala
## Numa sala aberta a qualquer pessoa ninguém lê o que os outros digitaram: cada um aparece com o nome do piloto.
func publica() -> bool: return sala.get("acesso", "") == "todos"
## E isso continua valendo se a sala deixa de ser de todos: quem entrou como desconhecido segue desconhecido.
func sem_nomes() -> bool: return publica() or sala.get("anonima", false)
func nome_de(q: int) -> String:
	var f: Dictionary = gente.get(q, {}); return str(f.nome) if f.get("nome", "") != "" and not sem_nomes() else Jogo.PILOTOS[f.get("piloto", "passista")][0]
func _ficha() -> Dictionary: return {"nome": limpa_nome(Jogo.cfg.get("apelido", "")), "piloto": Jogo.piloto if Carreira.piloto_livre(Jogo.piloto) else "passista", "pecas": Garagem.limpa(Jogo.cfg.kart), "pronto": false, "ausente": false, "movel": Jogo.movel(), "livres": Carreira.pilotos_livres(), "rtt": 0.0, "via": "casa", "longe": false, "corre": false, "ip": "", "selo": selo(), "porta": "", "vit": 0, "pede": _pedi}
static func limpa_nome(x) -> String:
	var r := ""
	for l in str(x).left(60).strip_edges(): if l.unicode_at(0) >= 32 and l.unicode_at(0) != 127 and r.length() < 12: r += l
	return r.strip_edges()
## As taças da sala: uma para quem chega na frente de todo mundo, a máquina inclusive. Quem conta é quem cuida da sala.
func venceu(q: int) -> void: if dono() and gente.has(q) and gente.size() > 1: gente[q].vit = mini(99, int(gente[q].vit) + 1); _publica_logo()
## O que vem de outro aparelho nunca é usado sem conferência. do_dono: a lista da sala, que traz também o que só ele sabe.
func _confere(d, antes := {}, do_dono := false) -> Dictionary:
	var f := {"nome": "", "piloto": "passista", "pecas": Garagem.limpa({}), "pronto": false, "ausente": false, "movel": false, "livres": [], "rtt": 0.0, "via": "casa", "longe": false, "corre": false, "ip": "", "selo": "", "porta": "", "vit": 0, "pede": ""}; f.merge(antes, true)
	if not d is Dictionary: return f
	if d.has("nome"): f.nome = limpa_nome(d.nome)
	if d.has("piloto") and Jogo.PILOTOS.has(str(d.piloto)): f.piloto = str(d.piloto)
	if d.has("pecas"): f.pecas = Garagem.limpa(d.pecas)
	if d.has("pede"): f.pede = Crivo.txt(d.pede, 24); if not f.pede in Jogo.PISTAS: f.pede = ""
	if d.has("porta"): var c := Crivo.txt(d.porta, 10); f.porta = c if Porteiro.le(c).size() else ""
	for k in ["pronto", "ausente", "movel"]: if d.has(k): f[k] = Crivo.sim(d[k])
	if d.get("livres") is Array: f.livres = d.livres.slice(0, 40).filter(func(x): return x is String and Jogo.PILOTOS.has(x))
	if not do_dono: return f
	if d.get("rtt") is float and is_finite(d.rtt): f.rtt = clampf(d.rtt, 0.0, 9.0)
	if d.get("via") in VIAS: f.via = d.via
	for k in ["longe", "corre"]: if d.has(k): f[k] = Crivo.sim(d[k])
	if d.get("ip") is String and Porteiro.da_casa(d.ip): f.ip = d.ip
	if d.get("selo") is String: f.selo = d.selo.left(16)
	f.vit = _num(d.get("vit"), 0, 99)
	return f
## A rua escolhida no mapa viaja como números: o trecho tocado e as esquinas da volta (TelaRua.ficha).
static func _rua(x) -> Dictionary:
	if not x is Dictionary: return {}
	var l := Crivo.lista(x.get("arcos"), 240).map(func(q): return Crivo.num(q, -1)); return {"t": Crivo.num(x.get("t"), -1), "arcos": l} if l.size() > 2 and not l.has(-1) else {}
static func _lugar(x) -> String: return x if x is String and (Jogo.INFO.has(x) or x == "rua") else "recife_antigo"
## Numa sala aberta a desconhecidos ninguém mostra em que rua mora: ali só valem as pistas do jogo.
func _sem_rua() -> void: if publica() and sala.get("pista") == "rua": sala.pista = Jogo.PISTAS.pick_random(); sala.rua = {}
static func _num(x, senao: int, ate: int) -> int: return clampi(int(x), 0, ate) if x is int or x is float and is_finite(x) else senao
func _confere_sala(s: Dictionary) -> Dictionary:
	return {"id": str(s.get("id", "")).left(12), "nome": str(s.get("nome", "")).left(40), "modo": s.modo if s.get("modo") in MODOS else "rapida", "classe": _num(s.get("classe"), 1, Jogo.CLASSES.size() - 1), "pista": _lugar(s.get("pista")) if str(s.get("pista")) != "rua" or _rua(s.get("rua")).size() else "recife_antigo", "rua": _rua(s.get("rua")),
		"hora": s.hora if Pista.HORAS.has(s.get("hora")) else "", "copa": _num(s.get("copa"), 0, Jogo.COPAS.size() - 1), "maquina": not (s.get("maquina") is bool and not s.maquina), "fase": "corrida" if str(s.get("fase")) == "corrida" else "sala",
		"era": _num(s.get("era"), 0, 99999), "acesso": s.acesso if s.get("acesso") in ACESSOS else "casa", "codigo": _codigo(s.get("codigo")), "heranca": str(s.get("heranca", "")).left(80), "larga": float(s.larga) if s.get("larga") is float and is_finite(s.larga) else 0.0, "resta": clampf(s.resta, 0.0, 3600.0) if s.get("resta") is float and is_finite(s.resta) else 0.0, "anonima": Crivo.sim(s.get("anonima")), "fora": Crivo.lista(s.get("fora"), 32).map(func(x): return Crivo.txt(x, 32))}
const LETRAS := Porteiro.LETRAS
## O código como foi digitado, só com o que vale: cinco letras ou números, ou as dez de uma sala sem serviço (scripts/porteiro.gd); senão, "".
static func _codigo(x) -> String:
	var r := ""
	for l in str(x).left(60).to_upper(): if l in LETRAS: r += l
	return r if r.length() == 5 or Porteiro.le(r).size() else ""
## A corrida que o dono mandou montar existe neste jogo?
func _confere_corrida(c: Dictionary) -> bool:
	if not (c.get("n") is int and c.get("modo") in MODOS and c.get("classe") is int and c.classe == _num(c.classe, 0, Jogo.CLASSES.size() - 1) and (Jogo.INFO.has(c.get("pista")) or str(c.get("pista")) == "rua" and TelaRua.le_ficha(_rua(c.get("rua"))).size()) and c.get("grade") is Array and c.grade.size() <= MAX): return false
	c.hora = c.hora if Pista.HORAS.has(c.get("hora")) else ""; c.pediu = Crivo.txt(c.get("pediu"), 24)
	for q in c.grade:
		if not (q is Dictionary and Jogo.PILOTOS.has(q.get("id")) and q.get("dono") is int and q.get("pessoa") is bool): return false
		q.nome = limpa_nome(q.get("nome", "")); q.pecas = Garagem.limpa(q.get("pecas")); q.selo = str(q.get("selo", "")).left(16)
	if c.modo != "copa": c.erase("copa"); return true
	var p = c.get("copa"); if not p is Dictionary: return false
	p.qual = _num(p.get("qual"), 0, Jogo.COPAS.size() - 1); p.etapa = _num(p.get("etapa"), 0, Jogo.COPAS[p.qual][1].size() - 1)
	for k in ["pontos", "vit", "ult"]:
		var r := {}; if p.get(k) is Dictionary: for i in p[k]: if Jogo.PILOTOS.has(i): r[i] = _num(p[k][i], 0, 999)
		p[k] = r
	return true
## Dois aparelhos nunca correm com o mesmo piloto: quem chega depois ganha o primeiro livre da sua lista.
func ocupados(menos := 0) -> Dictionary:
	var r := {}
	for q in gente: if q != menos: r[gente[q].piloto] = nome_de(q)
	return r
func _sem_repetir(q: int) -> void:
	var o := ocupados(q); if not o.has(gente[q].piloto): return
	for p in (gente[q].livres as Array) + Jogo.PILOTOS.keys(): if not o.has(p): gente[q].piloto = p; return
## Este aparelho entrou, pela primeira vez ou depois de uma queda: se apresenta e, se já estava numa corrida, diz qual.
func _cheguei() -> void:
	if str(Jogo.cfg.aparelho).length() != 32: Jogo.cfg.aparelho = _novo_segredo(); Jogo.salva()
	_gasto = mini(_gasto + 1, ELOS); _guarda_sala(); var v := {"elo": _corrente[ELOS - _gasto], "gasto": _gasto, "aparelho": (str(Jogo.cfg.aparelho) + _id_sala).sha256_text().left(32)}; if grade.size(): v.merge({"n": numero, "ja": _ja, "t0": t0, "dormi": corrida != null and corrida.dormi()})
	_disse = _ja; _devo = {}; _ola.rpc_id(1, _ficha(), v)
@rpc("any_peer", "call_remote", "reliable")
func _ola(d: Dictionary, v: Dictionary) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or gente.has(q): return
	var s := _de_quem(v); var antes := 0; var m := Crivo.txt(v.get("aparelho"), 32); if s != "" and s in _barrados or m != "" and m in _barrados: _tchau.rpc_id(q, "tirou"); return
	_marcas[q] = m
	for x in gente: if s != "" and x != 1 and gente[x].selo == s: antes = x
	if antes == 0 and s != "" and m != "":      # não traz a senha do lugar, mas é o mesmo aparelho: o jogo fechou e foi aberto do zero, ou a pessoa preferiu digitar o código
		for x in gente: if x != 1 and x != q and _marcas.get(x, "") == m and (gente[x].longe or _tom.mudo(x) > 1.0): antes = x      # quem ainda dá sinal é outra pessoa, noutra janela do mesmo computador
		if antes: d = d.duplicate(); d.piloto = gente[antes].piloto; _troca_selo(antes, s)
	if antes: _de_volta(q, antes, d)
	else:
		if gente.size() >= MAX: _cede()
		if gente.size() >= MAX: _tchau.rpc_id(q, "cheia"); return
		gente[q] = _confere(d); gente[q].selo = s; _sem_repetir(q)
	if resgate: fim_do_resgate()
	_publica(); _situa(q, v)
func _troca_selo(q: int, s: String) -> void:
	var i := _kart_de(gente[q].selo); gente[q].selo = s; if i < 0: return
	var f := ["selo", i, s]; _na_grade(f); fatos([f])
## A sala está cheia, mas há lugar guardado para quem caiu e não voltou: quem chega fica com o mais antigo. Quem caiu no meio desta corrida tem um minuto para voltar a ela.
func _cede() -> void:
	var ag := Time.get_ticks_msec(); var qual := 0
	for q in _longe.keys(): if gente.has(q) and ag - int(_longe[q]) > (60000 if sala.fase == "corrida" and gente[q].corre and int(_longe[q]) >= _desde else GUARDA.sala) and (qual == 0 or int(_longe[q]) < int(_longe[qual])): qual = q
	if qual: _esquece(qual)
func _esquece(q: int) -> void:
	var i := _kart_de(gente[q].selo); var f := ["assume", i, nome_de(q)]; _longe.erase(q); _marcas.erase(q); _carregou.erase(q); gente.erase(q)
	if i >= 0: _na_grade(f); fatos([f]); if corrida: corrida.fato(f, 1)
const TCHAU := {"tirou": "Quem cuida da sala tirou você dela.", "cheia": "A sala está cheia.", "casa": "Quem cuida da sala deixou só quem está na mesma rede."}
@rpc("authority", "call_remote", "reliable")
func _tchau(m: String) -> void: _cai.call_deferred(TCHAU.get(m, "A sala acabou."))
## Por conta de um convidado, no máximo cinco vezes por segundo.
var _sujo := false; var _tsujo := 0
func _publica_logo() -> void:
	if Time.get_ticks_msec() - _tsujo > 200: _publica()
	else: _sujo = true; mudou.emit()
## O dono conta a todos como a sala está.
func _publica() -> void:
	_sujo = false; _tsujo = Time.get_ticks_msec(); if not dono(): return
	sala.nome = nome_de(1); sala.era = era; var g := {}
	for q in _aqui(): gente[q].rtt = _tom.demora(q); gente[q].via = _tom.por_onde(q); var ip := _tom.ip_de(q); gente[q].ip = ip if Porteiro.da_casa(ip) else ""
	for q in gente: g[q] = gente[q].duplicate(); g[q].erase("livres"); g[q].elo = _elos.get(g[q].selo, _corrente[ELOS] if q == 1 else ""); if sem_nomes(): g[q].nome = ""
	var b := Crivo.espreme([sala, g]); for q in multiplayer.get_peers(): if gente.has(q): _sala.rpc_id(q, b)
	mudou.emit()
@rpc("authority", "call_remote", "reliable")
func _sala(b: PackedByteArray) -> void:
	var x = Crivo.abre(b); if not (x is Array and x.size() == 2 and x[0] is Dictionary and x[1] is Dictionary): return
	var s: Dictionary = x[0]; var g: Dictionary = x[1]
	if papel != "convidado" or not g.has(1) or not g.has(multiplayer.get_unique_id()) or g.size() > MAX: return
	var novo := not _dentro; var cod: String = sala.get("codigo", ""); var velha := era; var perdido := resgate != null and not resgate.volta
	_entrando = 0.0; _dentro = true; _eu = multiplayer.get_unique_id(); sala = _confere_sala(s); era = sala.era; gente = {}
	for q in g: if q is int: gente[q] = _confere(g[q], {}, true); if g[q] is Dictionary and gente[q].selo != "": _elos[gente[q].selo] = Crivo.txt(g[q].get("elo"), 32)
	if novo or sala.codigo != cod or _pguarda != gente[_eu].piloto: _guarda_sala()
	if novo and resgate: fim_do_resgate()
	if novo and _devo.size(): gente[_eu] = _confere(_devo, gente[_eu]); _muda.rpc_id(1, _devo); _devo = {}
	if novo and grade.size(): _mudo = perdido; if _ja and not _disse: _disse = true; _carreguei.rpc_id(1, numero)      # a rua apareceu entre a apresentação e a resposta: sem este aviso, os karts dos outros nunca chegariam aqui
	if grade.size() and t0 == INF and _tom: _tom.paciencia(PACIENCIA.corrida if gente[1].ausente else PACIENCIA.carga)      # quem cuida da sala saiu da tela com a rua carregando: não se espera por ele como por um celular lento
	_buscando = false; if novo and not perdido: entrou.emit()
	if novo: Diario.anota("entrei numa sala" if not perdido else "voltei para a sala em %.1f s; cuida dela %s" % [(Time.get_ticks_msec() - _tcaiu) * .001, "a mesma pessoa" if era == velha else "outra pessoa"])
	mudou.emit(); if novo and perdido: virou.emit("Você voltou para a sala." if era == velha else "%s cuida da sala agora." % nome_de(1))
## Mudanças do próprio aparelho: nome, piloto, peças, pronto.
var _pedi := ""                 # a pista que esta pessoa pediu: vai junto se a sala vazia der lugar a outra
func muda_eu(d: Dictionary) -> void:
	if d.has("pede"): _pedi = d.pede
	if dono(): _muda_de(1, d)
	elif _dentro: _muda.rpc_id(1, d)
	elif gente.has(_eu): _devo.merge(d, true); gente[_eu] = _confere(d, gente[_eu]); mudou.emit()      # sem ligação: vai junto com a apresentação, na volta, ou logo depois dela
@rpc("any_peer", "call_remote", "reliable")
func _muda(d: Dictionary) -> void: var q := multiplayer.get_remote_sender_id(); if dono() and gente.has(q) and not gente[q].longe: _muda_de(q, d)
func _muda_de(q: int, d: Dictionary) -> void:
	var tava: bool = gente[q].ausente; gente[q] = _confere(d, gente[q]); _sem_repetir(q); if q == 1: _publica(); _guarda_sala()
	else: _publica_logo(); if gente[q].ausente != tava: _saiu_ou_voltou(q)
## Alguém saiu da tela, ou voltou a ela. Com a rua carregando, a largada não espera: a máquina fica com o kart até a pessoa voltar.
func _saiu_ou_voltou(q: int) -> void:
	var i := _kart_de(gente[q].selo); if sala.fase != "corrida" or i < 0: return
	if gente[q].ausente:
		if t0 == INF and grade[i].dono == q: _segura(i); _fatos.rpc_id(q, numero, [["segura", i]])      # ele também precisa saber: senão, na volta, largaria do grid até ser corrigido
		_confere_carga()
	elif _ficou.erase(q): _situa(q, {})
	elif not grade[i].pessoa and _carregou.has(q): _entrega(q, i, true)
## Mudanças da corrida: só o dono.
func ajusta(d: Dictionary) -> void:
	if not dono(): return
	for k in d: sala[k] = d[k]
	_publica()
## Quem está em outro aplicativo não segura ninguém: se a corrida começar, a máquina guia no lugar até a volta.
func todos_prontos() -> bool: return _aqui().all(func(q): return gente[q].pronto or gente[q].ausente)
func _presentes() -> Array: return _aqui().filter(func(q): return not gente[q].ausente)
func _foi_embora(q: int) -> void:
	if not dono() or not gente.has(q) or gente[q].longe: return
	var n := nome_de(q); var quis: bool = _tom == null or _tom.foi_embora(q); var i := _kart_de(gente[q].selo); _carregou.erase(q)
	if quis: gente.erase(q)
	else: gente[q].longe = true; gente[q].pronto = false; _longe[q] = Time.get_ticks_msec()      # caiu: o lugar fica guardado
	if i >= 0 and grade[i].dono == q:
		var f := ["assume", i, n] if quis else ["segura", i]; _na_grade(f); fatos([f]); if corrida: corrida.fato(f, 1)
	_publica(); _confere_carga()
	if not quis and _aqui().is_empty(): resgate = Resgate.new(-1, false, true); procura(true)      # todos de uma vez: talvez a rede que caiu seja a daqui
## Tira alguém da sala. Nesta sala, o aparelho dele não entra mais.
func tira(q: int) -> void:
	if not dono() or q == 1 or not gente.has(q): return
	for x in [gente[q].selo, _marcas.get(q, "")]: if x != "": _barrados.append(x)
	sala.fora = _barrados.slice(-32)      # vai com a sala: quem cuidar dela depois também sabe
	if gente[q].longe: _longe.erase(q); gente.erase(q); _publica(); return
	_tchau.rpc_id(q, "tirou"); await get_tree().create_timer(.8).timeout; if _tom and gente.has(q): _tom.tira(q)

# ------------------------------------------------------------------ da sala para a rua
var _carregou := {}; var _espera := -1.0; var _curta := false      # _curta: a espera é só por quem caiu durante a carga
func comeca(copa_nova := true) -> void:
	if not dono(): return
	if resgate: fim_do_resgate()
	if corrida: corrida.despacha()
	var c := {"n": numero + 1, "modo": sala.modo, "classe": sala.classe, "hora": sala.hora}; Jogo.classe = sala.classe
	if sala.modo == "copa":
		if copa_nova: Jogo.copa_qual = sala.copa; _nova_copa()
		else: _acerta_copa()
		c.copa = {"qual": Jogo.copa_qual, "etapa": Jogo.copa_etapa, "pontos": Jogo.copa_pontos.duplicate(), "vit": Jogo.copa_vit.duplicate(), "ult": Jogo.copa_ult.duplicate()}; c.pista = Jogo.copa_pistas()[Jogo.copa_etapa]; c.hora = ""
	else:
		var l := pedidos(); if l.size(): var q: int = l.pick_random(); sala.pista = gente[q].pede; c.pediu = nome_de(q)
		c.pista = sala.pista; if c.pista == "rua": c.rua = sala.rua
	var ag := Time.get_ticks_msec(); for q in _longe.keys(): if gente.has(q) and int(_longe[q]) < _desde and ag - int(_longe[q]) > GUARDA.sala: _longe.erase(q); _marcas.erase(q); gente.erase(q)      # faltou a uma corrida inteira: esta já não espera por ele
	_desde = ag; c.grade = _faz_grade(c.pista); sala.fase = "corrida"; for q in gente: gente[q].pronto = false; gente[q].corre = true; gente[q].pede = ""
	_publica(); _vai(c)
	var b := Crivo.espreme(c); _ficou = {}
	for q in _aqui():
		if gente[q].ausente: _ficou[q] = true
		else: _comeca.rpc_id(q, b)
var _desde := 0                 # quando a última corrida começou
## Na sala aberta a qualquer pessoa ninguém manda na pista: cada uma pede a sua, e o jogo sorteia entre os pedidos.
func sorteia() -> bool: return publica() and sala.get("modo", "") != "copa"
func pedidos() -> Array: return gente.keys().filter(func(q): return gente[q].pede != "" and not gente[q].longe) if sorteia() else []
var pediu := ""                 # de quem foi o pedido sorteado para esta corrida
func _faz_grade(pista: String) -> Array:
	var r := []; var ps := [1] + _presentes(); ps.shuffle(); var ls := _longe.keys() + _aqui().filter(func(q): return gente[q].ausente); var oc := ocupados(); var maq: Array = Jogo.PILOTOS.keys().filter(func(p): return not oc.has(p))
	if sala.modo == "copa": maq = Jogo.copa_pontos.keys().filter(func(p): return not oc.has(p))
	else: maq.shuffle()
	for p in maq.slice(0, MAX - ps.size() - ls.size()) if sala.maquina or sala.modo == "copa" else []: r.append({"id": p, "dono": 1, "pessoa": false, "nome": "", "pecas": Garagem.sorteia(p, pista), "selo": ""})
	for q in ls: r.append({"id": gente[q].piloto, "dono": 1, "pessoa": false, "nome": "" if sem_nomes() else str(gente[q].nome), "pecas": gente[q].pecas, "selo": gente[q].selo})      # caiu agora há pouco, ou está em outro aplicativo: a máquina larga por ele e devolve o kart na volta
	for q in ps: r.append({"id": gente[q].piloto, "dono": q, "pessoa": true, "nome": "" if sem_nomes() else str(gente[q].nome), "pecas": gente[q].pecas, "selo": gente[q].selo})
	if sala.modo == "copa" and Jogo.copa_etapa > 0: var o := Jogo.copa_ordem(); r.sort_custom(func(a, b): return o.find(a.id) < o.find(b.id))
	return r
func _nova_copa() -> void:
	Jogo.copa_etapa = 0; Jogo.copa_pontos = {}; Jogo.copa_vit = {}; Jogo.copa_ult = {}; var oc := ocupados(); for p in oc: Jogo.copa_pontos[p] = 0
	if sala.maquina: var l: Array = Jogo.PILOTOS.keys().filter(func(p): return not oc.has(p)); l.shuffle(); for p in l.slice(0, MAX - oc.size()): Jogo.copa_pontos[p] = 0
## Quem entrou no meio da copa herda a vaga e os pontos do último rival da máquina.
func _acerta_copa() -> void:
	var oc := ocupados()
	for p: String in oc:
		if Jogo.copa_pontos.has(p): continue
		var maq := Jogo.copa_ordem().filter(func(x): return not oc.has(x))
		for d: Dictionary in [Jogo.copa_pontos, Jogo.copa_vit, Jogo.copa_ult]:
			var v: int = int(d.get(maq[-1], 0)) if maq.size() else 0; d[p] = v
			if maq.size(): d.erase(maq[-1])
@rpc("authority", "call_remote", "reliable")
func _comeca(b: PackedByteArray) -> void: var c = Crivo.abre(b); if papel == "convidado" and c is Dictionary and _confere_corrida(c): _vai(c)
func _vai(c: Dictionary) -> void:
	_c = c; numero = c.n; pediu = c.get("pediu", ""); _pedi = ""; grade = c.grade; t0 = INF; corrida = null; _fila.clear(); _carregou = {}; _espera = -1.0; _ja = false; _guardado = {}; _disse = false; _mudo = false
	var meu := grade.filter(func(q): return q.dono == eu() and q.pessoa); meu_kart = grade.find(meu[0]) if meu.size() else -1
	if meu.is_empty(): grade = []; mudou.emit(); return      # chegou com a corrida andando: espera a próxima na sala
	_tcarga = Time.get_ticks_msec(); Diario.anota("corrida: %s, %s, %d na sala" % [Jogo.nome_pista(c.pista), Jogo.MODOS[c.modo][0], gente.size()])
	_paciencia("carga"); Jogo.dois = false; Jogo.carreira = Vector2i(-1, -1); Jogo.na_carreira = false; Jogo.na_rua = false
	Jogo.modo = c.modo; Jogo.classe = c.classe; Jogo.pista = c.pista; Jogo.hora = c.hora; Jogo.piloto = meu[0].id; Jogo.foto_mapa = null
	if c.pista == "rua": Jogo.receita = TelaRua.le_ficha(_rua(c.rua))
	if c.has("copa") and not dono(): Jogo.copa_qual = c.copa.qual; Jogo.copa_etapa = c.copa.etapa; Jogo.copa_pontos = c.copa.pontos.duplicate(); Jogo.copa_vit = c.copa.vit.duplicate(); Jogo.copa_ult = c.copa.ult.duplicate()
	Jogo.ir_corrida()
## A rua deste aparelho está montada: entrega o que chegou enquanto ela carregava.
func pronta(r: CorridaRede) -> void:
	corrida = r; var f := _fila; _fila = []; for x in f: if x[0][0] in CorridaRede.FICAM: r.fato(x[0], x[1])
	if _guardado.size(): r.retoma(_guardado); _guardado = {}
## E já apareceu na tela.
func carreguei() -> void:
	_ja = true; Diario.anota("rua pronta em %.1f s" % ((Time.get_ticks_msec() - _tcarga) * .001))
	if dono(): _carregou[1] = true; _espera = ESPERA_CARGA; _curta = false; _confere_carga()
	elif _dentro: _disse = true; _carreguei.rpc_id(1, numero)
@rpc("any_peer", "call_remote", "reliable")
func _carreguei(n: int) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or n != numero or not gente.has(q) or gente[q].longe: return
	var antes := _carregou.has(q); _carregou[q] = true; var i := _kart_de(gente[q].selo)
	if i >= 0 and not grade[i].pessoa: _entrega(q, i, true)
	elif i >= 0 and t0 != INF and not antes: _poe_a_par(q, i)      # a corrida largou sem ele: segue de onde a máquina levou o kart
	if t0 != INF: _larga.rpc_id(q, numero, t0)      # chegou atrasado: entra andando
	else: _confere_carga(); _falta.rpc_id(q, numero, faltam())
func faltam() -> Array: return grade.filter(func(q): return q.pessoa and not _carregou.has(q.dono)).map(func(q): return q.nome if q.nome != "" else Jogo.PILOTOS[q.id][0])
var esperando := []             # nomes de quem ainda está carregando
@rpc("authority", "call_remote", "reliable")
func _falta(n: int, l: Array) -> void: if n == numero: esperando = l.slice(0, MAX).map(func(x): return Crivo.txt(x, 24))
func _confere_carga() -> void:
	if not dono() or t0 != INF or not _carregou.has(1): return
	esperando = faltam()
	if esperando.is_empty(): _da_largada(); return
	for q in _carregou: if q != 1: _falta.rpc_id(q, numero, esperando)
func _da_largada() -> void:
	t0 = agora() + LARGA_EM; esperando = []; _espera = -1.0; _paciencia("corrida")
	for q in _carregou: if q != 1: _larga.rpc_id(q, numero, t0)
@rpc("authority", "call_remote", "reliable")
func _larga(n: int, t: float) -> void: if n == numero: t0 = t; esperando = []; _paciencia("corrida")
## O dono leva todo mundo: "sala", "podio" ou "etapa" (a próxima da copa).
func leva(para: String) -> void:
	if not dono(): return
	if para == "etapa" and Jogo.proxima_etapa(): comeca(false); return
	if para == "etapa": para = "podio"
	if corrida: corrida.despacha()
	sala.fase = "sala"; grade = []; corrida = null; for q in gente: gente[q].corre = false; if _longe.has(q) and int(_longe[q]) >= _desde: _longe[q] = Time.get_ticks_msec()      # quem caiu nesta corrida tem mais um pouco; quem já faltava antes dela, não
	if publica() and sala.modo != "copa": sala.pista = Jogo.PISTAS.filter(func(p): return p != sala.pista).pick_random()      # aberta a todos, a sala anda sozinha: a próxima corrida é em outro lugar
	_publica()
	for q in _aqui(): _leva.rpc_id(q, para)
	_vai_para(para)
@rpc("authority", "call_remote", "reliable")
func _leva(para: String) -> void: _vai_para(para)
func _vai_para(para: String) -> void:
	grade = []; corrida = null; t0 = INF; _mudo = false; _paciencia("sala")
	var c := get_tree().current_scene; if c and c.get("karts") == null and not Jogo.indo_correr: return      # já estava na sala
	if para == "podio": Jogo.args["podio"] = 1
	Jogo.ir_menu()

# ------------------------------------------------------------------ mensagens da corrida
var _fila := []
func _outros(menos := 0) -> Array: return grade.filter(func(x): return x.pessoa and x.dono != 1 and x.dono != menos).map(func(x): return x.dono)
func fatos(l: Array) -> void:
	for i in range(0, l.size(), 40):
		var m := l.slice(i, i + 40); if dono(): for q in _outros(): _fatos.rpc_id(q, numero, m)
		elif _dentro: _fatos.rpc_id(1, numero, m)
## Tudo o que tem entrega garantida vai no mesmo canal, na ordem em que saiu: o placar nunca chega depois do aviso da corrida seguinte.
@rpc("any_peer", "call_remote", "reliable")
func _fatos(n: int, l: Array) -> void:
	var de := multiplayer.get_remote_sender_id(); if n != numero or l.size() > 40: return
	if dono():
		l = l.filter(func(f): return CorridaRede.pode(f, de, grade)); if l.is_empty(): return
		for q in _outros(de): _fatos.rpc_id(q, n, l)
	else:
		l = l.filter(func(f): return CorridaRede.vale(f, grade.size()))
		for f in l: _na_grade(f)
	if corrida: for f in l: corrida.fato(f, de)
	elif _fila.size() < 4000: for f in l: _fila.append([f, de])      # ainda carregando: guarda para quando a rua aparecer
func estados(q: int, b: PackedByteArray) -> void: if _dentro and not _mudo: _estados.rpc_id(q, numero, b)
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _estados(n: int, b: PackedByteArray) -> void: if n == numero and corrida and b.size() < 1300: corrida.recebe(b, multiplayer.get_remote_sender_id())
func na_rua() -> Array: return _carregou.keys().filter(func(q): return q != 1 and gente.has(q))

# ------------------------------------------------------------------ relógio: todos usam a hora do dono
var _tpub := 0.0; var _dif := 0.0; var _acertado := false
func agora() -> float: return Time.get_ticks_usec() * 1e-6 + _dif
## Acerta de uma vez na sala; com a corrida andando, aos poucos, para ninguém dar pulo.
func _acerta_hora(d: float) -> void:
	if not _tom.certo: return
	if not _acertado or absf(_tom.dif - _dif) > .12: _dif = _tom.dif; _acertado = true
	else: _dif = move_toward(_dif, _tom.dif, d * .02)

# ------------------------------------------------------------------ salas por perto: o convidado pergunta e o dono responde
var _ouvido: PacketPeerUDP; var _voz: PacketPeerUDP; var _tproc := 0.0; var _nproc := 0; var _tvar := 0.0; var _var := []; var _resp := {}
var _anuncia := false
func _ouve(liga: bool) -> void:
	_anuncia = liga; if _ouvido: _ouvido.close(); _ouvido = null
	if not liga: return
	_ouvido = PacketPeerUDP.new(); _ouvido.set_broadcast_enabled(true)      # no Android isto também pede para receber pacotes de difusão
	if _ouvido.bind(porta_procura, "0.0.0.0") != OK: _ouvido = null      # sem isto a sala só não aparece sozinha: o endereço continua valendo
func procura(liga: bool) -> void:
	if _voz: _voz.close(); _voz = null
	if not liga: salas.clear(); return
	_voz = PacketPeerUDP.new(); _voz.set_broadcast_enabled(true); _tproc = 0.0; _nproc = 0; _var.clear()
	if _voz.bind(0, "0.0.0.0") != OK: _voz = null
func _pergunta(ip: String) -> void:
	if _voz.set_dest_address(ip, porta_procura) != OK: return
	var foi := _voz.put_packet(PERGUNTA.to_utf8_buffer()) == OK
	if ip.ends_with(".255"): _neg = 0 if foi else _neg + 1; barrado = _neg > 5
var barrado := false; var _neg := 0      # o sistema recusa toda pergunta à rede: falta uma permissão (Rede Local no Mac, firewall)
func _responde() -> void:
	while _ouvido and _ouvido.get_available_packet_count() > 0:
		var b := _ouvido.get_packet(); var ip := _ouvido.get_packet_ip(); var pt := _ouvido.get_packet_port()
		if b != PERGUNTA.to_utf8_buffer(): continue
		var ag := Time.get_ticks_msec(); var de := "%s:%d" % [ip, pt]; if ag - int(_resp.get(de, -9999)) < 150: continue      # por porta: dois jogos podem estar no mesmo computador
		if _resp.size() > 300: _resp.clear()
		_resp[de] = ag; _ouvido.set_dest_address(ip, pt); _ouvido.put_packet(JSON.stringify({"jogo": "frevokart", "id": sala.id, "nome": sala.nome, "porta": porta, "gente": 1 + _aqui().size(), "era": era, "quem": selo(), "modo": sala.modo, "pista": sala.pista, "fase": sala.fase, "v": versao(), "p": PROTOCOLO}).to_utf8_buffer())
func _busca(d: float) -> void:
	var mexeu := false; _tproc -= d
	if _tproc <= 0.0:
		_tproc = 1.2 if resgate == null or resgate.seg() > 10.0 else .4; _nproc += 1; _pergunta("255.255.255.255"); _pergunta("127.0.0.1"); var ips := meus_ips()
		if resgate: var e := endereco(_alvo) if ":" in _alvo else []; for a in gente.values().map(func(f): return f.ip) + e.slice(0, 1): if a.is_valid_ip_address(): _pergunta(a)      # e a cada pessoa da sala, uma por uma
		for a: String in ips: _pergunta(a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".255")
		# alguns roteadores não repassam a difusão: aí se pergunta de porta em porta, só na própria rede
		if not salas.values().any(func(x): return x.codigo == "") and _nproc % 4 == 2 and _var.is_empty() and resgate == null: for a: String in ips.slice(0, 2): for i in range(1, 255): _var.append("%s.%d" % [a.rsplit(".", true, 1)[0], i])
	_tvar = minf(_tvar + d * 40.0, 3.0)      # quarenta por segundo: um endereço sem ninguém fica segundos na fila do sistema, e com a fila cheia o envio travaria a tela
	while _tvar >= 1.0 and _var.size(): _tvar -= 1.0; _pergunta(_var.pop_back())
	while _voz.get_available_packet_count() > 0:
		var b := _voz.get_packet(); var ip := _voz.get_packet_ip(); if b.size() > 900: continue
		var s = Crivo.le(b); if not s is Dictionary or Crivo.txt(s.get("jogo")) != "frevokart" or not s.has("id"): continue
		var id := str(s.id).left(12); var ant: Dictionary = salas.get(id, {}); if ant.size() and ant.ip != ip and ant.ip != "127.0.0.1" and Time.get_ticks_msec() - ant.visto < 3000 and _num(s.get("era"), 0, 99999) <= ant.era: continue
		var n := {"id": id, "nome": limpa_nome(s.get("nome", "")), "ip": ip, "porta": Crivo.num(s.get("porta"), PORTA, 1, 65535), "gente": Crivo.num(s.get("gente"), 1, 1, MAX), "modo": str(s.get("modo", "")) if Jogo.MODOS.has(str(s.get("modo", ""))) else "rapida", "pista": _lugar(s.get("pista")), "fase": "corrida" if s.get("fase") in ["corrida"] else "sala", "v": Crivo.versao(s.get("v")), "p": Crivo.num(s.get("p")), "era": _num(s.get("era"), 0, 99999), "quem": str(s.get("quem", "")).left(16), "codigo": "", "visto": 0}
		if resgate and id == sala.get("id", ""):
			if serve(n) != "Versão %s" % n.v: resgate.ouviu(n)
			if resgate == null or _voz == null: return
			continue
		ant = ant.duplicate(); ant.visto = 0; mexeu = mexeu or ant != n; n.visto = Time.get_ticks_msec(); if salas.size() < 40 or salas.has(id): salas[id] = n
	for id in salas.keys(): if Time.get_ticks_msec() - int(salas[id].visto) > 6500: salas.erase(id); mexeu = true
	if mexeu: achou.emit()
func serve(s: Dictionary) -> String:      # por que não dá para entrar nesta sala, ou ""
	return "Versão %s" % s.v if s.p != PROTOCOLO or s.v != versao() else "Cheia" if s.gente >= MAX else ""

func _process(d: float) -> void:
	_varre()
	if _voz: _busca(d)
	if papel == "": return
	if _ouvido: _responde()
	if resgate: resgate.anda()
	if _entrando > 0.0:
		var paga := espera_dono() and _batendo < 180.0 and not _buscando; _batendo += d; _entrando = maxf(_entrando - d, 15.0 if paga else 0.0); if _entrando <= 0.0: _cai(_nao_achei()); return
	if _espera > 0.0 and t0 == INF:
		_espera -= d
		if _espera <= 0.0 and _curta and faltam().size(): _curta = false; _espera = ESPERA_CARGA      # quem já voltou e ainda monta a rua tem o tempo de sempre
		elif _espera <= 0.0: _da_largada()
	if dono() and sala.fase == "sala" and gente.size() > 1: _tpub -= d; if _tpub <= 0.0: _tpub = 2.0; _publica()      # para a demora de cada um aparecer na lista
	if papel == "convidado" and _dentro: _acerta_hora(d)
	if _sujo and Time.get_ticks_msec() - _tsujo > 200: _publica()
	_tolha -= d; if _tolha > 0.0: return
	_tolha = 1.0; _nguarda += 1; _acerta_sono(); if _nguarda % 60 == 0 and resgate == null and _dentro: _guarda_sala()      # a hora de quem ainda está na sala fica em dia: scripts/rede.gd, guardada()
	if _anuncia and _ouvido == null and _nguarda % 3 == 0: _ouve(true)      # outra cópia do jogo, neste mesmo computador, estava com a porta
	if _dentro: _conta_diario()
	if dono(): _olha_sala()
	elif _dentro and direta(): _porta_de_reserva()
	elif _dentro and _portao: _fecha_portao(); _chave = -1; muda_eu({"porta": ""})      # a sala se fechou para a internet, ou passou para o serviço

# ------------------------------------------------------------------ a sala na internet
## Onde o endereço do serviço de códigos fica escrito: assim ele pode mudar sem ninguém precisar de uma versão nova do jogo.
const ONDE_SERVICO := "https://raw.githubusercontent.com/romiounirou/frevo-kart/main/servico/endereco.json"
var _tolha := 0.0; var _nguarda := 0; var _sem_servico := 0; var _tmostra := 0.0; var _mostrei := {}; var _troca := 0
## O endereço do serviço de códigos (pasta servico/), ou "" se este jogo ainda não conhece nenhum: aí só existem as salas da rede local e as que abrem uma porta no roteador.
## Quem entra por um convite usa o serviço que veio nele, enquanto durar a sala: assim dá para jogar com quem hospeda o serviço em casa sem configurar nada.
var _srv := ""
func servico() -> String:
	if _srv != "": return _srv
	for x in [Jogo.args.get("servico", ""), Jogo.cfg.servico, Jogo.cfg.servico_visto]: if str(x) != "": return str(x)
	return ""
## Um endereço de serviço como foi digitado ou achado, em ordem, ou "" se não serve. Sem "https://" na frente, ele é posto; "http://" só vale escrito por extenso.
static func url_servico(x) -> String:
	var u := str(x).strip_edges().trim_suffix("/").left(120); if u == "" or " " in u or not "." in u and not "localhost" in u: return ""
	if not "://" in u: u = "https://" + u
	if not (u.begins_with("https://") or u.begins_with("http://")): return ""
	for l in u.get_slice("://", 1): if not l.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789.-:/_": return ""
	return u
## Pede um JSON sem prender a tela. volta recebe o que veio, ou null.
func pede(url: String, volta: Callable, prazo := 8.0) -> void:
	var h := HTTPRequest.new(); h.timeout = prazo; h.use_threads = true; h.body_size_limit = 1 << 17; add_child(h)
	h.request_completed.connect(func(r: int, n: int, _c: PackedStringArray, b: PackedByteArray): h.queue_free(); volta.call(Crivo.le(b) if r == HTTPRequest.RESULT_SUCCESS and n == 200 else null))
	if h.request(url, PackedStringArray(["User-Agent: Mozilla/5.0 (compatible; FrevoKart)"])) != OK: h.queue_free(); volta.call(null)
## Pergunta ao repositório do jogo qual é o serviço de agora. O último que respondeu fica guardado.
func acha_servico(volta := Callable()) -> void:
	if Jogo.args.has("servico") or Jogo.cfg.servico != "": if volta.is_valid(): volta.call(); return
	pede(str(Jogo.args.get("endereco_em", ONDE_SERVICO)), func(d):
		if d is Dictionary and d.has("servico"): var u := url_servico(d.servico); if u != Jogo.cfg.servico_visto: Jogo.cfg.servico_visto = u; Jogo.salva()
		if volta.is_valid(): volta.call())
func _poe_na_internet() -> void:
	if _tom == null or sala.acesso == "casa": return
	if servico() == "": if _posso_pedir(): _abre_portao(porta)
	if servico() == "": return
	var d := {"p": PROTOCOLO, "v": versao()}; var herda: bool = sala.codigo != "" and sala.heranca != ""; if herda: d.herda = sala.heranca
	_mostrei = {}; _tom.poe_tunel(Tunel.new(servico(), true, sala.codigo if herda else "", d, porta))
## Sem o serviço, ou com ele fora do ar, a sala ainda vai à internet se o roteador desta casa abrir uma porta para ela: o código leva dentro o endereço.
## Nada se pede ao roteador sem licença: quem abriu a sala a dá ao abri-la para a internet; quem só entrou, quando a tela da sala pergunta.
func _posso_pedir() -> bool: return Jogo.cfg.sala_porta or int(Jogo.cfg.sala_reserva) == 1
var pergunta_porta := false     # o serviço não responde, e a tela da sala tem de perguntar se pode pedir ao roteador
func pede_porta() -> void: Jogo.cfg.sala_porta = true; Jogo.salva(); if dono() and sala.acesso != "casa": _abre_portao(porta)
var _portao: Porteiro; var _portao_vez := 0; var _portao_ips := []; var _chave := -1; var _erradas := {}      # endereço → [chaves erradas, até quando a porta está trancada para ele]
func _abre_portao(p: int) -> void:
	if _portao: return
	if _chave < 0: _chave = randi() % Porteiro.CHAVES
	var l := range(PORTA, PORTA + Porteiro.PORTAS); if p in l: l.erase(p); l.push_front(p)
	_portao = Porteiro.new(p, l); _portao_vez = 0; _portao_ips = meus_ips()
func _fecha_portao() -> void:
	if _portao: _portao.fecha(); _portao = null
## Como vai o pedido ao roteador: "" (não houve), "pedindo", "abriu", "partilhado" ou "nada".
func portao() -> String: return _portao.como()[0] if _portao else ""
## O endereço desta porta em dez letras, quando há novidade.
func _novo_portao() -> String:
	if _portao and _portao_ips != meus_ips(): _fecha_portao(); _abre_portao(porta if dono() else _reserva); return ""      # trocou de rede: a porta ficou no roteador da outra
	if _portao == null or _portao.vez == _portao_vez: return ""
	_portao_vez = _portao.vez; var x := _portao.como(); return Porteiro.codigo(x[1], x[2], _chave) if x[0] == "abriu" else ""
## Quem só achou a porta aberta, sem ter recebido o código, não entra. Dez tentativas erradas trancam a porta por dois minutos, mas só para o endereço de onde vieram.
func _tem_chave(k: int, de: String) -> bool:
	var ag := Time.get_ticks_msec(); var e: Array = _erradas.get(de, [0, 0]); if ag < int(e[1]): return false
	if k == _chave: _erradas.erase(de); return true
	e = [int(e[0]) + 1, 0]; if e[0] > 9: e = [0, ag + 120000]
	if _erradas.size() < 400 or _erradas.has(de): _erradas[de] = e
	return false
## A sala está na internet sem serviço nenhum?
func direta() -> bool: return str(sala.get("codigo", "")).length() == 10
## O mesmo, para quem está procurando a sala: quem não tem porta fica sem código, mas os outros continuam atrás das deles.
func por_portas() -> bool: return direta() or _chave >= 0 and str(sala.get("codigo", "")) == ""
func minha_porta() -> String: var x := _portao.como() if _portao else ["", "", 0]; return Porteiro.codigo(x[1], x[2], _chave) if x[0] == "abriu" else ""
## Numa sala assim, cada convidado também pede uma porta ao seu roteador: se o dono sumir, é por ela que os outros acham quem assumiu.
var _reserva := 0
func _porta_de_reserva() -> void:
	if int(Jogo.cfg.sala_reserva) != 1: return
	if _portao == null:
		_chave = Porteiro.le(sala.codigo).chave; _reserva = PORTA
		for i in 6: if _livre(PORTA + i * 10): _reserva = PORTA + i * 10; break
		_abre_portao(_reserva); return
	var c := _novo_portao(); if c != "": muda_eu({"porta": c})
## Quem entra na sala: muda na hora, e a escolha vale para a próxima.
func muda_acesso(x: String) -> void:
	if not dono() or not x in ACESSOS or x == sala.acesso: return
	var antes: String = sala.acesso; sala.acesso = x; sala.anonima = sem_nomes(); _sem_servico = 0; _sem_rua()
	if servico() == "": Jogo.cfg.sala_porta = x != "casa"
	else: Jogo.cfg.sala_acesso = x
	Jogo.salva()
	if x == "casa":      # a porta da internet se fecha, e quem entrou por ela sai sabendo por quê
		_fecha_portao(); _chave = -1; gente[1].porta = ""
		for q in _aqui(): if _tom.por_onde(q) != "casa": _tchau.rpc_id(q, "casa")
		sala.codigo = ""; sala.heranca = ""; _publica(); await get_tree().create_timer(.8).timeout; if _tom and dono() and sala.acesso == "casa": _tom.poe_tunel(null)
		return
	if antes == "casa": _poe_na_internet()
	elif antes == "todos": _tom.ao_servico({"t": "mostra", "d": null})
	_tmostra = 0.0; _publica()
## Quantas pessoas da sala vieram pela internet.
func de_fora() -> int: return _aqui().filter(func(q): return gente[q].via != "casa").size()
## Uma vez por segundo, no dono: o código da sala, o lugar dela na lista de salas abertas e as vagas guardadas que venceram.
var _calados := {}
func _olha_sala() -> void:
	var mexeu := false; var ag := Time.get_ticks_msec(); var n := _tom.na_internet() if sala.acesso != "casa" else {}; var c := _novo_portao(); var ps := multiplayer.get_peers()
	for q in _calados.keys(): if not q in ps or gente.has(q): _calados.erase(q)
	for q in ps: if not gente.has(q): _calados[q] = int(_calados.get(q, 0)) + 1; if _calados[q] > 9: _tom.tira(q)      # entrou e não disse quem é: não fica ocupando o lugar de ninguém
	if c != "" and sala.acesso != "casa" and (sala.codigo == "" or direta()): sala.codigo = c; gente[1].porta = c; mexeu = true; _guarda_sala()
	_sem_servico = _sem_servico + 1 if n.size() and sala.codigo == "" and n.estado != "dentro" else 0
	if _sem_servico == 8 and _posso_pedir(): _abre_portao(porta)      # o serviço não responde: tenta sem ele
	elif _sem_servico == 8 and not publica(): pergunta_porta = true; mudou.emit()
	if n.size():
		if n.estado == "dentro" and (n.codigo != sala.codigo or n.heranca != sala.heranca): sala.codigo = n.codigo; sala.heranca = n.heranca; mexeu = true; _tmostra = 0.0; _guarda_sala()
		elif n.fim in [Posto.TROCOU, Posto.DONO_VIVO]:      # o serviço diz que há outra pessoa cuidando da sala
			if resgate or _aqui().all(func(q): return _tom.mudo(q) > 1.3): viro_convidado(); return
			_troca += 1; if _troca < 4: return      # este aparelho pode ter acabado de acordar, sem saber ainda que os outros já foram
			_troca = 0; sala.codigo = ""; sala.heranca = ""; mexeu = true; _poe_na_internet()      # o código ficou com outra pessoa, mas aqui também há gente: a sala segue com um código novo
		_tmostra -= 1.0; var v := {"piloto": gente[1].piloto, "modo": sala.modo, "pista": sala.pista, "fase": sala.fase, "gente": 1 + _aqui().size()}
		if publica() and n.estado == "dentro" and (_tmostra <= 0.0 or v != _mostrei and _tmostra < 56.0): _tmostra = 60.0; _mostrei = v; _tom.ao_servico({"t": "mostra", "d": v})
	for q in _longe.keys(): if not (sala.fase == "corrida" and gente[q].corre) and ag - int(_longe[q]) > GUARDA.sala: _longe.erase(q); _marcas.erase(q); gente.erase(q); mexeu = true
	if sala.fase == "corrida" and corrida and _nguarda % 5 == 0 and _aqui().any(func(q): return not gente[q].corre): sala.resta = corrida.falta(); mexeu = true      # há gente na sala esperando a próxima: ela quer saber quanto falta
	mexeu = _anda_sozinha() or mexeu; if mexeu and dono(): _publica()
## Numa sala aberta a todos ninguém fica preso a quem largou o celular na mesa: a largada tem hora, e depois do placar todos voltam para a sala.
const ANDA := {"primeira": 40.0, "outra": 25.0, "chegou": 12.0, "prontos": 5.0, "placar": 18.0}
var _npres := 0; var _tplacar := 0.0
## Segundos até todos voltarem para a sala depois do placar; INF se quem cuida da sala é que decide.
func falta_voltar() -> float: return maxf(0.0, ANDA.placar - corrida.desde_o_placar()) if publica() and corrida and corrida.T.size() else INF
## Segundos até a corrida começar sozinha, ou INF se ela espera por quem cuida da sala.
func falta_largar() -> float: return maxf(0.0, float(sala.larga) - agora()) if float(sala.get("larga", 0.0)) > 0.0 else INF
func _anda_sozinha() -> bool:
	var n := _presentes().size(); var ag := agora(); var l: float = sala.larga; var x := 0.0
	_tplacar = _tplacar + 1.0 if publica() and sala.fase == "corrida" and corrida and corrida.T.size() else 0.0
	if _tplacar >= ANDA.placar: _tplacar = 0.0; leva("etapa" if sala.modo == "copa" else "sala"); return false
	if publica() and sala.fase == "sala" and n > 0:
		x = l if l > 0.0 else ag + float(ANDA.outra if numero > 0 else ANDA.primeira); if n > _npres: x = maxf(x, ag + ANDA.chegou)
		if todos_prontos(): x = minf(x, ag + ANDA.prontos)
	_npres = n; if x > 0.0 and ag >= x: sala.larga = 0.0; comeca(); return false
	sala.larga = x; return absf(x - l) > .01
## As salas abertas a qualquer pessoa, contadas pelo serviço. Entram na mesma lista das salas por perto, com "codigo" no lugar do endereço.
func busca_publicas() -> void:
	if servico() == "" or _pedindo: return
	_pedindo = true; pede(servico() + "/salas", _chegam_publicas)
var _pedindo := false
func _chegam_publicas(d) -> void:
	_pedindo = false; if _voz == null and salas.is_empty() or not d is Dictionary or not d.get("salas") is Array: return      # a tela já fechou, ou o serviço não respondeu
	for id in salas.keys(): if salas[id].codigo != "": salas.erase(id)
	for s in _le_publicas(d): salas[s.id] = s
	achou.emit()
func _le_publicas(d) -> Array:
	var r := []; if not d is Dictionary: return r
	for s in Crivo.lista(d.get("salas"), 60):
		if not s is Dictionary or _codigo(s.get("c")) == "" or Crivo.num(s.get("p")) != PROTOCOLO: continue
		var pil := str(s.get("piloto", "")); var c := _codigo(s.c)
		r.append({"id": "net" + c, "nome": Jogo.PILOTOS[pil][0] if Jogo.PILOTOS.has(pil) else "", "ip": "", "porta": 0, "codigo": c, "gente": _num(s.get("gente"), 1, MAX), "modo": s.modo if s.get("modo") in MODOS else "rapida", "pista": _lugar(s.get("pista")), "fase": "corrida" if s.get("fase") in ["corrida"] else "sala", "v": Crivo.versao(s.get("v")), "p": PROTOCOLO, "era": 0, "quem": "", "visto": Time.get_ticks_msec() + 20000})
	return r

## A linha da rede no medidor (scripts/hud.gd): quem testa com amigos manda uma foto da tela, e ela diz por onde a corrida foi e quanto demorou. s: segundos desde a última.
const VIA_NOME := {"casa": "rede local", "direta": "internet", "turno": "internet, com desvio", "posto": "internet, de carona"}
func medida(s: float) -> String:
	if _tom == null or not _dentro and not dono(): return ""
	var m := _tom.medida(); if m.is_empty(): return ""
	var l := []; var cam := {}
	if dono(): for q in _aqui(): l.append(roundi(_tom.demora(q) * 1000.0)); cam[VIA_NOME.get(_tom.por_onde(q), "?")] = true
	else: l = [roundi(_tom.volta * 1000.0)]; cam[VIA_NOME.get(_tom.por_onde(1), "?")] = true
	if l.is_empty(): return "rede: ninguém por perto"
	return "rede: %s   %s   chegam %.0f KB/s, saem %.0f KB/s   maior silêncio %d ms" % ["%d ms" % l[0] if l.min() == l.max() else "%d a %d ms" % [l.min(), l.max()], " e ".join(cam.keys()), m.entra / 1000.0 / s, m.sai / 1000.0 / s, m.vazio] + ("   ritmo %d por segundo" % corrida.ritmo() if dono() and corrida and corrida.ritmo() < 30 else "")

# ------------------------------------------------------------------ o diário da ligação: scripts/diario.gd
var _dz := {}; var _tcaiu := 0; var _tcarga := 0      # _dz: como a sala estava no segundo passado
## A cada segundo, o que mudou: quantos somos, quem está fora do ar e por onde vai a conversa.
func _conta_diario() -> void:
	var fora := gente.values().filter(func(f): return f.longe).size(); var z := {"n": gente.size(), "fora": fora, "cod": sala.get("codigo", "") != "", "via": {}}
	if _dz.get("n", 1) != z.n or _dz.get("fora", 0) != fora: Diario.anota("na sala: %d" % (z.n - fora) + (", e %d fora do ar" % fora if fora else ""))
	if z.cod and not _dz.get("cod", false) and dono(): Diario.anota("a sala tem código")
	for q in (_aqui() if dono() else [1]):
		var v := _tom.por_onde(q); z.via[q] = v; var antes: String = _dz.get("via", {}).get(q, ""); if v == antes: continue
		var ms := roundi((_tom.demora(q) if dono() else _tom.volta) * 1000.0); Diario.anota("caminho%s: %s, %d ms" % ["" if antes == "" else " mudou", VIA_NOME.get(v, "nenhum"), ms])
	_dz = z
## Um aviso do jogo sem o código da sala nem endereço nenhum.
func _sem_rastro(m: String) -> String:
	var r := RegEx.create_from_string("\\S*[0-9]\\S*|\\S+\\.[a-z]{2,}\\S*|\\b[A-Z][A-Z -]{4,}"); return r.sub(m, "…", true)

# ------------------------------------------------------------------ jogar agora: com quem estiver na internet
var avulsa := false             # esta sala nasceu do "Jogar agora": enquanto ninguém chega, ela pode dar lugar à de outra pessoa
var _buscando := false; var _fui := {}; var _tjunta := 0.0; var _njunta := 0      # _fui: as salas em que já se tentou entrar
## Entra na melhor sala aberta a qualquer pessoa ou, se não houver nenhuma, abre uma.
func joga_agora() -> bool:
	if servico() == "": return false
	sai(); _fui = {}; _njunta = 0; _tjunta = 0.0; _busca_sala(); return true
func procurando() -> bool: return _buscando
func _busca_sala() -> void: _buscando = true; pede(servico() + "/salas", _escolhe_sala)
## As salas que servem, a melhor na frente: primeiro as que estão esperando, depois as que têm mais gente.
func _boas(d) -> Array:
	var l := _le_publicas(d).filter(func(s): return serve(s) == "" and not _fui.has(s.codigo)); l.shuffle(); l.sort_custom(func(a, b): return a.fase == "sala" if a.fase != b.fase else a.gente > b.gente); return l
func _escolhe_sala(d) -> void:
	if not _buscando or ativa(): return
	if d == null: _buscando = false; ultimo = "Não consegui falar com o serviço de salas. Confira se este aparelho está com internet."; caiu.emit(ultimo); return
	var l := _boas(d); if l.size() and _fui.size() < 5: _tenta_sala(l[0].codigo); return
	_buscando = false; if abre(PORTA, true, "todos"): avulsa = true
	else: caiu.emit(ultimo)
func _tenta_sala(c: String) -> void: entra_codigo(c); _fui[c] = true; _buscando = true; _entrando = 12.0
## Sozinho na sala que abriu, este aparelho olha de tempos em tempos se mais alguém está esperando, e vai até lá. Entre duas salas vazias, muda quem tem o código maior: assim as duas nunca trocam de lugar.
## Quem chama é a tela da sala: quem está escolhendo o piloto ou montando o kart não é puxado dali.
func junta(d: float) -> void:
	if not avulsa or not dono() or gente.size() > 1 or sala.fase != "sala" or not publica() or sala.codigo == "": _tjunta = 0.0; return
	_tjunta += d; if _tjunta < [4.0, 7.0, 10.0, 15.0, 20.0][mini(_njunta, 4)]: return
	_tjunta = 0.0; _njunta += 1; pede(servico() + "/salas", func(r):
		if not avulsa or not dono() or gente.size() > 1 or sala.fase != "sala" or not publica(): return
		_fui = {sala.codigo: true}; var l := _boas(r).filter(func(s): return s.fase == "sala" and (s.gente > 1 or s.codigo < sala.codigo)); if l.size(): _tenta_sala(l[0].codigo); mudou.emit())

# ------------------------------------------------------------------ falas prontas: ninguém digita nada, e ninguém lê o que não devia
const FALAS := ["Oxe!", "Eita!", "Bora!", "Toma!", "Valeu!", "Foi mal!", "Arretado!", "Peraí!"]      # frase nova entra no fim: o que viaja é o número
var _tfala := {}                # aparelho → quando falou nas últimas vezes
## Uma frase por segundo, e cinco a cada doze: quem insiste mais do que isso fala sozinho.
func _pode_falar(q: int) -> bool:
	var ag := Time.get_ticks_msec(); var l: Array = (_tfala.get(q, []) as Array).filter(func(x): return ag - x < 12000); if l.size() > 4 or l.size() and ag - int(l[-1]) < 900: return false
	l.append(ag); _tfala[q] = l; return true
func fala(i: int) -> bool:
	if not _dentro or i < 0 or i >= FALAS.size() or not _pode_falar(eu()): return false
	if dono(): _espalha(1, i)
	else: _fala.rpc_id(1, i)
	falou.emit(eu(), i); return true
func _espalha(q: int, i: int) -> void: var ps := multiplayer.get_peers(); for x in _aqui(): if x != q and x in ps: _falou.rpc_id(x, q, i)
@rpc("any_peer", "call_remote", "reliable")
func _fala(i: int) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or not gente.has(q) or gente[q].longe or i < 0 or i >= FALAS.size() or not _pode_falar(q): return
	_espalha(q, i); falou.emit(q, i)
@rpc("authority", "call_remote", "reliable")
func _falou(q: int, i: int) -> void: if gente.has(q) and i >= 0 and i < FALAS.size() and _pode_falar(q): falou.emit(q, i)

# ------------------------------------------------------------------ convite
func convite() -> String:
	var c: String = sala.get("codigo", ""); if c == "": return ""
	return "Bora correr no Frevo Kart? O código da sala é %s. Copie esta mensagem e, no jogo, abra Jogar em rede, Entrar com código, Colar.%s" % [escrito(c), " %s/%s" % [servico(), c] if servico() != "" and not direta() else ""]
## O código dentro de um texto colado: sozinho, no meio do convite ou no fim do endereço.
static func codigo_no_texto(x: String) -> String:
	if x.length() < 14 and _codigo(x) != "": return _codigo(x)
	var r := RegEx.create_from_string("(?:^|[^A-Za-z0-9])([%s]{5}[- ]?[%s]{5})(?:$|[^A-Za-z0-9])" % [LETRAS, LETRAS]).search(x.left(400)); if r and _codigo(r.get_string(1)) != "": return _codigo(r.get_string(1))
	r = RegEx.create_from_string("(?:^|[^A-Za-z0-9])([%s]{5})(?:$|[^A-Za-z0-9])" % LETRAS).search(x.left(400)); return r.get_string(1) if r else ""
## O serviço de salas de um convite colado: o endereço que vem antes do código de cinco letras, ou "".
static func servico_no_texto(x: String) -> String:
	var r := RegEx.create_from_string("(https?://[A-Za-z0-9.:_/-]+)/[%s]{5}(?:$|[^A-Za-z0-9])" % LETRAS).search(x.left(400)); return url_servico(r.get_string(1)) if r else ""
## Como o código se escreve para alguém ler: o de dez vai em dois grupos.
static func escrito(c: String) -> String: return c.left(5) + "-" + c.substr(5) if c.length() == 10 else c
## Copia o texto e, no Android, abre a janela de compartilhar do sistema. Devolve falso se só copiou.
func compartilha(x: String, titulo := "Chamar para a sala") -> bool:
	DisplayServer.clipboard_set(x); if not Engine.has_singleton("AndroidRuntime"): return false
	var tela = Engine.get_singleton("AndroidRuntime").getActivity(); var Pedido = JavaClassWrapper.wrap("android.content.Intent"); if tela == null or Pedido == null: return false
	var p = Pedido.Intent(); p.setAction("android.intent.action.SEND"); p.putExtra("android.intent.extra.TEXT", x); p.setType("text/plain"); var j = Pedido.createChooser(p, titulo); tela.startActivity(j if j else p); return true
