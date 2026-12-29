shader_type spatial;
// Reboco pintado das fachadas próximas: escorridos de chuva, umidade na base, mofo e tinta descascada.
#include "comum.gdshaderinc"
uniform sampler2D cor:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nor:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float descasca=1.0;
varying vec4 vc; varying vec3 wp;
float vn(vec2 p){ return texture(ruido_sh,p/64.0).b; }
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=vec2(UV.x,-UV.y); vec2 w=vec2(wp.x+wp.z,wp.y); vec3 c=lin(vc.rgb)*texture(cor,UV/4.0).rgb; float s=h21(floor(vc.rg*251.0)+floor(vc.b*83.0)); float idade=.3+.7*s;
	float n=vn(w*.6)*.5+vn(w*1.9)*.3+vn(w*6.3)*.2; c*=.95+.10*n;
	float esc=smoothstep(.50,.88,vn(vec2(w.x*4.0,w.y*.22)))*.16+smoothstep(.55,.9,vn(vec2(w.x*1.1,w.y*.10+4.0)))*.12; c*=mix(vec3(1.0),vec3(.55,.52,.46),esc*idade);
	float um=1.0-smoothstep(.0,.55+.7*vn(vec2(w.x*1.3,3.0)),u.y); c=mix(c,c*vec3(.60,.57,.50),um*.55);
	float d=smoothstep(.70,.72,n+um*.10*idade)*step(.78,s)*descasca; c=mix(c,vec3(.55,.51,.44)*(.8+.4*vn(w*9.0)),d*.6);
	ALBEDO=c; ROUGHNESS=.9; SPECULAR=.3; NORMAL_MAP=texture(nor,UV/4.0).rgb; NORMAL_MAP_DEPTH=.8+d;
}
