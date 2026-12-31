extends Node
## Uma pessoa que não desiste: entra na sala, confirma, corre, volta para a sala e corre de novo; se cai, bate outra vez; se a sala fica com ela, ela larga.
## Uma vez por segundo conta como vê o mundo. Quem abre várias, derruba tudo à volta delas e confere se continuam juntas é testes/maratona.py.
## Com --varia, os modos, os pilotos e as frases mudam a cada corrida. Ordens chegam pelo arquivo <codigo_em>.<nome>: "sai 4" (vai embora pelo menu e bate de novo dali a 4 s), "acesso todos", "congela 9" (o jogo trava, e a parte da rede não) e "pausa 9" (outro aplicativo na frente: o mesmo, mas o sistema avisa antes e depois, como no celular).
## Com --carga, a rua demora como num celular lento: às vezes aparece até nove segundos depois, às vezes o jogo ainda para enquanto ela monta.
## -- --papel=dono|convidado --servico=… --codigo_em=arquivo --quem=mel --nome=Ana --metros=250 [--volta] [--varia] [--carga]
var a := {}; var c: Node; var _t := 0.0; var _pronto := 0.0; var _parado := 0.0; var _bate := 0.0; var _cod := ""; var _T := ""; var _ntab := -1; var _ini := Time.get_ticks_msec(); var _agora := ""; var _frase := 3.0; var _fez := {}; var _ate := 0.0      # _ate: quando a rua desta corrida pode aparecer
func _seg() -> float: return (Time.get_ticks_msec() - _ini) * .001
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; a = Jogo.args.duplicate(); Jogo.args.clear(); Jogo.args["auto"] = "conta"; Jogo.args["endereco_em"] = "http://127.0.0.1:9/nada"; if a.has("movel"): Jogo.args["movel"] = "1"
	Engine.max_fps = int(a.get("quadros", "60")); Engine.max_physics_steps_per_frame = 8; get_tree().current_scene = null; reparent.call_deferred(get_tree().root)
	Jogo.cfg.tudo = true; Jogo.cfg.viu_abertura = true; Jogo.cfg.servico = a.get("servico", ""); Jogo.cfg.servico_visto = ""; Jogo.cfg.sala_acesso = "codigo"; Jogo.cfg.apelido = a.get("nome", ""); Jogo.cfg.qualidade = 0
	Jogo.piloto = a.get("quem", "passista"); Jogo.modo = "rapida"; Jogo.pista = a.get("corre", "santo_amaro"); Jogo.classe = 2
	Rede.caiu.connect(func(m: String): diz("caiu: " + m); _bate = 1.5); Rede.virou.connect(func(m: String): diz("virou: %s%s" % [m, " [cuido da sala, era %d]" % Rede.era if Rede.dono() else ""])); Rede.entrou.connect(func(): diz("entrei"))
	await get_tree().process_frame; await get_tree().process_frame
	if a.has("volta"): diz("voltando" if Rede.retorna() else "não havia para onde voltar")
	elif a.papel == "dono": diz("abri" if Rede.abre() else "não abri: " + Rede.ultimo)
func _demora() -> void:
	if not a.has("carga"): return
	var x := randf(); _ate = _seg() + (randf_range(2.0, 9.0) if x < .45 else 0.0); if x < .75: return
	var q := randf_range(1.0, 5.0); diz("a rua trava %.1f s" % q); OS.delay_msec(int(q * 1000.0))
