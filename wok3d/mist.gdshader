shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float shift;
void fragment(){
	float h=1.-UV.y;
	float t=TIME*1.62+shift;
	float x=UV.x-.5+.14*sin(6.5*h-t)+.059*sin(13.*h-1.26*t);
	float w=.038+.174*h;
	float veil=exp(-x*x/(w*w));
	float curl=(x-.107*sin(h*9.6-.63*t))/w;
	float alpha=(.64*veil+.49*exp(-curl*curl*3.))*(.64+.34*sin(9.*h-1.16*t));
	ALBEDO=mix(vec3(1.,.74,.405),vec3(1.,.949,.834),h);
	ALPHA=alpha*smoothstep(.08,.34,h)*(1.-smoothstep(.43,.97,h))*.22;
}
