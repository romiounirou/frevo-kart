class_name Turno extends RefCounted
## Um lugar num repassador (TURN). Serve quando nenhum dos dois roteadores deixa o outro entrar: os dados dão a volta por um endereço que todos alcançam.
## Fala por UDP e, onde só passa navegação de internet (escola, hotel, empresa), por TCP com ou sem TLS.
var estado := "ligando"         # "ligando", "pronto" ou "morto"
var fora := []                  # [ip, porta]: onde os outros devem procurar este aparelho
var vem := []                   # o que chegou: [ip, porta, bytes]
var porque := ""                # por que morreu
var desde := 0                  # quando ganhou o lugar
static var raiz: X509Certificate      # quem assinou o certificado do repassador do laboratório: só os testes mexem nisto
var _u: PacketPeerUDP; var _tcp: StreamPeerTCP; var _tls: StreamPeerTLS; var _resto := PackedByteArray()
var _casa := ""; var _ip := ""; var _porta := 3478; var _dns := -1; var _por_tcp := false; var _seguro := false
var _nome := ""; var _senha := ""; var _reino := ""; var _vez := PackedByteArray(); var _chave := PackedByteArray()
var _pedidos := {}              # tid → {b, t, n, faz}
var _deixo := {}                # ip → quando a permissão foi pedida
var _canal := {}; var _quem := {}; var _firme := {}; var _prox := 0x4000      # "ip|porta" ↔ número curto, que poupa 32 bytes por pacote
var _tren := 0; var _ini := 0; var _foi := false; var _bateu := false; var _carta: Carteiro; var _fila := PackedByteArray(); var _indo := PackedByteArray()      # _fila: o que ainda não coube no TCP; _indo: o pedaço que está saindo

## url: "turn:nome:3478?transport=udp" ou "turns:nome:443?transport=tcp"
func _init(url: String, nome: String, senha: String, carta: Carteiro = null) -> void:
	_carta = carta; _nome = nome; _senha = senha; _seguro = url.begins_with("turns:"); _por_tcp = _seguro or "transport=tcp" in url; var x := url.get_slice(":", 1); var p := url.get_slice(":", 2).get_slice("?", 0)
	if url.count(":") < 2: x = x.get_slice("?", 0)
	_casa = x; _porta = int(p) if p != "" else 5349 if _seguro else 3478
	if _casa.is_valid_ip_address(): _ip = _casa
	else: _dns = IP.resolve_hostname_queue_item(_casa)
	_ini = Time.get_ticks_msec()
func fecha() -> void:
	if _dns >= 0: IP.erase_resolve_item(_dns); _dns = -1
	var tinha := estado == "pronto"; estado = "morto"
	if tinha: var b := _com_nome(Stun.poe(Stun.nova(Stun.RENOVA), Stun.PRAZO, Stun.n32(0))); _escreve(b if _reino == "" else Stun.assina(b, _chave))      # devolve o lugar
	if _carta: _carta.vai()      # o soquete se fecha sozinho quando o último pacote dele sair
	elif _u: _u.close()
	if _tls: _tls.disconnect_from_stream()
	if _tcp: _tcp.disconnect_from_host()
	_u = null; _tls = null; _tcp = null; _fila.clear(); _indo.clear()
func _morre(m: String) -> void: if estado != "morto": porque = m; fecha()

# ------------------------------------------------------------------ o fio até o repassador
func _liga() -> void:
	_foi = true
	if _por_tcp:
		_tcp = StreamPeerTCP.new(); if _tcp.connect_to_host(_ip, _porta) != OK: _morre("sem ligação")
	else:
		_u = PacketPeerUDP.new(); if _u.bind(0, "*") != OK or _u.set_dest_address(_ip, _porta) != OK: _morre("sem porta")
		else: _aloca()
func _tcp_pronto() -> bool:      # só para TCP: a ligação já abriu (e o TLS já se apresentou)?
	_tcp.poll(); var s: int = _tcp.get_status(); if s == StreamPeerTCP.STATUS_CONNECTING: return false
	if s != StreamPeerTCP.STATUS_CONNECTED: _morre("ligação recusada"); return false
	if not _seguro:
		if not _bateu: _bateu = true; _tcp.set_no_delay(true); _aloca()
		return true
	if _tls == null: _tcp.set_no_delay(true); _tls = StreamPeerTLS.new(); if _tls.connect_to_stream(_tcp, _casa, TLSOptions.client(raiz) if raiz else null) != OK: _morre("sem TLS"); return false
	if not _tls.get_status() in [StreamPeerTLS.STATUS_HANDSHAKING, StreamPeerTLS.STATUS_CONNECTED]: _morre("a ligação caiu"); return false
	_tls.poll(); s = _tls.get_status(); if s == StreamPeerTLS.STATUS_HANDSHAKING: return false
	if s != StreamPeerTLS.STATUS_CONNECTED: _morre("TLS recusado"); return false
	if not _bateu: _bateu = true; _aloca()
	return true
