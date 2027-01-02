class_name MundoCidade extends Mundo
## Recife e Olinda inteiros, sem contenção e sem tela de carga entre um bairro e outro. As quadras sobem à frente de quem dirige e somem atrás (scripts/canteiro.gd).
## Aqui ficam as perguntas do jogo (o que bate, que chão é, que altura tem) e o que há para fazer: entregas, moedas, monumentos e bairros para conhecer.
var ab: CidadeAberta; var ac: Acervo; var ob: Canteiro; var cid: Cidade; var O := Vector2.ZERO; var bairro := ""; var _rg := RandomNumberGenerator.new()
const LD := Canteiro.LADO
## Quantos há para conhecer. Ficam escritos aqui para o menu não ter de abrir o mapa inteiro; o teste anda_cidade confere os dois.
const BAIRROS := 126; const LUGARES := 58
static func contas_daqui() -> Array:
	var g := guardado("cidade"); var b := 0; if g.get("bairros") is Dictionary: b = g.bairros.size()
	return [["Bairros", mini(b, BAIRROS), BAIRROS], ["Lugares famosos", mini(g.lugares.size(), LUGARES), LUGARES], ["Entregas", mini(int(g.entregas), META_ENT), META_ENT], ["Rachas vencidos", mini(int(g.rachas), META_RAC), META_RAC]]
func placar() -> String: return "Bairros: %d de %d" % [contas_daqui()[0][1], BAIRROS]
func rotulo() -> String: return "Destino" if entrega.is_empty() else "Entrega"

func monta(pista: Pista) -> void:
	p = pista; name = "Mundo"; ab = Jogo.aberta; ac = ab.ac; ob = ab.ob; cid = ab.c; O = ab.O; base = 0.0; _rg.randomize(); J = {"sombrinhas": [], "moedas": [], "entregas": [], "ruas": []}
	for n: String in Quadra.MATERIAIS: Visual.material(n)
	for n: String in Quadra.PECAS: Visual.malha("obj_" + n)
	ab.quente.clear(); vivo = VivoCidade.new(self); add_child(vivo); vivo.monta(); _bairros(); add_child(ob); ob.p = p; ob.chegou.connect(_chegou); ob.saiu.connect(_saiu); ob.pendura_tudo(); ob.abre(); _junta(ab.inicio); _mostra_ruas()
func _alcances() -> void:
	ob.raio(CidadeAberta.raios()); ob.alcances(); for e in enx: e.alcances()
	(vivo as VivoCidade)._pc = Vector2.INF      # os pontos de rua em volta também mudam de alcance
func arvores() -> Array: return []

# ------------------------------------------------------------------ consulta do mapa
func _qd(x: float, z: float) -> Quadra:
	for a in ac.areas: if not a.ligado and a.cx.has_point(Vector2(x, z)) and a.dentro(Vector2(x, z)): return null      # o bairro feito à mão ainda está abrindo
	return ob.vivas.get(Vector2i(floori(x / LD), floori(z / LD)))
## O bairro feito à mão em que o ponto cai, se for ele quem responde ali. Em cima de uma ponte, quem responde é a cidade.
func _area(x: float, z: float, q: Quadra) -> Enxerto.Area:
	for a in ac.areas: if a.ligado and a.cx.has_point(Vector2(x, z)) and a.tipo(x, z) != 15: return null if q and q.vaos.size() and q._tabuleiro(Vector2(x, z), ry) > -90.0 else a
	return null
func tipo(x: float, z: float) -> int:
	var q := _qd(x, z); if q == null: return 4
	if q.sobe and q.andar(Vector2(x, z), ry) > 1: return 0      # em cima do viaduto é tudo asfalto
	var a := _area(x, z, q); return a.tipo(x, z) if a else q.tipo_em(x, z)
func alcanca(x: float, z: float) -> bool: return _qd(x, z) != null and tipo(x, z) != 5 and dist(x, z) > 0.0
func alto(x: float, z: float) -> bool:
	var v := Vector2(x, z); for a in ac.areas: if a.ligado and a.bx.has_point(v) and a.alto(x, z): return true
	for l: Array in ob.gc.get(Vector2i(floori(x * .125), floori(z * .125)), []): for e: Array in l[1]: if e[2] and ry < e[3] and e[1].has_point(v) and Geometry2D.is_point_in_polygon(v, e[0]): return true
	return false
