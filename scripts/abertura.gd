extends Node3D
## Abertura "A rua é da gente" (roteiro em docs/abertura.md): onze planos em tempo real, com os karts e as ruas do próprio jogo.
## Quem manda no tempo é o som (sons/abertura.ogg, feito por tools/12_abertura.py); os tempos vêm de dados/abertura.json.
const PALCOS := {"aurora": "pontes", "jaqueira": "jaqueira", "olinda": "olinda", "mangue": "via_mangue", "praia": "boa_viagem"}
const ROSA := Vector3(77.25, 2.48, -.37)      # rosa dos ventos do Marco Zero
var D: Dictionary; var P: Dictionary; var C := 1.58
var t := 0.0; var _ant := -1.0; var dt := 0.0
var cam: Camera3D; var ra: Pista; var lugar := {}; var _onde := ""; var fx: Efeitos
var karts := {}; var pes := {}; var _som: AudioStreamPlayer; var _tela: Control; var _trem: ColorRect
var _segura := 0.0; var _aviso := 0.0; var _fim := false; var _pronto := false; var pulos := false
var parado := false      # nos testes o tempo é posto à mão
var _lona: MeshInstance3D; var _chave: Node3D; var _painel: Node3D; var _lata: MeshInstance3D; var _somb: MeshInstance3D; var _aves: MultiMeshInstance3D; var _chapeu: Node3D; var _moedas := []; var _barra: Node3D; var _caixa_som: Node3D; var _padaria: Node3D; var _sino: Node3D; var _luz: OmniLight3D; var _fitas: MultiMeshInstance3D; var _barbatana: MeshInstance3D
signal acabou
signal montou
var feito := 0.0      # quanto já foi montado, de 0 a 1; a tela de carga acompanha

func _ready() -> void:
	D = JSON.parse_string(FileAccess.get_file_as_string("res://dados/abertura.json")); P = D.planos; C = D.compasso; Som.para_tudo(); Jogo.hora = "por"
	cam = Camera3D.new(); add_child(cam); cam.far = 2600.0; cam.near = .06; cam.current = true; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var so: PackedStringArray = String(Jogo.args.get("palcos", "recife," + ",".join(PALCOS.keys()))).split(",")      # --palcos=olinda,mangue: o filme é gravado em partes, cada uma só com o que mostra
	if "recife" in so: ra = _palco("recife_antigo", "")
	else: ra = _palco(PALCOS[so[0]], so[0]); add_child(ra)
	lugar[""] = ra
	# Um pedaço por quadro. Tudo de uma vez enche a fila de materiais do Godot e ele trava, à espera de threads que já estão todas ocupadas.
	await _respira(ra)
	for k: String in PALCOS:
		if not k in so: continue
		lugar[k] = _palco(PALCOS[k], k); _vai_para(k); await _respira(lugar[k])
	_vai_para("")
	for b in ra.find_children("barreira*", "MeshInstance3D", true, false): b.visible = false
	fx = Efeitos.new(); add_child(fx); fx.prepara(0.0); _coisas()
	var filme: bool = Jogo.args.has("filme")      # no filme cada um só é carregado quando entra em cena
	if not filme: for id: String in Jogo.PILOTOS: _kart(id); await _respira(null)
	_kart("menino")
	if not filme: for id in ["menino", "amandinha", "passinho", "passista", "mel", "capivara", "governo", "ursa", "sahur", "galo", "boneco"]: _pe(id); await _respira(null)
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); _trem = ColorRect.new(); _trem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _trem.mouse_filter = Control.MOUSE_FILTER_IGNORE; var ms := ShaderMaterial.new(); ms.shader = load("res://shaders/tremor.gdshader"); _trem.material = ms; cl.add_child(_trem)
	_tela = Control.new(); _tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _tela.mouse_filter = Control.MOUSE_FILTER_IGNORE; _tela.draw.connect(_des); cl.add_child(_tela)
	_som = AudioStreamPlayer.new(); _som.stream = load("res://sons/abertura.ogg"); add_child(_som); var v := maxf(maxf(Jogo.cfg.musica, Jogo.cfg.efeitos), Jogo.cfg.narracao); _som.volume_db = linear_to_db(maxf(v, .0001))
	if Jogo.args.has("abre_teste"): parado = true; _pronto = true; montou.emit(); return
	# um instante de cada plano passa pela tela ainda debaixo da carga: assim nada engasga nos cortes
	for k: String in P: if k != "fim": mostra(P[k] + 1.2, .0); await get_tree().process_frame
	mostra(0.0, 0.0); feito = 1.0; montou.emit(); await get_tree().create_timer(.4).timeout; _som.play(); _pronto = true
func _respira(p: Pista) -> void:
	feito = minf(feito + 1.0 / 38.0, .97)
	if Jogo.args.has("rastro"): print("etapa ", feito, " ", Time.get_ticks_msec())
	if p == null: cam.look_at_from_position(Vector3(0, 60, 0), Vector3(1, 160, 0)); await get_tree().process_frame; return      # olha para o céu: só o material novo pesa
	cam.look_at_from_position(p.ponto(60.0) + Vector3.UP * 3.0, p.ponto(90.0) + Vector3.UP); await get_tree().process_frame; await get_tree().process_frame
func _palco(id: String, nome: String) -> Pista:
	var p := Pista.new(); p.id = id; p.palco = nome; var c: Node3D = (load("res://modelos/pista_%s.glb" % id if nome == "" else "res://modelos/abre_%s.glb" % nome) as PackedScene).instantiate(); c.name = "Cenario"; p.add_child(c); add_child(p); p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if nome != "": remove_child(p)
	return p
func _exit_tree() -> void:
	for k in lugar: if is_instance_valid(lugar[k]) and not lugar[k].is_inside_tree(): lugar[k].free()
func _vai_para(k: String) -> void:
	if _onde == k: return
	remove_child(lugar[_onde]); _onde = k; add_child(lugar[k]); move_child(lugar[k], 0); (lugar[k] as Pista).luz_geral()
func aqui() -> Pista: return lugar[_onde]

# ---------------------------------------------------------------- elenco
func _kart(id: String) -> void:
	var n: Node3D = (load("res://modelos/kart_%s.glb" % id) as PackedScene).instantiate(); Visual.veste(n); add_child(n); n.scale = Vector3.ONE * 1.12; n.visible = false; var r := []
	for q in ["roda_fe", "roda_fd", "roda_te", "roda_td"]: r.append(n.find_child(q, true, false))
	var j := []; var ps: float = [.0, .5, 1.0, 1.0][int(Jogo.cfg.qualidade)]
	for s in [-1.0, 1.0]: var f := Efeitos.jato("fogo", 14); f.position = Vector3(s * .32, .66, 1.30); n.add_child(f); j.append(f)
	if ps > 0.0: var f := Efeitos.jato("pneu", int(26 * ps)); f.position = Vector3(0, .12, .95); n.add_child(f); j.append(f)
	karts[id] = {"n": n, "g": Gesto.new(n, id), "r": r, "a": 0.0, "j": j, "on": false}
func _pe(id: String) -> void: var h := Node3D.new(); add_child(h); var d := Dancarino.new(id); d.set_process(false); h.add_child(d); h.visible = false; pes[id] = {"h": h, "d": d, "on": false}
func _em_pe(id: String) -> Dictionary:      # no filme cada um é carregado na hora em que aparece
	if not pes.has(id): _pe(id)
	return pes[id]
## Kart em cena: posição, direção (frente é -z girado de yaw), velocidade para girar as rodas e o que o piloto faz
func kart(id: String, p: Vector3, yaw: float, vel := 0.0, o := {}) -> Node3D:
	if not karts.has(id): _kart(id)
	var k: Dictionary = karts[id]; var n: Node3D = k.n; k.on = true; n.visible = true; n.basis = o.get("base", Basis(Vector3.UP, yaw)).scaled(Vector3.ONE * 1.12 * o.get("esc", 1.0)); n.position = p; k.a -= vel * dt / .30
	for i in 4: if k.r[i]: (k.r[i] as Node3D).basis = Basis(Vector3.UP, o.get("vol", 0.0) * .5 if i < 2 else 0.0) * Basis(Vector3.RIGHT, k.a)
	var g: Gesto = k.g; g.quer = o.get("festa", false); g.fixa = o.get("pose", {}); if o.has("pose"): g.quer = true; g.festa = 1.0
	var vib := sin(t * 47.0 + id.length()) * .004 * (1.0 if vel > .5 else .4); g.anima(dt, o.get("vol", 0.0), Vector3(o.get("inc", 0.0), 0, -o.get("vol", 0.0) * .10), o.get("cab", Vector3(0, o.get("vol", 0.0) * .25, 0)), vib)
	for i in k.j.size(): (k.j[i] as GPUParticles3D).emitting = (o.get("fogo", false) if i < 2 else o.get("po", vel > 6.0))
	return n
