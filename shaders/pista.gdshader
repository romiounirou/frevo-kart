shader_type spatial;
#include "comum.gdshaderinc"
uniform sampler2D asf_cor:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asf_nor:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asf_rug:filter_linear_mipmap,repeat_enable;
uniform sampler2D par_cor:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D par_nor:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D par_rug:filter_linear_mipmap,repeat_enable;
uniform sampler2D ruido:filter_linear_mipmap,repeat_enable;
uniform sampler2D espelho:filter_linear_mipmap,repeat_disable,hint_default_black; uniform float tem_espelho=0.0; uniform float plano=0.0;
varying vec3 wp;
varying vec4 vc;
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=UV; float hw=vc.b*20.0; float par=smoothstep(.35,.65,vc.r);
	vec3 a=texture(asf_cor,u/5.0).rgb*1.35; vec3 p=texture(par_cor,u.yx/2.3).rgb*1.15;
	float mac=texture(ruido,u/43.0).g; float gr=texture(ruido,u/9.0).r;
	a*=.78+.45*mac; p*=.75+.5*mac;
	float trilho=exp(-pow((abs(u.x)-1.9)/.75,2.0)); a*=1.0-.16*trilho; p*=1.0-.08*trilho;
	float f=fwidth(u.x)*.7+.005; float gasto=smoothstep(.25,.6,gr);
	float eixo=faixa_s(abs(u.x),-1.0,.08,f)*step(fract(u.y/8.0),.5);
	float borda=faixa_s(abs(u.x),hw-.62,hw-.48,f);
	float zeb=step(hw-.55,abs(u.x))*smoothstep(.25,.5,vc.g);
	// tracejado branco em mão única, amarelo em mão dupla
	vec3 c=mix(a,mix(vec3(.80),vec3(.86,.58,.07),step(.5,vc.a)),eixo*gasto*.9); c=mix(c,vec3(.78),borda*gasto*.85*(1.0-zeb)); c=mix(c,p,par);
	vec3 z=mix(vec3(.80,.05,.05),vec3(.85),step(.5,fract(u.y/2.4))); c=mix(c,z*(.75+.35*gr),zeb);
	// desgaste procedural: remendos de asfalto, trincas, manchas de óleo e areia acumulada junto ao meio-fio
	float perto=1.0-smoothstep(25.0,70.0,-VERTEX.z); float asf=1.0-par;
	vec2 cr=vec2(u.x*.30,u.y*.11); vec2 ci=floor(cr); float hr=h21(ci+5.0); vec2 cf=abs(fract(cr)-.5); float rem=asf*step(.86,hr)*step(max(cf.x*1.9,cf.y*(1.5+hr)),.42+.05*rv(u*2.0)); float bor=asf*step(.86,hr)*smoothstep(.05,.0,abs(max(cf.x*1.9,cf.y*(1.5+hr))-.42));
	vec2 ce=celulas(u*.55+vec2(fbm(u*.9),fbm(u*.9+9.0))*1.4); float tri=asf*smoothstep(.030,.0,ce.y-ce.x)*smoothstep(.52,.66,fbm(u*.13+3.0))*perto;
	float oleo=asf*smoothstep(.62,.80,fbm(vec2(u.x*1.1,u.y*.33)))*exp(-abs(abs(u.x)-1.0)*1.1); float areia_=smoothstep(hw-1.3,hw-.1,abs(u.x)+fbm(u*1.7)*.8-.4)*(.35+.5*fbm(u*.7))*(1.0-zeb);
	c*=mix(1.0,.80,rem)*(1.0-.45*bor)*(1.0-.60*tri)*(1.0-.42*oleo); c=mix(c,vec3(.33,.26,.17)*(.7+.6*gr),areia_*.34);
	float poca=smoothstep(.55,.72,texture(ruido,u/27.0+.3).g)*molhado;
	vec3 rg=mix(texture(asf_rug,u/5.0).rgb,texture(par_rug,u.yx/2.3).rgb,par);
	ALBEDO=c*(1.0-.35*molhado)*(1.0-.35*poca);
	NORMAL_MAP=mix(mix(texture(asf_nor,u/5.0).rgb,texture(par_nor,u.yx/2.3).rgb,par),vec3(.5,.5,1.0),poca*.95);
	NORMAL_MAP_DEPTH=mix(.7,1.25,par)*(1.0-zeb*.7);
	float ru=rg.r*(1.0-.12*trilho-.42*oleo-.10*rem)+.08*areia_; ru=mix(ru*(1.0-.45*molhado),.04,poca); ROUGHNESS=clamp(ru,.03,1.0); SPECULAR=.5; AO=mix(rg.g,1.0,poca); AO_LIGHT_AFFECT=.45;
	ROUGHNESS=mix(ROUGHNESS,min(ROUGHNESS,.40),dourado); SPECULAR=mix(SPECULAR,.95,dourado); // sol rasante: o asfalto polido brilha
	if(calor>.05&&molhado<.1){ // miragem: o asfalto quente ao longe espelha o céu
		vec3 vm=normalize(CAMERA_POSITION_WORLD-wp); float dm=length(CAMERA_POSITION_WORLD-wp); float on=fbm(vec2(wp.x*.09+wp.z*.07,TIME*.9)); float mi=calor*asf*smoothstep(.050,.018,vm.y)*smoothstep(38.0,85.0,dm)*smoothstep(.34,.60,on+.12); ALBEDO*=1.0-mi*.8; EMISSION=vec3(.46,.60,.72)*mi*.62; ROUGHNESS=mix(ROUGHNESS,.12,mi); }
	if(tem_espelho>0.0&&molhado>.02){
		vec3 vw=normalize(CAMERA_POSITION_WORLD-wp); float F=.03+.97*pow(1.0-clamp(vw.y,0.0,1.0),5.0); vec2 nn=(texture(asf_nor,u/5.0).xy-.5)*(1.0-poca)*.05+(vec2(rv(wp.xz*3.0+TIME),rv(wp.xz*3.0-TIME))-.5)*.004;
		float lod=mix(4.2,.0,poca); vec2 q=vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+nn; vec3 e=textureLod(espelho,q,lod).rgb*.5+textureLod(espelho,q+vec2(0.0,.012*(1.0-poca)),lod).rgb*.25+textureLod(espelho,q-vec2(0.0,.012*(1.0-poca)),lod).rgb*.25;
		float v=tem_espelho*(1.0-smoothstep(.25,1.1,abs(wp.y-plano)))*mix(.55*molhado,1.0,poca)*(1.0-zeb*.6); EMISSION=e*F*v*1.15; SPECULAR=.5*(1.0-v*.8);
	}
}
