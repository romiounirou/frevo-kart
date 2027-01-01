class_name Kart extends Node3D
## Kart: física de arcade sobre a rua real, derrapagem com turbo, itens recebidos e piloto automático.

signal evento(k: Kart, tipo: String)

var pista: Pista
var corrida: Node
var id := "passista"
var humano := false
var auto := false               # IA dirige
var lugar := 1
# desempenho
var vmax := 25.0
var acel := 14.0
var giro := 1.7
var peso := 1.0
# estado
var vel := 0.0                  # velocidade escalar
var yaw := 0.0
var mov := 0.0                  # direção real do movimento
var emp := Vector3.ZERO         # empurrões
var vy := 0.0
var ar := false
var tar := 0.0
var manobra := false
var s := 0.0
var lat := 0.0
var idx := 0
var prog := 0.0                 # distância total percorrida (m)
var volta := 0
var fim := false
var tempo_final := 0.0
var chegada := 0                # ordem em que cruzou a faixa (0: ainda não cruzou)
var andou := 0.0                # avanço no último passo, para saber em que fração dele cruzou
var voltas_t: Array[float] = []
var t_volta := 0.0
var contramao := 0.0
var fora_piso := false           # no mundo aberto: está na grama
var bate_lado := 0.0             # de que lado foi a última batida; 0 = o da borda da pista
# derrapagem
var der := 0
var carga := 0.0
var turbo := 0.0
var forca_turbo := 1.0
# itens
var item := ""
var qtd := 0
var sorteio := 0.0
var moedas := 0
var escudo := 0.0
var galo := 0.0
var pirueta := 0.0              # golpe da Amandinha: gira sem perder o rumo
var molhado := 0.0
var rodando := 0.0
var imune := 0.0
var vacuo := 0.0
var rojao := 0.0                # piloto automático em chamas
var grudado := 0.0              # preso na tapioca
var danca := 0.0                # pego pelo passinho do MC: dança sem querer e perde velocidade
var mela := 0.0                 # goma na cara
var pneu := 60.0                # temperatura dos pneus, em graus
var motor := 82.0               # temperatura do motor
var aderencia := 1.0
var na_sombra := 0.0
var vidas := 0                  # batalha
var acertos := 0
# frevômetro: enche com derrapagem, manobra, ultrapassagem, moeda, vácuo e acerto; cheio, libera o especial
var frevo := 0.0
var combo := 0
var passos := 0      # manobras da sequência, sem contar moeda
var t_combo := 0.0
var gigante := 0.0              # Boneco Gigante crescido
var rajada := 0                 # cocos do Quackbo ou punhados de moeda da La Ursa por disparar
var t_rajada := 0.0
var espera := 0.0               # depois do especial, o frevômetro descansa um pouco
var ganhou := []                # últimos ganhos, para o painel: [texto, tempo]
signal cheio(k: Kart)
var fora_jogo := false
var t_fora := 0.0
var suf := ""                   # sufixo das ações do segundo jogador
var camada := 0                 # camada de desenho da cabeça, escondida da própria câmera na visão interna
# em rede (scripts/corrida_rede.gd). `humano` continua sendo só quem joga neste aparelho
var n := 0                      # lugar na grade: é por ele que os aparelhos se entendem
var pessoa := false             # dirigido por gente, aqui ou em outro aparelho
var remoto := false             # mora em outro aparelho: aqui só acompanha o que chega de lá
var apelido := ""
var r_err := Vector3.ZERO       # quanto falta corrigir, aos poucos, para ficar onde o dono diz que está
var r_yaw := 0.0
var r_mov := 0.0
var r_t := -INF                 # hora do último retrato aceito
var r_mudo := 0.0               # há quanto tempo não chega notícia
var gira := 0.0                 # giro do último passo, em radianos por segundo
# entrada
var e_ac := 0.0
var e_fr := 0.0
var e_vi := 0.0
var e_de := false
var _de_ant := false
# visual
var corpo: Node3D
var _rodas: Array[Node3D] = []
var gesto: Gesto
var alegre := false             # terminou bem: comemora; senão, cabisbaixo
var vibra := 0.0                # braço para cima por um instante, depois de acertar ou passar alguém
var _tacadas := 0
var _vol := 0.0                 # ângulo do volante
var _quer := 0.0                # comando de direção cru: a derrapagem começa na hora, sem esperar a suavização
var _vira := 0.0                # comando de direção já suavizado
var _rg := 0.0
var _tam := 1.0
var _incl := Vector2.ZERO
var _esq := 0.0
var _pulo := 0.0
var _vez := 0
var _dy := 0.0
var _vapor: GPUParticles3D
var _orbita: Node3D
var _baloes: Array[Node3D] = []
var _agua: Array[GPUParticles3D] = []
var _mk := [Vector3.ZERO, Vector3.ZERO]; var _mkok := false; var _cor_f := Color.WHITE
var _chao_ant := 0.0
var _gv := 0.0
var _faiscas: Array[GPUParticles3D] = []
var _fumaca: Array[GPUParticles3D] = []
var _fogo: Array[GPUParticles3D] = []
var _brasa: Array[GPUParticles3D] = []
var _torrao: Array[GPUParticles3D] = []
var _sombrinha: MeshInstance3D
var _luz: OmniLight3D
var _motor: AudioStreamPlayer3D
var _chiado: AudioStreamPlayer3D
# IA
var hab := 0.9
var desvio := 0.0
var _t_desv := 0.0
var _t_item := 0.0
var _t_esp := 3.0
var _preso := 0.0
var rng := RandomNumberGenerator.new()
const CORES := [Color(.35, .7, 1), Color(1, .62, .1), Color(1, .25, .75)]

