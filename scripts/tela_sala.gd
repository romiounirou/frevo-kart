class_name TelaSala extends TelaZonas
## A sala de espera: quem está, o código para chamar os outros e o que vai ser corrido. Só quem cuida da sala mexe na corrida.
signal quer_piloto
signal quer_kart
signal quer_pista
const LINHAS := ["modo", "pista", "hora", "moto", "rivais", "acesso"]
var _ips := []; var _tip := 0.0; var _cop := -9.0; var _fundo_id := ""; var _fundo_ant := ""; var _tfu := 9.0; var _novo := {}; var _so := 0.0; var _net := {}; var _tnet := 0.0
func _ready() -> void:
	super(); foco = "ok"; _ips = Rede.meus_ips(); Rede.mudou.connect(_mudou); _mudou()
	for q in Rede.gente: _novo[q] = -9.0
func _mudou() -> void:
	if not Rede.ativa(): return
	for q in Rede.gente:
		if not _novo.has(q): _novo[q] = _t; Som.toca("item", 1.1, -8.0)      # chegou alguém
	for q in _novo.keys(): if not Rede.gente.has(q): _novo.erase(q)
	var e: Dictionary = Rede.gente.get(Rede.eu(), {}); if e.size(): Jogo.piloto = e.piloto
	queue_redraw()
func _process(d: float) -> void:
	super(d); _so = _so + d if _dono() and Rede.gente.size() == 1 else 0.0; _tip -= d; _tfu += d; _tnet -= d; if _tip <= 0.0: _tip = 3.0; _ips = Rede.meus_ips()
	if _tnet <= 0.0: _tnet = .5; _net = Rede._tom.na_internet() if Rede._tom else {}
func _dono() -> bool: return Rede.dono()
func _meu() -> Dictionary: return Rede.gente.get(Rede.eu(), {})
func _sala(k: String, p = ""): return Rede.sala.get(k, p)
func _copa() -> bool: return _sala("modo") == "copa"
func _cod() -> String: return str(_sala("codigo"))
func _pela_net() -> bool: return Rede.servico() != "" and _sala("acesso", "casa") != "casa" or _cod() != ""

# ------------------------------------------------------------------ áreas
func _vaga(i: int) -> Rect2: return Rect2(64 + (7 - i) * 15.2, 92 + i * 58, minf(540.0, size.x * .385), 48)
func _dir() -> float: return size.x - 56.0
func _r_linha(i: int) -> Rect2: return Rect2(_dir() - 500 + (4 - i) * 13.0 - 52, 296 + i * 48, 500, 40)
func _r_copia() -> Rect2: return Rect2(_dir() - 176, 118, 146, 48) if _cod() != "" else Rect2(_dir() - 158, 126, 126, 40)
func _r_ok() -> Rect2: return Rect2(_dir() - 330, 598, 310, 76)
func _r_piloto() -> Rect2: return Rect2(60, 598, 240, 62)
func _r_kart() -> Rect2: return Rect2(324, 598, 240, 62)
func zonas() -> Array:
	var r := [["voltar", _r_voltar()], ["piloto", _r_piloto()], ["kart", _r_kart()], ["ok", _r_ok()]]
	if _dono() and _endereco() != "" or _cod() != "": r.append(["copia", _r_copia()])
	if _dono():
		for i in LINHAS.size(): if _mexe(LINHAS[i]): r.append([LINHAS[i], _r_linha(i)])
		for i in range(1, Rede.gente.size()): r.append(["vaga%d" % i, _vaga(i)])
	return r
