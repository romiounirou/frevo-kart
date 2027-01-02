extends Node
## Ergue as quadras da cidade aberta em volta de um lugar e mede: tempo de cada uma, triângulos, e se as vizinhas se encontram sem degrau.
## Confere também se um prédio que passa por várias quadras é sólido e tem o mesmo contorno em todas, se o mar segue depois do fim dos dados, se as pontes existem de longe, se a água fica plana e abaixo da margem, se as paredes olham para fora e se as listas de materiais e de peças estão completas.
## godot --headless res://testes/quadras.tscn -- --em="rua da aurora" --r=230 --longe=700
func _ready() -> void:
	var c := Cidade.eu(); var em: String = Jogo.args.get("em", "rua da aurora"); var r := float(Jogo.args.get("r", "230")); var lg := float(Jogo.args.get("longe", "700")); var P := _lugar(c, em); print("lugar: ", em, " ", P)
	Fachadas.prepara_letras(); for q in "0123456789%": Fachadas.letra(q)
	var t0 := Time.get_ticks_msec(); var base := INF
	for x in range(-1400, 1401, 40): for z in range(-1400, 1401, 40): base = minf(base, c.altura(P.x + x, P.y + z))
	var ac := Acervo.new(c, P.round(), base - .9); var perto := []; var longe := []; var n := ceili(lg / Quadra.LADO) + 1
	for x in range(-n, n + 1): for z in range(-n, n + 1):
		var k := Vector2i(x, z); var d := (Vector2(k) + Vector2(.5, .5)).length() * Quadra.LADO
		if d < r + Quadra.LADO * .5: perto.append(Quadra.new(ac, k))
		elif d < lg: longe.append(Quadra.new(ac, k))
	print("quadras: ", perto.size(), " perto, ", longe.size(), " longe; preparo ", Time.get_ticks_msec() - t0, " ms")
	if Jogo.args.has("uma"): for q in perto: if q.k == Vector2i.ZERO: q.ergue(); print("uma: ", q.tris, " triângulos"); get_tree().quit(); return
	t0 = Time.get_ticks_msec(); _todos(perto, func(q): q.ergue()); var t1 := Time.get_ticks_msec(); _todos(longe, func(q): q.de_longe()); var t2 := Time.get_ticks_msec(); var tr := [0, 0]; var ms := [0.0, 0.0]; var pior := [0, 0]
	for e: Array in [[perto, 0], [longe, 1]]:
		for q: Quadra in e[0]: tr[e[1]] += q.tris; ms[e[1]] += q.gasto; pior[e[1]] = maxi(pior[e[1]], q.gasto)
	print("perto: %d ms de relógio, %.0f ms de um núcleo por quadra (pior %d), %d mil triângulos por quadra" % [t1 - t0, ms[0] / perto.size(), pior[0], tr[0] / perto.size() / 1000]); print("longe: %d ms de relógio, %.0f ms por quadra (pior %d), %.1f mil triângulos por quadra" % [t2 - t1, ms[1] / maxi(1, longe.size()), pior[1], tr[1] / 1000.0 / maxi(1, longe.size())])
	print("ruas lidas: ", ac._r.size(), ", quadras do mapa: ", ac._t.size()); var tp := {}
	for q: Quadra in perto: for k in q.tempos: tp[k] = tp.get(k, 0) + q.tempos[k]
	print("etapas (ms por quadra): ", tp.keys().map(func(k): return "%s %.1f" % [k, float(tp[k]) / perto.size()])); _degraus(perto); _solidos(perto); _listas(perto + longe); _passeios(perto); _mar(c); _pontes(c, ac); _agua(perto, ac); _avesso(perto, ac)
	print("QUADRAS: ", "PASSOU" if ruins == 0 else "FALHOU (%d)" % ruins); get_tree().quit(ruins)
