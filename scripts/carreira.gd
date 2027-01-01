class_name Carreira extends RefCounted
## Modo carreira: dez capítulos de quatro etapas. As etapas dão estrelas, cada duelo libera o rival vencido (e, em seis deles, uma peça especial), e as moedas de qualquer corrida abrem peças e pilotos.
## etapa: nome, modo, pista, moto (cilindrada), horário ("" = o da pista), texto, rival do duelo, peças do rival
const CAPS := [
	{"nome": "Concentração", "pista": "recife_antigo", "premio": "pil_capivara", "tx": "O bloco ainda está se juntando. Hora de aprender o caminho.", "e": [
		["Primeira saída", "rapida", "recife_antigo", 0, "", "Oito karts pelo Marco Zero."],
		["Troco miúdo", "moedas", "jaqueira", 0, "", "Dois minutos catando moeda em volta do parque."],
		["Contra o ponteiro", "tempo", "retornos", 0, "", "Você, três caldos de cana e o relógio."],
		["Duelo na Jaqueira", "duelo", "jaqueira", 1, "tarde", "A Capivara mora ali do lado e não tem pressa. Até a largada.", "capivara", {"corpo": "corpo_jangada", "roda": "roda_cravo", "asa": "asa_prancha"}]]},
	{"nome": "Saiu o bloco", "pista": "pontes", "premio": "pil_maestro", "tx": "A orquestra puxou a primeira nota. Ninguém mais anda devagar.", "e": [
		["Quatro pontes", "rapida", "pontes", 1, "", "Noite de Carnaval sobre o Capibaribe."],
		["Rua estreita", "eliminacao", "casa_forte", 1, "", "O último sai a cada vinte segundos."],
		["Bilheteria", "moedas", "derby", 1, "", "Da porta do cinema até a praça, juntando moeda."],
		["Duelo da orquestra", "duelo", "pontes", 1, "por", "O Maestro rege, acelera e ainda reclama do andamento.", "maestro", {"corpo": "corpo_besouro", "roda": "roda_branca", "asa": "asa_radiola"}]]},
	{"nome": "Prova final", "pista": "universitaria", "premio": "roda_neon", "tx": "O campus acorda cedo, e a prova é na rua.", "e": [
		["Aula inaugural", "rapida", "universitaria", 1, "", "Quatro retas, quatro esquinas e um riacho no caminho."],
		["Açude acima", "tempo", "apipucos", 1, "", "Três voltas pela ponte e pelo morro, com o sol baixando."],
		["Bandejão", "moedas", "universitaria", 1, "meio", "Dois minutos, uma fila de moedas e muita fome."],
		["Duelo do açude", "duelo", "apipucos", 1, "manha", "Quackbo patrulha essa água desde pequeno.", "quackbo", {"corpo": "corpo_jangada", "roda": "roda_cravo", "asa": "asa_radiola"}]]},
	{"nome": "Ladeira acima", "pista": "olinda", "premio": "pil_boi", "tx": "Em Olinda a rua sobe, vira e desce sem avisar.", "e": [
		["Alto da Sé", "rapida", "olinda", 1, "", "Sobe a São Francisco e despenca pela Rua do Amparo."],
		["Balão na orla", "batalha", "bairro_novo", 1, "", "Três balões por kart e um desvio por dentro do shopping."],
		["Descida cronometrada", "tempo", "ladeira_se", 1, "por", "Sobe a ladeira da Sé, despenca na Misericórdia, tudo contra o relógio."],
		["Duelo do Boi", "duelo", "olinda", 1, "noite", "O Bumba Meu Boi conhece cada pedra dessa ladeira.", "boi", {"corpo": "corpo_rolima", "roda": "roda_carroca", "asa": "asa_estandarte"}]]},
	{"nome": "Maré cheia", "pista": "boa_viagem", "premio": "corpo_flecha", "tx": "Reta longa, vento de lado e um tubarão no retrovisor.", "e": [
		["Beira-mar", "rapida", "boa_viagem", 1, "", "Da orla aos espigões da Conselheiro Aguiar."],
		["Sem retorno", "eliminacao", "via_mangue", 1, "", "Ponta a ponta na Via Mangue, com um a menos a cada vinte segundos."],
		["De uma cidade à outra", "rapida", "travessia", 1, "", "Quase oito quilômetros ao pôr do sol."],
		["Duelo do Tubarão", "duelo", "boa_viagem", 2, "por", "Ele é dono da orla. Pelo menos até hoje.", "tubarao", {"corpo": "corpo_flecha", "roda": "roda_neon", "asa": "asa_prancha"}]]},
	{"nome": "Reta grande", "pista": "caxanga", "premio": "asa_radiola", "tx": "Avenida larga, sinal aberto e vontade de passar todo mundo.", "e": [
		["Avenida Caxangá", "rapida", "caxanga", 1, "", "A reta mais famosa da cidade, do Cordeiro à BR-101."],
		["Teimosia", "batalha", "teimosa", 1, "", "Três balões por kart, entre a orla e as ruas dos pescadores."],
		["Canal aceso", "eliminacao", "agamenon", 2, "", "Um a menos a cada vinte segundos, dos dois lados do canal."],
		["Duelo na Caxangá", "duelo", "caxanga", 2, "por", "O Caboclo de Lança veio do interior só para essa reta.", "caboclo", {"corpo": "corpo_flecha", "roda": "roda_branca", "asa": "asa_estandarte"}]]},
	{"nome": "Coração do Recife", "pista": "ilha", "premio": "cor_barro", "tx": "Antes de virar cidade grande, tudo cabia entre o rio e o mar.", "e": [
		["Conexão rápida", "rapida", "ilha", 1, "", "Pontes, porto e casarões, numa volta pela ilha inteira."],
		["Volta no parque", "tempo", "treze_maio", 1, "", "Três voltas em torno do gradil azul, contra o relógio."],
		["Sombra de mangueira", "moedas", "rosa_silva", 1, "", "Dois minutos de moeda na avenida mais verde da Zona Norte."],
		["Duelo na ilha", "duelo", "ilha", 2, "noite", "A La Ursa quer dinheiro, e a rua inteira é dela.", "ursa", {"corpo": "corpo_buggy", "roda": "roda_carroca", "asa": "asa_radiola"}]]},
	{"nome": "Beira do cais", "pista": "novo_cais", "premio": "cor_neblina", "tx": "De um lado a cidade que vem aí. Do outro, a que descansa.", "e": [
		["Torres acesas", "rapida", "novo_cais", 2, "noite", "A praça nova, a maré e centenas de janelas ligadas."],
		["Entre as alamedas", "eliminacao", "santo_amaro", 1, "", "Rua estreita, lua alta e um a menos a cada vinte segundos."],
		["Maré baixa", "tempo", "novo_cais", 2, "", "Três voltas ao pôr do sol, sem ninguém na frente."],
		["Duelo da meia-noite", "duelo", "santo_amaro", 2, "", "O Galo da Madrugada chegou cedo demais. Ou tarde.", "galo", {"corpo": "corpo_flecha", "roda": "roda_neon", "asa": "asa_estandarte"}]]},
	{"nome": "Arrastão", "pista": "casa_forte", "premio": "pil_cangaceira", "tx": "Terça-feira gorda. Agora é hora de acelerar.", "e": [
		["Sombra boa", "rapida", "casa_forte", 2, "", "Casa Forte e Poço da Panela com o motor cheio."],
		["Conde da Boa Vista", "eliminacao", "derby", 2, "noite", "A avenida acesa e ninguém querendo ser o último."],
		["Guerra no mangue", "batalha", "retornos", 2, "", "Três balões e dois retornos."],
		["Duelo da Cangaceira", "duelo", "via_mangue", 2, "tarde", "Ela não pede passagem.", "cangaceira", {"corpo": "corpo_buggy", "roda": "roda_cravo", "asa": "asa_aerofolio"}]]},
	{"nome": "Quarta-feira ingrata", "pista": "travessia", "premio": "cor_ouro", "tx": "Acabou o Carnaval. Falta dizer isso ao Sahur.", "e": [
		["Último baque", "rapida", "recife_antigo", 2, "noite", "O Marco Zero de madrugada, sem ninguém tirando o pé."],
		["Moeda de ouro", "moedas", "boa_viagem", 2, "por", "Dois minutos, sete rivais e a orla inteira."],
		["Sé de noite", "rapida", "olinda", 2, "noite", "Ladeira, farol e pedra lisa."],
		["Duelo final", "duelo", "travessia", 2, "por", "Tung Tung Tung Sahur, do Marco Zero ao Alto da Sé.", "sahur", {"corpo": "corpo_flecha", "roda": "roda_sombrinha", "asa": "asa_sombrinha"}]]},
]
## Ordem em que as moedas abrem peças e pilotos: um a cada PRECO moedas juntadas, em qualquer modo. Os pilotos daqui também saem no duelo deles, o que vier primeiro.
const PRECO := 25
const FILA := ["cor_frevo", "roda_branca", "pil_quackbo", "asa_prancha", "corpo_rolima", "cor_mangue", "pil_tubarao", "asa_alfaia", "roda_cravo", "cor_caju", "corpo_buggy", "pil_caboclo", "asa_estandarte", "cor_mare", "roda_carroca", "pil_ursa", "asa_sombrinha", "corpo_besouro", "cor_goiaba", "roda_sombrinha", "pil_galo", "cor_noite", "corpo_jangada", "asa_vela", "cor_perola", "pil_sahur", "cor_grafite"]
const FILA_14 := ["cor_frevo", "roda_branca", "asa_prancha", "corpo_rolima", "cor_mangue", "asa_alfaia", "roda_cravo", "cor_caju", "corpo_buggy", "asa_estandarte", "cor_mare", "roda_carroca", "asa_sombrinha", "corpo_besouro", "cor_goiaba", "roda_sombrinha", "cor_noite", "corpo_jangada", "asa_vela", "cor_perola", "cor_grafite"]      # a ordem até a versão 1.4: quem já tinha a peça continua com ela
const TRANCADOS := ["capivara", "maestro", "quackbo", "boi", "tubarao", "caboclo", "ursa", "galo", "cangaceira", "sahur"]      # na ordem dos capítulos
const BONUS := [10, 8, 6, 5, 4, 3, 2, 1]
const NOTA_TEMPO := [.62, .74, .84]      # média da volta, em fração da velocidade do ritmo, para 1, 2 e 3 estrelas
static func est() -> Dictionary:
	if not Jogo.cfg.get("carreira") is Dictionary: Jogo.cfg.carreira = {}
	var c: Dictionary = Jogo.cfg.carreira
	if not c.get("estrelas") is Dictionary: c["estrelas"] = {}
	if not c.has("moedas"): c["moedas"] = 0
	if not c.get("tinha") is Array: c["tinha"] = FILA_14.slice(0, int(int(c.moedas) / float(PRECO)))
	return c