func rua(id: String, s: float, lat: float, vel := 0.0, o := {}) -> Node3D:
	var b := aqui().base_em(s, lat); o = o.duplicate(); o["base"] = b.basis * Basis(Vector3.UP, o.get("gira", 0.0)); return kart(id, b.origin + Vector3.UP * .03, 0.0, vel, o)
func pe(id: String, p: Vector3, yaw: float, o := {}) -> Node3D:
	if not pes.has(id): _pe(id)
	var q: Dictionary = pes[id]; var h: Node3D = q.h; var d: Dancarino = q.d; q.on = true; h.visible = true; h.position = p; h.basis = (o.get("base", Basis()) as Basis) * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.12 * o.get("esc", 1.0)); d.anda = o.get("anda", 0.0); d.pulo_ = o.get("pulo", 0.0); d.senta = o.get("senta", 0.0); d.gesto.fixa = o.get("pose", {"me": Vector3(.16, -.86, -.12)}) if d.anda >= 0.0 else {}; d.anima(dt); return h
static func virado(de: Vector3, para: Vector3) -> float: var v := para - de; return atan2(-v.x, -v.z)
func uma(quando: float) -> bool: return _ant < quando and t >= quando
func onda(a: float, b: float) -> float: return smoothstep(a, b, t)
func olha(de: Vector3, para: Vector3, fov := 40.0, mao := .5) -> void:
	var tr := Vector3(sin(t * 1.3) + .5 * sin(t * 2.9 + 1), sin(t * 1.7 + 2) + .4 * sin(t * 3.7), sin(t * 1.1 + 4)) * .012 * mao; cam.fov = fov; cam.look_at_from_position(de + tr, para + tr * 2.2)
func rs(s: float, lat: float, alt := 0.0) -> Vector3: return aqui().ponto(s, lat) + Vector3.UP * alt

# ---------------------------------------------------------------- objetos de cena
func _bloco(pai: Node3D, m: Mesh, p: Vector3, cor: Color, rug := .7, metal := 0.0) -> MeshInstance3D:
	var mt := StandardMaterial3D.new(); mt.albedo_color = cor; mt.roughness = rug; mt.metallic = metal; var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.position = p; pai.add_child(i); return i
static func _cx(v: Vector3) -> BoxMesh: var b := BoxMesh.new(); b.size = v; return b
static func _cl(r: float, h: float, r2 := -1.0) -> CylinderMesh: var b := CylinderMesh.new(); b.bottom_radius = r; b.top_radius = r if r2 < 0.0 else r2; b.height = h; b.radial_segments = 28; return b
func _no() -> Node3D: var n := Node3D.new(); n.visible = false; add_child(n); return n
func _coisas() -> void:
	_somb = MeshInstance3D.new(); _somb.mesh = Visual.malha("item_sombrinha"); _somb.visible = false; add_child(_somb)
	_lona = MeshInstance3D.new(); _lona.visible = false; add_child(_lona)
	_lata = _bloco(self, _cl(.075, .20), Vector3.ZERO, Color("#c9362b"), .3, .6); _lata.visible = false
	_chave = _no(); var ouro := Color("#d9b04a"); _bloco(_chave, _cx(Vector3(.016, .10, .05)), Vector3(0, .0, 0), Color("#c8ccd2"), .25, .9); var to := TorusMesh.new(); to.inner_radius = .035; to.outer_radius = .05; var a := _bloco(_chave, to, Vector3(0, .09, 0), ouro, .25, .9); a.rotation = Vector3(0, 0, PI / 2)
	for i in 8: var c := _bloco(_chave, _cl(.055, .012, .004), Vector3(.012, -.075, .035), Des.FREVO[i % 4], .6); c.scale = Vector3(1, 3.2, 1); c.rotation.y = i * TAU / 8; c.visible = i < 1      # chaveiro: uma sombrinha
	_painel = _no(); _bloco(_painel, _cl(.052, .06), Vector3(0, -.055, 0), Color("#c9ccd2"), .25, .9); _bloco(_painel, _cx(Vector3(.17, .10, .13)), Vector3(0, -.13, 0), Color("#7a2f1a"), .5, .2); _bloco(_painel, _cl(.035, .22), Vector3(0, -.27, 0), Color("#8b9098"), .4, .7)
	_bloco(_chave, _cl(.006, .12), Vector3(.012, -.10, .035), ouro, .4, .6); _bloco(_chave, _cl(.062, .014), Vector3(.012, -.094, .035), Des.FREVO[1], .6)
	_chapeu = _no(); _bloco(_chapeu, _cl(.40, .03), Vector3(0, .30, 0), Color("#1d1a22")); _bloco(_chapeu, _cl(.20, .30, .25), Vector3(0, .15, 0), Color("#1d1a22")); _bloco(_chapeu, _cl(.215, .05, .225), Vector3(0, .22, 0), Color("#c42a2a")); _bloco(_chapeu, _cl(.235, .012), Vector3(0, .312, 0), Color("#08070a"))
	for i in 14: var m := MeshInstance3D.new(); m.mesh = Visual.malha("item_moeda"); m.scale = Vector3.ONE * .42; m.visible = false; add_child(m); _moedas.append(m)
	_barra = _no(); for s in [-1.1, 1.1]: _bloco(_barra, _cl(.035, 1.0), Vector3(s, .5, 0), Color("#e9e4da"), .4)
	for y in [.72, .98]: var b := _bloco(_barra, _cl(.032, 2.5), Vector3(0, y, 0), Color("#b9824a"), .45); b.rotation.z = PI / 2
	_caixa_som = _no(); _bloco(_caixa_som, _cx(Vector3(.62, .95, .45)), Vector3(0, .475, 0), Color("#17181d"), .6)
	for q in [[.30, .21], [.70, .13]]: var f := _bloco(_caixa_som, _cl(q[1], .02), Vector3(0, q[0], .232), Color("#ff2f92") if q[1] > .2 else Color("#19d3e6"), .4); f.rotation.x = PI / 2; var g := _bloco(_caixa_som, _cl(q[1] * .82, .03), Vector3(0, q[0], .234), Color("#26272e"), .5); g.rotation.x = PI / 2
	_padaria = _no(); for i in 8: var f := _bloco(_padaria, _cx(Vector3(.45, .03, 1.5)), Vector3(-1.575 + i * .45, 2.55, .62), Color("#f4efe4") if i % 2 else Color("#d8342c")); f.rotation.x = .42
	_bloco(_padaria, _cx(Vector3(3.6, .62, .10)), Vector3(0, 3.18, .0), Color("#17408f")); var l := Label3D.new(); l.text = "PADARIA"; l.font = Visual.fonte_titulo(); l.font_size = 96; l.pixel_size = .0048; l.outline_size = 0; l.position = Vector3(0, 3.18, .056); l.modulate = Color("#ffd21a"); l.shaded = true; _padaria.add_child(l)
	_sino = _no(); for s in [-.42, .42]: _bloco(_sino, _cl(.04, 1.5), Vector3(s, .75, 0), Color("#6a4326"))
	var tr := _bloco(_sino, _cl(.045, 1.0), Vector3(0, 1.5, 0), Color("#6a4326")); tr.rotation.z = PI / 2; var pn := Node3D.new(); pn.name = "Pendulo"; pn.position = Vector3(0, 1.48, 0); _sino.add_child(pn); var br := Color("#d99a35")
	for q in [[.28, .05, .25, -.44], [.25, .16, .17, -.335], [.17, .13, .08, -.19], [.03, .12, .03, -.07]]: _bloco(pn, _cl(q[0], q[1], q[2]), Vector3(0, q[3], 0), br, .28, .85)
	_aves = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Visual.malha("obj_ave"); mm.instance_count = 54; _aves.multimesh = mm; var ma := ShaderMaterial.new(); ma.shader = load("res://shaders/ave.gdshader"); _aves.material_override = ma; _aves.visible = false; _aves.custom_aabb = AABB(Vector3(-900, -10, -900), Vector3(1800, 200, 1800)); add_child(_aves)
	_fitas = MultiMeshInstance3D.new(); mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var tri := PrismMesh.new(); tri.size = Vector3(.26, .30, .012); var mb := StandardMaterial3D.new(); mb.vertex_color_use_as_albedo = true; mb.cull_mode = BaseMaterial3D.CULL_DISABLED; mb.roughness = .9; tri.material = mb; mm.mesh = tri; mm.instance_count = 44; for i in 44: mm.set_instance_color(i, Efeitos.FESTA[i % 6])
	_fitas.multimesh = mm; _fitas.visible = false; _fitas.custom_aabb = AABB(Vector3(-900, -10, -900), Vector3(1800, 200, 1800)); add_child(_fitas)
	_barbatana = _bloco(self, PrismMesh.new(), Vector3.ZERO, Color("#5b7286"), .35); (_barbatana.mesh as PrismMesh).size = Vector3(1.15, .95, .13); (_barbatana.mesh as PrismMesh).left_to_right = .85; _barbatana.visible = false
	_luz = OmniLight3D.new(); _luz.light_color = Color(1, .72, .4); _luz.omni_range = 7.0; _luz.light_energy = 0.0; add_child(_luz)
