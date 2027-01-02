extends Control
## Painel da corrida.
var corrida: Node
var eu: Kart
var principal := true          # só a primeira tela abre pausa e resultado
var _rua: Label; var _bai: Label; var _cont: Label; var _av: Label; var _contra: Label
var _placa: PanelContainer; var _marco: PanelContainer; var _mn: Label; var _mt: Label; var _mapa: Control; var _jogo: Control; var _intro: Control; var _pausa: Control
var _icones := {}; var _tm := 0.0; var _ta := 0.0; var _pn: Control
const ITENS := ["bolo", "sombrinha", "coco", "moeda", "caranguejo", "caldo", "toro", "tubarao", "galo", "clarim", "manga", "rojao", "tapioca", "melamela"]
const NOMES := {"bolo": "Bolo de rolo", "sombrinha": "Sombrinha", "coco": "Coco verde", "moeda": "Moedas", "caranguejo": "Caranguejo", "caldo": "Caldo de cana", "toro": "Toró", "tubarao": "Tubarão", "galo": "Galo", "clarim": "Clarim de frevo", "manga": "Mangas", "rojao": "Rojão", "tapioca": "Tapioca", "melamela": "Mela-mela"}
func _anc(c: Control, x: float, y: float, r: Rect2) -> void: c.anchor_left = x; c.anchor_right = x; c.anchor_top = y; c.anchor_bottom = y; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y
func _rot(txt: String, tam: int, x: float, y: float, r: Rect2, al := HORIZONTAL_ALIGNMENT_LEFT, cor := Color.WHITE, tit := true, cont := 12) -> Label:
	var l := Visual.rotulo(txt, tam, cor, tit, cont); l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _jogo.add_child(l); _anc(l, x, y, r); return l
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = Visual.tema(); process_mode = PROCESS_MODE_ALWAYS
	if corrida.rd: Rede.virou.connect(_virou); Rede.falou.connect(_falou)
	_jogo = Control.new(); _jogo.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _jogo.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_jogo); _jogo.visible = false
	for i in ITENS.size(): var ic := AtlasTexture.new(); ic.atlas = preload("res://texturas/itens.png"); ic.region = Rect2(i % 4 * 256, i / 4 * 256, 256, 256); _icones[ITENS[i]] = ic
	_pn = Control.new(); _pn.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _pn.mouse_filter = MOUSE_FILTER_IGNORE; _pn.scale = Vector2.ONE * esc(); _jogo.add_child(_pn); _monta_painel()
	# placa de rua no estilo das placas azuis do Recife
	_placa = PanelContainer.new(); var sb := Visual.caixa(Color("#12409c"), 7, Color.WHITE, 3); sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 5; sb.content_margin_bottom = 7; _placa.add_theme_stylebox_override("panel", sb); _jogo.add_child(_placa); _placa.anchor_left = 0; _placa.anchor_top = 0; _placa.offset_left = 176 * esc(); _placa.offset_top = 24; _placa.scale = Vector2.ONE * esc()
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", -5); _placa.add_child(vb); _rua = Visual.rotulo("", 25); _bai = Visual.rotulo("", 16, Color(1, 1, 1, .85)); vb.add_child(_rua); vb.add_child(_bai)
	# minimapa redondo
	var E := esc(); var md := MAPA * E; var mo := Control.new(); mo.mouse_filter = MOUSE_FILTER_IGNORE; _jogo.add_child(mo); _anc(mo, 1, 0, Rect2(-md - 26 * E, 24 * E, md, md)); mo.draw.connect(func(): Des.disco(mo, mo.size * .5 + Vector2(4, 7) * E, md * .5 + 9 * E, Color(Des.TINTA, .35)); Des.disco(mo, mo.size * .5, md * .5 + 8 * E, Des.TINTA); Des.disco(mo, mo.size * .5, md * .5 + 4.5 * E, Color.WHITE))
	_mapa = preload("res://scripts/minimapa.gd").new(); _mapa.corrida = corrida; _mapa.eu = eu; _mapa.viz = _viz; _mapa.set_anchors_and_offsets_preset(PRESET_FULL_RECT); mo.add_child(_mapa)
	_marco = PanelContainer.new(); _marco.add_theme_stylebox_override("panel", Visual.caixa(Visual.PAPEL, 10)); _jogo.add_child(_marco); _marco.anchor_left = .5; _marco.anchor_right = .5; _marco.anchor_top = 1; _marco.anchor_bottom = 1; _marco.offset_top = -128; _marco.offset_bottom = -34; _marco.offset_left = -270; _marco.offset_right = 270; _marco.modulate.a = 0; _marco.mouse_filter = MOUSE_FILTER_IGNORE
	var v2 := VBoxContainer.new(); v2.add_theme_constant_override("separation", 0); _marco.add_child(v2); _mn = Visual.rotulo("", 29, Color("#b81d23"), true); _mt = Visual.rotulo("", 19, Color("#1b2440")); _mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v2.add_child(_mn); v2.add_child(_mt)
	_cont = _rot("", 190, .5, .42, Rect2(-600, -140, 1200, 280), HORIZONTAL_ALIGNMENT_CENTER, Visual.AM); _cont.add_theme_constant_override("outline_size", 34); _cont.pivot_offset = Vector2(600, 140)
	_av = _rot("", 42, .5, .24, Rect2(-500, -30, 1000, 60), HORIZONTAL_ALIGNMENT_CENTER); _av.modulate.a = 0; _contra = _rot("Contramão!", 66, .5, .5, Rect2(-400, -50, 800, 100), HORIZONTAL_ALIGNMENT_CENTER, Visual.VM); _contra.visible = false
	_monta_intro(); Jogo.mudou_controle.connect(func(on: bool): if principal: aviso("Controle conectado" if on else "Controle desconectado"); if not on and corrida.estado == "corrida" and not get_tree().paused and _pausa == null: pausa())
	if principal and not Jogo.dois and (DisplayServer.is_touchscreen_available() and not Jogo.args.has("pista") or Jogo.args.has("toque")): var tq: Control = preload("res://scripts/toque.gd").new(); tq._hud = self; _jogo.add_child(tq)
const MAPA := 184.0
## Na tela dividida cada painel encolhe para caber em meia altura.
func esc() -> float: return .74 if Jogo.dois else 1.0
var _pul_lug := 0.0; var _lug_ant := 0; var _pul_moe := 0.0; var _moe_ant := 0; var _pul_item := 0.0; var _ite_ant := ""; var _ys := {}; var _vm := 0.0
var _txt := ""; var _tempo := ""; var _cor_t := Color.WHITE
## O painel é feito de peças, e cada uma só é refeita quando o que ela mostra muda. No celular a conferência é em metade dos quadros.
var _pc := {}; var _cv: Control; var _seta: Control; var _cor_s := Color.WHITE
func _monta_painel() -> void:
	for q in [["item", _des_item], ["volta", _des_volta], ["tempo", _des_tempo], ["lugar", _des_lugar], ["base", _des_base], ["vel", _des_vel], ["termo", _des_termo], ["frevo", _des_frevo], ["seta", _des_seta], ["lista", _des_lista], ["rede", _des_rede], ["perfil", _des_perfil], ["rampa", _des_rampa], ["viz", _des_viz]]:
		var c := Control.new(); c.name = q[0]; c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE; _pn.add_child(c); c.draw.connect(_des_peca.bind(c, q[1])); _pc[q[0]] = [c, []]
	_seta = Control.new(); _seta.mouse_filter = MOUSE_FILTER_IGNORE; _pn.add_child(_seta); _seta.hide(); _seta.draw.connect(_des_ponta)
	_pino = Control.new(); _pino.mouse_filter = MOUSE_FILTER_IGNORE; _pn.add_child(_pino); _pino.visible = _tem_ladeira(); _pino.draw.connect(_des_pino)
func _des_peca(c: Control, f: Callable) -> void: _cv = c; f.call(_jogo.size / esc())
func _mudou(n: String, v: Array) -> void: var q: Array = _pc[n]; if q[1] != v: q[1] = v; (q[0] as Control).queue_redraw()
func _confere_painel() -> void:
	var e: Kart = eu; var ms := Time.get_ticks_msec(); var cur: bool = Jogo.modo in ["tempo", "passeio", "livre"]; var gira := e.item != "" and e.sorteio > 0.0; var passo := 33 if Jogo.avancado() else 66
	_mudou("item", [e.item, gira, e.qtd, _pul_item, ms if gira else ms / passo if e.item != "" else 0]); _mudou("volta", [_txt]); _mudou("tempo", [_tempo, _cor_t]); _mudou("base", [1])
	_mudou("lugar", [e.lugar, _pul_lug, e.moedas, _pul_moe, corrida._vivos().size() if Jogo.modo in ["eliminacao", "batalha"] else 0])
	_mudou("vel", [int(_vm), ms if e.turbo > 0.0 else 0, e.nivel() if e.der != 0 else 0]); var p: Pista = corrida.pista
	_mudou("termo", [roundi(e.pneu * 2.0), roundi(e.motor * 2.0), _pisca(e.pneu, 90.0) or _pisca(e.motor, 108.0), roundi(p.ar), roundi(lerpf(p.asf, p.ar + 5.0, e.na_sombra * .7))])
	if Jogo.modo != "tempo": _mudou("frevo", [roundi(_fv * 200.0), ms / passo if e.frevo >= 1.0 else 0, ms if e.ganhou.size() else 0])
	if p.mundo: _aponta(); _mudou("seta", [ms / 100])
	if not cur and not Jogo.dois and Som.toque.is_empty():      # no toque, o lugar da lista é dos botões
		var l := []; var anda := 0.0
		for k: Kart in corrida.karts:
			var alvo := 236.0 + (k.lugar - 1) * 30.0; var y: float = lerpf(_ys.get(k, alvo), alvo, .16)
			if absf(y - alvo) < .3: y = alvo
			_ys[k] = y; anda += y; l.append_array([k.lugar, k.fora_jogo, k.vidas, k.moedas if Jogo.modo == "moedas" else 0, k.item if k.sorteio <= 0.0 else ""])
		l.append(anda); _mudou("lista", l)
	if _pino.visible:      # ladeiras: o pino anda sobre o perfil da volta e a placa mostra a inclinação da rua
		var dl := p.direcao(e.s).y; var gr := roundi(dl / sqrt(maxf(.01, 1.0 - dl * dl)) * 100.0 * (1.0 if p.dir[e.idx].dot(e.frente(e.mov)) >= 0.0 else -1.0)); _mudou("perfil", [1]); _mudou("rampa", [gr if absi(gr) >= 5 else 0, ms / 160 % 4 if absi(gr) >= 5 else 0])
		var r := _r_perfil(_jogo.size / esc()); _pino.position = Vector2(lerpf(r.position.x + 9.0, r.end.x - 9.0, e.s / p.L), r.end.y - 7.0 - (r.size.y - 15.0) * (p.ponto(e.s).y - p.fundo) / p.desnivel)
	_confere_viz(); if corrida.rd: _mudou("rede", [ms / passo])
