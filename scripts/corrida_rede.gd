class_name CorridaRede extends RefCounted
## A corrida em rede. Cada aparelho simula todos os karts, mas só manda nos seus: trinta vezes por segundo conta onde eles estão e o que estão fazendo.
## Os karts dos outros seguem a mesma física, com os comandos que chegam, e são trazidos de leve para o lugar certo.
## O que acontece uma vez só (pegou a caixa, soltou o coco, levou a pancada) vai como fato, com entrega garantida. Quem leva a pancada é que decide se levou.
## O dono da sala crava a ordem de chegada, as eliminações e o placar final, que é o mesmo em todas as telas.

const RITMO := 1.0 / 30.0
const FITA := .30               # o dono espera isto antes de cravar uma chegada: dá tempo de saber de quem cruzou junto em outro aparelho
const TOLERA := 45.0            # depois da primeira pessoa, os outros têm este tempo para chegar
const MENOR := 48               # tamanho, em bytes, do retrato de um kart sem nenhum efeito em curso
const LONGE := 7.0              # erro de posição, em metros, a partir do qual o kart é posto no lugar de uma vez
const TEMPOS: Array[StringName] = [&"escudo", &"galo", &"pirueta", &"molhado", &"rodando", &"imune", &"rojao", &"grudado", &"danca", &"mela", &"gigante", &"turbo"]
const ARMAS := ["bolo", "coco", "manga", "tapioca", "caranguejo", "tubarao", "moeda"]
const ITENS := ["", "bolo", "sombrinha", "coco", "moeda", "caranguejo", "caldo", "toro", "tubarao", "galo", "clarim", "manga", "rojao", "tapioca", "melamela"]
const FICAM := ["arma", "some", "cruzou", "chegou", "fora", "assume", "tabela"]      # o que ainda importa para quem demorou a carregar
## Os campos de cada fato, depois do nome e do kart de quem se fala: k outro kart, i número de peça, n inteiro, f fração, v ponto, s texto, l placar.
const CAMPOS := {"caixa": "i", "moeda": "i", "usou": "s", "golpe": "", "arma": "iifffvfff", "some": "i", "acertou": "kn", "dancou": "k", "manga": "k", "cruzou": "f", "chegou": "if", "fora": "f", "assume": "s", "tabela": "l"}
const SO_DO_DONO := ["chegou", "fora", "assume", "tabela"]      # o resto cada aparelho conta sobre os próprios karts

var c: Node3D
var tj := -INF                  # segundos de corrida, no relógio do dono: negativo antes da largada
var T := []                     # placar final
var saltos := 0                 # quantas vezes foi preciso pôr um kart no lugar de uma vez
var vendo: Kart                 # quem a câmera acompanha depois que a pessoa daqui terminou
var _saem := []; var _te := 0.0; var _nid := 0; var _pend := []; var _brutos := {}; var _ult_tempo := 0.0; var _quadros := 0; var _avisou := false; var _tv := 0.0
var _p := StreamPeerBuffer.new(); var _etq := {}

func _init(x: Node3D) -> void: c = x
## Um kart recém-criado recebe o lugar na grade e o dono que tem na rede.
func veste(k: Kart, i: int, q: Dictionary) -> void:
	k.n = i; k.pessoa = q.pessoa; k.remoto = q.dono != Rede.eu(); k.apelido = q.nome; k.auto = not k.pessoa
	if k.remoto and k.pessoa: _etiqueta(k)
func _etiqueta(k: Kart) -> void:
	var e := Label3D.new(); e.text = c.nome(k); e.font = Des.t(); e.font_size = 52; e.outline_size = 18; e.pixel_size = .0056; e.modulate = Des.OURO; e.outline_modulate = Des.TINTA; e.billboard = BaseMaterial3D.BILLBOARD_ENABLED; e.position.y = 2.2; e.visibility_range_end = 90.0; k.add_child(e); _etq[k] = e
func pessoas() -> Array: return c.karts.filter(func(k): return k.pessoa)
## A rua está montada: daqui em diante as mensagens têm quem as receba.
func pronta() -> void:
	for i in c.caixas.size(): c.caixas[i].i = i
	for i in c.moedas.size(): c.moedas[i].i = i
	if Rede.t0 != INF: tj = Rede.agora() - Rede.t0
	Rede.pronta(self)
