shader_type spatial;
render_mode cull_disabled;
// Bichos da rua. O alfa da cor diz que parte é: 1 e 2 pernas, 3 rabo, 4 cabeça, 5 asa, 16 corpo.
// INSTANCE_CUSTOM: x = 0 parado, 1 correndo ou voando; y = compasso próprio; z = para onde a cabeça vira (radianos); w = clareza (pombo ou garça)
#include "comum.gdshaderinc"
uniform float quadril=.45;      // altura em que a perna gira
uniform vec3 pescoco=vec3(0.0,.6,-.28);
uniform int tipo=0;             // 0 quatro patas, 1 ave, 2 caranguejo, 3 peixe
varying vec3 vc;
mat2 g2(float a){ float c=cos(a),s=sin(a); return mat2(vec2(c,s),vec2(-s,c)); }
void vertex(){
	float p=floor(COLOR.a*16.0+.5); float mv=INSTANCE_CUSTOM.x; float f=INSTANCE_CUSTOM.y*40.0; vec3 v=VERTEX; vec3 n=NORMAL; vec3 c=lin(COLOR.rgb);
	if(tipo==0){
		float t=TIME*17.0+f; float peso=smoothstep(quadril,quadril*.55,v.y);
		if(p==1.0||p==2.0){ float a=sin(t+(v.z>0.0?.9:0.0)+(p==2.0?1.4:0.0))*.85*mv*peso; v.yz=g2(a)*(v.yz-vec2(quadril,v.z*.0))+vec2(quadril,0.0); v.y+=max(0.0,cos(t+(p==2.0?1.4:0.0)))*.06*mv*peso; }
		if(p==3.0) v.x+=sin(TIME*(9.0+6.0*mv)+f)*max(0.0,v.y-.55)*.55;
		if(p==4.0){ vec3 q=v-pescoco; q.xz=g2(-INSTANCE_CUSTOM.z)*q.xz; n.xz=g2(-INSTANCE_CUSTOM.z)*n.xz; q.yz=g2(sin(TIME*.9+f)*.10*(1.0-mv))*q.yz; v=q+pescoco; }
		v.y+=abs(sin(t*.5+.4))*.07*mv; v.yz=g2(sin(t)*.07*mv)*(v.yz-vec2(quadril,0.0))+vec2(quadril,0.0);
	} else if(tipo==1){
		float bica=(1.0-mv)*smoothstep(.55,.8,sin(TIME*1.3+f))*(.5+.5*sin(TIME*11.0+f));
		if(p==4.0){ v.yz=g2(bica*1.15)*(v.yz-vec2(.20,-.06))+vec2(.20,-.06); v.z+=sin(TIME*7.0+f)*.012*(1.0-mv); }
		if(p==1.0||p==2.0) v.y=mix(v.y,.12,mv);
		if(p==5.0){ float s=sign(v.x),x=abs(v.x)-.05; vec3 fe=vec3(s*(.078+x*.03),.225-x*.10,v.z+x*.34); float a=sin(TIME*(21.0+4.0*fract(f))+f)*.95+.18; vec3 ab=vec3(s*(.05+x*cos(a*(.6+x))),.21+x*sin(a*(.6+x*.7)),v.z); v=mix(fe,ab,mv); }
		vec3 cinza=c*vec3(.34,.37,.43); if(p==4.0) cinza*=vec3(.75,1.05,.98); bool bico=COLOR.r>COLOR.b*1.25; vc=bico?c:mix(cinza,vec3(.86)*(.55+.5*COLOR.r),INSTANCE_CUSTOM.w); c=vc;
	} else if(tipo==2){
		float t=TIME*22.0+f; if(p==1.0||p==2.0){ float e=smoothstep(.13,.37,abs(v.x)); v.y+=max(0.0,sin(t+(p==2.0?3.14:0.0)+v.z*6.0))*.07*e*mv; v.x+=cos(t+(p==2.0?3.14:0.0))*.05*e*mv; }
		if(p==4.0){ v.y+=(.5+.5*sin(TIME*(2.0+3.0*mv)+f+(v.x>0.0?1.5:0.0)))*.10*smoothstep(-.10,-.30,v.z); }
	} else { v.x+=sin(TIME*24.0+f+v.z*7.0)*.09*smoothstep(-.1,.4,v.z); }
	VERTEX=v; NORMAL=n; vc=c;
}
void fragment(){ ALBEDO=vc; ROUGHNESS=tipo>1?.35:.82; SPECULAR=tipo>1?.5:.25; RIM=.25; RIM_TINT=.7; if(!FRONT_FACING) NORMAL=-NORMAL; }
