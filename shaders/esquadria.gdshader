shader_type spatial;
#include "comum.gdshaderinc"
varying vec4 vc; varying vec3 wp;
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 u=UV; vec2 f=fract(u); vec2 d=min(f,1.0-f); vec2 fw=fwidth(u); vec3 cm=lin(vc.rgb); float seed=h21(floor(wp.xz*.7)+floor(wp.y*.4));
	if(vc.a>.55&&vc.a<.9){   // porta de enrolar
		float o=sin(-u.y*52.0); float suj=h21(floor(vec2(u.x*3.0,u.y*2.0)+seed*9.0)); ALBEDO=mix(cm,vec3(.42,.42,.40),.55)*(.72+.20*o)*(.88+.2*suj); METALLIC=.35; ROUGHNESS=.55; NORMAL_MAP=vec3(.5,.5+.3*cos(-u.y*52.0),1.0);
	} else if(vc.a>.5){
		float al=min(smoothstep(.08,.16,d.x),smoothstep(.06,.11,d.y)); float bis=al-min(smoothstep(.16,.24,d.x),smoothstep(.11,.16,d.y));
		float fres=1.0-smoothstep(.0,.02+fw.x,min(d.x,1.0)); float rip=sin(u.x*70.0)*.03;
		ALBEDO=cm*(.72+.28*al+.25*bis+rip)*(1.0-.6*fres*(1.0-step(.02,abs(f.x-.0)))); ROUGHNESS=.5; NORMAL_MAP=vec3(.5+bis*.25*sign(f.x-.5),.5+bis*.2*sign(.5-f.y),1.0);
	} else {
		float q=max(1.0-smoothstep(.05,.055+fw.x,d.x),1.0-smoothstep(.04,.045+fw.y,d.y));
		vec3 v=mix(vec3(.02,.03,.04),vec3(.07,.09,.10),seed); float cortina=step(.55,seed)*smoothstep(.35,.0,abs(fract(u.x*.5)-.5)-.18)*.0+step(.6,seed)*.12;
		ALBEDO=mix(v+cortina,mix(cm,vec3(.85),.0),q); ROUGHNESS=mix(.06,.6,q); METALLIC=(1.0-q)*.35; SPECULAR=.75;
		EMISSION=vec3(1.0,.66,.30)*(1.0-q)*step(.42,seed)*noite*(.22+.5*seed);
	}
}
