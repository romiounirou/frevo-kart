extends Node
const MAL := preload("res://testes/malcriado.gd")
## Um participante de uma sala de teste. Sozinho não prova nada: quem abre vários ao mesmo tempo e compara o que cada um viu é testes/rede.py.
## -- --papel=dono|convidado --ip=127.0.0.1 --porta=24810 --modo=rapida --corre=santo_amaro --quantos=3 --metros=500 --quem=mel --diario=/pasta/a.json
## --volta reabre o jogo que caiu e volta para a corrida; --sala_larga e --fim_larga saem quando a sala está cheia e quando o placar aparece.
## --conversa solta frases prontas durante a corrida e anota as que ouviu; --ocioso não encosta nos comandos; --pressa pula o resultado assim que ele aparece; --agora usa o "Jogar agora": ninguém abre sala nem dá a largada.
## --cai=8 desliga o aparelho da tomada aos 8 s de corrida; --some, enquanto a rua ainda carrega; --larga=8 sai pelo menu; --etapas=2 corre de novo; --chega=12 entra na sala atrasado; --versao=0.1 finge outra versão.
var a := {}; var d := {"ruas": [], "fotos": [], "avisos": [], "placares": [], "eventos": [], "eu_era": {}}; var c: Node; var visto := {}; var _tl := 0.0; var etapas := 1; var fechou := 0; var t_ini := 0; var _guarda := {}
func _ready() -> void:
	if Jogo.args.has("cena"): get_tree().change_scene_to_file.call_deferred("res://testes/%s.tscn" % Jogo.args.cena); return      # o jogo empacotado só abre por aqui (tools/pacote_teste.sh); --cena=placar leva a outro teste
	process_mode = PROCESS_MODE_ALWAYS; a = Jogo.args.duplicate(); Jogo.args.clear(); Jogo.args["auto"] = "conta"; if a.has("movel"): Jogo.args["movel"] = "1"; Engine.physics_ticks_per_second = 60; Engine.max_physics_steps_per_frame = 8
	get_tree().current_scene = null; Engine.max_fps = 60; t_ini = Time.get_ticks_msec(); d.hora = Time.get_unix_time_from_system(); etapas = int(a.get("etapas", "1")); _guarda = Jogo.cfg.duplicate(true); Jogo.cfg.tudo = true; Jogo.cfg.viu_abertura = true; Jogo.args["endereco_em"] = "http://127.0.0.1:9/nada"; Jogo.cfg.servico_visto = ""
	Jogo.cfg.servico = a.get("servico", ""); Jogo.cfg.sala_acesso = a.get("acesso", "codigo"); Jogo.cfg.sala_porta = a.has("porta_aberta"); Jogo.cfg.sala_reserva = 1 if a.has("porta_aberta") else 2      # com --servico, a sala fica também na internet, e quem vem de fora entra pelo código que o dono deixa em --codigo_em; com --porta_aberta, sem serviço nenhum, pela porta que o roteador abrir
	if a.has("convite") and a.papel != "dono": Jogo.cfg.servico = ""
	if a.has("versao"): ProjectSettings.set_setting("application/config/version", a.versao)
	if a.has("fotos"): Jogo.cfg.qualidade = int(a.get("qual", "1"))
	Jogo.piloto = a.get("quem", "passista"); Jogo.cfg.apelido = a.get("nome", "")
	Rede.caiu.connect(func(m: String): evento("caiu: " + m); if not a.has("cai") and not a.has("insiste") and a.papel == "convidado": fim()); Rede.virou.connect(func(m: String): evento("virou: %s%s" % [m, " (cuido da sala, era %d)" % Rede.era if Rede.dono() else ""]); if a.has("chega") and Rede.dono() and Rede.gente.size() == 1: fim())      # quem chegou no meio e viu todo mundo ir embora
	if a.has("procura_em"): Rede.porta_procura = int(a.procura_em)
	if a.has("ocioso"): Jogo.args.erase("auto")
	if a.has("conversa"): d.ouvi = {}; Rede.falou.connect(func(q: int, _i: int): if q != Rede.eu(): var n: String = Rede.nome_de(q); d.ouvi[n] = int(d.ouvi.get(n, 0)) + 1)
	if a.has("agora"): _agora(); return
	if a.has("menu"): _pelo_menu(); return
	if a.has("procura"): Rede.procura(true); while Rede.salas.is_empty() and seg() < 20.0: await get_tree().process_frame
	if a.has("procura"): var s: Array = Rede.salas.values(); evento("achou %d sala: %s" % [s.size(), s[0].nome if s.size() else "nenhuma"]); if s.size(): a.ip = s[0].ip; a.porta = str(s[0].porta)
	if a.has("volta"): _de_volta()
	elif a.papel == "dono": _dono()
	else: _convidado()
