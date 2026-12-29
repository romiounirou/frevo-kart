shader_type spatial;
#include "comum.gdshaderinc"
varying vec4 vc; varying vec3 wp;
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=UV; vec2 f=fract(u); vec2 d=min(f,1.0-f); vec2 fw=fwidth(u); vec3 cm=lin(vc.rgb); float seed=h21(floor(wp.xz*.7)+floor(wp.y*.4));
	if(vc.a>.55&&vc.a<.9){   // porta de enrolar
		float o=sin(-u.y*52.0); float suj=h21(floor(vec2(u.x*3.0,u.y*2.0)+seed*9.0)); ALBEDO=mix(cm,vec3(.42,.42,.40),.55)*(.72+.20*o)*(.88+.2*suj); METALLIC=.35; ROUGHNESS=.55; NORMAL_MAP=vec3(.5,.5+.3*cos(-u.y*52.0),1.0);
	} else if(vc.a>.9){
		float al=min(smoothstep(.08,.16,d.x),smoothstep(.06,.11,d.y)); float bis=al-min(smoothstep(.16,.24,d.x),smoothstep(.11,.16,d.y));
		float fres=1.0-smoothstep(.0,.02+fw.x,min(d.x,1.0)); float rip=sin(u.x*70.0)*.03;
		ALBEDO=cm*(.72+.28*al+.25*bis+rip)*(1.0-.6*fres*(1.0-step(.02,abs(f.x-.0)))); ROUGHNESS=.5; NORMAL_MAP=vec3(.5+bis*.25*sign(f.x-.5),.5+bis*.2*sign(.5-f.y),1.0);
	} else if(vc.a>.2){      // veneziana de madeira, duas folhas com réguas inclinadas
		vec2 g=vec2(fract(u.x),u.y); float m_=min(g.x,1.0-g.x); float quadro=1.0-smoothstep(.10,.10+fw.x,m_); float tr=1.0-smoothstep(.05,.05+fw.y,min(fract(u.y*.5),1.0-fract(u.y*.5))); quadro=max(quadro,tr);
		float r=fract(u.y*9.0); float lg=clamp(fw.y*9.0*1.3-.3,0.0,1.0); float reg=mix(.55+.45*smoothstep(.0,.75,r),.78,lg); float fenda=1.0-smoothstep(.0,.015+fw.x,m_);
		ALBEDO=cm*mix(reg,1.0,quadro)*(1.0-.65*fenda)*(.92+.12*seed); ROUGHNESS=.62; NORMAL_MAP=vec3(.5,mix(.5+.26*(r-.4)*(1.0-lg),.5,quadro),1.0);
	} else {
		float q=max(1.0-smoothstep(.05,.055+fw.x,d.x),1.0-smoothstep(.04,.045+fw.y,d.y));
		float viva=h21(floor(wp.xz*.35)+floor(wp.y*.3)+3.7); vec3 v=mix(vec3(.018,.026,.034),vec3(.050,.066,.074),seed); vec3 pano=mix(vec3(.50,.47,.40),vec3(.34,.38,.40),fract(seed*7.3))*(.72+.28*sin(u.x*38.0)); float cort=step(.45,viva)*max(step(f.x*.5+floor(mod(u.x,2.0))*.5,.20+.2*seed),step(.80-.2*seed,f.x*.5+floor(mod(u.x,2.0))*.5));
		v=mix(v,pano*.45,cort); vec3 N=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz),V=normalize(wp-CAMERA_POSITION_WORLD),R=reflect(V,N); float fr=pow(1.0-clamp(abs(dot(V,N)),0.0,1.0),3.0); vec3 ceu=mix(vec3(.30,.34,.36),vec3(.34,.50,.70),clamp(R.y*2.0+.35,0.0,1.0))*(1.0-noite*.94); v=mix(v,ceu,(.10+.55*fr)*(1.0-q));      // o céu e a rua refletidos no vidro
		float viv=max(1.0-smoothstep(.05,.075+fw.x,d.x),1.0-smoothstep(.04,.06+fw.y,d.y))-q; ALBEDO=mix(v*(1.0-.5*max(viv,0.0)),mix(cm,vec3(.85),.0),q); ROUGHNESS=mix(.06,.55,q); METALLIC=0.0; SPECULAR=mix(.8,.4,q);
		EMISSION=vec3(1.0,.66,.30)*(1.0-q)*step(.42,seed)*noite*(.22+.5*seed);
	}
}
