class_name CorridaRede extends RefCounted
## A corrida em rede. Cada aparelho simula todos os karts, mas só manda nos seus: trinta vezes por segundo conta onde eles estão e o que estão fazendo.
## Os karts dos outros seguem a mesma física, com os comandos que chegam, e são trazidos de leve para o lugar certo.
## O que acontece uma vez só (pegou a caixa, soltou o coco, levou a pancada) vai como fato, com entrega garantida. Quem leva a pancada é que decide se levou.
## O dono da sala crava a ordem de chegada, as eliminações e o placar final, que é o mesmo em todas as telas.
## Quem perde a ligação não para: segue correndo com o que tem, e a máquina de cada aparelho imagina o caminho dos outros até a notícia voltar. Se o dono some, o juiz passa a ser outro.

const RITMO := 1.0 / 30.0
const PERTO := 100.0            # metros: de quem está mais longe do que isso bastam dez notícias por segundo, porque só aparece no mapa e na classificação
const MARCHAS := [1.0, 1.5, 2.0, 3.0, 5.0]      # quanto se espaçam as notícias quando a rede de alguém não dá conta: de trinta a seis por segundo
const FITA := .30               # o dono espera isto antes de cravar uma chegada: dá tempo de saber de quem cruzou junto em outro aparelho
const TOLERA := 45.0            # depois da primeira pessoa, os outros têm este tempo para chegar
const MENOR := 48               # tamanho, em bytes, do retrato de um kart sem nenhum efeito em curso
const LONGE := 7.0              # erro de posição, em metros, a partir do qual o kart é posto no lugar de uma vez
const TEMPOS: Array[StringName] = [&"escudo", &"galo", &"pirueta", &"molhado", &"rodando", &"imune", &"rojao", &"grudado", &"danca", &"mela", &"gigante", &"turbo"]
const ARMAS := ["bolo", "coco", "manga", "tapioca", "caranguejo", "tubarao", "moeda"]
const ITENS := ["", "bolo", "sombrinha", "coco", "moeda", "caranguejo", "caldo", "toro", "tubarao", "galo", "clarim", "manga", "rojao", "tapioca", "melamela"]
const FICAM := ["arma", "some", "cruzou", "chegou", "fora", "assume", "tabela", "segura", "volta"]      # o que ainda importa para quem demorou a carregar
## Os campos de cada fato, depois do nome e do kart de quem se fala: k outro kart, i número de peça, n inteiro, f fração, v ponto, s texto, l placar.
const CAMPOS := {"caixa": "i", "moeda": "i", "usou": "s", "golpe": "", "arma": "iifffvfff", "some": "i", "acertou": "kn", "dancou": "k", "manga": "k", "cruzou": "f", "chegou": "if", "fora": "f", "assume": "s", "tabela": "l", "segura": "", "volta": "n", "selo": "s"}      # assume: saiu, e a máquina fica com o kart; segura: caiu, e a máquina guia até a volta; selo: a mesma pessoa, com o jogo aberto de novo
const SO_DO_DONO := ["chegou", "fora", "assume", "tabela", "segura", "volta", "selo"]      # o resto cada aparelho conta sobre os próprios karts

var c: Node3D
var n := Rede.numero            # a corrida da sala a que este objeto pertence: quando outra começa, ele se cala
var tj := -INF                  # segundos de corrida, no relógio do dono: negativo antes da largada
var T := []                     # placar final
var saltos := 0                 # quantas vezes foi preciso pôr um kart no lugar de uma vez
var vendo: Kart                 # quem a câmera acompanha depois que a pessoa daqui terminou
var _saem := []; var _te := 0.0; var _nid := 0; var _pend := []; var _novo := {}; var _ns := 0; var _foi := {}; var _vez := {}; var _num := {}; var _fil := {}; var _tmar := 0.0; var _demora := 0xFFFF; var _perde := 0.0; var _seq := -1; var _ult_tempo := 0.0; var _quadros := 0; var _avisou := false; var _tv := 0.0
var _p := StreamPeerBuffer.new(); var _etq := {}; var _acordou := -INF; var _usos := {}; var _tT := 0; var _ate := {}      # _tT: quando o placar saiu; _ate: até quando a etiqueta de um kart mostra o que ele falou
var guiando := false            # a pessoa daqui largou os comandos, e a máquina guia devagar por ela
var guiado := false             # aconteceu nesta corrida: o tempo dela não conta como recorde
var gente := 0                  # quantas pessoas havia na rua, no máximo
var voltei := false             # a ligação caiu no meio desta corrida, e a pessoa daqui voltou a tempo
var _ocio := 0.0; var _vi := 0.0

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
	gente = pessoas().size(); Rede.pronta(self)