func _mexe(l: String) -> bool: return not (_copa() and l in ["hora", "rivais"])
func muda(id: String, d: int) -> bool:
	if not id in LINHAS or not _dono(): return false
	match id:
		"modo": Rede.ajusta({"modo": Rede.MODOS[posmod(Rede.MODOS.find(_sala("modo")) + d, Rede.MODOS.size())]})
		"pista":
			if _copa(): Rede.ajusta({"copa": posmod(int(_sala("copa", 0)) + d, Jogo.COPAS.size())})
			else: Rede.ajusta({"pista": Jogo.PISTAS[posmod(Jogo.PISTAS.find(_sala("pista")) + d, Jogo.PISTAS.size())]})
		"hora": var o := [""] + Pista.HORAS.keys(); Rede.ajusta({"hora": o[posmod(o.find(_sala("hora")) + d, o.size())]})
		"moto": Rede.ajusta({"classe": posmod(int(_sala("classe", 1)) + d, Jogo.CLASSES.size())})
		"rivais": Rede.ajusta({"maquina": not _sala("maquina", true)})
		"acesso": _muda_acesso(Rede.ACESSOS[posmod(Rede.ACESSOS.find(_sala("acesso", "casa")) + d, Rede.ACESSOS.size())])
	return true
## Quem pode entrar. As duas pontas pedem confirmação: abrir a desconhecidos, e fechar a porta para quem já veio pela internet.
func _muda_acesso(x: String) -> void:
	if Rede.servico() == "": avisa("Só nesta rede", "Para chamar gente de outra casa falta ligar o serviço de salas. Jogar em rede, Conferir a internet, mostra como.", [["Entendi", Callable()]])
	elif x == "todos": avisa("Abrir a qualquer pessoa?", "A sala aparece na lista de quem estiver procurando, em qualquer lugar. Os nomes digitados somem, e cada um vira o nome do piloto.", [["Melhor não", Callable()], ["Abrir a todos", Rede.muda_acesso.bind(x)]])
	elif x == "casa" and Rede.de_fora() > 0: avisa("Fechar para a internet?", "Quem entrou pelo código sai da sala. Ficam só os aparelhos desta rede.", [["Deixar como está", Callable()], ["Fechar", Rede.muda_acesso.bind(x)]])
	else: Rede.muda_acesso(x)
func aperta(id: String, p: Vector2) -> void:
	match id:
		"voltar": Som.toca("clique", .8, -6.0); pede_sair()
		"piloto": Som.toca("clique", 1.0, -6.0); quer_piloto.emit()
		"kart": Som.toca("clique", 1.0, -6.0); quer_kart.emit()
		"copia": Som.toca("clique", 1.4, -8.0); _cop = _t if not Rede.compartilha(Rede.convite() if _cod() != "" else _endereco()) else -9.0
		"ok": _ok()
		_:
			if id.begins_with("vaga"): _pede_tirar(int(id.substr(4))); return
			if not id in LINHAS: return
			var r := _r_linha(LINHAS.find(id)); Som.toca("clique", 1.4, -8.0)
			if id == "pista" and p.x > r.position.x + 190.0 and p.x < r.end.x - 60.0: quer_pista.emit()
			else: muda(id, -1 if p.x > r.position.x + 130.0 and p.x < r.position.x + 200.0 else 1)
func _pede_tirar(i: int) -> void:
	var q: int = Rede.gente.keys()[i] if i < Rede.gente.size() else 0; if q < 2 and q >= 0: return
	Som.toca("clique", .8, -6.0); avisa("Tirar %s da sala?" % Rede.nome_de(q), "Nesta sala, o aparelho não entra de novo.", [["Deixar", Callable()], ["Tirar", func(): Rede.tira(q)]])
func pede_sair() -> void:
	if _dono() and Rede.gente.size() > 1: var f := Rede.fila(); avisa("Sair da sala?", "Ela continua sem você: %s passa a cuidar dela." % Rede.nome_de(f[0]) if f.size() else "Os outros estão sem sinal agora. Se voltarem, a sala continua com eles.", [["Ficar", Callable()], ["Sair da sala", func(): voltar.emit()]])
	else: voltar.emit()
func _ok() -> void:
	if not _dono(): Som.toca("clique", 1.3 if not _meu().get("pronto", false) else .8, -5.0); Rede.muda_eu({"pronto": not _meu().get("pronto", false)}); return
	var falta := _faltam()
	if Rede.gente.size() == 1 and not _sala("maquina", true) and not _copa(): avisa("Só você na largada", "Ninguém entrou ainda e os rivais da máquina estão desligados. Espere alguém ou ligue os rivais.", [["Entendi", Callable()]])
	elif falta.size(): avisa("Ainda falta gente", "Falta a confirmação de %s. Quem não confirmar larga com o piloto que aparece na lista." % (falta[0] if falta.size() == 1 else ", ".join(falta.slice(0, -1)) + " e " + falta[-1]), [["Esperar", Callable()], ["Começar assim mesmo", _larga]])
	else: _larga()
