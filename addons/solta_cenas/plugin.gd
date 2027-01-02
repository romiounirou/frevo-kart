@tool
extends EditorPlugin
## Liga o ajudante da exportação (solta.gd). Não faz nada no jogo nem na edição.
var _s: EditorExportPlugin
func _enter_tree() -> void: _s = preload("res://addons/solta_cenas/solta.gd").new(); add_export_plugin(_s)
func _exit_tree() -> void: remove_export_plugin(_s); _s = null
