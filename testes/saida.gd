extends Node
## Sair do jogo no meio de uma carga tem de fechar o programa de verdade (veja Jogo.sai). O teste enche a fila de tarefas lentas e sai; quem chama confere se o
## processo terminou: python3 testes/saida.py (com --direto o programa sai como antes da correção e fica preso).
## godot --headless res://testes/saida.tscn [-- --direto]
func _ready() -> void:
	await get_tree().process_frame
	for i in 60: WorkerThreadPool.add_task(func() -> void: OS.delay_msec(12))      # como dezenas de shaders sendo montados
	print("SAIDA: pedindo para sair")
	if Jogo.args.has("direto"): get_tree().quit()
	else: Jogo.sai()
