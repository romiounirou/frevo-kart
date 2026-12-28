extends Node
## Músicas e efeitos (sintetizados por tools/05_sons.py) e a partícula macia usada pelos karts.
const MUSICA := {"recife_antigo": "musica_frevo", "olinda": "musica_frevo", "travessia": "musica_frevo", "pontes": "musica_mangue", "via_mangue": "musica_mangue", "boa_viagem": "musica_ciranda", "menu": "musica_menu"}
var toque := {}
var _c := {}
var _voz: Array[AudioStreamPlayer] = []
var _prox := 0
var _mus: AudioStreamPlayer
var _bola: Texture2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musica", "Efeitos"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_mus = AudioStreamPlayer.new(); _mus.bus = "Musica"; _mus.volume_db = -5.0; add_child(_mus)
	for i in 14:
		var v := AudioStreamPlayer.new(); v.bus = "Efeitos"; add_child(v); _voz.append(v)
	aplica()

func aplica() -> void:
	for q in [["Musica", Jogo.cfg.musica], ["Efeitos", Jogo.cfg.efeitos]]:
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

func no3d(pai: Node, n: String, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = _som(n, true); p.volume_db = db; p.bus = "Efeitos"; p.unit_size = 7.0; p.max_distance = 75.0; p.max_db = 0.0; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	pai.add_child(p); p.play.call_deferred(randf()); return p

func musica(p: String) -> void:
	var s := _som(MUSICA.get(p, "musica_frevo"), true)
	if s == null or (_mus.playing and _mus.stream == s): return
	_mus.stream = s; _mus.pitch_scale = 1.0; _mus.play()
func acelera(f: float) -> void: _mus.pitch_scale = f
func para_tudo() -> void:
	_mus.stop(); _mus.pitch_scale = 1.0
	for v in _voz: v.stop()

func bolinha() -> Texture2D:
	if _bola == null:
		var g := Gradient.new(); g.offsets = [0.0, .35, 1.0]; g.colors = [Color.WHITE, Color(1, 1, 1, .75), Color(1, 1, 1, 0)]
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1.0, .5); t.width = 64; t.height = 64; _bola = t
	return _bola
