shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Labareda do turbo: 8 quadros simulados, do miolo branco à ponta vermelha.
uniform sampler2D folha : source_color, filter_linear_mipmap, repeat_disable;
uniform float forca = 3.2;
varying vec2 uva; varying vec2 uvb; varying float mistura;
vec2 _q(float i, vec2 uv) { return (vec2(mod(i, 8.0), floor(i / 8.0)) + clamp(uv, .01, .99)) / vec2(8.0, 4.0); }
void vertex() {
	float a = INSTANCE_CUSTOM.x, c = cos(a), s = sin(a); mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	m = m * mat4(vec4(c, -s, 0, 0), vec4(s, c, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1)); float e = length(MODEL_MATRIX[0].xyz); m = m * mat4(vec4(e, 0, 0, 0), vec4(0, e, 0, 0), vec4(0, 0, e, 0), vec4(0, 0, 0, 1)); MODELVIEW_MATRIX = VIEW_MATRIX * m;
	float q = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) * 6.99, b = floor(fract(INSTANCE_CUSTOM.z) * 3.999) * 8.0; uva = _q(b + floor(q), UV); uvb = _q(b + floor(q) + 1.0, UV); mistura = fract(q);
}
void fragment() { vec4 q = mix(texture(folha, uva), texture(folha, uvb), mistura); ALBEDO = q.rgb * COLOR.rgb * forca; ALPHA = q.a * COLOR.a * smoothstep(.3, .9, -VERTEX.z); }
