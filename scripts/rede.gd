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

const PORTA := 24810            # a partida
const PROCURA := 24811          # a pergunta "tem sala aí?"
const PROTOCOLO := 2            # muda quando as mensagens mudam
const MAX := 8
const PERGUNTA := "FREVOKART?"
const MODOS := ["rapida", "copa", "eliminacao", "batalha", "moedas"]
const ACESSOS := ["casa", "codigo", "todos"]      # quem entra: só quem está nesta rede; também quem tiver o código; ou qualquer pessoa, pela lista de salas abertas
const VIAS := ["casa", "direta", "turno", "posto"]      # por onde vai a conversa com cada um: scripts/tunel.gd
const LARGA_EM := 5.8           # segundos entre todos prontos e o "É frevo!"
const ESPERA_CARGA := 75.0      # passado isto, a corrida larga sem quem ainda está carregando
## quanto silêncio ainda não é queda, em ms: na sala a pessoa pode sair do jogo para mandar o código a alguém; correndo, sete segundos já são queda
const PACIENCIA := {"sala": 30000, "carga": 25000, "corrida": 7000}
const GUARDA := {"sala": 20000, "corrida": 12000}      # na sala, por quanto tempo se guarda a vaga de quem caiu; na corrida, por quanto tempo a chegada espera por ele
const GUARDADA := "user://sala.json"      # a última sala, para voltar a ela se o jogo fechar sozinho

var papel := ""                 # "", "dono" ou "convidado"
var porta := PORTA
var sala := {}                  # modo, classe, pista, hora, copa, maquina, fase ("sala" ou "corrida"), nome, acesso, codigo, heranca (com ela outra pessoa assume o código)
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
var _eu := 1; var _dentro := false; var _segredo := ""; var _longe := {}; var _barrados := []; var _c := {}; var _ja := false; var _guardado := {}      # _longe: quem caiu, e quando; _c: a última corrida que o dono mandou montar; _ja: a rua daqui já apareceu

func ativa() -> bool: return papel != ""
func dono() -> bool: return papel == "dono"
func eu() -> int: return _eu if ativa() else 1
## A assinatura deste aparelho na sala: todos a conhecem, mas só ele sabe o segredo que a produz.
func selo() -> String: return selo_de(_segredo)
static func selo_de(s: String) -> String: return s.sha256_text().left(16) if s.length() == 32 else ""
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
func _paciencia(qual: String) -> void: if _tom: _tom.paciencia(PACIENCIA[qual]); _tom.passo = (5 if Jogo.movel() else 3) if qual == "corrida" else 16 if Jogo.movel() else 8      # no celular, menos olhadas: cada uma acorda o processador
## Há quantos segundos o aparelho não dá sinal de vida.
func mudo(q: int) -> float: return _tom.mudo(q) if _tom and q != eu() else 0.0
var _saindo := []               # fios antigos se despedindo, cada um na sua linha de execução: a tela de quem corre não espera por eles
func _liga(x: Tomada) -> void: _larga_fio(); _tom = x; _paciencia("sala" if grade.is_empty() else "carga" if t0 == INF else "corrida"); multiplayer.multiplayer_peer = x
func _larga_fio() -> void:
	_dentro = false; var v := _tom; _tom = null; if v == null: return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); var t := Thread.new(); t.start(func(): v.close()); _saindo.append(t)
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
func abre(onde := PORTA, anuncia := true) -> bool:
	sai(); var p: MultiplayerPeer = null
	for i in 6:      # outra cópia do jogo pode estar usando a porta de sempre
		porta = onde + i * 10; var x := Tomada.new(); if _livre(porta) and x.serve(porta, MAX + 2): p = x; break      # duas vagas a mais, para poder dizer "está cheia"
	if p == null: ultimo = "Não consegui abrir a sala. Outro programa pode estar usando a porta %d." % onde; return false
	_segredo = _novo_segredo(); papel = "dono"; _eu = 1; _liga(p); _dentro = true; ultimo = ""; _dif = 0.0; gente = {1: _ficha()}
	var modo: String = Jogo.modo if Jogo.modo in MODOS else "rapida"
	sala = {"id": "%08x" % (randi() ^ Time.get_ticks_usec()), "nome": nome_de(1), "modo": modo, "classe": Jogo.classe, "pista": Jogo.pista, "hora": "", "copa": Jogo.copa_qual, "maquina": true, "fase": "sala", "acesso": Jogo.cfg.sala_acesso if Jogo.cfg.sala_acesso in ACESSOS else "codigo", "codigo": "", "heranca": ""}
	_ouve(anuncia); _poe_na_internet(); _guarda_sala(); entrou.emit(); mudou.emit(); return true
static func _livre(p: int) -> bool: var u := PacketPeerUDP.new(); var r := u.bind(p) == OK; u.close(); return r
func entra(ip: String, p: int) -> bool:
	sai(); _segredo = _novo_segredo()
	if not _bate_casa(ip, p): ultimo = "Não entendi o endereço %s." % _alvo; return false
	papel = "convidado"; ultimo = ""; _entrando = 9.0; _dif = 0.0; _acertado = false; return true
## Entra numa sala da internet pelas cinco letras dela.
func entra_codigo(cod: String) -> bool:
	sai(); _segredo = _novo_segredo(); sala = {"codigo": cod}; _alvo = cod
	if not _bate_codigo(): sala = {}; ultimo = "O serviço de salas ainda não está configurado neste jogo."; return false
	papel = "convidado"; ultimo = ""; _entrando = 25.0; _batendo = 0.0; _dif = 0.0; _acertado = false; return true
