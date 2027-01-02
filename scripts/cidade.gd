class_name Cidade extends RefCounted
## O Recife e Olinda inteiros, lidos de dados/cidade.bin (tools/14_cidade.py): ruas com nome e sentido, prédios com altura, árvores, água, praças e relevo.
## Serve ao modo Corra na sua rua. Coordenadas em metros: x para leste, z para o sul, origem em meta.origem. Tudo aqui só lê: pode ser usado de qualquer linha de execução depois de carregado.
const ARQ := "res://dados/cidade.bin"
const CORRE := 9      # classes de rua abaixo desta servem de pista; as outras (serviço, calçadão, escadaria) só aparecem no cenário
static var _eu: Cidade
static var _trava := Mutex.new()
## A cidade já aberta, ou null se o arquivo não veio. A primeira chamada demora (um segundo no computador): chame fora da linha principal.
static func eu() -> Cidade:
	_trava.lock()
	if _eu == null:
		var c := Cidade.new(); if c._abre(): _eu = c
	_trava.unlock(); return _eu
static func pronta() -> bool: return _eu != null
static func solta() -> void: _trava.lock(); _eu = null; _trava.unlock()

var meta := {}
var _base := 0
var nos := PackedVector2Array(); var vert := PackedVector2Array(); var ini := PackedInt32Array(); var de := PackedInt32Array(); var para := PackedInt32Array()
var nome_de := PackedInt32Array(); var bairro_de := PackedByteArray(); var classe := PackedByteArray(); var marca := PackedByteArray(); var comp := PackedFloat32Array()
var viz_ini := PackedInt32Array(); var viz := PackedInt32Array()      # trechos que tocam em cada nó
var nomes: Array = []; var bairros: Array = []; var chaves: Array = []; var procura := PackedInt32Array(); var rotulos := {}
var _grade := {}      # célula de 128 m -> trechos que passam nela
const CEL := 128.0
const MAO := 1; const CONTRA := 2; const PONTE := 4; const DENTRO := 8; const OLINDA := 16; const RAMO := 32      # marcas de cada trecho; RAMO: não faz parte de volta nenhuma

func secao(nome: String) -> PackedByteArray:
	var s: Array = meta.secoes.get(nome, []); if s.is_empty(): return PackedByteArray()
	var f := FileAccess.open(ARQ, FileAccess.READ); if f == null: return PackedByteArray()
	f.seek(_base + int(s[0])); return f.get_buffer(int(s[1])).decompress(int(s[2]), FileAccess.COMPRESSION_BROTLI)
## Os monumentos modelados um a um (tools/15_marcos.py): nome, texto, lugar, contornos e o chão em volta. O modelo está em modelos/marcos/.
const MARCOS := "res://dados/marcos.json"
var marcos := {}
## Os pontos famosos ao longo de um caminho, na ordem em que se passa por eles.
func famosos(l: PackedVector2Array, perto_ := 75.0) -> Array:
	var r := []
	for k: String in marcos:
		var m: Dictionary = marcos[k]; var p := Vector2(m.x, m.z); if not m.nome or m.raio > 300.0: continue
		var s := 0.0; var md := INF; var ms := 0.0
		for i in l.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1]).distance_to(p); if d < md: md = d; ms = s
			s += l[i].distance_to(l[i + 1])
		if md < m.raio + perto_: r.append([ms, m.nome])
	r.sort_custom(func(a, b): return a[0] < b[0]); return r.map(func(x): return x[1])
## Procura também pelo nome do lugar: cada ponto famoso leva à rua em que fica.
func acha_lugar(texto: String, quantos := 3) -> Array:
	var q := limpa(texto, true); var q2 := limpa(texto); var r := []; if q2.length() < 2: return r
	for k: String in marcos:
		var m: Dictionary = marcos[k]; if not m.nome: continue
		var ch := " " + limpa(m.nome); var n := 0
		for x: String in [q, q2]: if ch.contains(" " + x): n = 2 if ch.ends_with(x) else 1
		if n: var t := rua_de(k); if t >= 0: r.append([-n, r.size(), {"rua": m.nome, "bairro": bairro(t), "t": t, "cidade": municipio(t), "m": 0, "lugar": k}])
	r.sort(); return r.slice(0, quantos).map(func(x): return x[2])
