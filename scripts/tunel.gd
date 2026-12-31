class_name Tunel extends RefCounted
## O caminho da sala pela internet. O ENet de scripts/tomada.gd fala com este próprio aparelho (127.0.0.1), e o túnel leva cada pacote, cifrado, até o outro lado:
## direto, quando os roteadores deixam, ou abrem uma porta a pedido (scripts/porteiro.gd); por um repassador (TURN), quando não deixam; de carona no serviço de códigos, se nem isso houver.
## Os dois lados batem ao mesmo tempo em todos os endereços possíveis um do outro: o roteador de cada um vê o pacote sair e deixa a resposta entrar.
## Quem recebe aceita de qualquer endereço, desde que a assinatura confira. Por isso um celular pode trocar o Wi-Fi pelo 4G no meio da corrida sem cair.
## Tudo aqui roda na linha de execução da Tomada, com a trava dela fechada.

const DADO := 0; const DADO1 := 1; const DADO2 := 2; const BATE := 3; const ABRE := 4      # o que vai em cada pacote
const CABE := 1150              # maior pedaço num pacote só: assim ele passa inteiro por qualquer rede
const CUSTO := {"direta": 0.0, "turno": 60.0, "posto": 160.0}      # ms a mais que um caminho precisa compensar para ser escolhido
const PRESSA := 5000            # por quanto tempo se bate depressa em todas as portas

class Via:
	var tipo := "direta"; var modo := "direta"; var ip := ""; var porta := 0; var rtt := 0.0; var ok := -99999; var ouvi := -99999; var bati := -99999; var n := 0; var bateu := {}; var morta := false      # morta: passa por um repassador que já não existe. ok: última vez que respondeu a uma batida; ouvi: que algo chegou por aqui; n: batidas sem resposta; bateu: o número de cada uma → quando
	func prazo() -> int: return int(clampf(rtt * 2.5, 200.0, 1500.0))
	## Duas batidas sem resposta e nada mais chegando por aqui: este caminho morreu, ou quase.
	func doente(ag: int) -> bool: return morta or n > 1 and (n > 2 or ag - bati > prazo() / 2) and ag - ouvi > 400 + int(rtt)
	func nota() -> float: return rtt + CUSTO[modo]      # modo: por onde passa de verdade; falar direto com o lugar que o outro lado alugou no repassador também é "turno"
class Ligacao:
	var id := 0; var ke: PackedByteArray; var km: PackedByteArray; var n := 0; var maior := 0; var vistos := 0
	var lo: PacketPeerUDP; var lo_porta := 0; var vias := {}; var via: Via = null; var ini := 0; var pressa := 0; var ouvi := 0; var usa := 0; var meio := PackedByteArray(); var meio_n := -1; var conhece := []; var alugados := {}; var falou := false; var cota := 30.0; var disse := -99999; var deve := false; var outra: Via = null; var outra_n := 0; var outra_ok := 0; var guarda := {}; var cab := PackedByteArray([0, 0]); var fuso := 0      # guarda: o que é garantido e ainda não teve recibo; outra: o caminho que parece melhor do que este, quantas respostas seguidas dele confirmaram isso e quando veio a última; falou: já provou que existe; cota: batidas que ainda pode levar; disse, deve: quando se respondeu ao recado dele, e se falta responder

var dono := false
var posto: Posto
var erro := ""                  # por que não deu
var caminhos := 0               # quantas vezes alguém trocou de caminho
var repetiu := 0                # quantos pedaços garantidos saíram de novo por aqui, sem esperar o ENet
var dono_foi := false           # o serviço viu fechar a ligação de quem cuida da sala, e ninguém veio no lugar
var saindo := false             # este aparelho está indo embora: já não responde por si
var heranca := ""               # o segredo com que outra pessoa da sala pode assumi-la se o dono sumir
var _lig := {}                  # número no serviço → Ligacao
var _u: PacketPeerUDP; var _u2: PacketPeerUDP; var _carta := Carteiro.new(); var _v6 := false; var _enet := 0; var _aes := AESContext.new(); var _crip := Crypto.new(); var _cuidei := 0
var _stun := []                 # servidores: {ip, porta, dns, tid, t, n, viu}
var _carona := true; var _tn: Turno; var _tem_turno := false; var _turnos := []; var _turnos_em := -9999999; var _pedi_turno := -99999; var _qual_turno := 0; var _quero_turno := -1; var _meus := []; var _ips := PackedStringArray(); var _tips := 0; var _url := ""; var _dados := {}; var _renova := 0; var _contei := 0; var _soube := -99999; var _pt: Porteiro; var _pt_vez := 0; var _aberta := []; var _nasci := Time.get_ticks_msec()      # _contei: quando disse a todos onde estou; _soube: quando o dono respondeu pelo serviço

