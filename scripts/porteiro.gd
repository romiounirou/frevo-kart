class_name Porteiro extends RefCounted
## Pede ao roteador da casa que deixe entrar quem bate numa porta deste aparelho (UPnP). Muitos roteadores atendem; os outros nem respondem, e nada se perde.
## A conversa leva uns segundos e corre numa linha de execução só dela. Ao fechar, a porta aberta é fechada; se o jogo morrer antes, o roteador a esquece sozinho em duas horas.
## Sem o serviço de salas, é daqui que sai o código: dez letras que levam dentro o endereço da porta aberta. Quem as digita bate direto nela, sem ninguém no meio.
const PRAZO := 7200
static var confere := 120000    # ms entre uma pergunta e outra sobre o endereço de fora
const PORTA := 24810            # a porta de sempre de uma sala
const PORTAS := 8               # as portas que um código sabe dizer, da de sempre em diante
const LETRAS := "BCDFGHJKMNPQRSTVWXZ23456789"      # sem vogais e sem o que se confunde: as mesmas de servico/src/index.js
var vez := 0                    # sobe quando há novidade em como()
var _e := "pedindo"; var _ip := ""; var _porta := 0; var _m := Mutex.new(); var _t: Thread; var _sai := false; var _dentro := 0; var _fora := []
static var _idos := []; static var _trava := Mutex.new()

## p: a porta deste aparelho; fora: as que servem do lado da rua, na ordem de preferência.
func _init(p: int, fora := []) -> void: _dentro = p; _fora = fora if fora.size() else range(p, p + 6); if p > 0: _t = Thread.new(); _t.start(_pede)      # com 0 não pede nada: é o dublê dos testes de tela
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
	for x: Porteiro in l:
		if x._t and not espera and x._t.is_alive(): continue
		if x._t: x._t.wait_to_finish()
		_trava.lock(); _idos.erase(x); _trava.unlock()
# ------------------------------------------------------------------ que endereço é este?
## Endereço que só existe dentro de uma rede local? Os outros não se contam: ninguém precisa saber o endereço de internet dos demais.
static func da_casa(ip: String) -> bool:
	if not ip.is_valid_ip_address(): return false
	var a := int(ip.get_slice(".", 0)); var b := int(ip.get_slice(".", 1)) if "." in ip else 0
	return a == 10 or a == 192 and b == 168 or a == 172 and b > 15 and b < 32 or a == 169 and b == 254 if "." in ip else ip.to_lower().left(2) in ["fc", "fd", "fe"]
## É de um aparelho desta mesma rede, e não de outra casa? Vale também para as redes de mentira com que alguns jogam à distância (Hamachi e parecidas).
static func desta_rede(ip: String) -> bool:
	if da_casa(ip) or eu_mesmo(ip): return true
	if ":" in ip: return Array(IP.get_local_addresses()).any(func(a): return ":" in a and _bloco(a) == _bloco(ip))
	var a := int(ip.get_slice(".", 0)); if a == 100: return int(ip.get_slice(".", 1)) in range(64, 128)
	return Array(IP.get_local_addresses()).any(func(x): return x.count(".") == 3 and (x.rsplit(".", true, 1)[0] == ip.rsplit(".", true, 1)[0] or a in [25, 26] and int(x.get_slice(".", 0)) == a))
static func _bloco(ip: String) -> String: return ":".join(ip.to_lower().split(":").slice(0, 4))
static func eu_mesmo(ip: String) -> bool: return ip.begins_with("127.") or ip in ["::1", "0:0:0:0:0:0:0:1"]
## Endereço de um aparelho, onde vale a pena bater? Fora: este próprio, os de difusão (falam com todos ao mesmo tempo) e os que só existem dentro de um cabo.
static func de_alguem(ip: String) -> bool:
	if not ip.is_valid_ip_address() or eu_mesmo(ip): return false
	if ":" in ip: return ip != "::" and not ip.begins_with("0:0:0:0:0:0:") and not ip.to_lower().left(2) in ["ff", "fe"] and not "." in ip
	var a := int(ip.get_slice(".", 0)); return a > 0 and a < 224 and not ip.begins_with("169.254.") and not (ip.ends_with(".255") and da_casa(ip))