## A câmera pergunta da altura dela: o telhado e a rampa que ficaram abaixo não a puxam para perto.
func camera(o: Vector3, q: Vector3) -> Vector3: ry = minf(o.y + .9, q.y); var r := super(o, q); ry = -INF; return r
## Distância até o que para o kart, no máximo três metros; negativa do lado de dentro. Onde a quadra ainda não subiu, ninguém entra.
func dist(x: float, z: float) -> float:
	var qd := _qd(x, z); if qd == null: return -.5
	var v := Vector2(x, z); var b := Vector2i(floori(x * .125), floori(z * .125)); var m := 9.0; var mb := 3.0; var cima: bool = ry > 0.0 and ry > qd.H(x, z) + ALTURA      # lá em cima, casa, muro e poste da rua de baixo não contam
	for a in ac.areas: if a.ligado and a.bx.has_point(v) and not (qd.vaos.size() and qd._tabuleiro(v, ry) > -90.0): mb = a.dist(x, z); if mb < 0.0: return mb
	for l: Array in ob.gw.get(b, []):
		for e: Array in l[1]:
			var outro: bool = ry < e[4] or ry > e[5] if e.size() > 4 else cima; if outro: continue
			var d := Geometry2D.get_closest_point_to_segment(v, e[0], e[1]).distance_squared_to(v); if d < m: m = d
	m = minf(mb, sqrt(m))
	for l: Array in ob.gr.get(b, []): for e: Array in l[1]: if not cima and (e.size() < 3 or ry < e[2]): m = minf(m, v.distance_to(e[0]) - e[1])
	for l: Array in ob.gc.get(b, []): for e: Array in l[1]: if not cima and ry < e[3] - .5 and e[1].has_point(v) and Geometry2D.is_point_in_polygon(v, e[0]): return -m
	return m
const ALTURA := 2.6      # a quantos metros do chão já se está em outro andar
## A face de baixo do viaduto que passa por cima deste ponto: a câmera de quem vai por baixo não entra nele.
func teto(x: float, z: float) -> float:
	var q := _qd(x, z); return q.teto(Vector2(x, z), ry) if q and q.sobe else INF
func chao(x: float, z: float) -> float:
	var q := _qd(x, z); if q == null: return ac.alt(x, z) + .05
	if q.vaos.size(): var y := q._tabuleiro(Vector2(x, z), ry); if y > -90.0: return y
	var a := _area(x, z, null)
	if a:
		var g := 0.0; for o: Vector2 in CANTOS: g += ALTO[mini(5, a.tipo(x + o.x, z + o.y))]
		return a.base + .02 + g * .25
	var h := 0.0; for o: Vector2 in [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3)]: h += Quadra.ALTO[tipo(x + o.x, z + o.y)]
	return q.H(x, z) + h * .25
const CANTOS := [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3)]
func solo(x: float, z: float) -> float:
	var q := _qd(x, z); if q == null: return ac.alt(x, z)
	var y := q._tabuleiro(Vector2(x, z), ry) if q.sobe else -99.0; return y if y > -90.0 else q.H(x, z)
## A quantos metros do chão está uma coisa que se vê naquele lugar: com isso a procura de rua acerta o andar.
func acima(o: Vector3) -> float: return maxf(0.0, o.y - ac.alt(o.x, o.z)) if o.y > .01 else 0.0
## A rua em que se está, no andar certo.
func rua_em(o: Vector3, raio: float) -> Array: return cid.de_kart(Vector2(o.x, o.z) + O, raio, ac.tapadas, acima(o))
## A altura da pista num ponto de uma rua.
func y_da_rua(t: int, v: Vector2) -> float:
	var r := ac.rua(t); var k := 0; var md := INF; for i in r.n: var d := r.C[i].distance_squared_to(v); if d < md: md = d; k = i
	return r.y[k]
func nivel_agua(x: float, z: float) -> float: return 0.0 if ac.areas.any(func(a): return a.dentro(Vector2(x, z))) else minf(Obra.nivel(ac.c.altura(x + ac.O.x, z + ac.O.y) - ac.base), Obra.nivel(ac.alt(x, z)))
# --- os bairros feitos à mão que ficam no caminho (scripts/enxerto.gd)
var enx: Array[Enxerto] = []
func _bairros() -> void:
	for a in ac.areas:
		var e := Enxerto.new(a, ob); add_child(e); enx.append(e); e.ligou.connect(func(_a): _luz_v = true); e.desligou.connect(func(_a): _luz_v = true); if a.longe(ab.inicio) < ob.rl: e.abre_ja()
	ab.cenas.clear()
