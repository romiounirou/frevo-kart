class_name Gesto extends RefCounted
## Corpo do piloto: braços que dobram até o volante, comemorações de cada um, tristeza de quem perdeu e a tacada do Sahur.
## Serve ao kart na corrida e também às vitrines do menu e do pódio.
const TOMBO := 1.012        # inclinação do volante (igual a tools/03_modelos.py)
const PULSO := Vector3(.197, .062, .022)
var id := ""
var moda := ""                # coreografia emprestada: quem é pego pelo passinho dança como o MC
var piloto: Node3D; var cabeca: Node3D; var volante: Node3D
var festa := 0.0             # 0 dirigindo, 1 comemorando
var quer := false            # liga a comemoração
var triste := 0.0; var chora := false
var golpe := -1.0            # tempo da tacada (Sahur); negativo = parado
var t := 0.0
var _b := []; var _p0 := Vector3.ZERO; var _c0 := Vector3.ZERO; var _taco := false

func _init(corpo: Node3D, quem: String) -> void:
	id = quem; piloto = corpo.find_child("piloto", true, false); cabeca = corpo.find_child("cabeca", true, false); volante = corpo.find_child("volante", true, false); _taco = quem == "sahur"
	if piloto: _p0 = piloto.position
	if cabeca: _c0 = cabeca.position
	for l in [["e", -1.0], ["d", 1.0]]:
		var b: Node3D = corpo.find_child("braco_" + l[0], true, false); var a: Node3D = corpo.find_child("ante_" + l[0], true, false); var m: Node3D = corpo.find_child("mao_" + l[0], true, false)
		if b and a and volante: _b.append({"b": b, "a": a, "m": m, "o": b.position, "c": a.position, "p": pulso(l[1], 0.0), "l": l[1]})

func pulso(lado: float, ang: float) -> Vector3: return volante.position + Basis(Vector3.RIGHT, TOMBO) * (Basis(Vector3.UP, ang) * (PULSO * Vector3(lado, 1, 1)))
static func _par(a: Vector3, b: Vector3) -> Basis:      # base com o eixo x em a e y o mais perto possível de b
	var x := a.normalized(); var y := (b - x * b.dot(x)).normalized(); return Basis(x, y, x.cross(y))

## vol: ângulo do volante; tor e cab: rotações de quem está dirigindo; pula: balanço da cabeça
func anima(dt: float, vol := 0.0, tor := Vector3.ZERO, cab := Vector3.ZERO, pula := 0.0) -> void:
	t += dt; festa = move_toward(festa, 1.0 if quer else 0.0, dt * (4.5 if quer else 3.2)); triste = move_toward(triste, 1.0 if chora else 0.0, dt * 1.6)
	if golpe >= 0.0: golpe += dt; if golpe > .62: golpe = -1.0
	var f := smoothstep(0.0, 1.0, festa); var q := _passo() if f > 0.0 or triste > 0.0 else {}
	if f > 0.0: tor = tor.lerp(q.tor, f); cab = cab.lerp(q.cab, f)
	if triste > 0.0: cab = cab.lerp(Vector3(-.42, sin(t * 2.2) * .28, .06), triste * (1.0 - f)); tor = tor.lerp(Vector3(-.10, 0, 0), triste * (1.0 - f))
	if golpe >= 0.0: var g := sin(clampf(golpe / .62, 0, 1) * PI); tor += Vector3(0, lerpf(-.5, .75, smoothstep(.12, .40, golpe)) * g, 0)
	var sobe: Vector3 = q.get("pos", Vector3.ZERO) * f; var pt := Transform3D(Basis.from_euler(tor), _p0 + sobe)
	if piloto: piloto.transform = pt
	var rel := pt * Transform3D(Basis(), -_p0)
	if cabeca: cabeca.transform = Transform3D(Basis(Vector3.UP, tor.y * f) * Basis.from_euler(cab), (rel * _c0).lerp(_c0, 1.0 - maxf(f, 1.0 if golpe >= 0.0 else 0.0)) + Vector3.UP * pula)
	if volante == null: return
	volante.basis = Basis(Basis(Vector3.RIGHT, TOMBO) * Vector3.UP, vol)
	for m: Dictionary in _b: _braco(m, rel, vol, f, q)