## Endereço que se alcança de qualquer lugar da internet?
static func de_fora(x: String) -> bool:
	if not x.is_valid_ip_address() or ":" in x: return false
	var a := int(x.get_slice(".", 0)); var b := int(x.get_slice(".", 1)); return not (a in [0, 10, 127] or a > 223 or a == 100 and b > 63 and b < 128 or a == 169 and b == 254 or a == 172 and b > 15 and b < 32 or a == 192 and b in [0, 168])
func _pede() -> void:
	var u := UPNP.new(); if u.discover(600, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_device_count() == 0 or _sai: _diz("nada"); return
	var g: UPNPDevice = null; for i in u.get_device_count(): if g == null and u.get_device(i).is_valid_gateway(): g = u.get_device(i)
	if g == null: _diz("partilhado" if range(u.get_device_count()).any(func(i): return u.get_device(i).igd_status == UPNPDevice.IGD_STATUS_DISCONNECTED) else "nada"); return      # é assim que o motor chama o roteador cujo endereço de fora também é de uma rede particular
	var x := g.query_external_address(); if x != "" and not de_fora(x): _diz("partilhado", x); return
	if x == "": _diz("nada"); return
	var prazo := PRAZO; var p := 0
	for q: int in _fora:
		if _sai: break
		var r := g.add_port_mapping(q, _dentro, "Frevo Kart", "UDP", prazo)
		if r == UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED: prazo = 0; r = g.add_port_mapping(q, _dentro, "Frevo Kart", "UDP", 0)
		if r == UPNP.UPNP_RESULT_SUCCESS: p = q; break      # se não, a porta já é de outro aparelho da casa, e se tenta a seguinte
	if p == 0: _diz("nada"); return
	_diz("abriu", x, p); var t := Time.get_ticks_msec(); var olhei := t
	while not _sai:
		OS.delay_msec(200); var ag := Time.get_ticks_msec()
		if ag - olhei > confere:      # a operadora trocou o endereço da casa? O roteador esqueceu a porta, e o código que os amigos têm já não vale
			olhei = ag; var y := g.query_external_address(); if de_fora(y) and y != x: x = y; g.add_port_mapping(p, _dentro, "Frevo Kart", "UDP", prazo); t = ag; _diz("abriu", x, p)
		if prazo and ag - t > PRAZO * 500: t = ag; g.add_port_mapping(p, _dentro, "Frevo Kart", "UDP", prazo)      # renova na metade do prazo
	g.delete_port_mapping(p, "UDP")

# ------------------------------------------------------------------ o código de dez letras
const CHAVES := 221             # as que cabem em nove letras junto com o endereço e a porta
## Nove letras dizem o endereço (32 bits), a porta (3) e uma chave, que separa quem recebeu o código de quem só achou a porta. A décima é a prova das outras.
static func codigo(x: String, p: int, chave: int) -> String:
	var n := 0
	for q in x.split("."): n = n * 256 + int(q)
	n = (n * PORTAS + p - PORTA) * CHAVES + chave; var r := ""
	while r.length() < 9: r = LETRAS[n % 27] + r; n /= 27
	return r + LETRAS[_prova(r)]
## Com pesos 1 e 2 alternados, qualquer letra trocada e quaisquer duas vizinhas invertidas mudam a conta. 14 é o inverso de 2, módulo 27.
static func _prova(r: String) -> int:
	var s := 0
	for i in 9: s += LETRAS.find(r[i]) * (1 + i % 2)
	return posmod(-s * 14, 27)
## {ip, porta, chave}, ou {} se estas letras não formam um código destes.
static func le(c: String) -> Dictionary:
	if c.length() != 10: return {}
	var n := 0
	for l in c: if not l in LETRAS: return {}
	if LETRAS[_prova(c)] != c[9]: return {}
	for i in 9: n = n * 27 + LETRAS.find(c[i])
	var chave := n % CHAVES; n /= CHAVES; var p := PORTA + n % PORTAS; n /= PORTAS; if n > 0xffffffff: return {}
	var x := "%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255]; return {"ip": x, "porta": p, "chave": chave} if de_fora(x) else {}