var ruins := 0
func ok(b: bool, q: String) -> void: print(("  ok     " if b else "  FALHOU ") + q); if not b: ruins += 1
## Um prédio que entra em outra quadra tem de prender o kart também lá, e com o mesmo contorno: nenhuma sabe quando a outra vai subir.
func _solidos(l: Array) -> void:
	var g := {}; var maior := 0.0; var n := 0; var falta := []
	for q: Quadra in l:
		var d := {}; for v: Array in q.bc.values(): for e: Array in v: if e[2]: d[hash(e[0])] = e[0]      # só o que é alto: carro parado é de uma quadra só
		g[q.k] = d
	for k: Vector2i in g:
		for h: int in g[k]:
			var p: PackedVector2Array = g[k][h]; var cx := Obra.caixa(p); maior = maxf(maior, maxf(cx.size.x, cx.size.y)); var a := Canteiro.celula(cx.position.x, cx.position.y); var b := Canteiro.celula(cx.end.x, cx.end.y); if a == b: continue
			for x in range(a.x, b.x + 1): for z in range(a.y, b.y + 1):
				var k2 := Vector2i(x, z); if k2 == k or not g.has(k2): continue
				var ar := 0.0; for w in Geometry2D.intersect_polygons(p, Obra.ret(Rect2(Vector2(k2) * Quadra.LADO, Vector2.ONE * Quadra.LADO))): ar += absf(Obra.area(w))
				if ar < .5: continue
				n += 1; if not g[k2].has(h): falta.append([k, k2, cx.get_center().round(), snappedf(ar, .1)])
	ok(falta.is_empty(), "%d prédios em mais de uma quadra (o maior tem %d m), todos sólidos e iguais nas duas" % [n, int(maior)] if falta.is_empty() else "%d de %d prédios somem ou mudam na quadra vizinha: %s" % [falta.size(), n, falta.slice(0, 4)])
## Toda parede olha para fora, também nas casas aparadas para a rua passar. Com o contorno ao contrário a da frente some, vê-se a casa por dentro e a caixa d'água parece solta no ar.
func _avesso(l: Array, ac: Acervo) -> void:
	var n := 0; var ruim := []
	for q: Quadra in l:
		var z := Quadra.new(ac, q.k); z._le(); z._niveis(); z._junta_casas()
		for o in z.minhas: if o.tipo != 9: n += 1; if Geometry2D.is_polygon_clockwise(o.p): ruim.append(o.c.round())
	ok(ruim.is_empty(), "%d casas com as paredes para fora" % n if ruim.is_empty() else "%d de %d casas do avesso: %s" % [ruim.size(), n, ruim.slice(0, 4)])
## Nenhum material e nenhuma peça fora das listas que a tela de carga lê antes.
func _listas(l: Array) -> void:
	var f := {}; var usa := {}
	for q: Quadra in l:
		for m: Array in q.malhas: for s: String in m[2]: usa[s] = 1; if not s in Quadra.MATERIAIS: f[s] = 1
		for s: String in q.instancias: usa[s] = 1; if not s in Quadra.PECAS: f[s] = 1
	ok(f.is_empty(), "%d materiais e peças usados aqui, todos nas listas" % usa.size() if f.is_empty() else "fora das listas: %s" % [f.keys()])
	for n: String in Quadra.MATERIAIS: if not ResourceLoader.exists("res://materiais/%s.tres" % n): ok(false, "não existe o material " + n)
	for n: String in Quadra.PECAS: if not ResourceLoader.exists("res://modelos/obj_%s.glb" % n): ok(false, "não existe a peça " + n)
	_aquece()
## Na Alta e na Ultra, o que se abre antes da saída tem de ser tudo o que o material usa. aquece() descobre pelo arquivo; aqui se confere perguntando ao material (no jogo não pode: ver Impasses do motor, no CLAUDE.md).
func _aquece() -> void:
	var q0: int = Jogo.cfg.qualidade; Jogo.cfg.qualidade = 3; var f := {}; var quantas := 0
	for n: String in Quadra.MATERIAIS:
		if not ResourceLoader.exists("res://materiais/%s.tres" % n): continue
		var l := Visual.aquece(n); var tem := {}; var m: Material = l[0]; var t := []; for x in l.slice(1): tem[x.resource_path] = true
		if m is StandardMaterial3D: for k in ["albedo_texture", "normal_texture", "roughness_texture"]: t.append(m.get(k))
		elif m is ShaderMaterial and m.shader: for u in m.shader.get_shader_uniform_list(): t.append(m.get_shader_parameter(u.name))
		for x in t:
			if not x is Texture2D or not x.resource_path.begins_with("res://texturas/"): continue
			var a := "res://texturas/hd/" + String(x.resource_path).get_file().get_basename() + ".webp"; if ResourceLoader.exists(a): quantas += 1; if not tem.has(a): f[a] = n
	Jogo.cfg.qualidade = q0; ok(f.is_empty() and (quantas > 0 or OS.has_feature("template")), "as %d texturas grandes abrem antes da saída%s" % [quantas, "" if f.is_empty() else ": faltou " + str(f)])
