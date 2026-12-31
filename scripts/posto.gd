class_name Posto extends RefCounted
## A conversa com o serviço de códigos (pasta servico/). Ele dá um código à sala, apresenta os aparelhos uns aos outros e sai do caminho.
## Se nem o repassador servir, os próprios dados da corrida pegam carona aqui: é mais lento, mas passa em qualquer rede que abra uma página de internet.
const NAO_ACHEI := 4404; const ENCERRADA := 4410; const TROCOU := 4412; const DONO_VIVO := 4423; const CALMA := 4429
var estado := "ligando"         # "ligando", "dentro", "caiu" (tenta de novo) ou "fim" (não adianta insistir)
var porque := ""                # o recado de quando acabou
var fim := 0                    # e o número dele: 4404 não achei, 4410 encerrada, 4412 outra pessoa assumiu, 4423 o dono continua lá…
var vem := []                   # mensagens: Dictionary (recado) ou [de, bytes] (carona)
var codigo := ""; var segredo := ""; var eu := 0
var nasceu := 0                 # quando a sala foi aceita pela última vez
var _s: WebSocketPeer; var _url := ""; var _q := {}; var _dono := false; var _ini := 0; var _tenta := 0; var _pausa := 0; var _tping := 0; var _ouvi := 0; var _lote := PackedByteArray(); var _guarda := []; var _foi_lote := 0; var lotes := 0      # lotes: quantas mensagens de carona já mandou; cada uma conta na cota do serviço

## url: "https://servico.exemplo" ou "http://" na rede de teste; dono abre sala nova, os outros dizem o código.
func _init(url: String, dono: bool, cod: String, dados: Dictionary) -> void:
	_url = url.trim_suffix("/").replace("https://", "wss://").replace("http://", "ws://"); _dono = dono; codigo = cod; _q = dados.duplicate(); _liga()
func _liga() -> void:
	_s = WebSocketPeer.new(); _s.inbound_buffer_size = 1 << 17; _s.outbound_buffer_size = 1 << 17; _s.max_queued_packets = 4096; _s.handshake_headers = PackedStringArray(["User-Agent: Mozilla/5.0 (compatible; FrevoKart)"]); estado = "ligando"; _ini = Time.get_ticks_msec(); _ouvi = _ini
	var q := _q.duplicate(); if segredo != "": q["id"] = str(eu); q["segredo"] = segredo      # volta para o mesmo lugar depois de uma queda
	var s := PackedStringArray(); for k in q: s.append("%s=%s" % [k, str(q[k]).uri_encode()])
	if _s.connect_to_url("%s/sala/%s?%s" % [_url, codigo if codigo != "" else "nova", "&".join(s)]) != OK: _cai("endereço do serviço")
func _cai(m: String) -> void:
	_tenta += 1; estado = "caiu"; porque = m; _pausa = Time.get_ticks_msec() + mini(15000, 400 << mini(_tenta, 6)); if _s: _s.close(); _s = null
## A rede deste aparelho mudou: a ligação antiga já não vale, mesmo que ainda não se saiba.
func religa() -> void: if estado != "fim": _tenta = 0; _cai("mudou de rede"); _pausa = 0
## A ligação pode ter morrido sem ninguém avisar: pergunta, e dá quatro segundos para o serviço responder.
func acorda(ag: int) -> void: if estado == "dentro" and _s: _s.send_text("p"); _tping = ag; _ouvi = mini(_ouvi, ag - 46000)
func fecha(recado := {}) -> void:
	_foi_lote = 0; despacha(Time.get_ticks_msec())
	if _s and estado == "dentro" and recado.size(): _s.send_text(JSON.stringify(recado)); _s.poll()
	if _s: _s.close(1000)
	var fim := Time.get_ticks_msec() + 120
	while _s and _s.get_ready_state() == WebSocketPeer.STATE_CLOSING and Time.get_ticks_msec() < fim: _s.poll(); OS.delay_msec(4)
	_s = null; estado = "fim"
func manda(d: Dictionary) -> void:
	if estado == "dentro" and _s: _s.send_text(JSON.stringify(d))
	elif _guarda.size() < 40: _guarda.append(d)      # sai assim que a ligação voltar
## Um pacote da corrida de carona: vários saem juntos no fim da olhada.
func carga(para: int, b: PackedByteArray) -> void:
	if estado != "dentro" or _lote.size() > 60000: return
	var i := _lote.size(); _lote.resize(i + 4); _lote.encode_u16(i, para); _lote.encode_u16(i + 2, b.size()); _lote.append_array(b)
const JUNTA := 62               # ms: o que sai neste intervalo vai numa mensagem só. Cada mensagem conta na cota grátis do serviço, e a carona já é o caminho lento. Os retratos dos karts saem no mesmo passo (`_ve_carona`, em corrida_rede.gd)
func despacha(ag: int) -> void:
	if _lote.is_empty() or ag - _foi_lote < JUNTA and _lote.size() < 4000: return
	if estado == "dentro" and _s and _s.get_current_outbound_buffered_amount() < 40000: _s.send(_lote); lotes += 1      # fio entupido: perder um retrato antigo é melhor do que atrasar os novos
	_lote.clear(); _foi_lote = ag
func gira(ag: int) -> void:
	if estado == "fim": return
	if estado == "caiu": if ag > _pausa: _liga()
	if _s == null: return
	_s.poll(); var r := _s.get_ready_state()
	while _s and _s.get_available_packet_count() > 0:
		var b := _s.get_packet(); _ouvi = ag
		if _s.was_string_packet(): _recado(Crivo.texto(b), ag)
		else: _desfaz(b)
	if _s == null: return
	if r == WebSocketPeer.STATE_CLOSED:
		var c := _s.get_close_code(); var m := _s.get_close_reason()
		if c == CALMA: _cai("muitos pedidos"); _pausa = ag + 60000      # o serviço pediu um tempo: daqui a um minuto ele atende de novo
		elif c >= 4400 and c < 4500: estado = "fim"; fim = c; porque = m if m != "" else "erro %d" % c; _s = null
		else: _cai("o serviço não respondeu")
		return
	if r == WebSocketPeer.STATE_CONNECTING and ag - _ini > 8000: _cai("o serviço não respondeu")
	elif r == WebSocketPeer.STATE_OPEN:
		if ag - _tping > 20000: _tping = ag; _s.send_text("p")      # sem isto o roteador esquece a ligação parada
		if ag - _ouvi > 50000: _cai("o serviço se calou")
func _recado(x: String, ag: int) -> void:
	if x == "q" or x.length() > 20000: return
	var d = Crivo.json(x); if not d is Dictionary: return
	if Crivo.txt(d.get("t")) == "sala":      # a sala me aceitou
		codigo = Crivo.txt(d.get("c"), 12); segredo = Crivo.txt(d.get("s"), 80); eu = Crivo.num(d.get("id"), 0, 0, 65535); estado = "dentro"; nasceu = ag; _tenta = 0; porque = ""
		for q in _guarda: _s.send_text(JSON.stringify(q))
		_guarda.clear()
	vem.append(d)
func _desfaz(b: PackedByteArray) -> void:
	var i := 0
	while i + 4 <= b.size():
		var n := b.decode_u16(i + 2); if i + 4 + n > b.size(): return
		vem.append([b.decode_u16(i), b.slice(i + 4, i + 4 + n)]); i += 4 + n
