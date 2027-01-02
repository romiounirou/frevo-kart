extends Node3D
## Juiz da corrida: largada, voltas, classificação, itens, obstáculos e resultado.

var pista: Pista
var karts: Array[Kart] = []
var eu: Kart
var cam: CameraKart
var hud: Control
var valendo := false
var t := 0.0
var total := 0.0
var estado := "intro"           # intro, contagem, corrida, fim
var _tc := 0.0
var _ult := 9
var _larg_ac := -1.0
var caixas := []; var moedas := []; var turbos := []; var pocas := []; var lombadas := []; var bonecos := []; var armas := []
var chuva_t := 0.0
var _chuva: GPUParticles3D
var _marco := {}
var _rng := RandomNumberGenerator.new()
var fant_rec := []; var fant := []; var fant_no: Node3D
var _tf := 0.0
var _fotos := []
var recorde_novo := false
var efe: Efeitos
var viva: CenaViva
var jogs := []                  # um por pessoa: {k, cam, hud, tela, vp}
var humanos: Array[Kart] = []
var restam := 0.0               # relógio regressivo (batalha, moedas) ou até a próxima eliminação
var _ordem_fora := 0
var encerrada := false
var mostrou := false            # o resultado já está na tela
var vistos := {}                # marcos visitados no passeio
var rd: CorridaRede             # só na corrida em rede: conversa com os outros aparelhos
var menu := false               # em rede a pausa não para ninguém: só solta o volante
const VEZ_ELIM := 20.0
const DUR := {"batalha": 180.0, "moedas": 120.0}
var vez_elim := VEZ_ELIM; var dura: float = DUR.get(Jogo.modo, 0.0)      # os testes encurtam

func _ready() -> void:
	Jogo.indo_correr = false
	_rng.seed = 11 if Jogo.args.has("pista") else Time.get_ticks_usec()
	if Jogo.pista == "rua": Jogo.ergue_ja()      # já veio pronta da tela de carga; num teste, sobe agora
	pista = (load("res://cenas/pista_%s.tscn" % Jogo.pista) as PackedScene).instantiate(); add_child(pista)
	var J := pista.J; total = pista.L * float(J.voltas) if J.fechado else float(J.chegada) - float(J.largada)
	if pista.mundo == null: _cria_objetos(J)
	var ids: Array = Jogo.PILOTOS.keys(); ids.erase(Jogo.piloto); if Jogo.dois: ids.erase(Jogo.piloto2)
	if Jogo.args.has("dois") and not Jogo.dois: Jogo.dois = true; ids.erase(Jogo.piloto2)
	Jogo.prepara_controles(); ids.shuffle() if not Jogo.args.has("pista") else null
	ids = ids.slice(0, 6 if Jogo.dois else 7)
	if Jogo.modo == "copa" and Jogo.copa_pontos.size(): ids = Jogo.copa_pontos.keys(); ids.erase(Jogo.piloto)
	if Jogo.modo in ["tempo", "passeio"]: ids = []
	if Jogo.modo == "livre": ids = ids.slice(0, [1, 2, 3, 3][int(Jogo.cfg.qualidade)])      # uns poucos conhecidos passeando pelo circuito
	var et := Carreira.etapa() if not Jogo.dois else []; var duelo: bool = et.size() > 6
	if duelo: ids = [et[6] if et[6] != Jogo.piloto else "passista"]
	if Jogo.args.has("n"): ids = ids.slice(0, int(Jogo.args.n) - 1)
	if Jogo.dois: ids.append(Jogo.piloto2)
	ids.append(Jogo.piloto)
	if Rede.correndo(): rd = CorridaRede.new(self); ids = Rede.grade.map(func(q): return q.id); Engine.max_physics_steps_per_frame = 8      # a grade vem pronta do dono da sala; em rede o relógio não espera o celular que engasga
	efe = Efeitos.new(); add_child(efe); efe.prepara(pista.noite)
	if Jogo.modo == "copa" and Jogo.copa_etapa > 0 and rd == null: var cl := Jogo.copa_ordem(); ids.sort_custom(func(a, b): return cl.find(a) < cl.find(b))
	for i in ids.size():
		var k := Kart.new(); add_child(k); var hum: bool = i == Rede.meu_kart if rd else ids[i] == Jogo.piloto or (Jogo.dois and ids[i] == Jogo.piloto2); k.pecas = Rede.grade[i].pecas if rd else (Jogo.cfg.kart if ids[i] == Jogo.piloto else Jogo.kart2) if hum else et[7] if duelo else Garagem.sorteia(ids[i], Jogo.pista) if int(Jogo.cfg.qualidade) > 0 else {}; k.prepara(pista, self, ids[i], hum, Jogo.classe)
		if rd: rd.veste(k, i, Rede.grade[i])
		if duelo and not hum: k.hab = lerpf(.93, .99, Jogo.carreira.x / 9.0)
		if hum and Jogo.args.has("auto"): k.auto = true; k.hab = .97
		var h := pista.meia(float(J.largada)); var ps := 3.4 if J.fechado else minf(3.4, (float(J.largada) - 7.5) / maxi(1, ids.size() - 1)); k.posiciona(float(J.largada) - 6.0 - i * ps, (h * .42) * (1 if i % 2 else -1))      # na pista de ponta a ponta a grade inteira cabe antes da faixa
		k.prog = -6.0 - i * ps; k.lugar = i + 1; k.evento.connect(_evento); k.cheio.connect(_cheio); karts.append(k)
		if hum: humanos.insert(0 if ids[i] == Jogo.piloto or rd else humanos.size(), k)
		if Jogo.modo == "batalha": k.poe_vidas(3)
	eu = humanos[0]
	if Jogo.args.has("foto"): print("montada ms=", Time.get_ticks_msec())
	_monta_telas()
	_faz_chuva(); viva = CenaViva.new(self); add_child(viva)
	if Jogo.modo == "tempo": eu.item = "caldo"; eu.qtd = 3; _carrega_fantasma()
	restam = vez_elim if Jogo.modo == "eliminacao" else dura
	if Jogo.modo == "moedas": _mais_moedas()
	if pista.mundo: pista.mundo.comeca(self); pista.mundo.entrada(eu); Conquistas.soma("mundo")
	_tc = 6.5; if not Jogo.args.has("foto"): _depois(.7, "pista_" + Jogo.pista if Jogo.pista != "cidade" else "cidade_oi", 2)
	if Jogo.args.has("foto"): _tc = .01; for v in String(Jogo.args.foto).split(","): _fotos.append(float(v))
	if pista.mundo: Som.radio_liga(String(pista.J.bairro), pista.noite > .4); _solta()
	else: Som.musica(Jogo.pista)
	if rd: rd.pronta()

## Uma tela por pessoa: sozinho usa a janela; em dupla, duas vistas empilhadas do mesmo mundo.
func _monta_telas() -> void:
	var dupla := humanos.size() > 1
	if dupla:
		get_viewport().disable_3d = true; var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl); var fu := ColorRect.new(); fu.color = Color("#0b1c40"); fu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(fu)
		for i in 2:
			var v := SubViewport.new(); v.own_world_3d = false; v.world_3d = get_world_3d(); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.audio_listener_enable_3d = i == 0; v.size_2d_override_stretch = true; v.handle_input_locally = false; Jogo.aplica_vista(v); add_child(v)
			var t := TextureRect.new(); t.texture = v.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.anchor_right = 1; t.anchor_top = i * .5; t.anchor_bottom = .5 + i * .5; t.offset_top = 2 * i; t.offset_bottom = -2 * (1 - i); cl.add_child(t); jogs.append({"vp": v})
		_mede_telas(); get_tree().root.size_changed.connect(_mede_telas)
	else: jogs.append({"vp": null})
	for i in humanos.size():
		var q: Dictionary = jogs[i]; var pai: Node = q.vp if q.vp else self; q.k = humanos[i]; q.k.jogador(i)
		var c := CameraKart.new(); c.suf = q.k.suf; pai.add_child(c); c.alvo = q.k; c.make_current(); c.set_process(false); q.cam = c
		if not dupla: pista.liga_reflexos(c, self)
		if i == 0 and Jogo.frio > 0: esfria(Jogo.frio)
		var ct := CanvasLayer.new(); ct.layer = 3; pai.add_child(ct); var tl := ColorRect.new(); tl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tl.mouse_filter = Control.MOUSE_FILTER_IGNORE; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/velocidade%s.gdshader" % ("" if Jogo.avancado() else "_leve")); mt.set_shader_parameter("farinha", load("res://texturas/part_farinha.png")); mt.set_shader_parameter("ruido", load("res://texturas/ruido.png")); tl.material = mt; ct.add_child(tl); q.tela = mt; q.pano = tl; tl.visible = not Jogo.args.has("sem_pos"); q.dano = 0.0
		var h: Control = preload("res://scripts/hud.gd").new(); h.corrida = self; h.eu = q.k; h.principal = i == 0; var cl2 := CanvasLayer.new(); cl2.layer = 5; pai.add_child(cl2); cl2.add_child(h); q.hud = h
	cam = jogs[0].cam; hud = jogs[0].hud
func _mede_telas() -> void:
	var t := get_tree().root.size
	for q in jogs:
		if q.vp: q.vp.size = Vector2i(maxi(64, t.x), maxi(64, t.y / 2 - 2)); q.vp.size_2d_override = Vector2i(int(560.0 * t.x / maxf(1.0, t.y * .5)), 560)
func _de(k: Kart) -> Dictionary:
	for q in jogs: if q.k == k: return q
	return {}
func cam_de(k: Kart) -> Camera3D: return _de(k).get("cam")
func nome(k: Kart) -> String: return k.apelido if k.apelido != "" else Jogo.PILOTOS[k.id][0]
func avisa(k: Kart, x: String) -> void: var q := _de(k); if q: q.hud.aviso(x)
func avisa_todos(x: String) -> void: for q in jogs: q.hud.aviso(x)
func treme(k: Kart, v: float) -> void: var q := _de(k); if q: q.cam.treme(v); if v > .7: q.dano = 1.0
## Qualidade trocada na pausa: luz, público, água, reflexos e desfoque acompanham na hora.
func muda_qualidade() -> void:
	pista.muda_qualidade()
	for q in jogs:
		q.cam.muda_qualidade()
		for r in q.cam.reflexos: r.queue_free()
		q.cam.reflexos.clear(); q.cam.reflexo_rua = null; pista.apaga_espelhos(); if q.vp == null: pista.liga_reflexos(q.cam, self)
		else: Jogo.aplica_vista(q.vp)
	if Jogo.frio > 0: esfria(Jogo.frio)
