@tool
class_name Pista extends Node3D
## Carrega o traçado real (dados/pista_*.json), veste o cenário e responde consultas da corrida.

@export var id := "recife_antigo"
var J := {}
var n := 0
var L := 0.0
var passo := 2.0
var fechado := true
var pts := PackedVector3Array()
var dir := PackedVector3Array()
var nrm := PackedVector3Array()
var hw := PackedFloat32Array()
var linha := PackedFloat32Array()
var raio := PackedFloat32Array()
var par := PackedFloat32Array()
var calc := [2.2, 2.2]
var ambiente: Environment
var sol: DirectionalLight3D
var noite := 0.0
var raios := 0.0            # força dos raios de sol na tela
var molhado := 0.0
var _mat_agua: ShaderMaterial
var _lamp := PackedVector3Array(); var planos: Array[MeshInstance3D] = []      # a água e o fundo dela: na cidade inteira andam com quem joga
var _luzes: Array[OmniLight3D] = []
var _tl := 0.0

## elevação e azimute do sol, cores e clima de cada circuito
const CLIMA := {
	"recife_antigo": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.14, .44, .52), "fundo": Color(.05, .27, .42), "cl": .35, "onda": .5},
	"pontes": {"cb": 1.0, "cs": 1.15, "luz": [Color(.92,.98,1.12), Color(1.08,1.0,.90), 1.03, 1.16], "gr": 0.0, "el": 32.0, "az": -120.0, "sol": Color(.55, .68, 1.0), "e": .62, "topo": Color(.012, .022, .075), "hor": Color(.13, .11, .22), "nuv": Color(.16, .16, .27), "snuv": Color(.05, .055, .12), "cob": .40, "amb": 2.6, "fog": Color(.10, .09, .17), "fd": .0014, "noite": 1.0, "raso": Color(.05, .12, .13), "fundo": Color(.01, .03, .05), "cl": 1.2, "onda": .55, "estrelas": 1.0},
	"boa_viagem": {"cb": 1.12, "cs": 1.12, "luz": [Color(.95,1.0,1.05), Color(1.03,1.005,.95), 1.07, 1.12], "gr": .32, "el": 57.0, "az": 60.0, "sol": Color(1, .965, .88), "e": 1.95, "topo": Color(.07, .30, .72), "hor": Color(.66, .85, .95), "nuv": Color(1, 1, 1), "snuv": Color(.62, .71, .82), "cob": .42, "amb": 1.0, "fog": Color(.72, .86, .94), "fd": .0008, "noite": 0.0, "raso": Color(.22, .74, .68), "fundo": Color(.015, .23, .36), "cl": .75, "onda": 1.15},
	"olinda": {"cb": 1.02, "cs": 1.10, "luz": [Color(.96,.99,1.05), Color(1.05,1.0,.93), 1.07, 1.12], "gr": .40, "el": 43.0, "az": 72.0, "sol": Color(1, .93, .80), "e": 1.9, "topo": Color(.09, .32, .70), "hor": Color(.74, .87, .94), "nuv": Color(1, .99, .96), "snuv": Color(.62, .69, .80), "cob": .47, "amb": 1.0, "fog": Color(.78, .86, .90), "fd": .0008, "noite": 0.0, "raso": Color(.18, .62, .58), "fundo": Color(.015, .20, .32), "cl": .8, "onda": 1.1},
	"ladeira_se": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.18, .62, .58), "fundo": Color(.015, .20, .32), "cl": .8, "onda": 1.1},
	"via_mangue": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .55},
	"travessia": {"cb": .72, "cs": 1.75, "luz": [Color(.95,.95,1.10), Color(1.10,.99,.86), 1.07, 1.12], "gr": .80, "el": 9.5, "az": 104.0, "sol": Color(1, .58, .30), "e": 1.75, "topo": Color(.13, .17, .42), "hor": Color(1, .56, .33), "nuv": Color(1, .66, .48), "snuv": Color(.42, .30, .45), "cob": .52, "amb": 1.05, "fog": Color(.86, .52, .42), "fd": .0013, "noite": .55, "raso": Color(.14, .30, .32), "fundo": Color(.03, .09, .14), "cl": .8, "onda": .9},
	"jaqueira": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .5},
	"casa_forte": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .35, "onda": .5},
	"derby": {"cb": .72, "cs": 1.75, "luz": [Color(.95,.95,1.10), Color(1.10,.99,.86), 1.07, 1.12], "gr": .80, "el": 9.5, "az": 104.0, "sol": Color(1, .58, .30), "e": 1.75, "topo": Color(.13, .17, .42), "hor": Color(1, .56, .33), "nuv": Color(1, .66, .48), "snuv": Color(.42, .30, .45), "cob": .52, "amb": 1.05, "fog": Color(.86, .52, .42), "fd": .0013, "noite": .55, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .8, "onda": .5},
	"bairro_novo": {"cb": 1.12, "cs": 1.12, "luz": [Color(.95,1.0,1.05), Color(1.03,1.005,.95), 1.07, 1.12], "gr": .32, "el": 57.0, "az": 60.0, "sol": Color(1, .965, .88), "e": 1.95, "topo": Color(.07, .30, .72), "hor": Color(.66, .85, .95), "nuv": Color(1, 1, 1), "snuv": Color(.62, .71, .82), "cob": .42, "amb": 1.0, "fog": Color(.72, .86, .94), "fd": .0008, "noite": 0.0, "raso": Color(.22, .74, .68), "fundo": Color(.015, .23, .36), "cl": .75, "onda": 1.15},
	"caxanga": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .35, "onda": .5},
	"universitaria": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .5},
	"apipucos": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .5},
	"teimosa": {"cb": 1.12, "cs": 1.12, "luz": [Color(.95,1.0,1.05), Color(1.03,1.005,.95), 1.07, 1.12], "gr": .32, "el": 57.0, "az": 60.0, "sol": Color(1, .965, .88), "e": 1.95, "topo": Color(.07, .30, .72), "hor": Color(.66, .85, .95), "nuv": Color(1, 1, 1), "snuv": Color(.62, .71, .82), "cob": .42, "amb": 1.0, "fog": Color(.72, .86, .94), "fd": .0008, "noite": 0.0, "raso": Color(.22, .74, .68), "fundo": Color(.015, .23, .36), "cl": .75, "onda": 1.15},
	"agamenon": {"cb": .72, "cs": 1.75, "luz": [Color(.95,.95,1.10), Color(1.10,.99,.86), 1.07, 1.12], "gr": .80, "el": 9.5, "az": 104.0, "sol": Color(1, .58, .30), "e": 1.75, "topo": Color(.13, .17, .42), "hor": Color(1, .56, .33), "nuv": Color(1, .66, .48), "snuv": Color(.42, .30, .45), "cob": .52, "amb": 1.05, "fog": Color(.86, .52, .42), "fd": .0013, "noite": .55, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .8, "onda": .5},
	"santo_amaro": {"cb": .72, "cs": 1.75, "luz": [Color(.95,.95,1.10), Color(1.10,.99,.86), 1.07, 1.12], "gr": .80, "el": 9.5, "az": 104.0, "sol": Color(1, .58, .30), "e": 1.75, "topo": Color(.13, .17, .42), "hor": Color(1, .56, .33), "nuv": Color(1, .66, .48), "snuv": Color(.42, .30, .45), "cob": .52, "amb": 1.05, "fog": Color(.86, .52, .42), "fd": .0013, "noite": .55, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .8, "onda": .5},
	"rosa_silva": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .5},
	"novo_cais": {"cb": 1.12, "cs": 1.12, "luz": [Color(.95,1.0,1.05), Color(1.03,1.005,.95), 1.07, 1.12], "gr": .32, "el": 57.0, "az": 60.0, "sol": Color(1, .965, .88), "e": 1.95, "topo": Color(.07, .30, .72), "hor": Color(.66, .85, .95), "nuv": Color(1, 1, 1), "snuv": Color(.62, .71, .82), "cob": .42, "amb": 1.0, "fog": Color(.72, .86, .94), "fd": .0008, "noite": 0.0, "raso": Color(.21, .37, .28), "fundo": Color(.045, .16, .15), "cl": .6, "onda": 1.15},
	"treze_maio": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .5},
	"ilha": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.14, .44, .52), "fundo": Color(.05, .27, .42), "cl": .35, "onda": .5},
	"retornos": {"cb": 1.0, "cs": 1.10, "luz": [Color(.95,1.01,1.03), Color(1.05,1.0,.91), 1.07, 1.10], "gr": .50, "el": 36.0, "az": 78.0, "sol": Color(1, .93, .78), "e": 1.9, "topo": Color(.08, .31, .68), "hor": Color(.80, .88, .90), "nuv": Color(1, .98, .94), "snuv": Color(.62, .68, .78), "cob": .40, "amb": 1.0, "fog": Color(.80, .87, .88), "fd": .0008, "noite": 0.0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .7, "onda": .55},
	"rua": {"cb": .92, "cs": 1.35, "luz": [Color(.96,.98,1.06), Color(1.06,1.0,.90), 1.06, 1.12], "gr": .55, "el": 24.0, "az": 100.0, "sol": Color(1, .80, .55), "e": 1.75, "topo": Color(.13, .31, .62), "hor": Color(.98, .80, .60), "nuv": Color(1, .90, .78), "snuv": Color(.60, .55, .66), "cob": .50, "amb": .95, "fog": Color(.93, .76, .62), "fd": .00055, "noite": .0, "raso": Color(.20, .30, .20), "fundo": Color(.05, .13, .10), "cl": .35, "onda": .5},
}

