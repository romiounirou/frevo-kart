class_name CameraKart extends Camera3D
## Câmera de perseguição com quatro visões; a velocidade abre o campo, afasta, inclina e faz tremer de leve.
var alvo: Kart
var modo := 0                   # 0 perto, 1 longe, 2 rente ao chão, 3 dentro do kart (mãos e volante)
var suf := ""                   # sufixo das ações do segundo jogador
var reflexos: Array[Reflexo] = []
var borrao: EfeitoDesfoque
var reflexo_rua: Reflexo
var _y := 0.0
var _p := Vector3.ZERO
var _tr := 0.0
var _fov := 68.0
var _rec := 0.0
var _rol := 0.0
var ini := true
var _tom := -1; var _ponto_fixo := Vector3.ZERO      # tomada atual da comemoração e o pé da câmera parada na calçada
var _tf := 0.0                  # tempo desde a chegada
var _na_lente := {}      # há quanto tempo cada rival está dentro da lente
func _ready() -> void:
	far = 4500.0; near = .12; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_priority = 100; modo = int(Jogo.cfg.get("camera", 0)); if Jogo.args.has("cam"): modo = int(Jogo.args.cam)
	muda_qualidade()
func muda_qualidade() -> void:
	compositor = null; borrao = null
	if Jogo.avancado() and int(Jogo.cfg.qualidade) > 0 and DisplayServer.get_name() != "headless" and not Jogo.args.has("sem_pos"):
		borrao = EfeitoDesfoque.new(); borrao.amostras = [0, 6, 8, 12][int(Jogo.cfg.qualidade)]; borrao.fecho = [0, 3, 4, 4][int(Jogo.cfg.qualidade)]; var co := Compositor.new(); co.compositor_effects = [borrao]; compositor = co
var _tk := 0.0
## Tomadas da comemoração: rente ao chão pela lateral, o rosto de perto, a câmera parada na calçada e a volta por cima.
func _tomada(n: int) -> void:
	var yy := alvo.yaw; var fr := Vector3(-sin(yy), 0, -cos(yy)); var la := Vector3(cos(yy), 0, -sin(yy)); var lado := -signf(alvo.lat + .01); var c := _p; var m := _p + Vector3.UP * .8; var campo := 55.0
	match n:
		1: c = _p + la * lado * (2.3 - _tk * .15) + fr * (2.2 - _tk * 1.1) + Vector3.UP * .42; m = _p + Vector3.UP * .82; campo = 58.0
		2: c = _p + fr * (2.15 - _tk * .10) + la * lado * (.75 - _tk * .32) + Vector3.UP * 1.45; m = _p + Vector3.UP * 1.22; campo = 40.0
		3: c = _ponto_fixo; m = _p + Vector3.UP * .75; campo = clampf(rad_to_deg(2.0 * atan(1.9 / maxf(c.distance_to(m), 1.5))), 14.0, 62.0)
		4: var a := yy + 2.4 + _tk * .55; c = _p + Vector3(-sin(a), 0, -cos(a)) * -4.6 + Vector3.UP * (4.4 - _tk * .5); m = _p + Vector3.UP * .5; campo = 52.0
	if n != 3:
		c = _segura(c, .38)
	global_position = c; look_at(m); _fov = campo; fov = campo
## a câmera não passa da barreira (na corrida) nem atravessa parede (no mundo aberto) e não encosta no chão
func _segura(c: Vector3, alt: float) -> Vector3:
	var p := alvo.pista
	if p.mundo: c = p.mundo.camera(alvo.global_position, c); p.mundo.ry = alvo.global_position.y; c.y = maxf(minf(c.y, p.mundo.teto(c.x, c.z) - .45), p.mundo.solo(c.x, c.z) + alt); p.mundo.ry = -INF; return c
	var q := p.projeta(c, alvo.idx, 9); var lim := p.limite(q.x, q.y) + .45
	if absf(q.y) > lim: c -= p.nrm[p.ind(q.x)] * (q.y - signf(q.y) * lim)
	c.y = maxf(c.y, q.z + alt); return c
func _pos_fim(d: float) -> void:
	for k: Kart in alvo.corrida.karts: if k != alvo and not k.fora_jogo: k.corpo.visible = k.global_position.distance_to(global_position) > 1.6
	if self == alvo.corrida.cam: alvo.pista.contraluz(-global_basis.z, d, alvo.s, alvo.lat); alvo.pista.aplica_dourado()
	_pos()
