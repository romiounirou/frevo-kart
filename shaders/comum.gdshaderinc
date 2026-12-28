global uniform float noite;
global uniform float molhado;
global uniform float calor;
global uniform float dourado;
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float rv(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*f*(f*(f*6.0-15.0)+10.0); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float s=0.0,a=.5; mat2 m=mat2(vec2(1.6,1.2),vec2(-1.2,1.6)); for(int i=0;i<5;i++){ s+=a*rv(p); p=m*p+3.7; a*=.5; } return s; }
vec2 celulas(vec2 p){ vec2 i=floor(p),f=fract(p); float a=9.0,b=9.0; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 g=vec2(float(x),float(y)); vec2 o=vec2(h21(i+g),h21(i+g+37.7)); float d=length(g+o-f); if(d<a){ b=a; a=d; } else if(d<b) b=d; } return vec2(a,b); }
vec3 lin(vec3 c){ return mix(pow((c+0.055)/1.055,vec3(2.4)),c/12.92,lessThan(c,vec3(0.04045))); }
float faixa_s(float x,float a,float b,float f){ return smoothstep(a-f,a+f,x)*(1.0-smoothstep(b-f,b+f,x)); }
