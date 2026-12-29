shader_type spatial;
// Paredes com janelas para as qualidades Baixa e Média do celular: mesma divisão de janelas e cores do shader completo, sem o interior em paralaxe.
#include "comum.gdshaderinc"
uniform sampler2D parede:source_color,filter_linear_mipmap,repeat_enable;
varying vec4 vc; varying flat vec3 cp; varying flat vec2 sm; varying flat vec4 cj; varying flat vec3 tp;   // cp cor, sm sorteios do prédio, cj tamanho da célula e do vão, tp torre, antigo, moldura
void vertex(){
	vc=COLOR; cp=lin(COLOR.rgb); float e=COLOR.a; sm.x=h21(floor(COLOR.rg*251.0)+floor(COLOR.b*83.0)); sm.y=fract(sm.x*17.31); tp=vec3(0.0,0.0,.05);
	if(e>.93){cj=vec4(1.9,3.05,.475,.40);tp=vec3(0.0,0.0,.02);} else if(e>.8){cj=vec4(2.3,3.5,.24,.32);tp=vec3(0.0,1.0,.10);} else if(e>.7){cj=vec4(2.5,4.1,.23,.33);tp=vec3(0.0,1.0,.10);}
	else if(e>.5){cj=vec4(2.3,2.95,.33,.23);tp.x=1.0;} else if(e>.4){cj=vec4(3.4,2.95,.30,.21);tp.x=1.0;} else if(e>.3){cj=vec4(2.7,2.95,.25,.20);tp.x=1.0;}
	else if(e>.15) cj=vec4(2.8,3.35,.40,.24); else cj=vec4(3.2,3.6,.44,.38);
}
void fragment(){
	vec2 u=vec2(UV.x,-UV.y); vec2 q=u/cj.xy; vec2 id=floor(q),fr=fract(q); vec2 fw=fwidth(q)+1e-4; float longe=clamp(max(fw.x,fw.y)*1.6-.2,0.0,1.0); float h1=h21(id+sm*97.0),h2=fract(h1*31.7);
	vec2 jj=cj.zw; if(tp.x>.5&&h21(vec2(id.x,sm.x*91.0))<.30) jj*=vec2(.38,.55); vec2 l=abs(fr-vec2(.5,mix(.52,.56,tp.x))); float existe=step(.4,u.y)*(1.0-tp.y*step(fract(h1*7.3+sm.x),.45));
	vec2 a=1.0-smoothstep(jj-fw,jj+fw,l); vec2 jm=jj+tp.z*1.6/cj.xy; vec2 b=1.0-smoothstep(jm-fw,jm+fw,l); float g=a.x*a.y*existe,m=b.x*b.y*existe; float cob=cj.z*cj.w*3.2*mix(1.0,.55,tp.y)*step(.4,u.y); g=mix(g,cob,longe); m=mix(m,cob*1.15,longe);
	vec3 tx=texture(parede,u/4.0).rgb; vec3 base=cp;
	if(tp.x>.5){ vec3 ac=sm.y<.2?vec3(.30,.17,.10):sm.y<.4?vec3(.09,.16,.27):sm.y<.55?vec3(.10,.22,.18):sm.y<.75?vec3(.42,.33,.22):vec3(.22,.23,.25); base=mix(base,ac,step(.40,sm.x)*step(mod(id.x+floor(sm.x*7.0),4.0+floor(sm.y*3.0)),.5)*.92); }
	base*=1.0-.28*(1.0-smoothstep(.0,.03+fw.y,fr.y))*(1.0-longe)*(1.0-tp.y);
	float suja=texture(ruido_sh,vec2(u.x*.03,u.y*.004)+sm).b; vec3 pa=tx*base*mix(1.0,.82,smoothstep(.45,.85,suja)*(.35+.5*sm.y))*mix(.72,1.0,smoothstep(-.2,1.4,u.y));
	float topo=smoothstep(jj.y*.55,jj.y,(fr.y-.52))*(1.0-longe); float mont=(1.0-smoothstep(.018,.022+fw.x,l.x))*(1.0-longe);      // sombra da verga e montante do meio
	vec3 dentro=mix(vec3(.030,.036,.042),h2<.4?vec3(.36,.35,.32):vec3(.10,.10,.095),step(.45,h1))*(1.0-.6*topo); dentro=mix(dentro,tp.y>.5?vec3(.62):vec3(.42,.43,.43),mont);
	vec3 mold=mix(min(pa*1.12+.02,vec3(.9)),min(tx*vec3(.86,.83,.75),vec3(.9)),tp.y); ALBEDO=mix(mix(pa,mold,m),dentro,g); float gl=g*(1.0-mont); ROUGHNESS=mix(.85,.12,gl); SPECULAR=mix(.3,.8,gl);
	float lz=fract(h2*17.3); vec3 luz=lz<.34?vec3(1.0,.58,.22):lz<.60?vec3(1.0,.74,.42):lz<.80?vec3(1.0,.88,.68):lz<.93?vec3(.80,.90,1.0):vec3(.38,.58,1.0);      // lâmpada quente, neutra, fria e o azul da televisão
	EMISSION=luz*gl*step(.48,h1)*noite*(.30+.70*h2)*mix(1.0,1.9,longe);
}
