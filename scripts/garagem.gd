class_name Garagem extends RefCounted
## Peças do kart: carroceria, rodas, enfeite e pintura. Os modelos vêm de tools/pecas.py com a pintura marcada em vermelho, verde e azul puros.
## nome, frase, e quanto soma em velocidade, aceleração, manobra e peso
const PECAS := {
	"corpo_rua": ["Kart de rua", "O de sempre, bom em tudo.", 0, 0, 0, 0],
	"corpo_rolima": ["Carrinho de rolimã", "Tábua, corda e caixote de feira.", -.5, 1, .5, -1],
	"corpo_buggy": ["Buggy de praia", "Fibra, cromado e vento na cara.", 0, .5, .5, -.5],
	"corpo_jangada": ["Jangada", "Seis paus amarrados e muita fé.", -.5, .5, -.5, .5],
	"corpo_besouro": ["Besouro", "Redondo, pesado e teimoso.", .5, -.5, 0, .5],
	"corpo_flecha": ["Flecha", "Monoposto de bico fino. Nasceu para a reta.", 1, -.5, 0, -.5],
	"roda_padrao": ["Rua", "Pneu de rua com cinco parafusos coloridos.", 0, 0, 0, 0],
	"roda_branca": ["Faixa branca", "Pneu de passeio de domingo.", .5, -.5, 0, 0],
	"roda_cravo": ["Cravo", "Morde lama, areia e paralelepípedo.", -.5, .5, 0, .5],
	"roda_sombrinha": ["Sombrinha", "Calota de oito gomos, gira que é uma beleza.", 0, .5, .5, -.5],
	"roda_carroca": ["Carroça", "Madeira, aro de ferro e nenhum conforto.", -.5, 0, 1, 0],
	"roda_neon": ["Neon", "Perfil baixo e aro aceso.", .5, 0, -.5, 0],
	"asa_aerofolio": ["Aerofólio", "Segura o kart no chão.", 0, 0, 0, 0],
	"asa_prancha": ["Prancha", "Para depois da corrida.", 0, .5, 0, -.5],
	"asa_alfaia": ["Alfaia", "O baque vai junto na garupa.", 0, -.5, 0, .5],
	"asa_estandarte": ["Estandarte", "Todo bloco precisa de um.", 0, 0, .5, -.5],
	"asa_sombrinha": ["Sombrinha aberta", "Faz sombra no motor.", -.5, 0, .5, 0],
	"asa_radiola": ["Paredão de som", "Chega antes do kart.", 0, -.5, -.5, 1],
	"asa_vela": ["Vela de jangada", "Pega qualquer vento.", .5, 0, -.5, 0],
	"cor_original": ["A cor do piloto", "Cada um com a sua.", 0, 0, 0, 0],
	"cor_frevo": ["Frevo", "Vermelho, amarelo e azul.", 0, 0, 0, 0],
	"cor_mangue": ["Mangue", "Verde fechado e lama dourada.", 0, 0, 0, 0],
	"cor_caju": ["Caju", "Laranja maduro.", 0, 0, 0, 0],
	"cor_mare": ["Maré", "Verde-mar com espuma.", 0, 0, 0, 0],
	"cor_goiaba": ["Goiaba", "Rosa por dentro, verde por fora.", 0, 0, 0, 0],
	"cor_noite": ["Noite dos Tambores", "Azul-noite e roxo.", 0, 0, 0, 0],
	"cor_perola": ["Renda", "Marfim e dourado.", 0, 0, 0, 0],
	"cor_grafite": ["Asfalto quente", "Grafite e laranja.", 0, 0, 0, 0],
	"cor_barro": ["Barro do Alto", "Telha, creme e azulejo azul.", 0, 0, 0, 0],
	"cor_neblina": ["Vidro do cais", "Azul de vidro, prata e pôr do sol.", 0, 0, 0, 0],
	"cor_ouro": ["Kart de ouro", "Só para quem fechou a carreira.", 0, 0, 0, 0],
}
const CORES := {"cor_frevo": ["#e4262c", "#ffd21a", "#1f64d6"], "cor_mangue": ["#2c6246", "#c9a23a", "#efe6c8"], "cor_caju": ["#f26a1b", "#ffe08a", "#7a2a10"], "cor_mare": ["#0f8fa8", "#eef7f5", "#0a4a63"], "cor_goiaba": ["#f0567a", "#4a9a4b", "#fff3e6"], "cor_noite": ["#1c1f4a", "#8a5cff", "#f4f4f4"], "cor_perola": ["#efe6d6", "#c9a35a", "#7a5a2a"], "cor_grafite": ["#343941", "#ff7a1a", "#f4f4f4"], "cor_barro": ["#b4532e", "#f2e3c6", "#1d5fa8"], "cor_neblina": ["#5f8ea6", "#e9eef0", "#ff8a3c"], "cor_ouro": ["#f6c945", "#fff0b8", "#b98316"]}
const ORIGINAIS := {"passinho": ["#ff2f92", "#19d3e6"], "governo": ["#f4f4ee", "#1747a6"], "quackbo": ["#4d5b34", "#d3202a"], "sahur": ["#8a5428", "#f0c02c"], "passista": ["#e4262c", "#ffd21a"], "amandinha": ["#e98aa6", "#f5d583"], "mel": ["#f2b632", "#2a2630"], "caboclo": ["#1f64d6", "#e4262c"], "boneco": ["#137a43", "#ffd21a"], "ursa": ["#6b3d1e", "#f2a33a"], "galo": ["#ffc713", "#1f64d6"], "caranguejo": ["#d8472a", "#2a8f6d"], "papangu": ["#8e2fc4", "#17b6c4"], "tubarao": ["#2e5f86", "#f26a1b"], "capivara": ["#2f8f6b", "#f06a1e"], "maestro": ["#1b3f9c", "#eebd3a"], "cangaceira": ["#8a4f26", "#e4262c"], "boi": ["#2a2233", "#d6249a"]}
const TIPOS := ["corpo", "roda", "asa", "cor"]
const TIPO_TX := {"corpo": "Carroceria", "roda": "Rodas", "asa": "Enfeite", "cor": "Pintura"}
const BASE := {"corpo": "corpo_rua", "roda": "roda_padrao", "asa": "asa_aerofolio", "cor": "cor_original"}
static var _pint := {}
static func lista(t: String) -> Array: return PECAS.keys().filter(func(k: String): return k.begins_with(t + "_"))
static func limpa(c) -> Dictionary:      # completa e corrige o que veio do arquivo
	var r := BASE.duplicate()
	if c is Dictionary: for t: String in TIPOS: if PECAS.has(str(c.get(t, ""))): r[t] = str(c[t])
	return r
