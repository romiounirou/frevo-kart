extends Node
## Mede o peso de uma pista em cada qualidade: chamadas de desenho, triângulos, tempo de quadro e o custo de cada efeito.
## godot res://testes/desempenho.tscn -- --ver=olinda [--q=1] [--onde=1200] [--partes] [--grupos]
func _espera(n: int) -> void:
	for i in n: await RenderingServer.frame_post_draw
func _mede(nome: String) -> Dictionary:
	var v := get_tree().root; var id := v.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(id, true); await _espera(3)
	var g := 0.0; var c := 0.0; var n := 3; var t0 := Time.get_ticks_usec()
	for i in n: await RenderingServer.frame_post_draw; g += RenderingServer.viewport_get_measured_render_time_gpu(id); c += RenderingServer.viewport_get_measured_render_time_cpu(id)
	var q := (Time.get_ticks_usec() - t0) / 1000.0 / n; var I := func(t, k): return v.get_render_info(t, k)
	var r := {"quadro": q, "vis_ch": I.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), "vis_tri": I.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), "som_ch": I.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), "som_tri": I.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)}
	print("%-26s quadro %7.0f ms | desenho %4d chamadas %7.2f M tri | sombra %4d chamadas %7.2f M tri | cpu %.2f ms" % [nome, q, r.vis_ch, r.vis_tri / 1e6, r.som_ch, r.som_tri / 1e6, c / n]); return r
## --passo: meio minuto de corrida de verdade, com cada parte do passo no relógio. O número que vale é o último: milésimos de script para cada segundo de jogo.
## Como no celular: --movel usa 60 passos por segundo e 30 quadros. Roda sem tela: godot --headless res://testes/desempenho.tscn -- --passo --movel --toque --q=0 --ver=olinda
func _passo(c, seg := 30) -> void:
	var hz := Engine.physics_ticks_per_second; var dt := 1.0 / hz; var fps := 30 if Jogo.movel() else 60; var T := {}; var U := func(n: String, f: Callable): var a := Time.get_ticks_usec(); f.call(); T[n] = T.get(n, 0) + Time.get_ticks_usec() - a
	var vd: Node = c.pista.get_node_or_null("Povo/Vida"); var na := 0; c.set_process(true)      # tudo aqui roda dentro de um quadro só: nada se mistura com o laço do motor
	if vd: vd._espera()
	for k in c.karts: k.set("no_quadro", true)
	for i in seg * hz:
		if c.valendo: c.t += dt
		for k in c.karts: U.call("karts", k.passo.bind(dt, true))
		U.call("colisões", c._colisoes.bind(dt)); U.call("objetos", c._objetos.bind(dt)); U.call("armas", c._armas.bind(dt)); U.call("regras", c._regras.bind(dt)); U.call("classificação", c._classifica); U.call("bonecos", c._bonecos.bind(dt)); U.call("cenário vivo", c.viva.passo.bind(dt)); U.call("telas", c._telas.bind(dt)); na += c.armas.size()
		if i % (hz / fps) == 0:
			var q := 1.0 / fps; U.call("quadro: corrida", c._process.bind(q)); U.call("quadro: câmera", c.cam._process.bind(q)); U.call("quadro: painel", c.hud._process.bind(q)); U.call("quadro: pista", c.pista._process.bind(q))
			if vd: U.call("quadro: rua", vd._process.bind(q)); vd._espera()
	var ks := T.keys(); ks.sort_custom(func(x, y): return T[x] > T[y]); var tot := 0
	for k in ks: tot += T[k]; print("  %-18s %7.2f ms por segundo de jogo" % [k, T[k] / 1000.0 / seg])
	print("TOTAL %.1f ms de script por segundo de jogo (%d passos e %d quadros), %.1f armas na rua em média" % [tot / 1000.0 / seg, hz, fps, float(na) / (seg * hz)])
