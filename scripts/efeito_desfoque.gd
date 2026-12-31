class_name EfeitoDesfoque extends CompositorEffect
## Desfoque de movimento por vetores de velocidade e raios de luz do sol, em compute shader (só no renderizador Forward+).
var forca := .5            # fração do quadro em que o "obturador" fica aberto
var amostras := 10             # cópias da primeira passada; a segunda fecha o vão entre elas com mais "fecho" leituras
var fecho := 4
var raios := 0.0
var clarao := 0.0             # reflexos de lente do sol
var perto := 9.0               # profundidade acima da qual nada borra (kart e volante na visão de dentro)
var sol_uv := Vector2(-9, -9)
var cor_sol := Color.WHITE
var _rd: RenderingDevice; var _sh: RID; var _pl: RID; var _am: RID; var _tmp := {}
var _ant := {}
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; needs_motion_vectors = true; access_resolved_color = true; access_resolved_depth = true
	RenderingServer.call_on_render_thread(_prepara)
func _notification(q: int) -> void:
	if q == NOTIFICATION_PREDELETE and _rd: RenderingServer.call_on_render_thread(EfeitoDesfoque._libera.bind(_rd, [_sh, _am] + _tmp.values()))
static func _libera(rd: RenderingDevice, l: Array) -> void:
	for r: RID in l: if r.is_valid(): rd.free_rid(r)
func _prepara() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null: return
	var f: RDShaderFile = load("res://shaders/desfoque.glsl"); _sh = _rd.shader_create_from_spirv(f.get_spirv())
	if _sh.is_valid(): _pl = _rd.compute_pipeline_create(_sh)
	var s := RDSamplerState.new(); s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; _am = _rd.sampler_create(s)
func _uni(b: int, tipo: int, ids: Array) -> RDUniform:
	var u := RDUniform.new(); u.binding = b; u.uniform_type = tipo
	for i in ids: u.add_id(i)
	return u
func _render_callback(_t: int, dados: RenderData) -> void:
	if _rd == null or not _pl.is_valid() or (forca <= 0.0 and raios <= 0.0): return
	var b: RenderSceneBuffersRD = dados.get_render_scene_buffers(); var cena: RenderSceneDataRD = dados.get_render_scene_data()
	if b == null or cena == null: return
	var t := b.get_internal_size()
	if t.x == 0 or t.y == 0: return
	if not _tmp.has(t):
		for k in _tmp: _rd.free_rid(_tmp[k])
		_tmp.clear(); var f := RDTextureFormat.new(); f.width = t.x; f.height = t.y; f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT; _tmp[t] = _rd.texture_create(f, RDTextureView.new())
	for v in b.get_view_count():
		# matriz que leva a posição de tela atual para a do quadro anterior (céu e o que não grava vetor)
		var pr := Projection(Vector4(1, 0, 0, 0), Vector4(0, -1, 0, 0), Vector4(0, 0, -.5, 0), Vector4(0, 0, .5, 1)) * cena.get_view_projection(v); var vp := pr * Projection(cena.get_cam_transform().affine_inverse()); var rep: Projection = _ant.get(v, vp) * vp.inverse(); _ant[v] = vp
		var c := b.get_color_layer(v); var p := b.get_depth_layer(v); var m := b.get_velocity_layer(v)
		if not c.is_valid() or not p.is_valid() or not m.is_valid(): return
		_passa(c, p, m, _tmp[t], t, rep, 0.0); _passa(_tmp[t], p, m, c, t, rep, 1.0)
func _passa(de: RID, p: RID, m: RID, para: RID, t: Vector2i, rep: Projection, copia: float) -> void:
	var A := RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; var us := UniformSetCacheRD.get_cache(_sh, 0, [_uni(0, A, [_am, de]), _uni(1, A, [_am, p]), _uni(2, A, [_am, m]), _uni(3, RenderingDevice.UNIFORM_TYPE_IMAGE, [para])])
	var d := PackedFloat32Array(); for i in 4: d.append_array([rep[i].x, rep[i].y, rep[i].z, rep[i].w])
	d.append_array([t.x, t.y, sol_uv.x, sol_uv.y, cor_sol.r, cor_sol.g, cor_sol.b, perto, forca, raios, copia, amostras, clarao, fecho, 0.0, 0.0]); var by := d.to_byte_array()
	var l := _rd.compute_list_begin(); _rd.compute_list_bind_compute_pipeline(l, _pl); _rd.compute_list_bind_uniform_set(l, us, 0); _rd.compute_list_set_push_constant(l, by, by.size()); _rd.compute_list_dispatch(l, ceili(t.x / 8.0), ceili(t.y / 8.0), 1); _rd.compute_list_end()