## A lona cai em cima do kart: altura do modelo em cada ponto da malha, alisada como pano pesado.
func _faz_lona() -> void:
	var nx := 40; var nz := 52; var H := PackedFloat32Array(); H.resize(nx * nz); var n: Node3D = karts.menino.n; var x0 := -1.25; var z0 := -1.75; var px := 2.5 / (nx - 1); var pz := 3.5 / (nz - 1)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not (String(mi.name) == "chassi" or String(mi.name).begins_with("roda") or String(mi.name) == "volante"): continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: var q := (mi.position + v) * 1.12; var i := roundi((q.x - x0) / px); var j := roundi((q.z - z0) / pz); if i >= 0 and i < nx and j >= 0 and j < nz: H[j * nx + i] = maxf(H[j * nx + i], q.y)
	var H0 := H.duplicate(); for j in range(1, nz - 1): for i in range(1, nx - 1): var k := j * nx + i; for q in [-1, 1, -nx, nx, -nx - 1, -nx + 1, nx - 1, nx + 1]: H[k] = maxf(H[k], H0[k + q])
	var F := H.duplicate()
	for vez in 46:
		var G := F.duplicate()
		for j in range(1, nz - 1): for i in range(1, nx - 1): var k := j * nx + i; G[k] = maxf(H[k], (F[k - 1] + F[k + 1] + F[k - nx] + F[k + nx]) * .25 - .003)
		F = G
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz: for i in nx: st.add_vertex(Vector3(x0 + i * px, F[j * nx + i] + .05, z0 + j * pz))
	for j in nz - 1: for i in nx - 1: var a := j * nx + i; for q in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]: st.add_index(q)
	st.generate_normals(); _lona.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/lona.gdshader"); _lona.material_override = m; _lona.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(8, 5, 6))

# ---------------------------------------------------------------- tempo
func _process(d: float) -> void:
	if parado or _tela == null: return
	Jogo._parado = 0.0      # no celular, tela sem toque cai para 30 quadros; a abertura não
	if _pronto and not _fim:
		var q := t + d
		if _som.playing: var a := _som.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency(); q = a if absf(a - t) > .12 else lerpf(t + d, a, .08)
		mostra(maxf(q, t), minf(maxf(q - t, 0.0), .1))
	var ap := Input.is_anything_pressed(); _segura = _segura + d if ap else 0.0; _aviso = 3.0 if ap else maxf(0.0, _aviso - d)
	if _pronto and not _fim and (_segura > .5 and t < P.titulo + 2.0 or t > P.fim - 2.2 and ap or t > P.fim + 9.0): _sai()
	_tela.queue_redraw()
func _sai() -> void:
	_fim = true; pulos = t < P.titulo; Jogo.cfg.viu_abertura = true; Jogo.salva(); acabou.emit(); await RenderingServer.frame_post_draw; Jogo.sai_da_abertura(get_viewport().get_texture().get_image(), _som)
func plano() -> String:
	var r := "calor"
	for k in P: if k != "fim" and t >= P[k]: r = k
	return r
## Desenha o instante t. Tudo é função do tempo; só os gestos dos pilotos acumulam dt.
func mostra(tt: float, d: float) -> void:
	_ant = t; t = tt; dt = d; if _lona.mesh == null: _faz_lona()
	for k in karts: karts[k].on = false
	for k in pes: pes[k].on = false
	for o: Node3D in [_somb, _lona, _chave, _painel, _lata, _aves, _chapeu, _barra, _caixa_som, _padaria, _sino, _fitas, _barbatana]: o.visible = false
	for m: Node3D in _moedas: m.visible = false
	_neb = 1.0; _luz.light_energy = 0.0; _trem.visible = false; call("_p_" + plano())
	for k in karts: if not karts[k].on and karts[k].n.visible: karts[k].n.visible = false
	for k in pes: if not pes[k].on: pes[k].h.visible = false
	# a cidade começa quase sem cor; o ronco devolve a cor
	var e := aqui().ambiente; e.adjustment_saturation = lerpf(.22, 1.0, onda(14.62, 15.4)); e.adjustment_contrast = lerpf(.94, 1.0, onda(14.62, 15.4)); var fc := -cam.global_basis.z; var ds := aqui().sol.basis.z; aqui().dourado = smoothstep(.45, .92, Vector2(fc.x, fc.z).normalized().dot(Vector2(ds.x, ds.z).normalized())) * (1.0 - smoothstep(.45, .8, -fc.y)); aqui().aplica_dourado(); var du: float = aqui().dourado; e.fog_density = aqui()._den0 * (1.0 - .45 * du) * _neb; e.volumetric_fog_density = aqui()._nev0 * (1.0 - .45 * du) * _neb; e.tonemap_exposure = aqui()._exp0 * (1.0 - .07 * du) * (1.0 - .16 * (1.0 - _neb))
	if ra.vida: ra.vida.visible = t > P.boa_vista
	ra.plateia(t > P.boa_vista); if _onde in ["aurora", "jaqueira"]: aqui().plateia(false)

## Sombrinha aberta no chão: apoia o punho e as ponteiras, como uma de verdade, e rola em volta do punho sem escorregar até parar em duas ponteiras.
## Medidas do modelo, ao longo da haste: do meio ao punho, do meio à roda das ponteiras e o raio dela; bolas do punho e da ponteira.
const PISO := 2.424; const PUNHO := .46; const RODA := .11; const ABA := .7236; const BOLA_P := .034; const BOLA_A := .020
func pousa(p: Vector3, inst: float, esc := 1.5) -> Transform3D:
	var x := clampf(inst / 5.6, 0.0, 1.0); var az := deg_to_rad(212.0) + 2.0 * pow(1.0 - x, 2.3) + .035 * sin(inst * 2.1) * exp(-inst * .5)
	var h := Vector3(cos(az), 0, -sin(az)); var gira := PI / 8.0 - 1.237 * (az - deg_to_rad(212.0)); var r := ABA * cos(wrapf(gira, -PI / 8.0, PI / 8.0)); var d := PUNHO + RODA
	var g := acos((BOLA_P - BOLA_A) / sqrt(r * r + d * d)) - atan2(d, r); var a := h * cos(g) + Vector3.UP * sin(g); var u := h * sin(g) - Vector3.UP * cos(g)
	var reta := Transform3D(Basis(Vector3.BACK, -.2), Basis(Vector3.BACK, -.2) * Vector3(0, -.45, 0))      # o modelo nasce inclinado: põe a haste em pé
	return Transform3D(Basis(u, a, u.cross(a)) * Basis(Vector3.UP, gira) * Basis.from_scale(Vector3.ONE * esc), p + (Vector3.UP * BOLA_P + a * PUNHO) * esc) * reta
func _p_calor() -> void:
	_vai_para(""); var u := onda(0.0, 8.0); _trem.visible = Jogo.avancado() or int(Jogo.cfg.qualidade) > 1; (_trem.material as ShaderMaterial).set_shader_parameter("forca", .32)
	_somb.visible = true; _somb.transform = pousa(Vector3(74.0, PISO, 7.2), t)
	kart("menino", Vector3(72.0, 2.5, -4.6), 0.0); _so_carro("menino"); _poe_lona(0.0)
	olha(Vector3(62.4, 2.86 + .40 * u, 2.0), Vector3(138.7, 7.1 + .7 * u, 26.2), 18.0, .22)      # a Torre de Cristal à esquerda e a sombrinha no terço da direita