func seg() -> float: return (Time.get_ticks_msec() - t_ini) / 1000.0
func evento(x: String) -> void: d.eventos.append([snappedf(seg(), .01), x]); print("%s %.1f s: %s" % [a.get("nome", a.papel), seg(), x])
func _dono() -> void:
	Jogo.modo = a.get("modo", "rapida"); Jogo.pista = a.get("corre", "santo_amaro"); Jogo.classe = int(a.get("moto", "2")); Jogo.copa_qual = int(a.get("copa", "0"))
	if a.has("rua"): Jogo.pista = "rua"; Jogo.receita = TelaRua.por_nome(String(a.rua).replace("_", " "), int(a.get("traco", "0"))); evento("rua: %s, %d trechos" % [Jogo.receita.titulo, Jogo.receita.arcos.size()])      # --rua=rua_do_futuro: a sala corre numa rua escolhida no mapa da cidade
	evento("sala aberta na porta %d" % Rede.porta if Rede.abre(int(a.get("porta", str(Rede.PORTA))), a.has("anuncia")) else "não abriu: " + Rede.ultimo); Rede.ajusta({"maquina": a.get("maquina", "1") == "1"}); _escreve_codigo()
	if a.has("congela_sala"): await get_tree().create_timer(.5).timeout; _congela(float(a.congela_sala))      # foi mandar o convite
	while Rede.gente.size() < int(a.get("quantos", "2")) or not Rede.todos_prontos(): await get_tree().process_frame; if seg() > 60.0: evento("ninguém veio"); fim(); return
	if a.has("tira"): Rede.tira(Rede._aqui().filter(func(q): return Rede.gente[q].nome == a.tira)[0]); evento("tirou " + a.tira); await get_tree().create_timer(9.0).timeout      # dá tempo de a pessoa insistir
	if a.has("sala_morre"): evento("o jogo fechou na sala de espera"); grava(); OS.kill(OS.get_process_id())
	if a.has("sala_larga"): evento("saiu da sala antes da largada"); await get_tree().create_timer(1.0).timeout; Rede.sai(); await get_tree().create_timer(1.0).timeout; fim(); return
	evento("todos prontos: " + ", ".join(Rede.gente.values().map(func(g): return "%s de %s" % [g.nome, g.piloto]))); for q in Rede.gente: d.eu_era[Rede.gente[q].nome] = Rede.gente[q].piloto
	Rede.comeca()
func _escreve_codigo() -> void:
	if not a.has("codigo_em"): return
	while Rede.sala.get("codigo", "") == "": await get_tree().process_frame; if not Rede.ativa() or seg() > 30.0: evento("o serviço não deu código: " + str(Rede._tom.na_internet() if Rede._tom else {})); return
	evento("código " + Rede.sala.codigo); var f := FileAccess.open(a.codigo_em + ".novo", FileAccess.WRITE); f.store_string(Rede.convite() if a.has("convite") else str(Rede.sala.codigo)); f.close(); DirAccess.rename_absolute(a.codigo_em + ".novo", a.codigo_em)