func _braco(m: Dictionary, rel: Transform3D, vol: float, f: float, q: Dictionary) -> void:
	var o: Vector3 = rel * (m.o as Vector3); var a: float = (m.c - m.o).length(); var b: float = (m.p - m.c).length(); var r0: Vector3 = (m.p - m.c).normalized(); var pv: Vector3 = m.p - volante.position; var bat: bool = _taco and m.l > 0.0
	var w: Vector3 = pulso(m.l, vol); var u := Vector3(.20, 1.0, .52)       # taco no ombro enquanto a outra mão dirige
	if bat: w = o + Vector3(.115, -.085, -.27) + Vector3(sin(vol) * .02, 0, 0)
	if f > 0.0:
		var d: Vector3 = q["me" if m.l < 0.0 else "md"]; w = w.lerp(o + rel.basis * (Vector3(d.x * m.l, d.y, d.z) * (a + b)), f)
		if bat: u = u.normalized().slerp((q.get("taco", Vector3(.1, 1, .1)) as Vector3).normalized(), f)
	if bat and golpe >= 0.0:
		# armado atrás do ombro, varre na horizontal e volta
		var g := smoothstep(.10, .34, golpe) - smoothstep(.44, .62, golpe) * 0.0; var ar := clampf(golpe / .10, 0, 1); var vo := smoothstep(.44, .62, golpe); var an := lerpf(-1.1, 2.3, g)
		var uu := Vector3(cos(an), .10, -sin(an)); var ww := o + Vector3(lerpf(.20, -.16, g), -.08, lerpf(.02, -.34, sin(g * PI) * .6 + .4)); u = u.normalized().slerp(uu.normalized(), ar * (1.0 - vo)); w = w.lerp(ww, ar * (1.0 - vo))
	var dv := w - o; var dir := dv.normalized(); var d := clampf(dv.length(), absf(a - b) + .02, (a + b) * .999)
	if f > 0.0 or bat: w = o + dir * d
	var x := (a * a - b * b + d * d) / (2.0 * d); var h := sqrt(maxf(a * a - x * x, 0.0)); var hv := Vector3(m.l * .8, -1, .15).lerp(Vector3(m.l, -.35, .25), f); hv = (hv - dir * hv.dot(dir)).normalized(); var c := o + dir * x + hv * h
	m.b.transform = Transform3D(Basis(Quaternion((m.c - m.o).normalized(), (c - o).normalized())), o)
	var r1 := (w - c).normalized(); m.a.transform = Transform3D(Basis(Quaternion(r0, r1)).scaled(Vector3.ONE * ((w - c).length() / b)), c)
	if m.m == null: return
	var bm := volante.basis
	if f > 0.0: bm = Basis(volante.basis.get_rotation_quaternion().slerp(Quaternion(r0, r1), f))
	if bat: bm = _par(u, r1) * _par(Basis(Vector3.RIGHT, TOMBO) * Vector3.FORWARD, r0).transposed()
	m.m.transform = Transform3D(bm, w - bm * pv)

## Coreografia de cada um, no compasso do frevo. Mãos em braçadas a partir do ombro (x para fora, y para cima, -z para a frente).
## Pirueta de ponta da Amandinha, em pé: x = giro (voltas em radianos), y = quanto está na ponta, z = plié. Prepara, gira quatro vezes e termina aberta.
static func pirueta(tt: float) -> Vector3:
	var f := fmod(tt, 4.8); var u := clampf((f - .95) / 2.35, 0.0, 1.0); var a := lerpf(u * u * (3.0 - 2.0 * u), 1.0 - pow(1.0 - u, 1.7), .6); var sobe := smoothstep(.85, 1.15, f) * (1.0 - smoothstep(3.20, 3.55, f))
	return Vector3(a * TAU * 4.0, sobe, smoothstep(.25, .75, f) * (1.0 - smoothstep(.85, 1.08, f)) + .55 * smoothstep(3.25, 3.5, f) * (1.0 - smoothstep(3.6, 4.2, f)))
## Compasso do passinho do Jamal: x = lado do pé que bate (desliza de -1 a 1), y = força da batida (0 a 1). Duas batidas para cada lado.
static func jamal(tt: float) -> Vector2:
	var b := fmod(tt * 2.6, 4.0); var l := 1.0 if b < 2.0 else -1.0; var troca := smoothstep(0.0, .28, fmod(b, 2.0)); var p := fmod(b, 1.0); return Vector2(l * (troca * 2.0 - 1.0), smoothstep(.02, .30, p) * (1.0 - smoothstep(.55, .98, p)))
