shader_type spatial;
render_mode cull_disabled;
// Asas batem conforme a distância do corpo; cada ave tem o seu compasso e às vezes só plana.
#include "comum.gdshaderinc"
varying vec3 vc;
void vertex(){
	float k=float(INSTANCE_ID); float a=h21(vec2(k*.73,k*.19+2.0)); float t=TIME*(8.0+a*4.0)+a*30.0; float plana=smoothstep(-.2,.5,sin(TIME*.6+a*20.0)); float x=abs(VERTEX.x);
	VERTEX.y+=x*x*.9*sin(t)*plana+x*.12; vc=lin(COLOR.rgb);
}
void fragment(){ ALBEDO=vc*.9; ROUGHNESS=.9; SPECULAR=.1; if(!FRONT_FACING) NORMAL=-NORMAL; }