## Só depois de alguns quadros na tela é que este aparelho se diz pronto: os primeiros são os mais demorados.
func quadro() -> void:
	if _avisou: return
	_quadros += 1; if _quadros > 4: _avisou = true; Rede.carreguei()
func corre() -> bool: return Jogo.modo in ["rapida", "copa"]

# ------------------------------------------------------------------ o passo da corrida
## Hora de sair do voo de abertura para a contagem?
func conta() -> bool: return tj > -3.6
func antes(dt: float) -> void:
	if Rede.t0 == INF or n != Rede.numero: return
	var certo := Rede.agora() - Rede.t0; var e := certo - tj - dt; if is_finite(tj) and e > 2.0: _acordou = certo
	tj = certo if not absf(e) < .25 else tj + dt + clampf(e, -.1 * dt, .1 * dt)
	for k: Kart in c.karts: if k.remoto and not k.fora_jogo: _conduz(k, dt)
## O jogo ficou parado (celular bloqueado, outro aplicativo na frente) e acordou há pouco? Então o que ele sabe da corrida é velho.
func dormi() -> bool: return tj - _acordou < 20.0
## Traz o kart de outro aparelho para o lugar certo sem que se perceba.
func _conduz(k: Kart, dt: float) -> void:
	var f := 1.0 - exp(-11.0 * dt); k.global_position += k.r_err * f; k.r_err *= 1.0 - f; var a := k.r_yaw * f; k.yaw += a; k.r_yaw -= a; var b := k.r_mov * f; k.mov += b; k.r_mov -= b
	k.r_mudo += dt
	if k.r_mudo > .6: k._ia(dt)      # sem notícia: a máquina daqui imagina o caminho dele, e quando a notícia volta quase não há o que corrigir
	var e: Label3D = _etq.get(k); if e: e.modulate.a = .45 if k.r_mudo > 1.5 else 1.0; e.position.y = 1.0 + 1.2 * k._tam
## O que alguém falou aparece por uns segundos no lugar do nome, em cima do kart.
func disse(k: Kart, i: int) -> void:
	var e: Label3D = _etq.get(k); if e: e.text = Rede.FALAS[i]; e.modulate = Color.WHITE; e.font_size = 84; _ate[k] = Time.get_ticks_msec() + 2300
func _apaga_ditos() -> void:
	for k in _ate.keys():
		if Time.get_ticks_msec() < _ate[k]: continue
		_ate.erase(k); var e: Label3D = _etq.get(k); if e: e.text = c.nome(k); e.modulate = Des.OURO; e.font_size = 52
func kart_de(q: int) -> Kart:
	for k: Kart in c.karts: if k.pessoa and k.n < Rede.grade.size() and Rede.grade[k.n].dono == q: return k
	return null
const OCIO := 20.0; var _hab0 := .95
## Quem larga o celular no meio da corrida não prende os outros: depois de vinte segundos sem nenhum comando, a máquina guia devagar por ele. Qualquer toque devolve o kart.
func _ve_ocio(dt: float) -> void:
	var e: Kart = c.eu; if e.fim or e.fora_jogo or e.remoto or not c.valendo or Jogo.args.has("auto"): _ocio = 0.0; guiando = false; return
	var v: float = Som.toque.get("vi", 0.0); var mexe := Input.is_anything_pressed() or absf(v - _vi) > .06; if mexe: _vi = v; _ocio = 0.0
	else: _ocio += dt
	if guiando and (mexe or not e.auto): guiando = false; e.auto = false; e.hab = _hab0
	elif not guiando and _ocio > OCIO: guiando = true; guiado = true; _hab0 = e.hab; e.auto = true; e.hab = .82
func depois(dt: float) -> void:
	if n != Rede.numero: return      # a próxima corrida já está carregando por cima desta
	_ve_ocio(dt); if _ate.size(): _apaga_ditos()
	for a in c.armas: if a.vivo and not a.has("nid"): _nid += 1; a.nid = a.dono.n * 1000000 + _nid; diz(_retrato_arma(a, tj))
	if _saem.size(): Rede.fatos(_saem); _saem = []
	if Rede.t0 == INF: return
	_te -= dt
	if _te <= 0.0: _te = maxf(_te + RITMO * (2.0 if _carona.has(1) else 1.0), 0.0); _manda()
	_tmar -= dt
	if _tmar <= 0.0:
		_tmar = .2; _ve_carona(); if Rede.dono(): _regula_todos()
	if Rede.dono(): _juiz()
	_plateia(dt); _tdi -= dt; if _tdi <= 0.0 and tj > 0.0 and T.is_empty() and _volta() > 0.0: _tdi = 1.0; _di.olha(_volta(), _pior(fila), ritmo() if Rede.dono() else 30, _pior(perda) if Rede.dono() else _perde)