func rua_de(k: String) -> int: var m: Dictionary = marcos[k]; var l := perto(Vector2(m.x, m.z), 420.0); return l[0] if l.size() else -1
func _abre() -> bool:
	var f := FileAccess.open(ARQ, FileAccess.READ); if f == null or f.get_buffer(4).get_string_from_ascii() != "FKCD": return false
	var n := f.get_32(); var j = JSON.parse_string(f.get_buffer(n).get_string_from_utf8()); if not j is Dictionary: return false
	meta = j; _base = 8 + n; f.close()
	nos = secao("nos").to_vector2_array(); vert = secao("vertices").to_vector2_array(); ini = secao("trecho_ini").to_int32_array(); de = secao("trecho_a").to_int32_array(); para = secao("trecho_b").to_int32_array()
	nome_de = secao("trecho_nome").to_int32_array(); bairro_de = secao("trecho_bairro"); classe = secao("trecho_classe"); marca = secao("trecho_marca"); procura = secao("procura").to_int32_array()
	var at := secao("alto_t").to_int32_array(); _vi = secao("alto_ini").to_int32_array(); _vu = secao("alto_u"); _va = secao("alto_h"); _vl = secao("alto_w"); for i in at.size(): _alto[at[i]] = i
	for i in secao("alto_fora").to_int32_array(): tocos[i] = true
	var t = JSON.parse_string(secao("textos").get_string_from_utf8()); nomes = t.nomes; bairros = t.bairros; chaves = t.chaves; rotulos = JSON.parse_string(secao("rotulos").get_string_from_utf8())
	for i in nomes.size(): nomes[i] = _nome(nomes[i])
	var q := de.size(); comp.resize(q); var gr := PackedInt32Array(); gr.resize(nos.size() + 1); var todas := PackedInt32Array(); var aqui := PackedInt32Array(); todas.resize(bairros.size()); aqui.resize(bairros.size())
	for i in q:
		if nome_de[i] and nomes[nome_de[i]] == "": nome_de[i] = 0
		if classe[i] < CORRE: todas[bairro_de[i]] += 1; if marca[i] & DENTRO: aqui[bairro_de[i]] += 1
		var l := 0.0; var p := vert[ini[i]]; var ca := Vector2i((p / CEL).floor()); _poe(ca, i)
		for k in range(ini[i] + 1, ini[i + 1]):
			var v := vert[k]; var d := v.distance_to(p); l += d
			if d > 40.0: for w in range(1, int(d / 40.0) + 1): _passa(ca, p.lerp(v, w * 40.0 / d), i)
			var cb := Vector2i((v / CEL).floor())
			if cb != ca: ca = cb; _poe(ca, i)
			p = v
		comp[i] = l; gr[de[i] + 1] += 1; gr[para[i] + 1] += 1
	for b in bairros.size(): if bairros[b] != "" and aqui[b] and aqui[b] * 10 >= todas[b] * 4: daqui[bairros[b]] = aqui[b]
	for i in nos.size(): gr[i + 1] += gr[i]
	viz_ini = gr.duplicate(); viz.resize(q * 2)
	for i in q: viz[gr[de[i]]] = i; gr[de[i]] += 1; viz[gr[para[i]]] = i; gr[para[i]] += 1
	var m = JSON.parse_string(FileAccess.get_file_as_string(MARCOS)) if FileAccess.file_exists(MARCOS) else null; if m is Dictionary: marcos = m
	_abre_quadras(); return true
## O mapa às vezes traz dois nomes para a mesma rua, separados por ponto e vírgula, ou um fim em inglês que veio de outra base: fica um nome só. Rua com nome de loja ou de restaurante é pista de serviço deles: fica sem nome.
const LOJAS := ["Burger", "McDonald's", "Banco", "Shopping", "Base"]
static func _nome(n: String) -> String:
	if ";" in n: var l := Array(n.split(";")).map(func(x): return x.strip_edges()); n = l[0]; for x: String in l: if x.split(" ")[0] in ["Rua", "Avenida", "Ponte", "Praça", "Travessa", "Estrada"]: n = x; break
	for f: String in [" lane", " avenue", " passage"]: n = n.trim_suffix(f)
	return "" if n.split(" ")[0] in LOJAS else n
func _poe(c: Vector2i, i: int) -> void:
	var l = _grade.get(c)
	if l == null: l = []; _grade[c] = l
	if l.is_empty() or l[-1] != i: l.append(i)
func _passa(ca: Vector2i, p: Vector2, i: int) -> void:
	var c := Vector2i((p / CEL).floor()); if c != ca: _poe(c, i)

