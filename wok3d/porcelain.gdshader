shader_type spatial;
render_mode unshaded;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec4 dish=vec4(0.);
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
float stroke(float d,float w){return 1.-smoothstep(w,w+.006,abs(d));}
void fragment(){
	float r=length(pos);
	float angle=atan(pos.y,pos.x);
	float glaze=.017*sin(angle*59.+r*21.)+.015*cos(angle*35.+sin(angle*80.));
	float ring=r+.002*sin(29.*angle)+.001*cos(63.*angle);
	vec3 cobalt=vec3(.013,.059,.092)+vec3(.021,.07,.084)*(.55+.41*cos(4.*angle-1.)+glaze*7.);
	vec3 ivory=mix(vec3(.44,.248,.128),vec3(1.,.867,.659),smoothstep(1.,1.76,ring));
	vec3 col=mix(ivory,cobalt,smoothstep(1.806,1.817,ring));
	float lip=max(stroke(ring-1.734,.006),stroke(ring-1.758,.004));
	col=mix(col,cobalt,.8*lip);
	if(r>1.83&&r<2.15){
		// Two rows of interleaved, hand-brushed waves beneath the gold rim.
		float cell=angle*3.81972;
		float a=length(vec2((fract(cell+.5)-.5)*.532,ring-1.88));
		float b=length(vec2((fract(cell)-.5)*.532,ring-1.786));
		float fan=max(stroke(a-.224,.007),stroke(a-.178,.007));
		fan=max(fan,max(stroke(a-.126,.007),stroke(a-.067,.007)));
		fan=mix(fan,max(stroke(b-.209,.009),stroke(b-.151,.007)),1.-smoothstep(.216,.226,b));
		col=mix(col,vec3(.146,.466,.49),(.67+glaze*6.)*fan);
	}
	float line=max(stroke(ring-2.138,.01),stroke(ring-1.845,.007));
	col=mix(col,vec3(1.,.646,.185),line);
	col+=vec3(.29,.165,.067)*smoothstep(.51,1.,-pos.y*.5)*smoothstep(1.65,2.17,r);
	if(dish.w>0.){
		vec2 uv=pos*.25+.5;
		float drop=textureLod(relief,uv-vec2(.014,.016),2.1).r;
		float foot=textureLod(relief,uv,1.).r;
		float contact=smoothstep(.084,.177,foot);
		float shadow=smoothstep(.086,.31,drop);
		col*=mix(vec3(1.),vec3(.72,.55,.46),shadow*dish.w);
		col*=mix(vec3(1.),vec3(.57,.4,.29),contact*dish.w);
	}
	ALBEDO=col;
}