## Nunca espera: quem chama está com a trava da Tomada. Por TCP, o que não cabe fica na fila; com a fila cheia, os dados novos se perdem, como se perderiam por UDP.
func _escreve(b: PackedByteArray, dado := false) -> void:
	if _u and _carta: _carta.manda(_u, "", 0, b)
	elif _u: _u.put_packet(b)
	elif _tcp and (_fila.size() < 24000 or not dado and _fila.size() < 60000): _fila.append_array(b); _empurra()
func _empurra() -> void:
	var s: StreamPeer = _tls if _tls else _tcp
	while s:
		if _indo.is_empty(): _indo = _fila.slice(0, 8000); _fila = _fila.slice(8000)
		if _indo.is_empty(): return
		var r: Array = s.put_partial_data(_indo); if r[0] != OK: _morre("a ligação caiu"); return
		if int(r[1]) <= 0: return      # o TLS exige que se insista com o mesmo pedaço: por isso ele fica separado da fila
		_indo = _indo.slice(int(r[1]))
## O TLS entrega um registro por leitura, e cada pacote vem sozinho no seu: lê-se até secar, ou a fila de uma sala cheia cresceria mais depressa do que se lê.
func _le_tcp() -> Array:
	if _tls:
		for i in 400:
			var r: Array = _tls.get_partial_data(16384); if r[0] != OK or r[1].is_empty(): break
			_resto.append_array(r[1])
	else: var n := _tcp.get_available_bytes(); if n > 0: _resto.append_array(_tcp.get_partial_data(n)[1])
	return _fatia()
func _fatia() -> Array:      # corta o que já veio em mensagens inteiras
	var r := []; var i := 0
	while _resto.size() - i >= 4:
		var t := Stun._r16(_resto, i + 2); var tam := 20 + t if _resto[i] < 4 else 4 + (t + 3 & ~3)
		if _resto.size() - i < tam: break
		r.append(_resto.slice(i, i + tam)); i += tam
	if i: _resto = _resto.slice(i)
	return r

# ------------------------------------------------------------------ pedidos
func _com_nome(b: PackedByteArray) -> PackedByteArray:
	if _reino == "": return b
	Stun.poe(b, Stun.USUARIO, _nome.to_utf8_buffer()); Stun.poe(b, Stun.REINO, _reino.to_utf8_buffer()); return Stun.poe(b, Stun.VEZ, _vez)
## Manda um pedido e o repete até a resposta; se é vital e ninguém responde, o lugar está perdido. monta() devolve a mensagem sem assinatura: se a senha da vez vencer, ela é refeita.
func _pede(monta: Callable, faz: Callable, vital := false) -> void:
	var b := _com_nome(monta.call()); if _reino != "": Stun.assina(b, _chave)
	_pedidos[b.slice(8, 20).hex_encode()] = {"b": b, "t": Time.get_ticks_msec(), "n": 1, "monta": monta, "faz": faz, "vital": vital}; _escreve(b)
func _aloca() -> void:
	_pede(func(): return Stun.poe(Stun.nova(Stun.ALOCA), Stun.TRANSPORTE, PackedByteArray([17, 0, 0, 0])), func(m: Dictionary):
		if m.tipo != Stun.ALOCA | 0x100 or not m.campos.has(Stun.LUGAR): _morre("recusou (%d)" % Stun.erro(m)); return
		fora = Stun.le_endereco(m.campos[Stun.LUGAR], m.tid); if fora.is_empty(): _morre("endereço torto"); return
		estado = "pronto"; _tren = Time.get_ticks_msec(); desde = _tren)
func _renova(ag: int) -> void: _tren = ag; _pede(func(): return Stun.poe(Stun.nova(Stun.RENOVA), Stun.PRAZO, Stun.n32(600)), func(m: Dictionary): if m.tipo != Stun.RENOVA | 0x100: _morre("perdeu o lugar"), true)
## O caminho por aqui emudeceu, ou a rede mudou: o repassador reconhece cada lugar pelo endereço de quem o pediu, e esse endereço pode já ser outro. Pergunta logo, em vez de esperar a renovação.
func confere(ag: int) -> void: if estado == "pronto" and ag - _tren > 4000: _renova(ag)
## Diz ao repassador de quem ele pode receber para nós.
func deixa(ip: String) -> void:
	if estado != "pronto" or Time.get_ticks_msec() - int(_deixo.get(ip, -999999)) < 120000: return
	_deixo[ip] = Time.get_ticks_msec(); _pede(func(): var b := Stun.nova(Stun.DEIXA); return Stun.poe(b, Stun.PAR, Stun.endereco(ip, 0, b.slice(8, 20))), func(_m: Dictionary): pass)
