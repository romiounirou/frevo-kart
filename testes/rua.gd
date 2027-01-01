extends Node3D
## Ergue ruas de verdade do mapa e confere o resultado, sem tela:  godot --headless res://testes/rua.tscn -- --lote=6 --semente=1   ou   --nome="Rua do Futuro" [--bairro=Graças]
## Fotos (com desenhista):  … -- --nome="Rua do Futuro" --s=0,120,300:2:30 --saida=/pasta      cada foto: metros[:lado[:altura[:giro[:inclinação]]]]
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
		while l.size() < int(a.get("lote", "4")):
			var t := rg.randi() % c.de.size(); if c.corre(t) and c.nome_de[t]: l.append(t)
	for t: int in l: await _uma(c, t)
	if ouvido.erros.size(): falhas.append("%d erros de script: %s" % [ouvido.erros.size(), ouvido.erros[0]])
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
	for m: MeshInstance3D in cen.get_children():
		var k := String(m.name).split("_")[0]; var n := 0
		for s in m.mesh.get_surface_count(): n += m.mesh.surface_get_array_index_len(s) / 3; sup += 1
		tri += n; var f: Array = fam.get_or_add(k, [0, 0]); f[0] += n; f[1] += 1
	print("%s: volta %d m (pedida %d) em %d ms, obra em %d ms, entrega em %d ms (%d partes, %d superfícies, %d mil triângulos)" % [nm, int(o.L), int(q.m), t1 - t0, t2 - t1, t3 - t2, cen.get_child_count(), sup, tri / 1000])
	print("   tempos ", o.tempos, "  casas ", o.casas.size(), " longe ", o.longe.size(), " árvores e postes ", o.inst.size(), " gente ", o.publico.size(), " placas ", o.placas.size(), " pontes ", o.pontes.size(), " trânsito ", o.vida.transito.size()); var s := ""
	for k: String in fam: s += "%s %dk/%d  " % [k, fam[k][0] / 1000, fam[k][1]]
	print("   ", s); _confere(o, nm)
	cen.free(); if not a.has("s"): return
	RenderingServer.render_loop_enabled = false; var p: Pista = load("res://cenas/pista_rua.tscn").instantiate(); add_child(p); var cam := Camera3D.new(); cam.far = 5000; cam.fov = 72; add_child(cam); cam.make_current(); RenderingServer.render_loop_enabled = true; var nf := 0
	for w in String(a.s).split(","):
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
## O que tem de ser verdade em toda rua erguida.
func _confere(o: Obra, nm: String) -> void:
	var ruim := []; var dentro := 0; var solto := 0; var nan := 0
	for k in o.casas:
		for i in k.p.size():
			for f: float in [0.0, .5]:
				var p := k.p[i].lerp(k.p[(i + 1) % k.p.size()], f); var q := o.perto(p); if q.x < o.hw[int(q.y)] + .6: dentro += 1
	for e: Array in o.inst + o.publico.map(func(x): return ["gente", x[0], x[2], x[1]]):
		var q := o.perto(Vector2(e[1], e[2])); var i := int(q.y)
		if q.x < o.hw[i] + .35: solto += 1
		if not is_finite(e[3]): nan += 1
	if dentro: ruim.append("%d pontos de casa dentro da pista" % dentro)
	if solto: ruim.append("%d coisas ou pessoas dentro da pista" % solto)
	if nan: ruim.append("%d alturas sem número" % nan)
	var g := 0.0; var mn := INF; var larg := INF
	for i in o.n: g = maxf(g, absf(o.yt[i] - o.yt[i - 1]) / 2.0); mn = minf(mn, o.yt[i]); larg = minf(larg, o.hw[i])
	if g > .22: ruim.append("rampa de %.0f%%" % (g * 100.0))
	if mn < .2: ruim.append("pista debaixo da água")
	for k: String in ["x", "y", "z", "hw", "par", "linha", "raio"]: if o.J[k].size() != o.n: ruim.append("J." + k)
	if larg < 3.9: ruim.append("rua estreita: %.1f" % larg)
	print("   rampa até %.0f%%, meia largura mínima %.1f m, altura mínima %.1f m%s" % [g * 100.0, larg, mn, "" if ruim.is_empty() else "   RUIM: " + str(ruim)])
	for r in ruim: falhas.append(nm + ": " + r)
