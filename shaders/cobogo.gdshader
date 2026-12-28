shader_type spatial;
#include "comum.gdshaderinc"
varying vec4 vc; void vertex(){ vc=COLOR; }
void fragment(){ vec2 q=UV/.42; vec2 f=fract(q)-.5; vec2 fw=fwidth(q); float r=max(abs(f.x),abs(f.y)); float b=max(fw.x,fw.y); float furo=1.0-smoothstep(.34-b,.34+b,r); furo=mix(furo,.46,clamp(b*1.6-.2,0.0,1.0)); float cruz=1.0-smoothstep(.04,.05+b,min(abs(f.x),abs(f.y))); furo*=1.0-cruz*.6;
	ALBEDO=mix(lin(vc.rgb)*.9,vec3(.10,.095,.09),furo); ROUGHNESS=.85; NORMAL_MAP=vec3(.5+.25*sign(f.x)*smoothstep(.3,.36,abs(f.x))*(1.0-smoothstep(.36,.42,abs(f.x))),.5,1.0); EMISSION=vec3(1.0,.6,.25)*furo*noite*.35; }