var _ag := {}
func agua_perto(x: float, z: float) -> bool:
	var k := Vector2i(floori(x / 64.0), floori(z / 64.0)); var v = _ag.get(k)
	if v == null: v = ac.chao_em(Rect2(x - 110.0, z - 110.0, 220.0, 220.0)).any(func(e): return e[0] == "agua"); if _ag.size() > 400: _ag.clear()
	_ag[k] = v; return v

# ------------------------------------------------------------------ o kart solto
func anda(k: Kart, q: Vector3, dt: float) -> Vector3: ry = k.global_position.y; var r := _anda(k, q, dt); ry = -INF; return r
func _anda(k: Kart, q: Vector3, dt: float) -> Vector3:
	var meu: bool = k == c.eu
	if meu: _bat = maxf(0.0, _bat - dt); _freia_na_borda(k)
	elif _qd(q.x, q.z) == null: k.fora_piso = false; return Vector3(q.x, ac.alt(q.x, q.z) + .05, q.z)      # longe de quem joga, a rua ainda não subiu: segue pela rota
	if meu and _agua > 0.0: return _boia(k, q, dt)
	q = _encosta(k, q, meu)
	if not meu:
		if dist(q.x, q.z) < -.6 or tipo(q.x, q.z) == 5: desvira(k); return k.global_position
		k.fora_piso = tipo(q.x, q.z) == 2; return Vector3(q.x, chao(q.x, q.z), q.z)
	if dist(q.x, q.z) < -1.0: _volta_ao_bom(k); return k.global_position
	_ts += dt; var tp := tipo(q.x, q.z)
	if tp == 5 and not k.ar: _mergulha(k, q); return q
	if _ts > .45 and tp != 5 and dist(q.x, q.z) > 1.5: _ts = 0.0; _seguros.append([q, k.yaw]); if _seguros.size() > 5: _seguros.pop_front()
	k.fora_piso = tp == 2; k.contramao = 0.0; return Vector3(q.x, chao(q.x, q.z), q.z)
## Se a quadra da frente ainda não ficou pronta, o kart perde velocidade em vez de dar num muro que não se vê.
func _freia_na_borda(k: Kart) -> void:
	var f := k.frente(k.mov) * signf(k.vel + .001); var o := k.global_position; var v := absf(k.vel)
	for d: float in [14.0, 30.0, 52.0]:
		if d > 14.0 + v * 1.1: return
		if _qd(o.x + f.x * d, o.z + f.z * d) == null: k.vel = clampf(k.vel, -d * .5, d * .5); return
func poe(k: Kart, q: Vector3, a: float) -> void: ry = q.y if q.y > .01 else -INF; super(k, q, a); ry = -INF; k.idx = 20; k.s = 40.0; k.lat = 0.0
func na_rua(k: Kart, o: Vector3) -> void: _poe_na_rua(k, o)
## Procura da rua mais perto para a mais longe, até achar um ponto livre. Devolve se achou.
func _poe_na_rua(k: Kart, o: Vector3) -> bool:
	var e := Vector2(o.x, o.z); var fora := ac.tapadas.duplicate()
	for vez in 12:
		var q := cid.de_kart(e + O, 400.0, fora, acima(o)); if q.is_empty(): return false
		fora[q[0]] = true; var r := ac.rua(q[0]); var melhor := -1; var md := INF
		for i in r.n:
			var d := r.C[i].distance_squared_to(e); var w := r.C[i] + r.NR[i] * r.faixa(i); ry = r.y[i]
			if d < md and _qd(w.x, w.y) != null and dist(w.x, w.y) > 1.3: md = d; melhor = i
		ry = -INF; if melhor < 0: continue
		var w := r.C[melhor] + r.NR[melhor] * r.faixa(melhor); var u := r.D[melhor]; var a := atan2(-u.x, -u.y)
		if absf(wrapf(k.yaw - a, -PI, PI)) > PI * .5: a += PI; w = r.C[melhor] - (w - r.C[melhor])      # quem ia no outro sentido continua nele
		poe(k, Vector3(w.x, r.y[melhor] + .1, w.y), a); return true
	return false
