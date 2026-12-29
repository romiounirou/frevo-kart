shader_type spatial;
render_mode cull_disabled;
// Bandeirinhas ao vento: a ponta (UV.y=1) balança e o cordão fica preso.
#include "comum.gdshaderinc"
#include "vento.gdshaderinc"
varying vec3 vc;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float f=w.x*.9+w.z*.7; float r=.55+.45*sin(TIME*.7+w.x*.05);
	float s=(sin(TIME*6.3+f*2.0)*.12+sin(TIME*9.7+f*3.1)*.05+.16)*r*UV.y*(1.0+2.2*rajada); VERTEX+=NORMAL*s; VERTEX.y+=abs(s)*.35; vc=lin(COLOR.rgb);
}
void fragment(){ ALBEDO=vc; ROUGHNESS=.8; SPECULAR=.2; BACKLIGHT=vc*.4; if(!FRONT_FACING) NORMAL=-NORMAL; }