## Só depois de alguns quadros na tela é que este aparelho se diz pronto: os primeiros são os mais demorados.
func quadro() -> void:
	if _avisou: return
	_quadros += 1; if _quadros > 4: _avisou = true; Rede.carreguei()
func corre() -> bool: return Jogo.modo in ["rapida", "copa"]

# ------------------------------------------------------------------ o passo da corrida
## Hora de sair do voo de abertura para a contagem?
func conta() -> bool: return tj > -3.6
func antes(dt: float) -> void:
	if Rede.t0 == INF: return
	var certo := Rede.agora() - Rede.t0; var e := certo - tj - dt; tj = certo if not absf(e) < .25 else tj + dt + clampf(e, -.1 * dt, .1 * dt)
	for k: Kart in c.karts: if k.remoto and not k.fora_jogo: _conduz(k, dt)
## Traz o kart de outro aparelho para o lugar certo sem que se perceba.
func _conduz(k: Kart, dt: float) -> void:
	var f := 1.0 - exp(-11.0 * dt); k.global_position += k.r_err * f; k.r_err *= 1.0 - f; var a := k.r_yaw * f; k.yaw += a; k.r_yaw -= a; var b := k.r_mov * f; k.mov += b; k.r_mov -= b
	k.r_mudo += dt
	if k.r_mudo > .8: k.e_ac = 0.0; k.e_de = false; k.e_vi *= .9      # sem notícia: segue no embalo e vai parando
	if k.r_mudo > 1.6: k.vel = move_toward(k.vel, 0.0, 14.0 * dt)
	var e: Label3D = _etq.get(k); if e: e.modulate.a = .45 if k.r_mudo > 1.5 else 1.0; e.position.y = 1.0 + 1.2 * k._tam
func depois(dt: float) -> void:
	for a in c.armas: if a.vivo and not a.has("nid"): _nid += 1; a.nid = a.dono.n * 1000000 + _nid; diz(["arma", a.dono.n, a.nid, ARMAS.find(a.tipo), a.s, a.lat, a.prog, a.p, a.yaw, a.v, tj])
	if _saem.size(): Rede.fatos(_saem); _saem = []
	if Rede.t0 == INF: return
	_te -= dt
	if _te <= 0.0: _te = maxf(_te + RITMO, 0.0); _manda()
	if Rede.dono(): _juiz()
	_plateia(dt)
func diz(f: Array) -> void: _saem.append(f)
## quanto falta para o próximo corte, ou para o fim, nos modos com relógio
func resta() -> float: return maxf(0.0, c.vez_elim * (c._ordem_fora + 1) - c.t if Jogo.modo == "eliminacao" else c.dura - c.t)
## Segundos até a corrida acabar sem esperar mais ninguém; INF enquanto nenhuma pessoa chegou.
func fecha_em() -> float:
	if not corre() or T.size(): return INF
	var m := INF
	for k: Kart in c.karts: if k.pessoa and k.chegada > 0: m = minf(m, k.tempo_final + TOLERA)
	return m - tj

# ------------------------------------------------------------------ o dono é o juiz
## A pessoa ou o rival daqui cruzou a faixa: a hora exata é a deste aparelho; o lugar, quem diz é o dono.
func cruzou(k: Kart) -> void:
	k.fim = true; k.item = ""; if k.humano: k.auto = true; k.hab = .97
	diz(["cruzou", k.n, k.tempo_final]); if Rede.dono(): _pend.append([k, k.tempo_final])
func _juiz() -> void:
	if T.size() or not c.valendo: return
	_crava(tj)
	if corre() and c.t > 1.0 and (pessoas().all(func(k): return k.chegada > 0) or fecha_em() <= 0.0): fecha()
## Numera, pela hora em que cruzaram, os que cruzaram a faixa até FITA segundos antes.
func _crava(ate: float) -> void:
	_pend.sort_custom(func(a, b): return a[1] < b[1])
	while _pend.size() and ate > _pend[0][1] + FITA:
		var q: Array = _pend.pop_front(); var k: Kart = q[0]; if k.chegada > 0: continue
		c._n_cheg += 1; _ult_tempo = maxf(q[1], _ult_tempo + .001); var f := ["chegou", k.n, c._n_cheg, _ult_tempo]; diz(f); fato(f, 1)
