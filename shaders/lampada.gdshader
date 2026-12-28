shader_type spatial;
#include "comum.gdshaderinc"
varying vec3 vc; void vertex(){ vc=COLOR.rgb; }
void fragment(){ vec3 c=lin(vc); ALBEDO=c*.8; ROUGHNESS=.3; EMISSION=c*noite*7.0; }