func _telas(dt: float) -> void:
	for q in jogs:
		if not Jogo.avancado():      # no celular o filtro só existe quando há algo para mostrar
			var k0: Kart = q.k; q.pano.visible = not Jogo.args.has("sem_pos") and (k0.turbo > 0.0 or q.get("tb", 0.0) > .02 or (absf(k0.vel) > 22.0 and int(Jogo.cfg.qualidade) > 1 and Jogo.frio == 0) or k0.mela > 0.0 or q.dano > .01); if not q.pano.visible: q.dano = 0.0; continue
		var k: Kart = q.k; var m: ShaderMaterial = q.tela; q.dano = move_toward(q.dano, 0.0, dt * 2.2); q.tb = lerpf(q.get("tb", 0.0), 1.0 if k.turbo > 0.0 else 0.0, 1.0 - exp(-9.0 * dt)); m.set_shader_parameter("vel", clampf(absf(k.vel) / 30.0, 0, 1.3)); m.set_shader_parameter("turbo", q.tb); m.set_shader_parameter("mela", clampf(k.mela / 1.6, 0, 1)); m.set_shader_parameter("chuva", clampf(chuva_t, 0, 1)); m.set_shader_parameter("dano", q.dano); m.set_shader_parameter("calor", pista.calor * (1.0 - _molha)); var gb: Basis = q.cam.global_basis; m.set_shader_parameter("horizonte", .5 - (gb.z.y / maxf(.2, Vector2(gb.z.x, gb.z.z).length())) / (2.0 * tan(deg_to_rad(q.cam.fov * .5)))); m.set_shader_parameter("efeitos", 1.0 if not Jogo.args.has("cine") and Jogo.cfg.get("desfoque", true) else (.08 if Jogo.args.has("cine") else .25)); var v: Viewport = q.cam.get_viewport(); var z := v.get_visible_rect().size; m.set_shader_parameter("razao", z.x / z.y)
func _mais_moedas() -> void:
	var s0 := float(pista.J.largada) + 30.0; var n := 0
	while s0 < float(pista.J.largada) + pista.L - 20.0 and n < 260:
		var h := pista.meia(pista.enrola(s0)) - 1.0; var l := h * sin(n * 1.9)
		for i in 5: var s1 := pista.enrola(s0 + i * 2.6); moedas.append({"s": s1, "lat": clampf(l + sin(i * .6) * .8, -h, h), "t": 0.0, "no": _mesh(Visual.malha("item_moeda"), Transform3D(Basis(), pista.ponto(s1, clampf(l + sin(i * .6) * .8, -h, h)) + Vector3.UP * .15))})
		s0 += 34.0; n += 5

func _mesh(m: Mesh, tr: Transform3D, mat: Material = null) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.transform = tr; if mat: i.material_override = mat
	if int(Jogo.cfg.qualidade) < 2 and (m == Visual.malha("item_moeda") or m == Visual.malha("item_caixa")): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visibility_range_end = 150.0
	add_child(i); return i
## Degraus do celular quente: sem brilho e com sombra curta; depois só a sombra dos karts por perto.
func esfria(n: int) -> void:
	pista.ambiente.glow_enabled = n == 0 and int(Jogo.cfg.qualidade) > 1 and Jogo._alivio < 2
	if n == 0:
		pista._luz_q()
		if Jogo._alivio > 0: alivia(Jogo._alivio)
	else: pista.sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; pista.sol.directional_shadow_max_distance = [0.0, 45.0, 34.0, 24.0][n]
## Último recurso da fluidez automática, quando nem a resolução menor segura os 60 quadros. 1: sem desfoque e sem oclusão; 2: sombra curta e sem brilho.
func alivia(n: int) -> void:
	var e := pista.ambiente; e.ssao_enabled = false; e.ssil_enabled = false; e.ssr_enabled = false; e.sdfgi_enabled = false
	for q in jogs: q.cam.compositor = null
	if n > 1: e.glow_enabled = false; e.volumetric_fog_enabled = false; pista.sol.directional_shadow_max_distance = minf(pista.sol.directional_shadow_max_distance, 60.0)
func _fita(ss: float, lat: float, larg: float, comp: float, mat: Material, dy := .055) -> MeshInstance3D:
	# tira que acompanha o relevo da rua
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := maxi(2, int(comp / 1.0)); var o := pista.ponto(ss, lat)
	for i in n + 1:
		var f := float(i) / n; var b := pista.base_em(pista.enrola(ss - comp / 2 + f * comp), 0.0)
		for j in 7:
			var l := lat + larg * (j / 6.0 - .5); var h := pista.meia(ss); var cr := .03 * (1.0 - pow(l / h, 2.0)); st.set_normal(b.basis.y); st.set_tangent(Plane(b.basis.x, 1)); st.set_uv(Vector2(j / 6.0, 1.0 - f)); st.add_vertex(b.origin + b.basis.x * l + b.basis.y * (dy + cr) - o)
	for i in n:
		for j in 6: var a := i * 7 + j; for q in [a, a + 7, a + 1, a + 1, a + 7, a + 8]: st.add_index(q)
	var m := _mesh(st.commit(), Transform3D(Basis.IDENTITY, o), mat); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func _cria_objetos(J: Dictionary) -> void:
	var tempo: bool = Jogo.modo == "tempo"
	if not tempo:
		for s in J.caixas:
			var h := pista.meia(s) - 1.1; var q := 5
			for i in q: var l := lerpf(-h, h, i / float(q - 1)); caixas.append({"s": float(s), "lat": l, "t": 0.0, "no": _mesh(Visual.malha("item_caixa"), Transform3D(Basis(), pista.ponto(s, l) + Vector3.UP * .85))})
	for c in J.moedas:
		for i in int(c[2]):
			var s := pista.enrola(float(c[0]) + i * 2.6); var h := pista.meia(s) - 1.0; var l := clampf(float(c[1]) + sin(i * .5) * 1.0, -h, h); moedas.append({"s": s, "lat": l, "t": 0.0, "no": _mesh(Visual.malha("item_moeda"), Transform3D(Basis(), pista.ponto(s, l) + Vector3.UP * .15))})
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/turbo.gdshader")
	for c in J.turbos: var l := clampf(c[1], -pista.meia(c[0]) + 1.6, pista.meia(c[0]) - 1.6); turbos.append([float(c[0]), l]); _fita(c[0], l, 2.5, 5.0, mt)
	var mp := ShaderMaterial.new(); mp.shader = load("res://shaders/poca.gdshader"); mp.set_shader_parameter("ondas", load("res://texturas/agua_nor.png")); mp.set_shader_parameter("ruido", load("res://texturas/ruido.png"))
	for c in J.pocas: pocas.append([float(c[0]), float(c[1])]); _fita(c[0], c[1], 4.4, 6.0, mp, .05)
	for c in J.lombadas: lombadas.append(float(c[0])); _lombada(c[0])
	if Jogo.pista in ["olinda", "travessia", "ladeira_se"]:
		for i in 3:
			var s: float = float(J.largada) + pista.L * [.40, .62, .80][i] if J.fechado else 7560.0 + i * 95.0; bonecos.append({"s": s, "f": i * 2.1, "no": _mesh(Visual.malha("obj_boneco_a" if i % 2 == 0 else "obj_boneco_b"), Transform3D()), "lat": 0.0})
