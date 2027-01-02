class_name VivoCidade extends MundoVivo
## Os conhecidos que passeiam e os rachas na cidade inteira. Os lugares saem do mapa das ruas em volta de quem joga, e não de um arquivo.
var _pc := Vector2.INF
func monta() -> void: V = {"rampas": [], "rodas": [], "barracas": [], "caminhos": [], "meia": 4.0, "larg": 2.0}; _r.randomize()
func comeca(corrida: Node) -> void:
	c = corrida; rotas = RotasCidade.new(m); var mc := m as MundoCidade; _colhe(mc.ab.inicio)
	for k: Kart in c.karts: if k != c.eu: gente.append({"k": k, "rota": PackedVector2Array(), "i": 0, "preso": 0.0, "espera": 0.0, "desvio": 0.0, "pede": false, "total": 0.0})
	for n in gente: _aparece(n, 25.0, 110.0)
## Os pontos de rua por perto, de nove em nove metros.
func _colhe(o: Vector2) -> void:
	var mc := m as MundoCidade; _pc = o; _pontos = PackedVector2Array(); var r := mc.ob.rp
	for t in mc.cid.trechos_em(Rect2(o + mc.O - Vector2.ONE * r, Vector2.ONE * r * 2.0)):
		if mc.cid.classe[t] > 7 or mc.cid.marca[t] & Cidade.PONTE: continue
		var q := mc.ac.rua(t)
		for i in range(2, q.n - 2, 5): var v := q.C[i] + q.NR[i] * q.faixa(i); if q.ponte[i] == 0 and v.distance_to(o) < r - 15.0 and mc._qd(v.x, v.y) and mc.dist(v.x, v.y) > 1.8: _pontos.append(v)
func altura(_x: float, _z: float) -> float: return 0.0
func ladeira(k: Kart) -> float:
	var mc := m as MundoCidade; var o := k.global_position; var f := k.frente(k.yaw); var era := mc.ry; mc.ry = o.y; var r := clampf((mc.solo(o.x + f.x * 1.6, o.z + f.z * 1.6) - mc.solo(o.x - f.x * 1.6, o.z - f.z * 1.6)) / 3.2, -.4, .4); mc.ry = era; return r
func _aparece(n: Dictionary, de := 90.0, ate := 190.0) -> void: if _pontos.size(): var r := (m as MundoCidade).ob.rp; super(n, minf(de, r * .5), minf(ate, r - 20.0))
func _novo_rumo(n: Dictionary) -> void:
	if n.pede: return
	var mc := m as MundoCidade; var k: Kart = n.k; var e: Vector3 = c.eu.global_position; var q := mc.ponto_de_rua(Vector2(e.x, e.z), 20.0, 420.0); if q.is_empty(): n.espera = 2.0; return
	n.pede = true; rotas.pede(k.global_position, Vector3(q[0].x, 0, q[0].y), _recebe.bind(n), k.frente(k.yaw))
func _procura() -> void:
	var o: Vector3 = c.eu.global_position; _tent += 1; var q := (m as MundoCidade).ponto_de_rua(Vector2(o.x, o.z), 300.0, 700.0)
	if q.size(): racha.alvo = Vector3(q[0].x, 0, q[0].y); rotas.pede(o, racha.alvo, _achou)
	else: racha = {}; c.avisa(c.eu, "Agora não dá")
func passo(dt: float) -> void:
	var o: Vector3 = c.eu.global_position; var v := Vector2(o.x, o.z); if v.distance_to(_pc) > 70.0: _colhe(v)
	super(dt)