func diz(x: String) -> void: print("%.1f %s" % [(Time.get_ticks_msec() - _ini) * .001, x])
func _process(d: float) -> void:
	var r := Rede.corrida
	if r and is_instance_valid(r.c) and r.c != c: c = r.c; c.total = float(a.get("metros", "250")); _demora(); if a.has("varia"): c.vez_elim = 2.2; c.dura = 14.0
	if r and not r._avisou and is_instance_valid(r.c): r._quadros = -9999 if _seg() < _ate else maxi(r._quadros, 0)
	if r and is_instance_valid(r.c) and r.T.size() and _ntab != Rede.numero: _ntab = Rede.numero; _T = "|".join(r.T.map(func(q): return "%s %.3f" % [q[5], q[1]])).md5_text().left(8)
	_vive(d); _ordens(); if a.has("varia"): _varia(d)
	_t -= d; if _t > 0.0: return
	_t = 1.0; var g := Rede.gente
	print("#" + JSON.stringify({"sala": Rede.sala.get("id", ""), "cod": Rede.sala.get("codigo", ""), "era": Rede.era, "dono": Rede.dono(), "eu": Rede.eu(), "de": Rede.nome_de(1) if g.has(1) else "", "fase": Rede.fase_atual(), "fala": Rede.dono() or Rede._dentro, "n": Rede.numero, "aqui": g.keys().filter(func(q): return not g[q].longe).map(func(q): return g[q].nome), "longe": g.keys().filter(func(q): return g[q].longe).map(func(q): return g[q].nome),
		"correndo": Rede.correndo(), "tj": snappedf(r.tj, .1) if r and is_finite(r.tj) else -1.0, "T": [Rede.numero, _T] if _ntab == Rede.numero else [], "resgate": Rede.resgate != null, "ja": Rede._ja, "mudo": Rede._mudo, "ruas": Rede._carregou.keys().filter(func(q): return g.has(q)).map(func(q): return g[q].nome) if Rede.dono() else [], "maquina": r != null and is_instance_valid(r.c) and r.c.eu.remoto, "mem": OS.get_static_memory_usage() >> 20, "nos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "obj": Performance.get_monitor(Performance.OBJECT_COUNT), "faz": _agora}))
## O que gente de verdade faz enquanto joga: fala, troca de piloto, pede pista, sai pelo menu, muda quem pode entrar.
func _varia(d: float) -> void:
	_frase -= d; if _frase < 0.0 and Rede.ativa(): _frase = randf_range(1.5, 9.0); Rede.fala(randi() % Rede.FALAS.size())
	if Rede.ativa() and Rede._dentro and Rede.sala.fase == "sala" and not _fez.has(Rede.numero):
		_fez[Rede.numero] = 1; if randf() < .3: Rede.muda_eu({"piloto": Jogo.PILOTOS.keys().pick_random()})
		if randf() < .3: Rede.muda_eu({"pede": ["santo_amaro", "jaqueira", ""].pick_random()})
func _ordens() -> void:
	var arq: String = a.codigo_em + "." + a.nome; if not FileAccess.file_exists(arq): return
	var o := FileAccess.get_file_as_string(arq).split(" "); DirAccess.remove_absolute(arq); diz("ordem: " + " ".join(o)); if o[0] == "congela": OS.delay_msec(int(float(o[1]) * 1000.0)); diz("descongelou")
	if o[0] == "pausa": get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); OS.delay_msec(int(float(o[1]) * 1000.0)); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED); diz("voltou à tela")
	if not Rede.ativa(): return
	if o[0] == "sai":
		if Rede.corrida and is_instance_valid(Rede.corrida.c): Rede.corrida.c.hud._larga_sala()
		else: Rede.sai()
		_bate = float(o[1])
	elif o[0] == "acesso" and Rede.dono(): Rede.muda_acesso(o[1])
func _modo() -> void:
	var m: String = ["rapida", "rapida", "rapida", "eliminacao", "batalha", "moedas", "copa"].pick_random(); if m == "copa" and Rede.publica(): m = "rapida"
	Rede.ajusta({"modo": m, "pista": ["santo_amaro", "jaqueira"].pick_random(), "copa": 0, "classe": randi_range(1, 3)}); diz("modo " + m)
func _vive(d: float) -> void:
	if not Rede.ativa():
		_agora = "fora"; _bate -= d; if _bate > 0.0: return
		_bate = 2.0; if not FileAccess.file_exists(a.codigo_em): return
		var x := FileAccess.get_file_as_string(a.codigo_em); if x.length() == 5: diz("bato em " + x); Rede.entra_codigo(x)
		return
	if Rede.fase_atual() == "entrando": _agora = "entrando"; return
	if Rede.dono() and Rede.sala.codigo != _cod and Rede.sala.codigo != "": _cod = Rede.sala.codigo; diz("código " + _cod); var f := FileAccess.open(a.codigo_em + a.nome, FileAccess.WRITE); f.store_string(_cod); f.close(); DirAccess.rename_absolute(a.codigo_em + a.nome, a.codigo_em)
	var r := Rede.corrida
	if r and is_instance_valid(r.c) and r.T.size():      # viu o placar
		_agora = "placar"; _pronto += d
		if Rede.dono() and _pronto > 2.0: _pronto = 0.0; var et: bool = Rede.sala.modo == "copa" and Jogo.copa_etapa < 1; diz("etapa seguinte" if et else "de volta à sala"); Rede.leva("etapa" if et else "sala")
		return
	if Rede.correndo(): _agora = "corrida"; _pronto = 0.0; return
	if Rede.sala.fase == "corrida": _agora = "espera a próxima"; return
	_agora = "sala"; _pronto += d
	if not Rede.dono():
		if Rede._dentro and not Rede.gente[Rede.eu()].pronto and _pronto > .6: _pronto = 0.0; Rede.muda_eu({"pronto": true})
	elif Rede._aqui().size() > 0 and Rede.todos_prontos() and _pronto > 1.5:
		_pronto = 0.0; if a.has("varia"): _modo()
		diz("larga a corrida %d com %d pessoas" % [Rede.numero + 1, 1 + Rede._aqui().size()]); Rede.comeca()
