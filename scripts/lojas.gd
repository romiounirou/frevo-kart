class_name Lojas
## Ponte entre as conquistas do jogo e a loja em que ele foi instalado. O jogo não depende de nenhuma: se o componente da loja não estiver no pacote, nada acontece aqui.
## Os códigos de cada loja ficam em dados/conquistas_lojas.json; como ligar cada uma está em docs/lojas.md.
## Contratos usados (conferidos na documentação de cada componente):
##   Game Center  singleton "GameCenter" (godot-ios-plugins): authenticate(), is_authenticated(), award_achievement({name, progress, show_completion_banner}), show_game_center({view})
##   Play Games   singleton "GodotPlayGameServices" (godot-play-game-services 3): initialize(), signIn(), unlockAchievement(id), setAchievementSteps(id, n), showAchievements()
##   Steam        singleton "Steam" (GodotSteam 4): steamInit(), setAchievement(id), indicateAchievementProgress(id, n, total), storeStats(), run_callbacks()
static var _loja := ""; static var _s: Object; static var _cod := {}; static var _fila := []; static var _pronta := false
static var falsa: Object      # os testes põem aqui um componente de mentira
static func inicia() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://dados/conquistas_lojas.json")); _cod = j if j is Dictionary else {}; _loja = ""; _s = null; _fila = []; _pronta = false
	for l in [["game_center", "GameCenter"], ["play_games", "GodotPlayGameServices"], ["steam", "Steam"]]:
		if falsa != null and falsa.get("loja") == l[0]: _loja = l[0]; _s = falsa; break
		if falsa == null and Engine.has_singleton(l[1]): _loja = l[0]; _s = Engine.get_singleton(l[1]); break
	match _loja:
		"game_center": _chama("authenticate")
		"play_games": _chama("initialize"); _chama("signIn"); _pronta = true
		"steam": _chama("steamInit"); _pronta = true
	reenvia()
static func loja() -> String: return _loja
static func nome() -> String: return {"game_center": "Game Center", "play_games": "Play Games", "steam": "Steam"}.get(_loja, "")
static func codigo(id: String) -> String: var c = _cod.get(_loja, {}); return str(c.get(id, "")) if c is Dictionary else ""
## chamado de tempos em tempos: a entrada no Game Center demora, e o Steam pede para ser ouvido
static func passo() -> void:
	if _s == null: return
	if _loja == "steam": _chama("run_callbacks")
	if _loja == "game_center" and not _pronta and _tem("is_authenticated") and _s.call("is_authenticated"): _pronta = true
	if _pronta and _fila.size(): var f := _fila; _fila = []; for q in f: _envia(q[0], q[1], q[2])
static func conquista(id: String) -> void: _manda(id, 1, 1)
static func progresso(id: String, n: int, total: int) -> void: _manda(id, n, total)
## o que foi feito antes de a loja existir, ou sem internet, é mandado de novo ao abrir o jogo
static func reenvia() -> void:
	if _s == null: return
	for id: String in Conquistas.est().feitas: if Conquistas.LISTA.has(id): conquista(id)
static func mostra() -> bool:
	match _loja:
		"game_center": _chama("show_game_center", [{"view": "achievements"}]); return true
		"play_games": _chama("showAchievements"); return true
	return false
static func _manda(id: String, n: int, total: int) -> void:
	if _s == null or codigo(id) == "": return
	if _pronta: _envia(id, n, total)
	else: _fila = _fila.filter(func(q): return q[0] != id); _fila.append([id, n, total])
static func _envia(id: String, n: int, total: int) -> void:
	var cod := codigo(id); var fim := n >= total
	match _loja:
		"game_center": _chama("award_achievement", [{"name": cod, "progress": 100.0 * n / total, "show_completion_banner": false}])
		"play_games":
			if fim and int(Conquistas.LISTA[id][3]) < 5: _chama("unlockAchievement", [cod])
			else: _chama("setAchievementSteps", [cod, int(Conquistas.LISTA[id][3]) if fim else n])
		"steam":
			if fim: _chama("setAchievement", [cod]); _chama("storeStats")
			elif n * 4 / total != (n - 1) * 4 / total: _chama("indicateAchievementProgress", [cod, n, total])      # só a cada quarto do caminho, para não encher a tela
static func _tem(m: String) -> bool: return _s != null and _s.has_method(m)
static func _chama(m: String, a := []) -> void:
	if _s != null and (falsa == null or _tem(m)): _s.callv(m, a)
