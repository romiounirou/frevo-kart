extends Node
## Travadinhas: conta os pipelines que o motor só monta na hora de desenhar. São esses que seguram o quadro na primeira vez que algo aparece na tela;
## os outros ("malha", "superfície") saem durante a carga ou em outro núcleo. O número não depende da placa de vídeo, por isso vale também aqui, sem uma.
## godot --rendering-method mobile --resolution 320x180 --fixed-fps 60 res://testes/engasgos.tscn -- --ver=olinda --movel --toque --q=0 [--seg=40] [--de=15]
const M := {"tela": Performance.PIPELINE_COMPILATIONS_CANVAS, "malha": Performance.PIPELINE_COMPILATIONS_MESH, "superfície": Performance.PIPELINE_COMPILATIONS_SURFACE, "desenho": Performance.PIPELINE_COMPILATIONS_DRAW, "especial": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}
var _v := {}
func _le() -> Dictionary:
	var r := {}
	for k: String in M: var x := int(Performance.get_monitor(M[k])); r[k] = x - int(_v.get(k, 0)); _v[k] = x
	return r
func _txt(d: Dictionary) -> String:
	var l := []; for k: String in d: if d[k] > 0: l.append("%s %d" % [k, d[k]])
	return ", ".join(l) if l.size() else "nada"
var _antes := {}
## O que está na tela agora e não estava no último quadro desenhado: ajuda a saber quem pediu o pipeline.
func _novos(c: Node) -> String:
	var r := []; var ag := {}
	for n: Node in c.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or (n is GPUParticles3D and not n.emitting): continue
		ag[n] = true
		if not _antes.has(n): r.append("%s/%s" % [n.get_parent().name, n.name])
	_antes = ag; return ", ".join(r.slice(0, 6)) + (" e mais %d" % (r.size() - 6) if r.size() > 6 else "")
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null; var A: Dictionary = Jogo.args.duplicate(); Jogo.pista = A.get("ver", "olinda"); Jogo.args = {"auto": "1", "pista": Jogo.pista}; seed(3)
	for k in ["rua", "traco"]: if A.has(k): Jogo.args[k] = A[k]      # com --ver=rua, qual delas
	for k in ["toque", "movel", "sem_preparo"]: if A.has(k): Jogo.args[k] = "1"
	if A.has("movel"): Engine.physics_ticks_per_second = 60
	if A.has("modo"): Jogo.modo = A.modo
	print("renderizador ", RenderingServer.get_current_rendering_method(), ", qualidade ", Jogo.cfg.qualidade); print("ao abrir o jogo: ", _txt(_le())); var t0 := Time.get_ticks_msec()
	Jogo.ir_corrida(); var c = null
	while c == null or c.get("karts") == null or c.karts.size() < 2 or Jogo._tela != null: await get_tree().process_frame; c = get_tree().current_scene
	print("até a rua aparecer (%.1f s): %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _txt(_le())]); _novos(c)
	print("memória de vídeo: texturas %.0f MB, malhas %.0f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0]); c._tc = .05; Jogo.set_process(false); Engine.max_fps = 0      # sem o limite de quadros do celular, que aqui só atrasaria o teste
	var de := int(A.get("de", 15)); var seg := float(A.get("seg", 40)); var soma := {}; var ev := 0; var i := 0; var fim: float = float(c.t) + seg; var t1 := Time.get_ticks_msec()
	while c.t < fim and is_instance_valid(c):
		RenderingServer.render_loop_enabled = i % de == 0; await get_tree().process_frame; i += 1
		if (i - 1) % de != 0: continue
		if i % 600 == 1: print("  … %.0f s de jogo, %.0f s de relógio" % [c.t, (Time.get_ticks_msec() - t1) / 1000.0])
		var d := _le(); var nv := _novos(c); for k in d: soma[k] = soma.get(k, 0) + d[k]
		if d.desenho > 0 or d.tela > 0: ev += 1; print("  %5.1f s: %s   [%s]" % [c.t, _txt(d), nv])
	print("na corrida (%d s de jogo em %.0f s): %s" % [seg, (Time.get_ticks_msec() - t1) / 1000.0, _txt(soma)]); print("ENGASGOS: %d quadros seguraram a corrida para montar %d pipelines" % [ev, int(soma.get("desenho", 0)) + int(soma.get("tela", 0))]); get_tree().quit()
