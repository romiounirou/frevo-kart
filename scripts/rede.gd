extends Node
## Jogo em rede: a sala, quem está nela e o caminho das mensagens.
## Quem abre a sala é o juiz (o "dono"); os outros falam só com ele. Cada aparelho dirige o próprio kart e decide o que acontece com ele;
## o dono cuida dos rivais da máquina, da largada, da ordem de chegada e do placar.
## O fio é scripts/tomada.gd: UDP direto, na rede local ou por endereço digitado. Para salas pela internet troca-se só o fio: docs/online.md.

signal mudou                    # a sala ou as pessoas mudaram
signal achou                    # a lista de salas por perto mudou
signal entrou                   # a sala aceitou este aparelho
signal caiu(motivo: String)     # acabou sem que ninguém daqui tenha pedido

const PORTA := 24810            # a partida
const PROCURA := 24811          # a pergunta "tem sala aí?"
const PROTOCOLO := 1            # muda quando as mensagens mudam
const MAX := 8
const PERGUNTA := "FREVOKART?"
const MODOS := ["rapida", "copa", "eliminacao", "batalha", "moedas"]
const LARGA_EM := 5.8           # segundos entre todos prontos e o "É frevo!"
const ESPERA_CARGA := 75.0      # passado isto, a corrida larga sem quem ainda está carregando
## quanto silêncio ainda não é queda, em ms: na sala a pessoa pode sair do jogo para mandar o endereço a alguém; correndo, nove segundos já são queda
const PACIENCIA := {"sala": 45000, "carga": 25000, "corrida": 9000}

var papel := ""                 # "", "dono" ou "convidado"
var porta := PORTA
var sala := {}                  # modo, classe, pista, hora, copa, maquina, fase ("sala" ou "corrida"), nome
var gente := {}                 # aparelho → {nome, piloto, pecas, pronto, movel, rtt}; o 1 é o dono
var grade := []                 # quem larga nesta corrida, na ordem: {id, dono, pessoa, nome, pecas}
var numero := 0                 # conta as corridas da sala: mensagem de corrida passada é descartada
var t0 := INF                   # hora da largada, no relógio do dono
var corrida: CorridaRede        # a corrida em andamento, quando já está montada
var porta_procura := PROCURA    # os testes trocam, para caber mais de uma sala na mesma máquina
var ultimo := ""                # por que a última sala acabou, para o menu contar
var salas := {}                 # salas achadas por perto: id → {nome, ip, porta, gente, modo, pista, fase, v, visto}

func ativa() -> bool: return papel != ""
func dono() -> bool: return papel == "dono"
func eu() -> int: return multiplayer.get_unique_id() if ativa() else 1
func versao() -> String: return str(ProjectSettings.get_setting("application/config/version", "?"))
func _m() -> SceneMultiplayer: return multiplayer as SceneMultiplayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var m := _m(); m.server_relay = false; m.auth_callback = _apresenta; m.auth_timeout = 12.0
	m.peer_authenticating.connect(func(q: int): _m().send_auth(q, _cartao().to_utf8_buffer()))
	m.peer_disconnected.connect(_foi_embora)
	m.connected_to_server.connect(func(): _ola.rpc_id(1, _ficha()))
	m.connection_failed.connect(func(): _cai.call_deferred(_nao_achei())); m.server_disconnected.connect(func(): _cai.call_deferred(_acabou()))

# ------------------------------------------------------------------ transporte
var _tom: Tomada
func _paciencia(qual: String) -> void: if _tom: _tom.paciencia(PACIENCIA[qual]); _tom.passo = (5 if Jogo.movel() else 3) if qual == "corrida" else 16 if Jogo.movel() else 8      # no celular, menos olhadas: cada uma acorda o processador
## Há quantos segundos o aparelho não dá sinal de vida.
func mudo(q: int) -> float: return _tom.mudo(q) if _tom and q != eu() else 0.0

