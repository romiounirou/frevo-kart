shader_type spatial;
// Água do celular: sem ler a tela nem a profundidade de volta (é isso que mais custa num chip móvel); o céu entra pelo reflexo do ambiente.
render_mode specular_schlick_ggx;
#include "comum.gdshaderinc"
uniform sampler2D ondas:hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 raso:source_color=vec3(.20,.62,.60); uniform vec3 fundo:source_color=vec3(.02,.16,.24); uniform float onda=1.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz; float t=TIME; float d=length(wp-CAMERA_POSITION_WORLD); float at=1.0/(1.0+d*.006);
	vec2 n=((texture(ondas,p/19.0+vec2(t*.012,t*.009)).xy-.5)*1.2+(texture(ondas,p/61.0-vec2(t*.006,-t*.004)).xy-.5)*1.1)*onda*mix(.10,1.0,at*at);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(n.x,1.0,n.y)),0.0)).xyz); ALBEDO=mix(fundo,raso,.32+n.x*.5)*mix(1.0,.12,noite); ROUGHNESS=.08; SPECULAR=.5;
}
