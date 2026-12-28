shader_type spatial;
#include "comum.gdshaderinc"
uniform sampler2D cor:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 vc; varying vec2 w;
void vertex(){ vc=lin(COLOR.rgb); vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; w=vec2(p.x+p.z,p.y); }
void fragment(){
	vec3 c=vc*texture(cor,UV/4.0).rgb; vec4 n=texture(ruido_sh,vec2(w.x*.045,w.y*.006)); c*=mix(vec3(1.0),vec3(.58,.56,.51),smoothstep(.50,.88,n.b)*.5); c*=mix(vec3(.72,.70,.64),vec3(1.0),smoothstep(0.0,.9,-UV.y));
	ALBEDO=c; ROUGHNESS=.9; SPECULAR=.3;
}