# ------------------------------------------------------------------ abrir, entrar e sair
var _entrando := 0.0; var _alvo := ""
var rtt: float: get = _volta
func _volta() -> float: return _tom.volta if _tom else 0.0
## Este aparelho está numa corrida da sala?
func correndo() -> bool: return ativa() and grade.size() > 0
func fase_atual() -> String: return "" if not ativa() else "entrando" if _entrando > 0.0 else str(sala.get("fase", "sala"))
func abre(onde := PORTA, anuncia := true) -> bool:
	sai(); var p: MultiplayerPeer = null
	for i in 6:      # outra cópia do jogo pode estar usando a porta de sempre
		porta = onde + i * 10; var x := Tomada.new(); if x.serve(porta, MAX + 2): p = x; break      # duas vagas a mais, para poder dizer "está cheia"
	if p == null: ultimo = "Não consegui abrir a sala. Outro programa pode estar usando a porta %d." % onde; return false
	_tom = p; _paciencia("sala"); multiplayer.multiplayer_peer = p; papel = "dono"; ultimo = ""; _dif = 0.0; gente = {1: _ficha()}
	var modo: String = Jogo.modo if Jogo.modo in MODOS else "rapida"
	sala = {"id": "%08x" % (randi() ^ Time.get_ticks_usec()), "nome": nome_de(1), "modo": modo, "classe": Jogo.classe, "pista": Jogo.pista, "hora": "", "copa": Jogo.copa_qual, "maquina": true, "fase": "sala"}
	_ouve(anuncia); entrou.emit(); mudou.emit(); return true
func entra(ip: String, p: int) -> bool:
	sai(); _alvo = "%s:%d" % [ip, p]; var c := Tomada.new()
	if not c.bate(ip, p): ultimo = "Não entendi o endereço %s." % _alvo; return false
	_tom = c; _paciencia("sala"); porta = p; papel = "convidado"; ultimo = ""; _entrando = 9.0; _dif = 0.0; _acertado = false; multiplayer.multiplayer_peer = c; return true
func sai() -> void:
	_ouve(false)
	if papel == "": return
	papel = ""; _entrando = 0.0; sala = {}; gente = {}; grade = []; t0 = INF; corrida = null; _espera = -1.0
	if _tom: _tom.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); _tom = null
func _exit_tree() -> void: sai()
func _nao_achei() -> String: return "Não achei a sala em %s. Confira o endereço e se os aparelhos estão no mesmo Wi-Fi." % _alvo + (" Se o Wi-Fi estiver sem internet, desligue os dados móveis deste celular." if Jogo.movel() else "")
func _acabou() -> String: return _nao_achei() if fase_atual() == "entrando" else "Quem abriu a sala saiu, e ela foi encerrada." if _tom and _tom.adeus else "A conexão com a sala caiu. Se ela continuar aberta, entre de novo."
func _cai(m: String) -> void:
	if papel == "": return
	sai(); ultimo = m; caiu.emit(m)
	var c := get_tree().current_scene; if (c and c.get("karts") != null) or Jogo.indo_correr: Jogo.ir_menu()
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
	if not d is Dictionary or d.get("jogo") != "frevokart": return "Este endereço não é de uma sala do Frevo Kart."
	if int(d.get("p", 0)) != PROTOCOLO or str(d.get("v", "")) != versao(): return "A sala está na versão %s do jogo e este aparelho, na %s. Deixem os dois iguais." % [d.get("v", "?"), versao()]
	return "A sala está cheia." if papel == "convidado" and d.get("cheia", false) else ""
func _apresenta(q: int, dados: PackedByteArray) -> void:
	var e := _recusa(JSON.parse_string(dados.get_string_from_utf8()) if dados.size() < 600 else null)
	if e == "": _m().complete_auth(q)
	elif papel == "convidado": _cai.call_deferred(e)      # o dono só deixa o prazo vencer: quem chegou já leu o motivo

# ------------------------------------------------------------------ quem está na sala
func nome_de(q: int) -> String:
	var f: Dictionary = gente.get(q, {}); return str(f.nome) if f.get("nome", "") != "" else Jogo.PILOTOS[f.get("piloto", "passista")][0]
func _ficha() -> Dictionary: return {"nome": limpa_nome(Jogo.cfg.get("apelido", "")), "piloto": Jogo.piloto if Carreira.piloto_livre(Jogo.piloto) else "passista", "pecas": Garagem.limpa(Jogo.cfg.kart), "pronto": false, "movel": Jogo.movel(), "livres": Carreira.pilotos_livres(), "rtt": 0.0}
static func limpa_nome(x) -> String:
	var r := ""
	for l in str(x).strip_edges(): if l.unicode_at(0) >= 32 and l.unicode_at(0) != 127 and r.length() < 12: r += l
	return r.strip_edges()
