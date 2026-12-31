class_name Sonda extends RefCounted
## Olha a internet deste aparelho como o jogo vai usá-la: o serviço de salas responde? O roteador deixa a conversa direta, ou abre uma porta a pedido? Se não, há um desvio?
## Abre uma sala de mentira no serviço, pergunta o próprio endereço a dois servidores e, se houver repassador, pede um lugar nele. Leva uns poucos segundos e se desfaz.
const PADRAO := ["stun.cloudflare.com:3478", "stun.l.google.com:19302", "stun.cloudflare.com:443"]      # sem serviço ainda dá para saber como é o roteador
var servico := "…"              # "…" (perguntando), "ok", "nada" (este jogo não tem um) ou "falhou"
var ms := 0                     # quanto o serviço demora
var porque := ""
var direta := "…"               # "…", "abre" (o roteador mantém a porta), "muda" (troca de porta a cada destino), "talvez" (só um servidor respondeu: não dá para comparar) ou "barra" (o UDP não passa)
var porta := "…"                # "…", "abriu", "partilhado" (a operadora põe várias casas atrás de um endereço só) ou "nada" (o roteador não atende a pedidos): scripts/porteiro.gd
var desvio := "…"               # "…", "ok", "nada" (o serviço não tem um) ou "falhou"
var carona := true              # o serviço leva os dados da corrida se tudo o mais falhar
var pronto := false
var _p: Posto; var _u: PacketPeerUDP; var _s := []; var _tn: Turno; var _turnos := []; var _ini := 0; var _ts := 0; var _tt := 0; var _pedi := 0; var _pt: Porteiro

func _init(url: String, dados: Dictionary) -> void:
	_ini = Time.get_ticks_msec(); _u = PacketPeerUDP.new(); if _u.bind(0) != OK: _u.bind(0, "0.0.0.0")
	_pt = Porteiro.new(_u.get_local_port())
	if url == "": servico = "nada"; _pergunta_a(PADRAO)
	else: _p = Posto.new(url, true, "", dados)
func _pergunta_a(l: Array) -> void:
	_ts = Time.get_ticks_msec()
	for x in l.slice(0, 4):
		var h := str(x).get_slice(":", 0); var p := int(str(x).get_slice(":", 1)); var q := {"ip": h if h.is_valid_ip_address() else "", "porta": p if p > 0 else 3478, "dns": -1, "tid": PackedByteArray(), "t": -9999, "viu": []}
		if q.ip == "": q.dns = IP.resolve_hostname_queue_item(h, IP.TYPE_IPV4)
		_s.append(q)
func anda() -> void:
	if pronto: return
	var ag := Time.get_ticks_msec(); if _p: _servico(ag)
	if _s.size(): _roteador(ag)
	if porta == "…" and _pt.como()[0] != "pedindo": porta = _pt.como()[0]
	if porta == "…" and ag - _ini > 9000: porta = "nada"
	if direta != "…" and servico != "…" and desvio == "…": _desvio(ag)
	if direta != "…" and servico != "…" and desvio != "…" and porta != "…": fecha()
func _servico(ag: int) -> void:
	_p.gira(ag)
	for m in _p.vem:
		var t := Crivo.txt(m.get("t")) if m is Dictionary else ""
		if t == "sala" and servico == "…":
			servico = "ok"; ms = ag - _ini; carona = Crivo.sim(m.get("carona", true)); _pergunta_a(m.stun if m.get("stun") is Array and m.stun.size() else PADRAO)
			if Crivo.sim(m.get("turn")): _pedi = ag; _p.manda({"t": "turn"})
		elif t == "turn" and _pedi: _pedi = 0; _tt = 1; _turnos = Tunel._os_turnos(m.get("l"))
	_p.vem.clear()
	if servico == "…" and (_p.estado == "fim" or ag - _ini > 9000): servico = "falhou"; porque = _p.porque; _pergunta_a(PADRAO)
