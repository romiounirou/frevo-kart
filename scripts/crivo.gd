class_name Crivo
## O que vem de fora (outro aparelho, o serviço de códigos, um arquivo) passa por aqui antes de ser usado. Cada função devolve sempre o tipo que promete, venha o que vier.
## Em GDScript, comparar texto com número ou pedir int() de uma lista interrompe a função no meio: bastaria uma mensagem torta para deixar a sala pela metade.
## Não precisam de crivo: x in lista, dicionario.has(x), str(x) e x is Tipo.

static func sim(x) -> bool: return x is bool and x
static func num(x, senao := 0, de := -0x7fffffff, ate := 0x7fffffff) -> int: return clampi(int(clampf(float(x), -9e15, 9e15)) if x is float else int(x), de, ate) if x is int or x is float and is_finite(x) or x is String and x.is_valid_int() else senao
static func txt(x, n := 200) -> String: return str(x).left(n) if x is String or x is StringName else ""
## Uma versão do jogo, escrita por outro aparelho: só números e pontos, para que ninguém ponha um recado no lugar dela.
static func versao(x) -> String: var s := txt(x, 12); return s if s != "" and Array(s.split("")).all(func(l): return l in "0123456789.") else "?"
static func lista(x, n := 40) -> Array: return x.slice(0, n) if x is Array else []
## Uma chave de 32 bytes escrita em base64, ou nada. Mandar o motor decodificar texto torto também enche o diário.
static func chave(x) -> PackedByteArray:
	if not x is String or x.length() != 44 or x[43] != "=": return PackedByteArray()
	for i in 43: if not x[i] in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/": return PackedByteArray()
	return Marshalls.base64_to_raw(x)
## O texto de um pacote, ou "" se ele não for UTF-8 inteiro: o motor escreve no diário uma reclamação por letra torta, e bastaria alguém despejar lixo na porta para enchê-lo.
static func texto(b: PackedByteArray) -> String:
	var i := 0; var n := b.size()
	while i < n:
		var c := b[i]; var k := 0 if c > 0 and c < 0x80 else 1 if c > 0xC1 and c < 0xE0 else 2 if c > 0xDF and c < 0xF0 else 3 if c > 0xEF and c < 0xF5 else -1
		if k < 0 or i + k >= n: return ""
		for j in k: if b[i + 1 + j] < 0x80 or b[i + 1 + j] > 0xBF: return ""
		if k > 1: var s := b[i + 1]; if c == 0xE0 and s < 0xA0 or c == 0xED and s > 0x9F or c == 0xF0 and s < 0x90 or c == 0xF4 and s > 0x8F: return ""
		i += k + 1
	return b.get_string_from_utf8()
## O JSON de um pacote, ou null.
static func le(b: PackedByteArray) -> Variant: return json(texto(b)) if b.size() > 1 and b[0] == 123 else null
## O que o texto diz, ou null se não for JSON. O JSON.parse_string() do motor escreve um erro no diário a cada texto torto; aqui, não.
static func json(x: String) -> Variant: var j := JSON.new(); return j.data if x.length() < 200000 and j.parse(x) == OK else null
## A lista da sala com oito pessoas tem cinco mil bytes, e espremida, mil. A soma na frente deixa de fora o pacote estragado, que faria o motor reclamar.
static func espreme(x: Variant) -> PackedByteArray:
	var c := var_to_bytes(x).compress(FileAccess.COMPRESSION_DEFLATE); var b := PackedByteArray(); b.resize(4); b.encode_u32(0, hash(c)); b.append_array(c); return b
## O que veio espremido, ou null.
static func abre(b: PackedByteArray) -> Variant:
	if b.size() < 8 or b.size() > 32000 or b.decode_u32(0) != hash(b.slice(4)): return null
	var c := b.slice(4).decompress_dynamic(1 << 17, FileAccess.COMPRESSION_DEFLATE); return bytes_to_var(c) if c.size() > 3 else null