## Só o jogo para; a linha de execução da rede continua viva. É o que o Android faz quando outro aplicativo vem para a frente.
func _congela(s: float) -> void: a.erase("congela"); evento("congelou por %.0f s" % s); OS.delay_msec(int(s * 1000.0)); evento("descongelou")
## Outro aplicativo tomou a tela, como num celular: o jogo é avisado, para e, na volta, é avisado de novo. --pausa=Nome:quando:segundos; quando: "pronto" (na sala, logo depois de confirmar), "carga" (a rua começou a carregar) ou "montada" (e já está de pé, esperando os outros).
func _pausa(quando: String) -> void:
	var p := String(a.get("pausa", "")).split(":"); if p.size() < 3 or p[0] != a.nome or p[1] != quando: return
	a.erase("pausa"); _g0 = Rede._gasto; _solta = 1; Jogo.args.erase("auto"); if c: c.eu.auto = false
	evento("saiu da tela (%s)" % quando); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); OS.delay_msec(int(float(p[2]) * 1000.0)); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED); evento("voltou à tela")
## Bate na sala: pelo código, pela lista das salas abertas a qualquer pessoa ou pelo endereço.
func _bate() -> bool:
	if not a.has("codigo_em"): return Rede.entra(a.get("ip", "127.0.0.1"), int(a.get("porta", str(Rede.PORTA))))
	while not FileAccess.file_exists(a.codigo_em): await get_tree().process_frame; if seg() > 40.0: return false
	if a.has("convite"): var x := FileAccess.get_file_as_string(a.codigo_em); return Rede.entra_codigo(Rede.codigo_no_texto(x), Rede.servico_no_texto(x))      # este jogo não conhece serviço nenhum: o endereço vem no convite
	if a.get("acesso", "") != "todos" or a.has("chega"): return Rede.entra_codigo(FileAccess.get_file_as_string(a.codigo_em))
	Rede.procura(true)
	while Rede.salas.is_empty() and seg() < 40.0: Rede.busca_publicas(); await get_tree().create_timer(.5).timeout
	if Rede.salas.is_empty(): evento("nenhuma sala na lista"); return false
	var s: Dictionary = Rede.salas.values()[0]; evento("na lista: %s, %d pessoa(s), %s" % [s.nome, s.gente, s.pista]); return Rede.entra_codigo(s.codigo)
func _convidado() -> void:
	if a.has("chega"): await get_tree().create_timer(float(a.chega)).timeout
	while true:      # insiste até a sala existir
		if not await _bate(): evento(Rede.ultimo); fim(); return
		while Rede.fase_atual() == "entrando": await get_tree().process_frame
		if Rede.ativa() or a.has("versao") or a.has("uma_vez") or seg() > 40.0: break
	if not Rede.ativa(): evento("ficou de fora: " + Rede.ultimo); fim(); return
	evento("entrou como %s" % Rede.gente[Rede.eu()].piloto); while a.get("acesso", "") == "todos" and Rede.gente.size() < int(a.quantos) and seg() < 40.0: await get_tree().process_frame      # numa sala aberta a todos, quem está pronto não espera por quem ainda nem entrou
	Rede.muda_eu({"pronto": true}); _pausa("pronto")
	if a.has("insiste"):      # vai ser tirado da sala, e tenta entrar de novo
		await Rede.caiu
		for i in 2: Rede.ultimo = ""; await get_tree().create_timer(.6).timeout; await _bate(); await Rede.caiu; evento("de novo: " + Rede.ultimo)
		fim(); return
	await Rede.virou
	while a.has("herdeiro") and Rede.numero == 0:      # a sala ficou com alguém daqui antes da primeira largada: quem assumiu espera os outros e larga
		await get_tree().create_timer(.5).timeout; if not Rede.dono(): Rede.muda_eu({"pronto": true})
		elif Rede._aqui().size() >= int(a.herdeiro) and Rede.todos_prontos(): evento("todos prontos de novo"); Rede.comeca()
## Um toque em "Jogar agora", e mais nada: quem não acha sala abre uma, duas salas vazias viram uma só, a largada tem hora e, depois do placar, todos voltam para a sala sozinhos.
func _agora() -> void:
	Jogo.modo = a.get("modo", "rapida"); Jogo.pista = a.get("corre", "santo_amaro"); Jogo.classe = 2; Jogo.cfg.sala_acesso = "todos"; if a.has("chega"): await get_tree().create_timer(float(a.chega)).timeout
	while a.has("junto") and Time.get_unix_time_from_system() < float(a.junto): await get_tree().process_frame
	Rede.entrou.connect(func(): evento("sala %s" % ("minha" if Rede.dono() else Rede.sala.codigo))); evento("procurando corrida" if Rede.joga_agora() else "não deu para procurar"); await _espera_largada()