## Horário da corrida: relógio, temperatura do ar e do asfalto (estimativas para um dia de verão no Recife), céu e posição do sol.
const HORAS := {
	"manha": {"nome": "Manhã", "rel": "8:30", "ar": 27.5, "asf": 37.0, "de": "via_mangue", "az": -80.0},
	"meio": {"nome": "Meio-dia", "rel": "12:00", "ar": 32.0, "asf": 58.0, "de": "boa_viagem", "az": 15.0},
	"tarde": {"nome": "Tarde", "rel": "16:00", "ar": 30.5, "asf": 47.0, "de": "recife_antigo", "az": 100.0},
	"por": {"nome": "Pôr do sol", "rel": "17:15", "ar": 28.5, "asf": 39.0, "de": "travessia", "az": 104.0},
	"noite": {"nome": "Noite", "rel": "20:30", "ar": 26.5, "asf": 29.0, "de": "pontes", "az": -120.0},
}
const HORA_PADRAO := {"recife_antigo": "por", "pontes": "noite", "boa_viagem": "meio", "olinda": "manha", "via_mangue": "manha", "travessia": "por", "jaqueira": "manha", "casa_forte": "tarde", "derby": "manha", "bairro_novo": "meio", "retornos": "tarde", "caxanga": "manha", "agamenon": "noite", "universitaria": "manha", "apipucos": "por", "teimosa": "manha", "santo_amaro": "noite", "rosa_silva": "manha", "novo_cais": "por", "treze_maio": "manha", "ilha": "tarde", "ladeira_se": "tarde", "rua": "tarde"}
var hora := "tarde"
var ar := 30.0
var asf := 45.0
var calor := 0.0                # 0 fresco, 1 sol a pino
func _clima() -> Dictionary:
	hora = Jogo.hora if not Engine.is_editor_hint() and HORAS.has(Jogo.hora) else HORA_PADRAO.get(id, "manha"); var h: Dictionary = HORAS[hora]; var c: Dictionary = CLIMA.get(id, CLIMA.rua).duplicate(); var de: String = h.de
	if hora == HORA_PADRAO.get(id, "") and ResourceLoader.exists("res://texturas/ceus/%s.hdr" % id): de = id
	else:
		for k in CLIMA[de]: if not k in ["raso", "fundo", "cl", "onda"]: c[k] = CLIMA[de][k]
		if not CLIMA[de].has("estrelas"): c.erase("estrelas")
	if palco != "":      # os palcos da abertura têm todos o mesmo céu e a mesma luz do Marco Zero
		de = "recife_antigo"; for k in CLIMA[de]: if not k in ["raso", "fundo", "cl", "onda"]: c[k] = CLIMA[de][k]
	if id == "rua" and J.get("mar", false): for k in ["raso", "fundo", "cl", "onda"]: c[k] = CLIMA.boa_viagem[k]      # na orla, a água é a do mar, e não a do rio
	c["ceu"] = de; c["giro"] = float(h.az) - float(CLIMA[de].az); c["az"] = h.az; ar = h.ar; asf = h.asf; calor = clampf((asf - 38.0) / 20.0, 0.0, 1.0); return c
