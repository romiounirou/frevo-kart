class_name Tomada extends MultiplayerPeerExtension
## O fio entre os aparelhos: ENet (UDP, com entrega garantida quando se pede), atendido por uma linha de execução só dele.
## O ENetMultiplayerPeer do motor não serviu por dois motivos. Ele só responde entre um quadro e outro, e montar uma pista trava o aparelho por segundos:
## o outro lado toma o silêncio por queda. E ele desiste da sala inteira na primeira vez que o sistema recusa um envio, o que acontece quando o Wi-Fi pisca
## ou quando o macOS ainda está perguntando se o jogo pode usar a rede. Aqui a conversa continua durante a carga e uma recusa é só uma tentativa perdida.
## O relógio comum também mora aqui, porque medido entre quadros ele erraria um quadro inteiro.

const RELOGIO := 8              # canal das perguntas de hora; os outros são dois por canal do jogo: com e sem garantia de entrega
const CANAIS := 9
const ADEUS := 77               # vai junto com a despedida: quem recebe sabe que a sala fechou, e não que a rede caiu

var volta := 0.0                # segundos que uma mensagem leva para ir e voltar (só no convidado)
var dif := 0.0                  # quanto o relógio do dono está adiante do daqui
var certo := false              # já dá para confiar em dif?
var falhas := 0                 # envios ou leituras recusados pelo sistema, seguidos
var passo := 8                  # milissegundos entre uma olhada e outra
var adeus := false              # o outro lado se despediu antes de sumir
var tunel: Tunel                # a sala também pela internet: scripts/tunel.gd
var base := 0.0                 # o relógio da sala no dono: 0, ou a hora de quem a deixou para este aparelho
var dormiu := false             # este aparelho ficou parado mais tempo do que os outros esperam: quem saiu da sala foi ele
var sono := 90000               # por quantos milissegundos o jogo pode ficar sem olhar o fio antes de este aparelho se calar
var _polou := Time.get_ticks_msec()      # a última vez em que olhou
var segue := false              # ao fechar: a sala continua com outra pessoa, e o código dela também
var _c: ENetConnection; var _t: Thread; var _m := Mutex.new(); var _vai := false; var _dono := false; var _id := 1; var _estado := CONNECTION_DISCONNECTED; var _pac := 20000; var _deles := 7000; var _prova := 2000
var despediu := {}              # quem saiu porque quis: os outros caíram, e podem voltar
var _pares := {}                # número → ENetPacketPeer
var _ouvi := {}                 # número → quando deu sinal pela última vez, em ms
var _vem := []                  # o que a linha de execução recolheu: [de, entrou?] ou [de, canal, modo, bytes]
var _resto := []; var _fila := []; var _canal := 0; var _modo := TRANSFER_MODE_RELIABLE; var _alvo := 0; var _recusa := false
var _ip := ""; var _porta := 0; var _dns := -1; var _tping := 0.0; var _amostras := []; var _usados := {}; var _velhos: Array[Thread] = []      # _usados: números que já passaram por aqui, e que ninguém repete

static func _hora() -> float: return Time.get_ticks_usec() * 1e-6
## Abre as portas para quem quiser entrar.
func serve(porta: int, vagas: int) -> bool:
	_c = ENetConnection.new()
	if _c.create_host_bound("*", porta, vagas, CANAIS) != OK: _c = null; return false
	_dono = true; _id = 1; _estado = CONNECTION_CONNECTED; _liga(); return true
## Bate na porta de outro aparelho. Aceita nome no lugar do número: a tradução corre por fora, sem travar a tela.
func bate(ip: String, porta: int) -> bool:
	_c = ENetConnection.new()
	if _c.create_host(1, CANAIS) != OK: _c = null; return false
	_ip = ip; _porta = porta; _id = generate_unique_id(); _estado = CONNECTION_CONNECTING
	if not ip.is_valid_ip_address(): _dns = IP.resolve_hostname_queue_item(ip)
	_liga(); return true
## Bate numa sala pela internet: o túnel acha o caminho e o ENet conversa com ele, neste mesmo aparelho.
func bate_tunel(t: Tunel) -> bool:
	_c = ENetConnection.new()
	if _c.create_host_bound("127.0.0.1", 0, 1, CANAIS) != OK: _c = null; t.fecha(); return false
	tunel = t; _porta = t.porta_local(); _id = generate_unique_id(); _estado = CONNECTION_CONNECTING; _liga(); return true
