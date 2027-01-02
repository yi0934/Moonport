shader_type spatial;
render_mode unshaded;
#include "res://supper_light.gdshaderinc"
#include "res://pigment.gdshaderinc"
varying vec3 p;
uniform float cooked=1.;
uniform float toast=0.;
void vertex(){
	p=VERTEX;
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	// Trace the six curved seams of the mesh, including its taper.
	float a=atan(-p.z,p.x);
	if(a<-.79){a+=TAU;}
	float t=clamp((a+.76)/4.7,0.,1.);
	float d=(length(p.xz)-(.216-.036*t+.012*sin(5.*t)))/(.14-.058*t-.042*t*t*t*t);
	float fleck=sin(64.*p.x+1.6*sin(p.z*26.))*sin(51.*p.z)+brush(p*1.5);
	float band=5.66*t-.29*d+.022*fleck;
	float seam=abs(fract(band+.5)-.5);
	float coral=smoothstep(-.91,.94,d+.24*cos((band-.19)*TAU)+.075*fleck);
	vec3 meat=mix(vec3(1.,.48,.296),vec3(1.,.078,.014),coral);
	meat=mix(meat,vec3(.79,.058,.009),.9*(1.-smoothstep(.003,.078,seam)));
	meat+=vec3(.51,.26,.107)*(1.-smoothstep(.018,.062,abs(fract(band)-.135)));
	vec3 n=normalize(NORMAL);
	float key=dot(n,vec3(-.4,.77,.488));
	float edge=abs(dot(n,VIEW));
	float shine=dot(n,normalize(VIEW+vec3(-.51,.79,-.12)));
	vec3 c=mix(vec3(.49,.56,.53),meat,cooked);
	c*=mix(vec3(.69,.39,.28),vec3(1.05,1.,.91),smoothstep(-.43,.28,key));
	c+=vec3(.21,.155,.1)*smoothstep(.596,.882,shine);
	c+=vec3(.94,.89,.71)*smoothstep(.913,.962,shine+.028*fleck);
	c+=vec3(.62,.36,.17)*smoothstep(.795,.974,n.y-.18*n.x);
	c*=mix(vec3(.56,.136,.055),vec3(1.),smoothstep(.07,.32,edge));
	ALBEDO=warm_bounce(mix(c,vec3(.071,.012,.003),toast));
}