func _bate_casa(ip: String, p: int) -> bool:
	_alvo = "%s:%d" % [ip, p]; var x := Tomada.new(); if not x.bate(ip, p): return false
	porta = p; _liga(x); return true
func _bate_codigo() -> bool:
	if servico() == "": return false
	var x := Tomada.new(); if not x.bate_tunel(Tunel.new(servico(), false, sala.codigo, {"p": PROTOCOLO, "v": versao()})): return false
	_liga(x); return true
func sai() -> void:
	_ouve(false); if resgate: fim_do_resgate()
	if papel == "": return
	var segue := _aqui().size() > 0; papel = ""; _eu = 1; era = 0; _entrando = 0.0; sala = {}; gente = {}; grade = []; t0 = INF; corrida = null; _espera = -1.0; _c = {}; _ja = false; _longe = {}; _barrados = []; _guardado = {}; _dentro = false
	if _tom: _tom.segue = segue; _tom.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); _tom = null; if FileAccess.file_exists(GUARDADA): DirAccess.remove_absolute(GUARDADA)
func _exit_tree() -> void: sai(); _varre(true)
func _nao_achei() -> String:
	if resgate and resgate.volta: return "Aquela sala não está mais aberta."
	if sala.get("codigo", "") != "":
		var n := _tom.na_internet() if _tom else {}; if n.get("fim", 0) > 0: return n.erro
		if n.get("estado", "") != "dentro": return "Não consegui falar com o serviço de salas. Confira se este aparelho está com internet."
		return "Os dois aparelhos se acharam, mas as redes não deixaram a conversa passar. Tente pelo 4G ou por outro Wi-Fi." if n.get("conhece", false) else "A sala %s existe, mas quem a abriu não está com o jogo na tela. Peça para voltar ao jogo e tente de novo." % sala.codigo
	return "Não achei a sala em %s. Confira o endereço e se os aparelhos estão no mesmo Wi-Fi." % _alvo + (" Se o Wi-Fi estiver sem internet, desligue os dados móveis deste celular." if Jogo.movel() else "")
## Esperando quem abriu a sala voltar para a tela do jogo?
func espera_dono() -> bool: var n := _tom.na_internet() if _entrando > 0.0 and _tom and _batendo > 5.0 else {}; return n.get("estado", "") == "dentro" and not n.get("conhece", false)
func _cai(m: String) -> void:
	if papel == "": return
	sai(); ultimo = m; caiu.emit(m)
	var c := get_tree().current_scene; if (c and c.get("karts") != null) or Jogo.indo_correr: Jogo.ir_menu()

# ------------------------------------------------------------------ a sala continua: quem cai volta, e se o dono some alguém assume
static func _novo_segredo() -> String: return Crypto.new().generate_random_bytes(16).hex_encode()
## Quem assume se o dono sumir: primeiro quem está correndo; entre eles, computador antes de celular; depois, a ordem da lista.
func fila() -> Array:
	var l := _aqui(); var p := func(q: int) -> int: return l.find(q) + (0 if gente[q].corre else 100) + (10 if gente[q].movel else 0)
	var o := l.duplicate(); o.sort_custom(func(a, b): return p.call(a) < p.call(b)); return o
## O fio se rompeu, ou nem chegou a se formar.
func _sem_fio(x: Tomada) -> void:
	if papel != "convidado" or x == null or x != _tom: return
	if resgate == null and not _dentro: _cai(_nao_achei()); return
	if resgate == null:
		resgate = Resgate.new(fila().find(_eu), x.adeus); procura(true); if x.dormiu: resgate.vez += 6.0      # foi este aparelho que parou: a sala deve continuar lá, com outra pessoa
		virou.emit("" if x.adeus else "Sua ligação com a sala caiu.")
	_larga_fio(); mudou.emit()
func fim_do_resgate() -> void: resgate = null; procura(false)
## Só, mas cuidando da sala, este aparelho achou outra pessoa que também cuida dela: volta a ser convidado.
func viro_convidado() -> void:
	_ouve(false); if _tom: _tom.segue = true
	_larga_fio(); papel = "convidado"; _acertado = false; resgate = Resgate.new(1); mudou.emit()
## Este aparelho passa a cuidar da sala. O relógio, a pista e o placar continuam; os karts de quem ainda não voltou ficam com a máquina daqui.
func assume() -> void:
	var x: Tomada = null
	for i in 12: var y := Tomada.new(); porta = PORTA + i * 10; if _livre(porta) and y.serve(porta, MAX + 2): x = y; break
	if x == null: resgate.vez += 5.0; return
	var velho := _eu; var saiu := nome_de(1) if velho != 1 else ""; var foi := resgate.adeus; var g := {1: gente[velho]}; var ag := Time.get_ticks_msec(); _longe = {}
	for q in gente: if q != velho and q != 1: g[q] = gente[q]
	if velho != 1 and not foi: g[-1 - era] = gente[1]      # quem cuidava da sala também pode voltar, como qualquer pessoa
	for q in g: if q != 1: g[q].longe = true; _longe[q] = ag
	gente = g; gente[1].longe = false; gente[1].pronto = false; era += 1; papel = "dono"; _eu = 1; x.base = _dif; _liga(x); _dentro = true; _ouve(true); _carregou = {1: true} if _ja and grade.size() else {}
	for q in grade: q.dono = 1; q.pessoa = q.pessoa and q.selo == selo()
	if grade.is_empty(): sala.fase = "sala"
	elif t0 == INF and _ja: _espera = ESPERA_CARGA
	_poe_na_internet(); resgate = Resgate.new(-1, false, true) if gente.size() > 1 else null; if resgate == null: procura(false)
	if corrida: corrida.virou()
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
	_longe.erase(antes); _carregou.erase(antes); var g := {}
	for x in gente: g[q if x == antes else x] = gente[x]
	gente = g; gente[q] = _confere(d, gente[q]); gente[q].longe = false; _sem_repetir(q)