## A sala que já está aberta passa a atender também pela internet. Chamado com null, deixa de atender.
func poe_tunel(t: Tunel) -> void:
	_m.lock(); var a := tunel; tunel = t; _m.unlock(); if a and a != t: var f := Thread.new(); f.start(func(): a.fecha()); _velhos.append(f)      # despedir-se do serviço leva um instante, e a tela não espera
func _liga() -> void: _vai = true; _t = Thread.new(); _t.start(_atende)
## Quanto silêncio ainda não é queda, em milissegundos. deles: a menor espera que os outros podem estar usando com este aparelho; prova: quanto ele espera, ao acordar, por um sinal de que ainda há alguém.
func paciencia(ms: int, deles := 7000, prova := 2000) -> void:
	_m.lock(); _pac = ms; _deles = mini(ms, deles); _prova = mini(ms, prova)
	for q in _pares: _ajeita(_pares[q])
	_m.unlock()
## O ENet conta as tentativas perdidas e, depois de um apagão de cinco segundos, desistia justo quando a rede voltava. Quem decide é o relógio daqui: _vigia().
func _ajeita(p: ENetPacketPeer) -> void: p.set_timeout(_pac * 3, _pac * 3, _pac * 3)
## Corta alguém. Nunca com peer_disconnect_now() nem reset(): depois deles, o service() do motor (4.6.3) anda por uma lista já devolvida à memória.
## No motor de desenvolvimento não se nota; no jogo empacotado, derruba o aparelho. Pedindo e dando só um instante para a resposta, o próprio ENet encerra e tira da lista.
func _corta(p: ENetPacketPeer) -> void: p.set_timeout(1, 300, 600); p.peer_disconnect(0)
## Saiu porque quis? Quem caiu ainda pode voltar.
func foi_embora(q: int) -> bool: _m.lock(); var r := despediu.has(q); _m.unlock(); return r
## Há quantos segundos este aparelho não dá sinal.
func mudo(q: int) -> float: _m.lock(); var r := (Time.get_ticks_msec() - int(_ouvi.get(q, Time.get_ticks_msec()))) * .001; _m.unlock(); return maxf(0.0, r)
## Como vai a parte da internet: {estado, codigo, heranca, erro, por}. por é o caminho até o dono: "direta", "turno", "posto" ou "" se ainda não há.
func na_internet() -> Dictionary:
	_m.lock(); var r := {} if tunel == null else {"estado": tunel.posto.estado, "codigo": tunel.posto.codigo, "heranca": tunel.heranca, "fim": tunel.posto.fim, "erro": tunel.erro if tunel.erro != "" else tunel.posto.porque, "por": "" if _dono else tunel.caminho(), "onde": "" if _dono else tunel.onde(), "conhece": tunel.conhece()}; _m.unlock(); return r
## Um recado para o serviço de códigos.
func ao_servico(d: Dictionary) -> void:
	_m.lock(); if tunel: tunel.posto.manda(d)
	_m.unlock()
## Por onde vai a conversa com um convidado: "casa" (rede local), "direta", "turno" ou "posto".
func por_onde(q: int) -> String:
	_m.lock(); var r := "casa"
	if tunel and not _dono: r = tunel.caminho()
	elif _pares.has(q):
		var x := _onde(q)
		if x == "127.0.0.1": var c := tunel.caminho(_pares[q].get_remote_port()) if tunel else ""; r = c if c != "" else r
		elif not Porteiro.desta_rede(x): r = "direta"
	_m.unlock(); return r
func _onde(q: int) -> String: return _pares[q].get_remote_address().trim_prefix("::ffff:")
## O endereço de quem veio de outra casa, batendo direto na porta deste aparelho; "" para quem é desta rede ou veio pelo túnel.
func pela_porta(q: int) -> String: _m.lock(); var x := _onde(q) if _pares.has(q) else ""; _m.unlock(); return "" if x == "" or Porteiro.desta_rede(x) else x
## O endereço de um convidado na rede local, para o caso de a sala passar para ele. Vazio para quem veio pela internet.
func ip_de(q: int) -> String: var c := por_onde(q); _m.lock(); var r := _onde(q) if c == "casa" and _pares.has(q) else ""; _m.unlock(); return r
## Tira um aparelho da sala agora mesmo.
func tira(q: int) -> void:
	_m.lock(); if _pares.has(q): _corta(_pares[q]); _pares.erase(q); _ouvi.erase(q); _vem.append([q, false])
	_m.unlock()