## O que vem de outro aparelho nunca é usado sem conferência.
func _confere(d, antes := {}) -> Dictionary:
	var f := {"nome": "", "piloto": "passista", "pecas": Garagem.limpa({}), "pronto": false, "movel": false, "livres": [], "rtt": 0.0}; f.merge(antes, true)
	if not d is Dictionary: return f
	if d.has("nome"): f.nome = limpa_nome(d.nome)
	if d.has("piloto") and Jogo.PILOTOS.has(str(d.piloto)): f.piloto = str(d.piloto)
	if d.has("pecas"): f.pecas = Garagem.limpa(d.pecas)
	for k in ["pronto", "movel"]: if d.has(k): f[k] = d[k] == true
	if d.get("livres") is Array: f.livres = d.livres.slice(0, 40).filter(func(x): return x is String and Jogo.PILOTOS.has(x))
	if d.get("rtt") is float and is_finite(d.rtt): f.rtt = clampf(d.rtt, 0.0, 9.0)
	return f
static func _num(x, senao: int, ate: int) -> int: return clampi(int(x), 0, ate) if x is int or x is float and is_finite(x) else senao
func _confere_sala(s: Dictionary) -> Dictionary:
	return {"id": str(s.get("id", "")).left(12), "nome": str(s.get("nome", "")).left(40), "modo": s.modo if s.get("modo") in MODOS else "rapida", "classe": _num(s.get("classe"), 1, Jogo.CLASSES.size() - 1), "pista": s.pista if Jogo.INFO.has(s.get("pista")) else "recife_antigo",
		"hora": s.hora if Pista.HORAS.has(s.get("hora")) else "", "copa": _num(s.get("copa"), 0, Jogo.COPAS.size() - 1), "maquina": not (s.get("maquina") is bool and not s.maquina), "fase": "corrida" if str(s.get("fase")) == "corrida" else "sala"}
## A corrida que o dono mandou montar existe neste jogo?
func _confere_corrida(c: Dictionary) -> bool:
	if not (c.get("n") is int and c.get("modo") in MODOS and c.get("classe") is int and c.classe == _num(c.classe, 0, Jogo.CLASSES.size() - 1) and Jogo.INFO.has(c.get("pista")) and c.get("grade") is Array and c.grade.size() <= MAX): return false
	c.hora = c.hora if Pista.HORAS.has(c.get("hora")) else ""
	for q in c.grade:
		if not (q is Dictionary and Jogo.PILOTOS.has(q.get("id")) and q.get("dono") is int and q.get("pessoa") is bool): return false
		q.nome = limpa_nome(q.get("nome", "")); q.pecas = Garagem.limpa(q.get("pecas"))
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
@rpc("any_peer", "call_remote", "reliable")
func _ola(d: Dictionary) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or gente.has(q): return
	if gente.size() >= MAX: _tchau.rpc_id(q, "A sala está cheia."); return
	gente[q] = _confere(d); _sem_repetir(q); _publica()
@rpc("authority", "call_remote", "reliable")
func _tchau(m: String) -> void: _cai.call_deferred(m.left(160))
## O dono conta a todos como a sala está.
func _publica() -> void:
	if not dono(): return
	sala.nome = nome_de(1); var g := {}
	for q in gente: if q != 1: gente[q].rtt = _tom.demora(q)
	for q in gente: g[q] = gente[q].duplicate(); g[q].erase("livres")
	for q in multiplayer.get_peers(): if gente.has(q): _sala.rpc_id(q, sala, g)
	mudou.emit()
@rpc("authority", "call_remote", "reliable")
func _sala(s: Dictionary, g: Dictionary) -> void:
	if papel != "convidado": return
	var novo := _entrando > 0.0; _entrando = 0.0; sala = _confere_sala(s); gente = {}
	for q in g: if q is int and gente.size() < MAX: gente[q] = _confere(g[q])
	if novo: entrou.emit()
	mudou.emit()
## Mudanças do próprio aparelho: nome, piloto, peças, pronto.
func muda_eu(d: Dictionary) -> void:
	if dono(): _muda_de(1, d)
	elif ativa(): _muda.rpc_id(1, d)
@rpc("any_peer", "call_remote", "reliable")
func _muda(d: Dictionary) -> void: var q := multiplayer.get_remote_sender_id(); if dono() and gente.has(q): _muda_de(q, d)
func _muda_de(q: int, d: Dictionary) -> void: gente[q] = _confere(d, gente[q]); _sem_repetir(q); _publica()
## Mudanças da corrida: só o dono.
func ajusta(d: Dictionary) -> void:
	if not dono(): return
	for k in d: sala[k] = d[k]
	_publica()
