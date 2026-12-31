extends RefCounted
## Valores que ninguém espera, e mensagens boas com um pedaço estragado. Servem a testes/malcriado.gd (dentro do jogo) e a testes/lixo.gd (sem ele).
const NUM := [0, 1, -1, 2, 7, 8, 9, 255, 256, 65536, -999999, 1 << 31, 1 << 62, -(1 << 62)]
const FRA := [0.0, -1.0, 1.0, .5, 30.0, 1e30, -1e30, 1e-30, 1e9, -1e9]
const TEX := ["", "mel", "passista", "rapida", "copa", "recife_antigo", "santo_amaro", "sala", "corrida", "todos", "casa", "bolo", "coco", "\u0001\n\t", "res://scripts/rede.gd", "👾👾👾👾👾👾👾👾👾👾👾👾👾👾"]
const CHAVES := ["nome", "piloto", "pecas", "pronto", "movel", "livres", "rtt", "via", "longe", "corre", "ip", "selo", "id", "modo", "classe", "pista", "hora", "copa", "maquina", "fase", "era", "acesso", "codigo", "heranca", "n", "grade", "dono", "pessoa", "quem", "t0", "k", "a", "T", "b", "segredo", "ja", "dormi", "qual", "etapa", "pontos", "vit", "ult"]
static func um(l: Array) -> Variant: return l[randi() % l.size()]
static func bytes(n: int) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(n)
	for i in n: b[i] = randi() & 255
	return b
static func numero() -> int: return um(NUM) if randf() < .6 else randi() % 12
static func fracao(solta := true) -> float: return um([NAN, INF, -INF]) if solta and randf() < .3 else um(FRA) if randf() < .5 else randf_range(-300.0, 300.0)
static func texto() -> String: return um(TEX) if randf() < .9 else "x".repeat(randi() % 9000)
static func qualquer(fundo := 0) -> Variant:
	match randi() % (14 if fundo < 3 else 10):
		0: return null
		1: return randf() < .5
		2: return numero()
		3: return fracao()
		4: return texto()
		5: return Vector3(fracao(), fracao(), fracao())
		6: return bytes(randi() % 200)
		7: return Vector2i(numero() & 0xffff, 3)
		8: return PackedFloat32Array([fracao(), fracao()])
		9: return StringName(texto().left(20))
		10, 11:
			var r := []; for i in randi() % 7: r.append(qualquer(fundo + 1))
			return r
	var d := {}; for i in randi() % 8: d[um(CHAVES) if randf() < .8 else qualquer(3)] = qualquer(fundo + 1)
	return d
## Estraga um pedaço de uma mensagem boa.
static func estraga(x: Variant) -> Variant:
	if x is Dictionary and x.size() and randf() < .9:
		var d: Dictionary = x.duplicate(); var k = d.keys()[randi() % d.size()]
		if randf() < .15: d.erase(k)
		else: d[k] = estraga(d[k])
		return d
	if x is Array and x.size() and randf() < .9:
		var a := []; a.assign(x); var i := randi() % a.size()      # solta o tipo da lista: nela tem de caber qualquer coisa
		if randf() < .15: a.remove_at(i)
		else: a[i] = estraga(a[i])
		return a
	if x is PackedByteArray and x.size() and randf() < .9:
		var b: PackedByteArray = x.duplicate(); for i in 1 + randi() % 4: b[randi() % b.size()] = randi() & 255
		if randf() < .3: b.resize(randi() % (b.size() + 1))
		return b
	if x is int and randf() < .7: return numero()
	if x is float and randf() < .7: return fracao()
	if x is String and randf() < .7: return texto()
	return qualquer(1)