func _larga() -> void: Som.toca("clique", .8, -4.0); Som.toca("turbo", 1.1, -8.0); Rede.comeca()
func _faltam() -> Array: return Rede._aqui().filter(func(q): return not Rede.gente[q].pronto).map(func(q): return Rede.nome_de(q))
func _endereco() -> String: return "%s:%d" % [_ips[0], Rede.porta] if _dono() and _ips.size() else "" if _dono() else Rede._alvo

# ------------------------------------------------------------------ desenho
func _lugar() -> String: var ps: Array = Jogo.COPAS[int(_sala("copa", 0))][1]; return ps[int(_t / 4.0) % ps.size()] if _copa() else str(_sala("pista", "recife_antigo"))
func pinta() -> void:
	if not Rede.ativa(): return
	var z := size; var T := Des.TINTA; var li := Color(T, 0); var id := _lugar(); var cheio := Rect2(Vector2.ZERO, z)
	if id != _fundo_id: _fundo_ant = _fundo_id; _fundo_id = id; _tfu = 0.0
	draw_rect(cheio, T); if _tfu < .6 and _fundo_ant != "": Des.foto(self, Des.postal(_fundo_ant), cheio, Color.WHITE, 0.0, 1.08)
	Des.foto(self, Des.postal(id), cheio, Color(1, 1, 1, clampf(_tfu / .5, 0.0, 1.0)), 0.0, 1.05 + .04 * (1.0 - exp(-_tfu * .12)), Vector2(sin(_t * .10) * .18, 0))
	Des.quad(self, [Vector2.ZERO, Vector2(z.x * .58, 0), Vector2(z.x * .46, z.y), Vector2(0, z.y)], [Color(T, .90), li, li, Color(T, .92)]); Des.quad(self, [Vector2(z.x * .50, 0), Vector2(z.x, 0), z, Vector2(z.x * .60, z.y)], [li, Color(T, .84), Color(T, .88), li]); Des.quad(self, [Vector2(0, z.y * .76), Vector2(z.x, z.y * .76), z, Vector2(0, z.y)], [li, li, Color(T, .92), Color(T, .92)]); Des.quad(self, [Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 110), Vector2(0, 110)], [Color(T, .6), Color(T, .6), li, li])
	topo("Sala de " + Rede.nome_de(1), "‹ Sair"); var ids := Rede.gente.keys()
	for i in Rede.MAX: _pinta_vaga(i, ids[i] if i < ids.size() else 0)
	_pinta_endereco(); _pinta_corrida(id)
	# embaixo
	botao(_r_piloto(), "Trocar de piloto", foco == "piloto"); botao(_r_kart(), "Montar o kart", foco == "kart"); var eu := _meu(); var pr: bool = eu.get("pronto", false); var tudo := Rede.todos_prontos() and Rede.gente.size() > 1
	botao(_r_ok(), "Começar!" if _dono() else "Espera aí!" if pr else "Tudo pronto!", foco == "ok", 44, tudo if _dono() else not pr); var s := ""; var cor := Color.WHITE; var falta := _faltam()
	if Rede.resgate and not _dono(): s = "Sua ligação com a sala caiu. Procurando" + ".".repeat(int(_t * 2.0) % 4); cor = Color("#ff9a8a")
	elif Rede.resgate: s = "Sem sinal dos outros. O lugar de cada pessoa fica guardado por vinte segundos."; cor = Color("#ff9a8a")
	elif _dono(): s = "Esperando gente entrar" + ".".repeat(int(_t * 2.0) % 4) if Rede.gente.size() == 1 else "Todo mundo pronto. Pode largar!" if falta.is_empty() else "Falta confirmar: " + ", ".join(falta)
	elif _sala("fase") == "corrida": s = "A corrida está na rua. Você entra na próxima."; cor = Des.OURO
	else: s = "Agora é com %s, que dá a largada." % Rede.nome_de(1) if pr else "Escolha o piloto, monte o kart e confirme no botão grande."
	if tudo and _dono(): cor = Des.OURO
	Des.texto(self, Des.g(), Vector2(60, 700), cabe(Des.g(), s, 22, z.x - 460.0), 22, cor, {ow = 7})
