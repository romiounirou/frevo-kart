// Cor própria de cada planta (tirada da posição dela no mapa), flores tingidas e folhas que não somem de longe.
uniform vec3 flor=vec3(-1.0); varying vec3 tom; varying vec3 cflor;
void cor_da_planta(vec3 o,out vec3 tm,out vec3 cf){
	float a=fract(sin(dot(floor(o.xz*4.0),vec2(12.9898,78.233)))*43758.5453),b=fract(a*57.31); tm=mix(vec3(1.13,1.02,.72),vec3(.84,1.0,1.05),a)*mix(.84,1.12,b);
	float c=fract(a*13.7)*6.0; cf=flor.x>.01||flor.y>.01?flor*mix(.85,1.15,b):c<1.6?vec3(.86,.07,.34):c<2.6?vec3(.95,.20,.03):c<3.5?vec3(.98,.60,.04):c<4.6?vec3(.80,.30,.75):vec3(.95,.93,.88);
}
vec3 pinta(vec3 c){ if(flor.x<0.0) return c*tom; float f=smoothstep(.22,.42,c.b); return mix(c*tom,c*cflor,f); }
uniform float enche=.22; uniform float rente=1.0;
// ramo visto de lado viraria um risco: some antes disso
float de_lado(vec3 v){ vec3 n=normalize(cross(dFdx(v),dFdy(v))); return mix(1.0,smoothstep(.06,.34,abs(dot(n,normalize(v)))),rente); }
// a média das mipmaps esvazia a copa: longe, o corte acompanha
float alfa(float a,vec2 uv,sampler2D t){ vec2 d=max(abs(dFdx(uv)),abs(dFdy(uv)))*vec2(textureSize(t,0)); return a*(1.0+max(0.0,log2(max(d.x,d.y)))*enche); }