var _vazio := 0                 # o maior silêncio de alguém desde a última medida, em ms
## Para o medidor: bytes que chegaram e que saíram e o maior silêncio desde a última pergunta.
func medida() -> Dictionary: _m.lock(); var r := {"entra": _c.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA), "sai": _c.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA), "vazio": _vazio} if _c else {}; _vazio = 0; _m.unlock(); return r
## Demora de ida e volta até um convidado, em segundos.
func demora(q: int) -> float: _m.lock(); var r: float = _pares[q].get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) * .001 if _pares.has(q) else 0.0; _m.unlock(); return r

# ------------------------------------------------------------------ a linha de execução
var _olhou := 0; var _surdo := 0; var _parede := 0.0      # _parede: a hora do sistema na última olhada. Com a tela apagada o relógio do jogo para, e só ela diz quanto tempo passou
var _acordei := -1.0            # a hora em que este convidado acordou: até o dono responder a uma pergunta feita depois dela, o que chega é correspondência velha e não prova que ele ainda o tem na sala
## Silêncio passado da conta é queda. O tempo em que este aparelho é que dormiu (outro aplicativo na frente, tampa fechada) não conta contra ninguém.
## Mas, se dormiu mais do que os outros esperam, eles já o deram como perdido: bastam uns segundos para saber se ainda há alguém. A espera deles pode ter encurtado enquanto ele dormia: a corrida largou.
func _vigia() -> void:
	var ag := Time.get_ticks_msec(); var dormi := ag - _olhou if _olhou > 0 else 0; var h := Time.get_unix_time_from_system(); var parede := int(clampf(h - _parede, 0.0, 86400.0) * 1000.0) if _olhou > 0 else 0; _parede = h
	if parede - dormi > 2500: dormi = parede
	if dormi > 5000 and tunel: tunel.acorda(ag, dormi)
	if dormi > 1000:
		dormiu = dormi >= _deles; _acordei = _hora() if dormiu and not _dono else -1.0; _tping = 0.0; _surdo = ag + 400 if dormiu and _dono else 0      # o que se acumulou enquanto este aparelho dormia foi dito há muito tempo: não prova que alguém ainda está aqui. O convidado sabe pela resposta do relógio
		for q in _ouvi: _ouvi[q] = mini(ag, int(_ouvi[q]) + dormi) if not dormiu else ag - (_pac - _prova)
	_olhou = ag
	for q: int in _ouvi.keys():
		if ag - int(_ouvi[q]) > _pac or q == 1 and not _dono and _morreu(ag, ag - int(_ouvi[q])): _corta(_pares[q]); _pares.erase(q); _ouvi.erase(q); _vem.append([q, false])
## O jogo de quem cuida da sala morreu? O que está parado atrás de outro aplicativo só se cala, e merece paciência; o que fechou devolve a porta, e o sistema de lá responde que não há ninguém nela. Pela internet, quem conta é o serviço, que viu a ligação dele se fechar.
var _sonda: PacketPeerUDP; var _tsonda := 0; var _vazia := 0      # _vazia: quantas vezes responderam que a porta está vazia
func _morreu(ag: int, calado: int) -> bool:
	if calado < 4000: _sonda = null; _vazia = 0; return false
	if tunel: return calado > 6000 and tunel.dono_foi
	if ag < _tsonda: return false
	_tsonda = ag + 500
	if _sonda == null:
		_sonda = PacketPeerUDP.new(); if _sonda.connect_to_host(_onde(1), _pares[1].get_remote_port()) != OK: return false
	elif _sonda.get_available_packet_count() < 0: _vazia += 1
	_sonda.put_packet(PackedByteArray([0])); return _vazia > 2