func _espera_largada() -> void:
	var ate := seg() + 95.0; var u := Time.get_ticks_msec(); var pedi := false
	while Rede.corrida == null or Rede.corrida.c == c and c != null:
		await get_tree().process_frame; var ag := Time.get_ticks_msec(); if get_tree().current_scene == null: Rede.junta((ag - u) * .001)      # com o menu aberto, quem faz isto é a tela da sala
		u = ag; if Rede.ativa() and Rede.sala.get("fase", "") == "sala" and Rede.gente.size() >= int(a.get("quantos", "2")) and Rede.gente.has(Rede.eu()) and not Rede.gente[Rede.eu()].pronto: Rede.muda_eu({"pronto": true}); evento("pronto, com %d na sala" % Rede.gente.size())
		if a.has("pede") and not pedi and Rede.ativa() and Rede.sorteia() and Rede.sala.get("fase", "") == "sala" and Rede.gente.size() > 1: pedi = true; var l := String(a.pede).split(";"); var p := l[hash(Rede.selo()) % l.size()]; Rede.muda_eu({"pede": p}); evento("pediu " + p)
		if seg() > ate: evento("a largada não veio"); fim(); return
func _tom_calado() -> bool: return seg() > _tdiz and Rede.ativa() and Rede._tom and (Rede.fase_atual() == "entrando" or Rede.dono() and multiplayer.get_authenticating_peers().size() > 0)
## O jogo fechou no meio da corrida e foi aberto de novo. --volta=zero: a pessoa ignora a sala guardada, escolhe outro piloto e bate na porta como se nunca tivesse entrado.
func _de_volta() -> void:
	await get_tree().create_timer(.5).timeout
	if a.volta == "zero": Jogo.piloto = "galo"; evento("batendo do zero" if await _bate() else Rede.ultimo)
	else: evento("voltando" if Rede.retorna() else "não havia para onde voltar")
	while Rede.fase_atual() == "entrando": await get_tree().process_frame
	if Rede.ativa(): evento("de volta à sala como %s" % Rede.gente[Rede.eu()].piloto)
	else: evento("ficou de fora: " + Rede.ultimo); fim()
## Quanto a rua deste aparelho ainda demora para aparecer, com o jogo vivo. --demora=Nome:9: nove segundos a mais. --justo=Nome: aparece logo depois de ele se apresentar de novo à sala, antes da resposta.
## --tarda=10: ninguém além de quem abriu a sala termina de carregar até ela mudar de mãos; aí o convidado termina logo, e quem passou a cuidar da sala, dez segundos depois.
var _g0 := 0; var _solta := 0; var _tsolta := 0.0; var _montou := 0.0; var _virou := 0.0
func _atrasa(r: CorridaRede) -> void:
	if r._avisou: return
	var x := String(a.get("demora", "")).split(":"); if x[0] == a.nome and seg() - _montou < float(x[1]): r._quadros = -9999; return
	if a.get("justo", "") == a.nome and Rede._gasto <= _g0: r._quadros = -9999; return
	if a.has("tarda") and a.papel != "dono" and Rede.t0 == INF:
		if Rede.era > 0 and _virou == 0.0: _virou = seg()
		if _virou == 0.0 or Rede.dono() and seg() - _virou < float(a.tarda): r._quadros = -9999; return
	if r._quadros < 0: r._quadros = 4
## Quem saiu da tela e voltou tem de receber o volante: a máquina só guiava enquanto a pessoa não estava.
func _volante(r: CorridaRede, dt: float) -> void:
	if _solta == 0 or not r._avisou or Rede.t0 == INF or not Rede._dentro or Rede.resgate or c.eu.remoto or r.tj < .5: _tsolta = 0.0; return
	_tsolta += dt; if _tsolta < .3: return
	evento("a máquina não largou o volante" if c.eu.auto else "o volante é meu"); _solta = 0; Jogo.args["auto"] = "conta"; c.eu.auto = true