## Para o diário: a volta mais demorada e a pior fila ou perda da sala.
var _di := Diario.Corrida.new(); var _tdi := 0.0
func _volta() -> float: return 0.0 if Rede._tom == null else _pior(Rede._tom.demora) if Rede.dono() else Rede._tom.volta
func _pior(f: Callable) -> float: return Rede.na_rua().map(f).reduce(func(a, x): return maxf(a, x), 0.0) if Rede.dono() else 0.0
func diz(f: Array) -> void: _saem.append(f)
## Quem cuida da sala está passando para a próxima corrida: o que ainda não saiu (o placar, quase sempre) vai já, em nome desta.
func despacha() -> void: if _saem.size() and n == Rede.numero: Rede.fatos(_saem); _saem = []
func _retrato_arma(a: Dictionary, quando: float) -> Array: return ["arma", a.dono.n, a.nid, ARMAS.find(a.tipo), a.s, a.lat, a.prog, a.p, a.yaw, a.v, quando]
## quanto falta para o próximo corte, ou para o fim, nos modos com relógio
func resta() -> float: return maxf(0.0, c.vez_elim * (c._ordem_fora + 1) - c.t if Jogo.modo == "eliminacao" else c.dura - c.t)
## Segundos até a corrida acabar sem esperar mais ninguém; INF enquanto nenhuma pessoa chegou.
func fecha_em() -> float:
	if not corre() or T.size(): return INF
	var m := INF
	for k: Kart in c.karts: if k.pessoa and k.chegada > 0: m = minf(m, k.tempo_final + TOLERA)
	return m - tj

func desde_o_placar() -> float: return (Time.get_ticks_msec() - _tT) * .001 if T.size() else 0.0
## Quantos segundos esta corrida ainda deve durar: é o que se diz a quem espera a próxima na sala.
func falta() -> float:
	if T.size(): return 0.0
	if not corre(): return resta() if Jogo.modo != "eliminacao" else maxf(0.0, c.vez_elim * (c._vivos().size() - 1) - fmod(c.t, c.vez_elim))
	if fecha_em() < INF: return maxf(0.0, fecha_em())
	var l := na_pista(); if c.eu.chegada == 0 and not c.eu.fim: l.append(c.eu)
	l = l.map(func(k): return maxf(0.0, c.total - k.prog) / maxf(16.0, k.vmax * .78)); return 0.0 if l.is_empty() else minf(l.max(), l.min() + TOLERA)

# ------------------------------------------------------------------ o dono é o juiz
## A pessoa ou o rival daqui cruzou a faixa: a hora exata é a deste aparelho; o lugar, quem diz é o dono.
func cruzou(k: Kart) -> void:
	k.fim = true; k.item = ""; if k.humano: k.auto = true; k.hab = .97
	diz(["cruzou", k.n, k.tempo_final]); if Rede.dono(): _pend.append([k, k.tempo_final])
func _juiz() -> void:
	if T.size() or not c.valendo or Rede.resgate and dormi(): return      # quem acorda sem ninguém por perto procura a sala antes de dar a corrida por encerrada
	_crava(tj); var volta := Rede.volta_ja()      # alguém caiu há poucos segundos: a sala espera um pouco por ele antes de fechar a conta
	if corre():
		if c.t > 1.0 and (pessoas().all(func(k): return k.chegada > 0) and not volta or fecha_em() <= 0.0): fecha()
	elif not volta and Jogo.modo != "moedas" and not c._vivos().any(func(v): return v.pessoa): c._encerra()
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
	_tT = Time.get_ticks_msec(); Diario.anota("fim da corrida: " + _di.linha(saltos, Rede.dono())); if not corre(): c.encerrada = true; c.valendo = false
	c.estado = "fim"
	for i in r.size():
		var k: Kart = c.karts[r[i][0]]; var chegou := k.chegada > 0; k.lugar = i + 1; k.tempo_final = r[i][1]; k.fim = true; k.item = ""; k.alegre = i < 3 and not k.fora_jogo; T.append([k.id, k.tempo_final, k.humano, Jogo.PONTOS[i], r[i][2], c.nome(k), k.n, r[i][3]])      # quem é gente também é o dono quem diz: quem volta depois do fim não muda o placar dos outros
		if k.humano: k.auto = true; k.hab = .97; if corre() and not chegou: c.hud.chegou(k.lugar)
	if T.size() and T[0][7] and T[0][6] < Rede.grade.size(): Rede.venceu(Rede.grade[T[0][6]].dono)
	if Jogo.modo == "copa": Jogo.copa_soma(T)      # aqui, e não na tela do resultado: quem cuida da sala pode passar adiante antes de os outros a verem
	assiste(c.eu); c._terminou()

