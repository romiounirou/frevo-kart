extends Node
## Sair do jogo no meio de uma carga tem de fechar o programa de verdade (veja Jogo.sai). O teste enche a fila de tarefas lentas e sai; quem chama confere se o
## processo terminou: python3 testes/saida.py (com --direto o programa sai como antes da correção e fica preso).
## godot --headless res://testes/saida.tscn [-- --direto | --cidade=40 | --cidade=40 --anda]
func _ready() -> void:
	await get_tree().process_frame
	if Jogo.args.has("cidade"): await _cidade(int(Jogo.args.cidade)); print("SAIDA: pedindo para sair da cidade"); Jogo.sai(); return
	for i in 60: WorkerThreadPool.add_task(OS.delay_msec.bind(12))      # como dezenas de shaders sendo montados; função do motor, e não do script, porque ninguém espera por ela
	print("SAIDA: pedindo para sair")
	if Jogo.args.has("direto"): get_tree().quit()
	else: Jogo.sai()
## Com a cidade inteira subindo em outras linhas de execução: sai tantos quadros depois de pedir a cidade ou, com --anda, tantos quadros depois de começar a dirigir nela.
func _cidade(n: int) -> void:
	Jogo.modo = "livre"; Jogo.pista = "cidade"; var c := Cidade.eu(); Jogo.lugar = c.meio(c.acha("rua da aurora", 1)[0].t); Jogo.aberta = CidadeAberta.comeca({"lugar": Jogo.lugar})
	if Jogo.args.has("anda"):
		while not Jogo.aberta.pronto: await get_tree().process_frame
		Jogo.aberta.espera(); add_child(load("res://cenas/corrida.tscn").instantiate())
	for i in n: await get_tree().process_frame; OS.delay_msec(8)
