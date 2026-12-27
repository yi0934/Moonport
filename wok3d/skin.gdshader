shader_type spatial;
uniform bool hand=false;
uniform vec3 base_skin=vec3(.83,.377,.238);
void fragment(){
 float blush=hand?COLOR.r:0.;
 float nail=hand?smoothstep(.55,.95,COLOR.g):0.;
 float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
 ALBEDO=mix(base_skin,base_skin*vec3(1.,.71,.73),blush*.62);
 ALBEDO=mix(ALBEDO,vec3(1.,.54,.415),nail*.62);
 ALBEDO+=vec3(.033,.014,.006)*edge;
 ROUGHNESS=.71-.21*nail;
 SPECULAR=.12+.1*nail;
}
void light(){
 float d=dot(NORMAL,LIGHT);
 float wrap=max(0.,(d+.31)/1.31);
 float warm=1.-smoothstep(.0,.62,abs(d));
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*wrap*mix(vec3(.95),vec3(1.16,.65,.60),warm)/PI;
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),18.)*.019;
}