## O dono leva os convidados até a porta do ENet dele; o convidado põe o ENet para falar com porta_local().
func _init(url: String, sou_dono: bool, codigo: String, dados: Dictionary, porta_enet := 0) -> void:
	dono = sou_dono; _url = url; _dados = {"p": dados.p, "v": dados.v}; _enet = porta_enet; _abre_porta(); posto = Posto.new(url, dono, codigo, dados)
	if not dono: _nova(1, _crip.generate_random_bytes(32))
static func _nova_porta() -> PacketPeerUDP:
	var u := PacketPeerUDP.new(); if u.bind(0, "*", 1 << 18) != OK: u.bind(0, "0.0.0.0", 1 << 18)
	return u
func _abre_porta() -> void:
	_u = _nova_porta()
	_ips = _enderecos(); _v6 = Array(_ips).any(func(x): return ":" in x)
static func _enderecos() -> PackedStringArray:
	var r := PackedStringArray(); for x in IP.get_local_addresses(): if Porteiro.de_alguem(x): r.append(x)
	r.sort(); return r
func _nova(id: int, chave: PackedByteArray) -> Ligacao:
	var l := Ligacao.new(); l.id = id; l.ke = _crip.hmac_digest(HashingContext.HASH_SHA256, chave, "cifra".to_utf8_buffer()); l.km = _crip.hmac_digest(HashingContext.HASH_SHA256, chave, "selo".to_utf8_buffer())
	l.set_meta("chave", chave); l.lo = PacketPeerUDP.new(); l.lo.bind(0, "127.0.0.1", 1 << 18); l.ini = Time.get_ticks_msec(); l.ouvi = l.ini; l.usa = l.ini; l.pressa = l.ini + PRESSA
	if dono: l.lo_porta = _enet; l.lo.set_dest_address("127.0.0.1", _enet)
	_lig[id] = l; return l
## O dono está acordado? Enquanto não há caminho até ele, o serviço leva a pergunta de tempos em tempos, e só um jogo aberto na tela responde.
func conhece() -> bool: return _lig.has(1) and _lig[1].conhece.size() > 0 and Time.get_ticks_msec() - _soube < 9000
func porta_local() -> int: return _lig[1].lo.get_local_port() if _lig.has(1) else 0
## O caminho até o dono já respondeu?
func pode() -> bool: return _lig.has(1) and _lig[1].via != null
## Por onde vai a conversa com quem fala por esta porta local: "direta", "turno", "posto" ou "".
func caminho(porta := 0) -> String: var v := _via_de(porta); return v.modo if v else ""
func _via_de(porta := 0) -> Via:
	for id in _lig: var l: Ligacao = _lig[id]; if not dono or l.lo.get_local_port() == porta: return l.via
	return null
## O mesmo, com endereço, para diagnóstico.
func onde(porta := 0) -> String: var v := _via_de(porta); return "%s %s:%d" % [v.tipo, v.ip, v.porta] if v else ""
## segue: a sala continua com outra pessoa, então o código dela não se apaga.
func fecha(segue := false) -> void:
	posto.fecha({"t": "fecha"} if dono and not segue else {"t": "tchau"}); for id in _lig: _lig[id].lo.close()
	if _tn: _tn.fecha()
	if _pt: _pt.fecha()
	if _carta: _carta.fecha(); _carta = null
	for u in [_u, _u2]: if u: u.close()
	_lig.clear(); _u = null; _u2 = null; _tn = null; _pt = null

# ------------------------------------------------------------------ cifra: cada pacote vai fechado e assinado; quem não tem a chave da dupla não lê nem inventa
func _sela(l: Ligacao, tipo: int, corpo: PackedByteArray) -> PackedByteArray:
	l.n += 1; var b := PackedByteArray(); b.resize(7); b[0] = 0xF0 | int(dono) << 3 | tipo; b.encode_u16(1, l.id if dono else posto.eu); b.encode_u32(3, l.n); var p := 16 - corpo.size() % 16; corpo = corpo.duplicate(); var i := corpo.size(); corpo.resize(i + p)
	while i < corpo.size(): corpo[i] = p; i += 1
	var selo := _crip.hmac_digest(HashingContext.HASH_SHA256, l.km, b + corpo).slice(0, 16); _aes.start(AESContext.MODE_CBC_ENCRYPT, l.ke, selo); var c := _aes.update(corpo); _aes.finish(); b.append_array(selo); b.append_array(c); return b
