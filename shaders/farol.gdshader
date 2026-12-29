shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 cor : source_color = vec3(1.0, .82, .1);
void fragment() {
	float sobe = min(UV.y * 2.0, 1.0); float anel = smoothstep(.93, 1.0, fract(sobe * 6.0 + TIME * .55)) * .6;
	float a = pow(sobe, 2.6) * .55 + anel * pow(sobe, 1.5) * .5 + smoothstep(.985, 1.0, sobe) * .9;
	ALBEDO = cor * a * 1.25;
}
