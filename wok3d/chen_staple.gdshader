shader_type spatial;
render_mode world_vertex_coords, unshaded;
#include "res://food_paint.gdshaderinc"
// A shared rest mesh from the player's plate. Each wok keeps independent
// motion and colour uniforms. UV.x is constant along each noodle.
uniform vec4 tint : source_color = vec4(1.0);
uniform bool pasta = false;
uniform bool fixed_plate = false;
uniform float unit_size = 0.27;
uniform vec3 origin;
uniform mat4 pan;
uniform vec3 target;
uniform float swirl;
uniform float stir;
uniform float timing;
uniform float lift;
uniform float flight = -1.0;
uniform float force;
uniform float serving;
uniform float loading = 1.0;
uniform float offset_seed;

void vertex(){
	if (!fixed_plate) {
		vec3 home=(VERTEX-origin)/unit_size;
		float v=fract((pasta ? UV.x : COLOR.a)+offset_seed);
		float angle=swirl+(pasta ? 0.0 : 0.37*sin(6.283*v));
		float c=cos(angle);
		float s=sin(angle);
		// Spread the plated mound along the wok wall. Keep a continuous curve
		// for a strand, even when the tips trail the section on the ladle.
		vec2 xz=vec2(c*home.x+s*home.z,-s*home.x+c*home.z)*1.21;
		if (pasta) {
			xz+=0.22*vec2(cos(v*40.0),sin(v*40.0));
		}
		float beat=timing*(10.0/22.0);
		float sweep=stir*max(0.0,1.0-abs(xz.x-0.89*sin(beat))*0.84);
		xz+=sweep*vec2(0.49*cos(beat),0.28*sin(beat));
		float height=0.07+0.23*home.y+0.056*dot(xz,xz);
		float ripple=sin(timing+6.283*v+xz.x*2.4);
		height+=stir*(0.055+0.053*ripple);
		if (pasta && lift>0.0 && v<0.38){
			float u=max(0.0,1.0-abs(xz.x+0.35)*0.72);
			float edge=sin(UV.y*3.14159265);
			height+=lift*u*u*(0.70+0.63*v)*(0.54+edge*0.46);
			xz.x=mix(xz.x,-0.35,lift*u*edge*0.7);
		}
		vec3 q=vec3(xz.x*unit_size,height,xz.y*unit_size);
		vec3 at=(pan*vec4(q,1.0)).xyz;
		vec3 n=mat3(pan)*vec3(c*NORMAL.x+s*NORMAL.z,NORMAL.y,-s*NORMAL.x+c*NORMAL.z);
		if (flight>=0.0) {
			float t=clamp((flight-0.038-0.174*v)/(0.615+0.124*(1.0-v)),0.0,1.0);
			float arc=4.0*t*(1.0-t);
			float a=-3.83*t;
			vec2 yz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*vec2((q.y-0.27)*1.38,q.z*0.83);
			vec3 airborne=vec3(q.x*1.17+(-0.20+0.175*sin(41.0*v))*arc,0.3+yz.x+arc*(0.63+0.96*v)*force,yz.y+0.35*sin(6.283*t)*arc);
			if (!pasta) {
				airborne+=arc*vec3(0.16*sin(327.0*v),0.19*cos(243.0*v),0.17*cos(175.0*v));
			}
			if (pasta) {airborne.y-=0.12*arc*abs(2.0*UV.y-1.0);}
			at=mix(at,airborne,smoothstep(0.,0.16,t)*(1.0-smoothstep(0.78,1.0,t)));
		}
		at.y+=max(0.0,1.0-loading)*(0.38+0.28*v);
		if (serving>0.) {
			float t=clamp(serving*1.42-0.41*v,0.0,1.0);
			at=mix(at,target+home*0.219,t);
			at.y+=1.16*t*(1.0-t);
			n=mix(n,NORMAL,t);
		}
		VERTEX=origin+at;
		NORMAL=normalize(n);
	}
}
void fragment(){
	// Recesses between grains and strands receive less indirect light.
	vec3 occlusion=pasta ? vec3(0.73,0.68,0.66) : mix(vec3(0.29,0.23,0.19),vec3(0.93),COLOR.a);
	if (!fixed_plate && flight>0.0) {
		float free_flight=sin(3.14159265*clamp(flight/0.85,0.0,1.0));
		occlusion=mix(occlusion,vec3(1.1),free_flight);
	}
	ALBEDO=glaze_food(COLOR.rgb*tint.rgb*mix(occlusion,vec3(1.),.32), NORMAL,VIEW);
}