# ---------------------------------------------------------------- ruas
func linha(t: int) -> PackedVector2Array: return vert.slice(ini[t], ini[t + 1])
func corre(t: int) -> bool: return classe[t] < CORRE and marca[t] & DENTRO != 0
func rua(t: int) -> String: return nomes[nome_de[t]]
func bairro(t: int) -> String: return bairros[bairro_de[t]]
## De que cidade é a rua. Vazio: já fica do outro lado do limite das duas.
func municipio(t: int) -> String: return "Olinda" if marca[t] & OLINDA else "Recife" if marca[t] & DENTRO else ""
## Os bairros do Recife e de Olinda: os que têm deste lado do limite pelo menos quatro em cada dez ruas. O mapa traz também a beira das cidades vizinhas.
var daqui := {}
## "Casa Forte, Recife", ou só a cidade onde o mapa não diz o bairro.
func onde(t: int) -> String: return lugar(bairro(t), municipio(t))
static func lugar(b: String, m: String) -> String: return m if b == "" else b if m == "" else "%s, %s" % [b, m]
func meio(t: int) -> Vector2:
	var alvo := comp[t] * .5; var p := vert[ini[t]]
	for k in range(ini[t] + 1, ini[t + 1]):
		var d := vert[k].distance_to(p); if d >= alvo and d > 0.0: return p.lerp(vert[k], alvo / d)
		alvo -= d; p = vert[k]
	return p
## Trechos que passam num retângulo (pelo índice de células; pode trazer alguns vizinhos a mais).
func trechos_em(r: Rect2) -> PackedInt32Array:
	var v := {}; var a := Vector2i((r.position / CEL).floor()); var b := Vector2i((r.end / CEL).floor())
	for x in range(a.x, b.x + 1): for y in range(a.y, b.y + 1): for i: int in _grade.get(Vector2i(x, y), []): v[i] = true
	return PackedInt32Array(v.keys())
## A rua mais perto de um ponto: [trecho, distância, ponto na rua], ou vazio.
func perto(p: Vector2, raio: float, so_corre := true) -> Array: return _perto(p, raio, CORRE if so_corre else 255, DENTRO if so_corre else 0, {})
## No mundo aberto vale toda rua em que se dirige, dos dois lados do limite das cidades, menos as de fora: as pistas de serviço que um monumento cobre (Acervo.tapadas).
## nivel: a quantos metros do chão está quem pergunta. Com ele, quem passa embaixo de um viaduto não fica na rua de cima, nem o contrário.
func de_kart(p: Vector2, raio: float, fora := {}, nivel := NAN) -> Array: return _perto(p, raio, CORRE, 0, fora, nivel)
func _perto(p: Vector2, raio: float, ate: int, tem: int, fora: Dictionary, nivel := NAN) -> Array:
	var m := INF; var r := []; var com := not is_nan(nivel)
	for i in trechos_em(Rect2(p - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)):
		if classe[i] >= ate or marca[i] & tem != tem or fora.has(i): continue
		var s := 0.0; var sobe_ := com and _alto.has(i); var pena := maxf(0.0, nivel - 1.2) * 12.0 if com else 0.0
		for k in range(ini[i], ini[i + 1] - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, vert[k], vert[k + 1]); var d := q.distance_to(p); if sobe_: s += vert[k].distance_to(vert[k + 1])
			if d >= raio: continue
			if sobe_: pena = maxf(0.0, absf(altura_de(i, (s - q.distance_to(vert[k + 1])) / maxf(comp[i], .01)) - nivel) - 1.2) * 12.0
			if d + pena < m: m = d + pena; r = [i, d, q]
	return r

# ---------------------------------------------------------------- viadutos: a altura do que sai do chão (tools/14_cidade.py, função viadutos)
var _alto := {}; var _vi := PackedInt32Array(); var _vu: PackedByteArray; var _va: PackedByteArray; var _vl: PackedByteArray
## Tocos que o mapa pendura num viaduto e que não têm como descer: não existem no jogo.
var tocos := {}
## Este trecho sai do chão, ou anda apertado ao lado de um que sai?
func sobe(t: int) -> bool: return _alto.has(t)
func que_sobem() -> Array: return _alto.keys()
## O perfil de um trecho: [onde, de 0 a 1; altura acima do chão, em metros; meia largura, 0 se é a da classe; 1 onde o mapa diz que é ponte]. Vazio: a rua vai toda no chão.
func perfil(t: int) -> Array:
	var k: int = _alto.get(t, -1); if k < 0: return []
	var u := PackedFloat32Array(); var a := PackedFloat32Array(); var w := PackedFloat32Array(); var e := PackedByteArray()
	for i in range(_vi[k], _vi[k + 1]): var h := _va.decode_u16(i * 2); u.append(_vu.decode_u16(i * 2) / 65535.0); a.append((h & 32767) * .01); w.append(_vl[i] * .1); e.append(h >> 15)
	return [u, a, w, e]