## Hora dourada: perto do pôr do sol, nos trechos em que a rua real aponta para o poente e o sol não está tapado, a corrida fica em contraluz.
var dourado := 0.0
var _exp0 := 1.0
var _den0 := .001
var _brilho0 := .5
var _amb0 := 1.0
var _nev0 := .0045
func contraluz(frente: Vector3, d: float, ss: float, llat: float) -> float:
	var alvo := 0.0
	if hora in ["por", "tarde"]:
		var ds := sol.global_basis.z; var a := Vector2(frente.x, frente.z).normalized().dot(Vector2(ds.x, ds.z).normalized()); alvo = smoothstep(.70, .95, a) * (1.0 - .75 * sombra(ss, llat)) * (1.0 if hora == "por" else .45)
	dourado = lerpf(dourado, alvo, 1.0 - exp(-.7 * d)); return dourado
var _dou := -1.0
func aplica_dourado() -> void:
	if absf(dourado - _dou) < .002: return
	_dou = dourado
	RenderingServer.global_shader_parameter_set("dourado", dourado); var e := ambiente; e.glow_intensity = _brilho0 * (1.0 - .3 * dourado); e.tonemap_exposure = _exp0 * (1.0 - .07 * dourado); e.ambient_light_energy = _amb0 * (1.0 - .06 * dourado); e.fog_sun_scatter = .22 - .12 * dourado; e.volumetric_fog_density = _nev0 * (1.0 - .45 * dourado); e.fog_density = _den0 * (1.0 - .45 * dourado); sol.light_volumetric_fog_energy = 1.6 - .9 * dourado
## 1 quando aquele ponto da rua está na sombra de um prédio neste horário
func sombra(s: float, lat: float) -> float:
	if not J.has("sombra") or not J.sombra.has(hora): return 1.0 if hora == "noite" else 0.0
	var t: String = J.sombra[hora]; var i := int(ind(s) / float(J.passo_sombra)) * 3 + (0 if lat < -1.5 else 2 if lat > 1.5 else 1); return 1.0 if i < t.length() and t[i] == "1" else 0.0
var mundo: Mundo      # só no modo Mundo aberto: o bairro inteiro, sem contenções
var vida: Vida
var palco := ""       # pedaço curto de um circuito, usado na abertura (tools/13_palcos.py)
var _plateia: Array[Node3D] = []
func _ready() -> void:
	carrega(); monta()

func carrega() -> void:
	J = Jogo.obra.J if id == "rua" else Jogo.aberta.J if id == "cidade" else JSON.parse_string(FileAccess.get_file_as_string("res://dados/pista_%s.json" % id if palco == "" else "res://dados/abre_%s.json" % palco))      # "rua": a pista que o jogo ergueu na hora (scripts/obra.gd)
	n = J.x.size(); fechado = J.fechado; calc = J.get("calc", [2.2, 2.2]); passo = J.passo; L = J.comprimento if fechado else passo * (n - 1)
	if fechado: passo = L / n
	pts.resize(n); dir.resize(n); nrm.resize(n); hw.resize(n); linha.resize(n); raio.resize(n); par.resize(n)
	for i in n: pts[i] = Vector3(J.x[i], J.y[i], J.z[i]); hw[i] = J.hw[i]; linha[i] = J.linha[i]; raio[i] = J.raio[i]; par[i] = J.par[i]
	for i in n:
		var a := pts[viz(i - 1)]; var b := pts[viz(i + 1)]
		dir[i] = (b - a).normalized(); nrm[i] = Vector3(-(b - a).z, 0, (b - a).x).normalized()
	_mede_ladeiras()

## Aclives e declives, tirados do próprio traçado. cristas: onde a rua cai de repente e o kart salta. desnivel e rampa: altura total e a maior inclinação de verdade.
var cristas := PackedFloat32Array(); var desnivel := 0.0; var rampa := 0.0; var fundo := 0.0
func _mede_ladeiras() -> void:
	cristas.clear(); rampa = 0.0; var a := INF; var b := -INF; var q := maxi(1, roundi(4.0 / passo)); var pior := 0.0; var onde := -1
	for i in n:
		a = minf(a, pts[i].y); b = maxf(b, pts[i].y); var g := _grau(i, q); rampa = maxf(rampa, absf(g))
		if not fechado and (i < 6 * q or i > n - 6 * q): continue
		var c := _grau(i + 2 * q, q) - _grau(i - 2 * q, q)
		if c < -.11 and g <= .02:
			if c < pior: pior = c; onde = i
		elif onde >= 0: cristas.append(onde * passo); onde = -1; pior = 0.0
	fundo = a; desnivel = b - a
func _grau(i: int, q: int) -> float: return (pts[viz(i + q)].y - pts[viz(i - q)].y) / (2.0 * q * passo)
func crista_em(s0: float, s1: float) -> bool:
	for c in cristas: if s0 < c and c <= s1: return true
	return false
func viz(i: int) -> int: return posmod(i, n) if fechado else clampi(i, 0, n - 1)
func ind(s: float) -> int: return viz(int(floor(s / passo)))
func enrola(s: float) -> float: return fposmod(s, L) if fechado else clampf(s, 0.0, L)
func _f(a: PackedFloat32Array, s: float) -> float:
	var q := s / passo; var i := int(floor(q)); return lerpf(a[viz(i)], a[viz(i + 1)], q - i)
func meia(s: float) -> float: return _f(hw, s)
## até onde o kart pode ir para cada lado (meia largura + calçada - folga do corpo)
func limite(s: float, lado: float) -> float: return _f(hw, s) + float(calc[0 if lado < 0.0 else 1]) - 1.15
func linha_em(s: float) -> float: return _f(linha, s)
func raio_em(s: float) -> float: return _f(raio, s)
func direcao(s: float) -> Vector3:
	var q := s / passo; var i := int(floor(q)); return dir[viz(i)].lerp(dir[viz(i + 1)], q - i).normalized()
func ponto(s: float, lat := 0.0) -> Vector3:
	var q := s / passo; var i := int(floor(q)); var f := q - i; var a := viz(i); var b := viz(i + 1)
	return pts[a].lerp(pts[b], f) + nrm[a].lerp(nrm[b], f).normalized() * lat
