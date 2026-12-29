shader_type spatial;
render_mode depth_draw_always,specular_schlick_ggx;
#include "comum.gdshaderinc"
uniform sampler2D ondas:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ruido:filter_linear_mipmap,repeat_enable;
uniform sampler2D tela:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D prof:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D espelho:filter_linear_mipmap,repeat_disable,hint_default_black; uniform float tem_espelho=0.0;
uniform vec3 raso:source_color=vec3(.20,.62,.60); uniform vec3 fundo:source_color=vec3(.02,.16,.24);
uniform float clareza=.35; uniform float onda=1.0; uniform float espuma=1.0; uniform int passos=20;
varying vec3 wp;
float zlin(vec2 uv,mat4 ip){ vec4 q=ip*vec4(uv*2.0-1.0,texture(prof,uv).r,1.0); return q.z/q.w; }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz; float t=TIME; float d=length(wp-CAMERA_POSITION_WORLD); float at=1.0/(1.0+d*.006);
	vec2 n1=texture(ondas,p/23.0+vec2(t*.012,t*.009)).xy-.5,n2=texture(ondas,p/7.3-vec2(t*.021,-t*.014)).xy-.5,n3=texture(ondas,p/71.0+vec2(-t*.006,t*.004)).xy-.5;
	vec2 n=(n1*.9+n2*.55+n3*1.1)*onda*mix(.10,1.0,at*at); vec3 nw=normalize(vec3(n.x,1.0,n.y)); vec3 nv=normalize((VIEW_MATRIX*vec4(nw,0.0)).xyz); NORMAL=nv;
	float z0=zlin(SCREEN_UV,INV_PROJECTION_MATRIX); float esp=max(VERTEX.z-z0,0.0); vec2 uvr=SCREEN_UV+n*.05*clamp(esp,0.0,1.0)*at; float zr=zlin(uvr,INV_PROJECTION_MATRIX); if(zr>VERTEX.z){ uvr=SCREEN_UV; zr=z0; } esp=max(VERTEX.z-zr,0.0);
	vec3 vw=normalize(wp-CAMERA_POSITION_WORLD); float funda=esp*abs(vw.y)+.001; 
	float ab=exp(-funda/clareza*.55); vec3 fund=textureLod(tela,uvr,0.0).rgb; vec3 corpo=mix(fundo,raso,exp(-funda*.55/clareza*.35)); corpo*=mix(1.0,.10,noite);
	float F=.02+.98*pow(1.0-clamp(dot(nv,VIEW),0.0,1.0),5.0);
	// reflexo em espaço de tela
	vec3 r=reflect(-VIEW,normalize(mix(vec3(0.0),nv,1.0)+ (VIEW_MATRIX*vec4(0.0,1.6,0.0,0.0)).xyz)); vec3 ref=vec3(0.0); float ok=0.0; vec3 q=VERTEX; float st=.6; 
	if(tem_espelho>0.0){ vec2 q=vec2(1.0-SCREEN_UV.x,SCREEN_UV.y)+vec2(n.x,n.y*1.6)*.085*mix(.35,1.0,at); ref=textureLod(espelho,clamp(q,vec2(.002),vec2(.998)),1.0-at).rgb; ok=1.0; }
	else if(r.z<.35) for(int i=0;i<passos;i++){ q+=r*st; st*=1.32; vec4 c=PROJECTION_MATRIX*vec4(q,1.0); vec2 uv=c.xy/c.w*.5+.5; if(uv.x<0.0||uv.x>1.0||uv.y<0.0||uv.y>1.0||c.w<0.0) break; float zz=zlin(uv,INV_PROJECTION_MATRIX); if(zz>q.z&&zz-q.z<st*2.2+.5&&zz>-900.0){ vec3 a=q-r*st/1.32,b=q; for(int k=0;k<5;k++){ vec3 m=(a+b)*.5; vec4 cm=PROJECTION_MATRIX*vec4(m,1.0); vec2 um=cm.xy/cm.w*.5+.5; if(zlin(um,INV_PROJECTION_MATRIX)>m.z) b=m; else a=m; uv=um; } ref=textureLod(tela,uv+n*.02,1.0).rgb; vec2 e=smoothstep(vec2(0.0),vec2(.10),uv)*smoothstep(vec2(0.0),vec2(.10),1.0-uv); ok=e.x*e.y; break; } }
	float es=0.0; if(espuma>0.0){ float k=texture(ruido,p/9.0+vec2(t*.02,0.0)).r; float o=sin(funda*5.0-t*1.3+k*5.0)*.5+.5; es=(1.0-smoothstep(.0,.55,funda))*smoothstep(.38,.6,k*.7+o*.45)*espuma; es=max(es,(1.0-smoothstep(.0,.09,funda))*.8*espuma); }
	vec3 base=mix(corpo,fund*mix(raso*1.4,vec3(1.0),.45),clamp(ab,0.0,1.0)); 
	ALBEDO=mix(vec3(0.0),vec3(.9),es); 
	EMISSION=mix(base*(1.0-F*.45)*(1.0-es)+ref*F*ok*(1.0-es),vec3(0.0),0.0); SPECULAR=.23*(1.0-ok*.85); ROUGHNESS=mix(.06,.7,es); METALLIC=0.0;
}