# ------------------------------------------------------------------ quem está logo à frente e logo atrás
## Duas placas no alto da tela, com o rosto, a posição, o nome e a diferença. O tempo é medido como na cronometragem: há quantos segundos o da frente passou pelo ponto onde o de trás está agora.
const MARCA := 3.0              # metros entre as marcas de passagem
const LIGA := ["de", "da", "do", "das", "dos", "e"]
const COR_VIZ := [Color("#2b56c4"), Color("#a3283c")]
var _pas := {}                  # kart -> hora em que passou por cada marca
var _viz := [null, null]; var _viz_t := ["", ""]; var _viz_p := [false, false]; var _viz_e := [0.0, 0.0]; var _viz_x := [-261.0, 11.0]; var _viz_h := 0.0
func _tem_viz() -> bool: return corrida.karts.size() > 1 and not Jogo.modo in ["tempo", "passeio", "livre"]
func _viz_visto() -> bool: return _viz[0] != null or _viz[1] != null
func _passagens() -> void:
	for k: Kart in corrida.karts:
		var n := int(floorf(k.prog / MARCA)) + 40; var l = _pas.get(k)
		if l == null: l = []; l.resize(maxi(0, n + 1)); l.fill(-1.0); _pas[k] = l      # o que ficou atrás da largada ninguém cronometrou
		while l.size() <= n: l.append(corrida.t)
## Segundos entre dois karts; negativo enquanto o da frente ainda não tem hora marcada naquele ponto.
func diferenca(atras: Kart, na_frente: Kart) -> float:
	var l: Array = _pas.get(na_frente, []); var x := atras.prog / MARCA + 40.0; var i := int(x); if i < 0 or i >= l.size() or float(l[i]) < 0.0: return -1.0
	if i + 1 >= l.size(): return maxf(0.0, corrida.t - float(l[i])) * clampf(1.0 - (x - i) / maxf(.001, na_frente.prog / MARCA + 40.0 - i), 0.0, 1.0)      # colados: o da frente ainda não chegou à marca seguinte
	return maxf(0.0, corrida.t - lerpf(l[i], l[i + 1], x - i))
func _confere_viz() -> void:
	if not _tem_viz(): return
	if Jogo.dois: _av.offset_top = 6.0 if _viz_visto() else -30.0; _av.offset_bottom = _av.offset_top + 60.0      # na tela dividida os avisos descem abaixo das placas
	_passagens(); var o: Array = corrida._ordem; var e: Kart = eu; var novo := [null, null]; var mt := Time.get_ticks_msec() * .001; var hora := mt >= _viz_h
	if corrida.valendo and not e.fim and not e.fora_jogo and o.size() >= e.lugar and o[e.lugar - 1] == e:
		if e.lugar > 1: novo[0] = o[e.lugar - 2]
		if e.lugar < o.size() and not o[e.lugar].fora_jogo: novo[1] = o[e.lugar]
	if hora: _viz_h = mt + .2
	var so: bool = (novo[0] == null) != (novo[1] == null); var v := []
	for i in 2:
		var k: Kart = novo[i]; if k != _viz[i]: _viz_e[i] = 0.0 if k else 1.0; _viz[i] = k; hora = true; _viz_x[i] = (-125.0 if so else [-261.0, 11.0][i])
		if k == null: continue
		_viz_e[i] = minf(1.0, _viz_e[i] + (.07 if Jogo.avancado() else .14)); _viz_x[i] = move_toward(_viz_x[i], -125.0 if so else [-261.0, 11.0][i], 12.0)
		if hora:
			var a: Kart = e if i == 0 else k; var b: Kart = k if i == 0 else e; var g := diferenca(a, b); _viz_p[i] = false
			if k.fim: _viz_t[i] = "chegou"
			elif Jogo.modo == "batalha": _viz_t[i] = "●".repeat(maxi(0, k.vidas))
			elif Jogo.modo == "moedas": _viz_t[i] = "%d moeda%s" % [k.moedas, "" if k.moedas == 1 else "s"]
			elif g >= 0.0 and g < .05: _viz_t[i] = "lado a lado"; _viz_p[i] = true
			elif g < 0.0: _viz_t[i] = "%d m" % maxi(1, roundi(b.prog - a.prog))
			else: _viz_t[i] = ("%.1f s" % g).replace(".", ",") if g < 9.95 else "%d s" % roundi(g); _viz_p[i] = g < 1.0
		v.append_array([k, k.lugar, _viz_t[i], _viz_p[i], _viz_e[i], _viz_x[i]])
	_mudou("viz", v)
## Nome que cabe: tira palavras do fim, sem deixar um "da" solto.
static func curto(n: String, w: float, tam: int) -> String:
	if Des.larg(Des.g(), n, tam) <= w: return n
	var q := Array(n.split(" "))
	while q.size() > 1 and (Des.larg(Des.g(), " ".join(q), tam) > w or q[-1] in LIGA): q.pop_back()
	var s := " ".join(q)
	while s.length() > 3 and Des.larg(Des.g(), s, tam) > w: s = s.left(-2) + "…" if s.ends_with("…") else s.left(-1) + "…"
	return s
func _q_viz() -> float: return 1.45 if Jogo.dois else 1.0      # na tela dividida a letra pequena some
func _r_viz(z: Vector2, i: int) -> Rect2: var q := _q_viz(); return Rect2(z.x * .5 + _viz_x[i] * q, 92.0 if _tem_ladeira() or not Jogo.dois else 22.0, 250 * q, 48 * q)
func _des_viz(z: Vector2) -> void:
	var q := _q_viz()
	for i in 2:
		var k: Kart = _viz[i]; if k == null: continue
		var m := Des.mola(_viz_e[i]); var a := clampf(_viz_e[i] * 2.5, 0.0, 1.0); var r := _r_viz(z, i); r.position.y += (1.0 - m) * (-26.0 if i == 0 else 26.0); var alerta: bool = _viz_p[i]; var s := 1.0 if i == 0 else -1.0; var o := r.position
		var cr: Color = COR_VIZ[i]; var ap := Des.OURO if i == 0 else Color("#ffb3a6"); Des.quadro(_cv, r, Color(cr, .95 * a), Color(Des.NOITE, .92 * a), Color(ap, a) if alerta else Color(1, 1, 1, .75 * a), 3.0 if alerta else 2.0)
		var c := o + Vector2(17, 24) * q; Des.tri(_cv, PackedVector2Array([c + Vector2(0, -10.0 * s) * q, c + Vector2(10, 7.0 * s) * q, c + Vector2(-10, 7.0 * s) * q]), Color(ap, a))
		Des.texto(_cv, Des.t(), o + Vector2(51, 35) * q, "%dº" % k.lugar, int(30 * q), Color(1, 1, 1, a), {al = 1, ow = int(9 * q)}); Des.rosto(_cv, k.id, Rect2(o + Vector2(77, -4) * q, Vector2(54, 52) * q), Color(1, 1, 1, a))
		Des.texto(_cv, Des.g(), o + Vector2(144, 19) * q, curto(corrida.nome(k), 104.0 * q, int(18 * q)), int(18 * q), Color(Des.OURO if k.pessoa else Color.WHITE, a), {ow = int(6 * q)}); Des.texto(_cv, Des.t(), o + Vector2(140, 43) * q, _viz_t[i], int((25 if _viz_t[i].length() < 9 else 21) * q), Color(ap if alerta else Color.WHITE, a), {ow = int(8 * q), inc = .12})
