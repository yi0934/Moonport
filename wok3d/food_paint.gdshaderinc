// Three warm washes, then a short stroke of reflected light. Use normalized
// view-space normals for both the player's dynamic mesh and Chen's batches.
vec3 glaze_food(vec3 tint, vec3 normal, vec3 view) {
	vec3 n = normalize(normal);
	float key = dot(n, vec3(-.454,.72,.52));
	float edge = abs(dot(n,view));
	float shine = dot(n,normalize(view + vec3(-.6,.785,.16)));
	vec3 wash = mix(vec3(.50,.265,.18), vec3(.83,.63,.44),smoothstep(-.43,-.21,key));
	wash = mix(wash,vec3(1.055,.997,.904),smoothstep(.02,.29,key));
	wash += vec3(.15,.13,.095)*smoothstep(.52,.8,key);
	vec3 col = tint*wash;
	col += (vec3(.062,.041,.018)+tint*.21)*smoothstep(.69,.91,shine);
	col += vec3(.46,.39,.19)*smoothstep(.935,.981,shine);
	col += vec3(.13,.063,.01)*smoothstep(.74,.95,n.y)*smoothstep(.16,.56,1.-edge);
	return col*mix(vec3(.53,.38,.26),vec3(1.),smoothstep(.035,.33,edge));
}