func base_em(s: float, lat := 0.0) -> Transform3D:
	var d := direcao(s); var r := Vector3(-d.z, 0, d.x).normalized(); var u := r.cross(d).normalized()
	return Transform3D(Basis(r, u, -d), ponto(s, lat))
## devolve (s, lateral, altura) do ponto mais próximo, procurando a partir do índice dado
func projeta(p: Vector3, i0: int, jan := 7) -> Vector3:
	var mi := i0; var md := 1e12
	for k in range(-jan, jan + 1):
		var i := viz(i0 + k); var dx := p.x - pts[i].x; var dz := p.z - pts[i].z; var d := dx * dx + dz * dz
		if d < md: md = d; mi = i
	return _projeta_em(p, mi)
## O mesmo para quem anda de passo em passo e nunca se afasta do índice: desce até o ponto mais próximo, dois ou três testes em vez de quinze.
func projeta_perto(p: Vector3, i0: int) -> Vector3:
	var mi := viz(i0); var q := pts[mi]; var x := p.x; var z := p.z; var md := (x - q.x) * (x - q.x) + (z - q.z) * (z - q.z); var andou := false
	for k in 7:
		var i := viz(mi + 1); if i == mi: break
		q = pts[i]; var d := (x - q.x) * (x - q.x) + (z - q.z) * (z - q.z)
		if d >= md: break
		md = d; mi = i; andou = true
	if not andou:
		for k in 7:
			var i := viz(mi - 1); if i == mi: break
			q = pts[i]; var d := (x - q.x) * (x - q.x) + (z - q.z) * (z - q.z)
			if d >= md: break
			md = d; mi = i
	return _projeta_em(p, mi)
func _projeta_em(p: Vector3, mi: int) -> Vector3:
	var o := Vector3(p.x - pts[mi].x, 0, p.z - pts[mi].z); var t := dir[mi]; var h := Vector2(t.x, t.z).length()
	var av := (o.x * t.x + o.z * t.z) / maxf(h * h, .01) ; var s := mi * passo + clampf(av * h, -passo, passo)
	if not fechado: s = clampf(s, 0.0, L)
	var q := s / passo; var i := int(floor(q)); var f := q - i; var a := viz(i); var b := viz(i + 1); var m := pts[a].lerp(pts[b], f); var r := nrm[a].lerp(nrm[b], f).normalized()
	return Vector3(enrola(s), (p.x - m.x) * r.x + (p.z - m.z) * r.z, m.y)
func indice_global(p: Vector3) -> int:
	var mi := 0; var md := 1e12
	for i in n:
		var d := Vector2(p.x - pts[i].x, p.z - pts[i].z).length_squared()
		if d < md: md = d; mi = i
	return mi
func rua(s: float) -> String:
	var i := ind(s); var r := ""
	for q in J.ruas:
		if int(q[0]) <= i: r = q[1]
		else: break
	return r

# ---------------------------------------------------------------- cenário
func monta() -> void:
	if id == "rua": add_child(Jogo.obra.cenario())
	for f in get_children():
		if f.name.begins_with("Cenario") and id != "rua": Visual.veste(f)
	var c := _clima(); noite = c.noite
	RenderingServer.global_shader_parameter_set("noite", noite)
	raios = c.gr; molhado = .55 if id == "pontes" and hora == "noite" else .0; RenderingServer.global_shader_parameter_set("calor", calor); RenderingServer.global_shader_parameter_set("molhado", molhado)
	if not Engine.is_editor_hint() and Jogo.modo == "livre" and (id == "cidade" or Mundo.existe(id)): mundo = MundoCidade.new() if id == "cidade" else Mundo.new(); add_child(mundo); mundo.monta(self)
	_ceu(c); _agua(c); _barcos(); _placas(); _povoa(); _alcances()
	if noite > .1 and not Engine.is_editor_hint():
		for i in (6 if Jogo.cfg.qualidade == 0 else 12):
			var o := OmniLight3D.new(); o.light_color = Color(1, .74, .42); o.omni_range = 23.0; o.light_energy = 0.0; o.omni_attenuation = 1.15; o.shadow_enabled = false; o.light_specular = .6; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(o); _luzes.append(o)

## Tudo o que muda de quantidade com a qualidade fica num só ramo, refeito quando a pessoa troca de nível.
var _pai: Node3D
func _povoa() -> void:
	if _pai: remove_child(_pai); _pai.queue_free()
	_pai = Node3D.new(); _pai.name = "Povo"; add_child(_pai); _lamp.clear(); _dono.clear(); _instancias(); if mundo == null: _publico()
	_chao_vivo(); vida = null; if not Engine.is_editor_hint() and palco == "": vida = VidaCidade.new(self) if mundo is MundoCidade else Vida.new(self); _pai.add_child(vida)
