// Deslocamento de ar dos karts e rajadas de vento (scripts/cena_viva.gd). xyz = ponto logo atrás do kart, w = força de 0 a 1.
global uniform vec4 sopro_a; global uniform vec4 sopro_b; global uniform float rajada;
vec3 um_sopro(vec3 p,vec4 k,float r){ vec3 d=p-k.xyz; float l=length(d.xz)+.001; float q=1.0-smoothstep(r*.15,r,length(vec3(d.x,d.y*.6,d.z))); return vec3(d.x/l,.25,d.z/l)*q*k.w; }
vec3 vento_dos_karts(vec3 p,float r){ return um_sopro(p,sopro_a,r)+um_sopro(p,sopro_b,r); }