# ------------------------------------------------------------------ retratos dos karts
## O convidado conta onde está, e o dono junta o que sabe de todos e conta a cada um. Três bytes vão na frente: do dono, a hora e o número do pacote; do convidado, quanto demorou o último pacote dele e quantos se perdem no caminho.
## _novo: kart → [a última notícia dele, quando chegou, o número dela]. _foi: aparelho → kart → [o número da última que lhe foi contada, quando]. _vez: aparelho → quando lhe mandar o próximo pacote.
func _manda() -> void:
	var d := Rede.dono(); _p.clear()
	if not d: _p.put_u16(_demora); _p.put_u8(roundi(_perde * 255.0))
	for k: Kart in c.karts:
		if k.remoto or k.fora_jogo: continue
		if d: _p.clear()
		_escreve(k); if d: _chega(k.n, _p.data_array)
	if d:
		for q in Rede.na_rua(): _conta(q)
	elif _p.get_size() > 3 or _demora < 0xFFFF: Rede.estados(1, _p.data_array); _demora = 0xFFFF
func _chega(i: int, b: PackedByteArray) -> void: _ns += 1; _novo[i] = [b, tj, _ns]
func _conta(q: int) -> void:
	var m: float = RITMO * MARCHAS[_marcha(q)]; var vez: float = _vez.get(q, -INF); if tj < vez - RITMO * .5: return
	_vez[q] = maxf(vez + m, tj); var e: Kart = null; for i in Rede.grade.size(): if Rede.grade[i].dono == q: e = c.karts[i]
	if e and (e.fim or e.fora_jogo): e = null      # quem já chegou assiste aos outros: todos ficam perto
	if not _foi.has(q): _foi[q] = {}
	var f: Dictionary = _foi[q]; var b := PackedByteArray([0, 0, 0])
	for i: int in _novo:
		var x: Array = _novo[i]; var u: Array = f.get(i, [0, -INF]); if Rede.grade[i].dono == q or x[2] == u[0] or tj - x[1] > .25: continue
		if e and tj - u[1] < minf(m * 3.0, .2) - m * .5 and e.global_position.distance_squared_to(c.karts[i].global_position) > PERTO * PERTO: continue
		b.append_array(x[0]); f[i] = [x[2], tj]
	if b.size() > 3: _num[q] = (_num.get(q, 0) + 1) & 255; b.encode_u16(0, _mil()); b[2] = _num[q]; Rede.estados(q, b)
## A hora da corrida em milésimos, em dois bytes: dá a volta a cada minuto.
func _mil() -> int: return int((Rede.agora() - Rede.t0) * 1000.0) & 0xFFFF
## No convidado: chegou o pacote s do dono, que saiu de lá na hora h.
func _anota(h: int, s: int) -> void:
	var d := (_mil() - h) & 0xFFFF; _demora = 0 if d > 50000 else mini(d, 9999); var g := (s - _seq) & 255 if _seq >= 0 else 1; _seq = s
	if g > 0 and g < 30: _perde = (1.0 - (1.0 - _perde) * pow(.97, g - 1)) * .97
## No dono: o que o convidado contou. _fil: aparelho → [quanto a notícia demora até ele, o menos que já demorou, quando ele disse, quanto se perde]
func _ouve(q: int, at: int, pe: float) -> void:
	if at > 9999: return
	var v := at * .001; if not _fil.has(q): _fil[q] = [v, v, tj, pe]
	var f: Array = _fil[q]; var dt := clampf(tj - f[2], 0.0, .1); f[0] += clampf(v - f[0], -.15, .15) * (1.0 - exp(-dt / .15)); f[1] = minf(lerpf(f[1], f[0], dt * .02), f[0]); f[2] = tj; f[3] = pe
## Quantos segundos a notícia demora a mais do que com a rede vazia: é a fila que se formou no caminho.
func fila(q: int) -> float: return _fil[q][0] - _fil[q][1] if _fil.has(q) else 0.0
func perda(q: int) -> float: return _fil[q][3] if _fil.has(q) else 0.0
## Internet estreita vira fila, e fila vira demora. Antes que ela cresça, as notícias se espaçam; quando a demora volta ao normal, apertam de novo, um passo por vez.
## A fila que a maioria tem é na casa de quem cuida da sala, e vale para todos (o número 1); o que só um tem a mais é na casa dele.
func _regula_todos() -> void:
	var g := Rede.na_rua().filter(func(q): return _fil.has(q) and tj - _fil[q][2] < 1.0); if g.is_empty(): return      # de quem está calado não se sabe nada
	var f := g.map(fila); var w := g.map(perda); var fo := f.duplicate(); var wo := w.duplicate(); fo.sort(); wo.sort(); var m := (g.size() - 1) / 2; var todos := _regula(1, fo[m], wo[m])
	for i in g.size(): var x: float = f[i] - fo[m]; _fil[g[i]][1] += (fo[m] if todos else 0.0) + (x if _regula(g[i], x, w[i] - wo[m]) else 0.0)
