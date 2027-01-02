shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Faísca de metal: risco fino com cabeça branca e cauda que esfria.
uniform vec3 cor = vec3(1.0, .5, .12);
varying float vida;
void vertex() { vida = INSTANCE_CUSTOM.y; }
void fragment() {
	float x = abs(UV.x - .5) * 2.0, y = UV.y; float cabeca = smoothstep(1.0, .0, x) * smoothstep(0.0, .10, y) * pow(1.0 - y, 1.6), miolo = smoothstep(.45, .0, x) * pow(1.0 - y, 4.0);
	ALBEDO = (mix(cor, cor * cor * .6, vida) * cabeca * 3.0 + vec3(1.0, .95, .85) * miolo * 5.0 * (1.0 - vida)) * COLOR.a;
}