static func estrelas(c: int, e: int) -> int: return int(est().estrelas.get("%d.%d" % [c, e], 0))
static func soma() -> int:
	var n := 0
	for c in CAPS.size(): for e in CAPS[c].e.size(): n += estrelas(c, e)
	return n
static func maximo() -> int: return CAPS.size() * 12
static func moedas() -> int: return int(est().moedas)
static func aberta(c: int, e: int) -> bool:
	if e > 0: return aberta(c, 0) and estrelas(c, e - 1) > 0
	return c == 0 or estrelas(c - 1, CAPS[c - 1].e.size() - 1) > 0
static func fechado(c: int) -> bool: return estrelas(c, CAPS[c].e.size() - 1) > 0      # capítulo vencido
## onde a carreira parou: a primeira etapa aberta ainda sem estrela
static func proxima() -> Vector2i:
	for c in CAPS.size(): for e in CAPS[c].e.size(): if aberta(c, e) and estrelas(c, e) == 0: return Vector2i(c, e)
	return Vector2i(CAPS.size() - 1, 3)
## um piloto (pil_x) ou peça já foi liberado?
static func tem(id: String) -> bool:
	if Jogo.args.has("tudo") or Jogo.cfg.get("tudo", false) or id in Garagem.BASE.values(): return true
	var c := duelo_de(id); if c >= 0 and fechado(c): return true
	var i := FILA.find(id); if i < 0: return c < 0
	return moedas() >= (i + 1) * PRECO or id in est().tinha
