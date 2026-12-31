class_name Carteiro extends RefCounted
## Quem põe os pacotes UDP na rua, numa linha de execução só dele. Quando o Wi-Fi engasga, o sistema deixa de aceitar envios e o put_packet() do motor insiste até conseguir, às vezes por segundos.
## Com a trava da Tomada fechada, a tela pararia junto. Aqui quem espera é só ele. A fila é curta: num jogo, o pacote que envelheceu nela já não serve para nada.
const CABEM := 160
var perdidos := 0
var _f := []; var _m := Mutex.new(); var _s := Semaphore.new(); var _t := Thread.new(); var _vai := true; var _com: PacketPeerUDP; var _novos := false

func _init() -> void: _t.start(_leva)
## Entra na fila; sai de verdade quando vai() for chamado, uma vez por olhada. ip vazio: para onde o soquete já está virado.
func manda(u: PacketPeerUDP, ip: String, porta: int, b: PackedByteArray) -> void:
	_m.lock(); if _f.size() >= CABEM: _f = _f.slice(CABEM / 2); perdidos += CABEM / 2
	_f.append([u, ip, porta, b]); _m.unlock(); _novos = true
func vai() -> void: if _novos: _novos = false; _s.post()
func _leva() -> void:
	while true:
		_s.wait()
		while true:
			_m.lock(); var x: Array = _f.pop_front() if _f.size() else []; _com = x[0] if x.size() else null; var v := _vai; _m.unlock()
			if not v: return
			if x.is_empty(): break
			if x[1] == "" or x[0].set_dest_address(x[1], x[2]) == OK: x[0].put_packet(x[3])
## Entrega o que ainda está na fila, se a rede deixar, e se recolhe. Preso num envio, só sai quando o soquete se fecha.
func fecha() -> void:
	vai(); var ate := Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < ate:
		_m.lock(); var falta := _f.size() > 0 or _com != null; _m.unlock(); if not falta: break
		OS.delay_msec(2)
	_m.lock(); _vai = false; _f.clear(); var c := _com; _m.unlock(); if c: c.close()
	_s.post(); _t.wait_to_finish()