## A quantos metros do chão passa um ponto do trecho; u: de 0, no começo dele, a 1.
func altura_de(t: int, u: float) -> float:
	var k: int = _alto.get(t, -1); if k < 0: return 0.0
	var a := _vi[k]; var b := _vi[k + 1] - 1; var x := clampf(u, 0.0, 1.0) * 65535.0
	while a < b - 1 and _vu.decode_u16(a * 2 + 2) < x: a += 1
	var u0 := _vu.decode_u16(a * 2); var u1 := _vu.decode_u16(a * 2 + 2); return lerpf(_va.decode_u16(a * 2) & 32767, _va.decode_u16(a * 2 + 2) & 32767, clampf((x - u0) / maxf(u1 - u0, 1.0), 0.0, 1.0)) * .01
## O mesmo, no ponto da rua mais perto de p.
func altura_em(t: int, p: Vector2) -> float:
	if not _alto.has(t): return 0.0
	var m := INF; var s := 0.0; var o := 0.0
	for k in range(ini[t], ini[t + 1] - 1):
		var q := Geometry2D.get_closest_point_to_segment(p, vert[k], vert[k + 1]); var d := q.distance_squared_to(p)
		if d < m: m = d; o = s + vert[k].distance_to(q)
		s += vert[k].distance_to(vert[k + 1])
	return altura_de(t, o / maxf(comp[t], .01))
## Sem acento, sem maiúscula e sem sinal: "Av. Boa Viagem" e "av boa viagem" ficam iguais.
const TROCA := {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "ê": "e", "è": "e", "í": "i", "ì": "i", "ó": "o", "ô": "o", "õ": "o", "ò": "o", "ú": "u", "ü": "u", "ù": "u", "ç": "c", "ñ": "n"}
const ABREVIA := {"av": "avenida", "r": "rua", "tv": "travessa", "trav": "travessa", "dr": "doutor", "dra": "doutora", "prof": "professor", "profa": "professora", "gov": "governador", "pca": "praca", "pc": "praca", "eng": "engenheiro", "cel": "coronel", "gal": "general", "cap": "capitao", "des": "desembargador", "pres": "presidente", "sen": "senador", "pe": "padre", "sta": "santa", "sto": "santo", "est": "estrada", "cons": "conselheiro", "alm": "almirante", "mal": "marechal", "ten": "tenente", "dep": "deputado", "mons": "monsenhor"}
const NUMEROS := ["", "um", "dois", "tres", "quatro", "cinco", "seis", "sete", "oito", "nove", "dez", "onze", "doze", "treze", "quatorze", "quinze", "dezesseis", "dezessete", "dezoito", "dezenove", "vinte", "vinte e um", "vinte e dois", "vinte e tres", "vinte e quatro", "vinte e cinco", "vinte e seis", "vinte e sete", "vinte e oito", "vinte e nove", "trinta", "trinta e um"]
static func limpa(t: String, abre := false) -> String:
	var s := ""
	for c in t.to_lower(): s += TROCA.get(c, c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else " ")
	var r := PackedStringArray()
	for p in s.split(" ", false): r.append(p if not abre else NUMEROS[int(p)] if p.length() < 3 and p.is_valid_int() and int(p) < 32 else ABREVIA.get(p, p))
	return " ".join(r)