## Quem conversa de carona no serviço de salas gasta a cota grátis dele a cada mensagem: com esses, quinze por segundo.
var _carona := {}
func _ve_carona() -> void:
	_carona = {}; if Rede._tom == null: return
	for q in (Rede.na_rua() if Rede.dono() else [1]): if Rede._tom.por_onde(q) == "posto": _carona[q] = true
## O passo das notícias para um aparelho. Marcha é a posição em MARCHAS: 0 é a mais rápida.
class Passo:
	var marcha := 2             # começa devagar, na contagem da largada, e aperta enquanto a rede aguentar
	var alvo := 2               # a que a rede aguenta; enquanto a fila não anda, a marcha fica na mais lenta
	var quando := 0.0           # a última mudança
	var espera := 1.5           # quanto esperar antes de tentar uma mais rápida
	var tentou := false         # a última mudança foi essa tentativa?
	var fila := -1.0            # a fila que ainda havia pouco depois de quase calar
	var prova := 0.0            # a perda que fez baixar um passo, até se saber se adiantou
	var surda := 0.0            # a perda que não muda com menos conversa: é da rede, e o jogo convive com ela
var _mar := {}                  # aparelho → Passo; o número 1 é a linha de quem cuida da sala
## x: segundos de fila; p: quanto se perde. Verdade quando a demora não cai nem com quase silêncio: não é fila, é um caminho mais longo, e passa a ser o normal.
func _regula(q: int, x: float, p: float) -> bool:
	if not _mar.has(q): _mar[q] = Passo.new(); _mar[q].quando = tj
	var m: Passo = _mar[q]; var ha := tj - m.quando; var ult := MARCHAS.size() - 1; m.surda = clampf(p, 0.0, m.surda); p -= m.surda
	if m.marcha > m.alvo or m.marcha == ult and x > .06:
		if x < .06: _passa(m, m.alvo); return false
		if ha > 1.5 and m.fila < 0.0: m.fila = x
		if ha < 3.5: return false
		if absf(x - m.fila) < .04 and p < .2: _passa(m, maxi(0, m.alvo - 1)); return true
		m.fila = x; m.quando = tj - 1.5; return false      # a fila ainda anda, ou a linha é fraca até para isto
	if x > .1 and ha > .5: _baixa(m, ha); m.marcha = ult; m.prova = 0.0
	elif m.prova > 0.0:
		if ha > 4.0:
			if p > m.prova * .6: m.surda += p; _passa(m, maxi(0, m.alvo - 1))      # falar menos não adiantou
			m.prova = 0.0
	elif p > .2 and ha > 3.0 and m.alvo < ult: _baixa(m, ha); m.prova = p
	elif x < .06 and p < .2 and m.alvo > 0 and ha > m.espera: _passa(m, m.alvo - 1); m.tentou = true
	return false
## Um passo mais devagar. Se foi logo depois de tentar um mais rápido, a próxima tentativa demora o dobro.
func _baixa(m: Passo, ha: float) -> void: m.espera = maxf(8.0, minf(m.espera * 2.0, 80.0) if m.tentou and ha < 8.0 else m.espera if m.tentou and ha < 20.0 else 8.0); _passa(m, mini(m.alvo + 1, MARCHAS.size() - 1))
func _passa(m: Passo, para: int) -> void: m.alvo = para; m.marcha = para; m.quando = tj; m.tentou = false; m.fila = -1.0
func _marcha(q: int) -> int: return maxi(maxi(_mar[1].marcha, _mar[q].marcha), 2 if _carona.has(q) else 0) if _mar.has(q) else 2
## Notícias por segundo que o mais lento da sala está recebendo de quem está perto dele.
func ritmo() -> int: var l := Rede.na_rua().map(_marcha); return roundi(1.0 / (RITMO * MARCHAS[l.max()])) if l.size() else 30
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
	if not is_instance_valid(c) or b.size() < 3: return
	if Rede.dono(): _ouve(de, b.decode_u16(0), b[2] / 255.0)
	else: _anota(b.decode_u16(0), b[2])
	_retratos(b.slice(3), de)
func _retratos(b: PackedByteArray, de: int) -> void:
	var p := StreamPeerBuffer.new(); p.data_array = b
	while p.get_available_bytes() >= MENOR:
		var i0 := p.get_position(); var i := _le(p, de); if i < 0: return
		if Rede.dono(): _chega(i, b.slice(i0, p.get_position()))