func _pinta_vaga(i: int, q: int) -> void:
	var r := _vaga(i)
	if q == 0:
		var maq: bool = _sala("maquina", true) or _copa(); Des.quadro(self, r, Color("#1b2a63", .55), Color("#111b45", .55), Color(1, 1, 1, .22), 1.5, false); Des.texto(self, Des.g(), Vector2(r.position.x + 98, r.position.y + 32), "Vaga livre (a máquina completa)" if maq else "Vaga livre", 20, Color(1, 1, 1, .62), {ow = 5}); return
	var f: Dictionary = Rede.gente[q]; var eu := q == Rede.eu(); var e := Des.mola(clampf((_t - float(_novo.get(q, -9.0))) * 2.4, 0.0, 1.0)); r.position.x -= (1.0 - e) * 500.0
	Des.quadro(self, r, Des.OURO if eu else Color("#12a08f"), Des.BRASA if eu else Color("#0b5a66"), Color(1, 1, 1, .95 if eu else .6), 3.0 if eu else 2.0); Des.rosto(self, f.piloto, Rect2(r.position.x + 18, r.position.y, 60, r.size.y)); var mudo := Rede.mudo(q); var w := r.size.x - 98.0 - 176.0
	var n := Rede.nome_de(q); var pil: String = Jogo.PILOTOS[f.piloto][0]; var com: bool = f.nome != "" and not Rede.publica()
	Des.texto(self, Des.t(), Vector2(r.position.x + 98, r.position.y + (28 if com else 33)), cabe(Des.t(), n, 25, w), 25, Color.WHITE, {ow = 9, inc = .12}); if com: Des.texto(self, Des.g(), Vector2(r.position.x + 94, r.position.y + 44), cabe(Des.g(), pil, 15, w), 15, Color.WHITE, {ow = 5})
	var x := r.end.x - 20.0; var foi: bool = f.longe or mudo > 2.5; var s: String = "Voltando" + ".".repeat(int(_t * 2.0) % 4) if f.longe else "Sem sinal" if mudo > 2.5 else "Cuida da sala" if q == 1 else "Pronto" if f.pronto else "Escolhendo"
	if foco == "vaga%d" % i: Des.placa(self, r, Color(1, 1, 1, .16)); Des.texto(self, Des.t(), Vector2(r.position.x + 98 + w, r.position.y + 31), "Tirar", 20, Color("#ffb0a0"), {al = 2, ow = 7})
	if q == 1: _coroa(Vector2(x - 6, r.get_center().y), 1.0)
	elif foi: draw_circle(Vector2(x - 8, r.get_center().y), 15, Des.TINTA); draw_circle(Vector2(x - 8, r.get_center().y), 12, Des.VERM); Des.texto(self, Des.t(), Vector2(x - 8, r.get_center().y + 8), "!", 22, Color.WHITE, {al = 1})
	elif f.pronto: _visto(Vector2(x - 8, r.get_center().y))
	else: for k in 3: draw_circle(Vector2(x - 20 + k * 12, r.get_center().y + sin(_t * 5.0 - k * .8) * 3.0), 5.5, Des.TINTA); draw_circle(Vector2(x - 20 + k * 12, r.get_center().y + sin(_t * 5.0 - k * .8) * 3.0), 3.6, Color.WHITE)
	Des.texto(self, Des.g(), Vector2(x - 34, r.position.y + (24 if q != 1 else 31)), s, 18, Color.WHITE, {al = 2, ow = 6})
	if q != 1 and not foi: var ms := int(float(f.rtt) * 1000.0); Des.texto(self, Des.g(), Vector2(x - 34, r.position.y + 42), ("%d ms" % ms if ms > 0 else "…") + {"casa": "", "direta": ", internet", "turno": ", desvio", "posto": ", carona"}[f.via], 15, Color("#b8ffc8") if ms < 60 else Des.OURO if ms < 140 else Color("#ffb0a0"), {al = 2, ow = 5})
