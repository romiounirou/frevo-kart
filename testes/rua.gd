extends Node3D
## Ergue ruas de verdade do mapa e confere o resultado, sem tela:  godot --headless res://testes/rua.tscn -- --lote=6 --semente=1   ou   --nome="Rua do Futuro" [--bairro=Graças]
## Fotos (com desenhista):  … -- --nome="Rua do Futuro" --s=0,120,300:2:30 --saida=/pasta      cada foto: metros[:lado[:altura[:giro[:inclinação]]]]
## Com --viadutos o sorteio é entre as ruas que sobem num viaduto e as que passam embaixo ou ao lado de um.
var a := {}; var falhas := []
## Um erro de script numa linha de trabalho não derruba nada, só deixa a casa sem parede: aqui ele conta como falha.
class Ouvido extends Logger:
	var erros := []
	func _log_error(_f: String, arquivo: String, linha: int, codigo: String, _r: String, _e: bool, tipo: int, _b: Array[ScriptBacktrace]) -> void: if tipo == Logger.ERROR_TYPE_SCRIPT: erros.append("%s:%d %s" % [arquivo, linha, codigo])
var ouvido := Ouvido.new()
func _ready() -> void:
	OS.add_logger(ouvido); a = Jogo.args; var c := Cidade.eu(); var l := []
	if a.has("nome"):
		var r := c.acha(String(a.nome) + " " + String(a.get("bairro", "")), 3); print("achou: ", r); l.append(r[0].t)
	elif a.has("nomes"):
		for q in String(a.nomes).split(";"): var r := c.acha(q, 1); print("achou: ", r); if r.size(): l.append(r[0].t)
	elif a.has("t"): l.append(int(a.t))
	else:
		var rg := RandomNumberGenerator.new(); rg.seed = int(a.get("semente", "1"))
		var altos := c.que_sobem().filter(func(t: int) -> bool: return c.corre(t) and not c.tocos.has(t) and Array(c.perfil(t)[1]).max() > 3.5) if a.has("viadutos") else []; altos.sort()
		while l.size() < int(a.get("lote", "4")):
			var t := rg.randi() % c.de.size()
			if altos.size():
				t = altos[rg.randi() % altos.size()]
				if l.size() % 2: var me := c.meio(t); var em := Array(c.trechos_em(Rect2(me, Vector2.ZERO).grow(90.0))).filter(func(x: int) -> bool: return c.corre(x) and not c.sobe(x)); if em.size(): t = em[rg.randi() % em.size()]
			if c.corre(t) and (c.nome_de[t] or altos.size()): l.append(t)
	for t: int in l: await _uma(c, t)
	if ouvido.erros.size(): falhas.append("%d erros de script: %s" % [ouvido.erros.size(), ouvido.erros[0]])
	if tot[2]: print("viadutos em %d das %d ruas: %d m de pista em cima deles e %d m embaixo" % [tot[2], l.size(), tot[0], tot[1]])
	print("RUA: ", "PASSOU" if falhas.is_empty() else "FALHOU " + str(falhas)); Jogo.sai()
