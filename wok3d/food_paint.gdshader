shader_type spatial;
render_mode unshaded;
#include "res://food_paint.gdshaderinc"
#include "res://pigment.gdshaderinc"
#include "res://supper_light.gdshaderinc"
uniform vec4 shade : source_color=vec4(1.);
uniform bool vertex_tint=false;
// 0 market produce, 1 jasmine, 2 noodles, 3 beef, 4 egg, 5 scallion
uniform int recipe=0;
varying vec3 local;
void vertex(){
	local=VERTEX;
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec3 kernel(vec3 tint,vec3 n,vec3 eye){
	// Starch is translucent at the tips. Avoid black contours on tiny grains.
	float q=local.y*14.9;
	float key=dot(n,vec3(-.44,.72,.537));
	float shine=dot(n,normalize(eye+vec3(-.69,.84,-.18)));
	float edge=abs(dot(n,eye));
	float sun=smoothstep(.08,.7,key);
	vec3 c=tint*mix(vec3(.81,.51,.21),vec3(1.15,1.12,1.),sun);
	c*=mix(vec3(.73,.57,.48),vec3(1.),smoothstep(.07,.46,edge));
	c+=tint*vec3(.075,.109,.078)*q*q;
	float mark=smoothstep(.76,.91,shine+.055*q);
	c+=vec3(.36,.285,.145)*mark+vec3(.43,.37,.22)*smoothstep(.915,.99,shine);
	return c;
}
vec3 silk(vec3 tint,vec3 n,vec3 eye){
	// Long strokes follow the curved normals even when the strand is lifted.
	float d=dot(n,vec3(-.405,.77,.492));
	float rim=abs(dot(n,eye));
	float highlight=dot(n,normalize(eye+vec3(-.52,.77,.08)));
	float oil=sin(local.x*15.+local.z*9.+sin(local.y*37.));
	float marks=brush(local*.76);
	d+=.13*marks;
	highlight+=.038*marks;
	vec3 c=tint*mix(vec3(.52,.216,.116),vec3(1.,.895,.64),smoothstep(-.37,.35,d));
	c+=tint*vec3(.24,.26,.25)*smoothstep(.49,.75,d);
	c*=mix(vec3(.4,.31,.22),vec3(1.),smoothstep(.025,.38,rim));
	c+=vec3(.21,.125,.037)*smoothstep(.75,.92,highlight)*(.75+.25*oil);
	c+=vec3(1.,.876,.59)*smoothstep(.942,.978,highlight+.017*oil)*(.62+.34*oil);
	c+=vec3(.52,.31,.088)*smoothstep(.8,.95,n.y-.22*n.x);
	c*=1.+.165*marks;
	return c;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 base=shade.rgb*(vertex_tint?COLOR.rgb:vec3(1.));
	vec3 c;
	if(recipe==1){
		c=kernel(base,n,VIEW);
	}else if(recipe==2){
		c=silk(base,n,VIEW);
	}else{
		float ink=brush(local*1.33);
		c=glaze_food(base,n,VIEW)*(1.+ink*.25);
		float shine=dot(n,normalize(VIEW+vec3(-.5,.8,-.18)));
		if(recipe==3){
			float across=local.z+.012*sin(22.*local.x)+.19*local.x;
			float muscle=across*195.+.85*sin(across*74.+local.x*7.)+2.5*ink;
			float streak=smoothstep(.57,.998,sin(muscle));
			c*=.72+.24*streak+.12*sin(muscle*.33);
			c=mix(c,base*vec3(1.16,.68,.45),.42);
			c+=base*vec3(.3,.15,.063)*streak;
			c+=vec3(.49,.311,.103)*smoothstep(.945,.997,shine+.025*streak);
		}else if(recipe==4){
			float fold=sin(57.*local.x+sin(40.*local.z)+local.z*21.);
			c*=vec3(1.08,.94+.066*fold,.8+.11*fold);
			c+=vec3(.31,.235,.07)*smoothstep(.845,.959,shine+.045*fold);
		}else if(recipe==5){
			c*=vec3(.83,1.08,.88)*(.92+.105*sin(local.x*223.));
			c+=vec3(.23,.32,.035)*smoothstep(.68,.93,shine);
		}
	}
	ALBEDO=warm_bounce(c);
}