static func padrao(c: Dictionary) -> bool: return TIPOS.all(func(t: String): return c[t] == BASE[t])
static func ajuste(c: Dictionary) -> Array:
	var r := [0.0, 0.0, 0.0, 0.0]
	for t: String in TIPOS: for i in 4: r[i] += float(PECAS[c[t]][2 + i])
	return r
static func atributos(piloto: String, c: Dictionary) -> Array:
	var a := ajuste(c); var r := []
	for i in 4: r.append(clampf(float(Jogo.PILOTOS[piloto][2 + i]) + a[i], .5, 6.0))
	return r
static func cores(piloto: String, cor: String) -> Array:
	var q: Array = CORES[cor] if CORES.has(cor) else _orig(piloto); return [Color(q[0]), Color(q[1]), Color(q[2])]
static func _orig(p: String) -> Array: var q: Array = ORIGINAIS.get(p, ["#e4262c", "#ffd21a"]); return [q[0], q[1], "#f4f4f4"]
## troca as cores marcadas pelas da pintura; guarda o resultado, porque os rivais repetem peças
static func _pinta(m: Mesh, k: Array, ouro: bool) -> Mesh:
	var ch := "%d %s %s %s %s" % [m.get_instance_id(), k[0].to_html(), k[1].to_html(), k[2].to_html(), ouro]
	if _pint.has(ch): return _pint[ch]
	var n := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null: continue
		var c = a[Mesh.ARRAY_COLOR]; var mudou := false
		if c is PackedColorArray:
			for j in c.size():
				var q: Color = c[j]; var t := -1
				if q.r > .96: if q.g < .04 and q.b < .04: t = 0
				if q.g > .96: if q.r < .04 and q.b < .04: t = 1
				if q.b > .96: if q.r < .04 and q.g < .04: t = 2
				if t >= 0: c[j] = k[t]; mudou = true
			a[Mesh.ARRAY_COLOR] = c
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mt := m.surface_get_material(i)
		if ouro and mudou and mt and mt.resource_name == "lataria": var o := Visual.material("ouro"); mt = o if o else mt
		n.surface_set_material(n.get_surface_count() - 1, mt)
	if _pint.size() > 90: _pint.clear()
	_pint[ch] = n; return n
