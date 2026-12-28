shader_type sky;
// Não usar TIME aqui: com ele o Godot refaz os reflexos do céu inteiro a cada quadro.
// Céu HDR (tools/07_ceus.py): dispersão atmosférica e nuvens volumétricas já calculadas; aqui entram disco do sol ou lua, estrelas e o véu do horizonte.
uniform sampler2D hdr:filter_linear,repeat_enable,hint_default_black;
uniform vec3 chao:source_color=vec3(.42,.42,.38); uniform vec3 cor_sol:source_color=vec3(1.0,.93,.8);
uniform float estrelas=0.0; uniform float brilho=1.0; uniform float satur=1.0; uniform float giro=0.0; uniform float vento=.00012;
const float EL0=1.5707963,EL1=-.0698132;
vec3 pano(vec3 d){ float el=asin(clamp(d.y,-.06,1.0)); vec2 uv=vec2((atan(d.x,-d.z)-giro)/6.2831853+.5,(el-EL0)/(EL1-EL0)); return textureLod(hdr,vec2(uv.x,clamp(uv.y,.001,.999)),0.0).rgb; }
void sky(){
	vec3 d=EYEDIR; vec3 s=LIGHT0_ENABLED?LIGHT0_DIRECTION:vec3(0.0,1.0,0.0); float m=max(dot(d,s),0.0);
	vec3 c=pano(d); float l=dot(c,vec3(.2126,.7152,.0722)); c=max(mix(vec3(l),c,satur),0.0)*brilho;
	if(d.y>0.0&&estrelas>0.0){ vec2 g=d.xz/(d.y+.35)*90.0; vec2 i=floor(g); float r=fract(sin(dot(i,vec2(12.9898,78.233)))*43758.5453); vec2 f=fract(g)-.5; c+=vec3(.9,.95,1.0)*step(.985,r)*smoothstep(.22,.0,length(f))*estrelas*(.55+.45*fract(r*977.0))*smoothstep(.02,.3,d.y)*(1.0-smoothstep(.10,.22,l*brilho)); }
	if(!AT_CUBEMAP_PASS){ float disco=estrelas>.5?smoothstep(.9989,.9992,m)*.10:smoothstep(.99935,.9997,m)*(1.0-smoothstep(.9,2.6,l*brilho)*.0); c+=cor_sol*disco*16.0*smoothstep(-.01,.02,d.y); }
	if(d.y<0.0) c=mix(c,chao,clamp(-d.y*7.0,0.0,1.0));
	COLOR=c;
}