## A rua erguida em cada aparelho tem de ser a mesma, do chão às caixas: aqui vai a soma de tudo o que a corrida usa.
func _marca_da_rua() -> Array:
	if Jogo.pista != "rua": return []
	var J: Dictionary = Jogo.obra.J; var k := J.keys(); k.sort(); return [Jogo.receita.titulo, snappedf(J.comprimento, .01), k.map(func(x): return [x, hash(J[x])])]
var _tdiz := 8.0
func _process(_d: float) -> void:
	if _tom_calado(): _tdiz = seg() + 5.0; evento("entrando há muito: fio %d, internet %s, por apresentar %s" % [Rede._tom.get_connection_status(), Rede._tom.na_internet(), multiplayer.get_authenticating_peers()])
	if a.has("malcriado") and Rede.ativa() and seg() > 4.0: MAL.apronta(Rede.dono())      # manda o que o jogo nunca mandaria, o tempo todo
	if a.has("menu") and Jogo._tela and fmod(seg(), .3) < .03:      # quem martela as teclas enquanto a rua carrega não pode mudar nada
		for k in [KEY_ENTER, KEY_ESCAPE, KEY_DOWN]: for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e)
		Input.flush_buffered_events()
	if a.has("pausa") and Rede.grade.size() and Rede.t0 == INF: _pausa("montada" if Rede._ja else "carga")
	if Rede.t0 != INF and not d.has("larga") and Rede.numero > 0: d.larga = seg()      # a largada foi marcada
	var r := Rede.corrida
	if r == null: return
	if r.c != c:
		if _rd and _rd.T.size() and not visto.has("T"): _anota(_rd); fechou += 1      # com pressa, o placar e a corrida seguinte chegam juntos
		_rd = r; c = r.c; visto = {}; _montou = seg(); evento("rua montada, %d karts" % c.karts.size()); d.ruas.append([Jogo.pista, Rede.pediu] + _marca_da_rua()); if float(a.get("metros", "0")) > 0.0: c.total = float(a.metros)      # --metros=0: a corrida inteira
		if a.has("trava") and fechou == 0: evento("travou"); OS.delay_msec(int(float(a.trava) * 1000.0)); evento("destravou")      # o aparelho que leva uma eternidade montando a rua
		if a.has("some"): evento("sumiu com a rua carregando"); grava(); OS.kill(OS.get_process_id())
		if a.has("vez"): c.vez_elim = float(a.vez); c.dura = float(a.vez)
	_atrasa(r); _volante(r, _d)
	if a.has("fotos"): _fotos(r)
	if a.has("congela") and r.tj > float(String(a.congela).get_slice(":", 1)) and String(a.congela).get_slice(":", 0) == a.nome: _congela(float(String(a.congela).get_slice(":", 2)))
	if a.has("marca") and r.tj > float(a.marca): a.erase("marca"); evento("marca")      # quem abriu este jogo espera por isto para mexer na rede dele
	if a.has("cai") and r.tj > float(a.cai): evento("saiu da tomada"); grava(); OS.kill(OS.get_process_id())
	if a.has("cai_dono") and Rede.dono() and Rede.era == 1 and r.tj > float(a.cai_dono): evento("saiu da tomada"); grava(); OS.kill(OS.get_process_id())
	if a.has("larga") and r.tj > float(a.larga): evento("saiu pelo menu"); a.erase("larga"); c.hud._larga_sala(); get_tree().create_timer(2.5).timeout.connect(fim); return
	if a.has("conversa") and r.tj > 3.0 and fmod(r.tj + a.nome.length() * .3, 4.0) < .03: Rede.fala(randi() % Rede.FALAS.size())
	if r.tj > 3.0 and not visto.has("med"): visto["med"] = r.tj; Rede.medida(1.0)      # a linha da rede no medidor da corrida
	elif r.tj > 8.0 and visto.get("med", 0.0) > 0.0: var m := Rede.medida(r.tj - float(visto.med)); visto.med = 0.0; if fechou == 0 and m != "": d.medida = m
	if Rede.dono() and r.tj > float(visto.get("mar", 0.0)):      # a cada segundo, a fila e a marcha de cada um
		visto["mar"] = r.tj + 1.0; if not d.has("filas"): d.filas = {}; d.voltas = []
		if Rede.na_rua().size(): d.voltas.append([snappedf(r.tj, .1), roundi(Rede.na_rua().map(Rede._tom.demora).max() * 1000.0)])
		for q in Rede.na_rua():
			var w := Rede.nome_de(q); if not d.filas.has(w): d.filas[w] = [[], []]
			d.filas[w][0].append(roundi(r.fila(q) * 1000.0)); d.filas[w][1].append(roundi(30.0 / r.MARCHAS[r._marcha(q)]))
	if a.has("ocioso") and r.guiando and not visto.has("guia"): visto["guia"] = 1; evento("a máquina guia aos %.0f s" % r.tj)
	if r.tj > 0.0 and r.T.is_empty():
		_tl -= _d
		if _tl <= 0.0 and (Rede.resgate or Rede.gente.keys().any(func(q): return Rede.mudo(q) > .4 and (q == 1 or Rede.dono()))): _tl = .05; d.surdo = d.get("surdo", 0.0) + .05      # sem rede não há o que comparar
		if _tl <= 0.0: _tl = .05; var o := []; for k: Kart in c.karts: if not k.fora_jogo: o.append([k.n, not k.remoto, snappedf(k.global_position.x, .01), snappedf(k.global_position.z, .01), snappedf(k.vel, .01), k.lugar, snappedf(k.yaw, .001)]); d.fotos.append([snappedf(r.tj, .0001), o, fechou])
		if a.has("golpes") and fmod(r.tj, 6.0) < .02: c.eu.frevo = 1.0; c.especial(c.eu)
	if a.has("servico") and Rede._tom and Rede._tom.tunel and r.tj > 2.0:      # quantas mensagens por segundo a carona gasta da cota do serviço
		if not visto.has("carona"): visto["carona"] = [Rede._tom.tunel.posto.lotes, r.tj]
		elif r.T.size() and visto.carona and Rede._tom.tunel.posto.lotes > visto.carona[0] + 20: evento("carona: %.0f mensagens por segundo" % ((Rede._tom.tunel.posto.lotes - visto.carona[0]) / (r.tj - visto.carona[1]))); visto.carona = null
	if r.T.size() and not visto.has("T"): visto["T"] = 1; _anota(r); d.saltos = r.saltos; d.meu_lugar = c.eu.lugar; d.rtt = Rede.rtt; d.era = Rede.era; if Rede.dono() and a.has("codigo_em"): evento("caminhos: " + ", ".join(Rede._aqui().map(func(q): return "%s %s %d ms" % [Rede.gente[q].nome, Rede.gente[q].via, roundi(Rede.gente[q].rtt * 1000.0)])))
	if a.has("pressa") and r.T.size() and not visto.has("fim"): visto["fim"] = 1; _com_pressa(); return
	if c.mostrou and not visto.has("fim"): visto["fim"] = 1; _acabou()