## De volta ao último ponto bom que ainda existe: quem correu muito pode ter deixado a quadra dele para trás. Sem nenhum, a rua mais perto; sem rua, o ponto de partida.
func _volta_ao_bom(k: Kart) -> void:
	var foi := false
	for s: Array in _seguros:
		if foi: break
		ry = s[0].y; var da: bool = _qd(s[0].x, s[0].z) != null and dist(s[0].x, s[0].z) > 1.0 and tipo(s[0].x, s[0].z) != 5; ry = -INF; if da: poe(k, s[0], s[1]); foi = true
	if not foi and not _poe_na_rua(k, k.global_position): poe(k, Vector3(ab.inicio.x, ab.iy, ab.inicio.y), atan2(-ab.frente.x, -ab.frente.y))
	k.imune = 1.5; _agua = 0.0
func entrada(k: Kart) -> void:
	Jogo.chegou_a_pe = false; poe(k, Vector3(ab.inicio.x, ab.iy, ab.inicio.y), atan2(-ab.frente.x, -ab.frente.y))

# ------------------------------------------------------------------ o que há para fazer
func comeca(corrida: Node) -> void:
	c = corrida; feitas = int(guardado(p.id).entregas); passagem = Vector3.INF; _farol = _faz_farol(Color("#ffd21a")); _farol.visible = false
	for i in 3: _coleta.append(_faz_farol(Color("#35c8ff"))); _ents.append(Vector3.INF)
	_perto_coleta(Vector3(ab.inicio.x, 0, ab.inicio.y)); vivo.comeca(c); _monumentos(Vector3(ab.inicio.x, 0, ab.inicio.y)); sons = SonsCidade.new(self)
var sons: SonsCidade
## O narrador diz o nome do lugar na primeira vez e depois de um bom tempo longe dele; passar e voltar não vira ladainha.
var _ditos := {}
func diz_lugar(n: String, peso := 1) -> void: if _t > _ditos.get(n, -1.0) and Som.narra(n, peso, true): _ditos[n] = _t + 600.0
func passo(dt: float) -> void:
	_t += dt; var k: Kart = c.eu; var o := k.global_position; var ms := (1.6 if Jogo.movel() else 2.5) * clampf(get_process_delta_time() * 60.0, 1.0, 2.0)      # o quadro que demorou mais pode gastar mais, até o dobro
	ob.passo(o, k.frente(k.mov) * k.vel, dt, ms * (.5 if enx.any(func(e): return e.ocupado()) else 1.0)); for e in enx: e.passo(Vector2(o.x, o.z), ms)
	if _luz_v and p._luzes.size(): _luz_v = false; _refaz_luzes()
	if saindo: return
	vivo.passo(dt)
	if _agua > 0.0: return
	_cata(k, o); if vivo.racha.is_empty(): _entregas(k, o, dt)
	_lugares(o); _segue(o); _tr -= dt
	if _tr <= 0.0: _tr = .4; sons.passo(o, .4); _onde(o); _monumentos(o); _anota(o); if entrega.is_empty(): _perto_coleta(o)
	if not _portas and vivo.rotas.pronto: _portas = true; _liga_portas()
## Com o mapa dos caminhos pronto, a porta de lugar famoso que caiu numa rua sem ligação com o resto passa para a rua ligada mais perto dele.
var _portas := false
func _liga_portas() -> void:
	for q in p.J.marcos: q.porta = _ligado(q.porta + O, Vector2(q.x, q.z) + O) - O
## O ponto de rua a que se chega de kart. a: o ponto escolhido, em metros do mapa; de: de onde procurar outro, se aquele ficar numa ilha.
func _ligado(a: Vector2, de: Vector2) -> Vector2:
	var r := vivo.rotas as RotasCidade; var e := cid.de_kart(a, 12.0, ac.tapadas); if r == null or not r.pronto or e.is_empty() or r.liga(e[0]): return a
	var l := r._ligada(de); return l[2] if l.size() else a