func _so_carro(id: String) -> void: for q in ["piloto", "cabeca", "braco_e", "braco_d", "ante_e", "ante_d", "mao_e", "mao_d"]: var n: Node3D = karts[id].n.find_child(q, true, false); if n: n.visible = false
func _poe_lona(p: float) -> void: _lona.visible = p < 1.0; _lona.position = Vector3(72.0, 2.5, -4.6); (_lona.material_override as ShaderMaterial).set_shader_parameter("puxa", p)
func _p_chave() -> void:
	_vai_para(""); var K := Vector3(72.0, 2.5, -4.6); kart("menino", K, 0.0); _so_carro("menino"); var tp := smoothstep(10.72, 11.75, t); _poe_lona(tp); _lona.visible = true
	var ini := K + Vector3(6.6, 0, 2.6); var fim := K + Vector3(1.75, 0, .25); var a := clampf((t - 8.0) / 2.35, 0, 1); var p := ini.lerp(fim, a); var anda := 1.75 if a < 1.0 else 0.0
	# chuta a latinha três vezes; na última ela bate no kart
	var L := [ini.lerp(fim, .14) + Vector3(-.5, 0, 0), ini.lerp(fim, .40) + Vector3(-.4, 0, -.3), ini.lerp(fim, .70) + Vector3(-.3, 0, .2), K + Vector3(1.15, 0, .1), K + Vector3(1.6, 0, -1.3)]; var T := [8.35, 9.05, 9.75, 9.95, 10.6]; var lp: Vector3 = L[0]
	for i in 4: if t >= T[i]: var f := clampf((t - T[i]) / (T[i + 1] - T[i]), 0, 1); lp = L[i].lerp(L[i + 1], 1.0 - pow(1.0 - f, 1.8)) + Vector3.UP * absf(sin(f * PI * 2.0)) * .26 * (1.0 - f)
	_lata.visible = true; _lata.position = lp + Vector3.UP * .08; _lata.rotation = Vector3(t * 9.0 * (1.0 if t < 10.6 else 0.0), .6, PI / 2)
	var yaw := virado(p, K + Vector3(0, 0, .1)) if a >= 1.0 else virado(ini, fim); var pose := {"me": Vector3(.16, -.84, -.1 - .28 * sin(t * 11.0) * (1.0 if anda > 0.0 else 0.0)), "md": Vector3(.16, -.84, -.1 + .28 * sin(t * 11.0) * (1.0 if anda > 0.0 else 0.0)), "cab": Vector3(-.18 if a < 1.0 else 0.0, 0, 0)}
	if t > 10.45: var g := smoothstep(10.45, 10.72, t); var pu := smoothstep(10.75, 11.3, t) * (1.0 - smoothstep(11.5, 11.9, t)); pose.me = Vector3(.16, -.84, -.1).lerp(Vector3(.10, -.10, -.90), g).lerp(Vector3(.55, .55, .10), pu); pose.md = Vector3(.16, -.84, -.1).lerp(Vector3(.10, -.10, -.90), g).lerp(Vector3(.75, .35, .25), pu); pose.tor = Vector3(.16 * pu, -.5 * pu, 0); var so := smoothstep(11.9, 12.1, t); pose.me = (pose.me as Vector3).lerp(Vector3(.16, -.84, -.12), so); pose.md = (pose.md as Vector3).lerp(Vector3(.16, -.84, -.12), so)
	if t > 11.75: pose.cab = Vector3(0, 1.0 * (smoothstep(11.75, 11.92, t) - 2.0 * smoothstep(12.12, 12.34, t) + smoothstep(12.5, 12.62, t)), 0)
	if t < 12.55: pe("menino", p, yaw, {"anda": anda, "pose": pose}); olha(K + Vector3(4.5 - .4 * a, 1.15, -4.4), K + Vector3(.95 + 1.5 * (1.0 - a), .80, .15), 42.0, .7)
	else: _perto_da_chave(K)
func _perto_da_chave(K: Vector3) -> void:
	_lona.visible = false; var gira := smoothstep(14.28, 14.42, t); var v: Vector3 = K + Vector3(.34, .87, -.37); _chave.visible = true; _chave.transform = Transform3D(Basis(Vector3.RIGHT, -.50) * Basis(Vector3.UP, .5 + gira * 1.4), v); _painel.visible = true; _painel.transform = Transform3D(Basis(Vector3.RIGHT, -.50), v)
	var vai := smoothstep(13.3, 14.15, t); pe("menino", K + Vector3(1.24, 0, -.42), PI * .5 + .05, {"pose": {"me": Vector3(.16, -.8, -.2), "md": Vector3(-.10, -.42, -.55).lerp(Vector3(-.06, -.26, -.82), vai), "tor": Vector3(-.24 - .10 * vai, .15, 0), "cab": Vector3(-.16 + .20 * gira, .10, .05)}})
	var sus := smoothstep(14.62, 14.72, t) * (1.0 - smoothstep(14.8, 15.4, t)); olha(K + Vector3(-.62 + .10 * onda(12.55, 14.3), 1.50, -1.22), K + Vector3(.72, 1.12, -.34), 50.0 - 6.0 * onda(12.55, 14.3), .5 + 6.0 * sus)
func _p_ronco() -> void:
	_vai_para(""); var K := Vector3(72.0, 2.5, -4.6)
	if t < 14.62: kart("menino", K, 0.0); _so_carro("menino"); _perto_da_chave(K); return
	if t < 16.1:      # o escapamento cospe fogo; tudo se arrepia
		var f := t < 15.7; var tr := .02 * sin(t * 90.0) * (1.0 - onda(15.0, 16.0)); var n := kart("menino", K + Vector3(0, absf(tr), 0), 0.0, 0.0, {"fogo": f}); _so_carro("menino"); n.rotation.z = tr; if uma(14.64): fx.estoura("faisca", K + Vector3(.36, .75, 1.5), Vector3(0, .4, 1)); fx.estoura("fumo", K + Vector3(0, .8, 1.7), Vector3(0, .5, 1))
		pe("menino", K + Vector3(1.9, 0, -.7), PI * .5, {"pulo": .10 * absf(sin((t - 14.6) * 9.0)) * (1.0 - onda(15.2, 15.6)), "pose": {"me": Vector3(.7, .55, -.2), "md": Vector3(.7, .55, -.2), "cab": Vector3(.15, 0, 0)}}); _luz.position = K + Vector3(0, 1.0, 1.7); _luz.light_energy = 5.0 * float(f) * (.7 + .3 * sin(t * 60.0))
		olha(K + Vector3(-2.0 - .3 * onda(14.6, 16.1), .95, 4.4), K + Vector3(.35, .85, .5), 42.0, 1.0 + 9.0 * (1.0 - onda(14.65, 15.5))); return
	_neb = .35; var u := clampf((t - 16.1) / (P.boa_vista - 16.1), 0, 1); var w := u * u * (3.0 - 2.0 * u) * .55 + u * .45; var cv := Curve3D.new()
	for q in [Vector3(84, 4.2, 8), Vector3(48, 15, -4), Vector3(-20, 30, 2), Vector3(-105, 33, -22), Vector3(-186, 27, -42)]: cv.add_point(q, Vector3(18, 0, 3) if q.x < 80 else Vector3.ZERO, Vector3(-18, 2, -3))
	var L := cv.get_baked_length(); var o := cv.sample_baked(w * L, true); var al := cv.sample_baked(minf(w * L + 34.0, L), true) if w * L + 34.0 < L else o + Vector3(-34, -5, -8); olha(o, al + Vector3(0, -15.0 - 6.0 * u, 0), 60.0, 1.2); _bando(o, (al + Vector3(0, -11.0 - 6.0 * u, 0) - o).normalized())
func _bando(o: Vector3, d: Vector3) -> void:
	_aves.visible = true; var r := RandomNumberGenerator.new(); r.seed = 4; var l := d.cross(Vector3.UP).normalized()
	for i in 54: var f := r.randf_range(4.0, 40.0); var x := r.randf_range(-1, 1); var y := r.randf_range(-1, 1); var q := o + d * (f + 2.0 * sin(t * .9 + i)) + l * x * (1.6 + f * .52) + Vector3.UP * (y * f * .24 - f * .06 + .3 * sin(t * 2.1 + i * 1.7)); var h := Vector3(d.x, d.y * .4, d.z).normalized().rotated(Vector3.UP, .25 * sin(t * .8 + i)); _aves.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(h, Vector3.UP.rotated(h, .4 * sin(t + i * 2.0))).scaled(Vector3.ONE * 1.25), q))
