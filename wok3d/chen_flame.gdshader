shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
varying vec3 burner;
void vertex(){burner=VERTEX;}
void fragment(){
	float y=clamp(burner.y/.305+.5,0.,1.);
	float a=atan(burner.x,burner.z);
	float t=TIME*6.;
	float tilt=sin(a*5.+t)*y*1.5+sin(4.*y);
	float fingers=.5+.5*cos(a*19.+tilt);
	float h=.21+.19*sin(a*4.+t*1.1)+.11*sin(11.*a-t)+.49*fingers;
	h=clamp(h,.12,1.);
	float v=y/h;
	vec3 heat=mix(vec3(.11,.86,1.),vec3(1.,.33,.025),smoothstep(.01,.21,y));
	heat=mix(heat,vec3(1.,.08,.009),smoothstep(.48,.97,v));
	ALBEDO=heat*(.95+.8*(1.-smoothstep(.16,.43,v))+.18*sin(a*13.+t));
	ALPHA=smoothstep(.0,.072,y)*(1.-smoothstep(.79,1.,v))*(.57+.38*fingers);
}