func _le(p: StreamPeerBuffer, de: int) -> int:
	var i := p.get_u8(); var tp := p.get_float(); var x := p.get_float(); var z := p.get_float(); var prog := p.get_float(); var h := PackedFloat32Array(); var ok := is_finite(tp) and absf(x) < 5e4 and absf(z) < 5e4 and absf(prog) < 1e6
	for j in 10: h.append(p.get_half()); ok = ok and is_finite(h[j])
	var vi := p.get_8() / 127.0; var ac := p.get_u8() / 255.0; var fr := p.get_u8() / 255.0; var b := p.get_u8(); var it := p.get_u8(); var mo := p.get_u16(); var vd := p.get_u8(); var ace := p.get_u8(); var m := p.get_u16(); var tm := PackedFloat32Array(); tm.resize(TEMPOS.size()); var falta := 0
	for j in TEMPOS.size(): falta += (m >> j & 1) * 2
	if p.get_available_bytes() < falta: return -1
	for j in TEMPOS.size(): if m & (1 << j): tm[j] = p.get_half(); ok = ok and is_finite(tm[j])
	if not ok or i >= c.karts.size() or (Rede.dono() and Rede.grade[i].dono != de) or tp > tj + 2.0: return -1
	var k: Kart = c.karts[i]; if not k.remoto or k.fora_jogo or tp <= k.r_t: return i
	k.r_t = tp; k.r_mudo = 0.0; var idade := clampf(tj - tp, 0.0, 1.5); var reta := minf(idade, .35)
	k.vel = clampf(h[0], -20.0, 90.0); k.emp = Vector3(h[4], 0, h[5]).limit_length(60.0); k.carga = clampf(h[6], 0.0, 9.0); k.forca_turbo = clampf(h[9], 1.0, 2.0); k.e_vi = clampf(vi, -1.0, 1.0); k._quer = k.e_vi; k.e_ac = ac; k.e_fr = fr; k.e_de = b & 1; k.manobra = b & 4; k.der = clampi((b >> 3 & 3) - 1, -1, 1); k.auto = b & 64
	k.vibra = maxf(k.vibra, .2) if b & 128 else 0.0; k.sorteio = 1.0 if b & 32 else 0.0; k.item = ITENS[mini(it & 15, ITENS.size() - 1)]; k.qtd = it >> 4 & 7; k.moedas = mo; k.vidas = vd; k.acertos = ace
	for j in TEMPOS.size(): var v := clampf(tm[j] - idade, 0.0, 60.0); if v <= 0.0 or absf(v - float(k.get(TEMPOS[j]))) > .12: k.set(TEMPOS[j], v)      # diferença pequena fica como está: o giro da pancada não pode tremer
	# onde ele deve estar agora, contando o tempo que a notícia levou para chegar
	var pi: Pista = c.pista; var g := Vector3(x, 0, z) + (k.frente(h[2] + h[3] * reta * .5) * k.vel + k.emp) * reta; var yw := h[1] + h[3] * reta; var mv := h[2] + h[3] * reta; var s := pi.enrola(prog + k.vel * idade + float(pi.J.largada))
	if idade > reta:      # notícia velha: a rede engasgou. Dali em diante o kart segue a rua, na mesma faixa
		var q := pi.projeta(g, pi.ind(pi.enrola(prog + k.vel * reta + float(pi.J.largada))), 12); var s1 := pi.enrola(q.x + k.vel * (idade - reta)); var a := pi.direcao(q.x).signed_angle_to(pi.direcao(s1), Vector3.UP); g = pi.ponto(s1, q.y); yw += a; mv += a
	var er := Vector3(g.x - k.global_position.x, 0, g.z - k.global_position.z)
	if er.length() > LONGE:
		saltos += 1
		k.idx = pi.ind(s); var q := pi.projeta(g, k.idx, 12); k.s = q.x; k.lat = q.y; k.idx = pi.ind(q.x); k.global_position = Vector3(g.x, q.z, g.z); k._chao_ant = q.z; k.yaw = yw; k.mov = mv; k.rotation.y = k.yaw; k.r_err = Vector3.ZERO; k.r_yaw = 0.0; k.r_mov = 0.0; k.reset_physics_interpolation()
	else: k.r_err = er; k.r_yaw = wrapf(yw - k.yaw, -PI, PI); k.r_mov = wrapf(mv - k.mov, -PI, PI)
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
			"s": bom = x is String and x.length() <= 40
			"l": bom = x is Array and x.size() <= quantos and x.all(func(q): return q is Array and q.size() == 4 and _kart(q[0], quantos) and q[1] is float and is_finite(q[1]) and q[1] >= 0.0 and q[2] is String and q[2].length() <= 40 and q[3] is bool)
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
		"usou": if f[2] in ITENS and _pode_usar(k, f[2]): c._efeito(k, f[2])
		"golpe": c._especial(k)
		"arma": _arma(k, f)
		"some": for a in c.armas: if a.get("nid", 0) == f[2]: a.t = 999.0; a.vivo = false; c.efe.estoura("fumo", a.no.global_position)
		"acertou": k.vidas = clampi(f[3], 0, 9); c._acertou(c.karts[f[2]], k)
		"dancou": var q: Kart = c.karts[f[2]]; c.efe.estoura("moeda", k.global_position + Vector3.UP * 1.5); if not q.remoto: q.acertos += 1
		"manga": var q: Kart = c.karts[f[2]]; if not q.remoto and q.item == "manga": c._gasta(q)
		"cruzou":      # ninguém cruza a faixa antes do possível, nem no futuro
			if k.chegada > 0: return
			k.fim = true; k.item = ""; k.tempo_final = clampf(float(f[2]), c.total / 60.0, maxf(tj + .05, c.total / 60.0)); if Rede.dono(): _pend.append([k, k.tempo_final])
		"chegou": k.fim = true; k.chegada = clampi(f[2], 1, c.karts.size()); c._n_cheg = k.chegada; k.tempo_final = maxf(0.0, f[3]); k.lugar = k.chegada; c._chega(k)
		"fora": c._tira(k, c.frase_fora()); k.t_fora = f[2]
		"tabela": _placar(f[2])
		"assume": _assume(k, f[2])
		"segura":
			if k != c.eu: c.avisa_todos("%s ficou sem sinal. A máquina segura o kart." % c.nome(k))
			_toma(k)
		"volta": _devolve(k, f[2])