## Fecha a conta: o placar sai daqui para todos.
func fecha() -> void:
	if T.size() or not Rede.dono(): return
	_crava(INF); c._classifica(); var r := []      # quem cruzou agora há pouco entra pela hora certa, sem esperar
	for q in c.tabela(): r.append([q[6], q[1], q[4], q[7]])
	var f := ["tabela", 0, r]; diz(f); fato(f, 1)
func _placar(r: Array) -> void:
	if T.size(): return
	if not corre(): c.encerrada = true; c.valendo = false
	c.estado = "fim"
	for i in r.size():
		var k: Kart = c.karts[r[i][0]]; var chegou := k.chegada > 0; k.lugar = i + 1; k.tempo_final = r[i][1]; k.fim = true; k.item = ""; k.alegre = i < 3 and not k.fora_jogo; T.append([k.id, k.tempo_final, k.humano, Jogo.PONTOS[i], r[i][2], c.nome(k), k.n, k.pessoa])
		if k.humano: k.auto = true; k.hab = .97; if corre() and not chegou: c.hud.chegou(k.lugar)
	assiste(c.eu); c._terminou()

# ------------------------------------------------------------------ retratos dos karts
func _manda() -> void:
	_p.clear()
	for k: Kart in c.karts: if not k.remoto and not k.fora_jogo: _escreve(k)
	var meus := _p.data_array
	if not Rede.dono(): if meus.size(): Rede.estados(1, meus)
	if not Rede.dono(): return
	for q in Rede.na_rua():
		var b := meus.duplicate(); for i in _brutos: if Rede.grade[i].dono != q: b.append_array(_brutos[i])
		if b.size(): Rede.estados(q, b)
	_brutos.clear()
func _escreve(k: Kart) -> void:
	var o := k.global_position; _p.put_u8(k.n); _p.put_float(tj); _p.put_float(o.x); _p.put_float(o.z); _p.put_float(k.prog)
	for v: float in [k.vel, wrapf(k.yaw, -PI, PI), wrapf(k.mov, -PI, PI), k.gira, k.emp.x, k.emp.z, k.carga, o.y - k._chao_ant, k.vy, k.forca_turbo]: _p.put_half(v)
	_p.put_8(roundi(clampf(k.e_vi, -1, 1) * 127)); _p.put_u8(roundi(clampf(k.e_ac, 0, 1) * 255)); _p.put_u8(roundi(clampf(k.e_fr, 0, 1) * 255))
	_p.put_u8(int(k.e_de) | int(k.ar) << 1 | int(k.manobra) << 2 | (k.der + 1) << 3 | int(k.sorteio > 0.0) << 5 | int(k.auto) << 6 | int(k.vibra > 0.0) << 7)
	_p.put_u8(maxi(0, ITENS.find(k.item)) | mini(k.qtd, 7) << 4); _p.put_u16(mini(k.moedas, 65535)); _p.put_u8(clampi(k.vidas, 0, 9)); _p.put_u8(mini(k.acertos, 255))
	var m := 0
	for i in TEMPOS.size(): if k.get(TEMPOS[i]) > 0.0: m |= 1 << i
	_p.put_u16(m)
	for i in TEMPOS.size(): if m & (1 << i): _p.put_half(k.get(TEMPOS[i]))
func recebe(b: PackedByteArray, de: int) -> void:
	if not is_instance_valid(c): return
	var p := StreamPeerBuffer.new(); p.data_array = b
	while p.get_available_bytes() >= MENOR:
		var i0 := p.get_position(); var i := _le(p, de); if i < 0: return
		if Rede.dono(): _brutos[i] = b.slice(i0, p.get_position())