func _p_boa_vista() -> void:
	_vai_para("aurora"); var m: float = P.boa_vista + 2.0 * C; var s0 := 30.0; var b := aqui().base_em(s0); var fr := -b.basis.z; var lado := b.basis.x; var y0 := virado(Vector3.ZERO, -lado)
	if t < m:      # Amandinha: prepara, gira na ponta e termina o giro já sentada no kart
		var g: Dancarino = _em_pe("amandinha").d; var o := rs(s0, 6.9, .16); _barra.visible = true; _barra.transform = Transform3D(Basis(b.basis.x, Vector3.UP, b.basis.z) * Basis(Vector3.UP, PI / 2), rs(s0, 7.75, .16)); var tr: float = P.boa_vista + 2.35
		if uma(P.boa_vista): g.gesto.t = .72
		if t < tr: pe("amandinha", o, y0, {"anda": -1.0})
		else: var f := 1.0 - pow(1.0 - clampf((t - tr) / .75, 0, 1), 2.0); kart("amandinha", o.lerp(rs(s0, 4.6, .03), f), y0 + PI * 2.6 * (1.0 - f) - f * .55, 3.0, {"vol": .3}); if uma(tr): fx.estoura("petalas", o + Vector3.UP * .8)
		var an: float = (t - P.boa_vista) * -.30 + .32; olha(o + (-lado * cos(an) + fr * sin(an)) * 4.3 + Vector3.UP * (.75 + .1 * (t - P.boa_vista)), o + Vector3.UP * .92, 38.0, .5)
	else:
		var o := rs(s0 + 16.0, 6.6, .16); if uma(m): _em_pe("passinho").d.gesto.t = 0.0
		pe("passinho", o, y0, {"anda": -1.0}); _caixa_som.visible = true; var gr := 1.0 + .06 * pow(absf(cos((t - m) / C * TAU)), 6.0); _caixa_som.transform = Transform3D(Basis(Vector3.UP, y0 + PI + .35).scaled(Vector3(1, gr, 1)), rs(s0 + 17.5, 7.2, .16)); kart("passinho", rs(s0 + 13.4, 5.0, .04), y0 + 1.1); _so_carro("passinho")
		var a := onda(m, m + 3.2); olha(o - lado * (3.7 - .5 * a) + fr * (1.3 - 1.9 * a) + Vector3.UP * .42, o + Vector3.UP * .86, 42.0, .8)
func _p_jaqueira() -> void:
	_vai_para("jaqueira"); var a := t - float(P.jaqueira); var s0 := 112.0; var b := aqui().base_em(s0); var fr := -b.basis.z; var lado := b.basis.x; var K := rs(s0, 3.4, .03); var H := rs(s0 + .3, 5.7, .16)
	if a < 1.5 * C:      # Mel cochila no volante; o ronco chega, ela abre os olhos e late
		var ac := smoothstep(C * .50, C * .80, a); var au := t - float(P.jaqueira) - C; var la := absf(sin(clampf(au / .36, 0, 1) * PI)) if au > 0.0 else 0.0; kart("mel", K + Vector3.UP * .10 * la, virado(Vector3.ZERO, fr) + .10, 0.0, {"cab": Vector3(lerpf(-.52 + .05 * sin(t * 2.6), .06, ac) + .30 * la, -.55 * ac * (1.0 - smoothstep(C * .85, C, a)), lerpf(.22, 0.0, ac)), "fogo": au > .25})
		pe("capivara", H, virado(Vector3.ZERO, fr) + .35 + .55 * ac, {"pose": {"me": Vector3(.3, -.7, -.2), "md": Vector3(.3, -.7, -.2), "cab": Vector3(0, .12 * sin(t * 31.0) * exp(-absf(a - .6) * 5.0), .20 * sin(t * 34.0) * exp(-absf(a - .6) * 5.0))}}); if uma(P.jaqueira + .5): fx.estoura("agua", H + Vector3.UP * 1.0)
		olha(K + fr * (2.75 - .12 * a) - lado * (1.15 + .15 * a) + Vector3.UP * 1.08, K + Vector3.UP * .92 + lado * .72, 46.0, .5 + 3.0 * la)
	else:
		var v := a - 1.5 * C; var sm := s0 + 13.0 * v * v; if sm < s0 + 45.0: rua("mel", sm, lerpf(3.4, 1.0, smoothstep(.0, .7, v)), 24.0, {"fogo": v < .8, "po": true, "cab": Vector3(.1, 0, 0)})
		var vc := maxf(0.0, v - 1.35); var bo := smoothstep(.45, .7, v) * (1.0 - smoothstep(1.1, 1.3, v)); rua("capivara", s0 - 2.4 + 5.0 * vc * vc, 3.4, 6.0 * vc, {"cab": Vector3(.45 * bo, 0, 0), "po": vc > .1})
		olha(rs(s0 + 4.6, -.7 + .3 * v, .60), rs(s0 - 1.6, 2.7, .82), 50.0 - 10.0 * smoothstep(.7, 1.3, v), 1.0 + 4.0 * (1.0 - smoothstep(.2, .7, v)))
func _p_olinda() -> void:
	_vai_para("olinda"); var a := t - float(P.olinda); var s0 := 1200.0; var b := aqui().base_em(s0); var fr := -b.basis.z; var lado := b.basis.x; var o := rs(s0, 4.9, .12); var ac := smoothstep(2.05, 2.30, a)
	if a < 3.35:      # o Boneco dorme encostado na parede; a Passista bate com a sombrinha
		var yb := virado(Vector3.ZERO, -lado); pe("boneco", o + lado * .25, yb, {"esc": 1.95, "base": Basis(fr, .06 * (1.0 - ac)), "pulo": .18 * sin(clampf((a - 2.05) / .35, 0, 1) * PI), "pose": {"me": Vector3(.16, -.86, -.1).lerp(Vector3(.8, .55, -.2), ac), "md": Vector3(.16, -.86, -.1).lerp(Vector3(.8, .55, -.2), ac), "cab": Vector3(-.42 + .05 * sin(a * 2.2), .15, .25).lerp(Vector3(.18, -.25, 0), ac)}})
		var pp := o - lado * 1.0 - fr * 1.35; var ch := smoothstep(0.0, 1.0, a); var bt := sin(clampf((a - 1.75) / .5, 0, 1) * PI); pe("passista", pp - fr * 2.4 * (1.0 - ch), lerp_angle(virado(Vector3.ZERO, fr), virado(pp, o), ch), {"anda": 2.2 * float(ch < .98), "pose": {"me": Vector3(.5, -.5, -.2), "md": Vector3(.3, .55, -.35).lerp(Vector3(.05, -.35, -.85), bt), "cab": Vector3(.25 * ch, 0, 0)}})
		_somb.visible = true; var mz := _em_pe("passista").d.get("_corpo").find_child("mao_d", true, false) as Node3D; _somb.global_transform = Transform3D(Basis(lado, -.5 - 1.4 * bt) * Basis.from_scale(Vector3.ONE * .95), mz.global_position + Vector3.UP * .28); if uma(P.olinda + 2.03): fx.estoura("batida", o - lado * .7 + Vector3.UP * .5)
		olha(o - lado * 5.4 + fr * (1.6 - .5 * a) - fr * .4 + Vector3.UP * .8, o + Vector3.UP * (1.10 + .42 * ac) - lado * .5, 50.0, .5 + 3.0 * float(a > 2.03 and a < 2.4))
	elif a < 5.55:
		var kp := rs(s0 + 5.0, .6, .04); kart("passista", kp, virado(Vector3.ZERO, fr), 2.0, {"pose": {"me": Vector3(.35, .55, -.35), "md": Vector3(.40, .80 + .1 * sin(t * 9.0), -.15), "tor": Vector3(0, .2 * sin(t * 4.0), .08 * sin(t * 8.0)), "cab": Vector3(.1, 0, .12 * sin(t * 8.0))}})
		pe("boneco", rs(s0 + 1.0, 2.6, .04), virado(Vector3.ZERO, fr), {"esc": 1.95, "anda": 1.6, "pose": {"me": Vector3(.8, .1 + .3 * sin(t * 6.0), -.1), "md": Vector3(.8, .1 - .3 * sin(t * 6.0), -.1)}}); olha(kp + fr * (3.9 - .3 * (a - 3.35)) - lado * .9 + Vector3.UP * .85, kp + Vector3.UP * 1.02 + lado * .25, 40.0, .8)
	else:      # a ladeira inteira desce, com a câmera de costas na frente
		var v := a - 5.55; var s1 := s0 + 13.0 + 13.5 * v; var i := 0
		for q in [["passista", 0.0, -.9], ["boneco", 5.2, 1.4], ["papangu", 9.6, -1.9], ["boi", 13.4, .9], ["maestro", 17.5, -.8]]:
			var x: float = q[2] + .55 * sin(t * 2.0 + i * 2.1); var ent := smoothstep(0.0, 1.0, v * 1.5 - i * .28 + .4); rua(q[0], s1 - q[1], lerpf(4.6 * (1.0 if i % 2 else -1.0), x, ent), 13.5, {"vol": .25 * cos(t * 2.0 + i * 2.1), "esc": 1.25 if q[0] == "boneco" else 1.0, "fogo": i == 0, "festa": q[0] in ["maestro", "boi"]}); i += 1
		_arrasta(s1 - 6.6, 1.4); olha(rs(s1 + 6.8 - .7 * v, .5 * sin(t * 1.1), .62 + .35 * v), rs(s1 - 5.0, 0.0, 1.05), 56.0, 1.8)