func _visto(c: Vector2) -> void: draw_circle(c, 15, Des.TINTA); draw_circle(c, 12.5, Des.VERDE); draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(7, -5)]), Color.WHITE, 3.6, true)
func _coroa(c: Vector2, e: float) -> void:
	for k in [[3.0, Des.TINTA], [0.0, Des.OURO]]: var g: float = k[0]; draw_colored_polygon(PackedVector2Array([c + Vector2(-13 - g, -9 - g) * e, c + Vector2(-6, -1 - g) * e, c + Vector2(0, -12 - g * 1.6) * e, c + Vector2(6, -1 - g) * e, c + Vector2(13 + g, -9 - g) * e, c + Vector2(11 + g, 10 + g) * e, c + Vector2(-11 - g, 10 + g) * e]), k[1])
func _pinta_endereco() -> void:
	var x := _dir(); var r := Rect2(x - 518, 84, 510, 116); Des.quadro(self, r, Color("#1b3a96"), Color("#101f5c"), Color(1, 1, 1, .85), 3.0, true, .06); var en := _endereco()
	if _pela_net() and (_cod() != "" or _dono()): _pinta_codigo(r, en); return
	Des.texto(self, Des.g(), Vector2(r.position.x + 26, r.position.y + 31), "Passe este endereço para quem não achar a sala" if _dono() else "Endereço desta sala", 20, Color.WHITE, {ow = 6})
	if en == "": Des.texto(self, Des.t(), Vector2(r.position.x + 26, r.position.y + 78), "Sem rede", 38, Color("#ff9a8a"), {ow = 11, inc = .12}); Des.texto(self, Des.g(), Vector2(r.position.x + 24, r.position.y + 103), "Ligue o Wi-Fi ou o roteador deste aparelho.", 17, Color(1, 1, 1, .85), {ow = 5}); return
	var tam := 40; var lw := r.size.x - (196.0 if _dono() else 50.0)
	while tam > 18 and Des.larg(Des.t(), en, tam) > lw: tam -= 1
	Des.texto(self, Des.t(), Vector2(r.position.x + 26, r.position.y + 76), en, tam, Des.OURO, {ow = 12, inc = .10})
	if _dono(): botao(_r_copia(), "Copiado!" if _t - _cop < 1.6 else "Copiar", foco == "copia", 22)
	Des.texto(self, Des.g(), Vector2(r.position.x + 24, r.position.y + 103), cabe(Des.g(), _dica_casa(), 17, r.size.x - 44.0), 17, Color(1, 1, 1, .88), {ow = 5})
func _dica_casa() -> String:
	if _so > 40.0 and not Jogo.movel() and (_ips.size() < 2 or fmod(_so, 16.0) < 8.0): return "Não conseguem entrar? Libere o jogo no firewall."      # quem recusou o aviso do Windows na primeira vez
	if _dono() and _ips.size() > 1: return "Se não entrar, tente também " + " ou ".join(_ips.slice(1, 3))
	return "No mesmo Wi-Fi ela aparece sozinha em Jogar em rede." if _dono() else "Quem quiser entrar pode digitar este mesmo número."
