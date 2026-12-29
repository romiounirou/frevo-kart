shader_type spatial;
// Paredes com janelas: vão com profundidade (paralaxe), esquadria, cortina, interior, pastilha, ar-condicionado e marcas de chuva.
#include "comum.gdshaderinc"
uniform sampler2D parede:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec4 vc; varying vec3 wp; varying vec3 nw;
float vn(vec2 p){ return texture(ruido_sh,p/64.0).b; }
void vertex(){ vc=COLOR; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; nw=(MODEL_MATRIX*vec4(NORMAL,0.0)).xyz; }
void fragment(){
	vec2 u=vec2(UV.x,-UV.y); float e=vc.a; vec3 cp=lin(vc.rgb); float sem=h21(floor(vc.rg*251.0)+floor(vc.b*83.0)); float sem2=fract(sem*17.31);
	vec2 cel,jan; float moldura=.10,fundo=.16; bool torre=false,antigo=false,pele=e>.93;
	if(pele){cel=vec2(1.9,3.05);jan=vec2(.475,.40);moldura=.02;fundo=.07;}      // pele de vidro do chão ao teto
	else if(e>.8){cel=vec2(2.3,3.5);jan=vec2(.24,.32);antigo=true;fundo=.24;}
	else if(e>.7){cel=vec2(2.5,4.1);jan=vec2(.23,.33);antigo=true;fundo=.26;}
	else if(e>.5){cel=vec2(2.3,2.95);jan=vec2(.33,.23);torre=true;moldura=.05;}
	else if(e>.4){cel=vec2(3.4,2.95);jan=vec2(.30,.21);torre=true;moldura=.05;}
	else if(e>.3){cel=vec2(2.7,2.95);jan=vec2(.25,.20);torre=true;moldura=.05;}
	else if(e>.15){cel=vec2(2.8,3.35);jan=vec2(.40,.24);moldura=.06;}
	else {cel=vec2(3.2,3.6);jan=vec2(.44,.38);moldura=.05;fundo=.3;}
	vec2 q=u/cel; vec2 id=floor(q); vec2 fr=fract(q); vec2 fw=fwidth(q)+1e-4; float longe=clamp(max(fw.x,fw.y)*1.6-.2,0.0,1.0);
	float h1=h21(id+floor(vc.rg*97.0)),h2=h21(id*1.31+7.7),h3=h21(id*2.17+3.3);
	vec2 cj=vec2(.5,torre?.56:.52); vec2 jj=jan;
	if(torre&&h21(vec2(id.x,sem*91.0))<.30) jj=vec2(jan.x*.38,jan.y*.55);          // coluna de banheiro/serviço
	vec2 l=abs(fr-cj); float existe=(antigo&&h21(id+sem)<.45)?0.0:1.0; existe*=step(.4,u.y);
	float g=(1.0-smoothstep(jj.x-fw.x,jj.x+fw.x,l.x))*(1.0-smoothstep(jj.y-fw.y,jj.y+fw.y,l.y))*existe;
	vec2 jm=jj+moldura/cel*1.6; float m=(1.0-smoothstep(jm.x-fw.x,jm.x+fw.x,l.x))*(1.0-smoothstep(jm.y-fw.y,jm.y+fw.y,l.y))*existe;
	float cob=jan.x*jan.y*4.0*.8*(antigo?.55:1.0)*step(.4,u.y); g=mix(g,cob,longe); m=mix(m,cob*1.15,longe);
	// direção do olhar no plano da parede
	vec3 Nn=normalize(nw),T=normalize(cross(vec3(0.0,1.0,0.0),Nn)),V=normalize(wp-CAMERA_POSITION_WORLD); float vz=max(abs(dot(V,Nn)),.10); vec2 par=clamp(vec2(dot(V,T),V.y)/vz,vec2(-5.0),vec2(5.0));
	vec2 p1=(fr-cj)+par*fundo/cel; vec2 l1=abs(p1); float vidro=(1.0-smoothstep(jj.x-fw.x,jj.x,l1.x))*(1.0-smoothstep(jj.y-fw.y,jj.y,l1.y)); vidro=mix(vidro,1.0,longe);
	// ---- parede ----
	vec3 tx=texture(parede,u/4.0).rgb; vec3 base=cp; float brilho=.88; float det=1.0-longe;
	if(torre){
		vec3 ac=sem2<.2?vec3(.30,.17,.10):sem2<.4?vec3(.09,.16,.27):sem2<.55?vec3(.10,.22,.18):sem2<.75?vec3(.42,.33,.22):vec3(.22,.23,.25);
		float faixa=step(.40,sem)*step(mod(id.x+floor(sem*7.0),4.0+floor(sem2*3.0)),.5); base=mix(base,ac,faixa*.92);
		vec2 t=u/vec2(.10); vec2 ft=fwidth(t); float vis=clamp(1.0-max(ft.x,ft.y)*1.1,0.0,1.0); vec2 b=abs(fract(t)-.5); float rej=max(smoothstep(.44,.47,b.x),smoothstep(.44,.47,b.y))*vis;
		base*=(1.0+(h21(floor(t)+sem)-.5)*.16*vis); base=mix(base,vec3(.50,.48,.44)*(.5+.5*cp),rej*.55); brilho=mix(.34,.8,rej);
		vec2 t2=u/vec2(cel.x,cel.y); float junta=1.0-smoothstep(.0,.012+fw.y,abs(fract(t2.y+.02)-.02)); base*=1.0-.30*junta*det;
	} else if(!antigo){ float laje_=1.0-smoothstep(.10,.10+fw.y,abs(fr.y-.02)); base=mix(base,min(base*1.18,vec3(.9)),laje_*.8*det); base*=1.0-.35*(1.0-smoothstep(.0,.02+fw.y,abs(fr.y-.12)))*det; }
	vec3 pa=tx*base;
	float idade=.35+.65*fract(sem*5.7); float peit=cj.y-jj.y; float abaixo=smoothstep(.0,.03,peit-fr.y)*(1.0-smoothstep(.0,peit+.02,peit-fr.y))*(1.0-smoothstep(jj.x,jj.x+.06,l.x))*existe;
	float esc=smoothstep(.45,.85,vn(vec2(u.x*5.0,u.y*.35)))*abaixo*.34*det+smoothstep(.52,.88,vn(vec2(u.x*1.7,u.y*.07+sem*9.0)))*.17+smoothstep(.55,.9,vn(u*.45+sem*31.0))*.07;
	pa*=mix(vec3(1.0),vec3(.50,.49,.45),clamp(esc*idade*(torre?.5:.9),0.0,.7)); pa*=mix(vec3(.62,.59,.53),vec3(1.0),smoothstep(-.2,1.3,u.y+vn(u*2.0)*.6)); pa=mix(pa,pa*.72,antigo?0.0:(1.0-smoothstep(0.0,.05,peit-.02-fr.y))*0.0);
	// ar-condicionado sob a janela
	if(!antigo&&!pele){
		vec2 a=(fr-vec2(cj.x+(h2-.5)*jj.x,cj.y-jj.y-.105))*cel; float tem=step(.60,h3)*step(3.0,u.y)*det*step(.2,jj.x);
		float cx=step(abs(a.x),.40)*step(abs(a.y),.27)*tem; float som=step(abs(a.x),.44)*step(abs(a.y+.10),.30)*tem; pa=mix(pa,pa*.45,som*(1.0-cx)); float r=length(a-vec2(-.10,0.0));
		vec3 cc=vec3(.62,.62,.59)*(.85+.3*h1); cc*=1.0-.55*(1.0-smoothstep(.20,.21,r))*(.6+.4*step(.5,fract(r*22.0))); pa=mix(pa,cc,cx);
	}
	// ---- vão ----
	vec3 reb=base*(p1.y>jj.y?.28:p1.y<-jj.y?.95:.55)*.9;                                 // verga, peitoril, ombreira
	vec3 cf=torre?(sem2<.5?vec3(.62):vec3(.09,.085,.08)):antigo?mix(vec3(.75),vec3(.08,.17,.14),step(.5,sem2)):vec3(.42,.43,.43);
	vec2 v=p1/(jj*2.0)+.5; vec2 fv=fw/(jj*2.0); vec2 bv=min(v,1.0-v)*jj*2.0*cel; float esq=max(1.0-smoothstep(.05,.055+fw.x*cel.x,min(bv.x,bv.y)),1.0-smoothstep(.022,.026+fw.x*cel.x,abs(v.x-.5)*jj.x*2.0*cel.x));
	if(antigo) esq=max(esq,1.0-smoothstep(.02,.03+fw.y*cel.y,abs(fract(v.y*3.0)-.5)*jj.y*.66*cel.y*0.0+abs(v.y-.68)*jj.y*2.0*cel.y));
	esq*=1.0-longe; vec2 v2=(fr-cj+par*(fundo+.14)/cel)/(jj*2.0)+.5; vec2 v3=fr-cj+par*(fundo+2.6)/cel;
	vec3 sala=mix(vec3(.020,.024,.028),vec3(.075,.068,.058),vn(v3*2.0+id*3.1))*(.6+.6*h1); sala*=1.0-.4*smoothstep(.2,.9,abs(v3.y));
	float ab=h2<.35?.0:h2<.7?.26:.5; float cort=step(abs(v2.x-.5)*-1.0+.5,ab); if(h1>.86) cort=1.0; vec3 pano=mix(vec3(.60,.57,.50),h3<.25?vec3(.30,.36,.42):vec3(.70,.69,.66),h3)*(.70+.30*sin(v2.x*jj.x*cel.x*70.0)); float pers=step(.55,h3)*step(1.0-h1*.7,v2.y);
	vec3 dentro=mix(sala,pano*.55,cort*det*.9+longe*.25); dentro=mix(dentro,vec3(.52,.51,.47)*(.75+.25*step(.3,fract(v2.y*jj.y*cel.y*22.0))),pers*.9*det);
	vec3 jnl=mix(mix(reb,dentro,vidro),cf,esq*vidro);
	vec3 c=mix(pa,antigo?min(tx*vec3(.86,.83,.75),vec3(.9)):min(pa*1.12+.02,vec3(.9)),m); c=mix(c,jnl,g);
	float gl=g*vidro*(1.0-esq); ALBEDO=c; ROUGHNESS=mix(brilho,.07,gl); METALLIC=gl*.12; SPECULAR=mix(torre?.5:.3,.85,gl); AO=1.0-.35*m*(1.0-g); 
	float aceso=step(.52,h21(id*1.7+floor(vc.gb*61.0)+3.1)); float lz=fract(h1*17.3); vec3 luz=lz<.34?vec3(1.0,.58,.22):lz<.60?vec3(1.0,.74,.42):lz<.80?vec3(1.0,.88,.68):lz<.93?vec3(.80,.90,1.0):vec3(.38,.58,1.0);      // lâmpada quente, neutra, fria e o azul da televisão
	EMISSION=luz*gl*aceso*noite*(.30+.70*h1)*mix(1.0,1.9,longe)*(cort>.5?.55:1.0);
}