## Devolve o corpo, ou null se o pacote não for legítimo.
func _abre(l: Ligacao, b: PackedByteArray) -> Variant:
	if b.size() < 39 or (b.size() - 23) % 16 or (b[0] >> 3 & 1) == int(dono): return null
	var selo := b.slice(7, 23); _aes.start(AESContext.MODE_CBC_DECRYPT, l.ke, selo); var c := _aes.update(b.slice(23)); _aes.finish()
	if _crip.hmac_digest(HashingContext.HASH_SHA256, l.km, b.slice(0, 7) + c).slice(0, 16) != selo: return null
	var n := b.decode_u32(3)      # pacote repetido não vale duas vezes
	if n > l.maior: l.vistos = l.vistos << (n - l.maior) if n - l.maior < 63 else 0; l.vistos |= 1; l.maior = n
	elif l.maior - n > 62 or l.vistos >> (l.maior - n) & 1: return null
	else: l.vistos |= 1 << (l.maior - n)
	var p := c[c.size() - 1]; if p < 1 or p > 16: return null
	c.resize(c.size() - p); return c

# ------------------------------------------------------------------ a cada olhada
## O que chegou do mundo vai para o ENet.
func entra(ag: int) -> void:
	posto.gira(ag)
	for m in posto.vem:
		if m is Array: _chega(m[1], "posto", "", 0, ag, int(m[0]))
		else: _recado(m, ag)
	posto.vem.clear()
	if posto.estado == "fim":
		if not dono:
			if not pode() and erro == "": erro = posto.porque
		elif posto.fim in [Posto.NAO_ACHEI, Posto.ENCERRADA] and ag > _renova: _renova = ag + 5000; _dados.prox = maxi(2, int(_lig.keys().max()) + 1 if _lig.size() else 2); posto = Posto.new(_url, true, "", _dados)      # o serviço esqueceu a sala: quem está nela nem nota, e ela ganha outro código para quem ainda vier, com números que ninguém daqui usa
	for i in 400:
		if _u.get_available_packet_count() <= 0: break
		var b := _u.get_packet(); if b.size() < 20: continue
		if b[0] >= 0xF0: _chega(b, "direta", _u.get_packet_ip(), _u.get_packet_port(), ag)
		elif b[0] < 4 and _stun.any(func(q): return b.slice(8, 20) == q.tid): _le_stun(b)
	for i in 400:
		if _u2 == null or _u2.get_available_packet_count() <= 0: break
		var b := _u2.get_packet(); if b.size() > 38 and b[0] >= 0xF0: _chega(b, "porta", _u2.get_packet_ip(), _u2.get_packet_port(), ag)
	if _tn:
		_tn.gira(ag); for m in _tn.vem: _chega(m[2], "turno", m[0], m[1], ag)
		_tn.vem.clear()
		if _tn.estado == "pronto" and not _meus.any(func(c): return c[2] == "turno"): _conta()
		elif _tn.estado == "morto": _qual_turno += int(_tn.desde == 0 or ag - _tn.desde < 5000); _tn = null; _quero_turno = ag + (300 if _qual_turno < _turnos.size() else 20000); _conta()
func _chega(b: PackedByteArray, tipo: String, ip: String, porta: int, ag: int, de := 0) -> void:
	if b.size() < 39: return
	var id := b.decode_u16(1) if dono else 1; if not _lig.has(id) or (de and dono and de != id): return
	var l: Ligacao = _lig[id]; var c = _abre(l, b); if c == null: return
	l.ouvi = ag; l.falou = true; var v := _via(l, tipo, ip, porta); v.ouvi = ag
	match b[0] & 7:
		DADO: _entrega(l, c)
		DADO1: l.meio = c; l.meio_n = b.decode_u32(3)
		DADO2: if l.meio_n == b.decode_u32(3) - 1: _entrega(l, l.meio + c)
		BATE: _manda(l, v, ABRE, c)
		ABRE:
			var k: int = (c as PackedByteArray).decode_u32(0) if c.size() == 4 else -1; if not v.bateu.has(k): return      # só vale a resposta que vem de onde se bateu: ninguém aponta a conversa para o endereço de um terceiro
			var bati: int = v.bateu[k]; var r := float(ag - bati); v.bateu.erase(k); v.rtt = r if v.ok < 0 else lerpf(v.rtt, r, .3); v.ok = ag; v.n = 0
			if l.guarda.size(): _repete(l, v, bati, ag)
