shader_type spatial;
render_mode cull_disabled;
// Capim e folhas caídas: balançam com o vento da rua e reagem ao deslocamento de ar de quem passa.
// UV.x maior que zero = folha solta (cada uma com o seu número); zero = capim preso, com o alfa dizendo quanto a ponta dobra.
#include "comum.gdshaderinc"
#include "vento.gdshaderinc"
varying vec3 vc;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; mat3 M=mat3(MODEL_MATRIX); vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float s=length(M[0]); vec3 d=vec3(0.0); vec3 sopro=vento_dos_karts(w,4.6);
	if(UV.x>.05){
		float r=UV.x*64.0; float h=h21(vec2(r,floor(o.x*3.1)+floor(o.z*2.7))); float f=min(length(sopro)*1.25+rajada*.16*smoothstep(.4,.9,h),1.0); float t=TIME*(5.0+4.0*h)+h*30.0;
		d=sopro*(.7+h)*1.3+vec3(sin(t)*.55,0.0,cos(t*.8)*.55)*f; d.y+=f*(.35+1.25*h)*(.75+.25*sin(t*.7)); d.y+=sin(t*2.0+VERTEX.x*40.0)*.05*f;
	} else { float a=COLOR.a; float t=TIME*1.9+o.x*.5+o.z*.4; d=(vec3(sin(t),0.0,cos(t*.8))*.035*(1.0+3.0*rajada)+sopro*.42)*a; d.y-=dot(d.xz,d.xz)*1.6; }
	VERTEX+=(transpose(M)*d)/max(s*s,1e-4); vc=lin(COLOR.rgb)*mix(1.0,.85+.3*h21(o.xz),step(UV.x,.05));
}
void fragment(){ ALBEDO=vc; ROUGHNESS=.85; SPECULAR=.15; BACKLIGHT=vc*.35; if(!FRONT_FACING) NORMAL=-NORMAL; }