## Cada um no seu lugar: na corrida, se há um kart esperando por ele; na sala, se não há.
func _situa(q: int, v: Dictionary) -> void:
	var i := _kart_de(gente[q].selo); var la: bool = v.get("n") is int; var mesma: bool = la and v.n == numero and grade.size() > 0
	if mesma and t0 == INF and v.get("t0") is float and is_finite(v.t0): t0 = v.t0; esperando = []; _espera = -1.0; _paciencia("corrida")      # a largada foi dada enquanto este aparelho ainda carregava
	if sala.fase != "corrida" or i < 0:
		if la: _leva.rpc_id(q, "sala")
	elif mesma:
		_entrega(q, i, Crivo.sim(v.get("dormi"))); if Crivo.sim(v.get("ja")): _carregou[q] = true; if t0 == INF: _confere_carga()
	else:      # o jogo fechou e abriu de novo: monta a rua e só então recebe o kart. Até lá, quem guia é a máquina
		if grade[i].pessoa: var f := ["segura", i]; _na_grade(f); fatos([f]); if corrida: corrida.fato(f, 1)
		var c := _c.duplicate(true); c.grade[i].dono = q; c.grade[i].pessoa = true; _comeca.rpc_id(q, c)
## O kart volta para as mãos de quem é dele. do_zero: o aparelho não tem a corrida na memória, e recebe junto onde o kart está.
func _entrega(q: int, i: int, do_zero: bool) -> void:
	grade[i].dono = q; grade[i].pessoa = true; gente[q].corre = true; var f := ["volta", i, q]
	for x in _outros(q): _fatos.rpc_id(x, numero, [f])
	if corrida: corrida.fato(f, 1)
	var r := {"quem": grade.map(func(g): return [g.dono, g.pessoa]), "t0": t0}; if corrida: r.merge(corrida.resumo(i if do_zero else -1))
	_retoma.rpc_id(q, numero, r)
@rpc("authority", "call_remote", "reliable")
func _retoma(n: int, r: Dictionary) -> void:
	var l = r.get("quem"); if n != numero or grade.is_empty() or not (l is Array and l.size() == grade.size()): return
	for i in l.size(): if l[i] is Array and l[i].size() == 2 and l[i][0] is int and l[i][1] is bool: grade[i].dono = l[i][0]; grade[i].pessoa = l[i][1]
	if r.get("t0") is float and is_finite(r.t0): t0 = r.t0; esperando = []; _paciencia("corrida")
	if corrida: corrida.retoma(r)
	else: _guardado = r
## O que o dono conta sobre quem dirige cada kart vale também para a grade: é dela que sai a próxima sala, se ele sumir.
func _na_grade(f: Array) -> void:
	match f[0]:
		"assume": grade[f[1]].dono = 1; grade[f[1]].pessoa = false; grade[f[1]].selo = ""
		"segura": grade[f[1]].dono = 1; grade[f[1]].pessoa = false
		"volta": grade[f[1]].dono = f[2]; grade[f[1]].pessoa = true
## O jogo pode fechar sozinho (bateria, falta de memória). Com isto guardado, ao abrir de novo ele sabe voltar para o mesmo lugar.
func _guarda_sala() -> void:
	var f := FileAccess.open(GUARDADA, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"id": sala.get("id", ""), "segredo": _segredo, "codigo": sala.get("codigo", ""), "alvo": "" if dono() else _alvo, "nome": sala.get("nome", ""), "quando": int(Time.get_unix_time_from_system())}))
## A sala de onde este aparelho caiu há menos de dez minutos, ou {}.
func guardada() -> Dictionary:
	if ativa() or not FileAccess.file_exists(GUARDADA): return {}
	var d = Crivo.json(FileAccess.get_file_as_string(GUARDADA)); if not d is Dictionary or Crivo.txt(d.get("segredo")).length() != 32 or str(d.get("id", "")) == "": return {}
	return d if absf(Time.get_unix_time_from_system() - Crivo.num(d.get("quando"), 0, 0, 1 << 40)) < 600.0 else {}
func retorna() -> bool:
	var g := guardada(); if g.is_empty(): return false
	sai(); _segredo = g.segredo; sala = {"id": str(g.id), "codigo": _codigo(g.get("codigo"))}; _alvo = str(g.get("alvo", "")); papel = "convidado"; ultimo = ""; _entrando = 20.0; _batendo = 0.0; _dif = 0.0; _acertado = false
	resgate = Resgate.new(-1); resgate.volta = true; procura(true); var e := endereco(_alvo) if ":" in _alvo else []; if e.size(): resgate._alvo = _alvo; resgate._tent = Time.get_ticks_msec(); _bate_casa(e[0], e[1])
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
func _cartao() -> String: return JSON.stringify({"jogo": "frevokart", "p": PROTOCOLO, "v": versao(), "cheia": dono() and gente.size() >= MAX})
func _recusa(d) -> String:
	if not d is Dictionary or Crivo.txt(d.get("jogo")) != "frevokart": return "Este endereço não é de uma sala do Frevo Kart."
	if Crivo.num(d.get("p")) != PROTOCOLO or Crivo.txt(d.get("v")) != versao(): return "A sala está na versão %s do jogo e este aparelho, na %s. Deixem os dois iguais." % [Crivo.txt(d.get("v", "?"), 12), versao()]
	return "A sala está cheia." if papel == "convidado" and Crivo.sim(d.get("cheia")) and resgate == null else ""      # quem caiu tem o lugar guardado