func _le(p: StreamPeerBuffer, de: int) -> int:
	var i := p.get_u8(); var tp := p.get_float(); var x := p.get_float(); var z := p.get_float(); var prog := p.get_float(); var h := PackedFloat32Array(); var ok := is_finite(tp + x + z + prog)
	for j in 10: h.append(p.get_half()); ok = ok and is_finite(h[j])
	var vi := p.get_8() / 127.0; var ac := p.get_u8() / 255.0; var fr := p.get_u8() / 255.0; var b := p.get_u8(); var it := p.get_u8(); var mo := p.get_u16(); var vd := p.get_u8(); var ace := p.get_u8(); var m := p.get_u16(); var tm := PackedFloat32Array(); tm.resize(TEMPOS.size())
	for j in TEMPOS.size(): if m & (1 << j): tm[j] = p.get_half(); ok = ok and is_finite(tm[j])
	if not ok or i >= c.karts.size() or (Rede.dono() and Rede.grade[i].dono != de) or tp > tj + 2.0: return -1
	var k: Kart = c.karts[i]; if not k.remoto or k.fora_jogo or tp <= k.r_t: return i
	k.r_t = tp; k.r_mudo = 0.0; var idade := clampf(tj - tp, 0.0, .35)
	k.vel = clampf(h[0], -20.0, 90.0); k.emp = Vector3(h[4], 0, h[5]); k.carga = h[6]; k.forca_turbo = clampf(h[9], 1.0, 2.0); k.e_vi = clampf(vi, -1.0, 1.0); k._quer = k.e_vi; k.e_ac = ac; k.e_fr = fr; k.e_de = b & 1; k.manobra = b & 4; k.der = clampi((b >> 3 & 3) - 1, -1, 1); k.auto = b & 64
	k.vibra = maxf(k.vibra, .2) if b & 128 else 0.0; k.sorteio = 1.0 if b & 32 else 0.0; k.item = ITENS[mini(it & 15, ITENS.size() - 1)]; k.qtd = it >> 4 & 7; k.moedas = mo; k.vidas = vd; k.acertos = ace
	for j in TEMPOS.size(): var v := maxf(0.0, tm[j] - idade); if v <= 0.0 or absf(v - float(k.get(TEMPOS[j]))) > .12: k.set(TEMPOS[j], v)      # diferença pequena fica como está: o giro da pancada não pode tremer
	# onde ele deve estar agora, contando o tempo que a notícia levou para chegar
	var mv := h[2] + h[3] * idade * .5; var g := Vector3(x, 0, z) + (k.frente(mv) * k.vel + k.emp) * idade; var pi: Pista = c.pista; var s := pi.enrola(prog + k.vel * idade + float(pi.J.largada)); var er := Vector3(g.x - k.global_position.x, 0, g.z - k.global_position.z)
	if er.length() > LONGE:
		saltos += 1
		k.idx = pi.ind(s); var q := pi.projeta(g, k.idx, 12); k.s = q.x; k.lat = q.y; k.idx = pi.ind(q.x); k.global_position = Vector3(g.x, q.z, g.z); k._chao_ant = q.z; k.yaw = h[1] + h[3] * idade; k.mov = h[2] + h[3] * idade; k.rotation.y = k.yaw; k.r_err = Vector3.ZERO; k.r_yaw = 0.0; k.r_mov = 0.0; k.reset_physics_interpolation()
	else: k.r_err = er; k.r_yaw = wrapf(h[1] + h[3] * idade - k.yaw, -PI, PI); k.r_mov = wrapf(h[2] + h[3] * idade - k.mov, -PI, PI)
	k.prog = prog + c.dist_s(k.s, pi.enrola(prog + float(pi.J.largada)))
	var alt := h[7] + h[8] * idade - 12.5 * idade * idade
	if b & 2 and alt > .03:
		if not k.ar: k.ar = true; k.tar = .1
		k.vy = h[8] - 25.0 * idade; k.global_position.y = k._chao_ant + alt
	return i

# ------------------------------------------------------------------ fatos
## O fato existe e tem os campos certos?
static func vale(f, quantos: int) -> bool:
	if not (f is Array and f.size() > 1 and f[0] is String and CAMPOS.has(f[0]) and _kart(f[1], quantos)): return false
	var m: String = CAMPOS[f[0]]; if f.size() != m.length() + 2: return false
	for i in m.length():
		var x = f[i + 2]; var bom := false
		match m[i]:
			"k": bom = _kart(x, quantos)
			"i": bom = x is int and x >= 0
			"n": bom = x is int
			"f": bom = x is float and is_finite(x)
			"v": bom = x is Vector3 and x.is_finite()
			"s": bom = x is String
			"l": bom = x is Array and x.size() <= quantos and x.all(func(q): return q is Array and q.size() == 4 and _kart(q[0], quantos) and q[1] is float and q[2] is String)
		if not bom: return false
	return true
