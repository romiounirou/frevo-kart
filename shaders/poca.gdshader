shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D ondas:hint_normal,repeat_enable,filter_linear_mipmap; uniform sampler2D ruido:repeat_enable,filter_linear_mipmap;
uniform sampler2D espelho:filter_linear_mipmap,repeat_disable,hint_default_black; uniform float tem_espelho=0.0; uniform float plano=0.0;
varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float r=length(UV-.5)*2.0+(texture(ruido,w.xz/9.0).g-.5)*.75; float a=1.0-smoothstep(.78,.86,r); vec2 n=texture(ondas,w.xz/2.2+TIME*.04).xy-.5;
	NORMAL_MAP=mix(vec3(.5,.5,1.0),vec3(n+.5,1.0),.35); vec3 vw=normalize(CAMERA_POSITION_WORLD-w); float F=.03+.97*pow(1.0-clamp(vw.y,0.0,1.0),5.0);
	float v=tem_espelho*(1.0-smoothstep(.25,1.1,abs(w.y-plano))); EMISSION=textureLod(espelho,vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+n*.03,.6).rgb*min(F*1.5,1.0)*v;
	ALBEDO=vec3(.045,.05,.05); ROUGHNESS=.03; METALLIC=mix(.35,0.0,v); SPECULAR=mix(.9,.15,v); ALPHA=a*.88;
}