func _uma(c: Cidade, t: int) -> void:
	var t0 := Time.get_ticks_msec(); var v := Tracado.new(c).acha(t); var nm := c.rua(t) + ", " + c.bairro(t)
	if v.is_empty(): falhas.append("sem volta: " + nm); return
	var q: Dictionary = v[mini(int(a.get("volta", "0")), v.size() - 1)]; var t1 := Time.get_ticks_msec(); var i := 0
	for x in q.arcos: if c.corre(x >> 1) and c.nome_de[x >> 1] == c.nome_de[t]: i = c.nome_de[t]
	if i == 0: i = c.nome_de[q.arcos[0] >> 1]
	var rec := {"arcos": q.arcos, "nome": i, "titulo": c.nomes[i], "bairro": c.bairro(t), "semente": 1, "voltas": 2}; if a.has("iguais"): _iguais(rec, nm); return
	Jogo.obra = null; var mem := OS.get_static_memory_usage(); var o := Obra.comeca(rec); Jogo.obra = o; var qd := 0
	while not o.pronto and o.erro == "": await get_tree().process_frame; qd += 1
	o.espera(); var t2 := Time.get_ticks_msec(); if o.erro != "": falhas.append(nm + ": " + o.erro); return
	while not o.entrega(8.0): qd += 1
	var t3 := Time.get_ticks_msec(); print("   memória: a rua ocupa %.0f MB" % ((OS.get_static_memory_usage() - mem) / 1048576.0)); var cen := o.cenario(); var fam := {}; var tri := 0; var sup := 0
	for m: MeshInstance3D in cen.find_children("*", "MeshInstance3D", true, false):
		var k := String(m.name).split("_")[0]; var n := 0
		for s in m.mesh.get_surface_count(): n += m.mesh.surface_get_array_index_len(s) / 3; sup += 1
		tri += n; var f: Array = fam.get_or_add(k, [0, 0]); f[0] += n; f[1] += 1
	print("%s: volta %d m (pedida %d) em %d ms, obra em %d ms, entrega em %d ms (%d partes, %d superfícies, %d mil triângulos)" % [nm, int(o.L), int(q.m), t1 - t0, t2 - t1, t3 - t2, cen.get_child_count(), sup, tri / 1000])
	print("   tempos ", o.tempos, "  casas ", o.casas.size(), " longe ", o.longe.size(), " árvores e postes ", o.inst.size(), " gente ", o.publico.size(), " placas ", o.placas.size(), " pontes ", o.pontes.size(), " trânsito ", o.vida.transito.size(), " ladeiras ", o.rampas.map(func(r): return "%d a %d m: %d%%" % [r[0] * 2, r[1] * 2, r[2]])); var s := ""
	for k: String in fam: s += "%s %dk/%d  " % [k, fam[k][0] / 1000, fam[k][1]]
	print("   ", s); _confere(o, nm); _marcos(o, cen, nm); _altos(o, cen, nm)
	cen.free(); if not a.has("s"): return
	RenderingServer.render_loop_enabled = false; var p: Pista = load("res://cenas/pista_rua.tscn").instantiate(); add_child(p); var cam := Camera3D.new(); cam.far = 5000; cam.fov = 72; add_child(cam); cam.make_current(); RenderingServer.render_loop_enabled = true; var nf := 0
	var pontos := String(a.s).split(",")
	if a.s == "ladeiras": pontos = o.rampas.map(func(r): return "%.0f:0:2.2:0:-1" % fposmod(r[0] * 2.0 - 41.0, o.L))      # de frente para cada par de placas de ladeira
	if a.s == "marcos":      # uma foto de cada monumento, de onde ele aparece inteiro
		pontos = []; for m: Dictionary in o.J.marcos:
			var c0 := Vector2(m.x, m.z); var melhor := 0; var nota := INF; var alto := 12.0; for w in o.marcos: if w.nome == m.nome: alto = w.alto
			for h in o.n: var z := absf(o.C[h].distance_to(c0) - clampf(alto * 1.9, 26.0, 75.0)) + (40.0 if o.C[h].distance_to(c0) > 90.0 else 0.0) + 25.0 * (1.0 - absf(o.D[h].dot((c0 - o.C[h]).normalized()))); if z < nota and _ve(o, o.C[h], c0, m.nome): nota = z; melhor = h
			var d := c0 - o.C[melhor]; var g := rad_to_deg(o.D[melhor].angle_to(d)); var sobe: float = alto * .42 - 2.0
			pontos.append("%.0f:0:2.4:%.0f:%.0f" % [melhor * o.J.passo, g, rad_to_deg(atan2(sobe, d.length()))])
	for w in pontos:
		var e := w.split(":"); var u := float(e[0]); var f := func(j: int, pd: float) -> float: return float(e[j]) if e.size() > j and e[j] != "" else pd
		cam.global_transform = p.base_em(fposmod(u, p.L), f.call(1, 0.0)); cam.global_position.y += f.call(2, 2.4); cam.global_rotation = Vector3(deg_to_rad(f.call(4, -4.0)), cam.global_rotation.y - deg_to_rad(f.call(3, 0.0)), 0)
		for j in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%02d_%02d.jpg" % [a.saida, _vez, nf], .9); nf += 1
		print("  foto ", nf, " s=", w, " ", p.rua(fposmod(u, p.L)), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " chamadas=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	p.queue_free(); cam.queue_free(); await get_tree().process_frame; _vez += 1
var _vez := 0
## --iguais: a mesma rua como no computador e como no celular, com as tarefas acabando em ordem sorteada. Em rede, tudo o que a corrida usa tem de sair idêntico.
func _iguais(rec: Dictionary, nm: String) -> void:
	var js := []; Obra.baralho = true
	for k in 3: var r := rec.duplicate(); r["longe"] = [700.0, 420.0, 700.0][k]; var o := Obra.comeca(r); o.espera(); js.append(o.J); if o.erro != "": falhas.append(nm + ": " + o.erro); return
	Obra.baralho = false; var dif := []
	for k: String in js[0]: for j in [1, 2]: if hash(js[0][k]) != hash(js[j][k]) and not (j == 1 and k in LONGE): dif.append("%s (%s)" % [k, ["", "celular", "ordem"][j]])
	print("%s: %s" % [nm, "idêntica nos três" if dif.is_empty() else "DIFERENTE em " + ", ".join(dif)]); if dif.size(): falhas.append(nm + ": " + ", ".join(dif))
const LONGE := ["agua"]      # só paisagem: no celular, a água que fica a mais de 420 m não entra, e por lá só passa lancha
func _ve(o: Obra, a: Vector2, b: Vector2, nome: String) -> bool:
	var q := o.raio(a, (b - a).normalized(), a.distance_to(b)); return q[1] < 0 or o.casas[q[1]].tipo == 9 and o.marcos[o.casas[q[1]].marco].nome == nome
## Os monumentos: quais entraram, quanto cada um recuou e se alguma parede ou telhado baixo deles ficou por cima da rua.
func _marcos(o: Obra, cen: Node3D, nm: String) -> void:
	for m in o.marcos:
		var no := cen.get_node_or_null("marco_" + m.id); if no == null: print("   marco %s (%s): não entrou, a %.0f m" % [m.id, m.nome, m.d]); continue
		var ruim := 0; var toca := {}
		for x: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var f := x.mesh.get_faces(); var tr := Transform3D.IDENTITY; var n: Node = x
			while n != no: tr = (n as Node3D).transform * tr; n = n.get_parent()
			tr = no.transform * tr
			for i in range(0, f.size(), 3):
				var t := [tr * f[i], tr * f[i + 1], tr * f[i + 2]]; var q := o.perto(Vector2(t[0].x, t[0].z)); if q.x > 60.0: continue
				for j in 3:
					var a: Vector3 = t[j]; var b: Vector3 = t[(j + 1) % 3]; var k := clampi(ceili(Vector2(a.x - b.x, a.z - b.z).length() / .8), 1, 200)
					for w in k: var p := a.lerp(b, float(w) / k); var v := o.perto(Vector2(p.x, p.z)); var h := p.y - o.yt[int(v.y)]; if v.x < o.hw[int(v.y)] - .05 and h > .25 and h < 4.6: ruim += 1; toca[String(x.name)] = toca.get(String(x.name), 0) + 1
		print("   marco %s (%s): a %.0f m do eixo, recuou %.1f m, assenta em %.1f (terreno %.1f)%s" % [m.id, m.nome, m.d, m.foi, m.y, o.c.altura(m.c.x + o.O.x, m.c.y + o.O.y) - o.base, "  NA RUA: %d %s" % [ruim, toca] if ruim else ""])
		if ruim: falhas.append("%s: %s por cima da rua" % [nm, m.id])
## Os viadutos: quanto da pista vai em cima deles, quanto passa embaixo, e se alguma parede, viga, mureta ou pilar ficou no caminho de quem corre.
var tot := [0, 0, 0]      # metros em cima, metros embaixo, ruas com viaduto por perto
func _altos(o: Obra, cen: Node3D, nm: String) -> void:
	if o.elev == null: return
	var sobe := 0; var emb := 0; var mais := 0.0; var folga := INF; var meus := {}; for x in o.arco: meus[x >> 1] = true
	var ts := []; var tb := []      # onde, para as fotos
	for i in o.n:
		if o.alto(i): sobe += 2; mais = maxf(mais, o.yt[i] - o.alt(o.C[i].x, o.C[i].y)); if ts.is_empty() or ts[-1][1] < i - 1: ts.append([i, i])
		if o.alto(i): ts[-1][1] = i
		for e: Array in o._alto_em(o.C[i]):
			var w := Geometry2D.get_closest_point_to_segment(o.C[i], e[0], e[1]); if e[5] < 2 or meus.has(e[6]) or w.distance_to(o.C[i]) > e[4]: continue
			var y: float = lerpf(e[2], e[3], w.distance_to(e[0]) / maxf((e[0] as Vector2).distance_to(e[1]), .01)) - o.yt[i]; if y < 1.0: continue
			emb += 2; folga = minf(folga, y - Viaduto.GROSSO); if tb.is_empty() or tb[-1] < i - 6: tb.append(i)
			tb[-1] = i; break
	if a.has("onde"): print("   em cima: ", ts.map(func(x): return "%d-%d" % [x[0] * 2, x[1] * 2]), "  embaixo: ", tb.map(func(x): return x * 2))
	var ruim := 0; var vi := {}
	for x: MeshInstance3D in cen.find_children("viaduto*", "MeshInstance3D", true, false):
		var f := x.mesh.get_faces()
		for i in range(0, f.size(), 3):
			for j in 3:
				var p0 := f[i + j]; var p1 := f[i + (j + 1) % 3]; var k := clampi(ceili(Vector2(p0.x - p1.x, p0.z - p1.z).length() / 1.5), 1, 60)
				for w in k:
					var p := p0.lerp(p1, float(w) / k); var v := o.perto(Vector2(p.x, p.z)); var q := int(v.y); if v.x > o.hw[q] + Obra.CALC - .45: continue
					var h := p.y - o.yt[q]; if h < .24 or h > (4.2 if v.x < o.hw[q] else 3.3) or o.aberta and (q < 2 or q > o.n - 3): continue
					ruim += 1; if not vi.has(q / 4) and vi.size() < 8: vi[q / 4] = "%d m (lado %.1f de %.1f, altura %.1f)" % [q * 2, o.lado(Vector2(p.x, p.z), q), o.hw[q], h]
	tot[0] += sobe; tot[1] += emb; tot[2] += 1
	print("   viadutos: %d vizinhos, %d ao longe; %d m da pista em cima (até %.1f m do chão), %d m embaixo (vão livre %.1f m)%s" % [o.altas.size(), o.altas_longe.size(), sobe, mais, emb, folga, "   NO CAMINHO: %d pontos %s" % [ruim, vi.values()] if ruim else ""])
	if ruim: falhas.append("%s: %d pontos de viaduto no caminho" % [nm, ruim])
## O que tem de ser verdade em toda rua erguida.
func _confere(o: Obra, nm: String) -> void:
	var ruim := []; var dentro := 0; var solto := 0; var nan := 0; var avesso := 0
	for k in o.casas + o.longe: if k.tipo != 9 and Geometry2D.is_polygon_clockwise(k.p): avesso += 1
	if avesso: ruim.append("%d casas do avesso" % avesso)
	var alem := func(p: Vector2, i: int) -> bool: return o.aberta and (i == 0 or i == o.n - 1) and (p - o.C[i]).dot(o.D[i]) * (1.0 if i else -1.0) > -.3      # a rua sem saída acaba na parede da última casa, atrás da barreira
	for k in o.casas:
		for i in k.p.size():
			for f: float in [0.0, .5]:
				var p := k.p[i].lerp(k.p[(i + 1) % k.p.size()], f); var q := o.perto(p); if q.x < o.hw[int(q.y)] + .6 and not alem.call(p, int(q.y)): dentro += 1; if dentro < 6: print("   casa a %.1f m do eixo, meia largura %.1f, aos %d m de %d, tipo %d, ponto %s" % [q.x, o.hw[int(q.y)], int(q.y) * 2, o.n * 2, k.tipo, p])
	for e: Array in o.inst + o.publico.map(func(x): return ["gente", x[0], x[2], x[1]]):
		var q := o.perto(Vector2(e[1], e[2])); var i := int(q.y)
		if q.x < o.hw[i] + .35 and absf(float(e[3]) - o.yt[i]) < 4.0 and not alem.call(Vector2(e[1], e[2]), i): solto += 1; print("   na pista: ", e[0], " aos ", i * 2, " m, ", snappedf(float(e[3]) - o.yt[i], .1), " m acima")      # no viaduto que passa por cima há postes, e isso é certo
		if not is_finite(e[3]): nan += 1
	if dentro: ruim.append("%d pontos de casa dentro da pista" % dentro)
	if solto: ruim.append("%d coisas ou pessoas dentro da pista" % solto)
	if nan: ruim.append("%d alturas sem número" % nan)
	var g := 0.0; var mn := INF; var larg := INF; var onde := 0
	for i in o.n:
		var gi := absf(o.yt[i] - o.yt[o.vz(i - 1)]) / 2.0; if gi > g: g = gi; onde = i
		mn = minf(mn, o.yt[i]); larg = minf(larg, o.hw[i])
	if g > .25: ruim.append("rampa de %.0f%%" % (g * 100.0))
	if mn < .2: ruim.append("pista debaixo da água")
	for k: String in ["x", "y", "z", "hw", "par", "linha", "raio"]: if o.J[k].size() != o.n: ruim.append("J." + k)
	if larg < 3.9: ruim.append("rua estreita: %.1f" % larg)
	print("   rampa até %.0f%% aos %d m%s, meia largura mínima %.1f m, altura mínima %.1f m%s" % [g * 100.0, onde * 2, " (sobre a água)" if o.nap[onde] else "", larg, mn, "" if ruim.is_empty() else "   RUIM: " + str(ruim)])
	for r in ruim: falhas.append(nm + ": " + r)
