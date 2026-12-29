shader_type canvas_item;
// Ar quente em cima da pedra: a imagem treme só perto do horizonte.
uniform sampler2D tela:hint_screen_texture,filter_linear,repeat_disable; uniform float forca=0.0; uniform float linha=.52;
void fragment(){ vec2 u=SCREEN_UV; float f=forca*exp(-pow((u.y-linha)/.13,2.0)); u.x+=f*(sin(u.y*210.0-TIME*7.0)*.0016+sin(u.y*97.0-TIME*4.3+u.x*22.0)*.0019); u.y+=f*sin(u.x*70.0+u.y*140.0-TIME*6.0)*.0016; COLOR=vec4(texture(tela,u).rgb,1.0); }