func _entrega(l: Ligacao, c: PackedByteArray) -> void:
	if l.guarda.size() and c.size() > 9:      # os recibos do ENet vêm na frente de tudo
		var i := 4 if c[0] & 0x80 else 2
		while i + 8 <= c.size() and c[i] & 15 == 1: l.guarda.erase(c[i + 1] << 16 | c[i + 4] << 8 | c[i + 5]); i += 8
	if l.lo_porta: l.lo.put_packet(c)
func _leva(l: Ligacao, v: Via, b: PackedByteArray) -> void:
	if b.size() <= CABE: _manda(l, v, DADO, b)
	else: _manda(l, v, DADO1, b.slice(0, CABE)); _manda(l, v, DADO2, b.slice(CABE))
## O ENet dobra a espera a cada tentativa sem resposta. Quando a rede some por seis segundos, o que é garantido ficaria outros tantos parado depois da volta, e tudo o que veio depois espera por ele.
## Por isso cada pedaço garantido fica guardado aqui até o recibo chegar.
const TAM := [0, 8, 48, 44, 8, 4, 6, 8, 24, 8, 12, 16, 24]      # o cabeçalho de cada tipo de pedaço do ENet: 1 é o recibo; 6 e 8, o que é garantido, inteiro ou partido
func _guarda(l: Ligacao, b: PackedByteArray, ag: int) -> void:
	if b.size() < 8 or b[0] & 0xC0 != 0x80: return      # sem hora no cabeçalho, nada ali é garantido
	l.cab = b.slice(0, 2); l.fuso = (b[2] << 8 | b[3]) - ag; var i := 4
	while i + 4 <= b.size():
		var t := b[i] & 15; if t < 1 or t > 12 or i + TAM[t] > b.size(): return
		var n: int = TAM[t]; if t == 6: n += b[i + 4] << 8 | b[i + 5]
		elif t in [7, 8, 9, 12]: n += b[i + 6] << 8 | b[i + 7]
		if t in [2, 3, 4]: l.guarda.clear()      # uma conversa que começa, ou que acaba
		elif t == 6 or t == 8:
			var k := b[i + 1] << 16 | b[i + 2] << 8 | b[i + 3]
			if l.guarda.has(k): l.guarda[k][0] = ag; l.guarda[k][1] = l.via
			elif l.guarda.size() < 200: l.guarda[k] = [ag, l.via, b.slice(i, i + n), ag]
		i += n
## Uma batida já voltou. O que saiu antes dela pelo mesmo caminho, ou por um que morreu, e ainda não teve recibo se perdeu: vai de novo, com a hora de agora, para o ENet não se enganar sobre a demora da rede.
func _repete(l: Ligacao, v: Via, bati: int, ag: int) -> void:
	var b := PackedByteArray(); var n := 0; var h := (ag + l.fuso) & 0xFFFF; var foi := 0
	for k in l.guarda.keys():
		var x: Array = l.guarda[k]; if ag - int(x[3]) > 20000: l.guarda.erase(k); continue
		if int(x[0]) + 120 > bati or x[1] != v and x[1] and not x[1].doente(ag): continue
		if foi > 24000: break      # aos poucos: a rede acabou de voltar
		x[0] = ag; x[1] = v; foi += x[2].size(); repetiu += 1
		if n and (n > 30 or b.size() + x[2].size() > CABE): _leva(l, v, b); n = 0
		if n == 0: b = l.cab + PackedByteArray([h >> 8, h & 255])
		b.append_array(x[2]); n += 1
	if n: _leva(l, v, b)
func _via(l: Ligacao, tipo: String, ip: String, porta: int) -> Via:
	var k := "%s|%s|%d" % [tipo, ip, porta]; if l.vias.has(k): return l.vias[k]
	var v := Via.new(); v.tipo = tipo; v.modo = "turno" if l.alugados.has("%s|%d" % [ip, porta]) else "direta" if tipo == "porta" else tipo; v.ip = ip; v.porta = porta
	if l.vias.size() >= 40:      # cheio: sai o que está calado há mais tempo
		var pior := ""; for x in l.vias: if l.vias[x] != l.via and (pior == "" or l.vias[x].ouvi < l.vias[pior].ouvi): pior = x
		l.vias.erase(pior)
	l.vias[k] = v; return v