func _lombada(s: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := pista.meia(s); var o := pista.ponto(s); var b := pista.base_em(s); var nx := 16
	for i in nx:
		for j in 8:
			var c := Color(.98, .78, .05) if i % 2 else Color(.06, .06, .07); var v := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]: var x := lerpf(-h, h, (i + q[0]) / float(nx)); var a: float = (j + q[1]) / 8.0; v.append(b.basis.x * x + b.basis.z * (.9 - 1.8 * a) + Vector3.UP * (.03 + sin(a * PI) * .17))
			for q in [0, 1, 2, 0, 2, 3]: st.set_color(c); st.add_vertex(v[q])
	st.generate_normals(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = .7; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _mesh(st.commit(), Transform3D(Basis(), o), m)

# ------------------------------------------------------------------ laço
func dist_s(a: float, b: float) -> float:
	var d := a - b
	return fposmod(d + pista.L * .5, pista.L) - pista.L * .5 if pista.fechado else d
func _physics_process(dt: float) -> void:
	if rd: rd.antes(dt)
	if estado == "intro":
		_tc = maxf(0.0, _tc - dt); _voo(dt)
		if rd.conta() if rd else _tc <= 0.0 or Input.is_action_just_pressed("acelerar") or Input.is_action_just_pressed("item"): estado = "contagem"; Som.afasta(_tc); _tc = 3.6; for q in jogs: q.cam.set_process(true); q.cam.ini = true; q.hud.modo_corrida()
	elif estado == "contagem":
		_tc = _tc - dt if rd == null else -rd.tj; var n := maxi(0, ceili(_tc))
		if n != _ult and n <= 3: 
			_ult = n
			for q in jogs: q.hud.contagem(n)
			Som.toca("bipe" if n > 0 else "largou", 1.0, -2.0); Som.narra(["vai", "um", "dois", "tres"][n], 3)
		for q in jogs: q.larg = (q.get("larg", -1.0) if q.get("larg", -1.0) >= 0 else _tc) if Input.is_action_pressed("acelerar" + q.k.suf) else -1.0
		if _tc <= 0.0:
			valendo = true; estado = "corrida"; t = maxf(0.0, rd.tj) if rd else 0.0
			for q in jogs:
				if q.larg > .15 and q.larg < 1.05: q.k.impulso(1.3, 1.3); q.k.vel = 9.0; q.hud.aviso("Largada turbo!"); Som.toca("turbo"); _depois(1.0, "largada_turbo", 1); Conquistas.soma("largadas")
				elif q.larg > 1.9: q.k.rodando = .7; q.hud.aviso("Afogou o motor!"); _depois(1.0, "afogou", 1)
			for l in [-1.0, 1.0]: efe.estoura("chegada", pista.ponto(pista.enrola(float(pista.J.largada)), l * pista.meia(float(pista.J.largada)) * .7) + Vector3.UP * 1.2)
			for k in karts:
				if k.auto and not k.remoto and _rng.randf() < .45: k.impulso(_rng.randf_range(.4, 1.1), 1.22)
	elif valendo: t = t + dt if rd == null else maxf(t, rd.tj)
	var solta: bool = valendo and not (pista.mundo and pista.mundo.vivo.segura)
	for k in karts: k.passo(dt, solta)
	if valendo and pista.mundo: _colisoes(dt); _poderes(); _armas(dt); pista.mundo.passo(dt)
	elif valendo: _colisoes(dt); _objetos(dt); _armas(dt); _regras(dt); _classifica()
	_bonecos(dt); viva.passo(dt); _telas(dt)
	var alvo_m := maxf(pista.molhado, .85 if chuva_t > 0.0 else 0.0); _molha = move_toward(_molha, alvo_m, dt * (.9 if alvo_m > _molha else .12)); RenderingServer.global_shader_parameter_set("molhado", _molha)
	if Jogo.modo == "tempo" and valendo: _fantasma(dt)
	if _chuva and jogs.size() == 1:
		chuva_t = maxf(0.0, chuva_t - dt); _chuva.emitting = chuva_t > 0.0; _chuva.global_position = cam.global_position + Vector3(0, 8, 0) - cam.global_basis.z * 6.0
	if rd: rd.depois(dt)
var _molha := 0.0
## Fala com um pequeno atraso, para não atropelar a anterior.
func _depois(x: float, n: String, p := 0) -> void: await get_tree().create_timer(x, false).timeout; Som.narra(n, p, true)
## Mundo aberto: sem voo de abertura nem contagem, já se começa andando.
func _solta() -> void:
	estado = "corrida"; valendo = true; _tc = 0.0
	for q in jogs: q.cam.set_process(true); q.cam.ini = true; q.hud.modo_corrida()
func _voo(_d: float) -> void:
	var k := (6.5 - _tc) / 6.5; var s0: float = pista.J.largada
	var s := s0 + lerpf(150.0, 14.0, smoothstep(0, 1, k)); var p := pista.base_em(pista.enrola(s), lerpf(-3.0, 1.5, k)); p.origin.y += lerpf(15.0, 2.4, smoothstep(0, 1, k))
	for q in jogs: q.cam.global_position = p.origin; q.cam.look_at(pista.ponto(pista.enrola(s0 - 14.0)) + Vector3.UP * lerpf(5.0, .8, k)); q.cam.fov = 62; q.cam._pos()
func elastico(k: Kart) -> float:
	if k.humano or eu == null: return 1.0
	if pista.mundo: return pista.mundo.vivo.ritmo(k)
	var alvo: float = eu.prog
	for h: Kart in karts if rd else humanos: if (h.pessoa or rd == null) and not h.fora_jogo: alvo = maxf(alvo, h.prog)
	if Jogo.modo in ["batalha", "moedas"]: return 1.0 + clampf((alvo - k.prog) / 120.0, -.22, .10) - [.05, .025, .0, -.015][Jogo.classe]
	return 1.0 + clampf((alvo - k.prog) / 260.0, -.06, .05) - [.05, .025, .0, -.015][Jogo.classe]
func desvia(k: Kart, sa: float, l: float) -> float:
	for p in pocas:
		if absf(dist_s(p[0], sa)) < 6.0 and absf(l - p[1]) < 2.4: l = p[1] + 2.9 * (1.0 if k.lat > p[1] else -1.0)
	for a in armas:
		if a.tipo in ["bolo", "tapioca"] and absf(dist_s(a.s, sa)) < 6.0 and absf(l - a.lat) < 1.5 and k.hab > .93: l = a.lat + 2.0 * (1.0 if k.lat > a.lat else -1.0)
	for b in bonecos:
		if absf(dist_s(b.s, sa)) < 8.0 and absf(l - b.lat) < 2.0: l = b.lat + 2.8 * (1.0 if b.lat < 0 else -1.0)
	if Jogo.modo == "moedas":
		var melhor := 1e9; var ml := l
		for c in perto(_tmo, k.s, k.s + 27.0):
			if c.t > 0.0: continue
			var d := dist_s(c.s, k.s)
			if d > 4.0 and d < 26.0 and d + absf(c.lat - k.lat) * 2.0 < melhor: melhor = d + absf(c.lat - k.lat) * 2.0; ml = c.lat
		if melhor < 1e8: return ml
	if k.item == "" and Jogo.modo != "tempo":
		var i := floori(sa / TRECHO); if i != k._cx_i or _nob != moedas.size() + caixas.size(): k._cx_i = i; k._cx = perto(_tcx, sa - 8.0, sa + 8.0)
		for c in k._cx:
			if c.t <= 0.0 and absf(dist_s(c.s, sa)) < 8.0 and absf(c.lat - l) < 1.6: return c.lat
	return l
func _colisoes(dt: float) -> void:
	var P: Array[Vector3] = []; for k in karts: P.append(k.global_position)
	for i in karts.size():
		var a := karts[i]; var va := false; var pa := P[i]
		if a.fora_jogo: continue
		for j in karts.size():
			var b := karts[j]; if i == j or b.fora_jogo: continue
			var g := b.prog - a.prog; if g > 2.0 and g < 13.0 and absf(b.lat - a.lat) < 1.3 and a.vel > a.vmax * .7: va = true
			if j < i: continue
			var o := P[j] - pa; if absf(o.x) > 2.5 or absf(o.z) > 2.5 or absf(o.y) >= 1.2: continue
			var d := Vector2(o.x, o.z).length()
			if d < (1.75 if a.gigante <= 0.0 and b.gigante <= 0.0 else 2.5) and d > .01:
				var u := Vector3(o.x, 0, o.z) / d; var tot := a.peso + b.peso; var f := maxf(.2, 1.75 - d) * 9.0
				if not a.remoto: a.emp -= u * f * b.peso / tot
				if not b.remoto: b.emp += u * f * a.peso / tot
				var fa := a.forte(); var fb := b.forte()
				if fa and not fb: _acerta(a, b)
				elif fb and not fa: _acerta(b, a)
				elif a.item == "manga" and a.sorteio <= 0.0 and b.imune <= 0.0 and not fb: _manga(a, b)
				elif b.item == "manga" and b.sorteio <= 0.0 and a.imune <= 0.0 and not fa: _manga(b, a)
				elif d < 1.45 and (a.humano or b.humano): _raspa(a, b); Som.toca("choque", _rng.randf_range(.9, 1.1), -9.0)
		a.vacuo = minf(a.vacuo + dt, 2.5) if va else maxf(0.0, a.vacuo - dt * 2.5)
## Manga girando em volta de um kart: encostou, uma se gasta e o outro roda.
func _manga(dela: Kart, em: Kart) -> void:
	if em.remoto: return
	if dela.remoto: rd.diz(["manga", em.n, dela.n])
	else: _gasta(dela)
	_acerta(dela, em, .8)
## Em rede, quem leva a pancada é que decide se levou; os outros aparelhos ficam sabendo e mostram.
func _acerta(quem: Kart, em: Kart, forte := 1.0) -> void:
	if em.fora_jogo or em.remoto or not em.atingido(forte): return
	if Jogo.modo == "batalha" and valendo and not encerrada: em.vidas -= 1
	if rd: rd.diz(["acertou", em.n, quem.n, em.vidas])
	_acertou(quem, em)
func _acertou(quem: Kart, em: Kart) -> void:
	efe.estoura("batida", em.global_position + Vector3.UP * .7)
	if quem != em: quem.vibra = .9; quem.ferve(.16, "Acertou!"); if not quem.remoto: quem.acertos += 1
	if em.humano: treme(em, 1.0); avisa(em, "Atingido por %s!" % nome(quem) if quem != em else "Eita!")
	if quem.humano and quem != em: Conquistas.soma("acertos"); avisa(quem, "Acertou %s!" % nome(em)); Som.narra("acertou")
	elif em.humano: Som.narra("levou")
	if Jogo.modo == "batalha" and valendo and not encerrada: efe.estoura("caixa", em.global_position + Vector3.UP * 1.8); if em.vidas <= 0 and not em.fora_jogo and (rd == null or Rede.dono()): _tira(em, frase_fora())
func _raspa(a: Kart, b: Kart) -> void:
	if _rng.randf() < .12: efe.estoura("faisca", (a.global_position + b.global_position) * .5 + Vector3.UP * .3)
func _gasta(k: Kart) -> void:
	k.qtd -= 1; if k.qtd <= 0: k.item = ""; k.qtd = 0

# ------------------------------------------------------------------ regras dos modos
func _vivos() -> Array: return karts.filter(func(k): return not k.fora_jogo)
func frase_fora() -> String: return "%s estourou o último balão!" if Jogo.modo == "batalha" else "%s foi eliminado!"
func _tira(k: Kart, frase: String) -> void:
	if rd and Rede.dono(): rd.diz(["fora", k.n, t])
	k.fora_jogo = true; k.t_fora = t; Som.narra("eliminado", 1); _ordem_fora += 1; k.set_meta("ordem", _ordem_fora); k.item = ""; k.vel = 0.0; efe.estoura("fumo", k.global_position + Vector3.UP * .5); efe.estoura("fogos", k.global_position + Vector3.UP * .8); k.visible = false; k.silencia(); Som.toca("batida", .8)
	for q in jogs: q.hud.aviso(frase % nome(k) if q.k != k else "Você está fora!")
	if rd:      # quem saiu assiste aos outros; só o dono encerra, quando sobra um kart ou nenhuma pessoa
		if Rede.dono() and (_vivos().size() <= 1 or not Rede.volta_ja() and not _vivos().any(func(v): return v.pessoa)): _encerra()
		return
	var hv := humanos.filter(func(h): return not h.fora_jogo)
	if _vivos().size() <= 1 or hv.is_empty(): _encerra()
	elif k.humano:      # quem saiu passa a assistir ao outro jogador
		var q := _de(k); q.cam.alvo = hv[0]; q.cam.ini = true
func _encerra() -> void:
	if encerrada: return
	encerrada = true; _classifica()
	for k in karts: if not k.fim: k.alegre = k.lugar <= 3 and not k.fora_jogo; k.fim = true; k.tempo_final = t; k.item = ""
	estado = "fim"; valendo = false
	if rd: rd.fecha()      # o placar sai daqui para todos os aparelhos, e só então cada um comemora
	else: _terminou()
func _regras(dt: float) -> void:
	if encerrada: return
	match Jogo.modo:
		"eliminacao":
			restam = restam - dt if rd == null else rd.resta()
			if restam <= 0.0 and (rd == null or Rede.dono()):
				restam = vez_elim; var v := _vivos(); v.sort_custom(func(a, b): return a.prog > b.prog); _tira(v[-1], frase_fora())
		"batalha", "moedas":
			restam = restam - dt if rd == null else rd.resta()
			if restam <= 0.0: restam = 0.0; if rd == null or Rede.dono(): _encerra()
		"passeio":
			if vistos.size() >= _nomes_marcos().size() and not vistos.has("_fim"): vistos["_fim"] = 1; Conquistas.soma("passeios"); hud.marco("Passeio completo!", "Você visitou todos os pontos famosos deste circuito em %s." % Jogo.tempo(t)); efe.estoura("chegada", eu.global_position + Vector3.UP * 2.0); Som.toca("vitoria")
	if not pista.fechado and Jogo.modo in ["eliminacao", "batalha", "moedas"] and (rd == null or Rede.dono()):
		for k in karts: if not k.fora_jogo and k.prog >= total: _encerra(); break
func _nomes_marcos() -> Array:
	var r := []
	for m in pista.J.marcos: if not m.nome in r: r.append(m.nome)
	return r
## Moedas e caixas ficam guardadas por trecho de 8 m: cada kart só confere o que está ao lado dele, e só gira o que está perto de alguém.
const TRECHO := 8.0
var _tmo := {}; var _tcx := {}; var _nob := -1; var _dorme := []; var _ntr := 1
func _trechos() -> void:
	_nob = moedas.size() + caixas.size(); _tmo.clear(); _tcx.clear(); _ntr = int(pista.L / TRECHO) + 1
	for x in [[moedas, _tmo], [caixas, _tcx]]:
		for c in x[0]:
			var i := int(float(c.s) / TRECHO); if not x[1].has(i): x[1][i] = []
			x[1][i].append(c)
func perto(g: Dictionary, a: float, b: float) -> Array:
	if _nob != moedas.size() + caixas.size(): _trechos()
	var r := []
	for i in range(floori(a / TRECHO), floori(b / TRECHO) + 1): var q = g.get(posmod(i, _ntr) if pista.fechado else i); if q != null: r.append_array(q)
	if pista.fechado and (b >= pista.L - TRECHO or a < TRECHO): var q = g.get(0 if b >= pista.L - TRECHO else _ntr - 1); if q != null: for c in q: if not c in r: r.append(c)
	return r
## O mesmo para um trecho curto: quase sempre cabe numa casa só, e aí nenhuma lista é criada.
const VAZIO := []
func perto1(g: Dictionary, s: float, r: float) -> Array:
	var i := floori((s - r) / TRECHO)
	return g.get(i, VAZIO) if i == floori((s + r) / TRECHO) and i > 0 and i < _ntr - 1 and _nob == moedas.size() + caixas.size() else perto(g, s - r, s + r)
func _some(c: Dictionary, x: float) -> void:
	if c.t <= 0.0: _dorme.append(c)
	c.t = x; c.no.visible = false
func pega_caixa(c: Dictionary) -> void: _some(c, 4.0 if Jogo.modo != "batalha" else 2.2); efe.estoura("caixa", c.no.global_position)
func pega_moeda(c: Dictionary) -> void: _some(c, 14.0 if Jogo.modo != "moedas" else 9.0); efe.estoura("moeda", c.no.global_position + Vector3.UP * .4)
func _objetos(dt: float) -> void:
	var tt := Time.get_ticks_msec() * .001
	for c in _dorme: c.t -= dt; c.no.visible = c.t <= 0.0
	if _dorme.size(): _dorme = _dorme.filter(func(c): return c.t > 0.0)
	for h in humanos:
		for c in perto(_tcx, h.s - 14.0, h.s + 90.0): if c.t <= 0.0: c.no.rotation = Vector3(.25, tt * 1.3 + c.lat, 0); c.no.position.y = pista.pts[pista.ind(c.s)].y + .85 + sin(tt * 2.4 + c.lat) * .1
		for c in perto(_tmo, h.s - 14.0, h.s + 80.0): if c.t <= 0.0: c.no.rotation.y = tt * 3.0 + c.s
	for k in karts:
		if k.remoto: continue
		for c in perto1(_tcx, k.s, 1.3):
			if c.t <= 0.0 and not k.fora_jogo and absf(dist_s(k.s, c.s)) < 1.25 and absf(k.lat - c.lat) < 1.15 and k.tar < .7:
				pega_caixa(c); if k.humano: Som.toca("caixa")
				if rd: rd.diz(["caixa", k.n, c.i])
				if k.item == "" and not k.fim: k.item = _sorteia(k); k.qtd = 3 if k.item == "manga" or (k.item == "caldo" and k.lugar > 5) else 1; k.sorteio = 1.5; k._t_item = _rng.randf_range(.8, 5.0)
				break
		for c in perto1(_tmo, k.s, 1.0):
			if c.t <= 0.0 and absf(dist_s(k.s, c.s)) < .95 and absf(k.lat - c.lat) < .95 and not k.fora_jogo and not k.fim:
				pega_moeda(c); k.moedas = mini(10 if Jogo.modo != "moedas" else 999, k.moedas + 1); k.ferve(.018); if k.humano: Som.toca("moeda", 1.0 + k.moedas * .03, -5.0)
				if rd: rd.diz(["moeda", k.n, c.i])
	for k in karts:
		if k.fora_jogo or k.remoto: continue
		if k.sorteio > 0.0: k.sorteio -= dt; if k.humano and k.sorteio <= 0.0: Som.toca("item")
		if k.humano and not k.auto and not menu and k.item != "" and k.sorteio <= 0.0 and valendo and not k.fim and Input.is_action_just_pressed("item" + k.suf): usa_item(k)
		if k.humano and not k.auto and not menu and k.frevo >= 1.0 and (Input.is_action_just_pressed("especial" + k.suf) or Som.toque.get("es", false) and k.suf == ""): especial(k)
		if k.ar: continue
		for q in turbos:
			if absf(dist_s(k.s, q[0])) < 2.7 and absf(k.lat - q[1]) < 1.5:
				if k.turbo < .5 and k.humano: Som.toca("turbo")
				k.impulso(1.1, 1.34)
		for q in pocas:
			if absf(dist_s(k.s, q[0])) < 2.4 and absf(k.lat - q[1]) < 1.7 and k.imune <= 0.0 and k.vel > 12.0 and k.turbo <= 0.0: k.vel *= 1.0 - 1.1 * dt; k.mov += sin(tt * 9.0) * .5 * dt; k.motor -= 26.0 * dt; k.pneu -= 34.0 * dt; if _rng.randf() < dt * 9: efe.estoura("agua", k.global_position)
			if absf(dist_s(k.s, q[0])) < 2.4 and absf(k.lat - q[1]) < 1.7 and k.humano and k.vel > 12.0 and _rng.randf() < dt * 5: Som.toca("agua", _rng.randf_range(.9, 1.2), -8.0)
		for q in lombadas:
			if absf(dist_s(k.s, q)) < .7 and k.vel > 8.0: k.salta(3.2 + k.vel * .12); if k.humano: Som.toca("pulo", 1.0, -6.0)
func _bonecos(dt: float) -> void:
	for b in bonecos:
		b.f = b.f + dt * .55 if rd == null or rd.tj < -9.0 else bonecos.find(b) * 2.1 + rd.tj * .55; var h := pista.meia(b.s); b.lat = sin(b.f) * (h - 1.0); var p := pista.base_em(pista.enrola(b.s)); var v := cos(b.f); var no: Node3D = b.no; no.global_position = p.origin + p.basis.x * b.lat + Vector3.UP * absf(sin(b.f * 9.0)) * .12; no.rotation = Vector3(0, atan2(-p.basis.x.x * signf(v), -p.basis.x.z * signf(v)) * .0 + atan2(p.basis.z.x, p.basis.z.z) + PI + sin(b.f * 4.5) * .5, sin(b.f * 9.0) * .07)
		if not valendo: continue
		for k in karts:
			if absf(dist_s(k.s, b.s)) < 1.2 and absf(k.lat - b.lat) < 1.35 and k.imune <= 0.0 and not k.fim and not k.fora_jogo:
				if k.forte() or k.remoto or not k.atingido(.8): continue
				if rd: rd.diz(["acertou", k.n, k.n, k.vidas])
				efe.estoura("batida", k.global_position + Vector3.UP * .7); if k.humano: treme(k, .8); avisa(k, "Olha o boneco!"); Som.narra("boneco", 1)

# ------------------------------------------------------------------ itens
func _sorteia(k: Kart) -> String:
	if Jogo.args.has("item") and k.humano: return Jogo.args.item
	var f := float(k.lugar - 1) / maxf(1, karts.size() - 1); var P := {"bolo": lerpf(30, 2, f), "sombrinha": lerpf(24, 8, f), "coco": lerpf(28, 12, f), "moeda": lerpf(14, 0, f), "caranguejo": 26.0 * smoothstep(.1, .5, f), "caldo": lerpf(6, 34, f), "toro": 12.0 * smoothstep(.45, .8, f), "tubarao": 10.0 * smoothstep(.4, .75, f), "galo": 22.0 * smoothstep(.6, 1.0, f), "manga": lerpf(16, 20, f), "clarim": lerpf(14, 9, f), "tapioca": lerpf(22, 3, f), "melamela": 13.0 * smoothstep(.2, .6, f), "rojao": 15.0 * smoothstep(.7, 1.0, f)}
	if Jogo.modo == "batalha": P = {"coco": 26, "manga": 26, "caranguejo": 20, "bolo": 14, "clarim": 14, "sombrinha": 12, "tapioca": 8, "melamela": 6, "galo": 5}
	elif Jogo.modo == "moedas": P = {"coco": 20, "manga": 18, "caranguejo": 18, "clarim": 16, "caldo": 14, "sombrinha": 12, "moeda": 14, "tapioca": 8, "rojao": 5}
	if t < 20.0: P.erase("tubarao"); P.erase("galo"); P.erase("toro"); P.erase("rojao")
	var tot := 0.0
	for q in P: tot += P[q]
	var r := _rng.randf() * tot
	for q in P: r -= P[q]; if r <= 0.0: return q
	return "coco"
func usa_item(k: Kart) -> void:
	var it := k.item
	if it == "" or k.rodando > 0.0: return
	_gasta(k); _efeito(k, it)
	if rd and not it in CorridaRede.ARMAS: rd.diz(["usou", k.n, it])      # o que é atirado viaja como arma, no fim do passo
func _efeito(k: Kart, it: String) -> void:
	var meu := k.humano
	match it:
		"caldo": k.impulso(1.35, 1.36); k.motor = maxf(60.0, k.motor - 22.0); if meu: Som.toca("turbo")
		"moeda": k.moedas = mini(10 if Jogo.modo != "moedas" else 999, k.moedas + 3); if meu: Som.toca("moeda")
		"sombrinha": k.escudo = 14.0; if meu: Som.toca("escudo")
		"galo": k.galo = 6.5; k.rodando = 0.0; Som.narra("galo"); Som.toca("galo", 1.0, 0.0 if meu else -10.0); if meu: avisa(k, "Galo da Madrugada!")
		"toro":
			Som.toca("trovao"); chuva_t = 5.5; Som.narra("toro", 1)
			for o in karts: 
				if o == k or o.remoto or o.forte() or o.fim or o.fora_jogo: continue
				if o.escudo > 0.0: o.escudo = 0.0
				else: o.molhado = 5.0; o.vel *= .7
			avisa_todos("Toró no Recife!" if not Jogo.pista in ["olinda", "bairro_novo", "ladeira_se"] else "Toró em Olinda!")
		"bolo": _arma(k, "bolo", -1.9); if meu: Som.toca("solta")
		"coco": _arma(k, "coco", 2.0); if meu: Som.toca("lanca")
		"manga": _arma(k, "manga", 2.0); if meu: Som.toca("lanca", 1.2)
		"tapioca": _arma(k, "tapioca", -2.2); if meu: Som.toca("solta", .8)
		"rojao": k.rojao = 3.4; k.rodando = 0.0; k.grudado = 0.0; efe.estoura("fumo", k.global_position); Som.toca("turbo", .7); if meu: avisa(k, "Rojão!")
		"clarim":      # o sopro empurra e desequilibra quem estiver em volta e limpa a rua
			efe.estoura("onda", k.global_position + Vector3.UP * .6); Som.toca("galo", 1.5, 0.0 if meu else -8.0); if meu: treme(k, .5)
			for o in karts:
				if o == k or o.remoto or o.fim or o.fora_jogo or absf(o.prog - k.prog) > 17.0: continue
				var dv := o.global_position - k.global_position; dv.y = 0.0; _acerta(k, o, .55); o.emp += dv.normalized() * 9.0
			for a in armas: if a.dono != k and a.p.distance_to(k.global_position) < 18.0 or a.tipo in ["bolo", "tapioca"] and absf(dist_s(a.s, k.s)) < 17.0: _desfaz(k, a)
		"melamela":
			Som.toca("solta", 1.3); avisa_todos("Mela-mela!"); Som.narra("melamela")
			for o in karts:
				if o == k or o.remoto or o.fim or o.fora_jogo or o.prog < k.prog or o.forte(): continue
				if o.escudo > 0.0: o.escudo = 0.0; continue
				o.mela = 5.0; efe.estoura("farinha", o.global_position + Vector3.UP * .9); var q := _de(o); if q: q.tela.set_shader_parameter("semente", _rng.randf() * 90.0)
		"caranguejo", "tubarao": _arma(k, it, 2.2); if it == "tubarao": Som.narra("tubarao"); if meu: Som.toca("lanca")
# ------------------------------------------------------------------ especiais: um por piloto, com o frevômetro cheio
const ESPECIAIS := {"passinho": "Solta o passinho", "governo": "Gazeou a aula", "passista": "Passo de frevo", "amandinha": "Pirueta", "mel": "Latidão", "capivara": "Banho de rio", "maestro": "Marcação do compasso", "boi": "Arrasta-boi", "cangaceira": "Emboscada", "caboclo": "Investida da lança", "boneco": "Gigante de Olinda", "ursa": "Quem não dá é pirangueiro", "galo": "Canto do Galo", "tubarao": "Ataque do tubarão", "caranguejo": "Corda de caranguejo", "papangu": "Mela-mela geral", "quackbo": "Rajada de coco", "sahur": "Tacada"}
func _cheio(k: Kart) -> void:
	if k.humano: Som.toca("manobra", 1.3); avisa(k, "%s pronto!" % ESPECIAIS[k.id])
## no mundo aberto só há o golpe especial, sem caixas nem itens
func _poderes() -> void:
	if eu.frevo >= 1.0 and not eu.auto and (Input.is_action_just_pressed("especial") or Som.toque.get("es", false)): especial(eu)
func especial(k: Kart) -> void:
	if pista.mundo and not k.humano: return
	if k.frevo < 1.0 or k.rodando > 0.0 or k.fim or k.fora_jogo or k.remoto or not valendo: return
	if rd: rd.diz(["golpe", k.n])
	_especial(k)
func _especial(k: Kart) -> void:
	k.frevo = 0.0; k.espera = 5.0; if k.id == "ursa" and (k.humano or absf(k.prog - eu.prog) < 40.0): Som.narra("pirangueiro", 2 if k.humano else 1)
	efe.estoura("caixa", k.global_position + Vector3.UP * 1.3); Som.toca("turbo", 1.15, 0.0 if k.humano else -12.0)
	if k.humano: avisa(k, ESPECIAIS[k.id] + "!"); treme(k, .35); Conquistas.soma("especiais")
	if k.id == "amandinha" and k.humano: Som.narra("pirueta", 1)
	match k.id:
		"passista": k.escudo = maxf(k.escudo, 6.0); k.impulso(2.6, 1.42); k.vibra = 1.4
		"amandinha": k.pirueta = 2.6; k.grudado = 0.0; k.impulso(2.6, 1.26); k.vibra = 2.6; _rodopio(k)
		"passinho": k.vibra = 3.0; k.impulso(2.6, 1.28); _paredao(k)
		"governo": _gazeia(k)
		"mel": _latido(k); k.impulso(1.3, 1.26); k.vibra = 1.2
		"capivara": _efeito(k, "toro"); k.escudo = maxf(k.escudo, 5.0); k.impulso(1.4, 1.26)
		"maestro": k.vibra = 3.0; _compasso(k)
		"boi": k.rojao = 3.0; k.gigante = 3.0; k.grudado = 0.0; k.imune = 0.0
		"cangaceira":
			if not k.remoto: for i in 5: _arma(k, "coco", 2.2); var b: Dictionary = armas[-1]; b.yaw = k.yaw + (i - 2) * .16; b.v += 7.0
			if k.humano: Som.toca("lanca", 1.1)
		"caboclo": k.rojao = 2.4; k.grudado = 0.0
		"boneco": k.gigante = 6.0; k.imune = 0.0; k.grudado = 0.0; efe.estoura("fumo", k.global_position)
		"ursa": k.vibra = 1.6; k.rajada = 6; k.t_rajada = 0.0; k.impulso(1.0, 1.2)      # chuva de moedas
		"galo": k.galo = 3.6; k.rodando = 0.0; _efeito(k, "clarim")
		"tubarao": _efeito(k, "tubarao"); k.impulso(1.2, 1.3)
		"caranguejo": for i in 3: _arma(k, "caranguejo", 2.2 + i * 2.6)
		"papangu": _efeito(k, "melamela"); k.impulso(1.4, 1.3); k.vibra = 1.2
		"quackbo": k.rajada = 6; k.t_rajada = 0.0
		"sahur": k._tacadas = 3; k.impulso(1.0, 1.22)
## Pirueta da Amandinha: o kart gira sobre si, quem encosta é varrido e as pétalas ficam pelo caminho.
func _rodopio(k: Kart) -> void:
	for i in 6:
		if not is_instance_valid(k) or k.fora_jogo or k.pirueta <= 0.0: return
		efe.estoura("petalas", k.global_position + Vector3.UP * .9); if k.humano: Som.toca("manobra", 1.0 + i * .08, -9.0)
		for o: Kart in karts:
			if o != k and not o.remoto and not o.fim and not o.fora_jogo and o.imune <= 0.0 and not o.forte() and o.global_position.distance_to(k.global_position) < 4.2: var dv := o.global_position - k.global_position; dv.y = 0.0; o.emp += dv.normalized() * 9.0; _acerta(k, o, .8)
		for a in armas: if a.dono != k and a.p.distance_to(k.global_position) < 4.0: _desfaz(k, a, false)
		await get_tree().create_timer(.42, false, true).timeout
## Passinho do MC: o som abre em ondas e quem é pego dança sem querer, perdendo velocidade.
func _paredao(k: Kart) -> void:
	Som.toca("passinho", 1.0, 1.0 if k.humano else -9.0); if k.humano: Som.narra("passinho", 1)
	for i in 4:
		if not is_instance_valid(k) or k.fora_jogo or k.fim: return
		efe.estoura("onda", k.global_position + Vector3.UP * .8); efe.estoura("caixa", k.global_position + Vector3.UP * 1.4); if k.humano: treme(k, .3)
		for o: Kart in karts:
			if o == k or o.remoto or o.fim or o.fora_jogo or o.imune > 0.0 or o.danca > 0.0 or o.forte() or o.global_position.distance_to(k.global_position) > 18.0: continue
			if o.escudo > 0.0: o.escudo = 0.0; o.imune = 1.0; continue
			if rd: rd.diz(["dancou", o.n, k.n])
			o.danca = 2.6; o.turbo = 0.0; if not k.remoto: k.acertos += 1
			efe.estoura("moeda", o.global_position + Vector3.UP * 1.5)
			if o.humano: avisa(o, "Caiu no passinho!"); Som.toca("solta", 1.4)
		await get_tree().create_timer(.68, false, true).timeout
## Zé do Governo gazeia: toca a sineta, voa caderno e por um tempo nada pega nele.
func _gazeia(k: Kart) -> void:
	k.grudado = 0.0; k.molhado = 0.0; k.mela = 0.0; k.danca = 0.0; k.rodando = 0.0; k.imune = maxf(k.imune, 3.4); k.vibra = 1.4; k.impulso(3.2, 1.36)
	Som.toca("sineta", 1.0, 0.0 if k.humano else -10.0); if k.humano: Som.narra("gazeou", 1)
	for i in 5:
		if not is_instance_valid(k) or k.fora_jogo: return
		efe.estoura("caderno", k.global_position + Vector3.UP * 1.0); await get_tree().create_timer(.22, false, true).timeout
## Latido da Mel: quem está perto se assusta, perde velocidade e sai da frente.
func _latido(k: Kart) -> void:
	Som.toca("latido", 1.0, 2.0 if k.humano else -8.0); efe.estoura("onda", k.global_position + Vector3.UP * .8)
	for o: Kart in karts:
		var dv := o.global_position - k.global_position; dv.y = 0.0; var d := dv.length()
		if o == k or o.remoto or o.fim or o.fora_jogo or o.imune > 0.0 or o.forte() or d > 15.0: continue
		o.emp += dv.normalized() * 9.0; o.vel *= .55
		if d < 6.0: _acerta(k, o, .8)
## Compasso do Maestro: três batidas, cada uma empurra o kart e abre espaço em volta.
func _compasso(k: Kart) -> void:
	for i in 3:
		if not is_instance_valid(k) or k.fora_jogo or k.fim: return
		k.impulso(.95, 1.30 + i * .05); efe.estoura("onda", k.global_position + Vector3.UP * .8); Som.toca("alfaia", 1.0 + i * .12, 0.0 if k.humano else -10.0)
		for o: Kart in karts: if o != k and not o.remoto and not o.fim and not o.fora_jogo and o.global_position.distance_to(k.global_position) < 7.0: var dv := o.global_position - k.global_position; dv.y = 0.0; o.emp += dv.normalized() * 8.0; o.vel *= .8
		await get_tree().create_timer(.9, false, true).timeout
## Um disparo da rajada: um coco do Quackbo, ou um punhado de moedas da La Ursa (leque à frente e, no fim, para trás).
func dispara(k: Kart) -> void:
	if k.id == "ursa":
		var tras := k.rajada < 2
		for i in 3:
			_arma(k, "moeda", -2.4 if tras else 2.4); var m: Dictionary = armas[-1]; m.yaw = k.yaw + (PI if tras else 0.0) + (i - 1) * .17 + _rng.randf_range(-.05, .05); m.v = 14.0 if tras else maxf(k.vel, 8.0) + 19.0 + i * 1.5
		efe.estoura("moeda", k.global_position + Vector3.UP * 1.2); if k.humano: Som.toca("moeda", .9 + k.rajada * .06)
		return
	_arma(k, "coco", 2.2); var a: Dictionary = armas[-1]; a.yaw = k.yaw + [-.10, .06, 0.0, -.04, .10, .02][k.rajada % 6]; a.v += 6.0; if k.humano: Som.toca("lanca", 1.2 + k.rajada * .04)
## Uma volta do taco do Sahur: derruba quem estiver ao alcance e rebate o que estiver na pista.
func tacada(k: Kart) -> void:
	Som.toca("lanca", .7, 0.0 if k.humano else -10.0); await get_tree().create_timer(.22, false, true).timeout
	if not is_instance_valid(k) or k.fora_jogo: return
	var acertou := false
	for o: Kart in karts:
		if o == k or o.fim or o.fora_jogo or o.global_position.distance_to(k.global_position) > 6.2: continue
		acertou = true; if o.remoto: continue
		var dv := o.global_position - k.global_position; dv.y = 0.0; o.emp += dv.normalized() * 11.0; _acerta(k, o)
	for a in armas: if a.dono != k and a.p.distance_to(k.global_position) < 6.5: _desfaz(k, a)
	efe.estoura("onda", k.global_position + Vector3.UP * .8); if acertou: Som.toca("batida", .75, 0.0 if k.humano else -8.0); if k.humano: treme(k, .8)

## O que um golpe desmancha na pista. Em rede, só o aparelho de quem deu o golpe decide, e avisa os outros.
func _desfaz(k: Kart, a: Dictionary, fumo := true) -> void:
	if k.remoto: return
	a.t = 999.0; a.vivo = false; if fumo: efe.estoura("fumo", a.no.global_position)
	if rd and a.has("nid"): rd.diz(["some", k.n, a.nid])
func _arma(k: Kart, tipo: String, dif: float) -> void:
	if k.remoto: return      # chega pronta do aparelho de quem atirou
	var a := {"tipo": tipo, "dono": k, "s": pista.enrola(k.s + dif), "lat": k.lat, "t": 0.0, "prog": k.prog + dif, "p": k.global_position + k.frente(k.yaw) * dif, "yaw": k.yaw, "v": maxf(k.vel, 8.0) + 17.0, "q": 0, "idx": k.idx, "vivo": true}
	if tipo == "tubarao": a.v = 52.0
	if tipo == "manga": a.v += 7.0
	if tipo == "caranguejo": a.v = maxf(k.vel + 9.0, 36.0)
	nasce_arma(a)
func nasce_arma(a: Dictionary) -> void:
	var no := _mesh(Visual.malha("item_" + a.tipo), Transform3D(Basis(), a.dono.global_position)); a.no = no; no.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; armas.append(a)
	no.scale = {"tubarao": Vector3.ONE * 1.25, "moeda": Vector3.ONE * .8, "manga": Vector3.ONE * .85, "tapioca": Vector3(2.5, 1.2, 2.5)}.get(a.tipo, Vector3.ONE)
	_poe_arma(a, 0.0); no.reset_physics_interpolation()
func _poe_arma(a: Dictionary, _dt: float) -> void:
	var no: Node3D = a.no; var e: Vector3 = no.scale; var p := pista.base_em(a.s, a.lat)
	if pista.mundo:      # longe do circuito vale a rua onde a coisa está, no andar em que ela foi jogada
		pista.mundo.ry = a.p.y + .6; var h := pista.mundo.chao(a.p.x, a.p.z); pista.mundo.ry = -INF; if absf(h - a.p.y) < 2.5: a.p.y = h
		p = Transform3D(Basis(Vector3.UP, a.yaw), Vector3(a.p.x, h, a.p.z))
	match a.tipo:
		"coco", "manga": no.global_position = Vector3(a.p.x, p.origin.y + .05, a.p.z); no.rotation = Vector3(-a.t * 16.0, a.yaw, 0)
		"moeda": no.global_position = Vector3(a.p.x, p.origin.y + .55 + absf(sin(a.t * 7.0)) * .5, a.p.z); no.rotation = Vector3(0, a.yaw + a.t * 13.0, 0)
		"bolo", "tapioca": no.global_position = p.origin; no.rotation = p.basis.get_euler()
		"caranguejo": no.global_position = p.origin + Vector3.UP * absf(sin(a.t * 14.0)) * .14; no.rotation = p.basis.get_euler() + Vector3(0, PI / 2 * .0, sin(a.t * 18.0) * .14)
		"tubarao": no.global_position = p.origin + Vector3.UP * (.15 + sin(a.t * 7.0) * .32); no.rotation = p.basis.get_euler() + Vector3(cos(a.t * 7.0) * .18, sin(a.t * 11.0) * .16, 0)
	no.scale = e
func _junto(k: Kart, a: Dictionary, r: float) -> bool:
	if pista.mundo: return absf(k.global_position.y - a.p.y) < 2.6 and Vector2(k.global_position.x - a.p.x, k.global_position.z - a.p.z).length_squared() < r * r
	return absf(dist_s(k.s, a.s)) < r and absf(k.lat - a.lat) < r
## Leva a arma adiante um passo; quem ela acerta é assunto de _armas.
func _anda_arma(a: Dictionary, dt: float) -> void:
	var tp: String = a.tipo
	if pista.mundo and not tp in ["bolo", "tapioca"]:
		a.p += Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * a.v * dt
		pista.mundo.ry = a.p.y
		if pista.mundo.dist(a.p.x, a.p.z) < .3: var r := pista.mundo.grad(a.p.x, a.p.z); var dv := Vector3(-sin(a.yaw), 0, -cos(a.yaw)); a.p += r * .5; a.q += 1; if r != Vector3.ZERO and dv.dot(r) < 0.0: dv = dv.bounce(r); a.yaw = atan2(-dv.x, -dv.z)
		pista.mundo.ry = -INF
		if a.t > (7.0 if tp != "moeda" else 2.6) or a.q > (1 if tp in ["manga", "moeda"] else 4): a.vivo = false
	elif tp in ["coco", "manga", "moeda"]:
		a.p += Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * a.v * dt; var q := pista.projeta(a.p, a.idx, 9); a.s = q.x; a.lat = q.y; a.idx = pista.ind(q.x); var lim := pista.limite(q.x, q.y) + .2
		if absf(q.y) > lim: 
			var r := pista.nrm[a.idx]; a.p -= r * (q.y - signf(q.y) * lim); var dv := Vector3(-sin(a.yaw), 0, -cos(a.yaw)).bounce(r); a.yaw = atan2(-dv.x, -dv.z); a.q += 1
		if a.t > (7.0 if tp != "moeda" else 2.6) or a.q > (4 if tp == "coco" else 1): a.vivo = false
	elif tp == "caranguejo" or tp == "tubarao":
		var alvo: Kart = null; var md := 1e9
		if tp == "tubarao": alvo = karts.filter(func(k): return not k.fim and not k.fora_jogo and k != a.dono).reduce(func(x, y): return y if x == null or y.prog > x.prog else x, null)
		else:
			for k in karts:
				var g: float = k.prog - a.prog
				if k != a.dono and not k.fim and not k.fora_jogo and g > -1.0 and g < md and g < 260.0: md = g; alvo = k
		var va: float = a.v * dt; a.prog += va; a.s = pista.enrola(a.s + va)
		var la := pista.linha_em(a.s)
		if alvo and absf(alvo.prog - a.prog) < 40.0: la = alvo.lat
		a.lat = clampf(move_toward(a.lat, la, 11.0 * dt), -pista.meia(a.s), pista.meia(a.s))
		if alvo and a.prog > alvo.prog + 6.0 or a.t > 32.0 or (not pista.fechado and a.s > float(pista.J.chegada)): a.vivo = false
	elif a.t > (60.0 if tp == "bolo" else 28.0): a.vivo = false
func _armas(dt: float) -> void:
	for a in armas:
		a.t += dt; var tp: String = a.tipo; _anda_arma(a, dt); _poe_arma(a, dt)
		for k in karts:
			if not a.vivo: break
			if k.fora_jogo or k.remoto or k == a.dono and a.t < (.9 if tp != "bolo" else .8): continue
			if tp == "tapioca":
				if _junto(k, a, 1.7) and k.tar < .3 and k.grudado <= 0.0 and k.imune <= 0.0 and k.galo <= 0.0 and k.rojao <= 0.0:
					k.grudado = 1.5; k.vel *= .55; k.imune = 2.2; k.turbo = 0.0; efe.estoura("farinha", k.global_position + Vector3.UP * .2); if k.humano: avisa(k, "Grudou na tapioca!"); Som.toca("solta", .6)
				continue
			var rr := 1.15 if tp != "tubarao" else 1.5
			if _junto(k, a, rr) and k.tar < .55:
				if tp == "tubarao" and k == a.dono: continue
				_acerta(a.dono, k, 1.0 if tp != "tubarao" else 1.35); a.vivo = tp == "tubarao" and k.lugar > 1; if k.humano or a.dono.humano: Som.toca("batida")
				if rd and not a.vivo and a.has("nid"): rd.diz(["some", k.n, a.nid])
		if not a.vivo: a.no.queue_free()
	if armas.size(): armas = armas.filter(func(x): return x.vivo)

# ------------------------------------------------------------------ classificação
func _antes(a: Kart, b: Kart) -> bool:
	if a.fora_jogo != b.fora_jogo: return b.fora_jogo
	if a.fora_jogo: return a.get_meta("ordem") > b.get_meta("ordem")
	if Jogo.modo == "batalha": return a.vidas > b.vidas if a.vidas != b.vidas else a.acertos > b.acertos if a.acertos != b.acertos else a.prog > b.prog
	if Jogo.modo == "moedas": return a.moedas > b.moedas if a.moedas != b.moedas else a.prog > b.prog
	if Jogo.modo == "eliminacao": return a.prog > b.prog
	if a.chegada != b.chegada: return a.chegada < b.chegada if a.chegada > 0 and b.chegada > 0 else a.chegada > 0
	if a.fim and b.fim: return a.tempo_final < b.tempo_final      # em rede: cruzaram, e o dono da sala ainda não numerou
	return a.fim if a.fim != b.fim else a.prog > b.prog
## Quem cruzou a faixa neste passo recebe a hora exata e um número de chegada, que não muda mais.
var _n_cheg := 0
func _cruza(dt: float) -> void:
	var L := karts.filter(func(k): return k.chegada == 0 and not k.fim and not k.remoto and k.prog >= total)
	for k: Kart in L: k.tempo_final = t - dt * clampf((k.prog - total) / maxf(k.andou, .001), 0.0, 1.0)
	if rd:
		for k: Kart in L: rd.cruzou(k)      # o lugar quem dá é o dono da sala, um instante depois
		return
	L.sort_custom(func(a, b): return a.tempo_final < b.tempo_final if a.tempo_final != b.tempo_final else a.prog > b.prog)
	for k: Kart in L: _n_cheg += 1; k.chegada = _n_cheg
## Quase sempre ninguém passou ninguém desde o último passo: basta comparar cada um com o vizinho, em vez de ordenar todos.
var _ordem := []; var _t_marco := 0.0
func _ordena() -> void:
	if _ordem.size() != karts.size(): _ordem = karts.duplicate(); _ordem.sort_custom(_antes); return
	for i in range(1, _ordem.size()): if _antes(_ordem[i], _ordem[i - 1]): _ordem.sort_custom(_antes); return
func _classifica() -> void:
	if rd and rd.T.size(): return      # o placar já saiu: nada mais muda
	var corre: bool = Jogo.modo in ["rapida", "copa", "tempo"]
	if corre or (Jogo.modo == "passeio" and not pista.fechado): _cruza(get_physics_process_delta_time())
	_ordena(); var o := _ordem
	for i in o.size():
		var k: Kart = o[i]; k.lugar = i + 1
		if k.fim: continue
		if pista.fechado:
			var v := int(floor(k.prog / pista.L)) + 1 if k.prog >= 0 else 0
			if v > k.volta:
				k.volta = v
				if v > 1:
					k.voltas_t.append(k.t_volta); 
					if k.humano and v <= int(pista.J.voltas) and corre: _de(k).hud.volta(v, k.t_volta); Som.toca("volta"); if v == int(pista.J.voltas): Som.acelera(1.12); Som.narra("ultima", 2)
					k.t_volta = 0.0
		else: k.volta = 1
		if k.chegada > 0: _chega(k); if k.humano and humanos.all(func(h): return h.fim): _terminou()
	_passagens()
	if rd == null and humanos.all(func(h): return h.fim) and estado == "corrida": estado = "fim"
	_t_marco -= get_physics_process_delta_time(); if _t_marco > 0.0: return
	_t_marco = .1
	for m in pista.J.marcos:
		if absf(dist_s(float(m.s), eu.s + 22.0)) < 4.0 and not _marco.has([m.nome, eu.volta]) and not _marco.has([m.nome, eu.volta - 1]): _marco[[m.nome, eu.volta]] = 1; vistos[m.nome] = 1; hud.marco(m.nome, m.texto)
func _chega(k: Kart) -> void:
	k.fim = true; k.item = ""; k.alegre = k.lugar <= 3 or Jogo.modo in ["tempo", "passeio"]; efe.estoura("chegada", k.global_position + Vector3.UP * 1.5); if k.humano: efe.estoura("fogos", k.global_position + Vector3.UP * 4.0)
	if k.humano: k.auto = true; k.hab = .97; _de(k).hud.chegou(k.lugar); _no_detalhe(k)
## Chegada apertada: um instante em câmera lenta.
func _no_detalhe(k: Kart) -> void:
	if rd or Jogo.dois or karts.size() < 2 or DisplayServer.get_name() == "headless": return
	for o: Kart in karts:
		if o != k and absf(o.prog - k.prog) < 5.0:
			Engine.time_scale = .28; hud.aviso("No detalhe!"); Som.narra("foto", 2); await get_tree().create_timer(.9, true, false, true).timeout; Engine.time_scale = 1.0; return
## Ultrapassagem só conta quando a posição se firma por um instante.
var _pos := {}; var _rente := 0.0
func _passagens() -> void:
	if t < 4.0: return
	if Jogo.modo in ["rapida", "copa"] and not eu.fim:
		if eu.prog > total - 170.0 and eu.lugar <= 3 and not _pos.has("reta"): _pos["reta"] = 1; Som.narra("reta_final", 1)
		_rente = _rente + get_physics_process_delta_time() if (eu.lugar > 1 and absf(_ordem[eu.lugar - 2].prog - eu.prog) < 3.0) or (eu.lugar < _ordem.size() and absf(_ordem[eu.lugar].prog - eu.prog) < 3.0) else 0.0; if _rente > 5.0: _rente = -12.0; Som.narra("grudados")
	if eu.motor > 109.0: Som.narra("esquentou")
	if eu.motor > 118.0: Conquistas.soma("fervura")
	if pista.dourado > .6 and not _pos.has("sol"): _pos["sol"] = 1; Som.narra("por_do_sol", 1)
	for k: Kart in karts:
		if not _pos.has(k): _pos[k] = [k.lugar, k.lugar, t]; continue
		var q: Array = _pos[k]
		if k.lugar != q[1]: q[1] = k.lugar; q[2] = t
		elif k.lugar != q[0] and t - q[2] > .7:
			if k.lugar < q[0] and not k.fim:
				k.ferve(.08 * mini(3, q[0] - k.lugar), "Ultrapassou")
				if k.humano:
					Som.toca("moeda", .8, -4.0)
					if k.lugar == 1: k.vibra = 1.1; Som.narra("lider", 1)
					elif q[0] - k.lugar >= 3: Som.narra("virada", 1)
			elif k.humano and q[0] == 1 and not k.fim: Som.narra("perdeu")
			q[0] = k.lugar
var ganho := {}                 # estrelas, moedas e peças desta corrida
func _terminou() -> void:
	recorde_novo = Jogo.modo in ["rapida", "copa", "tempo"] and not Jogo.dois and (rd == null or eu.chegada > 0 and eu.tempo_final >= total / 60.0 and not rd.guiado) and Jogo.recorde(Jogo.chave(), eu.tempo_final); eu.auto = true; eu.hab = .97; Som.acelera(1.0); Som.toca("vitoria" if eu.lugar <= 3 or Jogo.modo in ["tempo", "passeio"] else "derrota")
	if not Jogo.modo in ["passeio"]: _depois(1.1, "recorde" if recorde_novo and Jogo.modo == "tempo" else "venceu" if eu.lugar == 1 else "podio" if eu.lugar <= 3 else "perdeu_fim", 1)
	if encerrada: for q in jogs: q.hud.chegou(q.k.lugar)
	if Jogo.modo == "tempo" and recorde_novo: _grava_fantasma()
	if Jogo.modo != "passeio": ganho = Carreira.apura(eu.lugar if not eu.fora_jogo else maxi(eu.lugar, 2), karts.size(), eu.tempo_final, eu.moedas)
	if Jogo.modo != "passeio": Conquistas.soma("moedas", eu.moedas)
	Conquistas.corrida(self)
	if not Jogo.dois: _limpa_rua(); _adianta_danca()      # as pernas do dançarino saem em outro núcleo
	# a câmera passeia por vários ângulos; depois de dois segundos, Enter, botão ou toque pula para o resultado
	var tf := 0.0; var solto := false
	while tf < (9.0 if not Jogo.dois and not eu.fora_jogo and rd == null else 5.0):
		await get_tree().process_frame
		if get_tree().paused: solto = false; continue      # em pausa o resultado espera: senão, Recomeçar somaria a etapa duas vezes
		tf += get_process_delta_time(); var ap := Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if tf > 2.0 and ap and solto: break
		if not ap: solto = true
	hud.resultado(rd.T if rd else tabela())
func _limpa_rua() -> void:      # nada de caixa ou moeda entre a câmera e quem está comemorando
	for c in caixas + moedas: c.t = 9999.0; c.no.visible = false
var _td := -1
var _tdr := []
func _adianta_danca() -> void:
	if _td < 0 and not Dancarino._prontas.has(eu.id): _td = WorkerThreadPool.add_task(Dancarino.trabalha.bind(eu.id, Dancarino.colhe(eu.id), _tdr))
func espera_danca() -> void:
	if _td >= 0: WorkerThreadPool.wait_for_task_completion(_td); _td = -1; Dancarino._prontas[eu.id] = _tdr
func tabela() -> Array:
	var o := karts.duplicate(); o.sort_custom(func(a, b): return a.lugar < b.lugar); var r := []; var ult := t
	var corre: bool = Jogo.modo in ["rapida", "copa", "tempo", "passeio"]
	for k in o:
		# estima o tempo de quem ainda está na rua
		var tf: float = k.tempo_final if k.fim else maxf(ult + .2, t + (total - k.prog) / (k.vmax * .86)); ult = tf; r.append([k.id, tf, k.humano, Jogo.PONTOS[r.size()], Jogo.tempo(tf) if corre else "%d %s" % [k.moedas, "moeda" if k.moedas == 1 else "moedas"] if Jogo.modo == "moedas" else ("%d %s, %d %s" % [k.vidas, "balão" if k.vidas == 1 else "balões", k.acertos, "acerto" if k.acertos == 1 else "acertos"] if not k.fora_jogo else "caiu em " + Jogo.tempo(k.t_fora)) if Jogo.modo == "batalha" else ("sobreviveu" if not k.fora_jogo else "caiu em " + Jogo.tempo(k.t_fora)), nome(k), k.n, k.pessoa])
	return r
func _evento(k: Kart, tp: String) -> void:
	match tp:
		"parede": var ld := k.bate_lado if k.bate_lado != 0.0 else signf(k.lat); efe.estoura("faisca", k.global_position + k.global_basis.x * ld * .8 + Vector3.UP * .35, -k.global_basis.x * ld + Vector3.UP * .5)
		"pouso": efe.estoura("pouso", k.global_position)
		"escudo": efe.estoura("caixa", k.global_position + Vector3.UP * 1.4)
	if not k.humano: return
	match tp:
		"parede": Som.toca("choque", _rng.randf_range(.8, 1.0), -4.0); treme(k, .45); Jogo.treme_mao(.35, .5, .14, k.suf)
		"batida": Som.toca("batida"); treme(k, .9); Jogo.treme_mao(.8, 1.0, .35, k.suf)
		"faisca": Som.toca("faisca", .9 + k.nivel() * .18, -6.0); Jogo.treme_mao(.3, .0, .07, k.suf)
		"turbo": Som.toca("turbo", 1.0, -3.0); Jogo.treme_mao(.5, .15, .2, k.suf)
		"manobra": Som.toca("manobra", 1.0, -4.0); Som.narra("tapete")
		"pouso": Som.toca("pouso", 1.0, -8.0); treme(k, .18)
		"crista": Som.toca("pulo", .92, -6.0); Jogo.treme_mao(.2, .1, .08, k.suf)
		"escudo": Som.toca("escudo_quebra"); Som.narra("escudo")
func _faz_chuva() -> void:
	_chuva = GPUParticles3D.new(); _chuva.amount = 1400; _chuva.lifetime = .75; _chuva.emitting = false; _chuva.visibility_aabb = AABB(Vector3(-22, -22, -22), Vector3(44, 44, 44)); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(16, .5, 16); m.direction = Vector3(.12, -1, 0); m.initial_velocity_min = 20; m.initial_velocity_max = 26; m.spread = 2; _chuva.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(.018, .75); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(.82, .9, 1, .38); mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; q.material = mt; _chuva.draw_pass_1 = q; add_child(_chuva)

# ------------------------------------------------------------------ fantasma do contrarrelógio
func _arq() -> String: return "user://fantasma_%s.json" % Jogo.chave()
func _carrega_fantasma() -> void:
	if not FileAccess.file_exists(_arq()): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(_arq()))
	if d == null or not Jogo.PILOTOS.has(d.id): return
	fant = d.q; fant_no = (load("res://modelos/kart_%s.glb" % d.id) as PackedScene).instantiate(); add_child(fant_no); Visual.veste(fant_no); _translucido(fant_no); fant_no.scale = Vector3.ONE * 1.12; fant_no.visible = false