static func _kart(x, quantos: int) -> bool: return x is int and x >= 0 and x < quantos
## O dono só passa adiante o que um convidado conta sobre os karts dele.
static func pode(f, de: int, grade: Array) -> bool: return vale(f, grade.size()) and not f[0] in SO_DO_DONO and grade[f[1]].dono == de
func fato(f: Array, _de: int) -> void:
	if not is_instance_valid(c) or int(f[1]) >= c.karts.size(): return
	var k: Kart = c.karts[f[1]]
	match f[0]:
		"caixa": if int(f[2]) < c.caixas.size(): c.pega_caixa(c.caixas[f[2]])
		"moeda": if int(f[2]) < c.moedas.size(): c.pega_moeda(c.moedas[f[2]])
		"usou": if f[2] in ITENS: c._efeito(k, f[2])
		"golpe": c._especial(k)
		"arma": _arma(k, f)
		"some": for a in c.armas: if a.get("nid", 0) == f[2]: a.t = 999.0; a.vivo = false; c.efe.estoura("fumo", a.no.global_position)
		"acertou": k.vidas = f[3]; c._acertou(c.karts[f[2]], k)
		"dancou": var q: Kart = c.karts[f[2]]; c.efe.estoura("moeda", k.global_position + Vector3.UP * 1.5); if not q.remoto: q.acertos += 1
		"manga": var q: Kart = c.karts[f[2]]; if not q.remoto and q.item == "manga": c._gasta(q)
		"cruzou":
			k.fim = true; k.item = ""; k.tempo_final = f[2]
			if Rede.dono(): _pend.append([k, clampf(float(f[2]), c.total / 60.0, tj + .05)])
		"chegou": k.fim = true; k.chegada = f[2]; c._n_cheg = f[2]; k.tempo_final = f[3]; k.lugar = f[2]; c._chega(k)
		"fora": c._tira(k, c.frase_fora()); k.t_fora = f[2]
		"tabela": _placar(f[2])
		"assume": _assume(k, f[2])
func _arma(k: Kart, f: Array) -> void:
	var idade := maxf(0.0, tj - float(f[10])); var parada: bool = f[3] in [0, 3]; if idade > 1.0 and not parada: return
	var a := {"nid": f[2], "tipo": ARMAS[clampi(f[3], 0, ARMAS.size() - 1)], "dono": k, "s": float(f[4]), "lat": float(f[5]), "prog": float(f[6]), "p": f[7] as Vector3, "yaw": float(f[8]), "v": float(f[9]), "t": idade if parada else 0.0, "q": 0, "idx": c.pista.ind(float(f[4])), "vivo": true}
	c.nasce_arma(a); while idade > 0.0 and not parada: var d := minf(idade, .02); a.t += d; c._anda_arma(a, d); idade -= d
	c._poe_arma(a, 0.0); a.no.reset_physics_interpolation()
## Alguém saiu no meio da corrida: a máquina fica com o kart.
func _assume(k: Kart, n: String) -> void:
	k.pessoa = false; k.remoto = not Rede.dono(); k.r_err = Vector3.ZERO; k.r_yaw = 0.0; k.r_mov = 0.0; k.r_mudo = 0.0; k.auto = true; k.apelido = ""
	if _etq.has(k): _etq[k].queue_free(); _etq.erase(k)
	if not k.remoto: k.hab = .94; k.sorteio = 0.0
	c.avisa_todos(("%s saiu." if k.fim or k.fora_jogo else "%s saiu. A máquina assumiu o kart.") % n)
	if vendo == k: assiste()
	if Rede.dono() and Jogo.modo in ["eliminacao", "batalha"] and c.valendo and not c._vivos().any(func(q): return q.pessoa): c._encerra()

# ------------------------------------------------------------------ quem já terminou assiste aos outros
func na_pista() -> Array: return pessoas().filter(func(k): return not k.humano and not k.fora_jogo and k.chegada == 0 and not k.fim)
func assiste(k: Kart = null) -> void:
	if k == null: var l := na_pista(); l.sort_custom(func(a, b): return a.lugar < b.lugar); k = l[0] if l.size() else c.eu
	var q: Dictionary = c.jogs[0]; vendo = k; if q.cam.alvo == k: return
	c.eu.primeira_pessoa(false); q.cam.alvo = k; q.cam.ini = true
func _plateia(dt: float) -> void:
	if T.size() or not (c.eu.fim or c.eu.fora_jogo): return
	_tv += dt; if _tv < (6.0 if c.eu.fim else 1.6): return
	if vendo == null or vendo == c.eu or vendo.fim or vendo.fora_jogo: assiste()