## Bandeirinhas que o Boneco levou enroscadas no pescoço
func _arrasta(s: float, lat: float) -> void:
	_fitas.visible = true
	for i in 44: var k := i % 22; var l := -1.0 if i < 22 else 1.0; var f := k / 21.0; var p := rs(s - f * 8.5, lat + l * (.25 + 1.0 * f) + .32 * sin(t * 7.0 - k * .55 + l), lerpf(1.75, .22, pow(f, .6)) + .16 * sin(t * 9.0 - k * .8)); var b := aqui().base_em(s); _fitas.multimesh.set_instance_transform(i, Transform3D(b.basis * Basis(Vector3.UP, PI / 2 + .4 * sin(t * 8.0 - k)) * Basis(Vector3.RIGHT, PI + .5 * sin(t * 11.0 - k * .9)), p))
func _p_pontes() -> void:
	var a := (t - float(P.pontes)) / C
	if a < 1.0:      # o Caranguejo sai da lama buzinando
		_vai_para("mangue"); var v := a * C; var s := 3296.0 + 12.5 * v; var q := clampf(v / .55, 0, 1); var n := rua("caranguejo", s, lerpf(7.6, .5, q), 14.0, {"vol": .5 * (1.0 - q), "gira": -.5 * (1.0 - q), "festa": v > .7}); n.position.y += 1.35 * sin(q * PI) - 1.7 * (1.0 - q); if uma(P.pontes + .03): fx.estoura("agua", rs(3296.5, 6.6, .2)); fx.estoura("fumo", rs(3297, 6.0, .1))
		olha(rs(3305.0 + 2.0 * a, -3.6, .9), n.position + Vector3.UP * .7, 48.0, 1.4)
	elif a < 2.0:      # Tubarão: só a barbatana, depois a onda larga o kart na areia
		_vai_para("praia"); var v := (a - 1.0) * C; var s := 412.0; var mar := -1.0; var q := clampf((v - .45) / .55, 0, 1); var lt := lerpf(24.0, 6.4, q)
		if q <= 0.0: _barbatana.visible = true; _barbatana.transform = Transform3D(Basis(aqui().base_em(s).basis * Basis(Vector3.UP, .25)), rs(s - 6.0 + 9.0 * v, mar * 25.0, 0) * Vector3(1, 0, 1) + Vector3(0, .35, 0))
		else: var n := rua("tubarao", s - 2.0 + 9.0 * (v - .45), mar * lt, 12.0, {"gira": -.9 * (1.0 - q * .4), "festa": q >= 1.0}); n.position.y += 1.6 * sin(q * PI); if uma(P.pontes + C + .45): for i in 3: fx.estoura("agua", rs(s - 2.0 + i, mar * (23.0 - i * 2.0), -1.2))
		olha(rs(s + 9.0, mar * (5.0 - .6 * v), .75), rs(s - 1.0 + 5.0 * v, mar * lerpf(23.0, 9.0, smoothstep(.3, .9, v)), .35), 44.0, 1.2)
	elif a < 4.0:      # a ponte: os dois se medem e aceleram
		_vai_para(""); var v := (a - 2.0) * C; var ar := maxf(0.0, v - 1.55); var s := 880.0 + 11.0 * v + 9.0 * ar * ar; var m := smoothstep(.35, .6, v) * (1.0 - smoothstep(1.35, 1.55, v)); rua("caboclo", s, -1.15, 12.0 + 18.0 * ar, {"cab": Vector3(0, -1.05 * m, 0), "fogo": ar > 0.0}); rua("cangaceira", s + .35, 1.25, 12.0 + 18.0 * ar, {"cab": Vector3(0, 1.05 * m, 0), "fogo": ar > 0.0})
		var sc := 880.0 + 11.0 * v + 6.2 + 1.5 * (1.0 - m) - 2.0 * ar; olha(rs(sc, -1.9 + .8 * v, .92), rs(s, .05, .95), 44.0, 1.3)
	else:      # Zé do Governo larga a fila do pão
		_vai_para("aurora"); var v := (a - 4.0) * C; var s0 := 52.0; var b := aqui().base_em(s0); var fr := -b.basis.z; var lado := b.basis.x; var cor := maxf(0.0, v - 1.72); _padaria.visible = true; _padaria.transform = Transform3D(Basis(Vector3.UP, virado(Vector3.ZERO, lado)), rs(s0, 8.05, .1))
		var o := rs(s0 + 1.0, 6.3, .16); var re := smoothstep(.55, .80, v) * (1.0 - smoothstep(1.35, 1.5, v)); var su := smoothstep(1.45, 1.6, v); pe("governo", o - fr * 5.2 * cor * (1.0 + cor * .6) - lado * minf(cor * 2.0, 1.2), lerp_angle(virado(Vector3.ZERO, lado) + .5, virado(Vector3.ZERO, -fr), smoothstep(1.55, 1.8, v)), {"anda": 3.0 * float(cor > 0.0), "pulo": .12 * sin(clampf((v - 1.45) / .25, 0, 1) * PI), "pose": {"me": Vector3(.16, -.84, -.1).lerp(Vector3(-.25, .10, -.55), re).lerp(Vector3(.4, .3, -.5 + .4 * sin(v * 18.0)), su), "md": Vector3(.16, -.84, -.1).lerp(Vector3(.4, .3, -.5 - .4 * sin(v * 18.0)), su), "cab": Vector3(-.42 * re + .2 * su, .22 * re, 0)}})
		_fila(rs(s0 - .5, 6.5, .16), rs(s0 - 1.6, 6.4, .16), virado(Vector3.ZERO, lado)); olha(o - lado * 5.4 + fr * (1.5 - .5 * v) - fr * 2.6 * cor + Vector3.UP * .95, o + Vector3.UP * 1.42 - fr * (.5 + 3.4 * cor), 50.0, 1.0)
var _gf := []
func _fila(a: Vector3, b: Vector3, yaw: float) -> void:
	if _gf.is_empty(): for i in 2: var m := MeshInstance3D.new(); m.mesh = Visual.malha("obj_passante_%d" % (i + 1)); lugar.aurora.add_child(m); _gf.append(m)
	_gf[0].transform = Transform3D(Basis(Vector3.UP, yaw + PI), a); _gf[1].transform = Transform3D(Basis(Vector3.UP, yaw + PI + .3), b)
