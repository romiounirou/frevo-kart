shader_type spatial;
render_mode cull_disabled;
// Plateia: braços e cabeça articulados no próprio shader; roupa e tom de pele mudam de pessoa para pessoa.
// Alfa da cor = (parte*3 + tipo + .5)/16   parte: corpo, braço dir., braço esq., cabeça, bandeira   tipo: pele, roupa, fixo
#include "comum.gdshaderinc"
#include "vento.gdshaderinc"
uniform int gesto=0;   // 0 viva, 1 palmas, 2 aceno, 3 celular, 4 frevo, 5 soco no ar, 6 bandeira, 7 andando
varying vec3 vc; varying float pele;
mat3 rz(float a){ float c=cos(a),s=sin(a); return mat3(vec3(c,s,0),vec3(-s,c,0),vec3(0,0,1)); }
mat3 ry(float a){ float c=cos(a),s=sin(a); return mat3(vec3(c,0,-s),vec3(0,1,0),vec3(s,0,c)); }
mat3 rx(float a){ float c=cos(a),s=sin(a); return mat3(vec3(1,0,0),vec3(0,c,s),vec3(0,-s,c)); }
void vertex(){
	float cod=floor(COLOR.a*16.0); float parte=floor(cod/3.0+.01),tipo=cod-parte*3.0; float k=float(INSTANCE_ID); float a=h21(vec2(k*.73,k*.19+2.0)),b=h21(vec2(k*.31+9.0,k*.57)); float t=TIME*(4.2+a*2.4)+b*40.0;
	vec3 org=MODEL_MATRIX[3].xyz; vec3 ka=sopro_a.xyz-org,kb=sopro_b.xyz-org; bool ma=dot(ka.xz,ka.xz)<dot(kb.xz,kb.xz)||sopro_b.w<.01; vec3 kp=ma?ka:kb; float kd=length(kp.xz); float anima=(1.0-smoothstep(9.0,30.0,kd))*(ma?sopro_a.w:sopro_b.w); float susto=(1.0-smoothstep(2.0,5.0,kd))*(ma?sopro_a.w:sopro_b.w);
	float ola=smoothstep(.80,.90,fract((org.x+org.z)/95.0-TIME*.16))*smoothstep(1.0,.94,fract((org.x+org.z)/95.0-TIME*.16))*step(.62,fract(TIME/26.0)); vec3 kl=transpose(mat3(MODEL_MATRIX))*kp; float olha=clamp(atan(-kl.x,-kl.z),-1.15,1.15)*(1.0-smoothstep(22.0,48.0,kd)); float vai=1.0+.75*anima;
	vec3 v=VERTEX; mat3 R=mat3(1.0); vec3 p=vec3(0.0); bool dir=parte==1.0||parte==4.0,esq=parte==2.0; float lado=esq?-1.0:1.0;
	if(dir||esq){ p=vec3(lado*.185,1.355,0.0);
		if(gesto==0) R=rz(lado*(sin(t)*.20*vai-.05))*rx(sin(t*.9+lado)*.12);
		else if(gesto==1) R=ry(lado*(.10+.16*vai*sin(t*2.1)));
		else if(gesto==2&&dir) R=rz(sin(t*1.5)*.34*vai-.05);
		else if(gesto==3) R=rx(sin(t*.25)*.05);
		else if(gesto==4) R=dir?rz(sin(t)*.28)*rx(sin(t*.5)*.25):rz(-sin(t+.8)*.30);
		else if(gesto==5&&dir) R=rx(-.15-.35*abs(sin(t)))*rz(-.05);
		else if(gesto==6) R=dir?rz(sin(t*.55)*.20):rz(sin(t*.55)*.05);
	} else if(parte==3.0){ p=vec3(0.0,1.50,0.0); R=ry(mix(sin(t*.31+a*6.0)*.38,olha,1.0-smoothstep(22.0,48.0,kd)))*rz(sin(t*.5)*.07); }
	if(gesto==7){
		t=TIME*(6.4+a*1.4)+b*40.0;
		if(dir||esq) R=rx(lado*sin(t)*.55);
		else if(parte==3.0) R=ry(mix(sin(t*.12)*.3,olha,anima));
		else if(v.y<.86){ p=vec3(0.0,.86,0.0); float l=v.x>0.0?-1.0:1.0; float at=smoothstep(.86,.70,v.y); R=rx(l*sin(t)*.52*at); if(v.y<.48) v.z+=max(0.0,l*cos(t))*.16*smoothstep(.48,.1,v.y); }
	}
	v=R*(v-p)+p; vec3 n=R*NORMAL;
	if(parte==4.0){ float x=max(v.x-.3,0.0); v.z+=sin(x*7.0-t*2.2)*.09*x; v.y+=sin(x*5.0-t*1.7)*.03*x; }
	float pulo=gesto==4?.20:gesto==0||gesto==5?.13:gesto==1?.03:gesto==2?.05:0.0; pulo+=anima*(gesto==3?.05:.13); if(gesto==7) t=0.0; float y0=abs(sin(t)); v.y+=y0*pulo*step(.25,b)+ola*.34; v.z+=susto*.16*v.y; v.y+=susto*.05; float giro=sin(t*.5)*(gesto==4?.45:.10); v=ry(giro)*v; n=ry(giro)*n; v.x+=sin(t*.5)*.035*v.y; v*=.94+.12*a;
	VERTEX=v; NORMAL=n; vec3 c=lin(COLOR.rgb);
	if(tipo==1.0){ vec3 C[10]=vec3[](vec3(.75,.03,.04),vec3(.95,.60,.02),vec3(.03,.13,.55),vec3(.03,.33,.09),vec3(.80,.18,.02),vec3(.86,.85,.80),vec3(.30,.04,.45),vec3(.02,.42,.48),vec3(.80,.12,.33),vec3(.07,.08,.10)); if(b>.12) c=C[int(floor(a*9.99))]; }
	if(tipo==0.0) c*=mix(.42,1.25,b);
	vc=c; pele=step(tipo,.5);
}
void fragment(){ ALBEDO=vc; ROUGHNESS=mix(.85,.55,pele); SPECULAR=mix(.25,.45,pele); if(!FRONT_FACING) NORMAL=-NORMAL; }