func _atende() -> void:
	while true:
		_m.lock()
		if not _vai: _m.unlock(); return
		if Time.get_ticks_msec() - _polou > sono: _m.unlock(); OS.delay_msec(40); continue      # outro aplicativo na frente: no Android só a tela para, e esta linha seguiria respondendo por quem já não está. Calada, os outros percebem a falta
		if _ip != "": _bate_agora()
		if tunel:
			tunel.entra(Time.get_ticks_msec())
			if _estado == CONNECTION_CONNECTING and _porta > 0 and not _dono:
				if tunel.pode(): _c.connect_to_host("127.0.0.1", _porta, CANAIS, _id); _porta = 0
				elif tunel.erro != "": _porta = 0; _vem.append([1, false])
		for i in 96:
			var e: Array = _c.service(0)
			if e[0] == ENetConnection.EVENT_NONE: falhas = 0; break
			if e[0] == ENetConnection.EVENT_ERROR: falhas += 1; break      # recusado agora, tenta de novo na próxima olhada
			_trata(e)
		_vigia()
		if not _dono and _pares.has(1) and _hora() >= _tping:
			_tping = _hora() + (.1 if _amostras.size() < 12 else .5); var b := PackedByteArray(); b.resize(8); b.encode_double(0, _hora()); _pares[1].send(RELOGIO, b, ENetPacketPeer.FLAG_UNSEQUENCED)
		if tunel: _c.flush(); tunel.sai(Time.get_ticks_msec())
		var d := passo; _m.unlock(); OS.delay_msec(d)
func _bate_agora() -> void:
	var ip := _ip
	if _dns >= 0:
		var s := IP.get_resolve_item_status(_dns); if s == IP.RESOLVER_STATUS_WAITING: return
		ip = IP.get_resolve_item_address(_dns) if s == IP.RESOLVER_STATUS_DONE else ""; IP.erase_resolve_item(_dns); _dns = -1
	_ip = ""; if ip == "" or _c.connect_to_host(ip, _porta, CANAIS, _id) == null: _vem.append([1, false])
func _trata(e: Array) -> void:
	var p: ENetPacketPeer = e[1]; var q: int = p.get_meta("q", 0)
	match e[0]:
		ENetConnection.EVENT_CONNECT:
			q = int(e[2]) if _dono else 1
			if _dono and (_recusa or q < 2 or q > 0x7fffffff or _usados.has(q)): _corta(p); return      # acima disso o motor lê um número negativo, que para ele quer dizer "todos menos este"
			_usados[q] = true
			_ajeita(p); p.ping_interval(250); p.throttle_configure(5000, 32, 0)      # sem o freio do ENet: numa rede tremida ele jogaria fora justamente as posições
			p.set_meta("q", q); _pares[q] = p; _ouvi[q] = Time.get_ticks_msec(); _vem.append([q, true])
		ENetConnection.EVENT_DISCONNECT:
			if q == 0 and not _dono: _vem.append([1, false])
			elif _pares.get(q) == p:
				adeus = int(e[2]) == ADEUS; if adeus: despediu[q] = true
				_pares.erase(q); _ouvi.erase(q); _vem.append([q, false])
		ENetConnection.EVENT_RECEIVE:
			var b := p.get_packet(); var c := int(e[3]); if _pares.get(q) != p or b.size() > 65536: return      # já cortado: o que ainda chegar dele não conta; e nenhuma mensagem do jogo chega perto desse tamanho
			if _acordei > 0.0 and c == RELOGIO and b.size() == 16 and b.decode_double(0) >= _acordei: _acordei = -1.0
			var ag := Time.get_ticks_msec(); _vazio = maxi(_vazio, ag - int(_ouvi[q]))
			if _acordei < 0.0 and ag >= _surdo: _ouvi[q] = ag
			if c == RELOGIO: _relogio(p, b)
			else: _vem.append([q, c >> 1, TRANSFER_MODE_UNRELIABLE_ORDERED if c & 1 else TRANSFER_MODE_RELIABLE, b])
## O convidado pergunta a hora; o dono responde na mesma olhada. Vale a volta mais rápida das últimas, que é a que menos erra.
func _relogio(p: ENetPacketPeer, b: PackedByteArray) -> void:
	if _dono:
		if b.size() == 8: b.resize(16); b.encode_double(8, _hora() + base); p.send(RELOGIO, b, ENetPacketPeer.FLAG_UNSEQUENCED)
	elif b.size() == 16:
		var ag := _hora(); var v := ag - b.decode_double(0); var h := b.decode_double(8); if not is_finite(h) or not (v >= 0.0 and v <= 4.0): return
		volta = v if _amostras.is_empty() else lerpf(volta, v, .2); _amostras.append([v, h + v * .5 - ag]); if _amostras.size() > 24: _amostras.pop_front()
		var m: Array = _amostras[0]
		for x in _amostras: if x[0] < m[0]: m = x
		dif = m[1]; certo = _amostras.size() > 4