var pecas = {}                  # carroceria, rodas, enfeite e pintura (Garagem)
func prepara(p: Pista, c: Node, quem: String, h: bool, classe: int) -> void:
	pista = p; corrida = c; id = quem; humano = h; auto = not h
	var d: Array = Jogo.PILOTOS[quem]
	pecas = Garagem.limpa(pecas); var at := Garagem.atributos(quem, pecas)
	vmax = Jogo.VEL[classe] * (1.0 + (at[0] - 3) * .022); acel = 10.5 + at[1] * 1.5; giro = 1.50 + at[2] * .085; peso = .7 + at[3] * .12
	rng.seed = hash(quem) + Time.get_ticks_usec() * (0 if Jogo.args.has("pista") else 1)
	hab = rng.randf_range(.90, .99)
	corpo = (load("res://modelos/kart_%s.glb" % quem) as PackedScene).instantiate(); add_child(corpo); Visual.veste(corpo); Garagem.monta(corpo, quem, pecas)
	for r in ["roda_fe", "roda_fd", "roda_te", "roda_td"]: _rodas.append(corpo.find_child(r, true, false))
	# a sombra vem de uma malha única e leve; só o kart do jogador, em Alta e Ultra, projeta a própria forma detalhada
	if not (h and int(Jogo.cfg.qualidade) > 1):
		for m: GeometryInstance3D in corpo.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var so := MeshInstance3D.new(); so.mesh = Visual.malha("sombra_" + quem); so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; corpo.add_child(so)
	if not h:      # o volante tem nove materiais e, a essa distância, ninguém o vê
		var vo := corpo.find_child("volante", true, false) as GeometryInstance3D; if vo: vo.visibility_range_end = 45.0
	corpo.scale = Vector3.ONE * 1.12; corpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # já é animado a cada quadro; a posição do kart é que segue interpolada
	gesto = Gesto.new(corpo, quem)
	_sombrinha = MeshInstance3D.new(); _sombrinha.mesh = Visual.malha("item_sombrinha"); _sombrinha.position = Vector3(0, 1.35, .1); _sombrinha.scale = Vector3.ONE * 1.7; _sombrinha.visible = false; corpo.add_child(_sombrinha)
	for x in [-.62, .62]:
		_faiscas.append(_part("faisca", Vector3(x, .06, .88), 46))
		_fumaca.append(_part("pneu", Vector3(x, .10, .95), 44)); _agua.append(_part("gota", Vector3(x, .10, .95), 44)); (_agua[-1].draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color.WHITE * lerpf(1.0, .34, pista.noite); _torrao.append(_part("torrao", Vector3(x, .06, .95), 16))
	for x in [-.32, .32]: _fogo.append(_part("fogo", Vector3(x, .66, 1.24), 22)); _brasa.append(_part("brasa", Vector3(x, .66, 1.3), 16))
	_luz = OmniLight3D.new(); _luz.position = Vector3(0, .6, 1.4); _luz.omni_range = 5.0; _luz.light_energy = 0.0; _luz.light_color = Color(1, .6, .2); add_child(_luz)
	if pista.noite > .3 and (h or int(Jogo.cfg.qualidade) > 1):
		var f := SpotLight3D.new(); f.position = Vector3(0, .5, -1.1); f.rotation.x = -.09; f.spot_range = 34; f.spot_angle = 34; f.light_energy = 7.0 if h else 3.0; f.light_color = Color(1, .93, .78); f.shadow_enabled = false; corpo.add_child(f)
	pneu = p.asf + 14.0; motor = 74.0 + (p.ar - 26.0) * 1.4
	_vapor = _part("vapor", Vector3(0, .78, .85), 24)
	_orbita = Node3D.new(); _orbita.position.y = .35; add_child(_orbita); _orbita.visible = false
	for i in 3: var mg := MeshInstance3D.new(); mg.mesh = Visual.malha("item_manga"); mg.position = Vector3(cos(i * TAU / 3), 0, sin(i * TAU / 3)) * 1.35; mg.scale = Vector3.ONE * .8; _orbita.add_child(mg)
	_motor = Som.no3d(self, "motor", -9.0 if h else -13.0); _chiado = Som.no3d(self, "pneu", -60.0)

## Gira o volante; o Gesto dobra braços e mãos para acompanhar, comemora ou dá a tacada.
func _anima_volante(dt: float) -> void:
	var alvo := clampf(e_vi - der * .55, -1.0, 1.0) * .98
	if rodando > 0.0: alvo = sin(rodando * 16.0) * .9
	_vol = lerpf(_vol, alvo, 1.0 - exp(-13.0 * dt)); vibra = maxf(0.0, vibra - dt)
	var tremor := sin(_rg * 3.1) * clampf(vel / vmax, 0, 1.3) * .006 if not ar else 0.0
	gesto.moda = "passinho" if danca > 0.0 else ""; gesto.quer = manobra or vibra > 0.0 or danca > 0.0 or (fim and not fora_jogo and alegre); gesto.chora = fim and not alegre
	if not bracos and gesto.festa <= 0.0 and not gesto.quer and gesto.golpe < 0.0: return
	gesto.anima(dt, _vol + tremor, Vector3(-.05 * e_ac, 0, e_vi * .10 + der * .07), Vector3(0, e_vi * .38, e_vi * .10), sin(_rg * .5) * .008)

## Na visão de dentro do kart a própria cabeça some só para a câmera do jogador.
var _dentro := false
func primeira_pessoa(v: bool) -> void:
	_dentro = v
	var c: Camera3D = corrida.cam_de(self) if corrida else null
	if c: c.set_cull_mask_value(11 + camada, not v)
func _camada_cabeca(x: Node) -> void:
	if x is VisualInstance3D: x.layers = 1 << (10 + camada)
	for f in x.get_children(): _camada_cabeca(f)
func jogador(i: int) -> void:
	suf = "" if i == 0 else "_2"; camada = 1 + i; if gesto.cabeca: _camada_cabeca(gesto.cabeca)
func poe_vidas(q: int) -> void:
	vidas = q; var cor: Color = preload("res://scripts/minimapa.gd").cor(id)
	for i in q: var b := MeshInstance3D.new(); b.mesh = Visual.malha("item_balao"); b.position = Vector3([-.34, 0, .34][i], 1.62, .92); b.scale = Vector3.ONE * 1.15; var m := StandardMaterial3D.new(); m.albedo_color = cor; m.roughness = .18; m.clearcoat_enabled = true; m.rim_enabled = true; m.rim = .4; m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = .4; b.material_override = m; corpo.add_child(b); _baloes.append(b)
func _part(tipo: String, pos: Vector3, n: int) -> GPUParticles3D:
	var esc: float = [.45, .7, 1.0, 1.35][int(Jogo.cfg.qualidade)]; var g := Efeitos.jato(tipo, int(n * esc * (1.0 if humano else .5) * (.6 if Jogo.movel() and tipo in ["pneu", "vapor"] else 1.0))); g.position = pos; g.visibility_range_end = 45.0 if Jogo.movel() else 110.0; add_child(g); return g

func posiciona(ss: float, l: float) -> void:
	s = pista.enrola(ss); lat = l; idx = pista.ind(s); prog = ss; var t := pista.base_em(s, l); global_position = t.origin; var d := pista.direcao(s); yaw = atan2(-d.x, -d.z); mov = yaw; _chao_ant = global_position.y; rotation.y = yaw; reset_physics_interpolation()

func frente(a: float) -> Vector3: return Vector3(-sin(a), 0, -cos(a))

func le_entrada() -> void:
	if corrida and corrida.menu: e_ac = 0.0; e_fr = 0.0; e_vi = 0.0; e_de = false; _vira = 0.0; _quer = 0.0; return      # em rede a pausa não para a corrida: o kart segue no embalo
	e_ac = Input.get_action_strength("acelerar" + suf); e_fr = Input.get_action_strength("frear" + suf); var bruto := Input.get_action_strength("esquerda" + suf) - Input.get_action_strength("direita" + suf); e_de = Input.is_action_pressed("derrapar" + suf)
	if Som.toque.size() and suf == "": e_ac = maxf(e_ac, Som.toque.get("ac", 0.0)); e_fr = maxf(e_fr, Som.toque.get("fr", 0.0)); bruto = clampf(bruto + Som.toque.get("vi", 0.0), -1, 1); e_de = e_de or Som.toque.get("de", false)
	if Jogo.cfg.acelera and e_fr < .1: e_ac = 1.0      # acelerador automático: o freio continua mandando
	if Jogo.cfg.ajuda and pista.mundo == null: bruto = _apoio(bruto)
	# o volante leva um instante para chegar ao batente e volta ao centro mais depressa: dá para dosar a curva no teclado
	bruto = signf(bruto) * pow(absf(bruto), 1.25); var rapido: float = [6.0, 9.0, 16.0][int(Jogo.cfg.get("direcao", 1))]
	if bruto * _vira < 0.0 or absf(bruto) < absf(_vira): rapido *= 1.7
	_vira = move_toward(_vira, bruto, rapido * get_physics_process_delta_time()); e_vi = _vira; _quer = bruto

## Ajuda de direção: aponta o kart de leve para dentro da rua. Quanto mais a pessoa vira, menos ela interfere.
func _apoio(b: float) -> float:
	if der != 0 or vel < 4.0: return b
	var sa := s + clampf(5.0 + vel * .40, 7.0, 20.0); var h := pista.meia(s) * .55; var o2 := pista.ponto(pista.enrola(sa), clampf(lat, -h, h)) - global_position; var er := wrapf(atan2(-o2.x, -o2.z) - yaw, -PI, PI)
	if absf(er) > 1.4: return b
	return clampf(b + clampf(er * 2.6, -.75, .75) * (1.0 - absf(b)), -1.0, 1.0)

func nk(x: String) -> bool: return x.ends_with("arretada")
func forte() -> bool: return galo > 0.0 or pirueta > 0.0 or rojao > 0.0 or gigante > 0.0
func ferve(x: float, nome := "") -> void:
	if fim or fora_jogo or remoto or corrida == null or espera > 0.0 or not corrida.valendo or Jogo.modo == "tempo": return
	if t_combo <= 0.0: passos = 0
	if nome != "": passos += 1
	combo = combo + 1 if t_combo > 0.0 else 1; t_combo = 4.0; var g := x * (1.0 + minf(combo - 1, 5) * .15); var antes := frevo; frevo = minf(1.0, frevo + g)
	if humano and combo == 4: Som.narra("combo")
	if humano and passos >= 5: Conquistas.marca("combo", passos)
	if humano and nk(nome): Som.narra("derrapou")
	if humano and nome != "": ganhou.push_front([nome + ("  x%d" % combo if combo > 1 else ""), 2.0]); if ganhou.size() > 3: ganhou.resize(3)
	if antes < 1.0 and frevo >= 1.0: cheio.emit(self)
func impulso(t: float, f: float) -> void:
	turbo = maxf(turbo, t); forca_turbo = maxf(forca_turbo if turbo > 0.05 else 1.0, f)

func atingido(forte := 1.0) -> bool:
	if imune > 0.0 or forte() or fora_jogo: return false
	if escudo > 0.0: escudo = 0.0; imune = 1.0; evento.emit(self, "escudo"); return false
	rodando = 1.05 * forte; imune = rodando + 1.6; der = 0; carga = 0.0; turbo = 0.0; vacuo = 0.0
	var p := mini(3 if Jogo.modo != "moedas" else 6, moedas); moedas -= p; vy = 4.2; ar = true
	evento.emit(self, "batida"); return true

func passo(dt: float, livre: bool) -> void:
	t_volta += dt if livre and not fim else 0.0
	if fora_jogo: return
	escudo = maxf(0.0, escudo - dt); galo = maxf(0.0, galo - dt); pirueta = maxf(0.0, pirueta - dt); molhado = maxf(0.0, molhado - dt); rodando = maxf(0.0, rodando - dt); imune = maxf(0.0, imune - dt)
	rojao = maxf(0.0, rojao - dt); grudado = maxf(0.0, grudado - dt); mela = maxf(0.0, mela - dt); danca = maxf(0.0, danca - dt); gigante = maxf(0.0, gigante - dt); t_combo = maxf(0.0, t_combo - dt); _vez += 1
	if turbo > 0.0: turbo -= dt
	else: forca_turbo = 1.0
	var guia := auto or fim or (rojao > 0.0 and (pista == null or pista.mundo == null))      # no mundo aberto quem guia o golpe é o jogador: a IA só conhece o circuito
	if guia and not remoto: if _vez % 2 == 0: _ia(dt * 2.0)      # a IA decide a cada dois passos
	if not guia and not remoto: le_entrada()      # em rede, os comandos dos outros vêm do aparelho de quem dirige
	if not livre: e_ac = 0.0; e_fr = 0.0; e_vi = 0.0; e_de = false
	if rodando > 0.0: e_ac = 0.0; e_vi = 0.0; e_de = false
	if galo > 0.0: impulso(.1, 1.32)
	if gigante > 0.0: impulso(.1, 1.16)
	if vacuo > 1.0: frevo = minf(1.0, frevo + dt * .035 * (0.0 if fim or Jogo.modo == "tempo" else 1.0))
	espera = maxf(0.0, espera - dt)
	if rajada > 0 and not remoto: t_rajada -= dt; if t_rajada <= 0.0: t_rajada = .17; rajada -= 1; corrida.dispara(self)
	if rojao > 0.0: impulso(.1, 1.62); e_ac = 1.0; e_fr = 0.0; e_de = false
	if auto and not remoto and mela > 0.0 and _vez % 2 == 0: e_vi = clampf(e_vi + sin(mela * 5.0 + peso * 9.0) * .32, -1, 1)
	if danca > 0.0 and not remoto: e_vi = clampf(e_vi + sin(danca * 14.0) * .22, -1, 1)
	# --- derrapagem ---
	var ap := e_de and not _de_ant; _de_ant = e_de
	if ap and ar and tar > .06 and not manobra: manobra = true; evento.emit(self, "manobra")
	if ap and not ar and vel > 7.0 and rodando <= 0.0:
		_pulo = .16; if absf(e_vi) > .25 or absf(_quer) > .25: der = int(signf(_quer if absf(_quer) > .25 else e_vi)); carga = 0.0
	if e_de and der == 0 and not ar and (absf(e_vi) > .35 or absf(_quer) > .35) and vel > 9.0 and _pulo <= 0.0: der = int(signf(_quer if absf(_quer) > .35 else e_vi)); carga = 0.0
	if der != 0:
		var n0 := nivel(); carga += dt * (1.25 + .75 * maxf(0.0, e_vi * der)) * (vel / vmax) * (1.0 + clampf((pneu - 86.0) * .006, 0.0, .16))
		if nivel() > n0: evento.emit(self, "faisca")
		if not e_de or vel < 7.0:
			var nv := nivel()
			if nv > 0 and not e_de: impulso([0.0, .7, 1.25, 1.9][nv], [1.0, 1.24, 1.30, 1.36][nv]); evento.emit(self, "turbo"); ferve([0.0, .07, .13, .20][nv], ["", "Derrapagem", "Derrapagem boa", "Derrapagem arretada"][nv])
			if nv == 3 and not e_de and humano: Conquistas.soma("derrapagens")
			der = 0; carga = 0.0
	_pulo = maxf(0.0, _pulo - dt)
	_t_calor += dt; if _t_calor >= .05: _esquenta(_t_calor); _t_calor = 0.0      # a temperatura muda devagar
	# --- velocidade ---
	var alvo := vmax * (1.0 + .008 * mini(moedas, 10)) * (.80 if molhado > 0.0 else 1.0) * (.48 if grudado > 0.0 and rojao <= 0.0 else 1.0) * (.90 if auto and mela > 0.0 else 1.0) * (.58 if danca > 0.0 and rojao <= 0.0 else 1.0) * (1.0 - clampf((motor - 108.0) * .0032, 0.0, .075)) * lerpf(.97, 1.0, clampf((aderencia - .8) * 5.0, 0.0, 1.0))
	if auto and corrida: alvo *= corrida.elastico(self)
	var solto := pista.mundo != null      # mundo aberto: quem manda é o mapa do bairro, não a borda da pista
	var fora := fora_piso if solto else absf(lat) > pista.meia(s) + .1
	if fora and galo <= 0.0 and turbo <= 0.0: alvo *= .80
	if turbo > 0.0: alvo *= forca_turbo
	if vacuo > 1.0: alvo *= 1.07
	var d := pista.direcao(s); var ladeira := d.y * signf(frente(mov).dot(d)) if not solto else pista.mundo.vivo.ladeira(self)
	# Ladeira: na subida o motor pena, na descida o kart embala mais do que o pedal pede. Em rua plana nada muda.
	alvo *= clampf(1.0 - ladeira * 1.05, .72, 1.27)
	if rodando > 0.0: vel = move_toward(vel, vel * .2, 26.0 * dt)
	elif e_fr > .1: vel = move_toward(vel, -6.0, (30.0 if vel > 0 else 9.0) * e_fr * dt)
	elif e_ac > .05:
		if vel < alvo: vel += ((acel * (1.0 - pow(clampf(vel / alvo, 0, 1), 2.2)) + (34.0 if turbo > 0.0 else .6)) * e_ac - ladeira * 8.0) * dt; vel = minf(vel, alvo)
		else: vel = move_toward(vel, alvo, 9.0 * dt)
	else: vel = move_toward(vel, vmax * clampf((-ladeira - .05) * 3.2, 0.0, .8) if vel > 1.0 else 0.0, 6.5 * dt)      # na banguela, a ladeira empurra
	# --- direção ---
	var k := clampf(absf(vel) / 7.0, 0, 1) * lerpf(1.12, .84, clampf(vel / 34.0, 0, 1)); var gy := 0.0
	# Derrapando, o volante solto segue uma curva aberta, para dentro fecha um pouco mais que a curva normal e para fora endireita de verdade.
	# O ângulo exagerado do kart é só do desenho (_esq): a direção real acompanha de perto, para dar tempo de corrigir.
	if der != 0:
		var x := e_vi * der; gy = der * (.56 + (.62 if x > 0.0 else .80) * x) * giro * k
	else: gy = e_vi * giro * k * signf(vel + .01)
	gy *= lerpf(.86, 1.0, clampf((aderencia - .80) / .20, 0.0, 1.0))
	if der != 0 and not ar and not auto and not solto:      # perto da borda e indo para ela, a derrapagem fecha menos para fora e mais para dentro
		var dr := pista.direcao(s); var vl := -sin(wrapf(mov - atan2(-dr.x, -dr.z), -PI, PI)) * vel; var lm := pista.limite(s, lat); var fut := lat + vl * .45
		var perigo := clampf((absf(fut) - lm * .45) / (lm * .5), 0.0, 1.0)
		gy *= 1.0 - .75 * perigo if gy * fut < 0.0 else 1.0 + .35 * perigo
	if ar: gy *= .45
	yaw += gy * dt; gira = gy
	mov = lerp_angle(mov, yaw, 1.0 - exp(-((9.0 if der != 0 else 16.0) * aderencia if not ar else 1.5) * dt))
	emp = emp.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt))
	var p := global_position + (frente(mov) * vel + emp) * dt
	# --- posição na rua ---
	var q := pista.mundo.anda(self, p, dt) if solto else pista.projeta_perto(p, idx); var ds := q.x - s
	if solto: p.x = q.x; p.z = q.z
	elif pista.fechado: ds = fposmod(ds + pista.L * .5, pista.L) - pista.L * .5
	if not solto: prog += ds; andou = ds; s = q.x; lat = q.y; idx = pista.ind(s)
	var lim := pista.limite(s, lat)
	if not solto and absf(lat) > lim:
		var r := pista.nrm[idx]; var sg := signf(lat); p -= r * (lat - sg * lim); lat = sg * lim
		var td := pista.direcao(s); var ty := atan2(-td.x, -td.z); var df := wrapf(mov - ty, -PI, PI); var rv := absf(df) > PI * .5
		if rv: ty += PI; df = wrapf(mov - ty, -PI, PI)
		var imp := absf(sin(df)) * absf(vel)
		if imp > 2.5: evento.emit(self, "parede"); vel *= clampf(1.0 - imp / 38.0, .45, 1.0); emp -= r * sg * minf(imp * .28, 4.0)
		else: vel *= 1.0 - .55 * dt
		if imp > 8.0: der = 0; carga = 0.0
		mov = lerp_angle(mov, ty, .45); yaw = lerp_angle(yaw, ty, clampf(6.0 * dt, 0, 1))
	if not solto and not pista.fechado and (s < 1.4 or s > pista.L - 1.4):      # as pontas da pista aberta: barreira de lado a lado
		var td := pista.direcao(s); var fora_ := (p - pista.ponto(0.0 if s < 1.4 else pista.L)).dot(td) * (-1.0 if s < 1.4 else 1.0) + 1.4
		if fora_ > 0.0:
			var sn := -1.0 if s < 1.4 else 1.0; p -= td * sn * fora_; var bate := frente(mov).dot(td) * sn * vel
			if bate > 2.5: evento.emit(self, "parede"); emp -= td * sn * minf(bate * .28, 4.0); vel *= clampf(1.0 - bate / 26.0, .1, 1.0)
			elif bate > 0.0: vel *= 1.0 - minf(1.0, 4.0 * dt)
	contramao = contramao + dt if not solto and vel > 4.0 and frente(yaw).dot(pista.dir[idx]) < -.35 else 0.0
	# --- altura e saltos ---
	var chao := q.y if solto else q.z + (.15 if fora else 0.0); var gv := (chao - _chao_ant) / dt; _chao_ant = chao; gv = clampf(gv, -14, 14)
	if ar:
		tar += dt; vy -= 25.0 * dt; p.y = global_position.y + vy * dt
		if p.y <= chao: 
			p.y = chao; ar = false; _dy = clampf(vy, -12, 0)
			if tar > .18: evento.emit(self, "pouso")
			if manobra: impulso(.9, 1.25); evento.emit(self, "turbo"); ferve(.14, "Manobra")
			elif tar > .55 and not solto: ferve(.08, "Voo na ladeira")
			manobra = false; tar = 0.0
	else:
		if _gv - gv > 4.6 and vel > 16.0 and _gv > .8: ar = true; tar = 0.0; vy = _gv; p.y = maxf(chao, global_position.y + vy * dt)
		elif not solto and vel > 15.0 and pista.crista_em(s - ds, s): salta(1.4 + vel * .05); p.y = maxf(chao, global_position.y + vy * dt); evento.emit(self, "crista")      # a rua cai de repente: o kart sai do chão
		else: p.y = chao
	_gv = lerpf(_gv, gv, clampf(14 * dt, 0, 1))
	global_position = p
	rotation = Vector3(0, yaw, 0); _da += dt; _dir_a = d; _lad_a = ladeira; _fora_a = fora
	# tacadas do Sahur: quem conta o tempo é a corrida, não o braço (que pode estar fora da tela)
	_t_golpe = maxf(0.0, _t_golpe - dt)
	if _tacadas > 0 and _t_golpe <= 0.0: _tacadas -= 1; _t_golpe = .62; gesto.golpe = 0.0; if corrida: corrida.tacada(self)
	if not no_quadro or corrida == null or not corrida.is_processing(): bracos = true; _anima(_da, d, ladeira, fora); _da = 0.0

