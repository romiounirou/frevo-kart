extends SceneTree
## Só a porta que o jogo pede ao roteador (scripts/porteiro.gd): conta cada endereço que ela teve e o código de cada um. Quem monta a casa é testes/casas.py --caso endereco.
var p: Porteiro; var vez := 0; var ini := Time.get_ticks_msec(); var tempo := 13.0; var fechou := 0
func _init() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("--tempo="): tempo = float(x.get_slice("=", 1))
	Porteiro.confere = 1500; p = Porteiro.new(24810)
func _process(_d: float) -> bool:
	OS.delay_msec(20); var seg := (Time.get_ticks_msec() - ini) / 1000.0
	if fechou: Porteiro.varre(); return Time.get_ticks_msec() - fechou > 1500
	if p.vez != vez: vez = p.vez; var c := p.como(); print("%s %s %d %s aos %.1f s" % [c[0], c[1] if c[1] != "" else "-", c[2], Porteiro.codigo(c[1], c[2], 7) if c[0] == "abriu" else "-", seg])
	if seg > tempo: p.fecha(); fechou = Time.get_ticks_msec()
	return false