## Onde os dados acabam, a leste, o mar continua: da orla de Boa Viagem se vê água até o horizonte.
func _mar(c: Cidade) -> void:
	var b := c.meio(c.acha("avenida boa viagem", 1)[0].t); var ac := Acervo.new(c, Vector2.ZERO); var q := Vector2i((b / c.tam).floor()); var x := c.costa(q.y) + 1; while c.tem_quadra(Vector2i(x, q.y)): x += 1
	var d := ac._quadra(Vector2i(x, q.y)); ok(d.chao.any(func(e): return e[0] == "agua"), "a %d m da orla, sem dados, ainda é mar" % int((x + .5) * c.tam - b.x)); var o := -40; while c.tem_quadra(Vector2i(o, q.y)): o -= 1
	ok(ac._quadra(Vector2i(o, q.y)).chao.is_empty(), "do lado da terra, não")
## A terra está acima da água em toda a margem, e lago não tem ladeira: onde ele é largo, a superfície sai plana, mesmo ao lado de rua em aterro ou de monumento.
func _agua(l: Array, ac: Acervo) -> void:
	var menor := INF; var onde := Vector2.ZERO; var tot := 0; var torto := 0.0; var ot := Vector2.ZERO; var nt := 0; var ni := 0
	for q: Quadra in l:
		for e: Array in ac.chao_em(q.R):
			if e[0] != "agua": continue
			var p: PackedVector2Array = e[1]
			for i in p.size():
				var a := p[i]; var b := p[(i + 1) % p.size()]; var n := ceili(a.distance_to(b) / 4.0)
				for j in n:
					var u := a.lerp(b, float(j) / n); if not q.R.has_point(u): continue
					var d := q.H(u.x, u.y) - q.agua_em(u.x, u.y); tot += 1
					if d < menor: menor = d; onde = u
			for x in 12: for z in 12:
				var v := q.R.position + Vector2(x, z) * 8.0; if [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)].any(func(o): return not Geometry2D.is_point_in_polygon(v + o, p)): continue
				var g := Vector2(q.agua_em(v.x + 9.0, v.y) - q.agua_em(v.x - 9.0, v.y), q.agua_em(v.x, v.y + 9.0) - q.agua_em(v.x, v.y - 9.0)).length() / 18.0; nt += 1; ni += int(g > .02)
				if g > torto: torto = g; ot = v
	var vira := [0, 0]      # o muro da margem tem uma face só: virado para a terra, some para quem está do outro lado
	for q: Quadra in l:
		var ag := ac.chao_em(q.R.grow(6.0)).filter(func(e): return e[0] == "agua"); var o := q.meio_3d()
		for e: Array in q.malhas:
			for s in e[2].size():
				if e[2][s] != "cais": continue
				var ar: Array = e[1].surface_get_arrays(s); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
				for i in range(0, ix.size(), 3):
					var a := v[ix[i]]; var b := v[ix[i + 1]]; var d := v[ix[i + 2]]; var m := (a + b + d) / 3.0 + o; var n := (d - a).cross(b - a).normalized() * .6
					var f := [1.0, -1.0].map(func(k): return ag.any(func(w): return Geometry2D.is_point_in_polygon(Vector2(m.x + n.x * k, m.z + n.z * k), w[1]))); if f[0] != f[1]: vira[0 if f[0] else 1] += 1
	if vira[0] + vira[1]: ok(vira[1] == 0, "%d faces de muro viradas para a água, %d para a terra" % vira)
	if tot: ok(menor > .2, "%d pontos de margem; onde a terra chega mais perto da água ainda sobram %.2f m, em %s" % [tot, menor, (onde + ac.O).round()])
	if nt: ok(ni <= nt / 10, "%d pontos de água larga, %d com mais de 2%% de inclinação; a maior é de %.1f%%, em %s" % [nt, ni, torto * 100.0, (ot + ac.O).round()])      # entre dois lagos de níveis diferentes corre uma corredeira curta