var _rd: CorridaRede
func _anota(r: CorridaRede) -> void: d.placares.append(r.T.map(func(q): return [q[0], snappedf(q[1], .001), q[4], q[5], q[6], q[7]])); evento("placar: " + ", ".join(r.T.map(func(q): return "%s %s" % [q[5], q[4]])))
func _tacas() -> void: d.lugares = Rede.gente.size(); d.codigo = str(Rede.sala.get("codigo", "")); d.conquistas = {"redes": Conquistas.conta("redes"), "vitorias": Conquistas.conta("vitorias_rede"), "voltas": Conquistas.conta("voltas_rede"), "cheias": Conquistas.conta("salas_cheias")}; d.tacas = {}; for q in Rede.gente: if Rede.gente[q].vit > 0: d.tacas[Rede.nome_de(q)] = Rede.gente[q].vit
## Quem cuida da sala passa para a etapa seguinte antes de alguém ver o resultado: os pontos têm de ser os mesmos em todos os aparelhos.
func _com_pressa() -> void:
	fechou += 1; if fechou >= etapas: await get_tree().create_timer(2.0).timeout; d.pontos = Jogo.copa_pontos.duplicate(); _tacas(); evento("fim, com pressa"); await get_tree().create_timer(1.0).timeout; fim(); return
	if Rede.dono(): Rede.leva("etapa")
