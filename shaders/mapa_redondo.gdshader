shader_type canvas_item;
// Minimapa: um pedaço redondo da imagem do bairro, girado com o jogador, que fica um pouco abaixo do meio.
uniform vec2 centro=vec2(.5); uniform vec2 giro=vec2(1.0,0.0); uniform float passo=.42;
void fragment(){
	vec2 p=UV-vec2(.5,.62); vec2 q=vec2(p.x*giro.x+p.y*giro.y,p.y*giro.x-p.x*giro.y)*passo+centro;
	float r=length(UV-.5); float b=max(fwidth(r),.002)*1.4; COLOR=vec4(texture(TEXTURE,q).rgb,smoothstep(.5,.5-b,r));
}