func _manda(l: Ligacao, v: Via, tipo: int, corpo: PackedByteArray) -> void:
	var b := _sela(l, tipo, corpo)
	match v.tipo:
		"direta": _carta.manda(_u, v.ip, v.porta, b)
		"porta": if _u2: _carta.manda(_u2, v.ip, v.porta, b)
		"turno": if _tn: _tn.manda(v.ip, v.porta, b)
		"posto": posto.carga(l.id, b)
## O que o ENet quer mandar sai para o mundo; depois, o que tem hora marcada.
func sai(ag: int) -> void:
	for id in _lig.keys():
		var l: Ligacao = _lig[id]
		for i in 400:
			if l.lo.get_available_packet_count() <= 0: break
			var b := l.lo.get_packet(); if not dono: l.lo_porta = l.lo.get_packet_port(); l.lo.set_dest_address("127.0.0.1", l.lo_porta)
			l.usa = ag; if l.via: _guarda(l, b, ag); _leva(l, l.via, b)
	if ag - _cuidei >= 30:
		var d := minf(ag - _cuidei, 500.0); _cuidei = ag
		for id in _lig.keys():
			var l: Ligacao = _lig[id]; l.cota = minf(30.0, l.cota + d * .1); _cuida(l, ag)
			if dono and ag - l.ouvi > (60000 if l.falou else 30000): l.lo.close(); _lig.erase(id)
		_porta(ag); _pergunta(ag); _minha_rede(ag)
	posto.despacha(ag); _carta.vai()

# ------------------------------------------------------------------ achar e escolher o caminho
func _cuida(l: Ligacao, ag: int) -> void:
	if not dono and l.via == null and posto.estado == "dentro" and ag - _contei > 4000: _conta(true)
	if l.deve: _responde(l, ag)
	var ha := _tn != null and _tn.estado == "pronto"
	for k in l.vias: var v: Via = l.vias[k]; v.morta = v.tipo == "turno" and not ha or v.tipo == "porta" and _u2 == null
	if ha and l.via and l.via.modo == "turno" and l.via.doente(ag): _tn.confere(ag)
	var calou := ag - l.ouvi; var dorme := calou > 15000 and (dono or ag - _soube > 9000)      # faz tempo que não se sabe do outro lado: bate devagar, para não gastar bateria à toa
	if ag > l.pressa and l.falou and (calou > 900 or l.via and l.via.doente(ag)): l.pressa = ag + PRESSA      # calou: bate em tudo de novo
	var correndo := ag < l.pressa and not dorme; var direta := l.via != null and l.via.modo == "direta" and not l.via.doente(ag); var vez := []
	for k in l.vias:
		var v: Via = l.vias[k]; if v.morta: continue
		var espera := 500 if v == l.via else 300 if v == l.outra else 4000
		if v.ok < 0 or ag - v.ok > 5000: espera = 90 if correndo or ag - v.ouvi < 2000 else 1000 if not l.falou else 700 if dorme else 3000 if not direta else 30000      # ainda não respondeu
		elif v.n > 0 and (correndo or v == l.via): espera = v.prazo()      # a última batida ficou sem resposta: repete logo
		elif correndo and ag - v.ok > 600: espera = 90
		if v.tipo == "posto" and v != l.via: espera = maxi(espera, 700) if l.via == null or l.via.doente(ag) else 60000      # a carona só acorda quando faz falta
		if ag - v.bati >= espera: vez.append(v)
	if vez.size() > l.cota: vez.sort_custom(func(a: Via, b: Via): return a != b and (a == l.via or b != l.via and a.bati < b.bati))
	for v: Via in vez:      # a cota impede que alguém use este aparelho para encher de pacotes o endereço de um terceiro
		if l.cota < 1.0: break
		l.cota -= 1.0; v.bati = ag; v.n += 1; var c := _crip.generate_random_bytes(4); if v.bateu.size() > 24: v.bateu.erase(v.bateu.keys()[0])
		v.bateu[c.decode_u32(0)] = ag; _manda(l, v, BATE, c)
	if _carona and posto.estado == "dentro" and l.conhece.size() and not l.vias.has("posto||0") and ag - l.ini > (2600 if _tem_turno else 1300): _via(l, "posto", "", 0)
	var m: Via = null
	for k in l.vias: var v: Via = l.vias[k]; if ag - v.ok < 6000 and not v.doente(ag) and (m == null or v.nota() < m.nota()): m = v
	if m != null and m != l.via and (l.via == null or l.via.doente(ag) or ag - l.via.ok > 6000 or _compensa(l, m, ag)): caminhos += int(l.via != null); l.via = m; l.outra = null
	elif m == l.via: l.outra = null
	if l.via and l.via.tipo == "turno" and _tn: _tn.firma(l.via.ip, l.via.porta)
	# sem caminho direto: pede um lugar no repassador. Se nenhum STUN respondeu, esta rede barra o UDP: vai logo pelo TCP
	if not _tem_turno or _tn or direta or l.conhece.is_empty() or ag < _quero_turno: return
	var cego := not _stun.any(func(q): return q.viu.size()); var falta := (1500 if cego or not dono else 4500) - (ag - l.ini)      # o convidado pede primeiro: um lugar só já serve aos dois
	if _turnos.is_empty() or ag - _turnos_em > 5400000:      # a senha do repassador só se pede quando faz falta, e vale por umas horas
		if falta < 900 and ag - _pedi_turno > 6000 and posto.estado == "dentro": _pedi_turno = ag; posto.manda({"t": "turn"})
		return
	if falta > 0: return
	var ts := _turnos.filter(func(x): return not cego or "tcp" in x[0] or x[0].begins_with("turns:")); if ts.size(): var t: Array = ts[_qual_turno % ts.size()]; _tn = Turno.new(t[0], t[1], t[2], _carta)