func _roteador(ag: int) -> void:
	for q in _s:
		if q.dns >= 0:
			var s := IP.get_resolve_item_status(q.dns); if s == IP.RESOLVER_STATUS_WAITING: continue
			q.ip = IP.get_resolve_item_address(q.dns) if s == IP.RESOLVER_STATUS_DONE else ""; IP.erase_resolve_item(q.dns); q.dns = -1
		if q.ip == "" or q.viu.size() or ag - q.t < 350: continue
		q.t = ag; var b := Stun.nova(Stun.PERGUNTA); q.tid = b.slice(8, 20); if _u.set_dest_address(q.ip, q.porta) == OK: _u.put_packet(b)
	while _u.get_available_packet_count() > 0:
		var m := Stun.le(_u.get_packet()); if m.is_empty() or m.tipo != Stun.RESPOSTA: continue
		for q in _s: if q.tid == m.tid: q.viu = Stun.visto(m)
	if direta != "…": return
	var v := _s.filter(func(q): return q.viu.size() > 0); var quem := {}; for q in v: quem[q.ip] = true
	if quem.size() < 2 and ag - _ts < 3200: return
	direta = "barra" if v.is_empty() else "muda" if v.any(func(q): return q.viu != v[0].viu) else "abre" if quem.size() > 1 else "talvez"
func _desvio(ag: int) -> void:
	if _pedi: if ag - _pedi > 5000: desvio = "falhou"
	if _pedi: return
	if _turnos.is_empty() and _tn == null: desvio = "nada" if _tt == 0 else "falhou"; return
	if _tn == null:
		var ts := _turnos.filter(func(x): return direta != "barra" or "tcp" in str(x[0]) or str(x[0]).begins_with("turns:")); if ts.is_empty(): desvio = "falhou"; return
		_turnos = ts; var t: Array = _turnos.pop_front(); _tt = ag; _tn = Turno.new(str(t[0]).left(200), str(t[1]).left(300), str(t[2]).left(300)); return
	_tn.gira(ag)
	if _tn.estado == "pronto": desvio = "ok"; _tn.fecha(); _tn = null
	elif _tn.estado == "morto" or ag - _tt > 6000: _tn.fecha(); _tn = null
func fecha() -> void:
	pronto = true; for q in _s: if q.dns >= 0: IP.erase_resolve_item(q.dns); q.dns = -1
	if _p: _p.fecha({"t": "fecha"})
	if _tn: _tn.fecha()
	if _pt: _pt.fecha()
	if _u: _u.close()
	_p = null; _tn = null; _u = null; _pt = null; _s.clear()
## O resultado em uma palavra e em uma frase: [nota de 0 a 3, título, explicação].
func resumo() -> Array:
	if servico == "nada":
		if porta == "abriu": return [2, "Dá para chamar outras casas", "O roteador abre a porta quando o jogo pede. Na sala, em Entra, escolha Quem tiver o código e mande as dez letras. Com o serviço de salas, funciona até para quem não tem essa sorte."]
		if direta == "barra": return [0, "Esta rede barra os jogos", "Nenhum servidor de teste respondeu: ou falta internet, ou esta rede só deixa navegar. Tente pelo 4G ou por outro Wi-Fi."]
		return [1, "Dá para entrar, não para abrir", ("A operadora divide o seu endereço com outras casas." if porta == "partilhado" else "O seu roteador não abre portas a pedido.") + " Você entra nas salas de quem tem código de dez letras. Para abrir a sua, falta ligar o serviço de salas."]
	if servico != "ok": return [0, "O serviço de salas não respondeu", "Confira se este aparelho está com internet. As salas no mesmo Wi-Fi funcionam do mesmo jeito."]
	if direta == "abre" or porta == "abriu": return [3, "Ótima para correr", "A corrida vai direto de um aparelho ao outro, sem passar por ninguém no meio."]
	if desvio == "ok": return [2, "Boa para correr", "Este roteador não deixa todo mundo falar direto com você. Quando for preciso, a corrida dá a volta por um desvio."]
	if direta == "talvez": return [2, "Deve funcionar", "A conversa passa, mas só um servidor de teste respondeu, e com um só não dá para saber como é o roteador. Teste de novo daqui a pouco."]
	if direta == "muda": return [1, "Depende de quem está do outro lado", "Com um roteador comum do outro lado, vai direto. Com um igual a este, " + ("a corrida pega carona no serviço e fica mais lenta." if carona else "não conecta. Tente outro Wi-Fi.")]
	return [1 if carona else 0, "Esta rede barra os jogos" if not carona else "Só de carona", "O Wi-Fi não deixa passar a conversa direta. " + ("A corrida vai por dentro do serviço, mais lenta. " if carona else "") + "Pelo 4G ou por outro Wi-Fi deve ficar melhor."]
