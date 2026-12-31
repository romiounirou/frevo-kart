class_name Diario extends RefCounted
## O diário da ligação: o que a rede fez neste aparelho, em frases curtas, para copiar e mandar a quem faz o jogo.
## Só números, a pista e o tipo de caminho. Nenhum nome, código de sala ou endereço entra aqui.
const ONDE := "user://diario_rede.txt"
const CABEM := 180              # linhas; as mais velhas saem
static var _l := PackedStringArray(); static var _leu := false
static func _abre() -> void:
	if _leu: return
	_leu = true; if FileAccess.file_exists(ONDE): _l = FileAccess.get_file_as_string(ONDE).left(60000).split("\n", false)
static func anota(x: String) -> void:
	_abre(); var h := Time.get_datetime_dict_from_system(); var dia := "%02d/%02d/%d, versão %s, %s%s" % [h.day, h.month, h.year, Rede.versao(), OS.get_name(), " " + _aparelho() if _aparelho() != "" else ""]
	var ult := ""; for i in _l.size(): if _l[_l.size() - 1 - i].begins_with("== "): ult = _l[_l.size() - 1 - i]; break
	if ult != "== " + dia: _l.append("== " + dia)
	_l.append("%02d:%02d:%02d  %s" % [h.hour, h.minute, h.second, x]); if _l.size() > CABEM: _l = _l.slice(_l.size() - CABEM)
	var f := FileAccess.open(ONDE, FileAccess.WRITE); if f: f.store_string("\n".join(_l) + "\n"); f.close()
## O modelo do celular (nunca o nome que a pessoa deu a ele): sem isso não dá para saber de que aparelho vem a queixa.
static func _aparelho() -> String: var m := OS.get_model_name(); return "" if m == "GenericDevice" else m.left(32)
static func tem() -> bool: _abre(); return _l.size() > 0
static func texto() -> String: _abre(); return "Frevo Kart, diário da ligação\n" + "\n".join(_l)
static func limpa() -> void: _l.clear(); _leu = true; if FileAccess.file_exists(ONDE): DirAccess.remove_absolute(ONDE)

## Uma corrida em números: uma amostra por segundo, e uma linha no fim.
class Corrida:
	var voltas := []; var filas := []; var ritmos := []; var perdas := []; var quadros := []; var calado := 0
	func olha(volta: float, fila: float, ritmo: int, perda: float) -> void: voltas.append(volta); filas.append(fila); ritmos.append(ritmo); perdas.append(perda); quadros.append(Engine.get_frames_per_second())
	static func _meio(l: Array) -> float: var o := l.duplicate(); o.sort(); return o[o.size() / 2]
	func linha(saltos: int, dono: bool) -> String:
		if voltas.is_empty(): return "sem medida"
		var r := "ida e volta %d ms (%d a %d), " % [roundi(_meio(voltas) * 1000.0), roundi(voltas.min() * 1000.0), roundi(voltas.max() * 1000.0)]
		if dono: r += "fila %d ms (até %d), ritmo %d (mínimo %d), " % [roundi(_meio(filas) * 1000.0), roundi(filas.max() * 1000.0), roundi(_meio(ritmos)), ritmos.min()]
		return r + "perda %.1f%% (até %.1f%%), pulos de kart %d, quadros %d (mínimo %d)" % [_meio(perdas) * 100.0, perdas.max() * 100.0, saltos, roundi(_meio(quadros)), roundi(quadros.min())]
