extends Node
## Entra na cidade aberta pela porta de verdade: menu, escolha do lugar, tela de carga, passeio, mapa, pausa e volta ao menu. Três vezes, com um bairro feito à mão no meio.
## Confere se a tela de carga some, se a cidade certa abre, e se nada se acumula na memória de uma vez para a outra. Um erro de script, em qualquer linha de execução, também reprova.
class Ouvido extends Logger:
	var erros := []
	func _log_error(_f: String, arquivo: String, linha: int, codigo: String, _r: String, _e: bool, tipo: int, _b: Array[ScriptBacktrace]) -> void: if tipo == Logger.ERROR_TYPE_SCRIPT: erros.append("%s:%d %s" % [arquivo, linha, codigo])
var ouvido := Ouvido.new(); var falhou := 0
func ok(b: bool, q: String) -> void: print(("  ok     " if b else "  FALHOU ") + q); if not b: falhou += 1
func q(n := 1) -> void: for i in n: await get_tree().process_frame
## Espera a carga acabar. Devolve a cena aberta.
func aberta(lim := 240.0) -> Node:
	var t := Time.get_ticks_msec(); await q(3)
	while (Jogo._tela != null or get_tree().current_scene == null) and Time.get_ticks_msec() - t < lim * 1000.0: await q()
	await q(4); ok(Jogo._tela == null, "a tela de carga saiu, %.1f s" % ((Time.get_ticks_msec() - t) * .001)); return get_tree().current_scene
## A vitrine do menu traz os pilotos aos poucos: só com todos lá a conta da memória é a mesma em todas as voltas.
func _elenco(m: Node) -> void:
	var t := Time.get_ticks_msec(); while m._karts.size() < Jogo.PILOTOS.size() and Time.get_ticks_msec() - t < 60000: await q()
	ok(m._karts.size() >= Jogo.PILOTOS.size(), "o elenco inteiro na vitrine (%d)" % m._karts.size()); await q(20)
## Quantos nós há em cada ramo, para achar quem ficou: --lista
func _conta(n: Node, fundo := 0) -> String:
	var s := ""; for f in n.get_children(true): var k := _quantos(f); s += "%s=%d%s " % [f.name, k, " (" + _conta(f, fundo + 1) + ")" if fundo < 2 and k > 6 else ""]
	return s
func _quantos(n: Node) -> int:
	var s := 1; for f in n.get_children(true): s += _quantos(f)
	return s
var lista := false
func _ready() -> void:
	OS.add_logger(ouvido); lista = Jogo.args.has("lista")
	await q(); get_tree().current_scene = null; Jogo.modo = "livre"; var nos := []; var mem := []; var orf := []
	var voltas: Array = ["cidade", "treze_maio", "cidade", "cidade"]; for i in int(Jogo.args.get("mais", "0")): voltas.append("cidade")      # --mais=6: mais seis idas, para ver se algo cresce devagar
	for volta: String in voltas:
		Jogo.ir_menu(); var m: Node = await aberta(); ok(m != null and m.has_method("bairros"), "menu aberto"); await _elenco(m)
		nos.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))); mem.append(int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)); orf.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
		if lista: print("  ", _conta(get_tree().root))
		Jogo.modo = "livre"; m.bairros(); await q(10)
		if volta == "cidade":
			m.saida(); var s: TelaSaida = null; var t := Time.get_ticks_msec()
			while s == null or s.lista.is_empty() or s.ponto == Vector2.INF:
				await q(); for k in m._pag.get_children(): if k is TelaSaida: s = k
				if Time.get_ticks_msec() - t > 20000: break
			ok(s != null and s.ponto != Vector2.INF, "a escolha do lugar abre"); await q(20); Jogo.lugar = s.ponto; s.sai.emit()
		else: Jogo.hora = ""; Jogo.pista = volta; Jogo.ir_corrida()
		var c: Node = await aberta(); ok(c != null and c.get("pista") != null and c.pista.id == volta and c.pista.mundo != null, "abriu " + volta); await q(200)
		if c.get("karts") == null or c.karts.is_empty(): break
		ok(c.eu.global_position.is_finite() and absf(c.eu.global_position.y - c.pista.mundo.solo(c.eu.global_position.x, c.eu.global_position.z)) < 3.0, "o kart está na rua")
		c.hud._abre_mapa(); await q(20); ok(get_tree().paused, "o mapa para o passeio"); if c.hud.get("_mapao") != null: c.hud._mapao.fechou.emit()
		await q(20); get_tree().paused = false; await q(30)
	Jogo.ir_menu(); await _elenco(await aberta()); nos.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))); mem.append(int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)); orf.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("  nós no menu, a cada volta: ", nos, "; memória (MB): ", mem, "; nós soltos: ", orf)
	ok(absi(nos[-1] - nos[-2]) <= 12, "a segunda volta pela cidade não deixa nós para trás"); ok(orf[-1] <= orf[-2] + 2, "nem nós soltos"); ok(mem[-1] <= mem[-2] + 12, "nem memória")
	ok(ouvido.erros.is_empty(), "nenhum erro de script" if ouvido.erros.is_empty() else "%d erros de script: %s" % [ouvido.erros.size(), ouvido.erros.slice(0, 3)])
	print("PORTA DA CIDADE: ", "PASSOU" if falhou == 0 else "FALHOU (%d)" % falhou); Jogo.sai()
