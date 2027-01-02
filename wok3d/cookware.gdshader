shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://pigment.gdshaderinc"
// View-space brush lights: amber stall on the left, cyan rain on the right.
// Texture follows the mesh while the reflection sweeps across a turning wok.
uniform int finish=0;
uniform vec4 tint:source_color=vec4(1.0);
uniform float scale_of_marks=1.0;
varying vec3 rest;
void vertex(){rest=VERTEX*scale_of_marks;}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.) n=-n;
	float facing=clamp(dot(n,VIEW),0.,1.);
	float edge=1.-facing;
	float flecks=brush(rest);
	vec3 c=tint.rgb;
	if(finish==1 || finish==2 || finish==3){
		// Hammered iron, tempered silver and rolled brass share the same strip lights.
		vec2 uv=vec2(rest.x+.22*rest.y,rest.z+.65*rest.y);
		float chips=fibres(uv*vec2(33.,26.))-.5;
		float rough=flecks*.6+chips*.8;
		vec3 r=reflect(-VIEW,n);
		float s=dot(r,normalize(vec3(.77,.48,-.4)))+.055*rough;
		float a=dot(r,normalize(vec3(-.83,.49,-.29)))+.07*rough;
		float b=dot(r,normalize(vec3(-.35,-.87,.35)))+.06*rough;
		float light=.23+.22*n.y+.17*r.y+.082*rough;
		vec3 glass=vec3(.19,.60,.82)*(smoothstep(.68,.96,s)*.38+smoothstep(.954,.977,s)*.40);
		glass+=vec3(1.,.44,.10)*(.47*smoothstep(.74,.97,a)+.57*smoothstep(.941,.991,a));
		glass+=vec3(.98,.52,.21)*(.058*smoothstep(.8,.985,b)+.09*smoothstep(.983,1.,b));
		glass*=1.+.48*rough;
		if(finish==1){
			c=vec3(.028,.041,.071)*max(.18,light*1.65)+vec3(.008,.004,.004)+.41*glass;
			c+=vec3(.081,.021,.006)*smoothstep(.2,.67,edge);
			c+=vec3(.026,.011,.004)*smoothstep(.3,.58,rough);
		}else{
			float cut=r.x*.76+r.y*.68+rough*.064;
			float gleam=smoothstep(.61,.635,abs(cut))*.29+smoothstep(.93,.94,abs(cut))*.4;
			c*=.24+light*.97+gleam+rough*.165;
			c+=glass*(finish==2?.74:.56)+vec3(.68,.42,.18)*smoothstep(.87,.95,edge);
		}
	}else if(finish==4 || finish==5){
		// Lacquer runs along a board or along a turned handle.
		vec2 w=finish==4?vec2(rest.x+.25*rest.z,rest.y+rest.z*.46):vec2(rest.x,rest.z+rest.y*.89);
		float stain=fibres(w*vec2(2.75,7.));
		float grain=fibres(vec2(w.x*3.,w.y*110.+stain*3.));
		float cut=fract(w.y*11.+stain*.44+grain*.1);
		float scratch=smoothstep(.96,1.,cut)*smoothstep(.44,.75,stain);
		c=pigment(c,n,VIEW,flecks)*(.54+.46*stain+.43*grain);
		c+=vec3(.12,.04,.011)*scratch;
		c+=vec3(.09,.034,.009)*smoothstep(.947,.996,dot(n,normalize(vec3(.08,.81,.55)))+flecks*.04);
	}else{
		c=pigment(c,n,VIEW,flecks);
		if(finish==6){
			// A cobalt glaze with a narrow scalloped stripe around the bowls.
			float theta=atan(rest.x,rest.z+.00001);
			float band=.147+.052*cos(18.*theta);
			if(rest.y>band-.017 && rest.y<band+.017)c=mix(c,vec3(.99,.69,.24),.77);
			if(rest.y>.224)c=mix(c,vec3(.98,.79,.48),.88);
		}
		c+=vec3(1.,.72,.41)*.45*smoothstep(.962,.977,dot(n,normalize(vec3(-.39,.67,.68)))+flecks*.017);
	}
	c=mix(vec3(.036,.011,.015),c,smoothstep(.028,.153,facing));
	// Preserve the moving shadows of utensils and bottles on the wood.
	float receive=(finish==5?.56:.0);
	EMISSION=c*(1.-receive);
	ALBEDO=c*receive;
}
void light(){
	if (LIGHT_IS_DIRECTIONAL && finish==5) {
		DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*max(dot(NORMAL,LIGHT),0.)*.21;
	}
}