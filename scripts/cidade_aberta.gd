class_name CidadeAberta extends RefCounted
## O que a tela de carga prepara para o mundo aberto da cidade inteira: o mapa, o ponto de partida e as primeiras quadras em volta dele.
var cenas: Array = []; var c: Cidade; var ac: Acervo; var ob: Canteiro; var J := {}; var erro := ""; var etapa := "Abrindo o mapa"
var receita := {}; var O := Vector2.ZERO; var inicio := Vector2.ZERO; var iy := 0.0; var frente := Vector2.UP; var _fio: Thread; var _rp := 210.0; var _rl := 640.0; var _rm := 420.0; var _feito := 0.0
## Chame na linha principal. r.lugar: de onde se sai, em metros da cidade.
static func comeca(r: Dictionary) -> CidadeAberta:
	var a := CidadeAberta.new(); a.receita = r; Fachadas.prepara_letras(); var q := raios(); a._rp = q.x; a._rl = q.y; a._rm = minf(MundoCidade.ve(), 450.0)
	for h in "0123456789%": Fachadas.letra(h)      # as placas de ladeira
	a._fio = Thread.new(); a._fio.start(a._conta); a._fio2 = Thread.new(); a._fio2.start(a._esquenta); return a
## Até onde se ergue a quadra inteira e até onde se vê o volume dela, na qualidade escolhida.
static func raios() -> Vector2:
	var q := int(Jogo.cfg.qualidade); return Vector2([170.0, 200.0, 230.0, 270.0][q], [480.0, 620.0, 760.0, 900.0][q]) if Jogo.avancado() else Vector2([110.0, 130.0, 150.0, 180.0][q], [300.0, 380.0, 460.0, 560.0][q])
## Lê do disco os materiais, as imagens e as peças de qualquer quadra, enquanto a outra linha de execução ergue as primeiras.
var _fio2: Thread; var quente := []; var _para := false
func _esquenta() -> void:
	for n: String in Quadra.MATERIAIS:
		if _para: return
		quente.append(Visual.aquece(n))
	for n: String in Quadra.PECAS + ["item_moeda"]:
		if _para: return
		quente.append(load("res://modelos/%s.glb" % (n if n == "item_moeda" else "obj_" + n)))
## De onde se sai: "x,z" em metros do mapa, o nome de um monumento ou o de uma rua. Sem nada, do Marco Zero.
static func lugar_de(t: String) -> Vector2:
	if "," in t and t.split(",")[0].strip_edges().is_valid_float(): var v := t.split(","); return Vector2(float(v[0]), float(v[1]))
	var k := Cidade.eu(); if k == null: return Vector2.ZERO
	for id: String in k.marcos: var m: Dictionary = k.marcos[id]; if t == "" and id == "zero" or t != "" and (id == t or m.nome and String(m.nome).to_lower() == t.to_lower()): return Vector2(m.x, m.z)
	var l := k.acha(t if t != "" else "praça rio branco", 1); return k.meio(l[0].t) if l.size() else Vector2.ZERO
func andamento() -> float: var a := _feito + (.9 * ob.andamento if ob else 0.0); return a if acabou() else minf(a, .97)
## As duas linhas de execução terminaram, com a cidade ou com um erro? Antes disso ninguém espera parado: quem abre um material aguarda a vez numa fila do motor que só anda com a linha principal, e as duas ficariam uma à espera da outra.
func acabou() -> bool: return not (_fio and _fio.is_alive()) and not (_fio2 and _fio2.is_alive()) and not _pedidos.values().any(func(m): return ResourceLoader.load_threaded_get_status(m) == ResourceLoader.THREAD_LOAD_IN_PROGRESS)
var _erguida := false
var pronto: bool:
	get: return _erguida and acabou()
## Chame depois de acabou().
func espera() -> void:
	for t: Thread in [_fio, _fio2]: if t and t.is_started(): t.wait_to_finish()
	_fio = null; _fio2 = null; for id: String in _pedidos: marcos[id] = ResourceLoader.load_threaded_get(_pedidos[id])
	_pedidos.clear()
## Os monumentos perto da saída já vêm abertos: sem isso, a igreja da praça brotaria do chão com o passeio começado. Os outros chegam enquanto se dirige (MundoCidade._monumentos).
var marcos := {}; var _pedidos := {}
func _abre_marcos() -> void:
	for m in ac.marcos: if not ac.de_area.has(m.id) and m.c.distance_to(inicio) - m.raio < _rm and not _para: var e := "res://modelos/marcos/%s.glb" % m.id; if ResourceLoader.load_threaded_request(e, "", true) == OK: _pedidos[m.id] = e
