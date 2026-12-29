shader_type spatial;
render_mode cull_disabled;
// A lona velha por cima do kart. "puxa" vai de 0 (coberto) a 1 (no chão): sai primeiro a ponta que a mão segura e o resto vem atrás, ondulando.
#include "comum.gdshaderinc"
uniform float puxa:hint_range(0,1)=0.0; uniform vec3 mao=vec3(1.3,.8,.2); uniform vec3 cor:source_color=vec3(.42,.40,.33);
varying vec3 vp;
void vertex(){
	vec3 p=VERTEX; vp=p; float d=distance(p.xz,mao.xz)/3.2; float k=smoothstep(d*.62,d*.62+.38,puxa); vec3 alvo=vec3(mao.x+.9+(p.x-mao.x)*.42,.02+.11*(.5+.5*sin(p.x*3.1+sin(p.z*2.0)*1.6))*(.5+.5*sin(p.z*2.6+1.3*sin(p.x*1.7)))+.03*sin(p.x*5.0+p.z*3.0)*step(.02,puxa)+.03,mao.z+p.z*.42);
	float o=sin(k*PI); p=mix(p,alvo,k); p.y+=o*(.75+.18*sin(vp.x*4.0+vp.z*3.0+puxa*18.0)); VERTEX=p;
}
void fragment(){
	vec3 dx=dFdx(VERTEX); vec3 dy=dFdy(VERTEX); NORMAL=normalize(mix(NORMAL*(FRONT_FACING?1.0:-1.0),-normalize(cross(dx,dy)),.30)); float t=h21(floor(vp.xz*170.0))*.10; float mancha=smoothstep(.35,.75,.5+.5*sin(vp.x*2.3+sin(vp.z*3.1)*1.4)*sin(vp.z*1.7+1.0));
	ALBEDO=cor*(.82+t)*mix(1.0,.72,mancha); ROUGHNESS=.95; SPECULAR=.12;
}