## Até onde se veem os frisos, grades e letreiros dos prédios, separados por tools/importa_pista.gd: daí em diante têm menos de um ponto na tela. Quatro qualidades no computador, quatro no celular.
const PERTO := {"miudo": [160.0, 280.0, 450.0, 600.0, 100.0, 160.0, 320.0, 600.0], "medio": [260.0, 420.0, 700.0, 900.0, 160.0, 260.0, 500.0, 900.0], "letra": [180.0, 300.0, 450.0, 600.0, 120.0, 180.0, 340.0, 600.0]}
## As outras partes, só no celular. Zero: sem limite.
const CEL := {"predio": [520.0, 800.0, 0.0, 0.0], "muro": [170.0, 280.0, 450.0, 0.0], "enfeite": [130.0, 220.0, 380.0, 0.0], "fios": [90.0, 170.0, 300.0, 0.0], "abrigo": [200.0, 320.0, 0.0, 0.0], "barreira": [300.0, 450.0, 0.0, 0.0], "meiofio": [220.0, 350.0, 0.0, 0.0], "corrimao": [220.0, 350.0, 600.0, 0.0], "mureta": [320.0, 480.0, 0.0, 0.0], "deck": [260.0, 420.0, 700.0, 0.0], "leste": [450.0, 700.0, 0.0, 0.0], "alca": [450.0, 700.0, 0.0, 0.0], "dossel": [600.0, 900.0, 0.0, 0.0], "chao": [900.0, 1400.0, 0.0, 0.0], "pista": [900.0, 1400.0, 0.0, 0.0]}
## No celular, miudezas e quadras distantes deixam de ser desenhadas: os prédios de longe têm malha própria.
func _alcances() -> void:
	var tl := not Engine.is_editor_hint() and not Jogo.avancado() and _q() < 2      # a torre de Brennand vem em dois detalhes no mesmo modelo
	for t: Node3D in find_children("marco_cristal*", "Node3D", true, false): t.visible = String(t.name).ends_with("_leve") == tl
	if Engine.is_editor_hint(): return
	var cel := not Jogo.avancado()
	for g: String in PERTO:
		for m: GeometryInstance3D in find_children(g + "_*", "GeometryInstance3D", true, false):
			m.visibility_range_end = PERTO[g][_q() + (4 if cel else 0)]; m.visibility_range_end_margin = 8.0
			if cel: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _q() > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not cel: return
	var A := CEL
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var k := String(m.name).split("_")[0].rstrip("0123456789L"); if k.begins_with("alca"): k = "alca"
		if A.has(k): m.visibility_range_end = A[k][_q()]; m.visibility_range_end_margin = 15.0
		if k in ["muro", "enfeite", "fios", "meiofio", "chao", "deck", "leste"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _q() > 1 and k != "chao" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func muda_qualidade() -> void:
	_luz_q(); _povoa(); _alcances(); if mundo: mundo._alcances()
	Visual.ajusta_shader(_mat_agua); _mat_agua.set_shader_parameter("passos", [0, 10, 18, 26][_q()])
func _q() -> int: return 2 if Engine.is_editor_hint() else int(Jogo.cfg.qualidade)
func _luz_q() -> void:
	var q := _q(); var mv := not Engine.is_editor_hint() and not Jogo.avancado(); var e := ambiente
	sol.directional_shadow_mode = (DirectionalLight3D.SHADOW_ORTHOGONAL if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS) if mv else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q > 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = ([45.0, 60.0, 110.0, 180.0] if mv else [65.0, 95.0, 200.0, 320.0])[q]; sol.directional_shadow_split_1 = .06 if q > 1 and not mv else .22; sol.directional_shadow_split_2 = .18 if not mv else .4; sol.directional_shadow_split_3 = .45 if not mv else .7; sol.directional_shadow_blend_splits = not mv or q > 1
	if mundo and q == 2 and not mv: sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sol.directional_shadow_max_distance = 150.0; sol.directional_shadow_split_1 = .16      # na cidade aberta tudo é desenhado de novo para cada fatia de sombra
	sol.light_angular_distance = 0.0; sol.shadow_blur = .6 if Engine.is_editor_hint() else Jogo.sombra()[1]      # a penumbra variável do motor sorteia por pixel e salpica todo o chão ensolarado: a daqui é fixa e curta
	e.glow_enabled = q > (1 if mv else 0); if mv: return      # o resto só existe no renderizador do computador
	e.ssao_enabled = q > 0; RenderingServer.environment_set_ssao_quality([0, 1, 2, 2][q] as RenderingServer.EnvironmentSSAOQuality, q < 3, .5, 2, 50.0, 220.0)
	e.ssil_enabled = q > 2; e.ssr_enabled = q > 2; e.sdfgi_enabled = q > 2; e.volumetric_fog_enabled = q > 1
func _ceu(c: Dictionary) -> void:
	sol = DirectionalLight3D.new(); add_child(sol)
	sol.rotation = Vector3(-deg_to_rad(c.el), -deg_to_rad(c.az), 0)
	sol.light_color = c.sol; sol.light_energy = c.e; sol.light_angular_distance = .5; sol.shadow_enabled = true
	sol.shadow_bias = .04; sol.shadow_normal_bias = 1.2; sol.directional_shadow_fade_start = .85
	sol.light_volumetric_fog_energy = 1.6; sol.light_indirect_energy = 1.15
	var m: ShaderMaterial = Visual.material("ceu").duplicate(); var nome := {"cor_sol": c.sol, "brilho": c.cb, "satur": c.cs, "estrelas": c.get("estrelas", 0.0), "chao": c.fog * .55, "hdr": load("res://texturas/ceus/%s.hdr" % c.ceu), "giro": deg_to_rad(c.giro)}
	if c.get("estrelas", 0.0) > 0.0: nome["astros"] = load("res://texturas/ceus/astros.png"); nome["lua"] = load("res://texturas/ceus/lua.png")
	for k in nome: m.set_shader_parameter(k, nome[k])
	var ceu := Sky.new(); ceu.sky_material = m; ceu.radiance_size = Sky.RADIANCE_SIZE_256 if _q() > 1 else Sky.RADIANCE_SIZE_128; ceu.process_mode = Sky.PROCESS_MODE_QUALITY
	var e := Environment.new(); ambiente = e; _luz_q()
	e.background_mode = Environment.BG_SKY; e.sky = ceu; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = c.amb; e.ambient_light_sky_contribution = .5; e.ambient_light_color = (c.hor as Color).lerp(Color(1, .96, .90), .6) if noite < .9 else Color(.40, .43, .66)
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.0 if noite < .9 else 2.15; e.tonemap_white = 5.5
	e.glow_intensity = .55 if noite < .5 else .85; e.glow_bloom = .04; e.glow_hdr_threshold = 1.05; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if noite < .5 else Environment.GLOW_BLEND_MODE_SCREEN
	e.ssao_radius = 1.5; e.ssao_intensity = 2.6; e.ssao_power = 1.45; e.ssao_detail = .7; e.ssao_light_affect = .15; e.ssao_ao_channel_affect = .4
	e.ssr_max_steps = 48; e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = .35; e.sdfgi_use_occlusion = true; e.sdfgi_energy = 1.0
	e.fog_enabled = true; e.fog_light_color = c.fog; e.fog_density = c.fd; e.fog_sky_affect = 0.0; e.fog_sun_scatter = .22; e.fog_aerial_perspective = .35; e.fog_light_energy = 1.0 if noite < .9 else .6
	e.volumetric_fog_density = .0045 if noite < .5 else .013; e.volumetric_fog_albedo = c.fog.lerp(Color.WHITE, .4); e.volumetric_fog_length = 110.0; e.volumetric_fog_detail_spread = 1.6; e.volumetric_fog_gi_inject = .6; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_anisotropy = .55; e.volumetric_fog_ambient_inject = .15
	e.fog_height = 1.5; e.fog_height_density = .010 if id in ["via_mangue", "retornos"] else .003; e.adjustment_enabled = true; e.adjustment_color_correction = _lut(c.luz)
	if hora in ["por", "tarde"]: e.glow_intensity = .42; e.glow_bloom = .0; e.glow_hdr_threshold = 1.35; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	luz_geral()
	_den0 = e.fog_density; _brilho0 = e.glow_intensity; _exp0 = e.tonemap_exposure; _amb0 = e.ambient_light_energy; _nev0 = e.volumetric_fog_density; RenderingServer.global_shader_parameter_set("dourado", 0.0)
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var at := CameraAttributesPractical.new(); w.camera_attributes = at
## Direção e cor do sol e da sombra que os shaders do cenário leem. A abertura chama de novo a cada troca de palco.
func luz_geral() -> void:
	var e := ambiente; RenderingServer.global_shader_parameter_set("sol_dir", sol.basis.z); var sc := sol.light_color.srgb_to_linear() * sol.light_energy; var ac := e.ambient_light_color.srgb_to_linear() * float(e.ambient_light_energy) * .8; RenderingServer.global_shader_parameter_set("sol_cor", Vector3(sc.r, sc.g, sc.b)); RenderingServer.global_shader_parameter_set("amb_cor", Vector3(ac.r, ac.g, ac.b))
## correção de cor: tabela 3D (32 x 32 x 32) com tom das sombras, tom das luzes, contraste em S e saturação próprios de cada circuito
func _lut(l: Array) -> ImageTexture3D:
	var n3 := 32; var im: Array[Image] = []; var so: Color = l[0]; var al: Color = l[1]
	for b in n3:
		var d := PackedByteArray(); d.resize(n3 * n3 * 3); var i := 0
		for g in n3:
			for r in n3:
				var c := Vector3(r, g, b) / float(n3 - 1); var y := c.dot(Vector3(.299, .587, .114)); var t := smoothstep(.12, .82, y)
				c = Vector3(c.x * lerpf(so.r, al.r, t), c.y * lerpf(so.g, al.g, t), c.z * lerpf(so.b, al.b, t)); y = c.dot(Vector3(.299, .587, .114)); var s2: float = l[3] * lerpf(1.10, .92, smoothstep(.0, .75, maxf(c.x, maxf(c.y, c.z)) - minf(c.x, minf(c.y, c.z)))); c = Vector3(y, y, y) + (c - Vector3(y, y, y)) * s2
				for k in 3: var v := clampf(c[k], 0.0, 1.0); v = lerpf(v, v * v * (3.0 - 2.0 * v), (l[2] - 1.0) * 3.0); d[i] = int(clampf(v, 0.0, 1.0) * 255.0 + .5); i += 1
		im.append(Image.create_from_data(n3, n3, false, Image.FORMAT_RGB8, d))
	var tx := ImageTexture3D.new(); tx.create(Image.FORMAT_RGB8, n3, n3, n3, false, im); return tx
## liga os reflexos planares de uma câmera: água na qualidade Alta, água e rua molhada na Ultra (em pista molhada a rua tem prioridade)
func liga_reflexos(cam: CameraKart, pai: Node) -> void:
	var q := _q(); if q < 2 or not Jogo.avancado() or DisplayServer.get_name() == "headless" or Jogo.args.has("sem_reflexo"): return
	var rua := molhado > .1; var lista := ["rua", "agua"] if q > 2 and rua else ["rua"] if rua else ["agua"]
	for t: String in lista:
		var r := Reflexo.new(cam, .5 if q == 2 else .75, get_world_3d(), ambiente); pai.add_child(r); cam.reflexos.append(r); r.name = "reflexo_" + t
		for m in ([_mat_agua] if t == "agua" else [Visual.material("pista"), _mat_poca]): if m: m.set_shader_parameter("espelho", r.get_texture()); m.set_shader_parameter("tem_espelho", 1.0)
		if t == "rua": cam.reflexo_rua = r
		else: r.agua = _mat_agua
static var _mat_poca: ShaderMaterial
static func material_poca() -> ShaderMaterial:
	_mat_poca = ShaderMaterial.new(); _mat_poca.shader = load("res://shaders/poca.gdshader"); _mat_poca.set_shader_parameter("ondas", load("res://texturas/agua_nor.png")); _mat_poca.set_shader_parameter("ruido", load("res://texturas/ruido.png")); return _mat_poca
func _exit_tree() -> void: apaga_espelhos()
func apaga_espelhos() -> void:
	if _mat_agua: _mat_agua.set_shader_parameter("tem_espelho", 0.0); _mat_agua.set_shader_parameter("espelho", null)
	for m in [Visual.material("pista"), _mat_poca]: if m: m.set_shader_parameter("tem_espelho", 0.0); m.set_shader_parameter("espelho", null)
func _agua(c: Dictionary) -> void:
	var a := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); a.mesh = pm; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var riacho: ShaderMaterial = Visual.material("agua"); var m: ShaderMaterial = riacho.duplicate()
	for x: ShaderMaterial in [riacho, m]:      # o riacho das ruas erguidas na hora tem a cor do rio
		x.set_shader_parameter("raso", c.raso); x.set_shader_parameter("fundo", c.fundo); x.set_shader_parameter("clareza", c.cl); x.set_shader_parameter("onda", c.onda); x.set_shader_parameter("passos", [0, 10, 18, 26][_q()]); x.set_shader_parameter("espuma", 1.0 if id == "boa_viagem" or J.get("mar", false) else .6)
	Visual.ajusta_shader(m); _mat_agua = m; a.layers = Reflexo.CAMADA; a.material_override = m; a.position.y = .02; add_child(a)
	var f := MeshInstance3D.new(); var p2 := PlaneMesh.new(); p2.size = Vector2(9000, 9000); f.mesh = p2; f.position.y = -4.0; var mf := StandardMaterial3D.new(); mf.albedo_color = c.fundo.lerp(Color(.35, .32, .22), .35); mf.roughness = 1.0; f.material_override = mf; add_child(f); planos = [a, f]
