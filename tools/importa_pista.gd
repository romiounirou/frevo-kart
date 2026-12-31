@tool
extends EditorScenePostImport
## Roda sozinho quando o Godot importa uma pista (import_script, nos .import). Tira dos quarteirões o que de longe não se vê e põe em pedaços menores:
## "miudo" (molduras, grades, caixilhos), "medio" (ar-condicionado, guarda-corpos) e "letra" (letreiros). O alcance de cada um está em Pista._alcances().
## No Recife Antigo, dois terços dos triângulos dos prédios eram molduras, desenhadas até a 500 m e outra vez na sombra.
## O que sobra dos quarteirões (paredes, telhados) também é cortado, em pedaços de meio quarteirão: a placa de vídeo só recebe os que estão na frente da câmera ou perto da sombra.
const MIUDO := ["moldura", "ferro", "gradil", "esquadria", "madeira", "tecido"]
const MEDIO := ["plastico", "metal", "metal_velho", "vidro_simples"]
const LETRA := ["emissivo_letra"]      # sem níveis de detalhe: simplificada, a lanchonete perdia o C e o O
const LADO := 42.5      # um quarto do quarteirão do gerador, para os pedaços não atravessarem de um para o outro. O motor mede a distância até o meio do pedaço: quanto menor, mais certo o alcance
const LADO_PREDIO := 85.0
const CANAIS := [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]
func _post_import(raiz: Node) -> Object:
	var antes := 0; var saiu := 0
	for m: MeshInstance3D in raiz.find_children("predio_*", "MeshInstance3D", true, false):
		var am := m.mesh as ArrayMesh; if am == null: continue
		var P := {}      # [grupo, célula] -> [[material, vetores, formato]…]
		for i in am.get_surface_count():
			var k := am.surface_get_array_index_len(i) / 3; antes += k; var mt := am.surface_get_material(i); var nm := mt.resource_name if mt else ""; var g := "miudo" if nm in MIUDO else "medio" if nm in MEDIO else "letra" if nm in LETRA else "predio"
			if g != "predio": saiu += k
			_reparte(P, g, LADO_PREDIO if g == "predio" else LADO, am.surface_get_arrays(i), mt, am.surface_get_format(i))
		var nome := String(m.name).trim_prefix("predio_"); var pai := m.get_parent()
		for k: Array in P:
			var im := ImporterMesh.new()
			for q: Array in P[k]: im.add_surface(Mesh.PRIMITIVE_TRIANGLES, q[1], [], {}, q[0], q[0].resource_name if q[0] else "", q[2] & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			if k[0] != "letra": im.generate_lods(20.0, 25.0, [])
			var n := MeshInstance3D.new(); n.name = "%s_%s_%d_%d" % [k[0], nome, k[1].x, k[1].y]; n.mesh = im.get_mesh(); n.transform = m.transform; pai.add_child(n); n.owner = raiz
		pai.remove_child(m); m.free()
	print("%s: %d mil triângulos de prédio, %d mil em pedaços" % [get_source_file().get_file(), antes / 1000, saiu / 1000]); return raiz
func _reparte(P: Dictionary, g: String, lado: float, a: Array, mt: Material, formato: int) -> void:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var T := {}      # célula -> índices antigos dos seus triângulos
	for t in range(0, I.size(), 3):
		var v := V[I[t]]; var c := Vector2i(floori(v.x / lado), floori(v.z / lado)); var l = T.get(c)
		if l == null: l = []; T[c] = l
		l.append(t)
	for c: Vector2i in T:
		var novo := {}; var ord := PackedInt32Array(); var ix := PackedInt32Array()
		for t: int in T[c]:
			for j in 3:
				var o := I[t + j]; var n: int = novo.get(o, -1)
				if n < 0: n = ord.size(); novo[o] = n; ord.append(o)
				ix.append(n)
		var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_INDEX] = ix; var vv := PackedVector3Array(); vv.resize(ord.size()); for j in ord.size(): vv[j] = V[ord[j]]
		r[Mesh.ARRAY_VERTEX] = vv
		for q: int in CANAIS:
			if a[q] == null or a[q].is_empty(): continue
			var de = a[q]; var pa = de.duplicate(); var w: int = de.size() / V.size(); pa.resize(ord.size() * w)
			for j in ord.size(): for k in w: pa[j * w + k] = de[ord[j] * w + k]
			r[q] = pa
		var ch := [g, c]; if not P.has(ch): P[ch] = []
		P[ch].append([mt, r, formato])