func _apresenta(q: int, dados: PackedByteArray) -> void:
	var e := _recusa(Crivo.json(dados.get_string_from_utf8()) if dados.size() < 600 else null)
	if e == "": _m().complete_auth(q)
	elif papel == "convidado": _cai.call_deferred(e)      # o dono só deixa o prazo vencer: quem chegou já leu o motivo

# ------------------------------------------------------------------ quem está na sala
## Numa sala aberta a qualquer pessoa ninguém lê o que os outros digitaram: cada um aparece com o nome do piloto.
func publica() -> bool: return sala.get("acesso", "") == "todos"
func nome_de(q: int) -> String:
	var f: Dictionary = gente.get(q, {}); return str(f.nome) if f.get("nome", "") != "" and not publica() else Jogo.PILOTOS[f.get("piloto", "passista")][0]
func _ficha() -> Dictionary: return {"nome": limpa_nome(Jogo.cfg.get("apelido", "")), "piloto": Jogo.piloto if Carreira.piloto_livre(Jogo.piloto) else "passista", "pecas": Garagem.limpa(Jogo.cfg.kart), "pronto": false, "movel": Jogo.movel(), "livres": Carreira.pilotos_livres(), "rtt": 0.0, "via": "casa", "longe": false, "corre": false, "ip": "", "selo": selo()}
static func limpa_nome(x) -> String:
	var r := ""
	for l in str(x).strip_edges(): if l.unicode_at(0) >= 32 and l.unicode_at(0) != 127 and r.length() < 12: r += l
	return r.strip_edges()
## O que vem de outro aparelho nunca é usado sem conferência. do_dono: a lista da sala, que traz também o que só ele sabe.
func _confere(d, antes := {}, do_dono := false) -> Dictionary:
	var f := {"nome": "", "piloto": "passista", "pecas": Garagem.limpa({}), "pronto": false, "movel": false, "livres": [], "rtt": 0.0, "via": "casa", "longe": false, "corre": false, "ip": "", "selo": ""}; f.merge(antes, true)
	if not d is Dictionary: return f
	if d.has("nome"): f.nome = limpa_nome(d.nome)
	if d.has("piloto") and Jogo.PILOTOS.has(str(d.piloto)): f.piloto = str(d.piloto)
	if d.has("pecas"): f.pecas = Garagem.limpa(d.pecas)
	for k in ["pronto", "movel"]: if d.has(k): f[k] = Crivo.sim(d[k])
	if d.get("livres") is Array: f.livres = d.livres.slice(0, 40).filter(func(x): return x is String and Jogo.PILOTOS.has(x))
	if not do_dono: return f
	if d.get("rtt") is float and is_finite(d.rtt): f.rtt = clampf(d.rtt, 0.0, 9.0)
	if d.get("via") in VIAS: f.via = d.via
	for k in ["longe", "corre"]: if d.has(k): f[k] = Crivo.sim(d[k])
	if d.get("ip") is String and da_casa(d.ip): f.ip = d.ip
	if d.get("selo") is String: f.selo = d.selo.left(16)
	return f
## Endereço que só existe dentro de uma rede local? Os outros não se contam: ninguém precisa saber o endereço de internet dos demais.
static func da_casa(ip: String) -> bool:
	if not ip.is_valid_ip_address(): return false
	var a := int(ip.get_slice(".", 0)); var b := int(ip.get_slice(".", 1)) if "." in ip else 0
	return a == 10 or a == 192 and b == 168 or a == 172 and b > 15 and b < 32 or a == 169 and b == 254 if "." in ip else ip.to_lower().left(2) in ["fc", "fd", "fe"]
static func _num(x, senao: int, ate: int) -> int: return clampi(int(x), 0, ate) if x is int or x is float and is_finite(x) else senao
func _confere_sala(s: Dictionary) -> Dictionary:
	return {"id": str(s.get("id", "")).left(12), "nome": str(s.get("nome", "")).left(40), "modo": s.modo if s.get("modo") in MODOS else "rapida", "classe": _num(s.get("classe"), 1, Jogo.CLASSES.size() - 1), "pista": s.pista if Jogo.INFO.has(s.get("pista")) else "recife_antigo",
		"hora": s.hora if Pista.HORAS.has(s.get("hora")) else "", "copa": _num(s.get("copa"), 0, Jogo.COPAS.size() - 1), "maquina": not (s.get("maquina") is bool and not s.maquina), "fase": "corrida" if str(s.get("fase")) == "corrida" else "sala",
		"era": _num(s.get("era"), 0, 99999), "acesso": s.acesso if s.get("acesso") in ACESSOS else "casa", "codigo": _codigo(s.get("codigo")), "heranca": str(s.get("heranca", "")).left(80)}
const LETRAS := "BCDFGHJKMNPQRSTVWXZ23456789"      # as mesmas de servico/src/index.js
## O código como foi digitado, só com o que vale: cinco letras ou números; senão, "".
static func _codigo(x) -> String:
	var r := ""
	for l in str(x).to_upper(): if l in LETRAS: r += l
	return r if r.length() == 5 else ""
