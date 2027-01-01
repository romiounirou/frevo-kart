shader_type spatial;
// Rua para as qualidades Baixa e Média do celular: as mesmas faixas, zebras e pedras, com 5 leituras de textura em vez de mais de 20.
render_mode specular_schlick_ggx;
#include "comum.gdshaderinc"
uniform sampler2D asf_cor:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D par_cor:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D par_nor:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D ruido:filter_linear_mipmap,repeat_enable;
varying vec4 vc;
void vertex(){ vc=COLOR; }
void fragment(){
	vec2 u=UV; float hw=vc.b*20.0; float par=smoothstep(.35,.65,vc.r); vec2 pu=u.yx/2.3;
	vec4 r1=texture(ruido,u/43.0); vec4 r2=texture(ruido,u/9.0); float gr=r2.r;
	vec3 a=texture(asf_cor,u/5.0).rgb*1.55*mix(vec3(1.0),vec3(2.7,2.9,3.1),min(vc.r,.3)/.3)*(.78+.45*r1.g)*(1.0-.16*exp(-pow((abs(u.x)-1.9)/.75,2.0))); vec3 p=texture(par_cor,pu).rgb*1.10*(.75+.5*r1.g);
	float f=fwidth(u.x)*.7+.005; float gasto=smoothstep(.25,.6,gr);
	float eixo=faixa_s(abs(u.x),-1.0,.08,f)*step(fract(u.y/8.0),.5); float borda=faixa_s(abs(u.x),hw-.62,hw-.48,f); float zeb=step(hw-.55,abs(u.x))*smoothstep(.25,.5,vc.g);
	vec3 c=mix(a,mix(vec3(.80),vec3(.86,.58,.07),step(.5,vc.a)),eixo*gasto*.9); c=mix(c,vec3(.78),borda*gasto*.85*(1.0-zeb)); c=mix(c,p,par);
	c=mix(c,mix(vec3(.80,.05,.05),vec3(.85),step(.5,fract(u.y/2.4)))*(.75+.35*gr),zeb);
	c=mix(c,vec3(.33,.26,.17),smoothstep(hw-1.1,hw,abs(u.x)+r1.r*.8-.4)*.12*(1.0-zeb));
	float poca=smoothstep(.55,.72,r1.b)*molhado; ALBEDO=c*(1.0-.35*molhado)*(1.0-.35*poca);
	NORMAL_MAP=mix(vec3(.5,.5,1.0),texture(par_nor,pu).rgb,par*(1.0-poca)); NORMAL_MAP_DEPTH=1.1;
	ROUGHNESS=mix(mix(.86,.52,dourado)*(1.0-.45*molhado),.06,poca); SPECULAR=mix(.45,.7,dourado);
}
