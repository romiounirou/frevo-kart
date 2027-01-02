@tool
extends EditorExportPlugin
## Para levar os shaders prontos, o Godot abre todas as cenas do jogo, uma a uma, e só as solta no fim da exportação.
## Com 22 pistas, os monumentos e a cidade, passam de 262 mil objetos de um tipo, o teto do motor: daí em diante os materiais das cenas seguintes nascem vazios, e o shader deles ficaria fora do pacote.
## Aqui cada cena é solta quando a próxima chega. A memória da exportação também cai.
var _antes: Node
func _get_name() -> String: return "solta_cenas"
func _begin_customize_scenes(_plataforma: EditorExportPlatform, marcas: PackedStringArray) -> bool: return marcas.has("shader_baker")
func _get_customization_configuration_hash() -> int: return 1
func _customize_scene(cena: Node, _caminho: String) -> Node:
	if is_instance_valid(_antes): _antes.free()
	_antes = cena; return null
func _end_customize_scenes() -> void: _antes = null