## A corrida que o dono mandou montar existe neste jogo?
func _confere_corrida(c: Dictionary) -> bool:
	if not (c.get("n") is int and c.get("modo") in MODOS and c.get("classe") is int and c.classe == _num(c.classe, 0, Jogo.CLASSES.size() - 1) and Jogo.INFO.has(c.get("pista")) and c.get("grade") is Array and c.grade.size() <= MAX): return false
	c.hora = c.hora if Pista.HORAS.has(c.get("hora")) else ""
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
	var v := {"segredo": _segredo}; if grade.size(): v.merge({"n": numero, "ja": _ja, "t0": t0, "dormi": corrida != null and corrida.dormi()})
	_ola.rpc_id(1, _ficha(), v)
@rpc("any_peer", "call_remote", "reliable")
func _ola(d: Dictionary, v: Dictionary) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or gente.has(q): return
	var s := selo_de(v.segredo) if v.get("segredo") is String else ""; var antes := 0
	if s != "" and s in _barrados: _tchau.rpc_id(q, "Quem cuida da sala tirou você dela."); return
	for x in gente: if s != "" and x != 1 and gente[x].selo == s: antes = x
	if antes: _de_volta(q, antes, d)
	elif gente.size() >= MAX: _tchau.rpc_id(q, "A sala está cheia."); return
	else: gente[q] = _confere(d); gente[q].selo = s; _sem_repetir(q)
	if resgate: fim_do_resgate()
	_publica(); _situa(q, v)
@rpc("authority", "call_remote", "reliable")
func _tchau(m: String) -> void: _cai.call_deferred(m.left(160))
## O dono conta a todos como a sala está.
func _publica() -> void:
	if not dono(): return
	sala.nome = nome_de(1); sala.era = era; var g := {}
	for q in _aqui(): gente[q].rtt = _tom.demora(q); gente[q].via = _tom.por_onde(q); var ip := _tom.ip_de(q); gente[q].ip = ip if da_casa(ip) else ""
	for q in gente: g[q] = gente[q].duplicate(); g[q].erase("livres"); if publica(): g[q].nome = ""
	for q in multiplayer.get_peers(): if gente.has(q): _sala.rpc_id(q, sala, g)
	mudou.emit()
@rpc("authority", "call_remote", "reliable")
func _sala(s: Dictionary, g: Dictionary) -> void:
	if papel != "convidado": return
	var novo := not _dentro; var cod: String = sala.get("codigo", ""); var velha := era; var perdido := resgate != null and not resgate.volta
	_entrando = 0.0; _dentro = true; _eu = multiplayer.get_unique_id(); sala = _confere_sala(s); era = sala.era; gente = {}
	for q in g: if q is int and gente.size() < MAX: gente[q] = _confere(g[q], {}, true)
	if novo or sala.codigo != cod: _guarda_sala()
	if novo and resgate: fim_do_resgate()
	if novo and not perdido: entrou.emit()
	mudou.emit(); if novo and perdido: virou.emit("Você voltou para a sala." if era == velha else "%s cuida da sala agora." % nome_de(1))
## Mudanças do próprio aparelho: nome, piloto, peças, pronto.
func muda_eu(d: Dictionary) -> void:
	if dono(): _muda_de(1, d)
	elif _dentro: _muda.rpc_id(1, d)
	elif gente.has(_eu): gente[_eu] = _confere(d, gente[_eu]); mudou.emit()      # sem ligação: vai junto com a apresentação, na volta
@rpc("any_peer", "call_remote", "reliable")
func _muda(d: Dictionary) -> void: var q := multiplayer.get_remote_sender_id(); if dono() and gente.has(q): _muda_de(q, d)
func _muda_de(q: int, d: Dictionary) -> void: gente[q] = _confere(d, gente[q]); _sem_repetir(q); _publica()
## Mudanças da corrida: só o dono.
func ajusta(d: Dictionary) -> void:
	if not dono(): return
	for k in d: sala[k] = d[k]
	_publica()
func todos_prontos() -> bool: return _aqui().all(func(q): return gente[q].pronto)
func _foi_embora(q: int) -> void:
	if not dono() or not gente.has(q) or gente[q].longe: return
	var n := nome_de(q); var quis: bool = _tom == null or _tom.despediu.has(q); var i := _kart_de(gente[q].selo); _carregou.erase(q)
	if quis: gente.erase(q)
	else: gente[q].longe = true; gente[q].pronto = false; _longe[q] = Time.get_ticks_msec()      # caiu: o lugar fica guardado
	if i >= 0 and grade[i].dono == q:
		var f := ["assume", i, n] if quis else ["segura", i]; _na_grade(f); fatos([f]); if corrida: corrida.fato(f, 1)
	_publica(); _confere_carga()
	if not quis and _aqui().is_empty(): resgate = Resgate.new(-1, false, true); procura(true)      # todos de uma vez: talvez a rede que caiu seja a daqui
## Tira alguém da sala. Nesta sala, o aparelho dele não entra mais.
func tira(q: int) -> void:
	if not dono() or q == 1 or not gente.has(q): return
	if gente[q].selo != "": _barrados.append(gente[q].selo)
	if gente[q].longe: _longe.erase(q); gente.erase(q); _publica(); return
	_tchau.rpc_id(q, "Quem cuida da sala tirou você dela."); await get_tree().create_timer(.8).timeout; if _tom and gente.has(q): _tom.tira(q)

