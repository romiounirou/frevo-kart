extends Node
## Conquistas: a lista, a contagem, o aviso na tela, a tela do menu e o que cada loja receberia (com componentes de mentira, no lugar das lojas).
class Falsa extends RefCounted:
	var loja := ""; var log := []; var dentro := false
	func _init(l: String) -> void: loja = l
	func authenticate() -> void: log.append("authenticate")
	func is_authenticated() -> bool: return dentro
	func award_achievement(d: Dictionary) -> int: log.append(["award", d.name, d.progress]); return 0
	func initialize() -> void: log.append("initialize")
	func signIn() -> void: log.append("signIn")
	func unlockAchievement(i: String) -> void: log.append(["unlock", i])
	func setAchievementSteps(i: String, n: int) -> void: log.append(["steps", i, n])
	func steamInit() -> Dictionary: log.append("init"); return {}
	func setAchievement(i: String) -> bool: log.append(["set", i]); return true
	func indicateAchievementProgress(i: String, n: int, t: int) -> bool: log.append(["parte", i, n, t]); return true
	func storeStats() -> bool: log.append("store"); return true
	func run_callbacks() -> void: pass
var ruins := 0
func ok(n: String, v: bool, x := "") -> void: print(("ok     " if v else "FALHOU ") + n + ("  " + x if x != "" else "")); ruins += 0 if v else 1
func _ready() -> void: _vai.call_deferred()
func _vai() -> void:
	var guarda: Dictionary = Jogo.cfg.duplicate(true); Jogo.cfg.conquistas = {}; Jogo.cfg.tudo = false; var L := Conquistas.LISTA
	var fonte := ""; for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): fonte += FileAccess.get_file_as_string("res://scripts/" + f)
	var orfas := []
	for id in L: var ct: String = L[id][2]; if not ('soma("%s"' % ct in fonte or 'marca("%s"' % ct in fonte or 'coleciona("%s"' % ct in fonte or ct.begins_with("sombrinhas_")): orfas.append(id)
	if fonte == "": orfas = []      # no jogo empacotado o código vai compilado e não há o que ler; esta conferência é da versão de desenvolvimento
	ok("toda conquista é contada em algum lugar do jogo", orfas.is_empty(), str(orfas)); ok("nomes diferentes", L.values().map(func(q): return q[0]).reduce(func(a, n): a[n] = 1; return a, {}).size() == L.size())
	ok("circuitos e pilotos batem com o jogo", L.cidade[3] == Jogo.PISTAS.size() and L.pilotos[3] == Jogo.PILOTOS.size() and L.estrelas[3] == Carreira.maximo(), "%d %d %d" % [Jogo.PISTAS.size(), Jogo.PILOTOS.size(), Carreira.maximo()])
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/conquistas_lojas.json")); for l in ["game_center", "play_games", "steam"]: ok("códigos de " + l, L.keys().all(func(i): return j[l].has(i)) and j[l].size() == L.size())
	# sem loja nenhuma
	Lojas.falsa = null; Lojas.inicia(); ok("sem loja o jogo segue", Lojas.loja() == ""); Conquistas.soma("vitorias"); ok("conta e libera", Conquistas.feita("primeira_vitoria") and not Conquistas.feita("dez_vitorias") and is_equal_approx(Conquistas.progresso("dez_vitorias"), .1))
	await get_tree().process_frame; ok("aviso na tela", Jogo._placa_c != null); Conquistas.coleciona("pistas", "olinda"); Conquistas.coleciona("pistas", "olinda"); ok("circuito repetido conta uma vez", Conquistas.conta("pistas") == 1); Conquistas.marca("combo", 3); Conquistas.marca("combo", 2); ok("marca não desce", Conquistas.conta("combo") == 3)
	# salvo e lido de volta, como faz o jogo
	var volta: Dictionary = JSON.parse_string(JSON.stringify(Jogo.cfg.conquistas)); Jogo.cfg.conquistas = volta; ok("sobrevive ao arquivo", Conquistas.feita("primeira_vitoria") and Conquistas.conta("vitorias") == 1)
	# Steam
	var s := Falsa.new("steam"); Lojas.falsa = s; Lojas.inicia(); ok("steam recebe o que já foi feito", ["set", "PRIMEIRA_VITORIA"] in s.log and "store" in s.log); s.log.clear(); Conquistas.soma("largadas"); ok("steam na hora", ["set", "LARGADA_TURBO"] in s.log)
	s.log.clear(); for i in 8: Conquistas.soma("vitorias")
	ok("steam avisa por quartos", s.log.filter(func(q): return q is Array and q[0] == "parte" and q[1] == "DEZ_VITORIAS").size() == 3, str(s.log)); Conquistas.soma("vitorias"); ok("steam fecha a longa", ["set", "DEZ_VITORIAS"] in s.log)
	# Game Center: só manda depois de entrar
	var g := Falsa.new("game_center"); Lojas.falsa = g; Lojas.inicia(); Lojas.passo(); ok("game center espera a entrada", g.log == ["authenticate"], str(g.log)); g.dentro = true; Lojas.passo(); ok("game center recebe a fila", ["award", "frevokart.primeira_vitoria", 100.0] in g.log); g.log.clear(); Conquistas.marca("combo", 4); ok("game center recebe a porcentagem", ["award", "frevokart.combo", 80.0] in g.log, str(g.log))
	# Play Games: sem código não manda nada; com código, manda
	var p := Falsa.new("play_games"); Lojas.falsa = p; Lojas.inicia(); ok("play games sem código fica quieto", p.log == ["initialize", "signIn"], str(p.log)); Lojas._cod = {"play_games": {"copa": "CgkA", "quatro_copas": "CgkB", "especiais": "CgkC"}}; Conquistas.coleciona("copas", "0"); Conquistas.soma("especiais", 7); ok("play games recebe", ["unlock", "CgkA"] in p.log and ["steps", "CgkC", 7] in p.log and not ["unlock", "CgkB"] in p.log, str(p.log))
	# modo secreto não dá conquista de graça
	Jogo.cfg.tudo = true; Conquistas.carreira(); ok("modo secreto não libera pilotos", not Conquistas.feita("pilotos")); Jogo.cfg.tudo = false
	Lojas.falsa = null; Lojas.inicia()
	var t := TelaConquistas.new(); add_child(t); await get_tree().process_frame; t._vai(1); ok("tela com três páginas", t.pag == 1 and t._paginas() == 3); t.queue_free()
	Jogo.cfg = guarda; Jogo.salva(); print("CONQUISTAS: ", "PASSOU" if ruins == 0 else "FALHOU"); get_tree().quit(0 if ruins == 0 else 1)
