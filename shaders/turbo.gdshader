shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never;
void fragment(){ vec2 u=UV; float v=fract(u.y*3.0-abs(u.x-.5)*1.5+TIME*2.2); float b=smoothstep(.0,.06,u.x)*smoothstep(.0,.06,1.0-u.x)*smoothstep(.0,.04,u.y)*smoothstep(.0,.04,1.0-u.y); float s=smoothstep(.45,.5,v)*(1.0-smoothstep(.93,.98,v)); vec3 c=mix(vec3(1.0,.12,.10),vec3(1.0,.82,.05),s); ALBEDO=c*(1.1+1.3*s); ALPHA=b*.92; }