# ------------------------------------------------------------------ o que o motor pede a um MultiplayerPeer
func _poll() -> void:
	_m.lock(); _polou = Time.get_ticks_msec(); _resto.append_array(_vem); _vem.clear(); _m.unlock()
	while _resto.size():      # na ordem em que aconteceu: quem sai só sai depois de lidas as últimas palavras
		if _resto[0].size() > 2: _fila.append(_resto.pop_front()); continue
		if _fila.size(): return
		var x: Array = _resto.pop_front()
		if x[1]: _estado = CONNECTION_CONNECTED; peer_connected.emit(x[0])
		else:
			var tava := _estado == CONNECTION_CONNECTED
			if tava: peer_disconnected.emit(x[0])
			if not _dono: _estado = CONNECTION_DISCONNECTED; return
func _get_available_packet_count() -> int: return _fila.size()
func _get_packet_peer() -> int: return _fila[0][0] if _fila.size() else 0
func _get_packet_channel() -> int: return _fila[0][1] if _fila.size() else 0
func _get_packet_mode() -> MultiplayerPeer.TransferMode: return _fila[0][2] if _fila.size() else TRANSFER_MODE_RELIABLE
func _get_packet_script() -> PackedByteArray: return _fila.pop_front()[3] if _fila.size() else PackedByteArray()
func _put_packet_script(b: PackedByteArray) -> Error:
	if _c == null: return ERR_UNCONFIGURED
	var g := _modo == TRANSFER_MODE_RELIABLE; var c := _canal * 2 + int(not g); var f := ENetPacketPeer.FLAG_RELIABLE if g else ENetPacketPeer.FLAG_UNSEQUENCED if _modo == TRANSFER_MODE_UNRELIABLE else ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT      # sem isto, o que é grande e não tem garantia seria partido em pedaços garantidos, e as posições seguintes esperariam por eles
	_m.lock()
	for q: int in _pares: if q == _alvo or _alvo == 0 or (_alvo < 0 and q != -_alvo): _pares[q].send(c, b, f)
	_m.unlock(); return OK
func _get_max_packet_size() -> int: return 1 << 24
func _set_transfer_channel(c: int) -> void: _canal = clampi(c, 0, 3)
func _get_transfer_channel() -> int: return _canal
func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void: _modo = m
func _get_transfer_mode() -> MultiplayerPeer.TransferMode: return _modo
func _set_target_peer(q: int) -> void: _alvo = q
func _is_server() -> bool: return _dono
func _get_unique_id() -> int: return _id
func _set_refuse_new_connections(x: bool) -> void: _recusa = x
func _is_refusing_new_connections() -> bool: return _recusa
func _is_server_relay_supported() -> bool: return false
func _get_connection_status() -> MultiplayerPeer.ConnectionStatus: return _estado
func _disconnect_peer(q: int, ja: bool) -> void:
	_m.lock(); var p: ENetPacketPeer = _pares.get(q)
	if p and ja: _corta(p); _pares.erase(q); _ouvi.erase(q)
	elif p: p.peer_disconnect_later(0)
	_m.unlock()
## Despede-se de todos, esperando um instante para o recado chegar, e solta a porta.
func _close() -> void:
	if _c == null: return
	_m.lock(); _vai = false; _m.unlock(); _t.wait_to_finish(); _t = null; if tunel: tunel.saindo = true
	for q in _pares: _pares[q].peer_disconnect_later(ADEUS)
	var fim := Time.get_ticks_msec() + (400 if tunel else 180)      # pela internet o recado demora mais a chegar
	while _pares.size() and Time.get_ticks_msec() < fim:
		var e: Array = _c.service(4 if tunel else 12); if e[0] == ENetConnection.EVENT_ERROR: break
		if tunel: _c.flush(); tunel.sai(Time.get_ticks_msec()); tunel.entra(Time.get_ticks_msec())
		if e[0] == ENetConnection.EVENT_DISCONNECT: _pares.erase(e[1].get_meta("q", 0))
	for q in _pares: _pares[q].peer_disconnect_now(ADEUS)      # aqui pode: não há mais service() depois
	if _dns >= 0: IP.erase_resolve_item(_dns); _dns = -1
	if tunel: _c.flush(); tunel.sai(Time.get_ticks_msec()); tunel.fecha(segue); tunel = null
	for f in _velhos: f.wait_to_finish()
	_velhos.clear()
	_pares.clear(); _ouvi.clear(); _vem.clear(); _resto.clear(); _fila.clear(); _c.flush(); _c.destroy(); _c = null; _estado = CONNECTION_DISCONNECTED