## capítulo cujo duelo libera este piloto ou peça (-1 se só sai com moedas)
static func duelo_de(id: String) -> int:
	for c in CAPS.size(): if id in premios(c): return c
	return -1
static func premios(c: int) -> Array: var p := "pil_" + str(CAPS[c].e[3][6]); return [p] if CAPS[c].premio == p else [p, CAPS[c].premio]
## O mundo aberto se abre com o duelo do capítulo "Coração do Recife".
const CAP_LIVRE := 6
static func mundo() -> bool: return Jogo.args.has("tudo") or Jogo.cfg.get("tudo", false) or fechado(CAP_LIVRE)
static func piloto_livre(id: String) -> bool: return not id in TRANCADOS or tem("pil_" + id)
static func pilotos_livres() -> Array: return Jogo.PILOTOS.keys().filter(func(p: String): return piloto_livre(p))
## o que falta para liberar, em uma frase
static func falta(id: String) -> String:
	var c := duelo_de(id); var i := FILA.find(id); var n := (i + 1) * PRECO - moedas()
	if c >= 0: return "Vença o duelo do capítulo %d da carreira" % (c + 1) + ("." if i < 0 else " ou junte mais %s." % ("1 moeda" if n == 1 else "%d moedas" % n))
	return "Falta 1 moeda." if n == 1 else "Faltam %d moedas." % n
