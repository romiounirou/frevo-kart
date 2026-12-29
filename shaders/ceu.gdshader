shader_type sky;
// Não usar TIME aqui: com ele o Godot refaz os reflexos do céu inteiro a cada quadro.
// Céu HDR (tools/07_ceus.py): dispersão atmosférica e nuvens volumétricas já calculadas; aqui entram disco do sol, a Lua, as estrelas e o véu do horizonte.
uniform sampler2D hdr:filter_linear,repeat_enable,hint_default_black;
uniform sampler2D astros:filter_linear,repeat_enable,hint_default_black; uniform sampler2D lua:filter_linear,repeat_disable,hint_default_black;
uniform vec3 chao:source_color=vec3(.42,.42,.38); uniform vec3 cor_sol:source_color=vec3(1.0,.93,.8);
uniform float estrelas=0.0; uniform float brilho=1.0; uniform float satur=1.0; uniform float giro=0.0; uniform float vento=.00012;
const float EL0=1.5707963,EL1=-.0698132;
vec2 onde(vec3 d){ float el=asin(clamp(d.y,-.06,1.0)); return vec2((atan(d.x,-d.z)-giro)/6.2831853+.5,clamp((el-EL0)/(EL1-EL0),.001,.999)); }
vec3 pano(vec3 d){ return textureLod(hdr,onde(d),0.0).rgb; }
void sky(){
	vec3 d=EYEDIR; vec3 s=LIGHT0_ENABLED?LIGHT0_DIRECTION:vec3(0.0,1.0,0.0); float m=max(dot(d,s),0.0);
	vec3 c=pano(d); float l=dot(c,vec3(.2126,.7152,.0722)); c=max(mix(vec3(l),c,satur),0.0)*brilho;
	if(!AT_CUBEMAP_PASS){
		float ceu_livre=1.0;
		if(d.y>0.0&&estrelas>0.0){ // estrelas reais (tools/10_estrelas.py): RGB = astros, A = quanto a nuvem deixa passar
			vec4 e=textureLod(astros,onde(d),0.0); ceu_livre=mix(1.0,e.a,step(.5,estrelas)); c+=pow(e.rgb,vec3(2.2))*4.8*estrelas*ceu_livre*smoothstep(.0,.10,d.y)*(1.0-smoothstep(.16,.42,l*brilho)); }
		if(estrelas>.5){ // Lua cheia com as manchas de verdade
			vec3 x=normalize(cross(vec3(0.0,1.0,0.0),s)),y=cross(s,x); vec2 q=vec2(-dot(d,x),-dot(d,y))/.040; float r=length(q);
			if(m>0.0&&r<1.35){ float t=pow(textureLod(lua,q*.5+.5,0.0).r,1.5); float b=smoothstep(1.0,.965,r); c=mix(c,vec3(1.0,.97,.90)*(.10+t*1.05),b*(.25+.75*ceu_livre)); }
			c+=vec3(.60,.70,1.0)*(exp(-max(r-1.0,0.0)*1.1)*.14+exp(-r*.16)*.045)*step(0.0,m); }
		else c+=cor_sol*smoothstep(.99935,.9997,m)*16.0*smoothstep(-.01,.02,d.y);
	}
	if(d.y<0.0) c=mix(c,chao,clamp(-d.y*7.0,0.0,1.0));
	COLOR=c;
}