static func _peca(n: String, no: String, k: Array, ouro: bool) -> Mesh:
	var ch := "peca " + n + " " + no
	if not _pint.has(ch):
		var c: Node = (load("res://modelos/pecas/%s.glb" % n) as PackedScene).instantiate(); Visual.veste(c); var q := c.find_child(no, true, false); _pint[ch] = Visual._acha(q if q else c); c.free()
	return _pinta(_pint[ch], k, ouro)
static func _guarda(n: MeshInstance3D) -> void: if not n.has_meta("orig"): n.set_meta("orig", n.mesh)
## Põe as peças num kart já instanciado. Pode ser chamado de novo para trocar.
static func monta(kart: Node3D, piloto: String, conf) -> void:
	var c := limpa(conf); var ch: MeshInstance3D = _malha_de(kart, "chassi")
	if ch == null: return
	for x in kart.find_children("peca_*", "MeshInstance3D", true, false): x.get_parent().remove_child(x); x.free()
	var k := cores(piloto, c.cor); var ouro: bool = c.cor == "cor_ouro"; _guarda(ch)
	var igual: bool = c.corpo == BASE.corpo and c.asa == BASE.asa and c.cor == BASE.cor
	ch.mesh = ch.get_meta("orig") if igual else _peca(c.corpo, "chassi", k, ouro)
	if not igual: _poe(ch, "peca_asa", _peca(c.asa, "peca", k, ouro))
	for r: String in ["roda_fe", "roda_fd", "roda_te", "roda_td"]:
		var n := _malha_de(kart, r)
		if n == null: continue
		_guarda(n); n.mesh = n.get_meta("orig") if c.roda == BASE.roda else _peca(c.roda, "d" if r.begins_with("roda_f") else "t", k, ouro)
static func _malha_de(kart: Node3D, nome: String) -> MeshInstance3D:
	var n := kart.find_child(nome, true, false)
	if n is MeshInstance3D: return n
	if n: for f in n.get_children(): if f is MeshInstance3D: return f
	return null
static func _poe(pai: Node3D, nome: String, m: Mesh) -> void:
	var i := MeshInstance3D.new(); i.name = nome; i.mesh = m; pai.add_child(i); i.cast_shadow = (pai as GeometryInstance3D).cast_shadow
## Um kart diferente para cada rival, sempre o mesmo na mesma pista.
static func sorteia(piloto: String, pista: String) -> Dictionary:
	var g := RandomNumberGenerator.new(); g.seed = hash(piloto + pista); var r := BASE.duplicate()
	if g.randf() < .45: return r
	for t: String in ["corpo", "roda", "asa"]: var l := lista(t); r[t] = l[g.randi() % l.size()]
	return r
