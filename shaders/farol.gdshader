shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;      // quem soma luz não leva névoa: ela entraria somada, e o facho viraria um retângulo claro
uniform vec3 cor : source_color = vec3(1.0, .82, .1);
void fragment() {
	float sobe = min(UV.y * 2.0, 1.0); float anel = smoothstep(.93, 1.0, fract(sobe * 6.0 + TIME * .55)) * .6;
	float meio = abs(dot(NORMAL, VIEW)) * 1.5;      // há mais luz para atravessar no meio da coluna do que na beira: sem isto ela parece uma placa
	float a = (pow(sobe, 2.6) * .55 + anel * pow(sobe, 1.5) * .5) * meio + smoothstep(.985, 1.0, sobe) * .9;
	float perto = smoothstep(5.0, 17.0, length(VERTEX));      // de perto ela se desfaz: quem passa por dentro continua vendo a rua
	ALBEDO = cor * a * 1.25 * mix(.10, 1.0, perto);
}
