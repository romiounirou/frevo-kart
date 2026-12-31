class_name Resgate extends RefCounted
## A sala não acaba porque alguém sumiu. Quem perde a ligação segue correndo sozinho enquanto procura os outros: na rede local, com a pergunta "tem sala aí?"; pela internet, pelo código.
## Se quem sumiu foi quem cuidava da sala, a primeira pessoa da fila assume. A fila sai da lista da sala, igual em todos os aparelhos, então ninguém precisa combinar nada:
## se a primeira também sumiu, assume a segunda, seis segundos depois. Quem não acha ninguém termina a corrida com a máquina e continua procurando por uns minutos.

const VEZ := 6.0                # segundos entre a vez de uma pessoa e a da seguinte
const DESISTE := 300.0          # quem ficou só procura por este tempo

var dono := false               # cuido da sala, mas estou só: os outros caíram, ou fui eu que caí
var adeus := false              # quem cuidava da sala se despediu: não adianta esperar por ele
var vez := INF                  # em quantos segundos este aparelho assume
var volta := false              # o jogo fechou e foi aberto de novo: só quer o lugar de volta, nunca assume
var portas := []                # numa sala sem serviço, as portas onde os outros podem estar
var _ini := Time.get_ticks_msec(); var _tent := -99999; var _alvo := ""; var _quando := {}; var _espia: Tomada; var _onde := {}      # _quando: porta → a última vez que se bateu nela

## lugar: a posição na fila, a partir de 0; -1 para quem nunca assume.
func _init(lugar: int, despediu := false, sozinho := false) -> void:
	dono = sozinho; adeus = despediu; if lugar >= 0 and not dono: vez = _vez(lugar)
	if dono: portas = Rede._longe.keys().filter(func(q): return Rede.gente.has(q)).map(func(q): return Rede.gente[q].porta)
func _notification(q: int) -> void: if q == NOTIFICATION_PREDELETE and _espia: Rede.solta(_espia)
func _vez(lugar: int) -> float: return lugar * VEZ + (0.0 if adeus else 4.0 if Rede.sala.get("codigo", "") != "" else 2.5)
func seg() -> float: return (Time.get_ticks_msec() - _ini) * .001
func anda() -> void:
	var ag := Time.get_ticks_msec(); var s := seg(); if dono: _espreita(ag, s); return
	var dir := Rede.por_portas(); var t: Tomada = Rede._tom; var atendeu := t != null and t.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED      # atenderam: falta só a apresentação
	if t and ag - _tent > (3500 if _alvo != "" else 2600 if dir else 15000) + (4000 if atendeu else 0): Rede._larga_fio(); t = null      # esta tentativa não deu em nada
	if t and dir and _alvo == "" and not atendeu and _portas(s).any(func(p): return not _quando.has(p)): Rede._larga_fio(); t = null      # chegou a vez de mais alguém: vai logo à porta dele
	if s >= vez and not (t and s < vez + 5.0 and (atendeu or _alvo != "" or t.na_internet().get("por", "") != "")): Rede.assume(); return      # se já está quase entrando em outra, espera um pouco mais
	if t or ag - _tent < (300 if dir else 1500) or not dir and Rede.sala.get("codigo", "") == "": return
	_alvo = ""; if not dir: _tent = ag; Rede._bate_codigo(); return
	var x := _bate(_portas(s), ag); if x.size(): Rede._bate_casa(x.ip, x.porta)
## Sem serviço não há a quem perguntar quem assumiu. Bate-se na porta de quem cuidava da sala e na de cada pessoa da fila cuja vez já chegou, uma depois da outra.
func _portas(s: float) -> Array:
	var l := [] if adeus else [str(Rede.sala.get("codigo", ""))]; var f := Rede.fila(); var minha := Rede.minha_porta()
	for i in f.size(): if f[i] != Rede._eu and s >= _vez(i): l.append(Rede.gente[f[i]].porta)
	return (l + portas if volta else l).filter(func(p): return p != minha and Porteiro.le(p).size() > 0)      # só as que levam a algum lugar: anda() conta com isso para saber se falta bater em alguma
## A porta em que não se bate há mais tempo, já aberta em {ip, porta}, ou {}. A deste próprio aparelho não conta.
func _bate(l: Array, ag: int) -> Dictionary:
	var minha := Rede.minha_porta(); var r := ""
	for p: String in l: if p != minha and Porteiro.le(p).size() and (r == "" or int(_quando.get(p, -1)) < int(_quando.get(r, -1))): r = p
	if r == "": return {}
	_tent = ag; _quando[r] = ag; return Porteiro.le(r)
## Só, mas cuidando da sala: numa sala sem serviço, vai ver se os outros se juntaram na porta de alguém. Quem atende já diz, no cartão, que sala é e quanta gente tem.
func _espreita(ag: int, s: float) -> void:
	if s > DESISTE: Rede.fim_do_resgate(); return
	if not Rede.por_portas(): return
	if _espia == null:
		if ag - _tent > 1500: _onde = _bate(portas, ag); if _onde.size(): _espia = Tomada.new(); if not _espia.bate(_onde.ip, _onde.porta): _espia = null
		return
	_espia.poll(); var d := {}
	while _espia.get_available_packet_count() > 0:
		var b := _espia.get_packet(); var x = Crivo.json(b.slice(maxi(0, b.find(123))).get_string_from_utf8()) if b.size() < 900 else null; if x is Dictionary: d = x
	if d.is_empty() and ag - _tent < 3000: return
	Rede.solta(_espia); _espia = null; _tent = ag; if Crivo.txt(d.get("id")) != str(Rede.sala.get("id", "")): return
	ouviu({"ip": _onde.ip, "porta": _onde.porta, "gente": Crivo.num(d.get("gente"), 1, 1, 8), "era": Crivo.num(d.get("era"), 0, 0, 99999), "quem": Crivo.txt(d.get("quem"), 16), "de_fora": true})
## Respondeu, na rede local ou na porta de alguém, uma sala com o mesmo número da nossa.
func ouviu(s: Dictionary) -> void:
	if s.quem == Rede.selo(): return
	if dono:      # duas pessoas assumiram ao mesmo tempo: fica quem tem gente; se as duas estão sós, quem assumiu por último. Mas quem não tem porta aberta não pode ser achado: vai sempre ao encontro do outro
		if not (s.has("de_fora") and Rede.minha_porta() == "") and s.gente < 2 and (s.era < Rede.era or s.era == Rede.era and s.quem < Rede.selo()): return
		Rede.era = mini(Rede.era, s.era); Rede.viro_convidado(); if Rede.resgate: Rede.resgate.ouviu(s)
		return
	var x := "%s:%d" % [s.ip, s.porta]; if s.era < Rede.era or (Rede._tom and _alvo == x): return
	_alvo = x; _tent = Time.get_ticks_msec(); Rede._bate_casa(s.ip, s.porta)
