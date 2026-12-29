uniform sampler2D folha : filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(1.0);
uniform float macio = .45;
uniform float brilho = 0.0;      // luz própria: a onda de energia dos especiais
global uniform vec3 sol_dir; global uniform vec3 sol_cor; global uniform vec3 amb_cor;
varying vec2 uva; varying vec2 uvb; varying float mistura; varying vec3 sol_q;
vec2 _quadro(float i, vec2 uv) { return (vec2(mod(i, 8.0), floor(i / 8.0)) + clamp(uv, .01, .99)) / 8.0; }
void vertex() {
	float a = INSTANCE_CUSTOM.x, c = cos(a), s = sin(a); mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	m = m * mat4(vec4(c, -s, 0, 0), vec4(s, c, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1)); m = m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1)); MODELVIEW_MATRIX = VIEW_MATRIX * m;
	float q = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) * 14.99, b = floor(fract(INSTANCE_CUSTOM.z) * 3.999) * 16.0; uva = _quadro(b + floor(q), UV); uvb = _quadro(b + min(floor(q) + 1.0, 15.0), UV); mistura = fract(q);
	vec3 l = (VIEW_MATRIX * vec4(sol_dir, 0.0)).xyz; sol_q = normalize(vec3(c * l.x - s * l.y, s * l.x + c * l.y, l.z));
}
vec3 tinge(vec4 q) {
	vec2 n = q.rg * 2.0 - 1.0; vec3 nn = vec3(n, sqrt(max(1.0 - dot(n, n), 0.0))); float d = clamp(dot(nn, sol_q) * .62 + .38, 0.0, 1.0);
	float vaza = pow(clamp(-sol_q.z, 0.0, 1.0), 3.0) * (1.0 - q.a) * 1.4;      // contra o sol a borda fina acende
	vec3 luz = amb_cor * (.55 + .45 * q.b) + sol_cor * (d * (.35 + .65 * q.b) + vaza) * .42; return cor * (luz + brilho);
}
