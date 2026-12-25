shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float shift;
void fragment(){
 float h=1.-UV.y;
 float time=TIME*2.2+shift;
 float x=UV.x-.5+.105*sin(7.*h-time)+.058*sin(h*14.-1.3*time);
 float w=.04+.22*h;
 float density=exp(-x*x/(w*w))*(.60+.36*sin(9.*h-time));
 ALBEDO=vec3(1.,.94,.84);
 ALPHA=density*smoothstep(.0,.24,h)*(1.-smoothstep(.2,.99,h))*.27;
}