# ------------------------------------------------------------------ fotos do painel: o 3D só desenha na hora do clique, para o relógio da corrida não esperar
var _clic := false; var _tirou := {}
func _fotos(r: CorridaRede) -> void:
	get_tree().root.disable_3d = not _clic; if _clic or c.hud == null: return
	var h: Node = c.hud
	for m in [["espera", Rede.t0 == INF and r.tj < 0.0 and Jogo._tela == null], ["largada", r.tj > -1.6 and r.tj < 0.0], ["corrida", r.tj > 7.0], ["menu", r.tj > 11.0], ["assiste", c.eu.fim and r.vendo != null and r.vendo != c.eu], ["resultado", _tirou.has("tabela")]]:
		if not m[1] or _tirou.has(m[0]) or (a.has("so") and not m[0] in a.so.split(",")): continue
		_tirou[m[0]] = 1; if m[0] == "menu": h.pausa(); d.menu_parou = get_tree().paused
		_clic = true; get_tree().root.disable_3d = false; for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(str(a.fotos).path_join(m[0] + ".png")); evento("foto " + m[0]); if m[0] == "menu": h.pausa()
		_clic = false; if a.has("so") and Array(a.so.split(",")).all(func(x): return _tirou.has(x)): fim()      # era só isso
		return
func _acabou() -> void:
	if a.has("fotos"): await get_tree().create_timer(2.5).timeout; _tirou["tabela"] = 1; while not _tirou.has("resultado"): await get_tree().process_frame
	while _clic: await get_tree().process_frame
	fechou += 1; d.pontos = Jogo.copa_pontos.duplicate(); _tacas(); evento("resultado na tela")
	if a.has("menu"): _depois_da_corrida(); return
	if a.has("fim_larga"): evento("saiu com o placar na tela"); await get_tree().create_timer(1.0).timeout; c.hud._larga_sala(); await get_tree().create_timer(1.0).timeout; fim(); return
	if fechou >= etapas: await get_tree().create_timer(1.5 if Rede.dono() else 1.0).timeout; fim(); return
	if a.has("agora"):
		while Rede.sala.get("fase", "") == "corrida" and seg() < 170.0: await get_tree().process_frame
		evento("a sala voltou sozinha"); await _espera_largada(); return
	if a.has("herdeiro"): while not Rede.dono() or Rede._aqui().size() < int(a.herdeiro): await get_tree().process_frame; if Rede.corrida == null or Rede.corrida.T.is_empty(): return
	if Rede.dono():
		await get_tree().create_timer(1.0).timeout
		if Jogo.modo == "copa": Rede.leva("etapa")
		else: Rede.comeca()
# ------------------------------------------------------------------ o caminho de uma pessoa: tudo pelos botões das telas
func _tela(n: String) -> Control:
	var m := get_tree().current_scene; if m == null: return null
	for x in m.find_children("*", "Control", true, false): if x.get_script() and x.get_script().get_global_name() == n and not x.is_queued_for_deletion() and not x.get_parent().is_queued_for_deletion(): return x
	return null
func _espera(n: String, s := 40.0) -> Control:
	var ate := seg() + s
	while seg() < ate:
		var t := _tela(n); if t: return t
		await get_tree().process_frame
	evento("não apareceu: " + n); d.avisos.append("não apareceu: " + n); fim(); return null
func _pelo_menu() -> void:
	await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null; Jogo.modo = a.get("modo", "rapida"); Jogo.pista = a.get("corre", "santo_amaro"); Jogo.classe = 2; get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _quadros(12)
	for b in get_tree().current_scene.find_children("*", "Button", true, false): if b.text == "Jogar em rede": b.pressed.emit()
	var r := await _espera("TelaRede") as TelaRede; if r == null: return
	if a.papel == "dono": r.aperta("abre", Vector2.ZERO); _escreve_codigo()
	elif a.has("codigo_em"):      # pela internet: digita o código, letra por letra
		while not FileAccess.file_exists(a.codigo_em) and seg() < 40.0: await get_tree().process_frame
		await _quadros(6); r.aperta("codigo", Vector2.ZERO); await _quadros(6)
		for l in FileAccess.get_file_as_string(a.codigo_em).to_lower():
			var e := InputEventKey.new(); e.unicode = l.unicode_at(0); e.keycode = l.to_upper().unicode_at(0) as Key; e.pressed = true; Input.parse_input_event(e); await _quadros(2); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await _quadros(2)
		evento("digitou %s" % (r._tec.texto if r._tec else "nada")); if r._tec: r._tec._faz("ok")
	else:
		while Rede.salas.is_empty() and seg() < 40.0: await get_tree().process_frame
		evento("achou %d sala" % Rede.salas.size()); r.aperta("sala0", Vector2.ZERO)
	await _na_sala()