func todos_prontos() -> bool: return gente.keys().all(func(q): return q == 1 or gente[q].pronto)
func _foi_embora(q: int) -> void:
	if not dono() or not gente.has(q): return
	var n := nome_de(q); gente.erase(q); _carregou.erase(q); _publica()
	for i in grade.size():
		if grade[i].dono != q: continue
		grade[i].dono = 1; grade[i].pessoa = false; var f := ["assume", i, n]; fatos([f]); if corrida: corrida.fato(f, 1)
	_confere_carga()

# ------------------------------------------------------------------ da sala para a rua
var _carregou := {}; var _espera := -1.0
func comeca(copa_nova := true) -> void:
	if not dono(): return
	var c := {"n": numero + 1, "modo": sala.modo, "classe": sala.classe, "hora": sala.hora}; Jogo.classe = sala.classe
	if sala.modo == "copa":
		if copa_nova: Jogo.copa_qual = sala.copa; _nova_copa()
		else: _acerta_copa()
		c.copa = {"qual": Jogo.copa_qual, "etapa": Jogo.copa_etapa, "pontos": Jogo.copa_pontos, "vit": Jogo.copa_vit, "ult": Jogo.copa_ult}; c.pista = Jogo.copa_pistas()[Jogo.copa_etapa]; c.hora = ""
	else: c.pista = sala.pista
	c.grade = _faz_grade(c.pista); sala.fase = "corrida"; for q in gente: gente[q].pronto = false
	_publica(); _vai(c)
	for q in gente: if q != 1: _comeca.rpc_id(q, c)
func _faz_grade(pista: String) -> Array:
	var r := []; var ps := gente.keys(); ps.shuffle(); var oc := ocupados(); var maq: Array = Jogo.PILOTOS.keys().filter(func(p): return not oc.has(p))
	if sala.modo == "copa": maq = Jogo.copa_pontos.keys().filter(func(p): return not oc.has(p))
	else: maq.shuffle()
	for p in maq.slice(0, MAX - ps.size()) if sala.maquina or sala.modo == "copa" else []: r.append({"id": p, "dono": 1, "pessoa": false, "nome": "", "pecas": Garagem.sorteia(p, pista)})
	for q in ps: r.append({"id": gente[q].piloto, "dono": q, "pessoa": true, "nome": str(gente[q].nome), "pecas": gente[q].pecas})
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
	numero = c.n; grade = c.grade; t0 = INF; corrida = null; _fila.clear(); _carregou = {}; _espera = -1.0
	var meu := grade.filter(func(q): return q.dono == eu() and q.pessoa)
	if meu.is_empty(): grade = []; mudou.emit(); return      # chegou com a corrida andando: espera a próxima na sala
	_paciencia("carga"); Jogo.dois = false; Jogo.carreira = Vector2i(-1, -1); Jogo.na_carreira = false
	Jogo.modo = c.modo; Jogo.classe = c.classe; Jogo.pista = c.pista; Jogo.hora = c.hora; Jogo.piloto = meu[0].id
	if c.has("copa") and not dono(): Jogo.copa_qual = c.copa.qual; Jogo.copa_etapa = c.copa.etapa; Jogo.copa_pontos = c.copa.pontos.duplicate(); Jogo.copa_vit = c.copa.vit.duplicate(); Jogo.copa_ult = c.copa.ult.duplicate()
	Jogo.ir_corrida()
## A rua deste aparelho está montada: entrega o que chegou enquanto ela carregava.
func pronta(r: CorridaRede) -> void:
	corrida = r; var f := _fila; _fila = []; for x in f: if x[0][0] in CorridaRede.FICAM: r.fato(x[0], x[1])
## E já apareceu na tela.
func carreguei() -> void:
	if dono(): _carregou[1] = true; _espera = ESPERA_CARGA; _confere_carga()
	else: _carreguei.rpc_id(1, numero)
@rpc("any_peer", "call_remote", "reliable")
func _carreguei(n: int) -> void:
	var q := multiplayer.get_remote_sender_id(); if not dono() or n != numero or not gente.has(q): return
	_carregou[q] = true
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
	sala.fase = "sala"; grade = []; corrida = null; _publica()
	for q in gente: if q != 1: _leva.rpc_id(q, para)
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
	elif ativa(): _fatos.rpc_id(1, numero, l)