func _translucido(x: Node) -> void:
	if x is MeshInstance3D: x.transparency = .62; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for f in x.get_children(): _translucido(f)
func _fantasma(dt: float) -> void:
	_tf += dt
	if _tf >= .1 and not eu.fim: _tf -= .1; var p := eu.global_position; fant_rec.append([snappedf(p.x, .01), snappedf(p.y, .01), snappedf(p.z, .01), snappedf(eu.yaw + eu._esq, .001)])
	if fant_no and fant.size() > 1:
		var q := t / .1; var i := int(q); fant_no.visible = i + 1 < fant.size()
		if fant_no.visible: var a: Array = fant[i]; var b: Array = fant[i + 1]; var f := q - i; fant_no.global_position = Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), f); fant_no.rotation.y = lerp_angle(a[3], b[3], f)
func _grava_fantasma() -> void:
	var f := FileAccess.open(_arq(), FileAccess.WRITE); if f: f.store_string(JSON.stringify({"id": Jogo.piloto, "q": fant_rec}))

func _process(_d: float) -> void:
	if rd: rd.quadro()
	_anima_karts()
	if not _fotos.is_empty(): _tira_foto()
## Anima cada kart uma vez por quadro, conforme a câmera mais próxima e se ele está à frente dela.
func _anima_karts() -> void:
	for k in karts:
		k.no_quadro = true; var d2 := INF; var visto := false; var o := k.global_position
		for q in jogs:
			var c: Camera3D = q.cam; var r := o - c.global_position; d2 = minf(d2, r.length_squared()); visto = visto or r.dot(-c.global_basis.z) > -3.0
		k.anima_quadro(d2, visto or d2 < 36.0)
