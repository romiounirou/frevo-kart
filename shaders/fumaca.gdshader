shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Fumaça, poeira e névoa de água: 16 quadros simulados por baforada, iluminados pelo sol da pista e desfeitos onde tocam o chão.
#include "res://shaders/fumaca.gdshaderinc"
uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
void fragment() {
	float z = texture(prof, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float funde = clamp((VERTEX.z - v.z / v.w) / macio, 0.0, 1.0) * smoothstep(.35, 1.3, -VERTEX.z);
	vec4 q = mix(texture(folha, uva, .9), texture(folha, uvb, .9), mistura);
	ALBEDO = tinge(q) * COLOR.rgb; ALPHA = q.a * COLOR.a * funde;
}