## Tempo de script por segundo de jogo: passo da corrida, painel e câmera (roda sem tela).
func _cpu(c) -> void:
	for i in 600: await get_tree().physics_frame
	var t0 := Time.get_ticks_usec()
	for i in 1200: c._physics_process(1.0 / 120.0)
	print("passo da corrida: %.2f ms" % ((Time.get_ticks_usec() - t0) / 1200.0 / 1000.0))
	var dt := 1.0 / 120.0      # quanto custa cada parte do passo
	for q in [["karts", func(): for k in c.karts: k.passo(dt, true)], ["  só a IA", func(): for k in c.karts: k._ia(dt)], ["  só a animação", func(): for k in c.karts: k._anima(dt, Vector3.FORWARD, 0.0, false)], ["colisões", func(): c._colisoes(dt)], ["objetos", func(): c._objetos(dt)], ["armas", func(): c._armas(dt)], ["regras", func(): c._regras(dt)], ["classificação", func(): c._classifica()], ["bonecos", func(): c._bonecos(dt)], ["telas", func(): c._telas(dt)]]:
		t0 = Time.get_ticks_usec(); for i in 400: q[1].call()
		print("  %-16s %.3f ms" % [q[0], (Time.get_ticks_usec() - t0) / 400.0 / 1000.0])
	var vd: Node = c.pista.get_node_or_null("Povo/Vida"); if vd: t0 = Time.get_ticks_usec(); for i in 300: vd._process(1.0 / 60.0); OS.delay_usec(1500); t0 += 1500
	if vd: print("vida _process: %.3f ms" % ((Time.get_ticks_usec() - t0) / 300.0 / 1000.0))
	t0 = Time.get_ticks_usec()
	for q in [[c.hud, "painel"], [c.cam, "câmera"], [c, "corrida"], [c.pista, "pista"], [c.karts[0], "kart (um)"]]:
		if q[0].has_method("_process"):
			t0 = Time.get_ticks_usec()
			for i in 300: q[0]._process(1.0 / 60.0)
			print("%s _process: %.3f ms" % [q[1], (Time.get_ticks_usec() - t0) / 300.0 / 1000.0])
		if q[0] != c and q[0].has_method("_physics_process"):
			t0 = Time.get_ticks_usec()
			for i in 300: q[0]._physics_process(1.0 / 120.0)
			print("%s _physics_process: %.3f ms" % [q[1], (Time.get_ticks_usec() - t0) / 300.0 / 1000.0])
	# quadro inteiro sem desenhar, com e sem cada peça da interface
	for q in [["quadro completo", []], ["sem o painel (_pn)", [c.hud._pn]], ["sem o minimapa", c.hud.find_children("*", "Control", true, false).filter(func(x): return x.get_script() != null and "minimapa" in x.get_script().resource_path)], ["sem os botões de toque", c.hud.find_children("*", "Control", true, false).filter(func(x): return x.get_script() != null and "toque" in x.get_script().resource_path)], ["sem interface", [c.hud]], ["sem Vida", [vd]]]:
		for x in q[1]: if x: x.visible = false; x.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame; await get_tree().process_frame; Engine.physics_ticks_per_second = 1; t0 = Time.get_ticks_usec()
		for i in 120: await get_tree().process_frame
		print("%-24s %.2f ms por quadro" % [q[0], (Time.get_ticks_usec() - t0) / 120.0 / 1000.0]); Engine.physics_ticks_per_second = 120
		for x in q[1]: if x: x.visible = true; x.process_mode = Node.PROCESS_MODE_INHERIT
	t0 = Time.get_ticks_usec(); c.hud._pn.queue_redraw(); await get_tree().process_frame; var P := {}
	for i in 60:
		await get_tree().process_frame
		for m in [Performance.TIME_PROCESS, Performance.TIME_PHYSICS_PROCESS]: P[m] = maxf(P.get(m, 0.0), Performance.get_monitor(m))
	print("motor: process %.2f ms, physics %.2f ms (pior quadro)" % [P[Performance.TIME_PROCESS] * 1000.0, P[Performance.TIME_PHYSICS_PROCESS] * 1000.0]); print("nós na cena: ", c.find_children("*", "", true, false).size())
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; if A.has("toque"): Jogo.args["toque"] = "1"
	for k in ["rua", "traco"]: if A.has(k): Jogo.args[k] = A[k]      # com --ver=rua, qual delas
	if A.has("movel"): Jogo.args["movel"] = "1"; Engine.physics_ticks_per_second = 60; seed(3)
	get_tree().change_scene_to_file("res://cenas/corrida.tscn"); var c = null
	while c == null or c.get("karts") == null or c.karts.size() < 8: await get_tree().process_frame; c = get_tree().current_scene
	c.set_process(false); while c.t < 4.0: c._physics_process(1.0 / 120.0); c.cam._process(1.0 / 120.0)
	var s0 := float(A.get("onde", 600)); var ord: Array = c.karts.duplicate(); ord.erase(c.eu); ord.insert(5, c.eu)
	for i in 8: ord[i].posiciona((c.pista.L if c.pista.fechado else 0.0) + s0 - i * 5.0, [0.0, 2.3, -2.2, 1.2, -1.4, 2.6, -2.6, .6][i]); ord[i].vel = 20.0
	c.cam.ini = true
	for i in 60: c._physics_process(1.0 / 120.0); c.cam._process(1.0 / 120.0)
	if Jogo._tela: Jogo._tela.visible = false
	if A.has("passo"): _passo(c); get_tree().quit(); return
	if A.has("cpu"): await _cpu(c); get_tree().quit(); return
	for i in 60: c.pista._process(1.0 / 30.0)      # os postes acendem aos poucos
	await _espera(4); c.process_mode = Node.PROCESS_MODE_DISABLED; await _mede("como está")
	if A.has("saida"): get_viewport().get_texture().get_image().save_jpg(A.saida, .9)
	if A.has("compara"):      # Média do celular na 1.3.1 contra a de agora, alternadas no mesmo processo para o ruído não decidir
		var e1: Environment = c.pista.ambiente; var s1: DirectionalLight3D = c.pista.sol; var v1 := get_tree().root; var x1: float = v1.scaling_3d_scale; var soma := [0.0, 0.0, 0.0]
		for i in 9:
			var k := i % 3; e1.glow_enabled = k == 0; s1.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if k == 0 else DirectionalLight3D.SHADOW_ORTHOGONAL; s1.directional_shadow_max_distance = [80.0, 60.0, 45.0][k]; v1.scaling_3d_scale = x1 * [720.0 / 660.0, 1.0, .9][k]
			c.jogs[0].pano.visible = k == 0; var r1 := await _mede(["1.3.1", "agora", "agora, morno"][k]); soma[k] += r1.quadro / 3.0
			if i < 3 and A.has("fotos"): get_viewport().get_texture().get_image().save_jpg("%s/compara_%s_%d.jpg" % [A.fotos, Jogo.pista, k], .93)
		print("média por quadro: 1.3.1 %.0f ms, agora %.0f ms (%d%%), morno %.0f ms (%d%%)" % [soma[0], soma[1], roundi(soma[1] / soma[0] * 100.0), soma[2], roundi(soma[2] / soma[0] * 100.0)]); get_tree().quit(); return
	if A.has("luzes"):      # custo das luzes pequenas à noite, alternado para o ruído não decidir
		var lz: Array = c.find_children("*", "OmniLight3D", true, false) + c.find_children("*", "SpotLight3D", true, false); var acesas := lz.filter(func(x): return x.is_visible_in_tree()); print("luzes acesas: ", acesas.size()); var so := [0.0, 0.0, 0.0]
		for i in 9:
			var k := i % 3
			for j in acesas.size(): acesas[j].visible = k == 0 or (k == 1 and j % 2 == 0)
			so[k] += (await _mede(["todas", "metade", "nenhuma"][k])).quadro / 3.0
		print("média com luzes: todas %.0f, metade %.0f, nenhuma %.0f ms" % so); get_tree().quit(); return
	if A.has("treme"):      # --treme=pasta: quadros parados (0, 1) e com a câmera andando 3 cm (2, 3, 4), para achar o que pisca
		c.hud.visible = false; for q in c.jogs: if q.has("tela"): c.hud.visible = false
		await _espera(3)
		for i in 5:
			if i > 1: c.cam.global_position -= c.cam.global_basis.z * .03
			await _espera(1 if i == 1 else 2); get_viewport().get_texture().get_image().save_png("%s/t_%s_%d.png" % [A.treme, Jogo.pista, i])
	if A.has("grupos"):      # quanto cada família de peças custa: esconde uma por vez e vê o que sumiu da conta (já com o corte de longe e os níveis de detalhe)
		var G := {}
		for m: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
			if not m.is_visible_in_tree(): continue
			var k := "kart" if c.karts.any(func(x): return x.is_ancestor_of(m)) else String(m.name).rstrip("0123456789_@-"); if String(m.name).begins_with("@"): k = m.get_parent().name + "/" + m.get_class()
			if not G.has(k): G[k] = []
			G[k].append(m)
		var v := get_tree().root; var conta := func() -> Array:
			var l := []; for t in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]: for q in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]: l.append(v.get_render_info(t, q))
			return l
		await _espera(2); var tot: Array = conta.call(); var res := []
		for k in G:
			for m in G[k]: m.visible = false
			await _espera(2); var a: Array = conta.call(); res.append([tot[1] - a[1], tot[0] - a[0], tot[3] - a[3], tot[2] - a[2], G[k].size(), k])
			for m in G[k]: m.visible = true
		res.sort_custom(func(a, b): return a[0] + a[2] > b[0] + b[2]); print("total: %d mil triângulos em %d chamadas; sombra: %d mil em %d" % [tot[1] / 1000, tot[0], tot[3] / 1000, tot[2]]); print("  mil tri  chamadas | sombra: mil tri  chamadas | nós")
		for r: Array in res.slice(0, 34): print("  %7.1f  %8d | %15.1f  %8d | %4d %s" % [r[0] / 1000.0, r[1], r[2] / 1000.0, r[3], r[4], r[5]])
	if A.has("partes"):
		var e: Environment = c.pista.ambiente; var sol: DirectionalLight3D = c.pista.sol; var v := get_tree().root
		sol.shadow_enabled = false; await _mede("sem sombra do sol"); sol.shadow_enabled = true
		for k in ["ssao_enabled", "volumetric_fog_enabled", "glow_enabled", "ssr_enabled", "ssil_enabled", "sdfgi_enabled"]:
			if e.get(k): e.set(k, false); await _mede("sem " + k); e.set(k, true)
		if c.cam.compositor: var co = c.cam.compositor; c.cam.compositor = null; await _mede("sem desfoque"); c.cam.compositor = co
		var ms := v.msaa_3d; v.msaa_3d = Viewport.MSAA_DISABLED; await _mede("sem MSAA"); v.msaa_3d = ms
		var vistos := {}      # custo de cada shader: troca por um liso e mede de novo
		for m in c.find_children("*", "GeometryInstance3D", true, false):
			var malha: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else m.mesh if m is MeshInstance3D else null; if malha == null: continue
			for i in malha.get_surface_count():
				var mt = m.get_active_material(i) if m is MeshInstance3D else malha.surface_get_material(i)
				if mt is ShaderMaterial and mt.shader and mt.shader.resource_path != "": vistos[mt.shader] = 1
		for sh: Shader in vistos: var cod := sh.code; sh.code = "shader_type spatial; void fragment(){ ALBEDO=vec3(.4); ROUGHNESS=.9; }"; await _mede("liso " + sh.resource_path.get_file()); sh.code = cod
		c.hud.visible = false; await _mede("sem painel"); c.hud.visible = true; await _mede("como está (de novo)")
		c.pista.visible = false; await _mede("só karts e céu"); c.pista.visible = true
		for k in c.karts: k.visible = false
		await _mede("sem karts")
		for k in c.karts: k.visible = true
		var G := {}
		for m in c.find_children("*", "GeometryInstance3D", true, false):
			if not m.is_visible_in_tree(): continue
			var malha: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else m.mesh if m is MeshInstance3D else null; if malha == null: continue
			var tri := 0
			for i in malha.get_surface_count(): tri += int(RenderingServer.mesh_get_surface(malha.get_rid(), i).get("index_count", 0)) / 3
			var qt: int = m.multimesh.instance_count if m is MultiMeshInstance3D else 1; var n := (malha.resource_path.get_file() if malha.resource_path else "") + " " + malha.resource_name + " " + String(m.name).rstrip("0123456789"); var g: Array = G.get(n, [0, 0, 0, 0, 0]); g[0] += tri * qt; g[1] += qt; g[2] += 1; g[3] += malha.get_surface_count(); g[4] += 1 if m.cast_shadow != 0 else 0; G[n] = g
		var L := G.keys(); L.sort_custom(func(a, b): return G[a][0] > G[b][0]); print("malha: triângulos totais, cópias, nós, superfícies, nós com sombra")
		for n in L.slice(0, 40): print("  %9d %6d %5d %5d %5d  %s" % [G[n][0], G[n][1], G[n][2], G[n][3], G[n][4], n])
		print("nós com malha: ", G.values().reduce(func(a, b): return a + b[2], 0), " superfícies: ", G.values().reduce(func(a, b): return a + b[3], 0))
	get_tree().quit()