## Trocar um caminho que funciona por um mais rápido só depois de medir os dois agora: a demora guardada de um caminho parado é de quando a rede estava vazia.
func _compensa(l: Ligacao, m: Via, ag: int) -> bool:
	if m.nota() >= l.via.nota() * .85 - 8.0: l.outra = null; return false
	if l.outra != m: l.outra = m; l.outra_n = 0; l.outra_ok = ag
	elif m.ok > l.outra_ok: l.outra_ok = m.ok; l.outra_n += 1
	return l.outra_n >= (1 if m.modo == "direta" and l.via.modo != "direta" else 4)
## O outro lado contou onde pode ser achado.
func _conhece(l: Ligacao, c, ag: int) -> void:
	if not c is Array: return
	if l.conhece.is_empty(): l.ini = ag
	for x in (c as Array).slice(0, 16):
		if not (x is Array and x.size() == 3 and x[0] is String and (x[1] is float or x[1] is int) and x[1] > 0 and x[1] < 65536 and x[2] is String and Porteiro.de_alguem(x[0])) or x in l.conhece: continue
		if _meus.any(func(e): return e[0] == x[0] and int(e[1]) == int(x[1])): continue      # é a minha própria porta
		if l.conhece.size() >= 40: l.conhece.pop_front()
		l.conhece.append(x); l.pressa = ag + PRESSA; _poe_vias(l, x)
	var tem := {}
	for x in (c as Array).slice(0, 16): if x is Array and x.size() == 3 and (x[1] is float or x[1] is int) and x[2] is String and x[2] == "turno": tem["%s|%d" % [x[0], int(x[1])]] = true
	for k in l.vias: var v: Via = l.vias[k]; if v.tipo == "direta" and v.modo == "turno" and not tem.has("%s|%d" % [v.ip, v.porta]): v.n = maxi(v.n, 3); v.ouvi = mini(v.ouvi, ag - 3000)      # o outro lado já não conta com aquele lugar no repassador: o caminho por lá acabou
func _poe_vias(l: Ligacao, x: Array) -> void:
	if ":" in x[0] and not _v6: return
	var k := "%s|%d" % [x[0], int(x[1])]
	if x[2] == "turno":
		if l.alugados.size() > 40: l.alugados.erase(l.alugados.keys()[0])
		l.alugados[k] = true; if l.vias.has("direta|" + k): l.vias["direta|" + k].modo = "turno"      # a batida de lá chegou antes deste recado
	if x[2] != "casa": _via(l, "turno", x[0], int(x[1]))
	_via(l, "direta", x[0], int(x[1]))
## Um convidado contou onde está: o dono conta de volta, no máximo uma vez por segundo.
func _responde(l: Ligacao, ag: int) -> void:
	l.deve = ag - l.disse < 1000; if not l.deve: l.disse = ag; posto.manda({"t": "para", "a": l.id, "d": {"c": _meus}})