## Braços, rodas, fumaça e som acompanham o desenho, não a simulação: uma vez por quadro mostrado, e só para quem aparece.
## d2: distância até a câmera, ao quadrado. visto: está à frente dela. A corrida chama daqui (_process); num teste que anda sozinho, no_quadro fica falso e tudo é feito no passo.
var no_quadro := false; var _da := 0.0; var _dir_a := Vector3.FORWARD; var _lad_a := 0.0; var _fora_a := false; var _t_golpe := 0.0
func anima_quadro(d2: float, visto: bool) -> void:
	if _da <= 0.0 or fora_jogo: return
	if _da < (.0 if visto and d2 < 900.0 else .03 if visto and d2 < 3600.0 else .06 if visto else .2): return
	bracos = d2 < (900.0 if Jogo.movel() else 3600.0) and visto; _anima(_da, _dir_a, _lad_a, _fora_a); _da = 0.0
var bracos := true              # perto o bastante para se ver mãos e volante

func salta(v: float) -> void:
	if ar: return
	ar = true; tar = 0.0; vy = v

## Calor: o asfalto do horário aquece os pneus e o ar aquece o motor; sombra, água e vento refrescam.
## Pneu frio (abaixo de 60 graus) ou quente demais (acima de 90) escorrega; motor acima de 108 graus perde força.
func _esquenta(dt: float) -> void:
	na_sombra = lerpf(na_sombra, pista.sombra(s, lat), 1.0 - exp(-3.0 * dt)); var umido: bool = pista.molhado > .3 or molhado > 0.0 or (corrida and corrida.chuva_t > 0.0); var v := clampf(absf(vel) / vmax, 0.0, 1.4)
	var chao := lerpf(pista.asf, pista.ar + 5.0, na_sombra * .7); if umido: chao = minf(chao, pista.ar + 1.0)
	var alvo_p := chao + 14.0 + v * 17.0 + (4.0 if turbo > 0.0 else 0.0) - (5.0 if ar else 0.0); pneu += (alvo_p - pneu) * (.055 if alvo_p > pneu else .10) * dt
	if der != 0 and not ar: pneu += (7.5 if not umido else 4.0) * v * dt
	if e_fr > .3 and vel > 8.0: pneu += 5.0 * dt
	if umido: pneu -= (pneu - chao) * .05 * dt
	pneu = clampf(pneu, 20.0, 135.0); var g := 1.0 - clampf((60.0 - pneu) * .0045, 0.0, .11) - clampf((pneu - 90.0) * .0055, 0.0, .17); aderencia = g * (.94 if umido else 1.0)
	var alvo_m := 72.0 + (pista.ar - 26.0) * 2.0 + e_ac * 15.0 + (46.0 if turbo > 0.0 else 0.0) + (9.0 if vacuo > .4 else 0.0) - na_sombra * 5.0 - v * 5.0 - (22.0 if umido else 0.0); motor += (alvo_m - motor) * (.085 if alvo_m > motor else .11) * dt; motor = clampf(motor, 30.0, 140.0)
	if _vapor: _vapor.emitting = motor > 106.0; _vapor.amount_ratio = clampf((motor - 104.0) / 16.0, .15, 1.0)

