// The relief follows the real serving and is shared by all the food on
// this plate. w fades it in after the last food lands. No screen readback.
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec4 dish = vec4(0.);
varying vec3 place;
vec3 warm_bounce(vec3 c) {
	if (dish.w<=0.) {return c;}
	vec3 q = place-dish.xyz;
	vec2 st = q.xz*.25+.5;
	float h = textureLod(relief,st,0.).r;
	float back = textureLod(relief,st-vec2(.015,.018),1.15).r;
	float buried = smoothstep(.017,.165,h-q.y);
	float occluded = smoothstep(.012,.19,back-q.y);
	float key = smoothstep(-.18,.48,q.y-.22*q.x-.24*q.z);
	vec3 bounce = mix(vec3(.70,.44,.31),vec3(1.12,1.055,1.02),key);
	bounce *= mix(vec3(1.),vec3(.48,.24,.175),buried);
	bounce *= mix(vec3(1.),vec3(.57,.36,.18),occluded);
	return c*mix(vec3(1.),bounce,dish.w);
}