func _recado(m: Dictionary, ag: int) -> void:
	match m.get("t"):
		"sala": _arruma(m, ag)
		"turn": _turnos = _os_turnos(m.get("l")); _turnos_em = ag; _qual_turno = 0; if _turnos.is_empty(): _quero_turno = ag + 20000
		"dono": dono_foi = false; _conta(true)      # quem abriu a sala chegou, ou voltou, depois de mim
		"foi": dono_foi = true
		"vivo?": if not saindo: posto.manda({"t": "vivo"})      # alguém quer assumir a sala, e o serviço pergunta se o dono ainda está aqui
		"sai": pass      # a ligação com o serviço caiu; a corrida pode seguir pelo caminho direto
		"vem":
			var de := Crivo.num(m.get("de")); var d = m.get("d"); if not d is Dictionary or de < 1 or de > 65535: return
			if dono and d.get("k") is String:
				var k := Crivo.chave(d.k); if k.size() != 32: return
				if _lig.has(de) and _lig[de].get_meta("chave") != k:
					if _lig[de].falou and ag - _lig[de].ouvi < 5000: return      # o número é de alguém que está aqui, falando
					_lig[de].lo.close(); _lig.erase(de)
				for x in _lig.keys(): if x != de and _lig[x].get_meta("chave") == k: var l: Ligacao = _lig[x]; _lig.erase(x); l.id = de; _lig[de] = l      # o serviço deu outro número à mesma pessoa
				if not _lig.has(de):
					if _lig.size() > 12:      # cheio: sai quem está calado há mais tempo, se não for alguém que está mesmo na conversa
						var velho: int = _lig.keys()[0]; for x in _lig: if _lig[x].ouvi < _lig[velho].ouvi: velho = x
						if _lig[velho].falou and ag - _lig[velho].ouvi < 5000: return
						_lig[velho].lo.close(); _lig.erase(velho)
					_nova(de, k)
				_responde(_lig[de], ag)
			if not dono: _soube = ag
			if _lig.has(de): _conhece(_lig[de], d.get("c"), ag)
func _arruma(m: Dictionary, ag: int) -> void:
	heranca = Crivo.txt(m.get("h"), 80); _carona = Crivo.sim(m.get("carona", true)); dono_foi = Crivo.sim(m.get("so"))
	_tem_turno = Crivo.sim(m.get("turn")) or m.get("turn") is Array and m.turn.size() > 0
	if _stun.is_empty() and m.get("stun") is Array:
		for s in m.stun.slice(0, 4):
			var h := str(s).get_slice(":", 0); var p := int(str(s).get_slice(":", 1)); var q := {"ip": h if h.is_valid_ip_address() else "", "porta": p if p > 0 else 3478, "dns": -1, "tid": PackedByteArray(), "t": -99999, "n": 0, "viu": []}
			if q.ip == "": q.dns = IP.resolve_hostname_queue_item(h, IP.TYPE_IPV4)
			_stun.append(q)
	_conta(true); _pergunta(ag)
static func _os_turnos(x) -> Array: return Crivo.lista(x, 6).filter(func(q): return q is Array and q.size() == 3 and q[0] is String and q[0].begins_with("turn")).map(func(q): return [q[0].left(200), str(q[1]).left(300), str(q[2]).left(300)])
## Conta aos outros onde este aparelho pode ser achado.
func _conta(sempre := false) -> void:
	_contei = Time.get_ticks_msec(); var c := []; var p := _u.get_local_port()
	for q in _stun: if q.viu.size() and not [q.viu[0], q.viu[1], "fora"] in c: c.append([q.viu[0], q.viu[1], "fora"])
	if _aberta.size() and not _aberta in c: c.append(_aberta)
	for ip in _ips: if c.size() < 9: c.append([ip, p, "v6" if ":" in ip else "casa"])
	if _tn and _tn.estado == "pronto": c.append([_tn.fora[0], _tn.fora[1], "turno"])
	if c == _meus and not sempre: return
	_meus = c
	for id in _lig:
		var d := {"c": c}; _lig[id].disse = _contei; _lig[id].deve = false
		if not dono: d["k"] = Marshalls.raw_to_base64(_lig[id].get_meta("chave"))
		posto.manda({"t": "para", "a": id, "d": d})

