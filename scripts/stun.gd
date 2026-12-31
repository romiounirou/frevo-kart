class_name Stun
## As mensagens do STUN e do TURN (RFC 8489 e 8656): perguntar "que endereço meu você enxerga?" e pedir a um repassador que entregue no nosso lugar.
## Aqui só se montam e se leem bytes; quem conversa é scripts/tunel.gd e scripts/turno.gd.
const BISCOITO := 0x2112A442
## tipos de mensagem
const PERGUNTA := 0x0001; const RESPOSTA := 0x0101
const ALOCA := 0x0003; const RENOVA := 0x0004; const DEIXA := 0x0008; const CANAL := 0x0009; const MANDA := 0x0016; const CHEGOU := 0x0017
## campos
const USUARIO := 0x0006; const SELO := 0x0008; const ERRO := 0x0009; const NUMERO := 0x000C; const PRAZO := 0x000D; const PAR := 0x0012; const DADOS := 0x0013
const REINO := 0x0014; const VEZ := 0x0015; const LUGAR := 0x0016; const TRANSPORTE := 0x0019; const VISTO := 0x0020; const VISTO_ANTIGO := 0x0001

static func _w16(b: PackedByteArray, i: int, v: int) -> void: b[i] = v >> 8 & 255; b[i + 1] = v & 255
static func _r16(b: PackedByteArray, i: int) -> int: return b[i] << 8 | b[i + 1]
static func _r32(b: PackedByteArray, i: int) -> int: return _r16(b, i) << 16 | _r16(b, i + 2)
static func n32(v: int) -> PackedByteArray: return PackedByteArray([v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255])
static func sorteio(n: int) -> PackedByteArray: return Crypto.new().generate_random_bytes(n)

static func nova(tipo: int, tid := PackedByteArray()) -> PackedByteArray:
	var b := PackedByteArray([tipo >> 8, tipo & 255, 0, 0]); b.append_array(n32(BISCOITO)); b.append_array(tid if tid.size() == 12 else sorteio(12)); return b
## Acrescenta um campo e acerta o tamanho no cabeçalho. Devolve a própria mensagem.
static func poe(b: PackedByteArray, campo: int, v: PackedByteArray) -> PackedByteArray:
	b.append_array(PackedByteArray([campo >> 8, campo & 255, v.size() >> 8, v.size() & 255])); b.append_array(v)
	while b.size() % 4: b.append(0)
	_w16(b, 2, b.size() - 20); return b
## Assina a mensagem com a senha combinada (MESSAGE-INTEGRITY). Tem de ser o último campo.
static func assina(b: PackedByteArray, chave: PackedByteArray) -> PackedByteArray:
	_w16(b, 2, b.size() - 20 + 24); var h := Crypto.new().hmac_digest(HashingContext.HASH_SHA1, chave, b); return poe(b, SELO, h)
static func chave(usuario: String, reino: String, senha: String) -> PackedByteArray: return ("%s:%s:%s" % [usuario, reino, senha]).md5_buffer()
static func e_stun(b: PackedByteArray) -> bool: return b.size() >= 20 and b[0] < 4 and _r32(b, 4) == BISCOITO
## Lê uma mensagem: {tipo, tid, campos}, ou {} se não for uma.
static func le(b: PackedByteArray) -> Dictionary:
	if not e_stun(b) or 20 + _r16(b, 2) > b.size(): return {}
	var f := 20 + _r16(b, 2); var c := {}; var i := 20
	while i + 4 <= f:
		var t := _r16(b, i); var n := _r16(b, i + 2); if i + 4 + n > f: return {}
		if not c.has(t): c[t] = b.slice(i + 4, i + 4 + n)
		i += 4 + (n + 3 & ~3)
	return {"tipo": _r16(b, 0), "tid": b.slice(8, 20), "campos": c}
static func erro(m: Dictionary) -> int: var v: PackedByteArray = m.campos.get(ERRO, PackedByteArray()); return (v[2] & 7) * 100 + v[3] if v.size() >= 4 else 0

# ------------------------------------------------------------------ endereços
## "10.0.0.1" ou "2804::1" em bytes; vazio se não for um endereço.
static func bytes_ip(ip: String) -> PackedByteArray:
	var r := PackedByteArray(); if not ip.is_valid_ip_address(): return r
	if not ":" in ip:
		for x in ip.split("."): r.append(int(x))
		return r
	if "." in ip: return bytes_ip(ip.substr(ip.rfind(":") + 1))      # ::ffff:10.0.0.1
	var p := ip.split("::"); var a: Array = Array(p[0].split(":", false)); var d: Array = Array(p[1].split(":", false)) if p.size() > 1 else []
	while a.size() + d.size() < 8: a.append("0")
	for x: String in a + d: var v := x.hex_to_int(); r.append(v >> 8 & 255); r.append(v & 255)
	return r
static func texto_ip(b: PackedByteArray) -> String:
	if b.size() == 4: return "%d.%d.%d.%d" % [b[0], b[1], b[2], b[3]]
	var s := PackedStringArray(); for i in 8: s.append("%x" % _r16(b, i * 2))
	return ":".join(s)
static func _mistura(v: PackedByteArray, tid: PackedByteArray) -> PackedByteArray:
	var m := n32(BISCOITO); m.append_array(tid); var r := v.duplicate(); for i in r.size(): r[i] ^= m[i]
	return r
static func endereco(ip: String, porta: int, tid: PackedByteArray) -> PackedByteArray:
	var v := bytes_ip(ip); var x := porta ^ (BISCOITO >> 16); var r := PackedByteArray([0, 1 if v.size() == 4 else 2, x >> 8 & 255, x & 255]); r.append_array(_mistura(v, tid)); return r
## Lê um endereço embaralhado (XOR). Devolve [ip, porta] ou [].
static func le_endereco(v: PackedByteArray, tid: PackedByteArray, embaralhado := true) -> Array:
	if v.size() != 8 and v.size() != 20: return []
	return [texto_ip(_mistura(v.slice(4), tid) if embaralhado else v.slice(4)), _r16(v, 2) ^ (BISCOITO >> 16 if embaralhado else 0)]
## O endereço que o servidor viu, numa resposta do STUN.
static func visto(m: Dictionary) -> Array: return le_endereco(m.campos[VISTO], m.tid) if m.campos.has(VISTO) else le_endereco(m.campos[VISTO_ANTIGO], m.tid, false) if m.campos.has(VISTO_ANTIGO) else []
