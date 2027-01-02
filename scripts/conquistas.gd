class_name Conquistas
## Conquistas do jogo: uma lista só, que vale em qualquer aparelho e sem internet. As lojas (Game Center, Play Games, Steam) entram por scripts/lojas.gd.
## id: [nome, texto, contador, quanto, secreta]
const LISTA := {
	"primeira_corrida": ["Esquentando os tambores", "Termine uma corrida.", "corridas", 1, false],
	"primeira_vitoria": ["Abre alas", "Vença uma corrida.", "vitorias", 1, false],
	"dez_vitorias": ["Dono da rua", "Vença dez corridas.", "vitorias", 10, false],
	"cinquenta_vitorias": ["Rei do Carnaval", "Vença cinquenta corridas.", "vitorias", 50, false],
	"largada_turbo": ["Saiu na frente", "Largue com turbo.", "largadas", 1, false],
	"derrapagem": ["Arretado!", "Solte o turbo no terceiro nível de uma derrapagem.", "derrapagens", 1, false],
	"combo": ["Passo completo", "Emende cinco manobras sem deixar a sequência cair.", "combo", 5, false],
	"especiais": ["Frevo no pé", "Use vinte golpes especiais.", "especiais", 20, false],
	"pontaria": ["Mira de estilingue", "Acerte os rivais cinquenta vezes.", "acertos", 50, false],
	"recorde": ["Contra o ponteiro", "Bata o seu próprio recorde.", "recordes", 1, false],
	"copa": ["Taça na mão", "Vença uma copa.", "copas", 1, false],
	"quatro_copas": ["Quatro taças", "Vença as quatro copas.", "copas", 4, false],
	"primeiro_duelo": ["Saiu o bloco", "Vença o primeiro duelo da carreira.", "duelos", 1, false],
	"cinco_duelos": ["Meio de folia", "Vença cinco duelos da carreira.", "duelos", 5, false],
	"carreira": ["Quarta-feira de glória", "Vença os dez duelos da carreira.", "duelos", 10, false],
	"estrelas": ["Céu estrelado", "Junte as 120 estrelas da carreira.", "estrelas", 120, false],
	"pilotos": ["Bloco completo", "Libere todos os pilotos.", "pilotos", 18, false],
	"cidade": ["Conhece a cidade", "Termine uma corrida em cada circuito.", "pistas", 22, false],
	"cofrinho": ["Cofrinho de barro", "Junte quinhentas moedas.", "moedas", 500, false],
	"barro": ["Poeira na cara", "Vença uma corrida de Barro 300.", "vitoria_300", 1, false],
	"eliminacao": ["Último de pé", "Vença uma eliminação.", "vitoria_eliminacao", 1, false],
	"baloes": ["Nem um furo", "Vença uma batalha sem perder balão.", "vitoria_inteira", 1, false],
	"turista": ["Cartão-postal", "Visite todos os pontos famosos num passeio.", "passeios", 1, false],
	"companhia": ["Em boa companhia", "Termine uma corrida com dois jogadores.", "duplas", 1, false],
	"rua_livre": ["Sem contenção", "Entre no mundo aberto.", "mundo", 1, false],
	"sombrinhas_parque": ["Sombra no parque", "Ache as vinte sombrinhas do bairro do Parque 13 de Maio.", "sombrinhas_treze_maio", 20, false],
	"sombrinhas_ilha": ["Sombra na ilha", "Ache as vinte sombrinhas do Recife Antigo.", "sombrinhas_recife_antigo", 20, false],
	"entregas": ["Chegou quentinho", "Faça doze entregas no mundo aberto.", "entregas", 12, false],
	"rampas": ["Tirou o pé do chão", "Salte as dezoito rampas do mundo aberto.", "rampas", 18, false],
	"rodas": ["Abre a roda", "Derrape perto de dez rodas de frevo.", "rodas", 10, false],
	"rachas": ["Rei do pedaço", "Vença cinco rachas no mundo aberto.", "rachas", 5, false],
	"bairros": ["Filho da terra", "Complete tudo nos dois bairros do mundo aberto.", "bairros", 2, false],
	"cidade_dez": ["Pé na estrada", "Conheça dez bairros na cidade aberta.", "bairros_cidade", 10, false],
	"cidade_toda": ["De ponta a ponta", "Conheça os 126 bairros do Recife e de Olinda.", "bairros_cidade", 126, false],
	"guia": ["Guia da cidade", "Passe por todos os 44 lugares famosos da cidade aberta.", "lugares_cidade", 44, false],
	"passagem": ["Duas margens", "Atravesse de um bairro a outro sem voltar ao menu.", "passagens", 1, true],
	"mergulho": ["Banho de rio", "Caia na água no mundo aberto.", "mergulhos", 1, true],
	"caramelo": ["Amigo do caramelo", "Seja perseguido dez vezes pelo vira-lata.", "caramelo", 10, true],
	"calor": ["Cabeça quente", "Deixe o motor passar de 118 graus.", "fervura", 1, true],
	"rede": ["Gente na rua", "Termine uma corrida em rede com outra pessoa.", "redes", 1, false],
	"rede_vitoria": ["Taça da sala", "Vença uma corrida em rede.", "vitorias_rede", 1, false],
	"rede_vinte": ["Bloco dos amigos", "Termine vinte corridas em rede.", "redes", 20, false],
	"rede_dez": ["Rei da rede", "Vença dez corridas em rede.", "vitorias_rede", 10, false],
	"casa_cheia": ["Casa cheia", "Corra em rede com oito pessoas.", "salas_cheias", 1, false],
	"rede_volta": ["Caiu, levantou", "Perca a ligação no meio de uma corrida em rede e volte antes do fim.", "voltas_rede", 1, true],
}
static var ouvinte: Callable      # quem mostra o aviso na tela
static func est() -> Dictionary:
	if not Jogo.cfg.get("conquistas") is Dictionary: Jogo.cfg.conquistas = {}
	var c: Dictionary = Jogo.cfg.conquistas
	for k in ["feitas", "n", "vistos"]: if not c.get(k) is Dictionary: c[k] = {}
	return c