func multi(malha: Mesh, T: Array, vis := 0.0, sombra := true, mat: Material = null, de := 0.0) -> void:
	var g := {}
	for t: Transform3D in T:
		var k := Vector2i(floori(t.origin.x / 170.0), floori(t.origin.z / 170.0))
		if not g.has(k): g[k] = []
		g[k].append(t)
	for k in g:
		var l: Array = g[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha; mm.instance_count = l.size()
		var o := Vector3((k.x + .5) * 170.0, 0, (k.y + .5) * 170.0)
		for i in l.size(): mm.set_instance_transform(i, Transform3D(l[i].basis, l[i].origin - o))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o
		if vis > 0.0: mi.visibility_range_end = vis + 120.0 if mundo == null else minf(vis + 120.0, [200.0, 240.0, 270.0, 380.0][_q()]); mi.visibility_range_end_margin = 20.0
		if de > 0.0: mi.visibility_range_begin = de
		if not sombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mat: mi.material_override = mat
		(_pai if _pai else self).add_child(mi)
func _instancias() -> void:
	var g := {}
	for q in J.inst + (mundo.arvores() if mundo else []):
		var o := Vector3(q[1], q[3], q[2]); var b := Basis(Vector3.UP, q[5]).scaled(Vector3.ONE * float(q[4])); var k := _especie(q[0], o)
		if not g.has(k): g[k] = []
		g[k].append(Transform3D(b, o))
		match q[0]:
			"poste": _lamp.append(o + b * Vector3(1.9, 7.6, 0))
			"poste_colonial": _lamp.append(o + Vector3(0, 3.6, 0))
			"poste_ponte": _lamp.append(o + Vector3(0, 4.6, 0))
			"poste_duplo": _lamp.append(o + b * Vector3(1.9, 8.7, 0))
	var arv := ["mangue_a", "mangue_b", "baoba"]
	for k: String in g.keys():
		if ResourceLoader.exists("res://modelos/obj_%s_l.glb" % k): _planta(k, g[k]); g.erase(k)
	_canteiros()
	for k in g: multi(Visual.malha("obj_" + k), g[k], [520.0, 900.0, 0.0, 0.0][_q()] if k in arv else [120.0, 180.0, 260.0, 260.0][_q()], _q() > 1 or k in arv or k == "boneco")
## Cada tipo do mapa vira uma espécie de verdade, escolhida pela posição: assim nenhuma rua fica com a mesma árvore repetida.
const ESPECIES := {"arvore": ["arvore", "castanhola", "arvore", "ficus", "flamboyant", "arvore", "castanhola"], "coqueiro": ["coqueiro", "coqueiro_b", "coqueiro_c", "coqueiro"], "mangueira": ["mangueira", "mangueira", "ficus"]}
static func _sorte(p: Vector3) -> int: return absi(int(floorf(p.x * 7.3) * 73.0 + floorf(p.z * 5.1) * 179.0))
func _especie(k: String, p: Vector3) -> String:
	if not ESPECIES.has(k): return k
	var l: Array = ESPECIES[k]; return l[_sorte(p) % l.size()]
## De perto, a planta cheia; de longe (e sempre nas qualidades do celular), a leve.
func _planta(k: String, T: Array) -> void:
	if _q() < 2: multi(Visual.malha("obj_%s_l" % k), T, [420.0, 800.0][_q()], false); return
	var perto: float = 190.0 if _q() == 2 else 260.0
	multi(Visual.malha("obj_" + k), T, perto - 120.0); multi(Visual.malha("obj_%s_l" % k), T, 0.0, _q() > 2, null, perto)
## Canteiro no pé das árvores perto da pista: moita podada, moita florida e touceira.
func _canteiros() -> void:
	var q := _q(); if q == 0: return
	var perto := {}; for i in range(0, n, 4): perto[Vector2i(floori(pts[i].x / 24.0), floori(pts[i].z / 24.0))] = true
	var g := [[], [], []]; var r := RandomNumberGenerator.new(); var dens: float = [0.0, .35, .75, 1.0][q]
	for v in J.inst:
		if not v[0] in VERDES or str(v[0]).begins_with("mangue_"): continue
		var o := Vector3(v[1], v[3], v[2]); var c := Vector2i(floori(o.x / 24.0), floori(o.z / 24.0)); var ok := false
		for a in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]: ok = ok or perto.has(c + a)
		r.seed = _sorte(o) + 1
		if not ok or r.randf() > dens * .62: continue
		var tipo := r.randi() % 3; var m := r.randi_range(3, 5); var gi := r.randf() * TAU
		for i in m:
			var a := gi + i * TAU / m; var t := tipo if r.randf() < .75 else r.randi() % 3
			g[t].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.62, .95)), o + Vector3(cos(a), 0, sin(a)) * (.62 if v[0] != "imperial" else .85)))
	for t in 3: if g[t].size(): multi(Visual.malha("obj_arbusto_%d" % t), g[t], [0.0, 1.0, 20.0, 60.0][q], q > 2)
