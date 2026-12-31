shader_type canvas_item;
// Sensação de velocidade por cima da cena: borrão radial nas bordas, linhas de vento, vinheta, lente molhada e farinha do mela-mela.
uniform sampler2D tela:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D farinha:filter_linear,repeat_disable; uniform sampler2D ruido:filter_linear,repeat_enable;
uniform float vel=0.0; uniform float turbo=0.0; uniform float mela=0.0; uniform float chuva=0.0; uniform float dano=0.0; uniform vec2 centro=vec2(.5,.46); uniform float razao=1.78; uniform float semente=0.0; uniform float efeitos=1.0; uniform float calor=0.0; uniform float horizonte=.45;
float h(float n){ return fract(sin(n*91.345)*47453.5453); }
void fragment(){
	vec2 uv=SCREEN_UV; vec2 d=uv-centro; float r=length(d*vec2(razao,1.0)); float borda=smoothstep(.34,1.05,r);
	vec2 des=vec2(0.0); float gota=0.0;
	if(chuva>0.0){ for(int k=0;k<2;k++){ vec2 g=vec2(uv.x*razao,uv.y)*(k==0?9.0:16.0); g.y-=TIME*(k==0?.35:.9)*(.5+h(floor(g.x)+float(k)*7.0)); vec2 i=floor(g),f=fract(g)-.5; float q=h(i.x*3.1+i.y*7.7+float(k)); vec2 o=f-vec2(h(q*5.0)-.5,h(q*9.0)-.5)*.5; o.y*=.75; float a=smoothstep(.17*q,.0,length(o))*step(.62,q)*chuva; des-=o*a*.10; gota=max(gota,a); } }
	if(calor>.05){ float fx=smoothstep(.085,.0,abs(uv.y-horizonte-.03))*calor; des+=vec2(sin(uv.y*170.0+TIME*6.0+sin(uv.x*31.0+TIME*2.3)*2.4),sin(uv.x*64.0-TIME*4.0+uv.y*140.0))*vec2(.00042,.0008)*fx; }
	float forca=borda*(vel*.020+turbo*.050)*efeitos; vec3 c=vec3(0.0); float px=forca*length(d/SCREEN_PIXEL_SIZE)/12.0;
	// Doze leituras em passos iguais, sem sorteio: cada uma vem de uma cópia da tela borrada na medida do passo, e assim não sobra vão nem granulado. O vermelho e o azul andam um passo para cada lado do verde.
	if(px>.06){ float n=log2(max(px,1.0)); for(int k=0;k<14;k++){ vec3 q=textureLod(tela,clamp(uv+des-d*forca*(float(k)-.5)/12.0,vec2(.001),vec2(.999)),n).rgb; c+=q*vec3(k>1?1.0:0.0,k>0&&k<13?1.0:0.0,k<12?1.0:0.0); } c/=12.0; }
	else c=textureLod(tela,uv+des,0.0).rgb;
	// linhas de vento partindo do ponto de fuga
	float al=max(turbo,smoothstep(.72,1.05,vel)*.55)*efeitos;
	if(al>.01){ float an=atan(d.y,d.x*razao)/6.2831853+.5; float l=0.0; for(int k=0;k<2;k++){ float n=k==0?90.0:150.0; float i=floor(an*n); float tq=floor(TIME*(k==0?11.0:15.0)+h(i+float(k)*31.0)*7.0); float q=h(i*1.7+tq*3.3+float(k)*9.0); float ini=.42+.45*h(q*13.0); float f=abs(fract(an*n)-.5); l+=step(.86,q)*smoothstep(.5*(.35+.4*q),.0,f)*smoothstep(ini,ini+.16,r)*(.35+.65*h(q*3.0)); } c+=vec3(1.0,.985,.95)*l*al*.42*(.35+.65*(1.0-dot(c,vec3(.33)))); }
	c*=1.0-smoothstep(.62,1.35,r)*(.20+.16*vel*efeitos); c=mix(c,vec3(.75,.04,.02),dano*borda*.55);
	if(mela>0.0){ float m=0.0; vec3 mc=vec3(0.0); for(int k=0;k<6;k++){ float q=h(semente+float(k)*3.7); vec2 p=vec2(h(q*7.0+1.0),h(q*11.0+2.0))*vec2(.92,.80)+vec2(.04,.06); float s=.30+.34*h(q*17.0); vec2 e=(uv-p)*vec2(razao,1.0)/s; e.y-=max(0.0,(1.0-mela))*.35*h(q*5.0); float a=q*6.28; e=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*e; if(abs(e.x)<.5&&abs(e.y)<.5){ vec4 t=texture(farinha,e+.5); float v=t.a*smoothstep(0.0,.35,mela-h(q*23.0)*.35); m=max(m,v); mc=max(mc,t.rgb*v); } } c=mix(c,mc/max(m,.001),m*.96); }
	c+=(fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5)/255.0; COLOR=vec4(c,1.0);      // meio degrau de cor, invisível: só evita faixas no céu
}