# ------------------------------------------------------------------ da sala para a rua
var _carregou := {}; var _espera := -1.0
func comeca(copa_nova := true) -> void:
	if not dono(): return
	if resgate: fim_do_resgate()
	var c := {"n": numero + 1, "modo": sala.modo, "classe": sala.classe, "hora": sala.hora}; Jogo.classe = sala.classe
	if sala.modo == "copa":
		if copa_nova: Jogo.copa_qual = sala.copa; _nova_copa()
		else: _acerta_copa()
		c.copa = {"qual": Jogo.copa_qual, "etapa": Jogo.copa_etapa, "pontos": Jogo.copa_pontos, "vit": Jogo.copa_vit, "ult": Jogo.copa_ult}; c.pista = Jogo.copa_pistas()[Jogo.copa_etapa]; c.hora = ""
	else: c.pista = sala.pista
	c.grade = _faz_grade(c.pista); sala.fase = "corrida"; for q in gente: gente[q].pronto = false; gente[q].corre = true
	_publica(); _vai(c)
	for q in _aqui(): _comeca.rpc_id(q, c)
func _faz_grade(pista: String) -> Array:
	var r := []; var ps := [1] + _aqui(); ps.shuffle(); var ls := _longe.keys(); var oc := ocupados(); var maq: Array = Jogo.PILOTOS.keys().filter(func(p): return not oc.has(p))
	if sala.modo == "copa": maq = Jogo.copa_pontos.keys().filter(func(p): return not oc.has(p))
	else: maq.shuffle()
	for p in maq.slice(0, MAX - ps.size() - ls.size()) if sala.maquina or sala.modo == "copa" else []: r.append({"id": p, "dono": 1, "pessoa": false, "nome": "", "pecas": Garagem.sorteia(p, pista), "selo": ""})
	for q in ls: r.append({"id": gente[q].piloto, "dono": 1, "pessoa": false, "nome": "" if publica() else str(gente[q].nome), "pecas": gente[q].pecas, "selo": gente[q].selo})      # caiu agora há pouco: a máquina larga por ele e devolve o kart na volta
	for q in ps: r.append({"id": gente[q].piloto, "dono": q, "pessoa": true, "nome": "" if publica() else str(gente[q].nome), "pecas": gente[q].pecas, "selo": gente[q].selo})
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
func _comeca(c: Dictionary) -> void: if papel == "convidado" and _confere_corrida(c): _vai(c)
func _vai(c: Dictionary) -> void:
	_c = c; numero = c.n; grade = c.grade; t0 = INF; corrida = null; _fila.clear(); _carregou = {}; _espera = -1.0; _ja = false; _guardado = {}
	var meu := grade.filter(func(q): return q.dono == eu() and q.pessoa)
	if meu.is_empty(): grade = []; mudou.emit(); return      # chegou com a corrida andando: espera a próxima na sala
	_paciencia("carga"); Jogo.dois = false; Jogo.carreira = Vector2i(-1, -1); Jogo.na_carreira = false
	Jogo.modo = c.modo; Jogo.classe = c.classe; Jogo.pista = c.pista; Jogo.hora = c.hora; Jogo.piloto = meu[0].id
	if c.has("copa") and not dono(): Jogo.copa_qual = c.copa.qual; Jogo.copa_etapa = c.copa.etapa; Jogo.copa_pontos = c.copa.pontos.duplicate(); Jogo.copa_vit = c.copa.vit.duplicate(); Jogo.copa_ult = c.copa.ult.duplicate()
	Jogo.ir_corrida()
## A rua deste aparelho está montada: entrega o que chegou enquanto ela carregava.
func pronta(r: CorridaRede) -> void:
	corrida = r; var f := _fila; _fila = []; for x in f: if x[0][0] in CorridaRede.FICAM: r.fato(x[0], x[1])
	if _guardado.size(): r.retoma(_guardado); _guardado = {}
## E já apareceu na tela.
func carreguei() -> void:
	_ja = true
	if dono(): _carregou[1] = true; _espera = ESPERA_CARGA; _confere_carga()
	elif _dentro: _carreguei.rpc_id(1, numero)
@rpc("any_peer", "call_remote", "reliable")
func _carreguei(n: int) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or n != numero or not gente.has(q): return
	_carregou[q] = true; var i := _kart_de(gente[q].selo); if i >= 0 and not grade[i].pessoa: _entrega(q, i, true)
	if t0 != INF: _larga.rpc_id(q, numero, t0)      # chegou atrasado: entra andando
	else: _confere_carga(); _falta.rpc_id(q, numero, faltam())
func faltam() -> Array: return grade.filter(func(q): return q.pessoa and not _carregou.has(q.dono)).map(func(q): return q.nome if q.nome != "" else Jogo.PILOTOS[q.id][0])
var esperando := []             # nomes de quem ainda está carregando
@rpc("authority", "call_remote", "reliable")
func _falta(n: int, l: Array) -> void: if n == numero: esperando = l.slice(0, MAX).map(func(x): return str(x).left(40))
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
	sala.fase = "sala"; grade = []; corrida = null; for q in gente: gente[q].corre = false; if _longe.has(q): _longe[q] = Time.get_ticks_msec()
	_publica()
	for q in _aqui(): _leva.rpc_id(q, para)
	_vai_para(para)
@rpc("authority", "call_remote", "reliable")
func _leva(para: String) -> void: _vai_para(para)
func _vai_para(para: String) -> void:
	grade = []; corrida = null; t0 = INF; _paciencia("sala")
	var c := get_tree().current_scene; if c and c.get("karts") == null and not Jogo.indo_correr: return      # já estava na sala
	if para == "podio": Jogo.args["podio"] = 1
	Jogo.ir_menu()

# ------------------------------------------------------------------ mensagens da corrida
var _fila := []
func _outros(menos := 0) -> Array: return grade.filter(func(x): return x.pessoa and x.dono != 1 and x.dono != menos).map(func(x): return x.dono)
func fatos(l: Array) -> void:
	if dono(): for q in _outros(): _fatos.rpc_id(q, numero, l)
	elif _dentro: _fatos.rpc_id(1, numero, l)