static func feita(id: String) -> bool: return est().feitas.has(id)
static func quantas() -> int: return est().feitas.size()
static func conta(ct: String) -> int: return int(est().n.get(ct, 0))
static func progresso(id: String) -> float: return 1.0 if feita(id) else clampf(float(conta(LISTA[id][2])) / float(LISTA[id][3]), 0.0, 1.0)
## o contador anda (soma) ou vai até um valor, sem nunca descer (marca)
static func soma(ct: String, q := 1) -> void: marca(ct, conta(ct) + q)
static func marca(ct: String, v: int) -> void:
	var e := est(); if v <= conta(ct): return
	e.n[ct] = v; var novas := []
	for id: String in LISTA:
		if LISTA[id][2] != ct or e.feitas.has(id): continue
		if v >= int(LISTA[id][3]): e.feitas[id] = 1; novas.append(id); Lojas.conquista(id)
		elif int(LISTA[id][3]) >= 5: Lojas.progresso(id, v, int(LISTA[id][3]))
	if novas.is_empty(): return
	Jogo.salva()
	if ouvinte.is_valid(): for id in novas: ouvinte.call(id)
## coisas diferentes uma da outra: circuitos corridos, copas vencidas
static func coleciona(ct: String, qual: String) -> void:
	var v: Dictionary = est().vistos
	if not v.get(ct) is Dictionary: v[ct] = {}
	v[ct][qual] = 1; marca(ct, v[ct].size())
## Fecha as contas de uma corrida; `c` é o juiz (corrida.gd).
static func corrida(c: Node) -> void:
	var eu: Kart = c.eu; var modo: String = Jogo.modo
	if modo in ["passeio", "livre"] or Jogo.args.get("auto", "conta") != "conta": return      # a máquina guiando num teste não ganha conquista, a não ser com --auto=conta
	soma("corridas"); if Jogo.dois: soma("duplas")
	if Jogo.pista != "rua": coleciona("pistas", Jogo.pista)
	if c.recorde_novo and modo == "tempo" and Jogo.tinha_recorde: soma("recordes")
	if not Jogo.dois and eu.lugar == 1 and not eu.fora_jogo and c.karts.size() > 1:
		soma("vitorias"); if Jogo.classe == 3: soma("vitoria_300")
		if modo == "eliminacao": soma("vitoria_eliminacao")
		if modo == "batalha" and eu.vidas >= 3: soma("vitoria_inteira")
	if c.rd: _rede(c.rd, eu)
	carreira(); Jogo.salva()
## Corrida em rede só conta quando havia outra pessoa na rua, e a vitória, quando foi a pessoa que guiou até o fim.
static func _rede(r: CorridaRede, eu: Kart) -> void:
	if r.gente < 2: return
	soma("redes"); if r.gente >= Rede.MAX: soma("salas_cheias")
	if eu.lugar == 1 and not eu.fora_jogo and not r.guiando: soma("vitorias_rede")
	if r.voltei: soma("voltas_rede")
## O que a carreira já rendeu. O modo secreto, que abre tudo, não conta.
static func carreira() -> void:
	var d := 0
	for i in Carreira.CAPS.size(): d += int(Carreira.fechado(i))
	marca("duelos", d); marca("estrelas", Carreira.soma())
	if not Jogo.cfg.get("tudo", false) and not Jogo.args.has("tudo"): marca("pilotos", Carreira.pilotos_livres().size())
