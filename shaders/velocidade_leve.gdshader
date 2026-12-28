shader_type canvas_item;
// Velocidade no celular: linhas de vento, farinha e pancada desenhadas por cima, sem copiar a tela.
uniform sampler2D farinha:filter_linear,repeat_disable;
uniform float vel=0.0; uniform float turbo=0.0; uniform float mela=0.0; uniform float dano=0.0; uniform vec2 centro=vec2(.5,.46); uniform float razao=1.78; uniform float semente=0.0; uniform float efeitos=1.0;
float h(float n){ return fract(sin(n*91.345)*47453.5453); }
void fragment(){
	vec2 uv=SCREEN_UV; vec2 d=uv-centro; float r=length(d*vec2(razao,1.0)); vec3 c=vec3(1.0,.985,.95); float a=0.0;
	float al=max(turbo,smoothstep(.72,1.05,vel)*.55)*max(efeitos,.6);
	if(al>.01&&r>.42){ float an=atan(d.y,d.x*razao)/6.2831853+.5; float i=floor(an*110.0); float tq=floor(TIME*12.0+h(i)*7.0); float q=h(i*1.7+tq*3.3); float ini=.42+.45*h(q*13.0); a=step(.86,q)*smoothstep(.5*(.35+.4*q),.0,abs(fract(an*110.0)-.5))*smoothstep(ini,ini+.16,r)*(.35+.65*h(q*3.0))*al*.45; }
	float dn=dano*smoothstep(.34,1.05,r)*.55; c=mix(c,vec3(.75,.04,.02),dn/max(a+dn,.001)); a=max(a,dn);
	if(mela>0.0){ float m=0.0; for(int k=0;k<5;k++){ float q=h(semente+float(k)*3.7); vec2 p=vec2(h(q*7.0+1.0),h(q*11.0+2.0))*vec2(.92,.80)+vec2(.04,.06); vec2 e=(uv-p)*vec2(razao,1.0)/(.30+.34*h(q*17.0)); e.y-=(1.0-mela)*.35*h(q*5.0); if(abs(e.x)<.5&&abs(e.y)<.5) m=max(m,texture(farinha,e+.5).a); } m*=smoothstep(0.0,.4,mela); c=mix(c,vec3(.96,.93,.86),m); a=max(a,m*.96); }
	COLOR=vec4(c,a);
}
