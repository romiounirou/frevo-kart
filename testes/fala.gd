extends Node
## A narração: toda fala que o jogo pede existe, a contagem da largada sai inteira, a fala importante espera a vez em vez de sumir, e passar depressa pelos pilotos não vira uma fila de nomes.
const FALAS := ["titulo", "tres", "dois", "um", "vai", "largada_turbo", "afogou", "acertou", "levou", "eliminado", "boneco", "galo", "toro", "melamela", "tubarao", "pirangueiro", "pirueta", "passinho", "gazeou", "ultima", "foto", "reta_final", "esquentou", "por_do_sol", "lider", "virada", "perdeu", "tapete", "escudo", "liberou", "piloto_novo", "combo", "derrapou", "copa", "duelo", "trancado", "venceu", "podio", "perdeu_fim", "recorde", "grudados", "rival"]
var ruim := []
func _certo(b: bool, s: String) -> void:
	print("  certo   " if b else "  FALHOU  ", s)
	if not b: ruim.append(s)
func _ate(f: Callable, seg: float) -> bool:      # a fala toca no relógio de verdade, mesmo com o jogo acelerado
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < seg * 1000.0: await get_tree().process_frame
	return f.call()
func _ha(n: String) -> bool: return ResourceLoader.exists("res://sons/narra/%s.ogg" % n) or ResourceLoader.exists("res://sons/narra/%s_1.ogg" % n)
func _disse(n: String) -> bool: return Som._dita.has(n)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await get_tree().process_frame; reparent(get_tree().root); get_tree().current_scene = null; var guarda := Jogo.cfg.duplicate(true); Jogo.cfg.narracao = .9; Som.aplica()
	_existem(); await _filas(); await _menu(); await _largada()
	Jogo.cfg = guarda; print("FALA: ", "PASSOU" if ruim.is_empty() else "FALHOU"); get_tree().quit(0 if ruim.is_empty() else 1)
func _existem() -> void:
	var q := FALAS.duplicate(); for p: String in Jogo.PISTAS: q.append("pista_" + p)
	for p: String in Jogo.PILOTOS: q.append("piloto_" + p)
	var falta := q.filter(func(n): return not _ha(n)); _certo(falta.is_empty(), "%d falas têm som %s" % [q.size(), falta])
	var mudo := []; for v in ["dora", "alex", "santa"]: for i in 8: if not ResourceLoader.exists("res://sons/falas/%s_%d.ogg" % [v, i]): mudo.append("%s_%d" % [v, i])
	_certo(mudo.is_empty(), "as 24 frases rápidas têm som %s" % [mudo])
	if OS.has_feature("editor"):      # nenhuma fala pedida no código ficou fora da lista de cima
		var r := RegEx.create_from_string("narra\\(\"([a-z_]+)\"[,)]"); var fora := []
		for a in DirAccess.get_files_at("res://scripts"):
			if a.ends_with(".gd"): for m in r.search_all(FileAccess.get_file_as_string("res://scripts/" + a)): if not m.get_string(1) in FALAS and not m.get_string(1) in fora: fora.append(m.get_string(1))
		_certo(fora.is_empty(), "a lista do teste acompanha o código %s" % [fora])
func _filas() -> void:
	Som.cala(); _certo(Som.narra("tres", 3) and Som.narra("dois", 3) and Som.narra("um", 3), "cada número entra mesmo com o anterior ainda soando"); _certo(not Som.narra("levou", 1) and not Som.narra("ultima", 2), "nada corta a contagem")
	Som._dita.clear(); Som.narra("vai", 3); _certo(not Som.narra("largada_turbo", 1, true) and not _disse("largada_turbo"), "a largada turbo não atropela o grito da largada"); _certo(await _ate(func(): return _disse("largada_turbo"), 4.0), "e é dita logo depois dele")
	Som.cala(); Som._dita.clear(); Som.narra("foto", 2); Som.narra("venceu", 1, true); _certo(await _ate(func(): return _disse("venceu"), 5.0), "a vitória é anunciada depois de uma chegada apertada")
	Som.cala(); Som._dita.clear(); Som.narra("foto", 2); Som.narra("venceu", 1); await _ate(func(): return not Som._loc.playing, 5.0); await get_tree().process_frame; _certo(not _disse("venceu"), "sem pedir espera, a fala recusada não volta")
	Som.narra("pista_olinda", 2); Som.afasta(); _certo(await _ate(func(): return not Som._loc.playing, 2.0) and Som._loc.volume_db == 0.0, "a apresentação some aos poucos e o volume volta ao normal")
	Som.narra("pista_olinda", 2); Som.afasta(); await get_tree().process_frame; await get_tree().process_frame; Som.narra("tres", 3); _certo(Som._loc.playing and Som._loc.volume_db == 0.0, "a fala que entra no meio do sumiço entra inteira"); for i in 20: await get_tree().process_frame
	_certo(Som._loc.volume_db == 0.0 and String(Som._loc.stream.resource_path).contains("tres"), "e o sumiço antigo não a apaga"); Som.cala()
func _cena(n: String) -> bool: return await _ate(func(): var c := get_tree().current_scene; return c != null and c.scene_file_path == "res://cenas/%s.tscn" % n, 90.0)
func _menu() -> void:
	Jogo.piloto = "passista"; get_tree().change_scene_to_file("res://cenas/menu.tscn"); await _cena("menu"); for i in 20: await get_tree().process_frame
	Som.cala(); Som._dita.clear(); var m := get_tree().current_scene; Jogo.modo = "rapida"; m.pilotos(); for id in ["ursa", "galo", "mel", "sahur"]: m._mostra(id); for i in 3: await get_tree().process_frame
	await _ate(func(): return _disse("piloto_sahur"), 3.0); var d: Array = Som._dita.keys().filter(func(n): return String(n).begins_with("piloto_") and not String(n).ends_with("?")); _certo(d == ["piloto_sahur"], "passando depressa, só o piloto em que a escolha parou é apresentado %s" % [d])
func _largada() -> void:
	Som.cala(); Som._dita.clear(); Jogo.pista = "recife_antigo"; Jogo.hora = ""; Jogo.dois = false; Jogo.ir_corrida(); _certo(await _cena("corrida"), "a corrida abre"); var c := get_tree().current_scene
	await _ate(func(): return c.estado == "corrida", 60.0); await get_tree().process_frame; var n := ["tres", "dois", "um", "vai"]; _certo(n.all(_disse), "a contagem sai inteira %s" % [n.filter(func(x): return not _disse(x))])
	_certo(_disse("pista_recife_antigo"), "a pista é apresentada antes da largada"); _certo(range(3).all(func(i): return Som._dita.get(n[i], 9e9) <= Som._dita.get(n[i + 1], -1.0)), "na ordem certa")
