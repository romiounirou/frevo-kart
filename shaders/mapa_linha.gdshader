shader_type canvas_item;
// Ruas do mapa da cidade: cada linha tem largura em metros, com um mínimo em pontos da tela, e a beirada sai lisa em qualquer aproximação.
// Na malha, UV é para onde o canto se afasta do eixo, a cor guarda a meia largura no canal alfa (x 32 m), e os cantos vêm em pares: esquerda, direita.
uniform float escala=1.0; uniform float minimo=.6; uniform float extra=0.0; uniform vec4 cor:source_color=vec4(1.0);
varying float d; varying float m;
void vertex(){ m=max(COLOR.a*32.0*escala,minimo)+extra; float q=m+1.0; VERTEX+=UV*q/escala; d=(VERTEX_ID%2==0?-q:q); }
void fragment(){ COLOR=vec4(cor.rgb,cor.a*clamp(m+.5-abs(d),0.0,1.0)*clamp(m*1.6,0.0,1.0)); }