func _na_sala() -> void:
	var s := await _espera("TelaSala") as TelaSala; if s == null: return
	evento("na sala, %d pessoas" % Rede.gente.size())
	if a.papel == "convidado":
		if fechou == 0:      # troca de piloto na tela de pilotos, desviando de quem já foi escolhido
			s.aperta("piloto", Vector2.ZERO); var p := await _espera("TelaPilotos") as TelaPilotos; if p == null: return
			await _quadros(6); p._troca(p._ids.find(a.get("quem", "mel"))); await _quadros(4); p._confirma(); s = await _espera("TelaSala") as TelaSala; if s == null: return
		await _quadros(10); s.aperta("ok", Vector2.ZERO); evento("pronto, de %s" % Rede.gente[Rede.eu()].piloto); return
	if a.has("mapa") and fechou == 0: s = await _pelo_mapa(s); if s == null: return
	while Rede.gente.size() < int(a.get("quantos", "2")) or not Rede.todos_prontos(): await get_tree().process_frame; if seg() > 80.0: evento("ninguém confirmou"); fim(); return
	evento("todos prontos: " + ", ".join(Rede.gente.values().map(func(g): return "%s de %s" % [g.nome, g.piloto]))); s.aperta("ok", Vector2.ZERO)
	if s.aviso.size(): evento("perguntou à toa: " + s.aviso.titulo); d.avisos.append(s.aviso.titulo)
## Da sala ao mapa da cidade e de volta: a lista de pistas, o botão verde, a busca digitada e o botão grande.
func _pelo_mapa(s: TelaSala) -> TelaSala:
	var r := s._r_linha(1); s.aperta("pista", r.position + Vector2(250, 20)); var p := await _espera("TelaPistas") as TelaPistas; if p == null: return null
	await _quadros(6); p.quer_rua.emit(); var m := await _espera("TelaRua") as TelaRua; if m == null: return null
	while not m.mapa.pronto(): await get_tree().process_frame
	m.busca.text = String(a.mapa).replace("_", " "); m.busca.text_changed.emit(m.busca.text); var ate := seg() + 20.0
	while m.lista.is_empty() and seg() < ate: await get_tree().process_frame
	m.busca.text_submitted.emit(m.busca.text)
	while m.voltas.is_empty() and seg() < ate: await get_tree().process_frame
	await _quadros(20); evento("no mapa: %s, %d traçados" % [m.esc.get("rua", "?"), m.voltas.size()]); m._confirma(); s = await _espera("TelaSala") as TelaSala; await _quadros(6)
	if Rede.sala.pista != "rua": evento("a rua não chegou à sala"); d.avisos.append("a rua não chegou à sala")
	return s
func _depois_da_corrida() -> void:
	if fechou >= etapas: await get_tree().create_timer(1.5 if a.papel == "dono" else 1.0).timeout; fim(); return
	await get_tree().create_timer(1.5).timeout
	if a.papel == "dono":
		var foi := false
		for b in get_tree().current_scene.find_children("*", "Button", true, false): if b.text == "Voltar para a sala" and b.is_visible_in_tree(): b.pressed.emit(); foi = true; break
		if not foi: d.avisos.append("faltou o botão Voltar para a sala"); evento("faltou o botão Voltar para a sala")
	await _na_sala()
func _quadros(n: int) -> void: for i in n: await get_tree().process_frame
func grava() -> void:
	if a.has("diario"): var f := FileAccess.open(a.diario, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func fim() -> void: grava(); Rede.sai(); Jogo.cfg = _guarda; Jogo.salva(); get_tree().quit()