## Um jogo mexido poderia usar cem itens de uma vez. Dez em quatro segundos já é mais do que qualquer mão consegue, e o toró de cada kart tem de esperar o anterior passar.
func _pode_usar(k: Kart, it: String) -> bool:
	var u: Array = _usos.get(k.n, []); u = u.filter(func(q): return tj - q[0] < 4.0); if u.size() > 9 or it == "toro" and u.any(func(q): return q[1] == "toro" and tj - q[0] < 2.5): return false
	u.append([tj, it]); _usos[k.n] = u; return true
func _arma(k: Kart, f: Array) -> void:
	var idade := maxf(0.0, tj - float(f[10])); var parada: bool = f[3] in [0, 3]; if idade > 1.0 and not parada or c.armas.reduce(func(s, a): return s + int(a.vivo and a.dono == k), 0) > 24: return
	var a := {"nid": f[2], "tipo": ARMAS[clampi(f[3], 0, ARMAS.size() - 1)], "dono": k, "s": float(f[4]), "lat": float(f[5]), "prog": float(f[6]), "p": f[7] as Vector3, "yaw": float(f[8]), "v": float(f[9]), "t": idade if parada else 0.0, "q": 0, "idx": c.pista.ind(float(f[4])), "vivo": true}
	c.nasce_arma(a); while idade > 0.0 and not parada: var d := minf(idade, .02); a.t += d; c._anda_arma(a, d); idade -= d
	c._poe_arma(a, 0.0); a.no.reset_physics_interpolation()
## A máquina do dono passa a guiar este kart.
func _toma(k: Kart) -> void:
	k.pessoa = false; k.remoto = not Rede.dono(); k.r_err = Vector3.ZERO; k.r_yaw = 0.0; k.r_mov = 0.0; k.r_mudo = 0.0; k.auto = true
	if not k.remoto: k.hab = .94; k.sorteio = 0.0
	if vendo == k: assiste()
## Alguém saiu no meio da corrida: a máquina fica com o kart, e o nome sai dele.
func _assume(k: Kart, n: String) -> void:
	_toma(k); k.apelido = ""
	if _etq.has(k): _etq[k].queue_free(); _etq.erase(k)
	c.avisa_todos(("%s saiu." if k.fim or k.fora_jogo else "%s saiu. A máquina assumiu o kart.") % n)
## Quem tinha caído voltou, e o kart é dele de novo.
func _devolve(k: Kart, q: int) -> void:
	k.pessoa = true; k.remoto = q != Rede.eu(); k.r_t = -INF; k.r_mudo = 0.0; k.apelido = Rede.grade[k.n].nome; gente = maxi(gente, pessoas().size())
	if k.remoto and not _etq.has(k): _etiqueta(k)
	elif not k.remoto and not k.fim: k.auto = Jogo.args.has("auto")
	c.avisa_todos("%s voltou!" % c.nome(k) if k.remoto else "Você voltou para a corrida.")