## Ninguém passeia por dentro da pista: o caminho da calçada atravessa uma rua, mas não corre ao longo dela. Na orla, o calçadão é calçada, e não rua.
func _passeios(l: Array) -> void:
	var pior := 0; var onde := Vector2.ZERO; var tot := 0
	for q: Quadra in l:
		for w: Array in q.calcadas:
			var s := 0; tot += w[0].size()
			for v: Vector2 in w[0]:
				var r := q.na_rua(v, -.6)
				s = s + 1 if r.size() and q.c.classe[r[0]] < 10 else 0
				if s > pior: pior = s; onde = v
	ok(pior <= 12, "%d pontos de calçada; o trecho mais comprido dentro de uma rua tem %d m, em %s" % [tot, pior * 2, onde])
## De longe a ponte já aparece, com o tabuleiro no lugar.
func _pontes(c: Cidade, ac: Acervo) -> void:
	for nm: String in ["ponte mauricio de nassau", "ponte princesa isabel", "ponte do limoeiro"]:
		var l := c.acha(nm, 1); if l.is_empty(): ok(false, "não achei a " + nm); continue
		var t := -1; var w := c.meio(l[0].t); var md := INF
		for i in c.trechos_em(Rect2(w - Vector2.ONE * 200.0, Vector2.ONE * 400.0)): if c.marca[i] & Cidade.PONTE and c.classe[i] < 8 and c.meio(i).distance_to(w) < md: md = c.meio(i).distance_to(w); t = i
		if t < 0: ok(false, nm + " não tem tabuleiro no mapa"); continue
		var m := c.meio(t) - ac.O; var q := Quadra.new(ac, Canteiro.celula(m.x, m.y), false); q.de_longe(); ok(q.malhas.any(func(e): return "asfalto_rua" in e[2]), nm + " aparece de longe")
func _lugar(c: Cidade, em: String) -> Vector2:
	if "," in em: var v := em.split(","); return Vector2(float(v[0]), float(v[1]))
	var l := c.acha(em); if l.is_empty(): return Vector2.ZERO
	return c.meio(l[0].t)
var _l := []; var _i := 0; var _m := Mutex.new()
func _todos(l: Array, f: Callable) -> void:
	_l = l; _i = 0; var ts: Array[Thread] = []; for k in maxi(1, OS.get_processor_count() - 1): var t := Thread.new(); t.start(_vai.bind(f)); ts.append(t)
	for t in ts: t.wait_to_finish()
func _vai(f: Callable) -> void:
	while true:
		_m.lock(); var i := _i; _i += 1; _m.unlock(); if i >= _l.size(): return
		var t := Time.get_ticks_msec(); f.call(_l[i]); _l[i].gasto = Time.get_ticks_msec() - t
## Na divisa de duas quadras o chão tem de estar na mesma altura, venha ele de uma ou da outra.
func _degraus(l: Array) -> void:
	var g := {}; for q: Quadra in l: g[q.k] = q
	var pior := 0.0; var onde := Vector2.ZERO; var tot := 0
	for q: Quadra in l:
		for v: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var o: Quadra = g.get(q.k + v); if o == null: continue
			for i in 97:
				var p := q.R.position + Vector2(q.R.size.x * v.x, q.R.size.y * v.y) + Vector2(v.y, v.x) * i; var d := absf(q.H(p.x, p.y) - o.H(p.x, p.y)); tot += 1
				if d > pior: pior = d; onde = p
	ok(pior < .01, "divisas: %d pontos, pior degrau %.3f m em %s" % [tot, pior, onde])
