#[compute]
#version 450
// Pós-processamento em espaço de tela: desfoque de movimento por vetores (objeto a objeto), raios de luz volumétrica do sol e reflexos de lente.
// São duas passadas, e nenhuma sorteia onde ler: sorteio por pixel aparece como granulado. A primeira deixa n cópias ao longo do caminho; a segunda
// lê só o vão entre duas cópias e o fecha. Os raios saem da primeira no alfa, ainda com degraus, e a segunda os alisa antes de somar.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D cor;
layout(set=0,binding=1) uniform sampler2D prof;
layout(set=0,binding=2) uniform sampler2D veloc;
layout(rgba16f,set=0,binding=3) uniform restrict writeonly image2D sai;
layout(push_constant,std430) uniform P { mat4 repro; vec2 tam; vec2 sol; vec4 cor_raio; float forca; float raio; float copia; float amostras; vec4 ex; } p;
float ign(vec2 v){ return fract(52.9829189*fract(dot(v,vec2(.06711056,.00583715)))); }      // só para os raios, que são alisados depois
vec2 vel(vec2 uv){ vec2 v=textureLod(veloc,uv,0.0).xy; if(v.x<=-.99||v==vec2(0.0)&&textureLod(prof,uv,0.0).r<=0.0){ vec4 q=p.repro*vec4(uv*2.0-1.0,max(textureLod(prof,uv,0.0).r,1e-6),1.0); v=(q.xy/q.w*.5+.5)-uv; } return v; }
void main(){
	ivec2 i=ivec2(gl_GlobalInvocationID.xy); if(any(greaterThanEqual(i,ivec2(p.tam)))) return; vec2 uv=(vec2(i)+.5)/p.tam;
	bool fecha=p.copia>.5; vec4 c=textureLod(cor,uv,0.0); float r=ign(vec2(i)); c.a=0.0;
	if(p.forca>0.0&&textureLod(prof,uv,0.0).r<p.cor_raio.w){
		// o maior vetor da vizinhança leva o borrão um pouco além da borda dos objetos rápidos
		vec2 v=vel(uv); vec2 v0=v; for(int k=0;k<4;k++){ vec2 o=vec2(k<2?float(k)*2.0-1.0:0.0,k<2?0.0:float(k)*2.0-5.0)*14.0/p.tam; vec2 w=vel(uv+o); if(dot(w,w)>dot(v,v)*1.6&&textureLod(prof,uv+o,0.0).r>textureLod(prof,uv,0.0).r) v=w; }
		v*=p.forca; float l=length(v*p.tam); if(l>.8){ float mx=p.tam.y*.030; v*=min(1.0,mx/l); int n=fecha?int(p.ex.y):int(p.amostras); if(fecha) v/=p.amostras; float z=textureLod(prof,uv,0.0).r; vec4 s=c*.001; float w=.001;
			for(int k=0;k<n;k++){ float t=(float(k)+.5)/float(n)-.5; vec2 u=uv+v*t; if(any(lessThan(u,vec2(0.0)))||any(greaterThan(u,vec2(1.0)))) continue; float zz=textureLod(prof,u,0.0).r; vec2 va=vel(u); 
				// um objeto parado na tela (o kart do jogador) nunca vaza para o fundo borrado
				float a=zz>z*1.02+1e-5?clamp(length(va*p.tam)*p.forca/max(l,1.0)*1.5,0.0,1.0):1.0; s+=vec4(textureLod(cor,u,0.0).rgb,1.0)*vec4(vec3(a),0.0); w+=a; }
			c.rgb=s.rgb/w; } }
	if(p.raio>0.0&&!fecha){ vec2 dl=(p.sol-uv); int n=20; float s=0.0,d=1.0; vec2 q=uv+dl*(r/float(n))*.85; for(int k=0;k<n;k++){ vec2 u=clamp(q,vec2(.001),vec2(.999)); float ceu=step(textureLod(prof,u,0.0).r,1e-7); vec3 b=textureLod(cor,u,0.0).rgb; s+=ceu*clamp(dot(b,vec3(.3333)),0.0,2.0)*d; d*=.955; q+=dl*.85/float(n); } c.a=s/float(n); }
	if(p.raio>0.0&&fecha){ vec2 px=1.0/p.tam; float s=0.0; for(int k=0;k<9;k++) s+=textureLod(cor,uv+(vec2(float(k%3),float(k/3))*2.0-1.5)*px,0.0).a; float dist=length((p.sol-uv)*vec2(p.tam.x/p.tam.y,1.0));
		c.rgb+=p.cor_raio.rgb*(s/9.0)*p.raio*exp(-dist*1.9)*mix(1.0,.45,smoothstep(.0022,.0085,textureLod(prof,uv,0.0).r)*step(.02,p.ex.x)); }
	if(p.ex.x>.001&&!fecha){ // reflexos de lente: só quando o disco do sol aparece entre prédios e karts
		float ra=p.tam.x/p.tam.y; float vis=0.0; for(int k=0;k<16;k++){ float a=float(k)*2.399963; vec2 u=p.sol+vec2(cos(a)/ra,sin(a))*.022*sqrt(float(k)/16.0); if(all(greaterThan(u,vec2(0.0)))&&all(lessThan(u,vec2(1.0)))) vis+=step(textureLod(prof,u,0.0).r,1e-7); else vis+=.35; } vis/=16.0;
		float f=p.ex.x*vis; if(f>.002){ vec2 q=(uv-p.sol)*vec2(ra,1.0); float d=length(q); vec3 cs=p.cor_raio.rgb; vec3 l=cs*(exp(-d*d*90.0)*2.2+exp(-d*7.0)*.45);
			float an=atan(q.y,q.x); l+=cs*pow(abs(cos(an*4.0+.3)),60.0)*exp(-d*6.5)*.8; l+=vec3(1.0,.72,.42)*exp(-abs(q.y)*85.0)*exp(-abs(q.x)*1.9)*.42;
			vec2 ei=vec2(.5)-p.sol; for(int k=0;k<5;k++){ float t=k==0?.55:k==1?.9:k==2?1.35:k==3?1.62:2.05; float r2=k==0?.030:k==1?.062:k==2?.024:k==3?.10:.15; vec2 e=(uv-p.sol-ei*t)*vec2(ra,1.0); float g=length(e)/r2; vec3 cg=k==0?vec3(.35,.8,.4):k==1?vec3(.95,.5,.2):k==2?vec3(.3,.6,1.0):k==3?vec3(.85,.35,.55):vec3(.3,.7,.6); l+=cg*(smoothstep(1.0,.82,g)*.030+smoothstep(.18,.0,abs(g-.94))*.030); }
			c.rgb+=l*f*mix(1.0,.30,smoothstep(.0022,.0085,textureLod(prof,uv,0.0).r)); } }
	if(fecha) c.a=1.0; imageStore(sai,i,c);
}
