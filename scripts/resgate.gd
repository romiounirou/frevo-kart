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
var _ini := Time.get_ticks_msec(); var _tent := -99999; var _alvo := ""

## lugar: a posição na fila, a partir de 0; -1 para quem nunca assume.
func _init(lugar: int, despediu := false, sozinho := false) -> void:
	dono = sozinho; adeus = despediu; if lugar >= 0 and not dono: vez = lugar * VEZ + (0.0 if adeus else 4.0 if Rede.sala.get("codigo", "") != "" else 2.5)
func seg() -> float: return (Time.get_ticks_msec() - _ini) * .001
func anda() -> void:
	var ag := Time.get_ticks_msec(); var s := seg()
	if dono: if s > DESISTE: Rede.fim_do_resgate()
	if dono: return
	if Rede._tom and ag - _tent > (3500 if _alvo != "" else 15000): Rede._larga_fio()      # esta tentativa não deu em nada
	if s >= vez and not (Rede._tom and s < vez + 5.0 and (_alvo != "" or Rede._tom.na_internet().get("por", "") != "")): Rede.assume(); return      # se já está quase entrando em outra, espera um pouco mais
	if Rede._tom == null and Rede.sala.get("codigo", "") != "" and ag - _tent > 1500: _alvo = ""; _tent = ag; Rede._bate_codigo()
## Respondeu, na rede local, uma sala com o mesmo número da nossa.
func ouviu(s: Dictionary) -> void:
	if s.quem == Rede.selo(): return
	if dono:      # duas pessoas assumiram ao mesmo tempo: fica quem tem gente; se as duas estão sós, quem assumiu por último
		if s.gente < 2 and (s.era < Rede.era or s.era == Rede.era and s.quem < Rede.selo()): return
		Rede.viro_convidado(); if Rede.resgate: Rede.resgate.ouviu(s)
		return
	var x := "%s:%d" % [s.ip, s.porta]; if s.era < Rede.era or (Rede._tom and _alvo == x): return
	_alvo = x; _tent = Time.get_ticks_msec(); Rede._bate_casa(s.ip, s.porta)
