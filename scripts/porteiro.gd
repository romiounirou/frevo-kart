class_name Porteiro extends RefCounted
## Pede ao roteador da casa que deixe entrar quem bate numa porta deste aparelho (UPnP). Muitos roteadores atendem; os outros nem respondem, e nada se perde.
## A conversa leva uns segundos e corre numa linha de execução só dela. Ao fechar, a porta aberta é fechada; se o jogo morrer antes, o roteador a esquece sozinho em duas horas.
const PRAZO := 7200
var vez := 0                    # sobe quando há novidade em como()
var _e := "pedindo"; var _ip := ""; var _porta := 0; var _m := Mutex.new(); var _t: Thread; var _sai := false; var _dentro := 0
static var _idos := []; static var _trava := Mutex.new()

func _init(p: int) -> void: _dentro = p; _t = Thread.new(); _t.start(_pede)
## [estado, ip, porta]. O estado é "pedindo", "abriu", "partilhado" (a operadora põe várias casas atrás do mesmo endereço, e a porta desta não leva a lugar nenhum) ou "nada".
func como() -> Array: _m.lock(); var r := [_e, _ip, _porta]; _m.unlock(); return r
func _diz(e: String, ip := "", porta := 0) -> void: _m.lock(); _e = e; _ip = ip; _porta = porta; _m.unlock(); vez += 1
## Fecha a porta sem fazer ninguém esperar: quem recolhe a linha de execução é varre().
func fecha() -> void:
	if _sai: return
	_sai = true; _trava.lock(); _idos.append(self); _trava.unlock()
static func varre(espera := false) -> void:
	if _idos.is_empty(): return
	_trava.lock(); var l := _idos.duplicate(); _trava.unlock()
	for x: Porteiro in l: if espera or not x._t.is_alive(): x._t.wait_to_finish(); _trava.lock(); _idos.erase(x); _trava.unlock()
## Endereço que se alcança de qualquer lugar da internet?
static func de_fora(x: String) -> bool:
	if not x.is_valid_ip_address() or ":" in x: return false
	var a := int(x.get_slice(".", 0)); var b := int(x.get_slice(".", 1)); return not (a in [0, 10, 127] or a > 223 or a == 100 and b > 63 and b < 128 or a == 169 and b == 254 or a == 172 and b > 15 and b < 32 or a == 192 and b in [0, 168])
func _pede() -> void:
	var u := UPNP.new(); if u.discover(600, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_device_count() == 0 or _sai: _diz("nada"); return
	var g: UPNPDevice = null; for i in u.get_device_count(): if g == null and u.get_device(i).is_valid_gateway(): g = u.get_device(i)
	if g == null: _diz("nada"); return
	var x := g.query_external_address(); if x != "" and not de_fora(x): _diz("partilhado", x); return
	var prazo := PRAZO; var p := _dentro; var r := -1
	for i in 6:
		if _sai: _diz("nada"); return
		r = g.add_port_mapping(p, _dentro, "Frevo Kart", "UDP", prazo); if r == UPNP.UPNP_RESULT_SUCCESS: break
		if r == UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED: prazo = 0
		else: p = _dentro + 1 + i      # a porta já é de outro aparelho da casa
	if r != UPNP.UPNP_RESULT_SUCCESS or x == "": _diz("nada"); return
	_diz("abriu", x, p); var t := Time.get_ticks_msec()
	while not _sai:
		OS.delay_msec(200); if prazo and Time.get_ticks_msec() - t > PRAZO * 500: t = Time.get_ticks_msec(); g.add_port_mapping(p, _dentro, "Frevo Kart", "UDP", prazo)      # renova na metade do prazo
	g.delete_port_mapping(p, "UDP")