## O código: é por ele que entra quem está em outra casa.
func _pinta_codigo(r: Rect2, en: String) -> void:
	var c := _cod(); var ruim: bool = c == "" and _net.get("estado", "") in ["caiu", "fim"]
	Des.texto(self, Des.g(), Vector2(r.position.x + 24, r.position.y + 28), "Código da sala: qualquer pessoa vê" if Rede.publica() else "Código da sala", 19, Color.WHITE, {ow = 6})
	if c == "":
		Des.texto(self, Des.t(), Vector2(r.position.x + 24, r.position.y + 74), "Sem internet agora" if ruim else "Pedindo o código" + ".".repeat(int(_t * 2.0) % 4), 32, Color("#ffb0a0") if ruim else Color.WHITE, {ow = 10, inc = .12})
	for i in c.length(): var q := Rect2(r.position.x + 26 + i * 57.0, r.position.y + 36, 50, 52); Des.quadro(self, q, Color("#0c1a4d"), Color("#12266b"), Des.OURO, 2.0, false, .10); Des.texto(self, Des.t(), q.get_center() + Vector2(0, 14), c[i], 40, Des.OURO, {al = 1, ow = 9})
	if c != "": botao(_r_copia(), "Copiado!" if _t - _cop < 1.6 else "Convidar", foco == "copia", 25, _dono() and Rede.gente.size() == 1)
	var emb := "No mesmo Wi-Fi ela aparece sozinha" + (", ou pelo endereço " + en if en != "" and _dono() else "") + "."
	if ruim: emb = "Quem está no mesmo Wi-Fi entra normalmente. O código vem quando a internet voltar."
	elif _dono() and _so > 40.0: emb = _dica_casa()
	Des.texto(self, Des.g(), Vector2(r.position.x + 22, r.position.y + 107), cabe(Des.g(), emb, 16, r.size.x - 40.0), 16, Color(1, 1, 1, .88), {ow = 5})
func _pinta_corrida(id: String) -> void:
	var x := _dir(); var titulo: String = Jogo.COPAS[int(_sala("copa", 0))][0] if _copa() else Jogo.INFO[id][0]; var tam := 52
	while tam > 26 and Des.larg(Des.t(), titulo, tam) > 520.0: tam -= 1
	Des.letreiro(self, Vector2(x - 14, 262), titulo, tam, Color.WHITE, Des.BRASA, 2); var h: String = _sala("hora"); var hp: String = h if h != "" else Pista.HORA_PADRAO.get(id, "tarde"); var H: Dictionary = Pista.HORAS[hp]
	var V := {"modo": Jogo.MODOS[_sala("modo", "rapida")][0], "pista": titulo, "hora": "Hora de cada pista" if _copa() else "%s, %d °C" % [H.nome, roundi(H.ar)], "moto": Jogo.CLASSES[int(_sala("classe", 1))], "rivais": "Gente e máquina" if _sala("maquina", true) or _copa() else "Só gente", "acesso": {"casa": "Só quem está nesta rede", "codigo": "Quem tiver o código", "todos": "Qualquer pessoa"}[_sala("acesso", "casa") if Rede.servico() != "" or not _dono() else "casa"]}
	for i in LINHAS.size():
		var l: String = LINHAS[i]; var r := _r_linha(i); var on := foco == l; var mexe := _dono() and _mexe(l); Des.quadro(self, r.grow(2.0 if on else 0.0), Des.VERM.lightened(.08) if on else Color("#2b4fae", 1.0 if mexe else .72), Des.BRASA if on else Color("#16296b", 1.0 if mexe else .72), Des.OURO if on else Color(1, 1, 1, .55 if mexe else .25), 3.5 if on else 1.8, on)
		Des.texto(self, Des.t(), Vector2(r.position.x + 20, r.get_center().y + 9), {"modo": "Modo", "pista": "Copa" if _copa() else "Pista", "hora": "Hora", "moto": "Moto", "rivais": "Rivais", "acesso": "Entra"}[l], 24, Color.WHITE, {ow = 8, inc = .12}); var c := (r.position.x + 150.0 + r.end.x - 20.0) * .5
		Des.texto(self, Des.g(), Vector2(c, r.get_center().y + 8), cabe(Des.g(), V[l], 22, r.size.x - 240.0), 22, Color.WHITE, {al = 1, ow = 6})
		if mexe: for k in 2: var p := Vector2(r.position.x + 160 if k == 0 else r.end.x - 24, r.get_center().y); var d := -1.0 if k == 0 else 1.0; draw_colored_polygon(PackedVector2Array([p + Vector2(d * 8, 0), p + Vector2(-d * 5, -10), p + Vector2(-d * 5, 10)]), Des.OURO)