var _nf := 0
var _posto := false
var _ft := 0
var _vit := []; var _tv := 0.0; var _nv := 0
func _tira_vitoria() -> void:      # --vitoria=.8,3,5: um retrato em cada instante da comemoração
	if _vit.is_empty(): _vit = Array(String(Jogo.args.vitoria).split_floats(",")); eu.fim = true; eu.alegre = true; eu.auto = true; eu.lugar = 1; _limpa_rua()
	if _nv == 0:
		while _tv < _vit[0]:
			_tv += 1.0 / 60.0; _physics_process(1.0 / 60.0); cam._process(1.0 / 60.0)
		for k in karts: k.reset_physics_interpolation()
	_nv += 1
	if _nv < 4: return
	_nv = 0; get_viewport().get_texture().get_image().save_jpg("%s/vitoria_%s.jpg" % [Jogo.args.saida, str(_vit[0])], .9); _vit.pop_front(); if _vit.is_empty(): Jogo.sai()
func _tira_foto() -> void:   # modo de teste: --foto=5,20,40 --saida=/pasta (adianta a simulação sem desenhar)
	if Jogo.args.has("pos") and not _posto and t > _fotos[0] - 1.0:      # junta o pelotão num ponto da pista para o retrato
		_posto = true; var fl := int(Jogo.args.get("fila", "0")); var ps := String(Jogo.args.pos).split(";"); var s0 := float(ps[mini(_ft, ps.size() - 1)])
		for i in karts.size(): var k: Kart = karts[(i + karts.find(eu)) % karts.size()]; var at := i - fl if i > fl else -i; k.posiciona(pista.L + s0 - at * float(Jogo.args.get("passo", "4.6")) if pista.fechado else s0 - at * float(Jogo.args.get("passo", "4.6")), [0.0, 2.3, -2.2, 1.2, -1.4, 2.6, -2.6, .6][i % 8]); k.vel = k.vmax * .8; k.turbo = .6 if i < 2 else 0.0
	var p := 0
	while t < (_fotos[0] - .95 if Jogo.args.has("pos") and not _posto else _fotos[0]) and p < 2400: p += 1; _physics_process(1.0 / 120.0); cam._process(1.0 / 120.0)
	if t < _fotos[0]: return
	if _nf == 0:
		for q in jogs: q.cam.ini = true; q.cam._fov = 74.0
	if Jogo._tela: Jogo._tela.visible = false
	if Jogo.args.has("vitoria"): hud.visible = false; _tira_vitoria(); return
	hud._cont.modulate.a = 0.0
	if Jogo.args.has("cine"): hud.visible = false
	for k in karts: k.reset_physics_interpolation()
	if _nf == 0 and Jogo.args.has("painel"):      # --painel=pausa ou --painel=resultado
		if Jogo.args.painel == "pausa": hud.pausa()
		else: hud.resultado(tabela())
	if _nf == 0 and Jogo.args.has("golpe") and not Jogo.args.has("rastro"): eu.frevo = 1.0; eu.rodando = 0.0; especial(eu)      # --golpe=quadros até a foto
	if _nf == 0 and Jogo.args.has("chegada"): eu.fim = true; eu.alegre = true; eu.auto = true; eu.lugar = 1; hud.chegou(1)
	if Jogo.args.has("rastro"):      # --rastro=derrapa|fogo|terra: segura o kart soltando partículas até a foto (junto com --golpe=quadros)
		match Jogo.args.rastro:
			"derrapa":
				eu.vel = 16.0; eu._esq = .36
				for f in eu._fumaca + eu._faiscas: f.emitting = true; f.amount_ratio = 1.0
			"fogo": eu.turbo = 1.0
			"terra": eu.lat = -pista.meia(eu.s) - .9; eu.vel = 15.0
	_nf += 1
	if _nf < int(Jogo.args.get("golpe", Jogo.args.get("chegada", 26 if Jogo.args.has("painel") else 9))): return
	_nf = 0; get_viewport().get_texture().get_image().save_jpg("%s/corrida_%s_%d.jpg" % [Jogo.args.saida, Jogo.pista, int(_fotos[0])], .9); _fotos.pop_front(); _ft += 1; _posto = false
	if _fotos.is_empty(): Jogo.sai()
func _exit_tree() -> void:
	espera_danca(); if rd and Rede.corrida == rd: Rede.corrida = null
	if rd and Jogo.movel(): Engine.max_physics_steps_per_frame = 4
	Engine.time_scale = 1.0
	if get_viewport(): get_viewport().disable_3d = false
	RenderingServer.global_shader_parameter_set("molhado", 0.0)