@rpc("any_peer", "call_remote", "reliable", 2)
func _fatos(n: int, l: Array) -> void:
	var de := multiplayer.get_remote_sender_id(); if n != numero: return
	if dono():
		l = l.filter(func(f): return CorridaRede.pode(f, de, grade)); if l.is_empty(): return
		for q in _outros(de): _fatos.rpc_id(q, n, l)
	else:
		l = l.filter(func(f): return CorridaRede.vale(f, grade.size()))
		for f in l: _na_grade(f)
	if corrida: for f in l: corrida.fato(f, de)
	elif _fila.size() < 4000: for f in l: _fila.append([f, de])      # ainda carregando: guarda para quando a rua aparecer
func estados(q: int, b: PackedByteArray) -> void: if _dentro: _estados.rpc_id(q, numero, b)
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
		if b.size() > 64 or b.get_string_from_utf8() != PERGUNTA: continue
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
		var s = Crivo.json(b.get_string_from_utf8()); if not s is Dictionary or Crivo.txt(s.get("jogo")) != "frevokart" or not s.has("id"): continue
		var id := str(s.id).left(12); var ant: Dictionary = salas.get(id, {}); if ant.size() and ant.ip != ip and ant.ip != "127.0.0.1" and Time.get_ticks_msec() - ant.visto < 3000 and _num(s.get("era"), 0, 99999) <= ant.era: continue
		var n := {"id": id, "nome": limpa_nome(s.get("nome", "")), "ip": ip, "porta": Crivo.num(s.get("porta"), PORTA, 1, 65535), "gente": Crivo.num(s.get("gente"), 1, 1, MAX), "modo": str(s.get("modo", "")) if Jogo.MODOS.has(str(s.get("modo", ""))) else "rapida", "pista": str(s.get("pista", "")) if Jogo.INFO.has(str(s.get("pista", ""))) else "recife_antigo", "fase": "corrida" if s.get("fase") in ["corrida"] else "sala", "v": str(s.get("v", "?")).left(12), "p": Crivo.num(s.get("p")), "era": _num(s.get("era"), 0, 99999), "quem": str(s.get("quem", "")).left(16), "codigo": "", "visto": 0}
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
		var paga := espera_dono() and _batendo < 180.0; _batendo += d; _entrando = maxf(_entrando - d, 15.0 if paga else 0.0); if _entrando <= 0.0: _cai(_nao_achei()); return
	if _espera > 0.0 and t0 == INF: _espera -= d; if _espera <= 0.0: _da_largada()
	if dono() and sala.fase == "sala" and gente.size() > 1: _tpub -= d; if _tpub <= 0.0: _tpub = 2.0; _publica()      # para a demora de cada um aparecer na lista
	if papel == "convidado" and _dentro: _acerta_hora(d)
	_tolha -= d; if _tolha > 0.0: return
	_tolha = 1.0; _nguarda += 1; if _nguarda % 60 == 0 and resgate == null and _dentro: _guarda_sala()      # a hora de quem ainda está na sala fica em dia: scripts/rede.gd, guardada()
	if _anuncia and _ouvido == null and _nguarda % 3 == 0: _ouve(true)      # outra cópia do jogo, neste mesmo computador, estava com a porta
	if dono(): _olha_sala()

# ------------------------------------------------------------------ a sala na internet
## Onde o endereço do serviço de códigos fica escrito: assim ele pode mudar sem ninguém precisar de uma versão nova do jogo.
const ONDE_SERVICO := "https://raw.githubusercontent.com/romiounirou/frevo-kart/main/servico/endereco.json"
var _tolha := 0.0; var _nguarda := 0; var _tmostra := 0.0; var _mostrei := {}; var _troca := 0
## O endereço do serviço de códigos (pasta servico/), ou "" se este jogo ainda não conhece nenhum: aí só existem as salas da rede local.
func servico() -> String:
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
	h.request_completed.connect(func(r: int, n: int, _c: PackedStringArray, b: PackedByteArray): h.queue_free(); volta.call(Crivo.json(b.get_string_from_utf8()) if r == HTTPRequest.RESULT_SUCCESS and n == 200 else null))
	if h.request(url, PackedStringArray(["User-Agent: Mozilla/5.0 (compatible; FrevoKart)"])) != OK: h.queue_free(); volta.call(null)
## Pergunta ao repositório do jogo qual é o serviço de agora. O último que respondeu fica guardado.
func acha_servico(volta := Callable()) -> void:
	if Jogo.args.has("servico") or Jogo.cfg.servico != "": if volta.is_valid(): volta.call(); return
	pede(str(Jogo.args.get("endereco_em", ONDE_SERVICO)), func(d):
		if d is Dictionary and d.has("servico"): var u := url_servico(d.servico); if u != Jogo.cfg.servico_visto: Jogo.cfg.servico_visto = u; Jogo.salva()
		if volta.is_valid(): volta.call())
func _poe_na_internet() -> void:
	if servico() == "" or _tom == null or sala.acesso == "casa": return
	var d := {"p": PROTOCOLO, "v": versao()}; var herda: bool = sala.codigo != "" and sala.heranca != ""; if herda: d.herda = sala.heranca
	_mostrei = {}; _tom.poe_tunel(Tunel.new(servico(), true, sala.codigo if herda else "", d, porta))