const GESTOS := [4, 0, 1, 3, 2, 5, 6, 0, 1, 2]
func _gente(i: int) -> ShaderMaterial: var m: ShaderMaterial = Visual.material("gente").duplicate(); m.set_shader_parameter("gesto", GESTOS[i]); return m
func _publico() -> void:
	var g := GESTOS.map(func(_x): return []); var r := RandomNumberGenerator.new(); r.seed = 5; var lim: int = [350, 700, 1300, 1800][_q()]; var pl: int = maxi(1, ceili(float(J.publico.size()) / lim)); var c := 0
	for q in J.publico:
		c += 1
		if c % pl: continue
		var e := r.randf_range(.92, 1.1); g[r.randi() % GESTOS.size()].append(Transform3D(Basis(Vector3.UP, float(q[3]) + PI + r.randf_range(-.4, .4)).scaled(Vector3.ONE * e), Vector3(q[0], q[1], q[2])))
	var jau := _pai.get_child_count(); _plateia.clear()
	for i in GESTOS.size():
		if g[i].size(): multi(Visual.malha("obj_publico_%d" % i), g[i], [20.0, 45.0, 60.0, 90.0][_q()], _q() > 1, _gente(i))
	for i in range(jau, _pai.get_child_count()): _plateia.append(_pai.get_child(i))