## Em que rua e em que bairro se está. Bairro novo vale duas moedas e um carimbo.
var _ba_t := 0.0
func _onde(o: Vector3) -> void:
	var v := Vector2(o.x, o.z); var q := rua_em(o, 40.0); if q.is_empty(): q = cid.perto(v + O, 40.0, false)
	if q.is_empty(): return
	if cid.classe[q[0]] < Cidade.CORRE and cid.nome_de[q[0]]: rua = cid.rua(q[0])
	var b := cid.bairro(q[0]); var m := cid.municipio(q[0]); p.J.bairro = b if b != "" else m      # em poucas ruas o mapa não diz o bairro: a placa mostra a cidade
	if b == "" or b == bairro: _ba_t = 0.0
	else: _ba_t += .4; if _ba_t > 1.5: _ba_t = 0.0; bairro = b; _carimba(b, m)
func _carimba(b: String, mun: String) -> void:
	if mun == "" or not cid.daqui.has(b): c.hud.marco_depois(b, "Aqui já é outra cidade. Pode passear à vontade, mas este bairro não entra na conta."); return
	var g := guardado(p.id); if not g.get("bairros") is Dictionary: g["bairros"] = {}
	var novo: bool = not g.bairros.has(b); if novo: g.bairros[b] = 1; paga(2); Jogo.salva(); confere()
	c.hud.marco_depois(b, "%s. %s" % [mun, "Bairro novo! Você já conhece %d de %d." % [g.bairros.size(), BAIRROS] if novo else "Você já passou por aqui."])
	diz_lugar("bairro_" + Cidade.limpa(b).replace(" ", "_")); Som.radio_bairro(b, p.noite > .4)
## Um lugar famoso vale quando se chega à rua dele: a porta é o ponto de rua mais perto (CidadeAberta._pista). O meio do prédio pode ficar longe de qualquer rua.
func _lugares(o: Vector3) -> void:
	var g: Dictionary = guardado(p.id).lugares; var v := Vector2(o.x, o.z)
	for q in p.J.marcos:
		if c.vistos.has(q.nome) or (q.porta as Vector2).distance_to(v) > 24.0 and Vector2(q.x, q.z).distance_to(v) > 48.0: continue
		c.vistos[q.nome] = 1; c.hud.marco_depois(q.nome, q.texto); diz_lugar("lugar_" + String(q.id))
		if not g.has(q.nome): g[q.nome] = 1; paga(3); Jogo.salva(); confere()
		return
## As ruas e a água que o minimapa mostra: as que estão a até 760 metros. A lista nasce em outra linha de execução.
var meio_ruas := Vector2.INF; var ruas_mapa := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]; var agua_mapa: ArrayMesh; signal mudou_ruas
var _tar := -1; var _nova := []
func _junta(v: Vector2) -> void:
	var g := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]; var l2 := []; var tri := PackedVector2Array(); var cx := Rect2(v - Vector2.ONE * 760.0, Vector2.ONE * 1520.0)
	for t in cid.trechos_em(Rect2(cx.position + O, cx.size)):
		var cl := cid.classe[t]; if cl >= 10: continue
		var l := cid.linha(t); for i in l.size(): l[i] -= O
		l2.append([cid.rua(t), l]); var k := 0 if cl < 3 else 1 if cl < 8 else 2; for i in range(1, l.size()): g[k].append(l[i - 1]); g[k].append(l[i])
	for e: Array in ac.chao_em(cx): if e[0] == "agua": for i in Obra.triangula(e[1]): tri.append(e[1][i])
	_nova = [v, l2, g, tri]
func _mostra_ruas() -> void:
	meio_ruas = _nova[0]; nomes = _nova[1]; ruas_mapa = _nova[2]; agua_mapa = null
	if _nova[3].size(): var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _nova[3]; agua_mapa = ArrayMesh.new(); agua_mapa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_nova = []; mudou_ruas.emit()
## O que anda junto com quem joga: a lista de ruas por perto e os planos da água, que cobrem nove quilômetros.
func _segue(o: Vector3) -> void:
	if _tar >= 0:
		if WorkerThreadPool.is_task_completed(_tar): WorkerThreadPool.wait_for_task_completion(_tar); _tar = -1; _mostra_ruas()
	elif Vector2(o.x, o.z).distance_to(meio_ruas) > 180.0: _tar = WorkerThreadPool.add_task(_junta.bind(Vector2(o.x, o.z)), false, "ruas por perto")
	for a in p.planos: if absf(a.position.x - o.x) > 1200.0 or absf(a.position.z - o.z) > 1200.0: a.position.x = roundf(o.x / 400.0) * 400.0; a.position.z = roundf(o.z / 400.0) * 400.0
