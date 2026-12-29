shader_type spatial;
// Folhagem do celular: a luz do sol é calculada aqui mesmo, sem o caminho completo de iluminação (que no modo Mobile deixava as folhas pretas).
render_mode cull_disabled,unshaded;
uniform sampler2D tex:source_color,filter_linear_mipmap,repeat_disable;
#include "vento.gdshaderinc"
#include "planta.gdshaderinc"
uniform float forca=.16; uniform float corte=.42;
global uniform vec3 sol_dir; global uniform vec3 sol_cor; global uniform vec3 amb_cor;
varying vec3 vc; varying vec3 lz;
void vertex(){
	vc=COLOR.rgb; vec3 t_,f_; cor_da_planta(MODEL_MATRIX[3].xyz,t_,f_); tom=t_; cflor=f_; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float t=TIME*1.6+w.x*.21+w.z*.17; VERTEX+=vec3(sin(t)+.4*sin(t*2.7),.35*sin(t*1.9+1.0),cos(t*.8))*forca*(1.0+2.6*rajada)*COLOR.a+(transpose(mat3(MODEL_MATRIX))*vento_dos_karts(w,6.5))*.30*COLOR.a;
	vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL); float d=dot(n,sol_dir); lz=amb_cor*(.75+.25*n.y)+sol_cor*(max(d,0.0)*.62+max(-d,0.0)*.20);
}
void fragment(){ vec4 c=texture(tex,UV); c.rgb=pinta(c.rgb); c.a=alfa(c.a,UV,tex)*de_lado(VERTEX); ALBEDO=c.rgb*vc*1.12*lz; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=corte; }