func treme(v: float) -> void: _tr = maxf(_tr, v)
var _sobe := 0.0
var _lad := 0.0      # inclinação da rua, amaciada: a câmera acompanha pouco mais da metade dela, e o resto é o que faz a ladeira parecer ladeira
func _process(d: float) -> void:
	if alvo == null: return
	if alvo.humano and Input.is_action_just_pressed("camera" + suf): modo = (modo + 1) % 4; ini = true; Jogo.cfg["camera"] = modo
	var t := alvo.get_global_transform_interpolated(); var o := t.origin; var tras := Input.is_action_pressed("olhar_tras" + suf) and alvo.humano; var dentro := modo == 3 and not tras and not alvo.fim
	if ini: _y = alvo.yaw; _p = o; ini = false
	var vk := clampf(absf(alvo.vel) / 30.0, 0, 1.35); var tb := 1.0 if alvo.turbo > 0 else 0.0
	_y = lerp_angle(_y, alvo.mov if alvo.vel > 1.0 else alvo.yaw, 1.0 - exp(-7.5 * d)); _p.x = o.x; _p.z = o.z; _p.y = o.y if absf(_p.y - o.y) > 2.5 else lerpf(_p.y, o.y, 1.0 - exp(-14.0 * d)); _rec = lerpf(_rec, tb * .95 + vk * .35, 1.0 - exp(-(3.2 if tb > 0 else 2.0) * d)); _rol = lerpf(_rol, (alvo.der * .050 + alvo.e_vi * .022) * vk, 1.0 - exp(-4.5 * d))
	var dr := alvo.pista.direcao(alvo.s) if alvo.pista.mundo == null else Vector3.FORWARD; _lad = lerpf(_lad, clampf(dr.y, -.34, .34) * (1.0 if -sin(_y) * dr.x - cos(_y) * dr.z >= 0.0 else -1.0), 1.0 - exp(-4.5 * d))
	_tr = move_toward(_tr, 0.0, d * 1.6); var ms := Time.get_ticks_msec() * .001; var vib := (vk * vk * .010 + tb * .016 + (.022 if (alvo.fora_piso if alvo.pista.mundo else absf(alvo.lat) > alvo.pista.meia(alvo.s)) and alvo.vel > 6.0 else 0.0)) * (0.0 if alvo.ar else 1.0)
	var sac := Vector3(sin(ms * 61.0) + sin(ms * 97.0), sin(ms * 73.0) + sin(ms * 113.0), 0) * vib * .5 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _tr * .12
	alvo.primeira_pessoa(dentro)
	if dentro:
		# olhos do piloto: acompanha o corpo do kart e espia para dentro da curva
		var b := t.basis * alvo.corpo.basis.orthonormalized(); var olho := t * (alvo.corpo.transform * Vector3(0, 1.235, .20)); global_basis = b.rotated(b.y.normalized(), alvo.e_vi * .13).orthonormalized() * Basis(Vector3.RIGHT, -.27 + alvo._incl.x * -.3) * Basis(Vector3.BACK, _rol * -.5); global_position = olho + global_basis * (sac * .6)
		_fov = lerpf(_fov, 74.0 + vk * 9.0 + tb * 9.0, 1.0 - exp(-5.0 * d)); fov = _fov
	elif alvo.fim and alvo.humano and not alvo.fora_jogo:      # a câmera dá a volta e olha a comemoração de frente
		_tf += d; var tm := 0 if _tf < 2.4 else 1 + int((_tf - 2.4) / 1.9) % 5
		if tm != _tom: _tom = tm; _tk = 0.0; _ponto_fixo = alvo.pista.ponto(alvo.pista.enrola(alvo.s + 7.0 + alvo.vel * .95), signf(alvo.lat + .01) * -.72 * alvo.pista.meia(alvo.s)) + Vector3.UP * 1.0
		_tk += d
		if tm in [1, 2, 3, 4]: _tomada(tm); if tm > 0: _pos_fim(d); return
		var g := smoothstep(0.0, 1.0, _tf / 1.3); var y3 := _y + g * 2.62 + sin(_tf * .55) * .35 * g; var f3 := Vector3(-sin(y3), 0, -cos(y3)); var c3 := _p - f3 * lerpf(4.8, 3.5, g) + Vector3.UP * lerpf(1.9, 1.35, g); c3 = _segura(c3, .7); global_position = c3; look_at(_p + Vector3.UP * lerpf(1.0, 1.12, g)); _fov = lerpf(_fov, 50.0, 1.0 - exp(-2.5 * d)); fov = _fov
	else:
		var y := _y + (PI if tras else 0.0); var f := Vector3(-sin(y), 0, -cos(y)); var m2 := modo if modo < 3 else 0; var dist: float = [4.5, 6.4, 3.4][m2] + _rec * (.9 if m2 != 2 else .5); var alt: float = [1.90, 2.75, 1.0][m2] - vk * .10 + _sobe * [1.0, .5, 1.3][m2]
		var ld := _lad * (-.56 if tras else .56); var c := _p - f * dist + Vector3.UP * (alt - ld * dist); c = _segura(c, .75); global_position = c; look_at(_p + f * 5.0 + Vector3.UP * ((.85 if m2 != 2 else .95) + ld * 5.0)); global_basis = global_basis * Basis(Vector3.BACK, _rol); global_position += global_basis * sac
		var fv := 63.0 + vk * 13.0 + tb * 12.0 + maxf(0.0, -_lad) * 22.0 * vk; _fov = lerpf(_fov, fv, 1.0 - exp(-(6.0 if tb > 0 else 3.5) * d)); fov = _fov
	# Rival entre a câmera e o jogador: ninguém é apagado. A câmera sobe um pouco e enxerga por cima; só some quem ficar praticamente dentro da lente.
	var pede := 0.0
	if alvo.corrida and get_viewport() == alvo.corrida.get_viewport():
		var fr := -global_basis.z; var ds := global_position.distance_to(o)
		for k: Kart in alvo.corrida.karts:
			if k == alvo or k.fora_jogo: continue
			var r := k.get_global_transform_interpolated().origin + Vector3.UP * .75 - global_position; var ho := Vector2(r.x, r.z).length(); var ci := -r.y - .75      # afastamento no chão e folga acima da cabeça
			# quem passa voando pela lente fica nela um ou dois quadros: apagar nesse instante é o que se via como piscada
			if ho > 1.25 or ci > .35 or dentro: _na_lente.erase(k); k.corpo.visible = true
			elif ho < .95 and ci < .2: _na_lente[k] = _na_lente.get(k, 0.0) + d; k.corpo.visible = k.corpo.visible and _na_lente[k] < .12
			if not dentro: var ad := r.dot(fr); pede = maxf(pede, (1.0 - smoothstep(1.1, 2.3, absf(r.dot(global_basis.x)))) * smoothstep(-1.5, .6, ad) * (1.0 - smoothstep(ds - 1.8, ds - .6, ad)))
	_sobe = lerpf(_sobe, pede, 1.0 - exp(-(5.0 if pede > _sobe else 1.8) * d))
	if Jogo.args.has("cine"):     # enquadramento de cartão-postal: direita, altura, frente; alvo; campo de visão, no referencial da rua
		var q: PackedFloat64Array = String(Jogo.args.cine).split(";")[mini(alvo.corrida._ft, String(Jogo.args.cine).split(";").size() - 1)].split_floats(":"); var y2 := alvo.mov; var fx := Vector3(-sin(y2), 0, -cos(y2)); var dx := Vector3(cos(y2), 0, -sin(y2)); look_at_from_position(o + dx * q[0] + Vector3.UP * q[1] + fx * q[2], o + dx * q[3] + Vector3.UP * q[4] + fx * q[5]); fov = q[6]
		for k: Kart in alvo.corrida.karts: k.corpo.visible = true
	if alvo.corrida and self == alvo.corrida.cam: alvo.pista.contraluz(-global_basis.z, d, alvo.s, alvo.lat); alvo.pista.aplica_dourado()
	_pos()