const PEDAGIO := [["passista", 0.0, -1.7, 0.0], ["passinho", .4, 1.6, .12], ["capivara", 3.0, 0.0, .5], ["boneco", 3.6, -3.4, .3], ["mel", 3.3, 3.3, .2], ["amandinha", 6.4, -1.8, .55], ["maestro", 6.6, 1.7, .6], ["tubarao", 9.4, 0.0, .7], ["boi", 9.8, -3.4, .8], ["caranguejo", 9.6, 3.3, .7]]
func _p_pedagio() -> void:
	_vai_para(""); var a := t - float(P.pedagio); var su := 62.0; var b := aqui().base_em(su); var fr := -b.basis.z; var lado := b.basis.x; var U := rs(su, 0, .03); var yu := virado(Vector3.ZERO, -fr); var coro := a > 7.6; var br := {"me": Vector3(-.18, -.05, -.45), "md": Vector3(-.10, .06, -.50), "cab": Vector3(0, .12 * sin(a * 2.0), 0)}
	if coro: br = {"me": Vector3(.7, .35, -.4), "md": Vector3(.7, .35, -.4), "cab": Vector3(.1, .2 * sin(a * 9.0), 0)}
	pe("ursa", U, yu, {"pose": br}); _chapeu.visible = true; _chapeu.position = rs(su - 1.7, .1, .04)
	var ff := 1.0 - pow(1.0 - clampf(a / 1.25, 0, 1), 2.2); var n := 0
	for q in PEDAGIO:
		if not Jogo.avancado() and n > 5: break
		var s: float = su - 5.6 - q[1]; var e := 1.0 - pow(1.0 - clampf((a - q[3]) / 1.2, 0, 1), 2.2); rua(q[0], lerpf(s - 17.0, s, e), q[2], 15.0 * (1.0 - e), {"po": a - q[3] > .1 and a - q[3] < 1.1, "festa": coro, "vol": .12 * sin(n * 2.0)}); n += 1
		if n <= 6:      # cada um joga a sua moeda
			var tm: float = D.moedas[n - 1] - .55; var f := clampf((t - tm) / .55, 0, 1); if f > 0.0 and f < 1.0: var m: Node3D = _moedas[n]; m.visible = true; m.transform = Transform3D(Basis(Vector3(1, .3, 0).normalized(), t * 16.0).scaled(Vector3.ONE * .42), rs(s - .2, q[2], 1.35).lerp(_chapeu.position + Vector3.UP * .32, f) + Vector3.UP * sin(f * PI) * 1.3)
	if a > 4.9:
		var e := 1.0 - pow(1.0 - clampf((a - 4.9) / 1.0, 0, 1), 2.0); var ol := smoothstep(5.75, 5.95, a); var ol2 := smoothstep(6.15, 6.35, a); rua("quackbo", lerpf(su - 18.0, su - 2.9, e), 1.15 + 3.4 * (1.0 - e) * float(e < .6) * .2, 12.0 * (1.0 - e), {"cab": Vector3(-.35 * ol * (1.0 - ol2) + .12 * ol2, .42 * ol, 0) if a < 7.6 else Vector3(0, .1, 0)})
	if a < 1.0 or a > 2.95 and a < 5.9: var m := -1.0 if a > 4.7 else 1.0; olha(U + fr * 2.6 - lado * 1.75 * m + Vector3.UP * 1.42, U - fr * 5.0 + lado * .55 * m + Vector3.UP * .62, 50.0, .35)      # troca de ombro para o Quackbo não chegar atrás da La Ursa
	elif a <= 2.95: olha(U - fr * (3.5 - .25 * (a - 1.0)) - lado * .75 + Vector3.UP * .55, U + Vector3.UP * .92, 40.0, .35)
	elif a < 7.55: var q := rs(su - 2.9, 1.15); olha(q + fr * 2.35 + lado * (1.75 - .15 * (a - 5.9)) + Vector3.UP * 1.12, q + Vector3.UP * 1.05 - lado * .18, 36.0, .25)
	else: olha(U + fr * (2.2 + .4 * (a - 7.55)) + lado * 3.3 + Vector3.UP * (1.75 + .2 * (a - 7.55)), U - fr * 4.2 + Vector3.UP * .70 - lado * .2, 58.0, 2.2)
func _p_taco() -> void:
	_vai_para(""); var a := t - float(P.taco); var gl: float = D.galo - P.taco
	if a > gl - .35:      # lá do alto da ponte, o Galo
		var g := a - gl; var k := 7.5; var o := rs(931.0, 0, .0); var ab := smoothstep(-.2, .35, g); var yw := virado(Vector3.ZERO, Vector3(.95, 0, .30)); pe("galo", o, yw, {"esc": k, "pose": {"me": Vector3(.25, -.75, .0).lerp(Vector3(.90, .42 + .12 * sin(t * 9.0), .0), ab), "md": Vector3(.25, -.75, .0).lerp(Vector3(.90, .42 + .12 * sin(t * 9.0), .0), ab), "tor": Vector3(.10 * ab, 0, 0), "cab": Vector3(.22 * ab, 0, .04 * sin(t * 40.0) * ab)}}); if uma(D.galo + .1): fx.estoura("fogos", o + Vector3.UP * 13.0)
		olha(o + Vector3(37.0 - 1.2 * a, .95, 19.0), o + Vector3.UP * (5.2 + .25 * a), 40.0, 1.0 + 3.0 * ab); return
	var s0 := 676.0; var b := aqui().base_em(s0); var fr := -b.basis.z; var lado := b.basis.x; var B: Array = D.batidas; var i := -1
	for q in 3: if t >= B[q]: i = q
	var dg: float = t - B[i] if i >= 0 else 9.0; var na := clampf((a - .15) / 3.0, 0, 1); var o := rs(lerpf(s0 + 12.5, s0 + 4.2, na), -.1, .04); var g := {}; var sob := 0.0
	for q in 3: var u: float = t - B[q]; if u > -.36 and u < .30: sob = smoothstep(-.36, -.08, u) - smoothstep(-.06, .0, u) * 1.35 + smoothstep(.10, .30, u) * .35
	var lev := smoothstep(3.55, 4.05, a) * (1.0 - smoothstep(4.35, 4.72, a)); var toca := smoothstep(4.45, 4.74, a) * (1.0 - smoothstep(4.95, 5.2, a)); g = {"me": Vector3(.25, -.65, -.2), "md": Vector3(.22, -.30, -.60).lerp(Vector3(.15, .75, -.30), clampf(sob, 0, 1)).lerp(Vector3(.10, -.62, -.62), clampf(-sob * 2.8, 0, 1)).lerp(Vector3(.2, .88, .0), lev).lerp(Vector3(.45, .02, -.78), toca), "taco": Vector3(.15, 1, .1).lerp(Vector3(.05, -.9, -.75), clampf(-sob * 2.8, 0, 1)).lerp(Vector3(.1, 1, .5), lev).lerp(Vector3(.75, .35, -.8), toca), "cab": Vector3(-.12 * lev, .25 * toca, .10 * toca)}
	pe("sahur", o, virado(Vector3.ZERO, -fr), {"esc": 1.12, "anda": 1.0 if na < 1.0 and na > 0.0 else 0.0, "pose": g}); _sino.visible = true; _sino.transform = Transform3D(Basis(Vector3.UP, virado(Vector3.ZERO, fr)), rs(s0 + 3.6, 1.35, .04)); var ts: float = t - D.sino; (_sino.get_node("Pendulo") as Node3D).rotation.x = .5 * sin(ts * 9.0) * exp(-ts * 1.3) if ts > 0.0 else 0.0
	_chapeu.visible = true; _chapeu.position = rs(s0 + 1.4, -1.5, .04); var pl := absf(sin(clampf(dg / .45, 0, 1) * PI))
	for q in 9: var m: Node3D = _moedas[q]; m.visible = true; m.transform = Transform3D(Basis(Vector3.UP, q * 1.3) * Basis(Vector3.RIGHT, PI / 2 + dg * 9.0 * float(dg < .45)) * Basis.from_scale(Vector3.ONE * .30), _chapeu.position + Vector3(.13 * cos(q * 2.1), .33 + pl * (.35 + .05 * (q % 4)), .13 * sin(q * 2.1)))
	if i >= 0 and uma(B[i]): fx.estoura("pouso", o - fr * .75 + Vector3.UP * .05); fx.estoura("faisca", o - fr * .75)
	if uma(D.sino): fx.estoura("faisca", rs(s0 + 3.6, 1.3, 1.1))
	var c := clampf((a - .2) / 3.3, 0, 1); var tb := 7.0 * exp(-dg * 7.0) if i >= 0 else 0.0
	if a < 3.95: olha(rs(s0 - 1.6 + 1.5 * c, -1.05 + .3 * c, .38), o + Vector3.UP * (.72 + .28 * c), lerpf(46.0, 36.0, c), .4 + tb)
	else: olha(rs(s0 + .4, -1.0, .95), rs(s0 + 4.0, .55, 1.12), 44.0, .4)