func silencia() -> void:
	if _motor: _motor.stop(); _motor = null
	if _chiado: _chiado.stop(); _chiado = null

func nivel() -> int: return 0 if carga < .75 else 1 if carga < 1.75 else 2 if carga < 3.0 else 3

func _anima(dt: float, d: Vector3, ladeira: float, fora: bool) -> void:
	var k := 1.0 - exp(-9.0 * dt); _esq = lerpf(_esq, der * .36, 1.0 - exp(-8.0 * dt)); _incl.x = lerpf(_incl.x, asin(clampf(ladeira, -.6, .6)) + (.10 if turbo > 0 else 0.0) - (.08 if e_fr > .1 and vel > 4 else 0.0) + (clampf(vy * .025, -.25, .25) if ar else 0.0), k); _incl.y = lerpf(_incl.y, clampf(e_vi * vel / vmax, -1, 1) * (-.07 if der == 0 else .08), k); _dy = lerpf(_dy, 0.0, k)
	var g := 0.0; if rodando > 0.0: g = rodando / 1.05 * TAU * 2.0
	elif pirueta > 0.0: g = -smoothstep(0.0, 1.0, 1.0 - pirueta / 2.6) * TAU * 5.0
	var mg := (1.0 - clampf(tar / .5, 0, 1)) * TAU if manobra else 0.0
	corpo.rotation = Vector3(_incl.x, _esq + g + mg, _incl.y); corpo.position.y = sin(clampf(_pulo / .16, 0, 1) * PI) * .28 + (randf() * .025 if fora and vel > 5 else 0.0)
	corpo.scale = Vector3(1.0 - _dy * .012, 1.0 + _dy * .022, 1.0 - _dy * .012) * 1.12 * _tam
	_tam = move_toward(_tam, 1.65 if gigante > 0.0 else 1.0, dt * 2.6)
	_rg -= vel * dt / .3
	for i in 4:
		if _rodas[i]: _rodas[i].rotation = Vector3(_rg, (e_vi * .42 - der * .25) if i < 2 else 0.0, 0)
	_anima_volante(dt)
	_sombrinha.visible = escudo > 0.0; _sombrinha.rotation.y += dt * 4.0
	var nv := nivel()
	for f in _faiscas: 
		f.emitting = der != 0 and nv > 0 and not ar
		if nv > 0: (f.draw_pass_1.material as ShaderMaterial).set_shader_parameter("cor", Vector3(CORES[nv - 1].r, CORES[nv - 1].g, CORES[nv - 1].b))
	# poeira conforme o piso: areia clara na calçada, pó cinza no paralelepípedo, fumaça de borracha na derrapagem e água no molhado
	var umido: float = maxf(pista.molhado, .8 if molhado > 0.0 else 0.0); var deriva := (der != 0 and not ar) or rodando > 0.0; var cf := Color(.90, .94, .97) if umido > .3 else Color(.90, .90, .92) if not fora else Color(.72, .60, .44)
	_cor_f = _cor_f.lerp(cf, k)
	var arranca := vel > 1.5 and e_ac > .5 and vel < vmax * .38 and not ar
	for f in _fumaca:
		f.emitting = not ar and (deriva or (fora and vel > 6.0) or arranca or (umido > .3 and vel > 9.0)); f.amount_ratio = 1.0 if deriva and umido < .3 else .75 if fora else .5
		(f.draw_pass_1.material as ShaderMaterial).set_shader_parameter("cor", _cor_f)
	for f in _torrao: f.emitting = fora and vel > 5.0 and not ar and umido < .3
	for f in _brasa: f.emitting = turbo > 0.0
	for f in _agua: f.emitting = umido > .3 and vel > 7.0 and not ar; f.amount_ratio = clampf(vel / vmax, .2, 1.0)
	for f in _fogo: f.emitting = turbo > 0.0
	if corrida and corrida.efe and not ar:      # marcas de pneu
		var forte := .55 if deriva else .34 if (e_fr > .5 and vel > 6.0) or (e_ac > .6 and vel < 6.0 and vel > .8) else 0.0
		for i in 2:
			var w := to_global(Vector3([-.72, .72][i], 0, .82).rotated(Vector3.UP, _esq)); if _mkok and forte > 0.0 and w.distance_to(_mk[i]) > .16: corrida.efe.marca(_mk[i], w, .22, forte * (.55 if umido > .3 else 1.0)); _mk[i] = w
			elif forte <= 0.0 or not _mkok: _mk[i] = w
		_mkok = forte > 0.0
	else: _mkok = false
	if _orbita:
		_orbita.visible = item == "manga" and sorteio <= 0.0; _orbita.rotation.y += dt * 3.6
		for i in 3: _orbita.get_child(i).visible = i < qtd
	for i in _baloes.size(): _baloes[i].visible = i < vidas; _baloes[i].rotation = Vector3(.18 + sin(_rg * .02 + i) * .05 + clampf(vel / vmax, 0, 1.2) * .45, 0, [-.35, 0, .35][i] + sin(Time.get_ticks_msec() * .003 + i * 2.0) * .06)
	var le := 0.0
	if turbo > 0.0: le = 2.5; _luz.light_color = Color(1, .6, .2)
	elif der != 0 and nv > 0: le = 1.6; _luz.light_color = CORES[nv - 1]
	if galo > 0.0: le = 4.0; _luz.light_color = Color.from_hsv(fmod(Time.get_ticks_msec() * .001, 1.0), .7, 1)
	var l2 := lerpf(_luz.light_energy, le, k); _luz.visible = l2 > .03; _luz.light_energy = l2      # luz apagada ainda custa: some da cena
	if _motor: _motor.pitch_scale = clampf(.55 + absf(vel) / 30.0 * 1.15 + (.12 if turbo > 0 else 0.0) + (.05 * sin(_rg * .02)), .4, 2.4)
	if _chiado: _chiado.volume_db = lerpf(_chiado.volume_db, -10.0 if (der != 0 and not ar) or rodando > 0 else -60.0, 1.0 - exp(-12.0 * dt)); _chiado.pitch_scale = .9 + carga * .06