## Procura por nome. Cada resposta: {rua, bairro, cidade, t, m}; t é o trecho por onde entrar, m os metros de rua naquele bairro.
func acha(texto: String, quantos := 40) -> Array:
	var q := limpa(texto, true); var q2 := limpa(texto); if q2.length() < 2: return []
	var pal := []; var r := []; var jeitos := PackedStringArray([" " + q])      # "17 de agosto" e "dezessete de agosto" acham a mesma rua, escrita de um jeito ou do outro
	for x: String in [q2, " ".join(Array(q2.split(" ")).map(func(w): return str(NUMEROS.find(w)) if w in NUMEROS else w))]: if not (" " + x) in jeitos: jeitos.append(" " + x)
	for p in q.split(" ", false): if not p in ["de", "da", "do", "das", "dos", "e"]: pal.append(" " + p)
	for i in range(0, procura.size(), 5):
		var ch: String = " " + String(chaves[procura[i]]); var n := 0.0; if nomes[procura[i]] == "": continue
		for x in jeitos: if ch.contains(x): n = maxf(n, 4.0 if ch.ends_with(x) else 3.0)
		if n == 0.0 and ch.contains(q2): n = 1.6
		if n < 3.0 and pal.size() > 1:      # todas as palavras, em qualquer ordem, inclusive a do bairro e a da cidade; as do nome da rua valem mais
			var onde: String = " " + String(chaves_bairro[procura[i + 1]]) + (" olinda" if procura[i + 3] else " recife"); var v := 1.0
			for p: String in pal:
				if ch.contains(p): v += 1.5 / pal.size()
				elif onde.contains(p): v += .6 / pal.size()
				else: v = 0.0; break
			n = maxf(n, v)
		if n > 0.0: r.append([n + minf(procura[i + 4], 4000) / 8000.0 - absf(ch.length() - 1.0 - q.length()) * .012, i])
	r.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1]); var s := []
	for e in r.slice(0, quantos): var i: int = e[1]; s.append({"rua": nomes[procura[i]], "bairro": bairros[procura[i + 1]], "t": procura[i + 2], "cidade": "Olinda" if procura[i + 3] else "Recife", "m": procura[i + 4]})
	return s
var chaves_bairro: Array = []

# ---------------------------------------------------------------- quadras: prédios, árvores e chão
var _q := {}      # Vector2i -> linha do índice
var _i := PackedInt32Array(); var tam := 512.0
var _rx: PackedByteArray; var _rz: PackedByteArray; var _rw: PackedByteArray; var _rl: PackedByteArray; var _ra: PackedByteArray; var _rh: PackedByteArray; var _rt: PackedByteArray
var _pn: PackedByteArray; var _ph: PackedByteArray; var _pt: PackedByteArray; var _pv: PackedByteArray
var _av: PackedByteArray; var _ah: PackedByteArray; var _ar: PackedByteArray
var _cc: PackedByteArray; var _cn: PackedByteArray; var _cv: PackedByteArray
var _rel: PackedByteArray; var _rel_x := 0.0; var _rel_z := 0.0; var _rel_p := 30.0; var _rel_w := 0; var _rel_h := 0
var _alt := PackedFloat32Array()
func _abre_quadras() -> void:
	for b in bairros: chaves_bairro.append(limpa(b))
	if not meta.secoes.has("indice"): return
	tam = meta.tam; _i = secao("indice").to_int32_array(); for k in range(0, _i.size(), 12): _q[Vector2i(_i[k], _i[k + 1])] = k
	_rx = secao("ret_x"); _rz = secao("ret_z"); _rw = secao("ret_w"); _rl = secao("ret_l"); _ra = secao("ret_ang"); _rh = secao("ret_alt"); _rt = secao("ret_tipo")
	_pn = secao("pol_n"); _ph = secao("pol_alt"); _pt = secao("pol_tipo"); _pv = secao("pol_v"); _av = secao("arv_v"); _ah = secao("arv_alt"); _ar = secao("arv_raio")
	_cc = secao("chao_classe"); _cn = secao("chao_n"); _cv = secao("chao_v")
	var r: Array = meta.relevo; _rel_x = r[0]; _rel_z = r[1]; _rel_p = r[2]; _rel_w = int(r[3]); _rel_h = int(r[4]); var d := secao("relevo"); _alt.resize(_rel_w * _rel_h); var k := 0
	for j in _rel_h:
		var v := 0
		for i in _rel_w: v += d.decode_s16(k * 2); _alt[k] = v * .1; k += 1
## Altura do terreno (m); a planície fica em 2,2 e a água em zero.
func altura(x: float, z: float) -> float:
	var u := (x - _rel_x) / _rel_p - .5; var v := (z - _rel_z) / _rel_p - .5; var i := clampi(int(floorf(u)), 0, _rel_w - 2); var j := clampi(int(floorf(v)), 0, _rel_h - 2); u = clampf(u - i, 0.0, 1.0); v = clampf(v - j, 0.0, 1.0); var k := j * _rel_w + i
	return lerpf(lerpf(_alt[k], _alt[k + 1], u), lerpf(_alt[k + _rel_w], _alt[k + _rel_w + 1], u), v)