var fixa := {}               # pose da abertura: vale no lugar da coreografia
func _passo() -> Dictionary:
	if not fixa.is_empty(): return {"me": fixa.get("me", Vector3(.16, -.86, -.12)), "md": fixa.get("md", Vector3(.16, -.86, -.12)), "tor": fixa.get("tor", Vector3.ZERO), "cab": fixa.get("cab", Vector3.ZERO), "pos": fixa.get("pos", Vector3.ZERO), "taco": fixa.get("taco", Vector3(.15, 1, .35))}
	var b := t * TAU * 2.25; var s := sin(b); var c := cos(b); var s2 := sin(b * .5); var s4 := sin(b * .25)
	match moda if moda != "" else id:
		"passista": return {"me": Vector3(.35, .70 + .28 * s, -.25), "md": Vector3(.35, .70 - .28 * s, -.25), "tor": Vector3(0, .42 * s2, .16 * s2), "cab": Vector3(.08, 0, .20 * s), "pos": Vector3(0, absf(s) * .05, 0)}
		"amandinha":      # braços do balé: segunda posição, sobem em coroa e o corpo gira
			var al := .5 - .5 * cos(b * .25); var lado := sin(b * .125); return {"me": Vector3(.92 - .62 * al, .12 + .80 * al, -.22), "md": Vector3(.92 - .62 * al, .12 + .80 * al, -.22), "tor": Vector3(-.05 * al, .95 * lado, .10 * s4), "cab": Vector3(-.10 + .16 * al, -.45 * lado, .16 * s4), "pos": Vector3(0, .07 * al, 0)}
		"pirueta":      # abre os braços, fecha no giro, sobe em coroa e termina em segunda posição; a cabeça marca a frente
			var pi := pirueta(t); var fe: float = pi.y; var co := smoothstep(.35, .75, fmod(pi.x, TAU * 4.0) / (TAU * 4.0)) * fe; var br := Vector3(.90, .06, -.22).lerp(Vector3(-.12, -.02, -.62), fe).lerp(Vector3(-.10, .93, -.20), co); var am := smoothstep(.2, .7, pi.z) * (1.0 - fe); return {"me": br, "md": br.lerp(Vector3(-.05, .0, -.66), am), "tor": Vector3(-.05 + .10 * pi.z, 0, 0), "cab": Vector3(-.05, -sin(pi.x) * .75 * fe, .05 * (1.0 - fe)), "pos": Vector3.ZERO}
		"mel":      # sacode o pelo e abana com as patas
			var sac := sin(t * TAU * 7.0) * smoothstep(1.2, 1.4, fmod(t, 2.4)) * (1.0 - smoothstep(2.1, 2.3, fmod(t, 2.4))); return {"me": Vector3(.30, .52 + .22 * absf(s), -.52), "md": Vector3(.30, .52 + .22 * absf(c), -.52), "tor": Vector3(.05, .20 * sac, .10 * s2), "cab": Vector3(-.16, .10 * s2, .16 * s2 + .34 * sac), "pos": Vector3(0, absf(s) * .06, 0)}
		"capivara": return {"me": Vector3(.52, .20 + .05 * s2, -.40), "md": Vector3(.52, .62 + .10 * s2, -.20), "tor": Vector3(-.06, .10 * s4, .05 * s2), "cab": Vector3(-.06, .16 * s4, .04 * s2), "pos": Vector3(0, absf(s2) * .02, 0)}
		"maestro": return {"me": Vector3(.60 + .20 * s2, .42 - .22 * s, -.45), "md": Vector3(.60 - .20 * s2, .55 + .34 * s, -.40), "tor": Vector3(.05 * s, .22 * s2, 0), "cab": Vector3(.12 * s, .18 * s2, .06 * s2), "pos": Vector3(0, absf(s2) * .03, 0)}
		"boi": return {"me": Vector3(.80, .10 + .20 * s2, -.20), "md": Vector3(.80, .10 - .20 * s2, -.20), "tor": Vector3(-.14 + .10 * s, .50 * s2, .10 * s2), "cab": Vector3(-.28 + .20 * s, .40 * s2, .16 * s), "pos": Vector3(.04 * s2, absf(s) * .05, 0)}
		"passinho":      # passinho do Jamal: dois pra um lado, dois pro outro, quadril ao contrário e as mãos acompanhando os pés
			var j := jamal(t); var l: float = j.x; var p: float = j.y; return {"me": Vector3(-l * (.26 + .34 * p) + .10, -.26 + .30 * p, -.52 - .10 * p), "md": Vector3(l * (.26 + .34 * p) + .10, -.26 + .30 * p, -.52 - .10 * p), "tor": Vector3(-.10 - .10 * p, -.30 * l * p, (.10 + .13 * p) * -l), "cab": Vector3(.06 - .14 * p, -.34 * l, .12 * l * p), "pos": Vector3(-.05 * l * p, -.02 * p, 0)}
		"governo":      # mostra a camisa, depois joga os braços para o alto
			var k2 := smoothstep(.50, .62, fmod(t, 2.2) / 2.2) - smoothstep(.92, 1.0, fmod(t, 2.2) / 2.2); return {"me": Vector3(-.02 + .06 * absf(s2), -.18 + .05 * s, -.42).lerp(Vector3(.45, .84 + .10 * s, -.12), k2), "md": Vector3(-.02 + .06 * absf(s2), -.18 - .05 * s, -.42).lerp(Vector3(.45, .84 - .10 * s, -.12), k2), "tor": Vector3(-.12 * (1.0 - k2), .20 * s2, .08 * s * k2), "cab": Vector3(-.16 + .24 * k2, .22 * s2 * (1.0 - k2), .14 * s * k2), "pos": Vector3(0, .06 * k2 * absf(s), 0)}
		"cangaceira": return {"me": Vector3(.78, -.02 + .06 * s, .05), "md": Vector3(.35, .88 + .10 * s, -.18), "tor": Vector3(0, .34 * s2, .10 * s), "cab": Vector3(.06, -.30 * s2, .08 * s), "pos": Vector3(.05 * s2, absf(s) * .05, 0)}
		"caboclo": return {"me": Vector3(.92, .30 + .15 * s, -.15), "md": Vector3(.92, .30 - .15 * s, -.15), "tor": Vector3(0, .65 * s2, 0), "cab": Vector3(.05, .30 * s2, .42 * sin(b * 1.5)), "pos": Vector3(0, absf(s2) * .04, 0)}
		"boneco": return {"me": Vector3(.86, .05 + .42 * s2, -.10), "md": Vector3(.86, .05 - .42 * s2, -.10), "tor": Vector3(0, .62 * s4, .10 * s2), "cab": Vector3(.06, .35 * s4, .10 * s2), "pos": Vector3(0, absf(s2) * .06, 0)}
		"ursa": return {"me": Vector3(.45, .55 + .30 * s2, -.45), "md": Vector3(.45, .55 - .30 * s2, -.45), "tor": Vector3(-.06, .20 * s2, .26 * s2), "cab": Vector3(.12 * s, 0, .22 * s2), "pos": Vector3(.03 * s2, absf(s2) * .05, 0)}
		"galo": return {"me": Vector3(.80, .18 + .60 * s, .05), "md": Vector3(.80, .18 + .60 * s, .05), "tor": Vector3(.10, 0, 0), "cab": Vector3(.40 + .06 * s, 0, 0), "pos": Vector3(0, maxf(0.0, -s) * .07, 0)}
		"tubarao": return {"me": Vector3(-.12, .40 + .42 * absf(s2), -.80), "md": Vector3(-.12, .26 - .46 * absf(s2), -.80), "tor": Vector3(-.10, .30 * s2, .28 * s2), "cab": Vector3(.10 * s, .20 * s2, 0), "pos": Vector3(0, absf(s2) * .03, 0)}
		"caranguejo": return {"me": Vector3(.68, .62 + .24 * s, -.20), "md": Vector3(.68, .62 - .24 * s, -.20), "tor": Vector3(0, 0, .12 * s2), "cab": Vector3(0, .25 * s2, .10 * s), "pos": Vector3(.07 * s2, absf(s) * .03, 0)}
		"papangu":      # esconde o rosto... e aparece
			var k := smoothstep(.45, .58, fmod(t, 1.9) / 1.9) - smoothstep(.93, 1.0, fmod(t, 1.9) / 1.9); return {"me": Vector3(-.10, .52, -.72).lerp(Vector3(.80, .58, -.05), k), "md": Vector3(-.10, .52, -.72).lerp(Vector3(.80, .58, -.05), k), "tor": Vector3(-.12 + .20 * k, 0, .10 * s * k), "cab": Vector3(-.25 + .35 * k, 0, .22 * s * k), "pos": Vector3(0, .07 * k * absf(s), 0)}
		"quackbo": return {"me": Vector3(.18, .55 + .42 * maxf(0, s), -.40), "md": Vector3(.18, .55 + .42 * maxf(0, -s), -.40), "tor": Vector3(0, .25 * s, 0), "cab": Vector3(.18, .12 * s, .06 * c), "pos": Vector3(0, absf(s) * .035, 0)}
		"sahur":        # tung, tung, tung... e o taco para o alto
			var p := fmod(t, 2.2); var bate := sin(clampf(fmod(p, .42) / .42, 0, 1) * PI) if p < 1.26 else 0.0; var alto := smoothstep(1.26, 1.5, p) - smoothstep(2.05, 2.2, p)
			return {"me": Vector3(.40, .55 + .35 * alto, -.30), "md": Vector3(.30, .42 - .18 * bate + .48 * alto, -.62 + .45 * alto), "taco": Vector3(.05, 1.0 - .95 * bate, -.10 - 1.0 * bate + .10 * alto), "tor": Vector3(-.10 * bate, .10 * s2 * alto, 0), "cab": Vector3(-.12 * bate + .18 * alto, 0, .12 * s * alto), "pos": Vector3(0, .05 * alto * absf(s), 0)}
	return {"me": Vector3(.4, .85, -.1), "md": Vector3(.4, .85, -.1), "tor": Vector3.ZERO, "cab": Vector3.ZERO}