## Perfil da volta, no alto da tela: laranja onde sobe, verde onde desce. Só existe em pista com ladeira de verdade.
var _pino: Control
func _tem_ladeira() -> bool: return corrida.pista.mundo == null and corrida.pista.desnivel > 12.0
func _r_perfil(z: Vector2) -> Rect2: return Rect2(z.x * .5 - 190.0, 22, 380, 54)
func _des_perfil(z: Vector2) -> void:
	if not _tem_ladeira(): return
	var p: Pista = corrida.pista; var r := _r_perfil(z); Des.quadro(_cv, r, Color(Des.NOITE, .86), Color(Des.TINTA, .86), Color(1, 1, 1, .8), 2.0, true, .0); var N := 91; var w := (r.size.x - 18.0) / N
	for i in N:
		var s0 := p.L * i / N; var s1 := p.L * (i + 1) / N; var a := (p.ponto(s0).y - p.fundo) / p.desnivel; var b := (p.ponto(minf(s1, p.L - .01)).y - p.fundo) / p.desnivel; var g := (b - a) * p.desnivel / (s1 - s0); var x := r.position.x + 9.0 + i * w; var y := r.end.y - 5.0; var h := r.size.y - 17.0
		var cr := Color("#7f9ccf").lerp(Color("#ff8a2a"), clampf((g - .025) * 18.0, 0, 1)) if g >= 0.0 else Color("#7f9ccf").lerp(Color("#3fd07a"), clampf((-g - .025) * 18.0, 0, 1))
		Des.tri(_cv, PackedVector2Array([Vector2(x, y - 3.0 - h * a), Vector2(x + w + .3, y - 3.0 - h * b), Vector2(x + w + .3, y), Vector2(x, y)]), cr)
func _des_pino() -> void:
	for w in [[5.5, Des.TINTA], [3.0, Color.WHITE], [0.0, Des.VERM]]: var g: float = w[0]; Des.tri(_pino, PackedVector2Array([Vector2(0, 2 + g * .9), Vector2(-9 - g, -15 - g * .8), Vector2(9 + g, -15 - g * .8)]), w[1])
## A placa amarela da ladeira, com a inclinação de agora. A seta caminha no sentido da rua.
func _des_rampa(z: Vector2) -> void:
	var v: Array = _pc["rampa"][1]; if v.is_empty() or int(v[0]) == 0: return
	var g: int = v[0]; var r := _r_perfil(z); var c := Vector2(r.end.x + 52.0, r.position.y + 31.0); var A := Color("#ffc61a")
	for w in [[41.0, Des.TINTA], [37.5, A], [34.0, Des.TINTA], [31.5, A]]: var q: float = w[0]; Des.tri(_cv, PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), w[1])
	for i in 3:
		var o := c + Vector2(0, (6.0 - i * 9.0) if g > 0 else (-14.0 + i * 9.0)); var s := -1.0 if g > 0 else 1.0; var a := 1.0 if i == int(v[1]) % 4 else .55
		Des.tri(_cv, PackedVector2Array([o + Vector2(-13, 0), o + Vector2(0, 8.0 * s), o + Vector2(0, 13.0 * s), o + Vector2(-13, 5.0 * s)]), Color(Des.TINTA, a)); Des.tri(_cv, PackedVector2Array([o + Vector2(13, 0), o + Vector2(0, 8.0 * s), o + Vector2(0, 13.0 * s), o + Vector2(13, 5.0 * s)]), Color(Des.TINTA, a))
	Des.texto(_cv, Des.t(), c + Vector2(42, 12), "%d%%" % absi(g), 31, Color("#ffb35a") if g > 0 else Color("#7df0a4"), {ow = 10, inc = .12})
static func _pisca(v: float, b: float) -> bool: return v > b and fmod(Time.get_ticks_msec() * .004, 1.0) < .5
## Em rede: quem a câmera acompanha, quem falta chegar e se a sala parou de responder.
func _des_rede(z: Vector2) -> void:
	if corrida.rd == null: return
	var rd: CorridaRede = corrida.rd; var L := []; var f := rd.fecha_em(); var mu := Rede.mudo(1); var g := Rede.resgate
	if g and not g.dono: L.append(["Procurando a sala" + ".".repeat(int(Time.get_ticks_msec() * .002) % 4), 28, Color("#ff8a7a")]); L.append(["A corrida continua, e seu lugar está guardado.", 21, Color.WHITE])
	elif g and g.seg() < 60.0: L.append(["Sem sinal dos outros. A corrida continua.", 22, Color("#ff8a7a")])
	elif mu > 1.5: L.append(["Sem sinal da sala há %d s" % int(mu), 30, Color("#ff8a7a")])
	if eu.fim or eu.fora_jogo:
		if rd.vendo and rd.vendo != eu: L.append(["Assistindo a " + corrida.nome(rd.vendo), 32, Des.OURO])
		var n := rd.na_pista().map(func(k): return corrida.nome(k)); if n.size() and Jogo.modo in ["rapida", "copa"]: L.append(["Ainda na rua: " + ", ".join(n), 22, Color.WHITE])
	if f < 999.0 and not (eu.fim and rd.na_pista().is_empty()): L.append(["A corrida fecha em %d s" % maxi(0, ceili(f)), 22 if eu.fim else 28, Color("#ff8a7a") if f < 10.0 else Color.WHITE])
	if rd.guiando: L.append(["A máquina está guiando por você", 30, Des.OURO]); L.append(["Mexa em qualquer comando para voltar.", 21, Color.WHITE])
	var ve := eu.fim or eu.fora_jogo; var y := 72.0 if ve else 150.0 if _viz_visto() else 92.0; var de := 46.0 if ve else 0.0; _av.offset_top = de - 30.0; _av.offset_bottom = de + 30.0      # para quem assiste há mais linhas: os avisos da corrida descem
	for q in L: var tam: int = q[1]; y += tam * 1.15; Des.texto(_cv, Des.t() if tam > 26 else Des.g(), Vector2(z.x * .5, y), q[0], tam, q[2], {al = 1, ow = 10})
	var yf := 330.0 + eu.ganhou.size() * 28.0; for x in _fl: _dito(_cv, Vector2(30.0 - 70.0 * (1.0 - Des.mola(minf(1.0, (DITO - x[2]) * 5.0))), yf), x); yf += 50.0
# ------------------------------------------------------------------ falar com a sala
const DITO := 2.8               # segundos que uma frase fica na tela
## Um botão só: a frase combina com o que acabou de acontecer, e apertar de novo passa para a seguinte. Quem tem teclado escolhe pelo número.
const CONVERSA := {"levou": [0, 1, 7], "acertou": [3, 5, 6], "passou": [2, 6, 4], "perdeu": [7, 0, 2], "bem": [6, 4, 2], "fim": [4, 5, 0], "": [2, 6, 0, 4]}
var _fl := []                   # frases na tela: [piloto, frase, segundos que faltam]
var _cx := ""; var _tcx := 0.0; var _nfa := 0; var _rod := false; var _ace := 0; var _lfa := 0
func _falou(q: int, i: int) -> void:
	var id: String = Rede.gente.get(q, {}).get("piloto", "passista"); var k: Kart = corrida.rd.kart_de(q); if k: id = k.id; corrida.rd.disse(k, i)
	_fl = _fl.filter(func(f): return f[0] != id); _fl.append([id, i, DITO]); if _fl.size() > 3: _fl.pop_front()
	Som.fala(id, i, 0.0 if q == Rede.eu() else -3.0)
func fala_agora() -> void:
	var fim: bool = eu.fim or eu.fora_jogo; var l: Array = CONVERSA["bem" if fim and eu.lugar < 4 and not eu.fora_jogo else "fim" if fim else _cx if _tcx > 0.0 else ""]; if Rede.fala(l[_nfa % l.size()]): _nfa += 1
func _ouve_corrida(d: float) -> void:
	var n := ""; _tcx -= d; for f in _fl: f[2] -= d
	_fl = _fl.filter(func(f): return f[2] > 0.0); if eu.lugar != _lfa: n = "passou" if eu.lugar < _lfa else "perdeu"
	if eu.acertos > _ace: n = "acertou"
	if eu.rodando > 0.0 and not _rod: n = "levou"
	_lfa = eu.lugar; _ace = eu.acertos; _rod = eu.rodando > 0.0; if n != "" and corrida.valendo: _cx = n; _tcx = 5.0; _nfa = 0
	if Input.is_action_just_pressed("fala") and not corrida.menu: fala_agora()
	if _fr.size() and Rede.publica(): var s: Label = _fr[1]; var f := ceili(Rede.falta_voltar()) if Rede.falta_voltar() < 99.0 else 0; s.visible = true; s.text = ("A próxima etapa começa em %d s" if _fr[2] and Jogo.copa_etapa < Jogo.copa_pistas().size() - 1 else "Todos voltam para a sala em %d s") % f if f > 0 else "Voltando para a sala"
func _unhandled_key_input(e: InputEvent) -> void:
	if corrida.rd == null or not principal or not e is InputEventKey or not e.pressed or e.echo or corrida.menu: return
	var i: int = e.physical_keycode - KEY_1; if i >= 0 and i < Rede.FALAS.size(): Rede.fala(i)
## O rosto de quem falou e o balão com a frase.
static func _dito(c: CanvasItem, p: Vector2, f: Array, al := 0) -> void:
	var a := clampf(float(f[2]) * 4.0, 0.0, 1.0); var s: String = Rede.FALAS[f[1]]; var w := Des.larg(Des.t(), s, 27) + 34.0; if al == 2: p.x -= w + 62.0
	Des.quadro(c, Rect2(p, Vector2(50, 44)), Color(Des.OURO, a), Color(Des.BRASA, a), Color(1, 1, 1, a), 2.5); Des.rosto(c, f[0], Rect2(p, Vector2(50, 44)), Color(1, 1, 1, a)); var r := Rect2(p + Vector2(62, 4), Vector2(w, 36))
	Des.tri(c, PackedVector2Array([r.position + Vector2(8, 10), r.position + Vector2(-12, 24), r.position + Vector2(8, 26)]), Color(1, 1, 1, a)); Des.placa(c, r.grow(3), Color(Des.TINTA, a * .85), Color(Des.TINTA, a * .85), .06); Des.placa(c, r, Color(1, 1, 1, a), Color(.86, .90, 1.0, a), .06); Des.texto(c, Des.t(), r.get_center() + Vector2(0, 10), s, 27, Color(Des.VERM.darkened(.12), a), {al = 1})
