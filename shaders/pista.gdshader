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
// Quebra a repetição: duas leituras da mesma textura, uma girada e deslocada, trocadas por manchas suaves.
vec3 sem_rep(sampler2D t,vec2 u,float m,vec2 dx,vec2 dy){ mat2 R=mat2(vec2(-.6,.8),vec2(-.8,-.6)); return mix(textureGrad(t,u,dx,dy).rgb,textureGrad(t,R*u+.37,R*dx,R*dy).rgb,m); }
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=UV; float hw=vc.b*20.0; float par=smoothstep(.35,.65,vc.r);
	float mac=texture(ruido,u/43.0).g; float gr=texture(ruido,u/9.0).r; float distz=-VERTEX.z;
	// paralaxe: as pedras têm altura e tapam a junta de trás quando a câmera está perto
	vec2 pu=u.yx/2.3; vec2 pdx=dFdx(pu),pdy=dFdy(pu);
	if(par>.02&&distz<26.0&&detalhe>.5){ float np=detalhe>1.5?9.0:5.0;
		float fo=(1.0-smoothstep(14.0,26.0,distz));
		vec2 jx=dFdx(u),jy=dFdy(u); vec3 px=dFdx(VERTEX),py=dFdy(VERTEX); vec3 r1=cross(py,NORMAL),r2=cross(NORMAL,px); float de=dot(px,r1); vec3 gu=(r1*jx.x+r2*jy.x)/de,gv=(r1*jx.y+r2*jy.y)/de; vec2 vp=vec2(dot(VIEW,gu),dot(VIEW,gv))/max(dot(VIEW,NORMAL),.16);
		vec2 passo=-vp.yx/2.3*.026*fo/np; float hr0=1.0; vec2 q=pu; float ha=textureGrad(par_rug,q,pdx,pdy).b; float ant=ha;
		for(int i=0;i<int(np)&&ha<hr0;i++){ ant=ha-hr0; hr0-=1.0/np; q+=passo; ha=textureGrad(par_rug,q,pdx,pdy).b; }
		float dep=ha-hr0; float w=clamp(dep/max(dep-ant,1e-4),0.0,1.0); if(hr0<1.0) q-=passo*w; pu=q; }
	vec3 a=sem_rep(asf_cor,u/5.0,smoothstep(.42,.58,texture(ruido,u/31.0+.2).b),dFdx(u/5.0),dFdy(u/5.0))*1.55; vec3 p=textureGrad(par_cor,pu,pdx,pdy).rgb*1.12;
	p=mix(p,p*mix(vec3(.80,.77,.70),vec3(1.12,1.10,1.06),smoothstep(.3,.7,texture(ruido,u/17.0+.6).r)),.8);
	a*=(.78+.45*mac)*mix(vec3(1.0),vec3(2.7,2.9,3.1),min(vc.r,.3)/.3); p*=.75+.5*mac; // vermelho do vértice até .3: asfalto gasto, cinza-claro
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
	vec3 rg=mix(texture(asf_rug,u/5.0).rgb,textureGrad(par_rug,pu,pdx,pdy).rgb,par);
	ALBEDO=c*(1.0-.35*molhado)*(1.0-.35*poca);
	NORMAL_MAP=mix(mix(texture(asf_nor,u/5.0).rgb,textureGrad(par_nor,pu,pdx,pdy).rgb,par),vec3(.5,.5,1.0),poca*.95);
	NORMAL_MAP_DEPTH=mix(.7,1.25,par)*(1.0-zeb*.7);
	float ru=rg.r*(1.0-.12*trilho-.42*oleo-.10*rem)+.08*areia_; ru=mix(ru*(1.0-.45*molhado),.04,poca); ROUGHNESS=clamp(ru,.03,1.0); SPECULAR=.5; AO=mix(rg.g,1.0,poca); AO_LIGHT_AFFECT=.45;
	ROUGHNESS=mix(ROUGHNESS,min(ROUGHNESS,.52),dourado); SPECULAR=mix(SPECULAR,.72,dourado); // sol rasante: o asfalto polido brilha
	if(calor>.05&&molhado<.1){ // miragem: o asfalto quente ao longe espelha o céu
		vec3 vm=normalize(CAMERA_POSITION_WORLD-wp); float dm=length(CAMERA_POSITION_WORLD-wp); float on=fbm(vec2(wp.x*.09+wp.z*.07,TIME*.9)); float mi=calor*asf*smoothstep(.050,.018,vm.y)*smoothstep(38.0,85.0,dm)*smoothstep(.34,.60,on+.12); ALBEDO*=1.0-mi*.8; EMISSION=vec3(.46,.60,.72)*mi*.62; ROUGHNESS=mix(ROUGHNESS,.12,mi); }
	if(tem_espelho>0.0&&molhado>.02){
		vec3 vw=normalize(CAMERA_POSITION_WORLD-wp); float F=.03+.97*pow(1.0-clamp(vw.y,0.0,1.0),5.0); vec2 nn=(texture(asf_nor,u/5.0).xy-.5)*(1.0-poca)*.05+(vec2(rv(wp.xz*3.0+TIME),rv(wp.xz*3.0-TIME))-.5)*.004;
		float lod=mix(4.2,.0,poca); vec2 q=vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+nn; vec3 e=textureLod(espelho,q,lod).rgb*.5+textureLod(espelho,q+vec2(0.0,.012*(1.0-poca)),lod).rgb*.25+textureLod(espelho,q-vec2(0.0,.012*(1.0-poca)),lod).rgb*.25;
		float v=tem_espelho*(1.0-smoothstep(.25,1.1,abs(wp.y-plano)))*mix(.55*molhado,1.0,poca)*(1.0-zeb*.6); EMISSION=e*F*v*1.15; SPECULAR=.5*(1.0-v*.8);
	}
}