func tem_quadra(q: Vector2i) -> bool: return _q.has(q)
## Este arquivo não chama nenhum outro do jogo: as ferramentas e os testes o usam sozinho, sem abrir o resto.
static func _area(p: PackedVector2Array) -> float:
	var s := 0.0; for i in p.size(): s += p[i - 1].cross(p[i])
	return absf(s) * .5
## Onde a terra acaba: em cada linha de quadras, a última que não é só água. Dali para leste é o Atlântico, mesmo onde os dados já terminaram.
func costa(z: int) -> int:
	for d: int in [0, -1, 1, -2, 2, -3, 3, -4, 4, -6, 6, -8, 8]:
		for x in range(50, -50, -1):
			var q := Vector2i(x, z + d); if not tem_quadra(q): continue
			var a := 0.0
			for e: Array in chao(q): if e[0] == "agua": a += _area(e[1])
			if a < tam * tam * .97: return x
	return 1 << 20
## Prédios de uma quadra: [contorno (horário visto de cima), altura, tipo, número próprio]. tipo: 0 comum, 1 igreja, 2 escola, 3 galpão, 4 público, 5 estádio, 6 cobertura.
func predios(q: Vector2i) -> Array:
	var k: int = _q.get(q, -1); var s := []; if k < 0: return s
	var ox := q.x * tam - 64.0; var oz := q.y * tam - 64.0
	for i in range(_i[k + 2], _i[k + 2] + _i[k + 3]):
		var c := Vector2(ox + _rx.decode_u16(i * 2) / 32.0, oz + _rz.decode_u16(i * 2) / 32.0); var e := Vector2.from_angle(_ra[i] / 255.0 * PI * .5); var f := Vector2(-e.y, e.x); e *= _rw[i] * .125; f *= _rl[i] * .125
		s.append([PackedVector2Array([c - e - f, c + e - f, c + e + f, c - e + f]), _rh[i] * .5, _rt[i], i])
	var v := _i[k + 6]; var px := q.x * tam - 512.0; var pz := q.y * tam - 512.0
	for i in range(_i[k + 4], _i[k + 4] + _i[k + 5]):
		var n := _pn.decode_u16(i * 2); var p := PackedVector2Array(); p.resize(n)
		for j in n: p[j] = Vector2(px + _pv.decode_u16((v + j) * 4) / 32.0, pz + _pv.decode_u16((v + j) * 4 + 2) / 32.0)
		v += n; if Geometry2D.is_polygon_clockwise(p): p.reverse()
		s.append([p, _ph[i] * .5, _pt[i], 1000000 + i])
	return s
## Árvores de uma quadra, em grupos de quatro números: x, z, altura, raio da copa.
func arvores(q: Vector2i) -> PackedFloat32Array:
	var k: int = _q.get(q, -1); var s := PackedFloat32Array(); if k < 0: return s
	var a := _i[k + 7]; var n := _i[k + 8]; s.resize(n * 4)
	for i in n: s[i * 4] = q.x * tam + _av.decode_u16((a + i) * 4) / 16.0; s[i * 4 + 1] = q.y * tam + _av.decode_u16((a + i) * 4 + 2) / 16.0; s[i * 4 + 2] = _ah[a + i] * .25; s[i * 4 + 3] = _ar[a + i] * .1
	return s
## Água, campo, praça, mangue, areia, verde e cemitério: [classe, contorno simples]. Não se sobrepõem.
func chao(q: Vector2i) -> Array:
	var k: int = _q.get(q, -1); var s := []; if k < 0: return s
	var v := _i[k + 11]
	for i in range(_i[k + 9], _i[k + 9] + _i[k + 10]):
		var n := _cn.decode_u16(i * 2); var p := PackedVector2Array(); p.resize(n)
		for j in n: p[j] = Vector2(q.x * tam + _cv.decode_u16((v + j) * 4) / 16.0, q.y * tam + _cv.decode_u16((v + j) * 4 + 2) / 16.0)
		v += n; s.append([meta.chao[_cc[i]], p])
	return s
func geo(p: Vector2) -> Vector2: return Vector2(float(meta.origem[0]) + p.x / float(meta.kx), float(meta.origem[1]) - p.y / float(meta.ky))
func local(lon: float, lat: float) -> Vector2: return Vector2((lon - float(meta.origem[0])) * float(meta.kx), -(lat - float(meta.origem[1])) * float(meta.ky))