const GRID := ["passista", "quackbo", "ursa", "sahur", "amandinha", "passinho", "boneco", "mel", "caboclo", "cangaceira", "tubarao", "galo", "papangu", "governo", "boi", "maestro", "capivara", "caranguejo"]
func _p_largada() -> void:
	_vai_para(""); var a := t - float(P.largada); var s0 := 700.0; var n := GRID.size() if Jogo.avancado() else 10
	for i in n:
		var v := maxf(0.0, a - .06 - (i % 5) * .035); var vm := 21.0 + (i * 7 % 5) * .8; var ds := .5 * 14.0 * v * v if v < 1.5 else 15.75 + vm * (v - 1.5); var s := s0 - (i / 3) * 3.1 - (i % 3) * .7 + ds; var lt: float = [-2.9, 0.1, 3.0][i % 3] + .4 * sin(a * 1.4 + i * 1.9) * minf(v, 1.0)
		if s < 1015.0: rua(GRID[i], s, lt, minf(14.0 * v, vm), {"fogo": a < 1.5 or a > 4.0 and i % 3 == 0, "po": v > 0.0 and a < 3.5, "vol": .12 * cos(a * 1.4 + i * 1.9), "festa": i % 4 == 2 and a > 1.8})
	if uma(P.largada + .05): for i in 3: fx.estoura("faisca", rs(s0 - i * 4.0, i * 2.0 - 2.0, .15), -aqui().direcao(s0)); fx.estoura("caixa", rs(s0 + 3.0, 0, 2.5))
	if uma(P.largada + 1.2): fx.estoura("chegada", rs(s0 + 12.0, 0, 5.0))
	for q in [2.6, 3.7, 5.0, 6.2]: if uma(P.largada + q): fx.estoura("fogos", rs(870.0 + q * 14.0, 20.0 * sin(q * 3.0), 30.0 + 3.0 * sin(q)))
	if a < 2.35: olha(rs(s0 + 9.5, .9, .30 + .1 * a), rs(s0 - 1.0 + 10.0 * smoothstep(1.3, 2.35, a), .2, .85 + .5 * smoothstep(1.4, 2.2, a)), 60.0, 1.5 + 6.0 * smoothstep(1.0, 1.5, a)); return
	var M := rs(s0 - 1.0, 1.9, .04); var pu := absf(sin(a * 7.4)); var fr := aqui().direcao(s0); var yw := virado(Vector3.ZERO, fr)
	if a < 5.6: pe("menino", M, yw + .25 * sin(a * 5.0), {"pulo": .30 * pu, "pose": {"me": Vector3(.45, .80 + .1 * sin(a * 15.0), -.1), "md": Vector3(.45, .80 - .1 * sin(a * 15.0), -.1), "cab": Vector3(.12, 0, .1 * sin(a * 7.4))}}); _capa(M + Vector3.UP * (.30 * pu * .9), yw, pu)
	var c := smoothstep(4.0, 7.9, a); _neb = lerpf(.75, .22, c); olha(rs(s0 - 4.4, .2, 1.1).lerp(rs(s0 + 55.0, 4.0, 62.0), c * c * .9 + .1 * c), rs(s0 + 20.0, 0, 1.6).lerp(rs(s0 + 190.0, 0, 0.0), c), 48.0 + 8.0 * c, .8)
var _neb := 1.0      # no voo a névoa rareia: do alto ela apagaria a cidade
var _pano: MeshInstance3D
func _capa(p: Vector3, yaw: float, pu: float) -> void:      # a lona nas costas, feito capa
	if _pano == null: _pano = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(.62, .85); pm.subdivide_depth = 8; pm.subdivide_width = 4; _pano.mesh = pm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/capa.gdshader"); _pano.material_override = m; pes.menino.h.add_child(_pano)
	_pano.transform = Transform3D(Basis(Vector3.RIGHT, 1.86 - .25 * pu), Vector3(0, .57 + _em_pe("menino").d.pulo_, .27 + .05 * pu))
func _p_titulo() -> void:
	_vai_para(""); var a := t - float(P.titulo); var u := minf(a / 7.0, 1.0); var ce := Vector3(-95, 0, 20).lerp(Vector3(-60, 0, 30), u); _neb = .25; olha(ce + Vector3(205, 215.0 + 15.0 * u, 95).rotated(Vector3.UP, .55 - .13 * a), ce + Vector3(0, -8, 0), 46.0, 0.0)
	# hora azul: o sol se vai e as janelas acendem
	var nt := smoothstep(.0, 2.6, a); var e := ra.ambiente; ra.sol.light_energy = lerpf(ra.get_meta("sol0") if ra.has_meta("sol0") else _guarda_luz(), .10, nt); ra.sol.light_color = (ra.get_meta("cor0") as Color).lerp(Color(.45, .55, 1.0), nt); e.ambient_light_color = (ra.get_meta("amb0") as Color).lerp(Color(.24, .33, .72), nt); e.fog_light_color = (ra.get_meta("fog0") as Color).lerp(Color(.10, .15, .36), nt); RenderingServer.global_shader_parameter_set("noite", nt); ra.luz_geral()
func _guarda_luz() -> float: ra.set_meta("sol0", ra.sol.light_energy); ra.set_meta("cor0", ra.sol.light_color); ra.set_meta("amb0", ra.ambiente.ambient_light_color); ra.set_meta("fog0", ra.ambiente.fog_light_color); return ra.sol.light_energy

# ---------------------------------------------------------------- por cima da imagem: faixas, legenda, rastro de luz e logotipo
func _des() -> void:
	var z := _tela.size; var a := t - float(P.titulo); var fx_ := lerpf(z.y * .085, 0.0, smoothstep(-.2, .8, a)); _tela.draw_rect(Rect2(0, 0, z.x, fx_), Color.BLACK); _tela.draw_rect(Rect2(0, z.y - fx_, z.x, fx_), Color.BLACK)
	if t < .8: _tela.draw_rect(Rect2(Vector2.ZERO, z), Color(0, 0, 0, 1.0 - t / .8))
	var cl := exp(-(t - 14.64) * 7.0) if t > 14.62 else 0.0; if cl > .01: _tela.draw_rect(Rect2(Vector2.ZERO, z), Color(1, .85, .6, .55 * cl))
	var k := z.y / 720.0
	for f in D.falas:
		if t < f[0] or t > f[1] + .25: continue
		var al := minf(1.0, minf((t - f[0]) / .12, (f[1] + .25 - t) / .2)); var g := Des.g(); var tm := int(27 * k); var q: String = f[2]; var y := z.y - fx_ - 26.0 * k; var tx: String = f[3]
		if tx == "PIRANGUEIRO!":
			var es := Des.mola(clampf((t - f[0]) * 3.2, 0, 1))
			if es > .05: Des.texto(_tela, Des.t(), Vector2(z.x * .5, z.y * .29), tx, int(104 * k * es), Des.OURO, {al = 1, ow = int(22 * k * es), inc = .12})
			continue
		if q != "": Des.texto(_tela, g, Vector2(z.x * .5, y - 34.0 * k), q, int(19 * k), Color(Des.OURO, al), {al = 1, ow = int(6 * k)})
		Des.texto(_tela, g, Vector2(z.x * .5, y), tx, tm, Color(1, 1, 1, al), {al = 1, ow = int(8 * k)})
	if a > 0.0: _des_titulo(a, z, k)
	if _aviso > 0.0 and a < 2.0 and _pronto:
		var al := minf(1.0, _aviso); var c := Vector2(z.x - 44.0 * k, z.y - maxf(fx_, 30.0 * k) - 34.0 * k); Des.disco(_tela, c, 17.0 * k, Color(0, 0, 0, .45 * al)); _tela.draw_arc(c, 13.0 * k, -PI / 2, -PI / 2 + TAU * clampf(_segura / .5, 0.02, 1), 32, Color(Des.OURO, al), 5.0 * k, true); Des.texto(_tela, Des.g(), c + Vector2(-28.0 * k, 7.0 * k), "Segure para pular", int(20 * k), Color(1, 1, 1, al), {al = 2, ow = int(6 * k)})
func _des_titulo(a: float, z: Vector2, k: float) -> void:
	# o rastro dos karts risca uma sombrinha aberta, que gira e vira o logotipo
	var c := z * .5 + Vector2(0, -20.0 * k); var R := 215.0 * k; var tr := clampf(a / 1.35, 0, 1); var some := 1.0 - smoothstep(1.5, 2.0, a); var gi := -.9 + a * .9
	if some > 0.0:
		for i in 8:
			var cor: Color = Des.FREVO[i % 4]; var q := PackedVector2Array(); var r := PackedVector2Array(); var am := clampf(tr * 1.6 - i * .05, 0, 1)
			for j in 15: var f := j / 14.0 * am; q.append(c + Vector2.from_angle(gi + i * TAU / 8 + .10 * sin(f * 3.0)) * R * f)
			for j in 15: var f := j / 14.0 * clampf(tr * 1.8 - .8, 0, 1); r.append(c + Vector2.from_angle(gi + (i + f) * TAU / 8) * (R - 26.0 * k * sin(f * PI)))
			for l in [q, r]: if am > .02 and l[0].distance_to(l[14]) > 1.0: for w in [[26.0, .14], [13.0, .40], [5.0, 1.0]]: _tela.draw_polyline(l, Color(cor.lightened(.25 if w[0] > 3.0 else .75), w[1] * some), w[0] * k, true)
	if a > 1.45:
		var e := Des.mola(clampf((a - 1.45) * 1.5, 0, 1)); var es := 1.12 * k * e; Des.logo(_tela, a - 1.45, c - Vector2(318, 160) * es, es)
	if t > P.fim - 2.0 and not Jogo.args.has("filme"): Des.texto(_tela, Des.t(), Vector2(z.x * .5, z.y - 74.0 * k), "Aperte para começar", int(34 * k), Color(1, 1, 1, .55 + .45 * sin((t - P.fim) * 4.5)), {al = 1, ow = int(10 * k)})
