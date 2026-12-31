extends RefCounted
## Um aparelho estragado, ou de má-fé: entra na sala como todo mundo e passa a mandar o que o jogo nunca mandaria. Ninguém pode cair, travar, dar erro
## nem ficar com o placar errado por causa dele. Quem usa é testes/rede.gd --malcriado; o caso é o de mesmo nome em testes/rede.py.
const X := preload("res://testes/torto.gd")
## Um fato bem formado, com valores absurdos, sobre um kart que é mesmo de quem manda.
static func fato(r: CorridaRede) -> Array:
	var ks: Array = r.c.karts.filter(func(q): return not q.remoto); var k: Kart = X.um(ks) if ks.size() else r.c.karts[0]; var n: String = X.um(CorridaRede.CAMPOS.keys()); var f := [n, k.n]
	if n in ["tabela", "chegou", "fora", "cruzou"] and r.tj < 14.0: n = "arma"; f[0] = n      # não acaba a corrida logo: o teste é sobreviver a ela
	for l in CorridaRede.CAMPOS[n]:
		match l:
			"k": f.append(randi() % r.c.karts.size())
			"i": f.append(absi(X.numero()))
			"n": f.append(X.numero())
			"f": f.append(X.fracao(false))
			"v": f.append(Vector3(X.fracao(false), X.fracao(false), X.fracao(false)))
			"s": f.append(X.um(CorridaRede.ITENS) if randf() < .7 else X.texto())
			"l": f.append(r.T)
	return f if randf() < .8 else _lis(X.estraga(f))
## Umas tantas mensagens tortas por quadro. Devolve quantas mandou.
static func apronta(de_dono: bool) -> int:
	var r := Rede.corrida; var n := 0; var para: Array = Rede._aqui() if de_dono else [1]; if para.is_empty() or not Rede._dentro: return 0
	for i in 3:
		var q: int = X.um(para); n += 1
		match randi() % (13 if de_dono else 8):
			0: Rede._muda.rpc_id(q, _dic(X.estraga(Rede._ficha())))
			1: Rede._ola.rpc_id(q, _dic(X.estraga(Rede._ficha())), _dic(X.estraga({"elo": Rede._corrente[Rede.ELOS - Rede._gasto], "gasto": Rede._gasto, "n": Rede.numero, "ja": true, "t0": 3.0, "dormi": false})))
			2: Rede._carreguei.rpc_id(q, X.numero())
			3, 4: if r and is_instance_valid(r.c): Rede._fatos.rpc_id(q, Rede.numero, [fato(r), fato(r)] if randf() < .8 else _lis(X.estraga([fato(r)])))
			5, 6: if r and is_instance_valid(r.c) and r._p.data_array.size(): Rede._estados.rpc_id(q, Rede.numero, X.estraga(r._p.data_array.duplicate()) if randf() < .8 else X.bytes(randi() % 1290))
			7: Rede.multiplayer.send_bytes(X.bytes(1 + randi() % 60), q, X.um([0, 1, 2]), randi() % 3)
			8: Rede._sala.rpc_id(q, Crivo.espreme([_dic(X.estraga(Rede.sala)), _dic(X.estraga(Rede.gente))] if randf() < .8 else X.qualquer()) if randf() < .8 else X.bytes(randi() % 900))
			9: if Rede._c.size(): Rede._comeca.rpc_id(q, Crivo.espreme(_corrida_torta()))
			10: Rede._falta.rpc_id(q, Rede.numero, _lis(X.qualquer()))
			11: if r and is_instance_valid(r.c): Rede._retoma.rpc_id(q, Rede.numero, Crivo.espreme(X.estraga({"quem": Rede.grade.map(func(g): return [g.dono, g.pessoa]), "t0": Rede.t0}.merged(r.resumo(randi() % r.c.karts.size())))))
			12: Rede._larga.rpc_id(q, X.numero(), X.fracao())
	return n
## O modo fica errado de propósito: se fosse aceita, o aparelho montaria outra rua a cada mensagem, e isso não provaria nada.
static func _corrida_torta() -> Dictionary:
	var c := _dic(X.estraga(Rede._c.duplicate(true))); if randf() < .5: c = _dic(X.estraga(c))
	c.modo = X.um(["", 7, null, "passeio"]); return c
static func _dic(x: Variant) -> Dictionary: return x if x is Dictionary else {"x": x}      # o motor já barra argumento do tipo errado: aqui interessa o que passa por ele
static func _lis(x: Variant) -> Array: return x if x is Array else [x]
