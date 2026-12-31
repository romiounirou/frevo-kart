extends Logger
## Conta os erros que o motor escreve enquanto um teste roda: um teste pode acertar todas as perguntas e, ainda assim, ter feito o jogo reclamar.
var erros := []; var _vez := Mutex.new()      # a reclamação pode vir de qualquer linha de execução
const CALA := ["leaked", "still in use", "RID", "Orphan", "'tree_exited'"]      # reclamações do próprio motor ao fechar
func _log_error(funcao: String, arquivo: String, linha: int, codigo: String, motivo: String, _ed: bool, tipo: int, _pilha: Array[ScriptBacktrace]) -> void:
	var s := motivo if motivo != "" else codigo
	if tipo != ERROR_TYPE_WARNING and not CALA.any(func(x): return s.contains(x)): _vez.lock(); erros.append("%s (%s, %s:%d)" % [s, funcao, arquivo.get_file(), linha]); _vez.unlock()
