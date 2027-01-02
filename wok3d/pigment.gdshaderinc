// Continuous grain in object space. The same marks travel with a turning part.
float ink_hash(vec2 p) {
	vec3 h = fract(p.xyx * vec3(.1031,.1099,.1281));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x+h.y)*h.z);
}
float fibres(vec2 p) {
	vec2 ij=floor(p);
	vec2 u=smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(ink_hash(ij),ink_hash(ij+vec2(1.,0.)),u.x),
		mix(ink_hash(ij+vec2(0.,1.)),ink_hash(ij+1.),u.x),u.y);
}
float brush(vec3 p) {
	vec2 q=vec2(p.x+.43*p.y-.31*p.z,p.y-.48*p.x+.42*p.z);
	return (fibres(q*vec2(21.,60.))-.5)*.72 + (fibres(q*vec2(78.,137.))-.5)*.6;
}
vec3 pigment(vec3 base,vec3 n,vec3 v,float marks) {
	float l=dot(n,normalize(vec3(-.47,.72,.61)))+.115*marks;
	vec3 paint=mix(vec3(.59,.355,.39),vec3(.89,.68,.60),smoothstep(-.28,-.18,l));
	paint=mix(paint,vec3(1.,.969,.934),smoothstep(.035,.18,l));
	paint+=vec3(.09,.065,.04)*smoothstep(.57,.97,l);
	float edge=1.-abs(dot(n,v));
	vec3 rim=mix(vec3(1.,.51,.13),vec3(.10,.56,.82),smoothstep(.08,.68,n.x));
	rim*=smoothstep(.45,.92,edge)*smoothstep(-.58,.26,n.y)*(.12+.17*l);
	return base*paint*(1.+.13*marks)+rim+vec3(.012,.003,.005);
}