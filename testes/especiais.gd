extends Node
## Solta o golpe de cada piloto no meio do pelotão e confere se ele faz efeito. Sem tela: godot --headless --fixed-fps 60 res://testes/especiais.tscn
func _ready() -> void:
	await get_tree().process_frame; get_tree().current_scene = null      # sai do lugar de cena principal, para a corrida entrar sem apagar o teste
	var ruim := 0; Jogo.args["tudo"] = "1"
	for id in (Jogo.PILOTOS.keys() if not Jogo.args.has("so") else Array(String(Jogo.args.so).split(","))):
		Jogo.piloto = id; Jogo.pista = "boa_viagem"; Jogo.modo = "rapida"; Jogo.dois = false; Jogo.args = {"tudo": "1", "auto": "1", "pista": "boa_viagem"}; seed(7)
		get_tree().change_scene_to_file("res://cenas/corrida.tscn")
		var c = null
		while c == null or c.get("karts") == null or c.karts.size() < 8 or not c.valendo: await get_tree().physics_frame; c = get_tree().current_scene
		for i in 240: await get_tree().physics_frame
		var k: Kart = c.eu
		for i in c.karts.size(): var o: Kart = c.karts[i]; o.posiciona(c.pista.L + 600.0 + [0, 9, 16, -7, 4, 24, -14, 32][i] if o != k else c.pista.L + 600.0, [2.2, 0.0, -2.0, 1.0, -2.6, 1.5, -1.0, .5][i] if o != k else 0.0); o.vel = 25.0; o.item = ""; o.imune = 0.0; o.rodando = 0.0; o.acertos = 0; o.frevo = 0.0; o.gigante = 0.0; o.galo = 0.0; o.rojao = 0.0; o.escudo = 0.0; o.danca = 0.0
		k.frevo = 1.0; c.especial(k); var na_hora := {"turbo": k.turbo > 0.0, "gigante": k.gigante > 0.0, "galo": k.galo > 0.0, "rojao": k.rojao > 0.0, "escudo": k.escudo > 0.0, "imune": k.imune > 3.0, "gasto": k.frevo == 0.0}; var armas := 0; var mela := 0
		for i in 300: await get_tree().physics_frame; armas = maxi(armas, c.armas.size()); mela = maxi(mela, c.karts.filter(func(o): return o != k and o.mela > 0.0).size())
		var ok: bool = na_hora.gasto and {"passista": na_hora.turbo and na_hora.escudo, "amandinha": na_hora.turbo and k.acertos > 0, "passinho": na_hora.turbo and k.acertos > 1, "governo": na_hora.turbo and na_hora.imune, "mel": k.acertos > 0, "capivara": na_hora.escudo and na_hora.turbo, "maestro": na_hora.turbo, "boi": na_hora.rojao and na_hora.gigante, "cangaceira": armas >= 4, "caboclo": na_hora.rojao, "boneco": na_hora.gigante, "ursa": armas >= 3 and k.acertos > 0, "galo": na_hora.galo, "tubarao": armas > 0, "caranguejo": armas >= 3, "papangu": mela > 0, "quackbo": armas >= 2, "sahur": k.acertos > 0}[id]
		print("%s %s: acertos %d, armas %d, melados %d, frevo depois %.2f" % ["ok    " if ok else "FALHOU", id, k.acertos, armas, mela, k.frevo]); ruim += 0 if ok else 1
	print("ESPECIAIS: ", "PASSOU" if ruim == 0 else "FALHOU"); get_tree().quit(1 if ruim else 0)