## Frevômetro: enche na pilotagem com estilo; cheio, pisca com o nome do especial e a tecla.
var _fv := 0.0
func _des_frevo(_z: Vector2) -> void:
	var e: Kart = eu
	if Jogo.modo == "tempo": return
	var r := Rect2(34, 250, 214, 26); var cheio := e.frevo >= 1.0; var pu := .5 + .5 * sin(Time.get_ticks_msec() * .012)
	Des.quadro(_cv, r, Color(Des.NOITE, .92), Color(Des.TINTA, .92), Des.OURO.lerp(Color.WHITE, pu) if cheio else Color(1, 1, 1, .7), 3.0 if cheio else 2.0)
	var n := 10; var w := (r.size.x - 18.0) / n
	for i in n:
		var g := clampf(_fv * n - i, 0, 1); var q := Rect2(r.position.x + 9 + i * w, r.position.y + 6, w - 3, r.size.y - 12); var c := Des.OURO.lerp(Des.VERM, float(i) / n) if not cheio else Color.from_hsv(fmod(Time.get_ticks_msec() * .0006 + i * .07, 1.0), .75, 1.0)
		Des.tri(_cv, PackedVector2Array([q.position + Vector2(4, 0), Vector2(q.end.x + 4, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), Color(1, 1, 1, .13)); if g > .05: Des.tri(_cv, PackedVector2Array([q.position + Vector2(4, 0), Vector2(q.position.x + 4 + q.size.x * g, q.position.y), Vector2(q.position.x + q.size.x * g, q.end.y), Vector2(q.position.x, q.end.y)]), c)
	if cheio: Des.texto(_cv, Des.t(), Vector2(34, 306), Jogo.tecla("especial", e.suf != "") + corrida.ESPECIAIS[e.id], 25, Des.OURO.lerp(Color.WHITE, pu), {ow = 9, inc = .12})
	else: Des.texto(_cv, Des.g(), Vector2(34, 300), "Frevômetro", 17, Color(1, 1, 1, .85), {ow = 6})
	var y := 336.0
	for q in e.ganhou: var a := clampf(float(q[1]) * 2.0, 0, 1); Des.texto(_cv, Des.t(), Vector2(34 + (1.0 - clampf((2.0 - q[1]) * 7.0, 0, 1)) * -60.0, y), q[0], 23, Color(1, 1, 1, a), {ow = 8, oc = Color(Des.TINTA, a), inc = .12}); y += 28.0
## Mundo aberto: seta grande que aponta para a entrega ou, sem entrega, para a sombrinha mais próxima quando ela está perto.
var _alvo_s := [Vector3.INF, ""]
func _aponta() -> void:
	var mu: Mundo = corrida.pista.mundo; var o := eu.global_position; var al := mu.destino; var cor := Des.OURO; var tx := mu.rotulo()
	if mu.vivo.racha.has("alvo") and mu.vivo.racha.fase != "procura": al = mu.vivo.racha.alvo; tx = "Chegada"
	if al == Vector3.INF:
		var md := 60.0 * 60.0; cor = Color("#ff5fa2"); tx = "Sombrinha"
		for s in mu.sombr: var q: float = s.p.distance_squared_to(o); if q < md: md = q; al = s.p
	_alvo_s = [al, tx]; _seta.visible = al != Vector3.INF
	if al == Vector3.INF: return
	var dd := al - o
	if al == mu.destino or tx == "Chegada":      # a seta mostra a próxima esquina da rota, não a linha reta por cima dos prédios
		for v in mu.vivo.resta_gps(): dd = Vector3(v.x - o.x, 0, v.y - o.z); if dd.length() > 24.0: break
	_seta.rotation = -wrapf(atan2(-dd.x, -dd.z) - eu.yaw, -PI, PI); _seta.position = Vector2(_jogo.size.x / esc() * .5, 64); if cor != _cor_s: _cor_s = cor; _seta.queue_redraw()
func _des_ponta() -> void:
	for w in [[6.5, Des.TINTA], [3.0, Color.WHITE], [0.0, _cor_s]]:
		var g: float = w[0]; Des.tri(_seta, PackedVector2Array([Vector2(0, -34 - g * 1.5), Vector2(26 + g * 1.3, 8 + g), Vector2(-26 - g * 1.3, 8 + g)]), w[1]); Des.tri(_seta, PackedVector2Array([Vector2(-10 - g, 5), Vector2(10 + g, 5), Vector2(10 + g, 28 + g), Vector2(-10 - g, 28 + g)]), w[1])
func _des_seta(z: Vector2) -> void:
	if corrida.pista.mundo == null: return
	var mu: Mundo = corrida.pista.mundo; var o := eu.global_position; var al: Vector3 = _alvo_s[0]
	if mu.vivo.perto_de:      # um conhecido por perto: dá para chamar para um racha
		var id: String = mu.vivo.perto_de.id; var s := "Racha com %s" % Jogo.PILOTOS[id][0]; var tc := Jogo.tecla_item(); var w := Des.larg(Des.t(), s, 27) + 86.0 + (Des.larg(Des.t(), tc, 27) + 22.0 if tc != "" else 0.0); var r := Rect2(z.x * .5 - w * .5, z.y - 196.0, w, 44); Des.quadro(_cv, r, Color("#3a62d8"), Des.NOITE, Des.OURO, 3.0); Des.rosto(_cv, id, Rect2(r.position + Vector2(8, -6), Vector2(54, 50))); var x0 := r.position.x + 70.0
		if tc != "": Des.texto(_cv, Des.t(), Vector2(x0, r.position.y + 32), tc, 27, Des.OURO, {ow = 9}); x0 += Des.larg(Des.t(), tc, 27) + 16.0
		Des.texto(_cv, Des.t(), Vector2(x0, r.position.y + 32), s, 27, Color.WHITE, {ow = 9})
	if al != Vector3.INF: Des.texto(_cv, Des.g(), Vector2(z.x * .5, 126), "%s a %d m" % [_alvo_s[1], int(mu.vivo._falta_minha() if _alvo_s[1] == "Chegada" else Vector2(al.x - o.x, al.z - o.z).length())], 20, Color.WHITE, {al = 1, ow = 7})
func _des_volta(_z: Vector2) -> void:
	var w := Des.larg(Des.t(), _txt, 27) + 34; var x := 34.0; Des.quadro(_cv, Rect2(x, 158, w, 36), Color("#2b4fae"), Des.NOITE, Color(1, 1, 1, .85), 2.5); Des.texto(_cv, Des.t(), Vector2(x + w * .5, 186), _txt, 27, Color.WHITE, {al = 1, ow = 7, inc = .12})
func _des_tempo(_z: Vector2) -> void: Des.texto(_cv, Des.t(), Vector2(30, 232), _tempo, 29, _cor_t, {ow = 10, inc = .12})
func _des_lugar(z: Vector2) -> void:
	var y := z.y - 34.0; var e: Kart = eu
	if not Jogo.modo in ["tempo", "passeio", "livre"]:
		var c: Color = [Des.OURO, Color("#eaf0fa"), Color("#f2a25c")][e.lugar - 1] if e.lugar <= 3 else Color.WHITE; var f: Color = [Des.VERM, Des.AZUL, Color("#8a3d12")][e.lugar - 1] if e.lugar <= 3 else Des.AZUL; var k := 1.0 + _pul_lug * .45; var n := str(e.lugar); var tam := 142
		Des.letreiro(_cv, Vector2(40, y), n, tam, c, f, 0, k); var w := Des.larg(Des.t(), n, tam) * k; Des.letreiro(_cv, Vector2(44 + w, y - 52 * k), "º", 72, c, f, 0, k); Des.texto(_cv, Des.g(), Vector2(52 + w, y - 2), "de %d" % (corrida._vivos().size() if Jogo.modo in ["eliminacao", "batalha"] else corrida.karts.size()), 26, Color.WHITE, {ow = 9}); y -= 138
	if Jogo.modo != "passeio":
		var r := Rect2(46, y - 34, 96, 34); Des.quadro(_cv, r, Color(Des.NOITE, .92), Color(Des.TINTA, .92), Color(1, 1, 1, .55), 2.0, false); var q := 25.0 * (1.0 + _pul_moe * .5); _cv.draw_texture_rect(_icones.moeda, Rect2(r.position + Vector2(8 - q, 17 - q), Vector2(q * 2, q * 2)), false); Des.texto(_cv, Des.t(), Vector2(r.end.x - 14, r.end.y - 6), str(e.moedas), 28, Des.OURO, {al = 2, ow = 8})
## Velocímetro em arco, turbo, carga da derrapagem e termômetros de pneus e motor. Aqui, o fundo, que não muda.
const RV := 92.0
func _risco(c: Vector2, i: int, cor: Color) -> void: var d := Vector2.from_angle(lerpf(PI * .80, PI * 2.20, (i + .5) / 26.0)); _cv.draw_line(c + d * (RV - 14), c + d * (RV + 5), cor, 7.0, true)
func _tubo(c: Vector2, i: int) -> Vector2: return Vector2(c.x - RV - 62 - i * 52, c.y + RV + 6)
func _des_base(z: Vector2) -> void:
	var c := Vector2(z.x - 142, z.y - 136); var T := Des.TINTA; Des.disco(_cv, c + Vector2(4, 7), RV + 15, Color(T, .32)); Des.disco(_cv, c, RV + 14, Color(T, .90)); Des.anel(_cv, c, RV + 12, 2.5, Color(1, 1, 1, .85))
	for i in 26: _risco(c, i, Color(1, 1, 1, .15))
	Des.texto(_cv, Des.g(), c + Vector2(0, 36), "km/h", 19, Color(1, 1, 1, .85), {al = 1, ow = 4})
	for i in 3: var r := Rect2(c.x - 39 + i * 27, c.y + 47, 23, 9); Des.placa(_cv, r.grow(2), T, T, .4); Des.placa(_cv, r, Color(1, 1, 1, .18), Color.TRANSPARENT, .4)
	for w in [[17.0, 9.5, T], [14.0, 7.0, Color.WHITE], [11.5, 4.6, Color("#26346f")]]:
		for i in 2: var p := _tubo(c, i); Des.disco(_cv, p - Vector2(0, 14), w[0], w[2]); _cv.draw_line(p - Vector2(0, 14), p - Vector2(0, 92), w[2], w[1] * 2.0); Des.disco(_cv, p - Vector2(0, 92), w[1], w[2])
	for i in 2: Des.texto(_cv, Des.g(), _tubo(c, i) + Vector2(0, 24), ["Pneus", "Motor"][i], 17, Color.WHITE, {al = 1, ow = 6})
func _des_vel(z: Vector2) -> void:
	var e: Kart = eu; var c := Vector2(z.x - 142, z.y - 136); var f := clampf(int(_vm) / 150.0, 0, 1)
	for i in 26: var g := (i + .5) / 26.0; if g <= f: _risco(c, i, Color("#38d06a").lerp(Des.OURO, clampf(g * 2.0, 0, 1)).lerp(Des.VERM, clampf(g * 2.0 - 1.0, 0, 1)))
	if e.turbo > 0.0: Des.anel(_cv, c, RV + 12, 5.0, Color(Des.OURO, .6 + .4 * sin(Time.get_ticks_msec() * .03)))
	Des.texto(_cv, Des.t(), c + Vector2(0, 12), str(int(_vm)), 58, Des.OURO if e.turbo > 0.0 else Color.WHITE, {al = 1, ow = 13, inc = .12}); var nivel := e.nivel() if e.der != 0 else 0
	for i in mini(nivel, 3): Des.placa(_cv, Rect2(c.x - 39 + i * 27, c.y + 47, 23, 9), [Color("#4fb4ff"), Des.BRASA, Color("#ff4fd0")][i], Color.TRANSPARENT, .4)
func _des_termo(z: Vector2) -> void:
	var e: Kart = eu; var c := Vector2(z.x - 142, z.y - 136); var p: Pista = corrida.pista; var h: Dictionary = Pista.HORAS[p.hora]
	for i in 2:
		var v: float = [e.pneu, e.motor][i]; var mi: float = [35.0, 60.0][i]; var ma: float = [115.0, 125.0][i]; var b: float = [90.0, 108.0][i]; var o := _tubo(c, i)
		var cr := Color("#5fb4ff") if v < 60.0 else Color("#46d272") if v <= b else Color("#ffb52a") if v < b + 8.0 else Color("#ff4a3a"); Des.disco(_cv, o - Vector2(0, 14), 10.0, cr); _cv.draw_line(o - Vector2(0, 14), o - Vector2(0, 20.0 + 70.0 * clampf((v - mi) / (ma - mi), 0, 1)), cr, 7.0)
		Des.texto(_cv, Des.g(), o - Vector2(0, 106), "%d°" % roundi(v), 20, Color("#ff8a7a") if _pisca(v, b) else Color.WHITE, {al = 1, ow = 7})
	var pe := Vector2(c.x, c.y + RV + 30) if Som.toque.is_empty() or Jogo.cfg.acelera else Vector2(z.x - 118, 246)      # com o pedal na tela, hora e calor vão para baixo do mapa
	if not Jogo.dois: Des.texto(_cv, Des.g(), pe, "%s   ar %d°   chão %d°" % [h.rel, roundi(p.ar), roundi(lerpf(p.asf, p.ar + 5.0, e.na_sombra * .7))], 17, Color.WHITE, {al = 1, ow = 6})
## Classificação com os rostos; as linhas deslizam quando alguém ultrapassa.
func _des_lista(z: Vector2) -> void:
	if _ys.is_empty(): return
	for k: Kart in corrida.karts:
		var y: float = _ys.get(k, 0.0); var meu := k == eu; var r := Rect2(z.x - (150 if meu else 134), y, 118 if meu else 102, 27); var a := .45 if k.fora_jogo else 1.0
		if meu: Des.quadro(_cv, r, Color(Des.OURO, a), Color(Des.BRASA, a), Color.WHITE, 2.0, false)
		else: Des.placa(_cv, r, Color(Des.TINTA, .72 * a), Color(Des.NOITE, .60 * a))
		Des.texto(_cv, Des.t(), Vector2(r.position.x + 17, y + 22), str(k.lugar), 22, Color(1, 1, 1, a), {al = 1, ow = 6}); Des.rosto(_cv, k.id, Rect2(r.position.x + 32, y - 3, 34, 30), Color(1, 1, 1, a))
		var ex := "●".repeat(maxi(0, k.vidas)) if Jogo.modo == "batalha" else str(k.moedas) if Jogo.modo == "moedas" else ""
		if k.pessoa and not meu: Des.texto(_cv, Des.g(), Vector2(r.position.x - 8, y + 20), k.apelido if k.apelido != "" else "•", 17, Color(1, 1, 1, a), {al = 2, ow = 6})
		if ex != "": Des.texto(_cv, Des.g(), Vector2(r.end.x - 8, y + 21), ex, 18, Color(1, 1, 1, a), {al = 2, ow = 5})
		else:
			var it := k.item if k.sorteio <= 0.0 else ""
			if it != "": _cv.draw_texture_rect(_icones[it], Rect2(r.end.x - 36, y - 2, 30, 30), false, Color(1, 1, 1, a))
func _monta_intro() -> void:
	_intro = Control.new(); _intro.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _intro.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_intro); var J: Dictionary = corrida.pista.J; var a := Visual.rotulo(J.nome, 84, Color.WHITE, true, 22); var b := Visual.rotulo("%s   %s, %d °C" % [J.bairro, Pista.HORAS[corrida.pista.hora].rel, roundi(corrida.pista.ar)], 32, Visual.AM, false, 10)
	if corrida.rd: var q := Control.new(); q.set_anchors_and_offsets_preset(PRESET_FULL_RECT); q.mouse_filter = MOUSE_FILTER_IGNORE; _intro.add_child(q); q.draw.connect(_des_espera.bind(q)); var tw := q.create_tween().set_loops(); tw.tween_callback(q.queue_redraw); tw.tween_interval(.1)
	_intro.add_child(a); _intro.add_child(b); a.anchor_top = 1; a.anchor_bottom = 1; a.offset_left = 56; a.offset_top = -190; b.anchor_top = 1; b.anchor_bottom = 1; b.offset_left = 60; b.offset_top = -88
func _des_espera(c: Control) -> void:
	var s := "Esperando: " + ", ".join(Rede.esperando) if Rede.esperando.size() else "Todos prontos!" if Rede.t0 != INF else "Preparando a largada"; var w := Des.larg(Des.t(), s, 30) + 70.0
	Des.quadro(c, Rect2(c.size.x * .5 - w * .5, 40, w, 52), Color("#2b4fae"), Des.NOITE, Des.OURO if Rede.t0 != INF else Color.WHITE, 3.0); Des.texto(c, Des.t(), Vector2(c.size.x * .5, 77), s, 30, Color.WHITE, {al = 1, ow = 10, inc = .12})
	if Rede._aqui().size() > 0 or not Rede.dono(): Des.texto(c, Des.g(), Vector2(c.size.x * .5, 118), "Para falar com a sala: " + Jogo.tecla_fala() + ".", 21, Color.WHITE, {al = 1, ow = 7})
func modo_corrida() -> void: _intro.visible = false; _jogo.visible = true
func contagem(n: int) -> void:
	_cont.text = str(n) if n > 0 else "É frevo!"; _cont.modulate.a = 1; _cont.scale = Vector2.ONE * 1.5; var tw := create_tween(); tw.tween_property(_cont, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(.35); tw.tween_property(_cont, "modulate:a", 0.0, .3)
func aviso(x: String) -> void: _av.text = x; _ta = 1.7
func volta(v: int, tv: float) -> void: aviso(("Última volta!   " if v == int(corrida.pista.J.voltas) else "Volta %d   " % v) + Jogo.tempo(tv)); _ta = 2.6
func cam_dentro() -> bool: return eu != null and eu._dentro
func marco(n: String, x: String) -> void: _mn.text = n; _mt.text = x; _tm = 5.0
## Para o que pode esperar a vez: a placa que já está na tela fica ao menos dois segundos e meio, para dar tempo de ler.
var _mq := []
func marco_depois(n: String, x: String) -> void:
	if _tm <= 2.5: marco(n, x)
	elif _mq.size() < 4: _mq.append([n, x])
func chegou(l: int) -> void: _cont.text = ("Você venceu!" if l == 1 and Jogo.modo in ["eliminacao", "batalha", "moedas"] else "%dº lugar!" % l) if not Jogo.modo in ["tempo", "passeio"] else Jogo.tempo(eu.tempo_final); _cont.modulate.a = 1; _cont.scale = Vector2.ONE; _cont.add_theme_font_size_override("font_size", 150); if corrida.rd: var tw := create_tween(); tw.tween_interval(4.0); tw.tween_property(_cont, "modulate:a", 0.0, .5)      # sai da frente de quem vai assistir ao resto
func _process(_d: float) -> void:
	var d := _d
	_medidor(d); if corrida.rd: _ouve_corrida(d)
	if principal and Input.is_action_just_pressed("pausa") and corrida.estado != "fim":
		if _opc: _fecha_opcoes()
		elif _mapao: pass
		elif _qf != Engine.get_process_frames(): pausa()
	if principal and corrida.pista.mundo and Input.is_action_just_pressed("mapa") and _qf != Engine.get_process_frames() and not get_tree().paused: _abre_mapa()
	if principal and corrida.pista.mundo and Input.is_action_just_pressed("radio") and not get_tree().paused: troca_radio()
	if not _jogo.visible or eu == null: return
	var e: Kart = eu; _fv = lerpf(_fv, e.frevo, 1.0 - exp(-9.0 * _d))
	for q in e.ganhou: q[1] -= _d
	e.ganhou = e.ganhou.filter(func(q): return q[1] > 0.0)
	var cont: bool = corrida.pista.fechado; var normal: String = "Volta %d de %d" % [clampi(e.volta, 1, int(corrida.pista.J.voltas)), int(corrida.pista.J.voltas)] if cont else "Faltam %.1f km" % (maxf(0, corrida.total - e.prog) / 1000.0); var tempo_txt := Jogo.tempo(maxf(.001, corrida.t if not e.fim else e.tempo_final)); var cor := Color.WHITE
	match Jogo.modo:
		"eliminacao": normal = "Restam %d karts" % corrida._vivos().size(); tempo_txt = "Corte em %d s" % ceili(corrida.restam); cor = Color("#ff6a5a") if corrida.restam < 6.0 else Des.OURO
		"batalha": normal = "Balões: %d" % maxi(0, e.vidas); tempo_txt = Jogo.tempo(maxf(.001, corrida.restam)); cor = Color("#ff6a5a") if corrida.restam < 20.0 else Des.OURO
		"moedas": normal = "Moedas: %d" % e.moedas; tempo_txt = Jogo.tempo(maxf(.001, corrida.restam)); cor = Color("#ff6a5a") if corrida.restam < 15.0 else Des.OURO
		"passeio": normal = "Pontos vistos: %d de %d" % [corrida._nomes_marcos().filter(func(n): return corrida.vistos.has(n)).size(), corrida._nomes_marcos().size()]
	if corrida.pista.mundo:
		var mu: Mundo = corrida.pista.mundo; normal = mu.placar(); tempo_txt = "Entregas: %d" % mu.feitas; cor = Color.WHITE
		if not mu.entrega.is_empty(): normal = "Entrega em %d s" % ceili(mu.restam); var fd: Vector3 = mu.destino - e.global_position; tempo_txt = "Faltam %d m" % int(Vector2(fd.x, fd.z).length()); cor = Color("#ff6a5a") if mu.restam < 8.0 else Des.OURO
		if mu.vivo.racha.get("fase", "") in ["conta", "vale"]:
			var ra := mu.vivo._falta_dele() - mu.vivo._falta_minha(); normal = "Racha: faltam %d m" % int(mu.vivo._falta_minha()); tempo_txt = "Lado a lado" if absf(ra) < 4.0 else ("Na frente: %d m" if ra > 0.0 else "Atrás: %d m") % int(absf(ra)); cor = Des.OURO if ra > -4.0 else Color("#ff6a5a")
	_txt = normal; _tempo = tempo_txt; _cor_t = cor; _vm = lerpf(_vm, absf(e.vel) * 3.6, 1.0 - exp(-12.0 * d))
	if e.lugar != _lug_ant: _pul_lug = 1.0; _lug_ant = e.lugar
	if e.moedas != _moe_ant: _pul_moe = 1.0; _moe_ant = e.moedas
	var itv := e.item if e.sorteio <= 0.0 else ""
	if itv != _ite_ant: _pul_item = 1.0 if itv != "" else 0.0; _ite_ant = itv
	_pul_lug = move_toward(_pul_lug, 0.0, d * 3.5); _pul_moe = move_toward(_pul_moe, 0.0, d * 5.0); _pul_item = move_toward(_pul_item, 0.0, d * 3.0)
	var r: String = corrida.pista.mundo.rua if corrida.pista.mundo and corrida.pista.mundo.rua != "" else corrida.pista.rua(e.s); if r != _rua.text or _bai.text != String(corrida.pista.J.bairro): _rua.text = r; _bai.text = corrida.pista.J.bairro; var lim := 214.0 if _tem_ladeira() else 430.0; _rua.add_theme_font_size_override("font_size", clampi(int(25.0 * lim / maxf(1.0, Des.larg(Des.g(), r, 25))), 14, 25)); _placa.reset_size()
	var tq := not Som.toque.is_empty(); var alto := cam_dentro() or tq      # com os botões na tela, o rodapé é deles
	if alto != _alto: _alto = alto; var livre: bool = tq and corrida.pista.mundo != null; _marco.anchor_top = 0.0 if alto else 1.0; _marco.anchor_bottom = _marco.anchor_top; var ym := 12.0 if livre else 154.0 if _tem_viz() else 58.0; _marco.offset_top = ym if alto else -128.0; _marco.offset_bottom = ym + 94.0 if alto else -34.0; _marco.offset_left = -262.0 if livre else -270.0; _marco.offset_right = 240.0 if livre else 270.0
	_tm -= d; if _mq.size() and _tm <= 2.5: var mq: Array = _mq.pop_front(); marco(mq[0], mq[1])
	_marco.modulate.a = move_toward(_marco.modulate.a, 1.0 if _tm > 0 else 0.0, d * 4); _ta -= d; _av.modulate.a = move_toward(_av.modulate.a, 1.0 if _ta > 0 else 0.0, d * 6)
	_contra.visible = e.contramao > .8 and not e.fim; _qd += 1; if Jogo.avancado() or _qd % 2 == 0: _confere_painel()      # no celular, em metade dos quadros
var _qd := 0; var _alto := false; var _opc: Control; var _qf := -1
## Quadros por segundo e quanto trabalho a imagem dá, para quem liga o medidor nas opções.
var _med: Label; var _mt2 := 0.0; var _mn2 := 0; var _pior := 0.0
func _medidor(d: float) -> void:
	if not principal: return
	if _med == null: _med = Visual.rotulo("", 20, Color.WHITE, false, 6); add_child(_med); _anc(_med, .5, 0, Rect2(-450, 92, 900, 28)); _med.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _med.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
	_med.visible = Jogo.cfg.medidor; if not _med.visible: return
	_med.offset_top = 152.0 if _viz_visto() else 92.0; _med.offset_bottom = _med.offset_top + 28.0
	_mt2 += d; _mn2 += 1; _pior = maxf(_pior, d); if _mt2 < .5: return
	var v := get_tree().root; var id := v.get_viewport_rid()
	_med.text = "%d quadros por segundo   pior %d ms   vídeo %.1f ms   jogo %.1f ms   imagem %d linhas   %d núcleos%s" % [roundi(_mn2 / _mt2), roundi(_pior * 1000.0), RenderingServer.viewport_get_measured_render_time_gpu(id), (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0 + RenderingServer.viewport_get_measured_render_time_cpu(id), roundi(v.size.y * v.scaling_3d_scale), OS.get_processor_count(), "" if Jogo.folga < 0.0 else "   calor %d%%" % roundi(Jogo.folga * 100.0)]; if corrida.rd: _med.text += "\n" + Rede.medida(_mt2)
	_mt2 = 0.0; _mn2 = 0; _pior = 0.0
## Roleta do item: os ícones descem como em caça-níquel e o sorteado salta.
func _des_item(_z: Vector2) -> void:
	var r := Rect2(34, 26, 118, 112); var e: Kart = eu
	if Jogo.modo in ["tempo", "passeio", "livre"] and e.item == "": return
	var gira := e.item != "" and e.sorteio > 0.0; var cheio := e.item != "" and not gira; var g := r.grow(_pul_item * 9.0); Des.quadro(_cv, g, Color("#3a62d8") if cheio else Color(Color("#22357f"), .88), Color(Des.NOITE, .92), Des.OURO if cheio else Color.WHITE, 4.0)
	if cheio:
		var c := g.get_center(); var t := Time.get_ticks_msec() * .001
		for i in 8: var a := t * .8 + i * TAU / 8; Des.tri(_cv, PackedVector2Array([c, c + Vector2.from_angle(a) * 50, c + Vector2.from_angle(a + TAU / 16) * 50]), Color(1, 1, 1, .13))
		var q := 98.0 * (1.0 + _pul_item * .35); _cv.draw_texture_rect(_icones[e.item], Rect2(c - Vector2(q, q) * .5, Vector2(q, q)), false)
		if e.qtd > 1: Des.texto(_cv, Des.t(), Vector2(g.end.x - 6, g.end.y - 4), "×%d" % e.qtd, 34, Des.OURO, {al = 2, ow = 11})
		var n: String = NOMES[e.item]; Des.texto(_cv, Des.g(), Vector2(r.end.x + 24, r.end.y - 4), n, 23, Color.WHITE, {ow = 8})
	elif gira:
		var p := Time.get_ticks_msec() / 90.0; var k := int(p); var f := p - k
		for i in 2: var y := (f - i) * 78.0; var a := 1.0 - minf(1.0, absf(y) / 62.0); _cv.draw_texture_rect(_icones[ITENS[(k + i) % ITENS.size()]], Rect2(g.get_center() + Vector2(-46, -46 + y * .55), Vector2(92, 92)), false, Color(1, 1, 1, a))
	else: Des.texto(_cv, Des.t(), g.get_center() + Vector2(0, 22), "?", 62, Color(1, 1, 1, .20), {al = 1})
func _botao(t: String, f: Callable) -> Button: var b := BotaoFrevo.new(t, 330, 62); b.pressed.connect(func(): Som.toca("clique", 1.0, -6.0); f.call()); return b
## Pausa e resultado cobrem a janela inteira, também na tela dividida.
var _cg: Control
func _geral() -> Control:
	if not Jogo.dois: return self
	if _cg == null: var cl := CanvasLayer.new(); cl.layer = 20; cl.process_mode = PROCESS_MODE_ALWAYS; corrida.add_child(cl); _cg = Control.new(); _cg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _cg.theme = Visual.tema(); _cg.process_mode = PROCESS_MODE_ALWAYS; cl.add_child(_cg)
	return _cg
func _painel(larg: float) -> Array:
	var fu := ColorRect.new(); fu.color = Color(.03, .05, .18, .62); fu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _geral().add_child(fu); var ce := CenterContainer.new(); ce.set_anchors_and_offsets_preset(PRESET_FULL_RECT); fu.add_child(ce); var p := MarginContainer.new(); p.custom_minimum_size.x = larg; ce.add_child(p)
	for k in ["left", "right"]: p.add_theme_constant_override("margin_" + k, 44)
	for k in ["top", "bottom"]: p.add_theme_constant_override("margin_" + k, 30)
	p.draw.connect(func(): Des.quadro(p, Rect2(Vector2.ZERO, p.size), Color("#2456c8"), Color("#101f5c"), Color.WHITE, 4.0, true, .05)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); v.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(v); fu.modulate.a = 0.0; fu.create_tween().tween_property(fu, "modulate:a", 1.0, .18); return [fu, v]
func _letreiro(v: VBoxContainer, txt: String, tam: int, cor := Color.WHITE) -> void:
	var c := Control.new(); c.custom_minimum_size = Vector2(0, tam * 1.35); v.add_child(c); c.draw.connect(func(): Des.letreiro(c, Vector2(c.size.x * .5, tam * 1.05), txt, tam, cor, Des.VERM if cor == Des.OURO else Des.AZUL, 1))
func pausa() -> void:
	if corrida.mostrou and not get_tree().paused: return      # o resultado tem os seus próprios botões
	if is_instance_valid(Jogo._tela) and not get_tree().paused: return      # já está trocando de cena
	if _opc: _fecha_opcoes()
	if _pausa: _pausa.queue_free(); _pausa = null; get_tree().paused = false; corrida.menu = false; return
	if corrida.rd: _pausa_rede(); return
	get_tree().paused = true; var p := _painel(390); _pausa = p[0]; _letreiro(p[1], "Pausa", 62, Des.OURO); var b := _botao("Continuar", pausa); p[1].add_child(b); _meio(p[1]); p[1].add_child(_botao("Opções", _abre_opcoes)); p[1].add_child(_botao("Sair para o menu", func(): Jogo.ir_menu())); b.grab_focus()
## Em rede ninguém para por causa de um: o menu abre por cima e o kart segue no embalo.
func _pausa_rede() -> void:
	corrida.menu = true; var p := _painel(430); _pausa = p[0]; var v: VBoxContainer = p[1]; _letreiro(v, "Menu", 62, Des.OURO); var s := Visual.rotulo("A corrida continua para todo mundo.", 21, Color.WHITE, false, 7); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
	var b := _botao("Continuar", pausa); v.add_child(b); v.add_child(_botao("Opções", _abre_opcoes))
	if Rede.dono(): v.add_child(_botao("Todos para a sala", func(): Rede.leva("sala")))
	v.add_child(_botao("Sair da sala", _larga_sala)); b.grab_focus()
func _larga_sala() -> void: Rede.sai(); Jogo.ir_menu()
## A sala mudou de mãos, ou a ligação caiu ou voltou: o recado aparece e os botões do dono mudam de aparelho.
func _virou(x: String) -> void:
	if x != "" and not corrida.mostrou: aviso(x); _ta = 3.4
	if _pausa and not _opc: _pausa.queue_free(); _pausa = null; _pausa_rede()
	if _fr.size(): _monta_fim().grab_focus()
## A rádio do kart: a próxima estação, e o nome dela por um instante.
func troca_radio() -> void: aviso("Rádio: " + Som.radio_troca())
## O meio da pausa: na corrida, recomeçar; no mundo aberto, o mapa e a volta para a rua.
func _meio(v: VBoxContainer) -> void:
	var mu: Mundo = corrida.pista.mundo
	if mu == null: v.add_child(_botao("Recomeçar", func(): Jogo.ir_corrida())); return
	v.add_child(_botao("Mapa da cidade" if mu is MundoCidade else "Mapa do bairro", func(): _abre_mapa(true)))
	var br := _botao("Rádio: " + Som.radio_nome(), func(): pass); br.pressed.connect(func(): Som.radio_troca(); br.text = "Rádio: " + Som.radio_nome(); br.queue_redraw()); v.add_child(br)
	if not mu.vivo.racha.is_empty(): v.add_child(_botao("Desistir do racha", func(): pausa(); mu.vivo.desiste())); return
	v.add_child(_botao("Voltar para a rua", func(): pausa(); mu.desvira(eu)))
	if not mu.entrega.is_empty(): v.add_child(_botao("Desistir da entrega", func(): pausa(); mu.desiste()))
var _mapao: Control; var _da_pausa := false
func _abre_mapa(da_pausa := false) -> void:
	if _mapao or corrida.mostrou or corrida.pista.mundo == null or corrida.pista.mundo.saindo or (is_instance_valid(Jogo._tela) and not get_tree().paused): return
	_da_pausa = da_pausa; get_tree().paused = true
	if _pausa: _pausa.visible = false
	_mapao = MapaAberto.new(corrida) if corrida.pista.mundo is MundoCidade else MapaGrande.new(corrida); _geral().add_child(_mapao); _mapao.connect("fechou", _fecha_mapa)
func _fecha_mapa() -> void:
	_mapao.queue_free(); _mapao = null; _qf = Engine.get_process_frames()
	if _pausa: _pausa.queue_free(); _pausa = null
	get_tree().paused = false
## Opções por cima da pausa: tudo vale na hora, sem sair da corrida.
func _abre_opcoes() -> void:
	_pausa.visible = false; _opc = TelaOpcoes.new(); _opc.sobre = true; _opc.process_mode = PROCESS_MODE_ALWAYS; _geral().add_child(_opc); _opc.voltar.connect(_fecha_opcoes)
func _fecha_opcoes() -> void:
	if _opc: _opc.queue_free(); _opc = null; _qf = Engine.get_process_frames()
	if _pausa: _pausa.visible = true; for b in _pausa.find_children("*", "Button", true, false): if b.text == "Opções" or b.get("txt") == "Opções": b.grab_focus()
func _segue() -> void:
	if Jogo.proxima_etapa(): Jogo.ir_corrida()
	else: Jogo.args["podio"] = 1; Jogo.ir_menu()
func eu_bem(i: int) -> bool: return i in [0, 1, 2] or Jogo.modo in ["tempo", "passeio"]
func resultado(T: Array) -> void:
	if corrida.mostrou: return
	corrida.mostrou = true
	for q in corrida.jogs: q.hud._jogo.visible = false
	var copa: bool = Jogo.modo == "copa"
	if copa and corrida.rd == null: Jogo.copa_soma(T)
	var p := _painel(780); var v: VBoxContainer = p[1]; v.add_theme_constant_override("separation", 5); var meu := -1
	for i in T.size():
		if T[i][2] and meu < 0: meu = i
	_letreiro(v, "Você venceu!" if meu == 0 and not Jogo.dois and Jogo.modo != "tempo" else Jogo.MODOS[Jogo.modo][0], 58, Des.OURO if meu == 0 else Color.WHITE); var sb := Visual.rotulo(corrida.pista.J.nome if not copa else "Etapa %d de %d, %s" % [Jogo.copa_etapa + 1, Jogo.copa_pistas().size(), corrida.pista.J.nome], 24, Color.WHITE, false, 7); sb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(sb)
	if corrida.recorde_novo: var rn := Visual.rotulo("Novo recorde seu nesta pista!", 24, Visual.AM, true, 8); rn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(rn)
	if T.size() and not Jogo.dois:      # ao lado da tabela, quem correu comemora dançando
		var pai := v.get_parent(); pai.remove_child(v); var fila := HBoxContainer.new(); fila.add_theme_constant_override("separation", 14); pai.add_child(fila); fila.add_child(v); corrida.espera_danca(); fila.add_child(Dancarino.palco(T[maxi(meu, 0)][0], 330, 400, eu_bem(meu)))
	var tb := Control.new(); tb.custom_minimum_size = Vector2(680, T.size() * 50.0 + 6.0); v.add_child(tb); var t0 := Time.get_ticks_msec(); var pts := Jogo.copa_pontos.duplicate()
	tb.draw.connect(func():
		for i in T.size():
			var q: Array = T[i]; var eu2: bool = q[2]; var e := Des.mola((Time.get_ticks_msec() - t0) * .0022 - i * .12)
			if e <= .01: continue
			var r := Rect2(14 + (1.0 - e) * 420.0, 4 + i * 50, 652, 41); var tx := Color(1, 1, 1, clampf(e, 0, 1)); Des.quadro(tb, r, Color(Des.OURO if eu2 else Color("#12a08f") if q[7] and corrida.rd else Color("#3a62d8"), tx.a), Color(Des.BRASA if eu2 else Color("#0b5a66") if q[7] and corrida.rd else Color("#1c3488"), tx.a), Color(1, 1, 1, .95 if eu2 else .35), 2.5 if eu2 else 1.0, false); Des.rosto(tb, q[0], Rect2(r.position.x + 62, r.position.y - 3, 52, 44), tx)
			Des.texto(tb, Des.t(), Vector2(r.position.x + 34, r.position.y + 32), str(i + 1), 32, [Des.OURO, Color("#eaf0fa"), Color("#f2a25c")][i] if i < 3 and not eu2 else tx, {al = 1, ow = 9, inc = .12}); Des.texto(tb, Des.g(), Vector2(r.position.x + 134, r.position.y + 29), q[5], 24, tx, {ow = 6}); Des.texto(tb, Des.g(), Vector2(r.position.x + 480 if copa else r.end.x - 22, r.position.y + 29), q[4], 23, tx, {al = 2, ow = 6})
			if copa: Des.texto(tb, Des.t(), Vector2(r.position.x + 550, r.position.y + 30), "+%d" % q[3], 25, Des.OURO if not eu2 else tx, {al = 2, ow = 7}); Des.texto(tb, Des.t(), Vector2(r.end.x - 18, r.position.y + 30), str(pts[q[0]]), 25, tx, {al = 2, ow = 7})
		for f in _fl: for i in T.size(): if T[i][0] == f[0]: _dito(tb, Vector2(648, 2 + i * 50), f, 2))
	var tw := tb.create_tween().set_loops(); tw.tween_callback(tb.queue_redraw); tw.tween_interval(.016)
	var G: Dictionary = corrida.ganho; var car: bool = Jogo.carreira.x >= 0
	if G.size(): v.add_child(_premio(G, car))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6); hb.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(hb); var b: Button
	if car:
		var c := Jogo.carreira; var prox := Vector2i(c.x, c.y + 1) if c.y < 3 else Vector2i(c.x + 1, 0)
		if G.get("estrelas", 0) > 0 and prox.x < Carreira.CAPS.size():
			b = _botao("Próxima etapa", _segue_carreira.bind(prox)); hb.add_child(b); hb.add_child(_botao("Repetir", func(): Jogo.ir_corrida()))
		else: b = _botao("Tentar de novo" if G.get("estrelas", 0) == 0 else "Correr de novo", func(): Jogo.ir_corrida()); hb.add_child(b)
		hb.add_child(_botao("Mapa", func(): Jogo.na_carreira = true; Jogo.ir_menu())); b.grab_focus(); _novidades(G.get("novos", []), b); return
	if corrida.rd: _fim_rede(v, hb, copa, G); return
	if copa: b = _botao("Próxima etapa" if Jogo.copa_etapa < Jogo.copa_pistas().size() - 1 else "Ver o pódio", _segue)
	else: b = _botao("Correr de novo", func(): Jogo.ir_corrida())
	hb.add_child(b)
	if Jogo.na_rua: hb.add_child(_botao("Outra rua", func(): Jogo.no_mapa = true; Jogo.ir_menu()))
	hb.add_child(_botao("Menu", func(): Jogo.ir_menu())); b.grab_focus(); _novidades(G.get("novos", []), b)
## Em rede quem escolhe o que vem depois é o dono da sala.
var _fr := []                   # [fila de botões, linha de texto, é copa?]
func _fim_rede(v: VBoxContainer, hb: HBoxContainer, copa: bool, G: Dictionary) -> void:
	var s := Visual.rotulo("", 23, Color.WHITE, false, 7); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s); v.move_child(s, hb.get_index()); _fr = [hb, s, copa]
	var b := _monta_fim(); b.grab_focus(); _novidades(G.get("novos", []), b)
func _monta_fim() -> Button:
	var hb: HBoxContainer = _fr[0]; var s: Label = _fr[1]; var b: Button; s.visible = not Rede.dono()
	for x in hb.get_children(): hb.remove_child(x); x.queue_free()
	if Rede.dono():
		b = _botao("Correr de novo", func(): Rede.comeca()) if not _fr[2] else _botao("Próxima etapa" if Jogo.copa_etapa < Jogo.copa_pistas().size() - 1 else "Ver o pódio", func(): Rede.leva("etapa")); hb.add_child(b); hb.add_child(_botao("Voltar para a sala", func(): Rede.leva("sala"))); for x: Button in hb.get_children(): if not x.is_queued_for_deletion(): x.custom_minimum_size.x = 262
	else: s.text = "%s escolhe o que vem agora." % Rede.nome_de(1) if Rede.resgate == null else "Procurando a sala..."; b = _botao("Sair da sala", _larga_sala); hb.add_child(b)
	if Rede.resgate == null and Rede.gente.size() > 1: var vl := _botao("Valeu!", func(): Rede.fala(4)); vl.custom_minimum_size.x = 150; hb.add_child(vl)      # a cortesia de sempre, a um toque
	return b
func _segue_carreira(p: Vector2i) -> void:      # dentro do capítulo segue direto; capítulo novo passa pelo mapa
	if p.x != Jogo.carreira.x: Jogo.carreira = p; Jogo.na_carreira = true; Jogo.ir_menu(); return
	Carreira.prepara(p.x, p.y); Jogo.ir_corrida()
## faixa com as estrelas da etapa e as moedas ganhas
func _premio(G: Dictionary, car: bool) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(680, 58); var t0 := Time.get_ticks_msec()
	c.draw.connect(func():
		var t := (Time.get_ticks_msec() - t0) * .001 - .9; var x := 340.0
		if car:
			x = 440.0
			for k in 3: var e := Des.mola((t - k * .35) * 2.6) if k < int(G.estrelas) else 1.0; TelaCarreira.estrela(c, Vector2(150 + k * 58, 28), 23.0 * maxf(.05, e), k < int(G.estrelas) and t > k * .35)
		var n := int(roundf(float(G.moedas) * clampf(t / .9, 0, 1))); TelaGaragem.moeda(c, Vector2(x - 62, 28), 18); Des.texto(c, Des.t(), Vector2(x - 34, 40), "+%d" % n, 34, Des.OURO, {ow = 10}); Des.texto(c, Des.g(), Vector2(x + 48, 37), "no cofre: %d" % Carreira.moedas(), 21, Color.WHITE, {ow = 7}))
	var tw := c.create_tween().set_loops(160); tw.tween_callback(c.queue_redraw); tw.tween_interval(.02); return c
## Um cartaz para cada piloto ou peça que acabou de ser liberado.
func _novidades(l: Array, foco: Control) -> void:
	if l.is_empty(): return
	await get_tree().create_timer(2.4).timeout
	for id: String in l:
		if not is_inside_tree(): return
		var pil := id.begins_with("pil_"); Som.toca("cheio", 1.0); Som.narra("piloto_novo" if pil else "liberou", 2)
		var fu := ColorRect.new(); fu.color = Color(.03, .05, .18, .86); fu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); fu.focus_mode = Control.FOCUS_ALL; _geral().add_child(fu); var t0 := Time.get_ticks_msec(); var bt := _botao("Oba!", func(): pass); fu.add_child(bt); bt.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM); bt.offset_top = -96; bt.offset_bottom = -30; bt.offset_left = -150; bt.offset_right = 150
		fu.draw.connect(func():
			var t := (Time.get_ticks_msec() - t0) * .001; var z := fu.size; var m := z * Vector2(.5, .44); var e := Des.mola(t * 2.2)
			for i in 12: var a := i * TAU / 12 + t * .25; fu.draw_colored_polygon(PackedVector2Array([m, m + Vector2.from_angle(a) * z.x, m + Vector2.from_angle(a + TAU / 24) * z.x]), Color(Des.FREVO[i % 4], .16))
			var r := Rect2(m - Vector2(170, 150) * e, Vector2(340, 300) * e); Des.quadro(fu, r, Color("#3a62d8"), Des.NOITE, Color.WHITE, 6.0); Des.reticula(fu, r, Color(0, 0, 0, .14))
			if pil: Des.rosto(fu, id.trim_prefix("pil_"), r)
			else: TelaGaragem.icone(fu, id, r.grow(-22))
			Des.letreiro(fu, Vector2(m.x, 100), "Piloto novo!" if pil else "Peça nova!", 64, Des.OURO, Des.VERM, 1); Des.letreiro(fu, Vector2(m.x, r.end.y + 66), Carreira.nome(id), 50, Color.WHITE, Des.AZUL, 1)
			Des.texto(fu, Des.g(), Vector2(m.x, r.end.y + 102), "Já pode ser escolhido em qualquer modo." if pil else "%s, na garagem" % Garagem.TIPO_TX[id.get_slice("_", 0)], 23, Color.WHITE, {al = 1, ow = 8}))
		var tw := fu.create_tween().set_loops(); tw.tween_callback(fu.queue_redraw); tw.tween_interval(.016); bt.grab_focus(); await bt.pressed; fu.queue_free()
	if is_instance_valid(foco): foco.grab_focus()