# ------------------------------------------------------------------ a sala mudou de mãos, ou este aparelho voltou a ela
## Quem dirige cada kart daqui em diante é o que a grade diz.
func _reparte() -> void:
	for k: Kart in c.karts:
		var q: Dictionary = Rede.grade[k.n]; var antes := k.remoto; k.pessoa = q.pessoa; k.remoto = q.dono != Rede.eu(); if k.remoto == antes: continue
		k.r_err = Vector3.ZERO; k.r_yaw = 0.0; k.r_mov = 0.0; k.r_mudo = 0.0; k.r_t = -INF
		if k.remoto: continue
		if k.humano: k.auto = Jogo.args.has("auto") or k.fim      # a máquina podia estar segurando o kart daqui
		else: k.auto = true; k.hab = .94; k.sorteio = 0.0
## Este aparelho virou o juiz: retoma a conta de onde a de quem saiu parou.
func virou() -> void:
	_reparte(); _novo.clear(); _foi.clear(); _vez.clear(); _num.clear(); _fil.clear(); _mar.clear(); _seq = -1; _perde = 0.0; _demora = 0xFFFF; _pend.clear(); _n_cheg()
	for k: Kart in c.karts: if k.fim and k.chegada == 0 and not k.fora_jogo: _pend.append([k, k.tempo_final])
	if vendo and vendo != c.eu: assiste()
func _n_cheg() -> void:
	c._n_cheg = 0; _ult_tempo = 0.0
	for k: Kart in c.karts: if k.chegada > 0: c._n_cheg = maxi(c._n_cheg, k.chegada); _ult_tempo = maxf(_ult_tempo, k.tempo_final)
## Como está a corrida, para quem volta a ela. i: o kart de quem não a tem na memória vai junto, inteiro.
func resumo(i := -1) -> Dictionary:
	var r := {"k": c.karts.map(func(k): return [k.fim, k.chegada, float(k.tempo_final), k.fora_jogo, float(k.t_fora)]), "a": [], "T": T.map(func(q): return [q[6], q[1], q[4], q[7]])}
	for a in c.armas: if a.vivo and a.has("nid") and a.tipo in ["bolo", "tapioca"]: r.a.append(_retrato_arma(a, tj - a.t))
	if i >= 0: _p.clear(); _escreve(c.karts[i]); r.b = _p.data_array.duplicate()
	return r
func retoma(r: Dictionary) -> void:
	_reparte(); if Rede.t0 != INF: tj = Rede.agora() - Rede.t0
	var l = r.get("k"); if T.size() or not (l is Array and l.size() == c.karts.size()): return      # correu sozinho até o fim: o placar que ficou é o daqui
	for q in l: if not (q is Array and q.size() == 5 and q[0] is bool and q[1] is int and q[2] is float and is_finite(q[2]) and q[3] is bool and q[4] is float): return
	voltei = true
	for k: Kart in c.karts:
		var q: Array = l[k.n]
		if q[3] and not k.fora_jogo: c._tira(k, c.frase_fora()); k.t_fora = q[4]
		elif not q[3] and k.fora_jogo: k.fora_jogo = false; k.visible = true; c._ordem_fora -= 1      # aqui, sozinho, ele tinha sido eliminado; na corrida de verdade, não
		if q[1] > 0:
			if k.chegada != q[1]: fato(["chegou", k.n, q[1], q[2]], 1)
			continue
		k.chegada = 0
		if k.remoto: k.fim = q[0]; k.tempo_final = q[2] if q[0] else k.tempo_final
	_n_cheg(); var no_chao := {}
	for f in Crivo.lista(r.get("a"), 200): if vale(f, c.karts.size()) and f[0] == "arma": no_chao[f[2]] = f
	for a in c.armas:
		if a.tipo in ["bolo", "tapioca"] and a.has("nid") and not no_chao.erase(a.nid) and not a.dono.humano: a.t = 999.0; a.vivo = false
	for f in no_chao.values(): fato(f, 1)
	var eu: Kart = c.eu; var b = r.get("b"); if b is PackedByteArray and b.size() >= MENOR: eu.remoto = true; eu.r_t = -INF; _retratos(b, 1); eu.remoto = false; eu.auto = Jogo.args.has("auto") or eu.fim
	if eu.fim and eu.chegada == 0 and not eu.fora_jogo and eu.tempo_final > 0.0: diz(["cruzou", eu.n, eu.tempo_final])      # cruzou a faixa enquanto estava sem ligação: a hora é a daqui
	var t = ["tabela", 0, r.get("T")]; if t[2] is Array and t[2].size() and vale(t, c.karts.size()): fato(t, 1)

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