# ------------------------------------------------------------------ IA
const OLHA: Array[float] = [4.0, 10.0, 18.0, 28.0]      # metros à frente em que a IA mede a curva
var _t_vs := 0.0; var _vs := 99.0; var _rmin := 400.0; var _t_calor := 0.0; var _cx_i := -1; var _cx := []
func _ia(dt: float) -> void:
	if pista.mundo: pista.mundo.vivo.pilota(self, dt); return
	_t_desv -= dt
	if _t_desv <= 0.0: _t_desv = rng.randf_range(1.2, 3.0); desvio = rng.randf_range(-1.5, 1.5) * (1.3 - hab)*3.0
	var h := pista.meia(s) - .9; var fr := minf(clampf(6.0 + vel * .42, 7, 22), maxf(7.0, _rmin)); var sa := s + fr      # na curva fechada olha mais perto: mirar longe corta por cima do canteiro
	var alvo_lat := pista.linha_em(sa) + desvio
	# contorna quem está logo à frente e obstáculos
	if corrida:
		for o: Kart in corrida.karts:
			if o == self: continue
			var dd := o.prog - prog
			if dd > 0.0 and dd < 7.0 and absf(o.lat - lat) < 1.5 and o.vel < vel + 1.0: alvo_lat += 2.2 * (1.0 if lat >= o.lat else -1.0)
		alvo_lat = corrida.desvia(self, sa, alvo_lat)
	alvo_lat = clampf(alvo_lat, -h, h)
	var alvo := pista.ponto(pista.enrola(sa), alvo_lat); var o2 := alvo - global_position; var ay := atan2(-o2.x, -o2.z); var er := wrapf(ay - yaw, -PI, PI)
	e_vi = clampf(er * 3.4, -1, 1)
	# velocidade segura nas curvas à frente
	_t_vs -= dt
	if _t_vs <= 0.0:
		_t_vs = .05; _vs = 99.0; var ha := lerpf(.88, 1.04, (hab - .9) / .09); ha *= ha * 40.0
		_rmin = 400.0; for q: float in OLHA: var rc := pista.raio_em(pista.enrola(s + q)); _rmin = minf(_rmin, rc); _vs = minf(_vs, sqrt(minf(rc * ha, rc * rc * giro * giro * .95) + 32.0 * q))      # o pneu segura, mas o volante também tem de fechar
	var vs := _vs
	e_ac = 1.0; e_fr = 0.0
	if vel > vs + 1.0: e_ac = 0.0; e_fr = clampf((vel - vs) * .18, 0, 1)
	if fim: e_ac = .5 if vel < vmax * (.38 if humano else .55) else 0.0
	var fica := false      # pista aberta: depois da chegada, cada um para numa vaga antes do fim do asfalto
	if fim and not pista.fechado:
		var falta := pista.L - 5.0 - 5.0 * (lugar - 1) - s; fica = falta < 1.0
		if vel > sqrt(24.0 * maxf(falta, 0.0)): e_ac = 0.0; e_fr = 1.0 if vel > .6 else 0.0
	e_de = false
	if der != 0: e_de = nivel() < 2 and signf(er) * der > -.5 and absf(er) > .05
	elif absf(er) > .40 and vel > 13.0 and hab > .92: e_de = true
	# preso na parede
	if vel < 2.0 and corrida and corrida.valendo and rodando <= 0.0 and not fica: _preso += dt
	else: _preso = maxf(0.0, _preso - dt * 2.0)
	if _preso > 1.6: e_ac = 0.0; e_fr = 1.0; e_vi = -e_vi; if _preso > 2.8: _preso = 0.0
	if remoto: return      # em rede, sem notícia: só o caminho se imagina; item e especial são com o aparelho de quem dirige
	if frevo >= 1.0 and corrida and corrida.valendo and not humano:
		_t_esp -= dt; if _t_esp <= 0.0: _t_esp = rng.randf_range(1.5, 7.0); corrida.especial(self)
	if item != "" and sorteio <= 0.0 and corrida:
		_t_item -= dt
		if _t_item <= 0.0: _t_item = rng.randf_range(1.2, 5.0); corrida.usa_item(self)
