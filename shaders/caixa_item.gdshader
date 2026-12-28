shader_type spatial;
void fragment(){ float t=TIME*.9; vec3 p=vec3(UV*2.0,0.0); vec3 c=.55+.45*cos(6.283*(vec3(0.0,.33,.67)+UV.x*.35+UV.y*.3+t*.35)); float fr=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); ALBEDO=c*.6; EMISSION=c*.55+vec3(1.0,.95,.8)*fr*1.1; ROUGHNESS=.12; METALLIC=.2; CLEARCOAT=1.0; }