# ------------------------------------------------------------------ o endereço deste aparelho visto de fora
## O dono pede logo uma porta ao roteador; o convidado, só se a conversa direta não saiu em dois segundos.
## Há roteador que troca de porta a cada destino. Nele, quem já bateu em alguém fica com essa conversa presa à porta sorteada, e a que se abre depois não serve para ela: a que vai ser aberta tem de ser nova, sem conversa nenhuma.
func _porta(ag: int) -> void:
	if _pt == null:
		var sei := _stun.filter(func(q): return q.viu.size()).size() > 1 or ag - _nasci > 1500      # que roteador é este? São precisas duas respostas para saber
		if sei and ag - _nasci > (300 if dono else 2500) and (dono or _lig.has(1) and _lig[1].conhece.size() and (_lig[1].via == null or _lig[1].via.modo != "direta")):
			if _sorteia(): _u2 = _nova_porta()
			_pt = Porteiro.new((_u2 if _u2 else _u).get_local_port())
	elif _pt.vez != _pt_vez:
		_pt_vez = _pt.vez; var x := _pt.como(); if x[0] == "abriu": _aberta = [x[1], x[2], "fora"]; _conta()
## Dois servidores viram este aparelho em portas diferentes?
func _sorteia() -> bool: var v := _stun.filter(func(q): return q.viu.size()).map(func(q): return q.viu[1]); return v.size() > 1 and v.any(func(p): return p != v[0])
func _pergunta(ag: int) -> void:
	for q in _stun:
		if q.dns >= 0:
			var s := IP.get_resolve_item_status(q.dns); if s == IP.RESOLVER_STATUS_WAITING: continue
			q.ip = IP.get_resolve_item_address(q.dns) if s == IP.RESOLVER_STATUS_DONE else ""; IP.erase_resolve_item(q.dns); q.dns = -1
		if q.ip == "" or ag - int(q.t) < (15000 if q.viu.size() else mini(4000, 200 << mini(q.n, 5))): continue      # de 15 em 15 s, para o roteador não esquecer a porta
		q.t = ag; q.n += 1; var b := Stun.nova(Stun.PERGUNTA); q.tid = b.slice(8, 20); _carta.manda(_u, q.ip, q.porta, b)
func _le_stun(b: PackedByteArray) -> void:
	var m := Stun.le(b); if m.is_empty() or m.tipo != Stun.RESPOSTA: return
	for q in _stun: if q.tid == m.tid: var v := Stun.visto(m); if v.size(): q.n = 0; if v != q.viu: q.viu = v; _conta()
## O aparelho dormiu: os roteadores podem ter esquecido as portas, e o serviço, a ligação.
func acorda(ag: int, dormi: int) -> void:
	posto.acorda(ag); if _tn: _tn.confere(ag)
	if dormi > 600000: _turnos_em = -9999999      # a senha do repassador pode ter vencido
	for q in _stun: q.t = -99999; q.n = 0
	for id in _lig: _lig[id].pressa = ag + PRESSA
var _sumiu := false             # a rede deste aparelho sumiu, e ainda não voltou
## Trocou de Wi-Fi, ou passou para o 4G? Pergunta de novo o endereço e bate em todo mundo.
func _minha_rede(ag: int) -> void:
	if ag - _tips < 500: return
	_tips = ag; var x := _enderecos(); if x.is_empty(): _sumiu = true; return
	var voltou := _sumiu; _sumiu = false; if x == _ips and not voltou: return
	var saiu := Array(_ips).any(func(i): return not i in x); _ips = x; _v6 = Array(x).any(func(i): return ":" in i)
	if saiu or posto.estado != "dentro": posto.religa()
	else: posto.acorda(ag)
	if saiu:      # se só apareceu mais um endereço, o que estava de pé continua
		if _tn: _tn.fecha(); _tn = null
		_u2 = null; if _pt: _pt.fecha(); _pt = null; _pt_vez = 0; _aberta = []; _nasci = ag      # a porta aberta ficou no roteador da outra rede
		_quero_turno = ag + 1500; for q in _stun: q.viu = []      # dá tempo de saber se a rede nova deixa passar o UDP
	elif _tn: _tn.confere(ag)
	for q in _stun: q.t = -99999; q.n = 0
	for id in _lig:
		_lig[id].pressa = ag + PRESSA; for y in _lig[id].conhece: if ":" in y[0]: _poe_vias(_lig[id], y)
	_conta()
