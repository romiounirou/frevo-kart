shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
// Esteira branca das lanchas. UV.x: -1 a 1 de um bordo ao outro; UV.y: 0 na popa, 1 onde a espuma se desfaz.
// INSTANCE_CUSTOM: x curvatura do caminho (1/m, positiva para a direita), y força (0 parada, 1 a toda), z comprimento
#include "comum.gdshaderinc"
uniform sampler2D ruido:filter_linear_mipmap,repeat_enable;
varying vec3 wp; varying float forca;
void vertex(){
	float d=UV.y*INSTANCE_CUSTOM.z; VERTEX.z*=INSTANCE_CUSTOM.z; VERTEX.x+=.5*INSTANCE_CUSTOM.x*d*d; forca=INSTANCE_CUSTOM.y;      // a esteira fica por onde o barco passou
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
	float x=abs(UV.x),v=UV.y; float a=texture(ruido,wp.xz/5.0+vec2(TIME*.03,0.0)).r,b=texture(ruido,wp.xz/1.7-vec2(0.0,TIME*.05)).r; float k=a*.6+b*.4;
	float bordo=smoothstep(.50,.80,x)*(1.0-smoothstep(.86,1.0,x)),meio=(1.0-smoothstep(.10,.42,x))*(1.0-smoothstep(.15,.75,v)); float junto=1.0-smoothstep(.0,.16,v);
	float e=max(max(bordo*.85,meio),junto*(1.0-smoothstep(.75,1.0,x))); float some=1.0-smoothstep(.35,1.0,v);
	ALPHA=clamp(e*smoothstep(.28,.62,k+junto*.35+.12*some)*some*forca,0.0,1.0)*.9; ALBEDO=vec3(.92,.95,.96); ROUGHNESS=.9; SPECULAR=.1;
}
