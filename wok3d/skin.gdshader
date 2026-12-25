shader_type spatial;
uniform bool hand=false;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float blush=hand? smoothstep(.12,.33,abs(local.z))*.62+smoothstep(.16,.39,-local.x)*.27 :0.;
 float crease=hand ? 1.-smoothstep(.15,.30,length(local.yz)) : 0.;
 float palm=hand ? (1.-smoothstep(.24,.48,local.x))*smoothstep(.29,.45,local.y) : 0.;
 ALBEDO=mix(vec3(.83,.377,.238),vec3(.84,.214,.153),blush);
 ALBEDO*=1.-.24*crease+.045*palm;
 float ridge=hand?smoothstep(.31,.42,local.y)*smoothstep(-.38,.0,-local.x):0.;
 ALBEDO=mix(ALBEDO,vec3(.97,.36,.23),ridge*.25);
 ROUGHNESS=.64;
 SPECULAR=.13;
}
void light(){
 float d=dot(NORMAL,LIGHT);
 float wrap=max(0.,(d+.31)/1.31);
 float warm=1.-smoothstep(.0,.62,abs(d));
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*wrap*mix(vec3(.95),vec3(1.16,.65,.60),warm)/PI;
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*pow(max(0.,dot(NORMAL,normalize(LIGHT+VIEW))),18.)*.019;
}
