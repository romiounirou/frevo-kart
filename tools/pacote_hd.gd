extends SceneTree
## Junta texturas/hd num pacote à parte (hd.pck), que o jogo carrega se estiver ao lado do executável. Uso: godot --headless --script tools/pacote_hd.gd -- /pasta/hd.pck
func _init() -> void:
	var sai: String = OS.get_cmdline_user_args()[0]; var p := PCKPacker.new(); p.pck_start(sai); var n := 0
	for f in DirAccess.get_files_at("res://texturas/hd"):
		if not f.ends_with(".import"): continue
		var a := "res://texturas/hd/" + f; var c := ConfigFile.new(); c.load(a); p.add_file(a, ProjectSettings.globalize_path(a))
		for k in ["path", "path.s3tc", "path.bptc"]:
			if c.has_section_key("remap", k): var r: String = c.get_value("remap", k); p.add_file(r, ProjectSettings.globalize_path(r)); n += 1
	p.flush(); print("texturas no pacote: ", n); quit()