func _exit_tree() -> void:
	if _tar >= 0: WorkerThreadPool.wait_for_task_completion(_tar); _tar = -1
	if sons: sons.fecha()
	for id: String in _mon: if _mon[id] is bool: Jogo.larga_modelo("res://modelos/marcos/%s.glb" % id)
	if c and is_instance_valid(c.eu): _anota(c.eu.position); Jogo.salva()
## Guarda onde se parou, em metros do mapa, para a próxima vez começar dali.
func _anota(o: Vector3) -> void: ry = o.y; var da := _qd(o.x, o.z) != null and tipo(o.x, o.z) < 2; ry = -INF; if da: guardado(p.id)["onde"] = [snappedf(o.x + O.x, .1), snappedf(o.z + O.y, .1)]
## Os postes acesos são os das quadras de perto: a lista se refaz quando uma sobe ou desce, e cada luz continua no seu poste.
func _refaz_luzes() -> void:
	var l := PackedVector3Array(); for q: Quadra in ob.vivas.values(): l.append_array(PackedVector3Array(q.luzes))
	for a in ac.areas: if a.ligado: l.append_array(a.luzes)
	for i in p._dono.size(): if p._dono[i] >= 0: p._dono[i] = l.find(p._luzes[i].position)
	p._lamp = l
func _acha_rua(o: Vector2, ate := 16.0) -> String:
	var q := cid.de_kart(o + O, maxf(ate, 30.0), ac.tapadas); return cid.rua(q[0]) if q.size() and cid.nome_de[q[0]] else rua if rua != "" else bairro

# --- entregas: três fachos azuis por perto, sempre; o destino fica a um bom passeio dali
var _ents: Array[Vector3] = []
func ent(i: int) -> Vector3: return _ents[i]
## Um ponto de rua a certa distância: [lugar, trecho], ou vazio. viva: já erguida e livre. com_nome: a rua e o bairro têm nome, para se poder dizer aonde ir.
func ponto_de_rua(o: Vector2, de: float, ate: float, viva := false, com_nome := false) -> Array:
	for t in 60:
		var v := o + Vector2.from_angle(_rg.randf() * TAU) * _rg.randf_range(de, ate); var q := cid.de_kart(v + O, 70.0, ac.tapadas); if q.is_empty() or cid.classe[q[0]] > 7 or cid.marca[q[0]] & Cidade.PONTE or cid.sobe(q[0]): continue
		if com_nome and (cid.nome_de[q[0]] == 0 or cid.bairro(q[0]) == ""): continue
		if vivo.rotas and not (vivo.rotas as RotasCidade).liga(q[0]): continue
		var w: Vector2 = q[2] - O; var d := w.distance_to(o); if d < de or d > ate: continue
		if viva and (_qd(w.x, w.y) == null or dist(w.x, w.y) < 1.8 or tipo(w.x, w.y) != 0): continue
		return [w, q[0]]
	return []
func _perto_coleta(o: Vector3) -> void:
	_ords = [0, 1, 2]; var v := Vector2(o.x, o.z); var alcance := minf(ob.rp - 20.0, 230.0)
	for i in 3:
		var d := Vector2(_ents[i].x, _ents[i].z).distance_to(v) if _ents[i] != Vector3.INF else INF
		if d > alcance + 120.0: var q := ponto_de_rua(v, 45.0, alcance, true); _ents[i] = Vector3(q[0].x, chao(q[0].x, q[0].y), q[0].y) if q.size() else Vector3.INF
		_coleta[i].visible = _ents[i] != Vector3.INF and oferece(); if _coleta[i].visible: _poe_farol(_coleta[i], _ents[i])
## Há entregas para pegar? Não durante outra entrega, um racha ou o caminho até um destino marcado: passar por cima de um facho azul apagaria o destino.
func oferece() -> bool: return entrega.is_empty() and destino == Vector3.INF and vivo.racha.is_empty()
func _poe_farol(n: MeshInstance3D, q: Vector3) -> void: n.position = Vector3(q.x, solo(q.x, q.z) + 13.0, q.z); n.visible = true
func _apaga_farol() -> void:
	if destino == Vector3.INF: _farol.visible = false
	else: _poe_farol(_farol, destino)
