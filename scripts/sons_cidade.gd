class_name SonsCidade extends RefCounted
## O som do lugar na cidade aberta. O que está sempre ali: mar perto da praia, água no cais, sapo no mangue, passarinho nas árvores de dia, grilo de noite, carros nas avenidas, feira na porta dos mercados, torcida nos estádios.
## E o que se ouve de vez em quando: sino na porta da igreja, navio no porto, avião perto do aeroporto, metrô perto das estações, cachorro e galo nas ruas de casa, coruja no escuro.
## Os volumes de cada lugar se medem no mapa, em outra linha de execução; Som.ambiente() os leva até lá devagar.
const FEIRAS := [[-8.06329, -34.88861], [-8.03683, -34.89224], [-8.05240, -34.90868], [-8.00043, -34.92257], [-8.13657, -34.93594], [-8.05213, -34.92103], [-8.00892, -34.87417], [-8.07279, -34.94586], [-8.04682, -34.87655]]
const DE_FEIRA := ["mercado_sao_jose", "ribeira", "eufrasio"]
const ESTADIOS := [[-8.06301, -34.90360], [-8.04053, -34.89630], [-8.02681, -34.89185]]
const METRO := [[-8.06841, -34.88370], [-8.07732, -34.90643], [-8.07730, -34.91346], [-8.08583, -34.93686], [-8.09053, -34.95664], [-8.09119, -34.96464], [-8.09052, -34.90762], [-8.10963, -34.90909], [-8.13417, -34.91467]]
const AEROPORTO := [-8.12571, -34.92435]
const IGREJAS := ["se", "carmo", "sao_pedro", "misericordia", "sao_bento", "sao_sebastiao", "convento", "amparo", "graca", "conceicao", "madre_de_deus", "santo_antonio", "capela_jaqueira", "saude", "matriz_casa_forte", "dores", "iputinga", "igrejinha", "capunga", "pedro_clerigos", "carmo_recife", "penha", "convento_santo_antonio"]
const PERTO := 180.0
var m: MundoCidade; var mistura := {}; var _feiras := PackedVector2Array(); var _estadios := PackedVector2Array(); var _metro := PackedVector2Array(); var _ar := Vector2.ZERO; var _porto := Vector2.ZERO; var _igr := []
var _t := 0.0; var _sino := {}; var _vez := {}; var _r := RandomNumberGenerator.new()
func _init(mu: MundoCidade) -> void:
	m = mu; var c := m.cid; _r.randomize(); _feiras = _pontos(FEIRAS); _estadios = _pontos(ESTADIOS); _metro = _pontos(METRO); _ar = _pontos([AEROPORTO])[0]; _porto = _lugar("zero")
	for n: String in DE_FEIRA: if c.marcos.has(n): _feiras.append(_lugar(n))
	for n: String in IGREJAS: if c.marcos.has(n): _igr.append([n, _lugar(n)])
	for n: String in ["navio", "aviao", "trem", "latido", "galo", "coruja"]: _vez[n] = _r.randf_range(12.0, 30.0)
func _lugar(n: String) -> Vector2: return Vector2(m.cid.marcos[n].x, m.cid.marcos[n].z) - m.O
func _pontos(l: Array) -> PackedVector2Array:
	var s := PackedVector2Array(); for q: Array in l: s.append(m.cid.local(q[1], q[0]) - m.O)
	return s
static func _ao(v: Vector2, l: PackedVector2Array, raio: float) -> float:
	var d := raio; for q in l: d = minf(d, v.distance_to(q))
	return 1.0 - d / raio

# ---------------------------------------------------------------- o que o mapa diz do lugar: água, praia, mangue e verde
var _tar := -1; var _novo := {}; var _onde := Vector2.INF; var _mapa := {"mar": 0.0, "rio": 0.0, "mangue": 0.0, "verde": 0.0}; var _agua := {}
## Distância de um ponto ao contorno de um chão; zero do lado de dentro.
static func _ate(v: Vector2, e: Array) -> float:
	var p: PackedVector2Array = e[1]; if e[2].has_point(v) and Geometry2D.is_point_in_polygon(v, p): return 0.0
	var d := INF; for i in p.size(): d = minf(d, Geometry2D.get_closest_point_to_segment(v, p[i - 1], p[i]).distance_squared_to(v))
	return sqrt(d)
## Em outra linha de execução. Mar é a água que segue para leste sem encontrar terra, numa frente larga; o resto é rio, canal ou bacia. Atrás de um quebra-mar, as ondas chegam fracas.
func _mede(v: Vector2) -> void:
	var q := {"mar": 0.0, "rio": 0.0, "mangue": 0.0, "verde": 0.0}; var d := {"agua": PERTO, "mangue": PERTO, "verde": PERTO, "praca": PERTO}
	for e: Array in m.ac.chao_em(Rect2(v - Vector2.ONE * PERTO, Vector2.ONE * PERTO * 2.0)):
		var n: String = "verde" if e[0] == "cemiterio" else e[0]; if d.has(n) and d[n] > 0.0: d[n] = minf(d[n], _ate(v, e))
	q.mangue = 1.0 - d.mangue / PERTO; q.verde = clampf(maxf(1.0 - d.verde / 90.0, .5 - d.praca / 120.0), 0.0, 1.0); q.rio = clampf(1.0 - d.agua / 110.0, 0.0, 1.0)
	for k in 13:
		var x := k * 45.0; if not _e_agua(v + Vector2(x, 0)): continue
		var n := 0; for w: Vector2 in [Vector2(260, 0), Vector2(520, 0), Vector2(900, 0), Vector2(1300, 0), Vector2(1700, 0), Vector2(260, 400), Vector2(260, -400), Vector2(700, 600), Vector2(700, -600)]: n += int(_e_agua(v + Vector2(x, 0) + w))
		if n > 7: q.mar = (1.0 - x / 600.0) * (.3 if _molhe(v + Vector2(x, 0)) else 1.0); q.rio *= .25 if q.mar > .4 else 1.0
		break
	_novo = q
