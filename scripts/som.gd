extends Node
## Músicas e efeitos (sintetizados por tools/05_sons.py) e a partícula macia usada pelos karts.
const MUSICA := {"recife_antigo": "musica_frevo", "olinda": "musica_frevo", "ladeira_se": "musica_frevo", "travessia": "musica_frevo", "pontes": "musica_mangue", "via_mangue": "musica_mangue", "boa_viagem": "musica_ciranda", "jaqueira": "musica_ciranda", "casa_forte": "musica_frevo", "derby": "musica_mangue", "bairro_novo": "musica_ciranda", "caxanga": "musica_frevo", "agamenon": "musica_mangue", "santo_amaro": "musica_mangue", "rosa_silva": "musica_ciranda", "novo_cais": "musica_mangue", "treze_maio": "musica_ciranda", "ilha": "musica_frevo", "universitaria": "musica_ciranda", "apipucos": "musica_mangue", "teimosa": "musica_ciranda", "retornos": "musica_mangue", "menu": "musica_menu"}
var toque := {}
var _c := {}
var _voz: Array[AudioStreamPlayer] = []
var _prox := 0
var _mus: AudioStreamPlayer
var _bola: Texture2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musica", "Efeitos", "Narra"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_mus = AudioStreamPlayer.new(); _mus.bus = "Musica"; _mus.volume_db = -5.0; add_child(_mus)
	for i in 14:
		var v := AudioStreamPlayer.new(); v.bus = "Efeitos"; add_child(v); _voz.append(v)
	_loc = AudioStreamPlayer.new(); _loc.bus = "Narra"; add_child(_loc)
	aplica()

func aplica() -> void:
	for q in [["Musica", Jogo.cfg.musica], ["Efeitos", Jogo.cfg.efeitos], ["Narra", Jogo.cfg.get("narracao", .9)]]:
		var i := AudioServer.get_bus_index(q[0]); var v := float(q[1])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, .001))); AudioServer.set_bus_mute(i, v < .01)

func _som(n: String, laco := false) -> AudioStream:
	if not _c.has(n):
		var a := "res://sons/%s.ogg" % n
		_c[n] = load(a) if ResourceLoader.exists(a) else null
		if laco and _c[n] is AudioStreamOggVorbis: _c[n].loop = true
	return _c[n]

func toca(n: String, tom := 1.0, db := 0.0) -> void:
	var s := _som(n)
	if s == null: return
	var v := _voz[_prox]; _prox = (_prox + 1) % _voz.size()
	v.stream = s; v.pitch_scale = tom; v.volume_db = db; v.play()

## As frases prontas da sala na voz de cada piloto: três vozes gravadas (tools/09_narracao.py), e cada piloto com a sua altura.
const VOZES := {"passista": ["dora", 1.0], "amandinha": ["dora", 1.12], "mel": ["dora", 1.36], "cangaceira": ["dora", .92], "capivara": ["dora", .84], "passinho": ["alex", 1.08], "governo": ["alex", .96], "galo": ["alex", 1.32], "caranguejo": ["alex", 1.24], "quackbo": ["alex", .87], "maestro": ["santa", 1.0], "caboclo": ["santa", .94], "papangu": ["santa", 1.12], "tubarao": ["santa", .84], "sahur": ["santa", .90], "boneco": ["santa", .79], "ursa": ["santa", .73], "boi": ["santa", .70]}
func fala(piloto: String, i: int, db := 0.0) -> void: var v: Array = VOZES.get(piloto, VOZES.passista); toca("falas/%s_%d" % [v[0], i], v[1], db)

func no3d(pai: Node, n: String, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = _som(n, true); p.volume_db = db; p.bus = "Efeitos"; p.unit_size = 7.0; p.max_distance = 75.0; p.max_db = 0.0; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	pai.add_child(p); p.play.call_deferred(randf()); return p

## Narração (voz da ElevenLabs com sotaque do Recife, tools/09_narracao.py). peso 0: comentário, só depois de um tempo de silêncio; 1: momento importante, também no silêncio; 2: corta os comentários; 3: corta qualquer fala (a contagem da largada, o piloto que apareceu na tela).
## Com espera, a fala recusada entra assim que a outra termina, se for em até quatro segundos.
var _loc: AudioStreamPlayer
var _falas := {}; var _dita := {}; var _livre := 0.0; var _peso := 0; var _fila := ""; var _fila_ate := 0.0; var _some: Tween
func narra(n: String, peso := 0, espera := false) -> bool:
	if float(Jogo.cfg.get("narracao", .9)) < .01: return false
	var ag := Time.get_ticks_msec() * .001
	if _loc.playing and peso < 3 and (peso <= _peso or peso < 2):
		if espera: _fila = n; _fila_ate = ag + 4.0
		return false
	if peso == 0 and (ag < _livre or ag - float(_dita.get(n, -99.0)) < 22.0): return false
	if not _falas.has(n):
		var l := []; if ResourceLoader.exists("res://sons/narra/%s.ogg" % n): l.append("res://sons/narra/%s.ogg" % n)
		var i := 1
		while ResourceLoader.exists("res://sons/narra/%s_%d.ogg" % [n, i]): l.append("res://sons/narra/%s_%d.ogg" % [n, i]); i += 1
		_falas[n] = l
	var o: Array = _falas[n]
	if o.is_empty(): return false
	var a: String = o.pick_random(); if o.size() > 1 and a == _dita.get(n + "?", ""): a = o[(o.find(a) + 1) % o.size()]
	if _some: _some.kill(); _some = null; _loc.volume_db = 0.0
	_fila = ""; _dita[n] = ag; _dita[n + "?"] = a; _loc.stream = load(a); _loc.play(); _peso = peso; _livre = ag + _loc.stream.get_length() + 4.5; return true
func _process(d: float) -> void:      # a música abaixa enquanto a voz fala
	if _fila != "" and not _loc.playing: var n := _fila; _fila = ""; if Time.get_ticks_msec() * .001 < _fila_ate: narra(n, 1)
	var alvo := -12.0 if _loc.playing else -5.0; _mus.volume_db = lerpf(_mus.volume_db, alvo, 1.0 - exp(-(9.0 if _loc.playing else 2.5) * d))
func cala() -> void: _fila = ""; _loc.stop()
## Quem pula a apresentação ou troca de piloto não ouve a fala cortada no meio da palavra: ela some em um quinto de segundo. Com menos de um instante faltando, termina sozinha.
func afasta(falta := 1.0) -> void:
	_fila = ""; if falta < .05 or not _loc.playing or _some: return
	_some = create_tween(); _some.tween_property(_loc, "volume_db", -40.0, .2); _some.tween_callback(func(): _loc.stop(); _loc.volume_db = 0.0; _some = null)
func musica(p: String) -> void:
	var s := _som(MUSICA.get(p, "musica_frevo"), true)
	if s == null or (_mus.playing and _mus.stream == s): return
	_mus.stream = s; _mus.pitch_scale = 1.0; _mus.play()
func acelera(f: float) -> void: _mus.pitch_scale = f
func para_tudo() -> void:
	_mus.stop(); _mus.pitch_scale = 1.0
	for v in _voz: v.stop()
	cala()

func bolinha() -> Texture2D:
	if _bola == null:
		var g := Gradient.new(); g.offsets = [0.0, .35, 1.0]; g.colors = [Color.WHITE, Color(1, 1, 1, .75), Color(1, 1, 1, 0)]
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1.0, .5); t.width = 64; t.height = 64; _bola = t
	return _bola