## Desiste: cada linha de execução acaba o que tem na mão e para. O jogo segue, e o que foi erguido se desfaz quando as duas tiverem parado.
func larga() -> void:
	_para = true; if ob: ob._fim = true
	Jogo.solta([_fio, _fio2], _desfaz.bind(self)); _fio = null; _fio2 = null
func _desfaz(_eu: CidadeAberta) -> void:      # quem chama segura este objeto até aqui
	if is_instance_valid(ob) and not ob.is_inside_tree(): ob.free()
	ob = null; quente.clear(); cenas.clear(); marcos.clear(); for m: String in _pedidos.values(): Jogo.larga_modelo(m)
	_pedidos.clear()
func _conta() -> void:
	c = Cidade.eu(); if c == null: erro = "sem mapa"; _para = true; return
	if _para: return
	_feito = .06; etapa = "Achando a rua"; var l: Vector2 = receita.lugar; O = (l / Canteiro.LADO).round() * Canteiro.LADO; ac = Acervo.new(c, O); if _para: return
	var q := c.de_kart(l, 1500.0, ac.tapadas, receita.get("nivel", 0.0))      # de preferência a rua do chão, e não o viaduto que passa por cima dela
	if q.is_empty(): erro = "sem rua por perto"; _para = true; return
	var r := ac.rua(q[0]); var w := l - O; var mi := 0; var md := INF
	for i in r.n: var d := r.C[i].distance_squared_to(w); if (r.ponte[i] == 0 or receita.has("nivel")) and d < md and _livre(r.C[i] + r.NR[i] * r.faixa(i)): md = d; mi = i
	frente = r.D[mi]; inicio = r.C[mi] + r.NR[mi] * r.faixa(mi); iy = r.y[mi] + .1; _feito = .1; _pista(r, mi); _abre_marcos()
	for a in ac.areas:      # nasceu num bairro feito à mão, ou perto de um: os modelos dele já vêm abertos
		if _para: return
		if a.longe(inicio) < _rl: etapa = "Abrindo o bairro"; cenas.append(Enxerto.esquenta(a, int(Jogo.cfg.qualidade)))
	etapa = "Erguendo a cidade"; if _para: return
	ob = Canteiro.new(ac, _rp, _rl); if _para: return      # quem mandou parar só o vê depois daqui
	ob.prepara(inicio); _erguida = not ob._fim
## Num bairro feito à mão, não se nasce dentro de uma barraca nem de um carro parado.
func _livre(v: Vector2) -> bool: return not ac.areas.any(func(a): return a.dentro(v) and a.dist(v.x, v.y) < 1.6)
## A cidade aberta não tem circuito. O resto do jogo, porém, pede uma pista: serve um pedaço reto da rua de onde se sai.
func _pista(r: Acervo.Rua, mi: int) -> void:
	var x := []; var y := []; var z := []; const N := 40; var um := []; var mar := []
	for i in N: var v := inicio + frente * (i - 10) * 2.0; x.append(v.x); z.append(v.y); y.append(r.y[mi] + .04); um.append(1.0)
	for m in ac.marcos:
		if m.nome == "": continue
		var po := ac.porta(m); var w: Vector2 = po[2] - O if po.size() else m.c; mar.append({"nome": m.nome, "texto": m.texto, "s": 0.0, "x": snappedf(m.c.x, .1), "z": snappedf(m.c.y, .1), "id": m.id, "raio": m.raio, "porta": w})
	var z0 := []; z0.resize(N); z0.fill(0.0); var h4 := []; h4.resize(N); h4.fill(4.0); var r4 := []; r4.resize(N); r4.fill(400.0)
	J = {"id": "cidade", "passo_sombra": 2, "sombra": {}, "nome": "A cidade inteira", "bairro": c.bairro(r.t) if c.bairro(r.t) != "" else c.municipio(r.t), "voltas": 1, "calc": [2.2, 2.2], "fechado": false, "comprimento": (N - 1) * 2.0, "largada": 30.0, "chegada": 60.0, "passo": 2.0, "x": x, "y": y, "z": z, "hw": h4, "par": z0, "linha": z0, "raio": r4, "ruas": [[0, c.rua(r.t)]], "placas": [], "marcos": mar, "publico": [], "inst": [], "mapa": [], "varandas": [], "vida": {"transito": [], "passeio": []}, "agua": [], "mar": false, "ilhas": [], "caixas": [], "turbos": [], "moedas": [], "pocas": [], "lombadas": []}