@rpc("any_peer", "call_remote", "reliable", 2)
func _fatos(n: int, l: Array) -> void:
	var de := multiplayer.get_remote_sender_id(); if n != numero: return
	if dono():
		l = l.filter(func(f): return CorridaRede.pode(f, de, grade)); if l.is_empty(): return
		for q in _outros(de): _fatos.rpc_id(q, n, l)
	else: l = l.filter(func(f): return CorridaRede.vale(f, grade.size()))
	if corrida: for f in l: corrida.fato(f, de)
	elif _fila.size() < 4000: for f in l: _fila.append([f, de])      # ainda carregando: guarda para quando a rua aparecer
func estados(q: int, b: PackedByteArray) -> void: _estados.rpc_id(q, numero, b)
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
var _ouvido: PacketPeerUDP; var _voz: PacketPeerUDP; var _tproc := 0.0; var _nproc := 0; var _var := []; var _resp := {}
func _ouve(liga: bool) -> void:
	if _ouvido: _ouvido.close(); _ouvido = null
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
		var ag := Time.get_ticks_msec(); if ag - int(_resp.get(ip, -9999)) < 150: continue
		if _resp.size() > 300: _resp.clear()
		_resp[ip] = ag; _ouvido.set_dest_address(ip, pt); _ouvido.put_packet(JSON.stringify({"jogo": "frevokart", "id": sala.id, "nome": sala.nome, "porta": porta, "gente": gente.size(), "modo": sala.modo, "pista": sala.pista, "fase": sala.fase, "v": versao(), "p": PROTOCOLO}).to_utf8_buffer())
func _busca(d: float) -> void:
	var mexeu := false; _tproc -= d
	if _tproc <= 0.0:
		_tproc = 1.2; _nproc += 1; _pergunta("255.255.255.255"); _pergunta("127.0.0.1"); var ips := meus_ips()
		for a: String in ips: _pergunta(a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".255")
		# alguns roteadores não repassam a difusão: aí se pergunta de porta em porta, só na própria rede
		if salas.is_empty() and _nproc % 4 == 2: for a: String in ips.slice(0, 2): for i in range(1, 255): _var.append("%s.%d" % [a.rsplit(".", true, 1)[0], i])
	for i in mini(24, _var.size()): _pergunta(_var.pop_back())
	while _voz.get_available_packet_count() > 0:
		var b := _voz.get_packet(); var ip := _voz.get_packet_ip(); if b.size() > 900: continue
		var s = JSON.parse_string(b.get_string_from_utf8()); if not s is Dictionary or s.get("jogo") != "frevokart" or not s.has("id"): continue
		var id := str(s.id).left(12); var ant: Dictionary = salas.get(id, {}); if ant.size() and ant.ip != ip and ant.ip != "127.0.0.1" and Time.get_ticks_msec() - ant.visto < 3000: continue
		var n := {"id": id, "nome": limpa_nome(s.get("nome", "")), "ip": ip, "porta": clampi(int(s.get("porta", PORTA)), 1, 65535), "gente": clampi(int(s.get("gente", 1)), 1, MAX), "modo": str(s.get("modo", "")) if Jogo.MODOS.has(str(s.get("modo", ""))) else "rapida", "pista": str(s.get("pista", "")) if Jogo.INFO.has(str(s.get("pista", ""))) else "recife_antigo", "fase": "corrida" if s.get("fase") == "corrida" else "sala", "v": str(s.get("v", "?")).left(12), "p": int(s.get("p", 0)), "visto": 0}
		ant = ant.duplicate(); ant.visto = 0; mexeu = mexeu or ant != n; n.visto = Time.get_ticks_msec(); if salas.size() < 40 or salas.has(id): salas[id] = n
	for id in salas.keys(): if Time.get_ticks_msec() - int(salas[id].visto) > 6500: salas.erase(id); mexeu = true
	if mexeu: achou.emit()
func serve(s: Dictionary) -> String:      # por que não dá para entrar nesta sala, ou ""
	return "Versão %s" % s.v if s.p != PROTOCOLO or s.v != versao() else "Cheia" if s.gente >= MAX else ""

func _process(d: float) -> void:
	if _voz: _busca(d)
	if papel == "": return
	if _ouvido: _responde()
	if _entrando > 0.0: _entrando -= d; if _entrando <= 0.0: _cai(_nao_achei()); return
	if _espera > 0.0 and t0 == INF: _espera -= d; if _espera <= 0.0: _da_largada()
	if dono() and sala.fase == "sala" and gente.size() > 1: _tpub -= d; if _tpub <= 0.0: _tpub = 2.0; _publica()      # para a demora de cada um aparecer na lista
	if papel == "convidado": _acerta_hora(d)
