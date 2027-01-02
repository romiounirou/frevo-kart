class_name TelaSaida extends TelaMapa
## De onde sair na cidade aberta: o último ponto em que se parou, alguns lugares prontos ou um toque em qualquer rua do mapa.
signal sai
var lista := []
const PRONTOS := [["Marco Zero", "zero"], ["Alto da Sé", "se"], ["Boa Viagem", "igrejinha"], ["Casa Forte", "matriz_casa_forte"], ["Jaqueira", "capela_jaqueira"]]
func _ready() -> void: super(); mp.escala = .045
func _process(d: float) -> void:
	super(d)
	if mp.c and lista.is_empty(): _enche(); _escolhe(0)
func _enche() -> void:
	var g: Dictionary = Mundo.guardado("cidade")
	if g.get("onde") is Array and g.onde.size() == 2 and g.onde[0] is float and g.onde[1] is float: lista.append(["Onde parei", Vector2(g.onde[0], g.onde[1]), ""])
	for q in PRONTOS:
		if mp.c.marcos.has(q[1]): var m: Dictionary = mp.c.marcos[q[1]]; lista.append([q[0], Vector2(m.x, m.z), q[1]])
func _escolhe(i: int) -> void:
	var e: Array = lista[i]; ponto = e[1]; sel = e[2]; nome = e[0]; var l := mp.c.de_kart(ponto, 420.0); onde = mp.c.onde(l[0]) if l.size() else ""
	mp.largada = ponto; _bot = 1; mp.voa(Rect2(ponto - Vector2.ONE * 420.0, Vector2.ONE * 840.0)); mp._redes()
func botoes() -> Array:
	var l := super(); l.append(["Sair daqui", ponto != Vector2.INF, func(): Jogo.lugar = ponto; sai.emit()])
	for i in lista.size(): l.append([lista[i][0], true, _escolhe.bind(i)])
	return l
## Os lugares prontos ficam no alto do painel, em duas colunas.
func _bx(i: int) -> Rect2:
	if i < 2: return super(i)
	var k := i - 2; var w := (PAINEL - 84.0) * .5; return Rect2(size.x - PAINEL + 36 + (k % 2) * (w + 12.0), 92 + (k / 2) * 50.0, w, 40)
func topo(x: float, y: float, _w: float) -> float: Des.letreiro(ov, Vector2(x, y), "De onde sair?", 36, Color.WHITE, Des.AZUL); return y + 50.0 + 50.0 * ceilf(lista.size() * .5)
func dica() -> String: return "Toque em qualquer rua do mapa. A cidade inteira está aberta, do Recife a Olinda."