func _pos() -> void:
	if borrao:
		borrao.forca = .10 if Jogo.args.has("cine") else .30 if Jogo.cfg.get("desfoque", true) else 0.0; var p := alvo.pista; var ds := p.sol.global_basis.z; var al := global_position + ds * 900.0; borrao.raios = 0.0; borrao.clarao = 0.0; borrao.perto = near / 2.2 if alvo._dentro else 9.0
		if not is_position_behind(al):
			var v := get_viewport().get_visible_rect().size; var u := unproject_position(al) / v; borrao.sol_uv = u; borrao.cor_sol = p.sol.light_color; var fora := maxf(absf(u.x - .5), absf(u.y - .5)); borrao.raios = p.raios * (1.0 - smoothstep(.55, .95, fora)) * (.22 if p.hora in ["por", "tarde"] else 1.0); borrao.clarao = (.03 + .06 * p.dourado) * (1.0 - p.noite) * (1.0 - smoothstep(.5, .75, fora)) * (1.0 if p.hora in ["por", "tarde"] else .35)
	if reflexo_rua:
		var y := alvo.pista.ponto(alvo.s, alvo.lat).y + .03; reflexo_rua.plano = lerpf(reflexo_rua.plano, y, .25) if absf(reflexo_rua.plano - y) < 3.0 else y
		for m in [Visual.material("pista"), Pista._mat_poca]: if m: m.set_shader_parameter("plano", reflexo_rua.plano)
	var mu := alvo.pista.mundo      # no mundo aberto o espelho d'água só é desenhado perto da água
	for r in reflexos:
		if mu and r != reflexo_rua: r.liga(mu.agua_perto(global_position.x, global_position.z))
		if r.ligado: r.atualiza()