## Dá um número curto a um caminho muito usado.
func firma(ip: String, porta: int) -> void:
	var k := "%s|%d" % [ip, porta]; if estado != "pronto" or Time.get_ticks_msec() - int(_firme.get(k, -999999)) < 240000: return
	_firme[k] = Time.get_ticks_msec(); if not _quem.has(k): _quem[k] = _prox; _prox += 1
	var n: int = _quem[k]; _pede(func(): var b := Stun.nova(Stun.CANAL); Stun.poe(b, Stun.NUMERO, PackedByteArray([n >> 8, n & 255, 0, 0])); return Stun.poe(b, Stun.PAR, Stun.endereco(ip, porta, b.slice(8, 20))), func(m: Dictionary): if m.tipo == Stun.CANAL | 0x100: _canal[n] = [ip, porta, Time.get_ticks_msec()])
func manda(ip: String, porta: int, b: PackedByteArray) -> void:
	if estado != "pronto": return
	var n: int = _quem.get("%s|%d" % [ip, porta], 0)
	if _canal.has(n) and Time.get_ticks_msec() - int(_canal[n][2]) < 280000:      # o repassador esquece o número em dez minutos e a permissão em cinco, e joga fora calado o que chegar depois
		var q := PackedByteArray([n >> 8, n & 255, b.size() >> 8, b.size() & 255]); q.append_array(b); if _u == null: while q.size() % 4: q.append(0)
		_escreve(q, true); return
	deixa(ip); var m := Stun.nova(Stun.MANDA); Stun.poe(m, Stun.PAR, Stun.endereco(ip, porta, m.slice(8, 20))); _escreve(Stun.poe(m, Stun.DADOS, b), true)

# ------------------------------------------------------------------ a cada olhada
func gira(ag: int) -> void:
	if estado == "morto": return
	if estado == "ligando" and ag - _ini > 6000: _morre("não respondeu"); return
	if _dns >= 0:
		var s := IP.get_resolve_item_status(_dns); if s == IP.RESOLVER_STATUS_WAITING: return
		if s == IP.RESOLVER_STATUS_DONE: _ip = IP.get_resolve_item_address(_dns)
		IP.erase_resolve_item(_dns); _dns = -1; if _ip == "": _morre("nome não encontrado"); return
	if not _foi: _liga()
	if estado == "morto": return
	if _tcp:
		if not _tcp_pronto(): return
		_empurra(); if estado == "morto": return
		for b in _le_tcp(): _chega(b)
	while _u and _u.get_available_packet_count() > 0:
		var b := _u.get_packet(); if _u.get_packet_ip() == _ip and _u.get_packet_port() == _porta: _chega(b)      # só o repassador fala por aqui
	for k in _pedidos.keys():
		var q: Dictionary = _pedidos.get(k, {}); if q.is_empty() or ag - int(q.t) < mini(1600, 250 << int(q.n)): continue
		if q.n > 6:      # uns oito segundos: se foi só a rede que sumiu por um instante, o lugar continua lá
			_pedidos.erase(k); if estado == "ligando" or q.vital: _morre("não respondeu"); return
			continue
		q.t = ag; q.n += 1; if _u: _escreve(q.b)      # por TCP nada se perde: só se espera
	if estado == "pronto" and ag - _tren > 200000: _renova(ag)
func _chega(b: PackedByteArray) -> void:
	if b.size() < 4: return
	if b[0] >= 0x40 and b[0] < 0x80:
		var c: Array = _canal.get(Stun._r16(b, 0), []); var n := Stun._r16(b, 2); if c.size() and 4 + n <= b.size(): vem.append([c[0], c[1], b.slice(4, 4 + n)])
		return
	if b.size() < 20 or b[1] != Stun.CHEGOU and not _pedidos.has(b.slice(8, 20).hex_encode()): return      # resposta a nada que se tenha pedido: nem se lê
	var m := Stun.le(b); if m.is_empty(): return
	if m.tipo == Stun.CHEGOU:
		var p := Stun.le_endereco(m.campos.get(Stun.PAR, PackedByteArray()), m.tid); if p.size() and m.campos.has(Stun.DADOS): vem.append([p[0], p[1], m.campos[Stun.DADOS]])
		return
	var tid: String = (m.tid as PackedByteArray).hex_encode(); var q: Dictionary = _pedidos.get(tid, {}); if q.is_empty(): return
	_pedidos.erase(tid); var e := Stun.erro(m); if e == 437 and estado == "pronto": _morre("perdeu o lugar"); return      # não há lugar nenhum com este endereço
	if (e == 401 and _reino == "") or e == 438:      # diz quem é, ou a senha da vez venceu: faz o mesmo pedido de novo
		if m.campos.has(Stun.REINO): _reino = Crivo.texto(m.campos[Stun.REINO])
		_vez = m.campos.get(Stun.VEZ, PackedByteArray()); _chave = Stun.chave(_nome, _reino, _senha); _pede(q.monta, q.faz, q.vital); return
	q.faz.call(m)