func _entregas(k: Kart, o: Vector3, dt: float) -> void:
	if entrega.is_empty():
		if destino != Vector3.INF and Vector2(destino.x - o.x, destino.z - o.z).length() < 16.0 and absf(destino.y - o.y) < 5.0: Som.toca("item"); Som.narra("chegou", 1, true); c.avisa(k, "Você chegou!"); marca(Vector3.INF); _perto_coleta(o)
		if not oferece(): return
		for i in 3:
			var a := _ents[i]; if a == Vector3.INF or Vector2(a.x - o.x, a.z - o.z).length() > 3.4 or absf(a.y - o.y) > 3.0 or absf(k.vel) > 26.0: continue
			var q := ponto_de_rua(Vector2(a.x, a.z), 450.0, 1500.0, false, true); if q.is_empty(): continue
			destino = Vector3(q[0].x, ac.alt(q[0].x, q[0].y), q[0].y); var d := a.distance_to(destino); restam = d * 2.4 / 13.0 + 20.0; entrega = {"de": i, "para": q[1], "que": FRETES[_rg.randi() % FRETES.size()], "tot": restam, "certo": false}; _ents[i] = Vector3.INF; _poe_farol(_farol, destino); for f in _coleta: f.visible = false
			Som.toca("item"); Som.narra("entrega", 1, true); c.hud.marco("Entrega!", "Leve %s até %s, em %s." % [entrega.que, _artigo(cid.rua(q[1])), cid.bairro(q[1])]); break
		return
	restam -= dt; var dd := Vector2(destino.x - o.x, destino.z - o.z).length()
	if not entrega.certo and vivo.gps.size() and vivo._gps_alvo == destino: entrega.certo = true; var gasto: float = entrega.tot - restam; entrega.tot = Rotas.comp(vivo.gps) / 14.0 + 16.0; restam = entrega.tot - gasto      # com o caminho achado, o prazo passa a ser o dele
	if dd < 3.8 and absf(destino.y - o.y) < 4.0:
		feitas += 1; guardado(p.id).entregas = feitas; paga(8); k.moedas += 8; Som.toca("vitoria"); Som.narra("entregue", 1, true); c.efe.estoura("chegada", o + Vector3.UP); k.impulso(1.2, 1.3); c.hud.marco("Entregue!", "Sobraram %d segundos. Você ganhou 8 moedas." % int(restam)); Conquistas.soma("entregas"); Jogo.salva(); confere(); _acaba(o)
	elif restam <= 0.0: Som.toca("clique", .6); Som.narra("atrasou", 1, true); c.hud.marco("Chegou tarde", "Já esfriou. Pegue outra entrega num facho azul."); _acaba(o)
func _acaba(o: Vector3) -> void: entrega = {}; destino = Vector3.INF; _apaga_farol(); _perto_coleta(o)
## Um destino escolhido no mapa: a linha dourada leva até lá. q.y: a altura acima do chão, para quem marcou um viaduto. Vector3.INF apaga.
func marca(q: Vector3) -> void:
	if not entrega.is_empty() or not vivo.racha.is_empty(): return
	destino = q; if q != Vector3.INF: destino.y = ac.alt(q.x, q.z) + q.y
	_apaga_farol(); for f in _coleta: f.visible = f.visible and oferece()
func confere() -> void:
	var g := guardado(p.id); Conquistas.marca("bairros_cidade", g.bairros.size() if g.has("bairros") else 0); Conquistas.marca("lugares_cidade", g.lugares.size()); if g.has("tudo") or contas_daqui().any(func(q): return q[1] < q[2]): return
	g["tudo"] = 1; paga(200); c.hud.marco("A cidade é sua!", "Você conheceu o Recife e Olinda inteiros e ganhou 200 moedas."); Jogo.salva()

