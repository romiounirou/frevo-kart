class_name Reflexo extends SubViewport
## Reflexo planar: uma segunda câmera, espelhada no plano da água ou da rua molhada, desenha o que a superfície reflete.
const CAMADA := 1 << 10       # superfícies que não aparecem no próprio reflexo
var plano := .02
var fonte: Camera3D
var escala := .5
var _c: Camera3D
func _init(f: Camera3D, e: float, mundo: World3D, amb: Environment) -> void:
	fonte = f; escala = e; world_3d = mundo; own_world_3d = false; render_target_update_mode = SubViewport.UPDATE_ALWAYS; positional_shadow_atlas_size = 0; msaa_3d = Viewport.MSAA_DISABLED; use_debanding = false; mesh_lod_threshold = 4.0; handle_input_locally = false; gui_disable_input = true
	_c = Camera3D.new(); add_child(_c); _c.cull_mask = 0xFFFFF & ~CAMADA; _c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# ambiente leve: mesmo céu e névoa, sem oclusão, brilho nem névoa volumétrica
	var a: Environment = amb.duplicate(); a.ssao_enabled = false; a.ssil_enabled = false; a.ssr_enabled = false; a.sdfgi_enabled = false; a.glow_enabled = false; a.volumetric_fog_enabled = false; a.adjustment_enabled = false; a.tonemap_mode = Environment.TONE_MAPPER_LINEAR; a.tonemap_exposure = 1.0; _c.environment = a
	use_hdr_2d = true; process_priority = 200
var ligado := true; var agua: ShaderMaterial
## Desligado, a água volta a refletir só o céu e a segunda câmera não gasta nada.
func liga(b: bool) -> void:
	if b == ligado: return
	ligado = b; render_target_update_mode = SubViewport.UPDATE_ALWAYS if b else SubViewport.UPDATE_DISABLED; if agua: agua.set_shader_parameter("tem_espelho", 1.0 if b else 0.0)
func atualiza() -> void:
	if fonte == null or not is_instance_valid(fonte): return
	var t := Vector2i(Vector2(fonte.get_viewport().get("size")) * escala); t = t.clamp(Vector2i(64, 64), Vector2i(1920, 1080))
	if size != t: size = t
	_c.fov = fonte.fov; _c.near = .2; _c.far = 1600.0; _c.keep_aspect = fonte.keep_aspect
	var g := fonte.global_transform; var o := g.origin; o.y = 2.0 * plano - o.y; var e := Vector3(1, -1, 1); var z := g.basis.z * e; var y := g.basis.y * e; _c.global_transform = Transform3D(Basis(y.cross(z).normalized(), y, z), o)
