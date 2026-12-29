shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
#include "vento.gdshaderinc"
#include "planta.gdshaderinc"
uniform float forca=.16; uniform float corte=.42;
varying vec3 vc;
void vertex(){ vc=COLOR.rgb; vec3 t_,f_; cor_da_planta(MODEL_MATRIX[3].xyz,t_,f_); tom=t_; cflor=f_; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float t=TIME*1.6+w.x*.21+w.z*.17; VERTEX+=vec3(sin(t)+.4*sin(t*2.7),.35*sin(t*1.9+1.0),cos(t*.8))*forca*(1.0+2.6*rajada)*COLOR.a+(transpose(mat3(MODEL_MATRIX))*vento_dos_karts(w,6.5))*.30*COLOR.a; }
void fragment(){ if(!FRONT_FACING) NORMAL=-NORMAL; vec4 c=texture(tex,UV); c.rgb=pinta(c.rgb); c.a=alfa(c.a,UV,tex)*de_lado(VERTEX); ALBEDO=c.rgb*vc*1.12; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=corte; ROUGHNESS=.62; SPECULAR=.25; BACKLIGHT=c.rgb*vec3(.55,.62,.22); }
