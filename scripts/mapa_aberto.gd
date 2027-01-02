class_name MapaAberto extends TelaMapa
## O mapa do Recife e de Olinda inteiros, aberto na pausa ou direto com a tecla M. Um toque em qualquer rua marca o destino, e a linha dourada leva até lá;
## um toque numa estrela já visitada oferece a viagem direta.
var c: Node; var m: MundoCidade; var _g := {}
func _init(corrida: Node) -> void: c = corrida; m = c.pista.mundo as MundoCidade
func _ready() -> void: super(); fora = m.ac.tapadas; _g = Mundo.guardado(m.p.id); var o: Vector3 = c.eu.global_position; centra(Vector2(o.x, o.z) + m.O)
func _process(d: float) -> void:
	if Input.is_action_just_pressed("mapa") and _qf != Engine.get_process_frames(): accept_event(); fechou.emit(); return
	super(d)
func _livre() -> bool: return m.vivo.racha.is_empty() and m.entrega.is_empty() and m._agua <= 0.0
func _visitou(k: String) -> bool: return k != "" and _g.lugares.has(m.cid.marcos[k].nome)
func botoes() -> Array:
	var l := super(); if ponto != Vector2.INF: l.append(["Marcar destino", _livre(), _marca])
	elif m.destino != Vector3.INF and m.entrega.is_empty(): l.append(["Tirar destino", _livre(), func(): m.marca(Vector3.INF); Som.toca("clique")])
	if _visitou(sel): l.append(["Ir até lá", _livre(), _viaja])
	return l
func dica() -> String:
	if not _livre(): return "Termine a entrega ou o racha para marcar outro destino."
	if ponto == Vector2.INF: return "Toque numa rua para marcar o destino. As estrelas que você já visitou também servem de viagem."
	return "Passe por lá uma vez para poder viajar direto pelo mapa." if sel != "" and not _visitou(sel) else ""
## O destino fica sempre numa rua a que se chega de kart: a porta do lugar famoso, ou o ponto tocado.
func _marca() -> void:
	var q := m.cid.de_kart(ponto, 420.0, fora); var v: Vector2 = m._ligado(q[2], ponto) if q.size() else ponto
	var r := m.cid.de_kart(v, 12.0, fora) if sel == "" else []; var alto := m.cid.altura_em(r[0], v) if r.size() else 0.0      # quem toca num viaduto quer chegar em cima dele
	for e: Dictionary in m.p.J.marcos: if sel != "" and e.id == sel: v = e.porta + m.O
	v -= m.O; m.marca(Vector3(v.x, alto, v.y)); Som.toca("turbo", 1.0, -6.0); fechou.emit()
func _viaja() -> void: Jogo.lugar = ponto; Som.toca("turbo", 1.0, -6.0); fechou.emit(); Jogo.ir_corrida()
func _em(v: Vector2) -> Vector2: return mp.na_tela(v + m.O)
func por_cima() -> void:
	var li := PackedVector2Array(); for v in m.vivo.resta_gps(): li.append(v + m.O)
	mp.caminho = li
	for e: Array in mp._estrelas: if _visitou(e[0]): var q := mp.na_tela(e[1]) + Vector2(10, -10); Des.disco(ov, q, 7.5, Des.TINTA); Des.disco(ov, q, 5.8, Des.VERDE)
	if m.oferece(): for i in 3: if m.ent(i) != Vector3.INF: _ponto(_em(Vector2(m.ent(i).x, m.ent(i).z)), 6.5, Color("#35c8ff"))
	if m.destino != Vector3.INF: _ponto(_em(Vector2(m.destino.x, m.destino.z)), 9.0 + sin(_t * 6.0) * 1.5, Des.OURO)
	for n in m.vivo.gente: var o3: Vector3 = n.k.global_position; Des.rosto(ov, n.k.id, Rect2(_em(Vector2(o3.x, o3.z)) - Vector2(15, 13), Vector2(30, 26)))
	var e: Kart = c.eu; var me := _em(Vector2(e.global_position.x, e.global_position.z)); Des.disco(ov, me, 19.0 + sin(_t * 5.0) * 3.0, Color(1, 1, 1, .28))
	for g: Array in [[1.35, Color.WHITE], [1.0, Des.VERM]]: for w: Array in [[Vector2(0, -15), Vector2(11, 11), Vector2(0, 5)], [Vector2(0, -15), Vector2(0, 5), Vector2(-11, 11)]]: Des.tri(ov, PackedVector2Array([me + (w[0] * g[0]).rotated(-e.yaw), me + (w[1] * g[0]).rotated(-e.yaw), me + (w[2] * g[0]).rotated(-e.yaw)]), g[1])
func topo(x: float, y: float, w: float) -> float:
	var pc := "%d%%" % Mundo.porcento(m.p.id); Des.letreiro(ov, Vector2(x, y), pc, 50, Color.WHITE, Des.AZUL); Des.texto(ov, Des.g(), Vector2(x + 18 + Des.larg(Des.t(), pc, 50), y - 4), "da cidade", 22, Color.WHITE, {ow = 7}); y += 48.0; var cs := [Des.VERDE, Des.OURO, Color("#35c8ff"), Des.VERM]; var i := 0
	for q in Mundo.contas(m.p.id):
		var f := float(q[1]) / float(q[2]); _ponto(Vector2(x + 8, y - 7), 6.5, cs[i]); Des.texto(ov, Des.g(), Vector2(x + 26, y), q[0], 20, Color.WHITE, {ow = 6}); Des.texto(ov, Des.g(), Vector2(x + w, y), "%d de %d" % [q[1], q[2]], 20, Des.OURO if f >= 1.0 else Color.WHITE, {al = 2, ow = 6})
		ov.draw_rect(Rect2(x + 26, y + 8, w - 26, 7), Color(1, 1, 1, .16)); ov.draw_rect(Rect2(x + 26, y + 8, (w - 26) * f, 7), cs[i]); y += 43.0; i += 1
	return y
