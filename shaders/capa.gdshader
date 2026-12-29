shader_type spatial;
render_mode cull_disabled;
// A lona nas costas do menino, feito capa: presa nos ombros, abre e ondula embaixo.
varying vec3 vp;
void vertex(){ vec3 p=VERTEX; float k=clamp(p.z/.85+.5,0.0,1.0); vp=p; p.x*=mix(.46,1.25,k); p.y+=k*k*(.10*sin(TIME*9.0+p.x*7.0-k*4.0)+.05*sin(TIME*15.0+p.x*13.0))-.20*(1.0-k)*(p.x*p.x)*4.0; p.z+=.03*sin(p.x*18.0)*k; VERTEX=p; }
void fragment(){ vec3 n=normalize(cross(dFdy(VERTEX),dFdx(VERTEX))); NORMAL=n.z<0.0?-n:n; ALBEDO=vec3(.42,.40,.33)*(.85+.15*sin(vp.x*22.0)); ROUGHNESS=.95; SPECULAR=.1; }