func _molhe(v: Vector2) -> bool:
	for i in 50: if not _e_agua(v + Vector2(15.0 + i * 14.0, 0)): return true
	return false
## As quadras do mapa a leste, só a água delas. Onde os dados já acabaram, é o Atlântico.
func _e_agua(v: Vector2) -> bool:
	var g := v + m.O; var k := Vector2i((g / m.cid.tam).floor())
	if not _agua.has(k):
		if _agua.size() > 120: _agua.clear()
		_agua[k] = m.cid.chao(k).filter(func(e): return e[0] == "agua") if m.cid.tem_quadra(k) else null
	if _agua[k] == null: return true
	for e: Array in _agua[k]: if Geometry2D.is_point_in_polygon(g, e[1]): return true
	return false
func fecha() -> void: if _tar >= 0: WorkerThreadPool.wait_for_task_completion(_tar); _tar = -1

# ---------------------------------------------------------------- a cada instante
func passo(o: Vector3, dt: float) -> void:
	_t += dt; var v := Vector2(o.x, o.z)
	if _tar >= 0:
		if WorkerThreadPool.is_task_completed(_tar): WorkerThreadPool.wait_for_task_completion(_tar); _tar = -1; _mapa = _novo
	elif v.distance_to(_onde) > 30.0: _onde = v; _tar = WorkerThreadPool.add_task(_mede.bind(v), false, "som do lugar")
	var noite := smoothstep(.25, .7, m.p.noite); var dia := 1.0 - noite; var av := .0
	var q := m.cid.de_kart(v + m.O, 30.0, m.ac.tapadas); if q.size(): av = [1.0, 1.0, .95, .8, .55, .4, .3][mini(6, m.cid.classe[q[0]])]
	mistura = {"mar": pow(_mapa.mar, 1.2), "rio": _mapa.rio * .55 * (1.0 - _mapa.mar), "mangue": pow(_mapa.mangue, 1.5) * lerpf(.35, 1.0, noite), "aves": maxf(.10, _mapa.verde * .85) * dia, "grilos": maxf(.45, _mapa.verde) * noite, "rua": av * lerpf(.42, .16, noite), "feira": pow(_ao(v, _feiras, 150.0), 1.2) * dia, "torcida": pow(_ao(v, _estadios, 420.0), 1.3) * .9}
	Som.ambiente(mistura); _de_vez(o, v, noite)
func _vai(n: String, de: float, ate: float) -> bool:
	if _t < _vez[n]: return false
	_vez[n] = _t + _r.randf_range(de, ate); return true
func _em_volta(o: Vector3, de: float, ate: float, alto := 2.0) -> Vector3: var a := Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(de, ate); return o + Vector3(a.x, alto, a.y)
func _de_vez(o: Vector3, v: Vector2, noite: float) -> void:
	for e: Array in _igr:
		if v.distance_to(e[1]) < 95.0 and _t > _sino.get(e[0], -1.0): _sino[e[0]] = _t + 200.0; Som.la(m, "sino", Vector3(e[1].x, o.y + 16.0, e[1].y), 0.0, 300.0, _r.randf_range(.92, 1.08)); break
	var dp := v.distance_to(_porto); if dp < 1500.0 and _vai("navio", 70.0, 170.0): Som.la(m, "navio", Vector3(_porto.x + 260.0, o.y + 8.0, _porto.y) if dp > 300.0 else _em_volta(o, 120.0, 160.0, 8.0), -3.0 if dp < 700.0 else -9.0, 1700.0)
	var da := v.distance_to(_ar); if da < 3200.0 and _vai("aviao", 55.0, 130.0): Som.la(m, "aviao", o + Vector3(0, 90, 0), lerpf(0.0, -13.0, da / 3200.0), 900.0, _r.randf_range(.94, 1.05))
	for q in _metro: if v.distance_to(q) < 240.0 and _vai("trem", 32.0, 75.0): Som.la(m, "trem", Vector3(q.x, o.y + 5.0, q.y), 0.0, 420.0)
	if _mapa.mar < .3 and _vai("latido", 18.0, 50.0): Som.la(m, "latido", _em_volta(o, 18.0, 45.0), -7.0, 90.0, _r.randf_range(.8, 1.25))
	if m.p.hora == "manha" and _vai("galo", 35.0, 90.0): Som.la(m, "galo", _em_volta(o, 30.0, 60.0), -8.0, 130.0, _r.randf_range(.9, 1.05))
	if noite > .5 and _mapa.verde > .3 and _vai("coruja", 25.0, 70.0): Som.la(m, "coruja", _em_volta(o, 15.0, 35.0, 7.0), -4.0, 120.0, _r.randf_range(.92, 1.06))