func plateia(v: bool) -> void: for q in _plateia: if is_instance_valid(q): q.visible = v
## Capim no pé das barreiras, folhas debaixo das árvores, papel picado nas ladeiras e tampas de bueiro.
const VERDES := ["arvore", "mangueira", "coqueiro", "imperial", "baoba", "mangue_a", "mangue_b"]
func _chao_vivo() -> void:
	if id == "cidade": return      # aqui o circuito é só um ponto de partida: capim e bueiro nasceriam no meio da rua
	var r := RandomNumberGenerator.new(); r.seed = 21; var q := _q(); var verde := {}; var festa := id in ["olinda", "ladeira_se", "recife_antigo", "casa_forte"]; var cap := [[], []]; var fol := [[], []]; var bu := []; var dens: float = [.30, .55, .9, 1.2][q]
	for v in J.inst: if v[0] in VERDES: verde[Vector2i(floori(float(v[1]) / 12.0), floori(float(v[2]) / 12.0))] = v[0] != "coqueiro"
	for i in n:
		var c := Vector2i(floori(pts[i].x / 12.0), floori(pts[i].z / 12.0)); var tem := verde.has(c); var folhosa := false
		for a in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]: if verde.has(c + a): tem = true; folhosa = folhosa or verde[c + a]
		for l in [-1.0, 1.0]:
			var cl: float = calc[0 if l < 0.0 else 1]; var g := Basis(Vector3.UP, r.randf() * TAU)
			if r.randf() < dens * (.75 if tem else .22): var la: float = l * (hw[i] + (cl - r.randf_range(.10, .30) if r.randf() < .72 or cl < 1.0 else -.03)); cap[r.randi() % 2].append(Transform3D(g * Basis.from_scale(Vector3.ONE * r.randf_range(.6, 1.35)), pts[i] + nrm[i] * la + Vector3(0, .16 if absf(la) > hw[i] else .0, 0) + dir[i] * r.randf_range(-1, 1)))
			if folhosa and r.randf() < dens * .30: var la: float = l * (hw[i] + r.randf_range(-1.2, cl - .5)); fol[0].append(Transform3D(base_em(i * passo).basis * g, pts[i] + nrm[i] * la + Vector3(0, .165 if absf(la) > hw[i] else .035, 0)))
			if festa and r.randf() < dens * .16: var la: float = l * (hw[i] + r.randf_range(-2.0, cl - .5)); fol[1].append(Transform3D(base_em(i * passo).basis * g, pts[i] + nrm[i] * la + Vector3(0, .165 if absf(la) > hw[i] else .035, 0)))
		if i % 23 == 7: bu.append(Transform3D(base_em(i * passo).basis * Basis(Vector3.UP, r.randf()), pts[i] + nrm[i] * (hw[i] * r.randf_range(-.55, .55)) + Vector3(0, .034, 0)))
	var vis: float = [-85.0, -65.0, -40.0, 10.0][q]
	for v in 2:
		if cap[v].size(): multi(Visual.malha("obj_capim_%d" % v), cap[v], maxf(1.0, vis + 20.0), false)
		if fol[v].size(): multi(Visual.malha("obj_folhas_%d" % v), fol[v], maxf(1.0, vis + 10.0), false)
	multi(Visual.malha("obj_bueiro"), bu, 1.0, false)
func _placas() -> void:
	var T := []
	for q in J.placas:
		var t := Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3])); T.append(t)
		for s in [1.0, -1.0]:
			var l := Label3D.new(); l.text = q[0]; l.font = Visual.fonte_texto(); l.font_size = 64; l.outline_size = 0; l.pixel_size = min(.0036, 1.55 / maxf(1.0, l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)); l.shaded = noite < .5; l.modulate = Color.WHITE; l.double_sided = false; l.visibility_range_end = 70.0
			l.transform = t * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 2.75, .024 * s)); add_child(l)
	if T.size(): multi(Visual.malha("obj_placa_rua"), T, 160.0)
var _poli: Array = []; var _ilhas: Array = []
func na_agua(p: Vector2) -> bool:
	if _poli.is_empty():
		for a in J.agua: _poli.append(_p2(a))
		for a in J.ilhas: _ilhas.append(_p2(a))
	for a in _ilhas: 
		if Geometry2D.is_point_in_polygon(p, a): return false
	for a in _poli:
		if Geometry2D.is_point_in_polygon(p, a): return true
	return false
func _p2(a: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in a: r.append(Vector2(q[0], q[1]))
	return r
func _barcos() -> void:
	var T := []; var r := RandomNumberGenerator.new(); r.seed = 9; var jang := id in ["boa_viagem", "olinda", "bairro_novo", "teimosa"]
	for t in 90:
		if T.size() > 13: break
		var i := r.randi() % n; var o := pts[i] + nrm[i] * r.randf_range(35, 130 if not jang else 330) * (1 if r.randf() < .5 else -1); var ok := true
		for a in 6: ok = ok and na_agua(Vector2(o.x, o.z) + Vector2.from_angle(a * PI / 3) * (24.0 if jang else 13.0))
		for k in range(0, n, 6): ok = ok and Vector2(pts[k].x - o.x, pts[k].z - o.z).length() > 26.0
		for q: Transform3D in T: ok = ok and q.origin.distance_to(o) > 30.0
		if ok: T.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * (1.15 if jang else .9)), Vector3(o.x, .0, o.z)))
	barcos = T; barco = "jangada" if jang else "catamara"

## Cada luz fica presa ao seu poste enquanto ele estiver entre os mais próximos; só as que sobram mudam de poste, já apagadas.
var _dono := []
var barcos := []; var barco := "catamara"
func _process(d: float) -> void:
	if _luzes.is_empty(): return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var o := cam.global_position - cam.global_basis.z * 16.0; _tl -= d
	if _dono.is_empty(): _dono.resize(_luzes.size()); _dono.fill(-1)
	if _tl <= 0.0:
		_tl = .12; var l := []
		for i in _lamp.size():
			var q: float = _lamp[i].distance_squared_to(o)
			if q < 4900.0: l.append([q, i])
		l.sort_custom(func(a, b): return a[0] < b[0]); var perto := []
		for q in l.slice(0, _luzes.size()): perto.append(q[1])
		for i in _dono.size(): if not _dono[i] in perto: _dono[i] = -1
		for p in perto:
			if p in _dono: continue
			var v := _dono.find(-1); if v < 0: break
			_dono[v] = p; _luzes[v].position = _lamp[p]; _luzes[v].light_energy = 0.0
	for i in _luzes.size():
		var z := _luzes[i]; var alvo: float = 0.0 if _dono[i] < 0 else 9.0 * noite * clampf((4600.0 - _lamp[_dono[i]].distance_squared_to(o)) / 2600.0, 0.0, 1.0)
		z.light_energy = move_toward(z.light_energy, alvo, d * 30.0); z.visible = z.light_energy > .01
