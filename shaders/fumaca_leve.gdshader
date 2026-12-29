shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Celular: um quadro só por ponto e sem ler a profundidade da tela.
#include "res://shaders/fumaca.gdshaderinc"
void fragment() { vec4 q = texture(folha, mistura < .5 ? uva : uvb); ALBEDO = tinge(q) * COLOR.rgb; ALPHA = q.a * COLOR.a * smoothstep(.35, 1.3, -VERTEX.z); }