## Quem entra na sala: muda na hora, e a escolha vale para a próxima.
func muda_acesso(x: String) -> void:
	if not dono() or not x in ACESSOS or x == sala.acesso: return
	var antes: String = sala.acesso; sala.acesso = x; Jogo.cfg.sala_acesso = x; Jogo.salva()
	if x == "casa":      # a porta da internet se fecha, e quem entrou por ela sai sabendo por quê
		for q in _aqui(): if _tom.por_onde(q) != "casa": _tchau.rpc_id(q, "Quem cuida da sala deixou só quem está na mesma rede.")
		sala.codigo = ""; sala.heranca = ""; _publica(); await get_tree().create_timer(.8).timeout; if _tom and dono() and sala.acesso == "casa": _tom.poe_tunel(null)
		return
	if antes == "casa": _poe_na_internet()
	elif antes == "todos": _tom.ao_servico({"t": "mostra", "d": null})
	_tmostra = 0.0; _publica()
## Quantas pessoas da sala vieram pela internet.
func de_fora() -> int: return _aqui().filter(func(q): return gente[q].via != "casa").size()
## Uma vez por segundo, no dono: o código da sala, o lugar dela na lista de salas abertas e as vagas guardadas que venceram.
func _olha_sala() -> void:
	var mexeu := false; var ag := Time.get_ticks_msec(); var n := _tom.na_internet()
	if n.size():
		if n.estado == "dentro" and (n.codigo != sala.codigo or n.heranca != sala.heranca): sala.codigo = n.codigo; sala.heranca = n.heranca; mexeu = true; _tmostra = 0.0; _guarda_sala()
		elif n.fim in [Posto.TROCOU, Posto.DONO_VIVO]:      # o serviço diz que há outra pessoa cuidando da sala
			if resgate or _aqui().all(func(q): return _tom.mudo(q) > 1.3): viro_convidado(); return
			_troca += 1; if _troca < 4: return      # este aparelho pode ter acabado de acordar, sem saber ainda que os outros já foram
			_troca = 0; sala.codigo = ""; sala.heranca = ""; mexeu = true; _poe_na_internet()      # o código ficou com outra pessoa, mas aqui também há gente: a sala segue com um código novo
		_tmostra -= 1.0; var v := {"piloto": gente[1].piloto, "modo": sala.modo, "pista": sala.pista, "fase": sala.fase, "gente": 1 + _aqui().size()}
		if publica() and n.estado == "dentro" and (_tmostra <= 0.0 or v != _mostrei and _tmostra < 56.0): _tmostra = 60.0; _mostrei = v; _tom.ao_servico({"t": "mostra", "d": v})
	for q in _longe.keys(): if not (sala.fase == "corrida" and gente[q].corre) and ag - int(_longe[q]) > GUARDA.sala: _longe.erase(q); gente.erase(q); mexeu = true
	if mexeu: _publica()
## As salas abertas a qualquer pessoa, contadas pelo serviço. Entram na mesma lista das salas por perto, com "codigo" no lugar do endereço.
func busca_publicas() -> void:
	if servico() == "" or _pedindo: return
	_pedindo = true; pede(servico() + "/salas", _chegam_publicas)
var _pedindo := false
func _chegam_publicas(d) -> void:
	_pedindo = false; if _voz == null and salas.is_empty() or not d is Dictionary or not d.get("salas") is Array: return      # a tela já fechou, ou o serviço não respondeu
	for id in salas.keys(): if salas[id].codigo != "": salas.erase(id)
	for s in d.salas.slice(0, 40):
		if not s is Dictionary or _codigo(s.get("c")) == "" or Crivo.num(s.get("p")) != PROTOCOLO: continue
		var pil := str(s.get("piloto", "")); var c := _codigo(s.c)
		salas["net" + c] = {"id": "net" + c, "nome": Jogo.PILOTOS[pil][0] if Jogo.PILOTOS.has(pil) else "", "ip": "", "porta": 0, "codigo": c, "gente": _num(s.get("gente"), 1, MAX), "modo": s.modo if s.get("modo") in MODOS else "rapida", "pista": s.pista if Jogo.INFO.has(s.get("pista")) else "recife_antigo", "fase": "corrida" if s.get("fase") in ["corrida"] else "sala", "v": str(s.get("v", "?")).left(12), "p": PROTOCOLO, "era": 0, "quem": "", "visto": Time.get_ticks_msec() + 20000}
	achou.emit()

# ------------------------------------------------------------------ convite
func convite() -> String:
	var c: String = sala.get("codigo", ""); if c == "": return ""
	return "Bora correr no Frevo Kart? O código da sala é %s. No jogo, abra Jogar em rede e escolha Entrar com código.%s" % [c, " %s/%s" % [servico(), c] if servico().begins_with("https://") else ""]
## O código dentro de um texto colado: sozinho, no meio do convite ou no fim do endereço.
static func codigo_no_texto(x: String) -> String:
	if x.length() < 9 and _codigo(x) != "": return _codigo(x)
	var r := RegEx.create_from_string("(?:^|[^A-Za-z0-9])([%s]{5})(?:$|[^A-Za-z0-9])" % LETRAS).search(x.left(400)); return r.get_string(1) if r else ""
## Copia o texto e, no Android, abre a janela de compartilhar do sistema. Devolve falso se só copiou.
func compartilha(x: String) -> bool:
	DisplayServer.clipboard_set(x); if not Engine.has_singleton("AndroidRuntime"): return false
	var tela = Engine.get_singleton("AndroidRuntime").getActivity(); var Pedido = JavaClassWrapper.wrap("android.content.Intent"); if tela == null or Pedido == null: return false
	var p = Pedido.Intent(); p.setAction("android.intent.action.SEND"); p.putExtra("android.intent.extra.TEXT", x); p.setType("text/plain"); var j = Pedido.createChooser(p, "Chamar para a sala"); tela.startActivity(j if j else p); return true
