extends Node
## Regras da carreira e da garagem: etapas válidas, tudo tem como ser liberado, estrelas, moedas e cadeados. Não mexe no progresso salvo.
var ruim := []
func _c(ok: bool, tx: String) -> void: if not ok: ruim.append(tx)
func _ready() -> void:
	var guarda: Dictionary = Jogo.cfg.duplicate(true); Jogo.cfg.carreira = {}; Jogo.cfg.kart = {}
	for i in Carreira.CAPS.size():
		var K: Dictionary = Carreira.CAPS[i]; _c(K.e.size() == 4 and Jogo.INFO.has(K.pista), "capítulo %d incompleto" % i); _c(Carreira.nome(K.premio) != "", "prêmio %s" % K.premio)
		for q: Array in K.e:
			_c(q[1] in ["rapida", "tempo", "eliminacao", "batalha", "moedas", "duelo"] and Jogo.INFO.has(q[2]) and q[4] in ["", "manha", "meio", "tarde", "por", "noite"], "etapa inválida: %s" % q[0]); _c((q[1] == "duelo") == (q.size() > 6), "duelo sem rival: %s" % q[0])
			if q.size() > 6: _c(Jogo.PILOTOS.has(q[6]), "rival %s" % q[6]); for t in q[7]: _c(Garagem.PECAS.has(q[7][t]), "peça %s" % q[7][t])
	for id: String in Garagem.PECAS:
		_c(id in Garagem.BASE.values() or id in Carreira.FILA or Carreira.duelo_de(id) >= 0, "ninguém libera %s" % id)
		_c(ResourceLoader.exists("res://texturas/pecas/%s.png" % id), "sem miniatura: %s" % id)
	for p: String in Jogo.PILOTOS: _c(Garagem.ORIGINAIS.has(p), "sem cor original: %s" % p); _c(TelaPilotos.TX.has(p), "sem frase: %s" % p); _c(ResourceLoader.exists("res://texturas/retratos/%s.png" % p), "sem retrato: %s" % p); _c(ResourceLoader.exists("res://modelos/sombra_%s.glb" % p), "sem sombra: %s" % p); _c(ResourceLoader.exists("res://sons/narra/piloto_%s.ogg" % p), "sem narração: %s" % p)
	_c(not Carreira.piloto_livre("capivara") and Carreira.piloto_livre("mel") and Carreira.piloto_livre("amandinha"), "cadeados do começo"); _c(Carreira.pilotos_livres().size() == Jogo.PILOTOS.size() - Carreira.TRANCADOS.size(), "pilotos livres no começo"); _c(Carreira.aberta(0, 0) and not Carreira.aberta(0, 1) and not Carreira.aberta(1, 0), "etapas abertas no começo")
	var novos := []; var corridas := 0
	for c in Carreira.CAPS.size(): for e in 4:
		_c(Carreira.proxima() == Vector2i(c, e), "próxima etapa em %d.%d" % [c, e]); Carreira.prepara(c, e); var q: Array = Carreira.etapa(); var duelo: bool = q[1] == "duelo"
		var r := Carreira.apura(2 if duelo else 4, 2 if duelo else 8, 9999.0, 5); _c(r.estrelas == 0 and Carreira.estrelas(c, e) == 0, "perdeu e ganhou estrela em %s" % q[0]); novos.append_array(r.novos)
		r = Carreira.apura(1, 1 if q[1] == "tempo" else 2 if duelo else 8, Carreira.alvo(q[2], q[3], 3) - 1.0, 12); _c(r.estrelas == 3, "venceu sem 3 estrelas em %s" % q[0]); novos.append_array(r.novos); corridas += 2
		if e == 3: for pr in Carreira.premios(c): _c(Carreira.tem(pr) and (pr in novos or pr in Carreira.est().tinha), "o duelo %d não liberou %s" % [c, pr])
	for p: String in Carreira.TRANCADOS: _c(Carreira.duelo_de("pil_" + p) >= 0, "nenhum duelo libera %s" % p)
	_c(Jogo.CLASSES.size() == 4 and Jogo.VEL.size() == 4 and Jogo.CLASSES_CC.size() == 4 and Jogo.CLASSES_TX.size() == 4, "motos incompletas"); for m in [50, 100, 150, 300]: _c(ResourceLoader.exists("res://modelos/moto_%d.glb" % m), "sem a moto de %d" % m)
	_c(Carreira.soma() == Carreira.maximo(), "soma de estrelas"); _c(Carreira.pilotos_livres().size() == Jogo.PILOTOS.size(), "nem todos os pilotos saíram"); var u := {}
	for n in novos: _c(not u.has(n), "liberou duas vezes: %s" % n); u[n] = 1
	print("ao fim da carreira (%d corridas): %d moedas, %d de %d peças da fila" % [corridas, Carreira.moedas(), Carreira.FILA.filter(func(i): return Carreira.tem(i)).size(), Carreira.FILA.size()]); Carreira.est().moedas = 9999; _c(Carreira.FILA.all(func(i): return Carreira.tem(i)), "fila incompleta com moedas de sobra")
	# montagem: cada peça num kart de verdade, ida e volta
	var k: Node3D = (load("res://modelos/kart_passista.glb") as PackedScene).instantiate(); add_child(k); var ch := Garagem._malha_de(k, "chassi"); var o := ch.mesh; var ro := Garagem._malha_de(k, "roda_te").mesh
	for id: String in Garagem.PECAS: Garagem.monta(k, "passista", {id.get_slice("_", 0): id}); _c(ch.mesh != null and Garagem._malha_de(k, "roda_te").mesh != null, "montagem de %s" % id); _c(k.find_children("peca_*", "", true, false).size() <= 1, "peças repetidas em %s" % id)
	Garagem.monta(k, "passista", {}); _c(ch.mesh == o and Garagem._malha_de(k, "roda_te").mesh == ro and k.find_children("peca_*", "", true, false).is_empty(), "o kart original não voltou"); _c(Garagem.limpa({"corpo": "nada", "cor": 3}) == Garagem.BASE, "configuração estragada")
	Jogo.cfg = guarda; Jogo.salva(); for r in ruim: print("  FALHOU ", r)
	print("CARREIRA: ", "PASSOU" if ruim.is_empty() else "FALHOU"); get_tree().quit(0 if ruim.is_empty() else 1)