static func nome(id: String) -> String: return Jogo.PILOTOS[id.trim_prefix("pil_")][0] if id.begins_with("pil_") else Garagem.PECAS[id][0]
static func etapa() -> Array: return CAPS[Jogo.carreira.x].e[Jogo.carreira.y] if Jogo.carreira.x >= 0 else []
static func prepara(c: int, e: int) -> void:
	var q: Array = CAPS[c].e[e]; Jogo.carreira = Vector2i(c, e); Jogo.dois = false; Jogo.modo = "rapida" if q[1] == "duelo" else q[1]; Jogo.pista = q[2]; Jogo.classe = q[3]; Jogo.hora = q[4]
## Tempo que vale 1, 2 ou 3 estrelas, para um percurso de tantos metros
static func alvo(pista: String, ritmo: int, n: int) -> float: return floorf(float(Jogo.INFO[pista][3]) * float(Jogo.INFO[pista][4]) * 1000.0 / (float(Jogo.VEL[ritmo]) * float(NOTA_TEMPO[n - 1])))
## o que vale cada estrela, para o mapa
static func metas(c: int, e: int) -> Array:
	var q: Array = CAPS[c].e[e]
	if q[1] == "duelo": return [[3, "Chegue na frente"]]
	if q[1] == "tempo": return [3, 2, 1].map(func(n: int): return [n, "Até %s" % Jogo.tempo(alvo(q[2], q[3], n)).left(-3)])
	return [[3, "Termine em primeiro"], [2, "Termine em segundo"], [1, "Termine em terceiro"]]
static func nota(lugar: int, karts: int, tempo: float) -> int:
	if etapa().is_empty(): return 0
	if Jogo.modo == "tempo":
		for n in [3, 2, 1]: if tempo <= alvo(Jogo.pista, Jogo.classe, n): return n
		return 0
	if etapa()[1] == "duelo" or karts <= 2: return 3 if lugar == 1 else 0
	return maxi(0, 4 - lugar)
## Fecha as contas de uma corrida. Devolve estrelas, moedas ganhas e a lista do que foi liberado agora.
static func apura(lugar: int, karts: int, tempo: float, moe: int) -> Dictionary:
	var c := est(); var tudo := FILA.duplicate()
	for k in CAPS.size(): for p: String in premios(k): if not p in tudo: tudo.append(p)
	var antes := tudo.filter(func(i: String): return tem(i)); var n := nota(lugar, karts, tempo); var g := 2
	if Jogo.modo == "moedas": g = int(moe / 3.0)
	elif not Jogo.modo in ["tempo", "passeio", "livre"]: g = moe
	if Jogo.modo == "tempo": g = 4
	if karts > 1: g += int(BONUS[clampi(lugar - 1, 0, 7)])
	if n > 0:
		var ch := "%d.%d" % [Jogo.carreira.x, Jogo.carreira.y]; var a := int(c.estrelas.get(ch, 0))
		if n > a: c.estrelas[ch] = n; g += (n - a) * 5
	c.moedas = moedas() + g; var novos := tudo.filter(func(i: String): return tem(i) and not i in antes); Jogo.salva()
	return {"estrelas": n, "moedas": g, "novos": novos}