# --- moedas: uma fila de cinco em algumas ruas de cada quadra; a que foi pega volta depois de um tempo
var _fm := {}; var _pegas := {}; var _mm_moeda: Mesh; var _luz_v := false
func _chegou(k: Vector2i, q: Quadra) -> void:
	_luz_v = true
	var l := []; var rg := RandomNumberGenerator.new(); rg.seed = hash(k + Vector2i((O / LD).round()))
	if _mm_moeda == null: _mm_moeda = Visual.malha("item_moeda")
	for r: Acervo.Rua in q.ruas:
		if r.cl > 7 or r.L < 30.0 or l.size() >= 10 or rg.randf() > .55: continue
		var i := rg.randi_range(3, r.n - 9); var lat := rg.randf_range(-.4, .4) * r.hw[i]
		for j in 5: var v := r.C[i + j] + r.NR[i + j] * lat; var cima: bool = r.ponte[i + j] > 1; if q.R.has_point(v) and (cima or (_solta(v) if ac.area_em(v) else q.tipo_em(v.x, v.y) == 0)): l.append(Vector3(v.x, (r.y[i + j] if cima else q.piso(v.x, v.y)) + .15, v.y))
	if l.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _mm_moeda; mm.instance_count = l.size(); var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 120.0; add_child(o); var e := []
	for i in l.size(): var ch := Vector3i((l[i] * 2.0).round()); var t := float(_pegas.get(ch, 0.0)); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * .4) if t < _t else Basis.from_scale(Vector3.ZERO), l[i])); e.append({"i": i, "p": l[i], "t": t, "c": ch})
	_fm[k] = [o, e]
## Dentro de um bairro feito à mão, moeda só no meio livre da rua.
func _solta(v: Vector2) -> bool:
	for a in ac.areas: if a.cx.has_point(v): return a.tipo(v.x, v.y) == 0 and a.dist(v.x, v.y) > 1.3
	return false
func _saiu(k: Vector2i) -> void: _luz_v = true; var f = _fm.get(k); if f: f[0].queue_free(); _fm.erase(k)
func _cata(k: Kart, o: Vector3) -> void:
	var ce := Canteiro.celula(o.x, o.z)
	for x in range(ce.x - 1, ce.x + 2): for z in range(ce.y - 1, ce.y + 2):
		var f = _fm.get(Vector2i(x, z)); if f == null: continue
		for q: Dictionary in f[1]:
			var d := Vector2(q.p.x - o.x, q.p.z - o.z).length_squared(); if d > 1600.0 or q.t > _t: continue
			if q.t > 0.0: q.t = 0.0
			f[0].multimesh.set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, _t * 3.0 + q.i), q.p))
			if d < 1.9 and absf(q.p.y - o.y) < 2.4: q.t = _t + 120.0; _pegas[q.c] = q.t; f[0].multimesh.set_instance_transform(q.i, Transform3D(Basis.from_scale(Vector3.ZERO), q.p)); k.moedas += 1; Som.toca("moeda", 1.0, -8.0); c.efe.estoura("moeda", q.p + Vector3.UP * .4); k.ferve(.018); Conquistas.soma("moedas"); if k.moedas % 5 == 0: paga(1)

# --- os monumentos modelados um a um: abertos numa linha à parte quando se chega perto
var _mon := {}
static func ve() -> float: return [420.0, 560.0, 800.0, 1100.0][int(Jogo.cfg.qualidade)] * (1.0 if Jogo.avancado() else .7)
func _monumentos(o: Vector3) -> void:
	var v := Vector2(o.x, o.z); var lim := ve()
	for m in ac.marcos:
		if ac.de_area.has(m.id): continue
		var d := m.c.distance_to(v) - m.raio; var cam := "res://modelos/marcos/%s.glb" % m.id; var e = _mon.get(m.id)
		if d < lim and e == null:
			if ab.marcos.get(m.id): _poe_marco(m, ab.marcos[m.id])      # veio pronto da tela de carga
			else: _mon[m.id] = true; Jogo.pede_modelo(cam)
		elif e is bool and ResourceLoader.load_threaded_get_status(cam) == ResourceLoader.THREAD_LOAD_LOADED: _poe_marco(m, ResourceLoader.load_threaded_get(cam)); return
		elif e is Node3D and d > lim + 200.0: e.queue_free(); _mon.erase(m.id)
	ab.marcos.clear()
func _poe_marco(m: Obra.Marco, cena: PackedScene) -> void: var n: Node3D = cena.instantiate(); n.name = "marco_" + m.id; n.position = Vector3(m.c.x, m.y, m.c.y); add_child(n); Visual.veste(n); _mon[m.id] = n
