extends Node
## Todo script do jogo e dos testes abre? Leva uns três segundos e pega o que a importação não mostra: um erro num arquivo que só é lido na hora da corrida.
## godot --headless res://testes/compila.tscn
func _ready() -> void:
	var mal := []
	for p in ["res://scripts", "res://testes"]:
		for f in DirAccess.get_files_at(p): if f.ends_with(".gd") and f != "compila.gd": var s: Resource = load(p.path_join(f)); if s == null or not (s as GDScript).can_instantiate() and not (s as GDScript).is_abstract(): mal.append(f)
	print("SCRIPTS: ", "PASSOU" if mal.is_empty() else "FALHOU em " + ", ".join(mal)); get_tree().quit(mal.size())
