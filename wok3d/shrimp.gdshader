shader_type spatial;
varying vec3 p;
uniform float cooked=1.;
uniform float toast=0.;
void vertex(){p=VERTEX;}
void fragment(){
 float a=atan(p.z*-1.,p.x);
 if(a<-.79){a+=TAU;}
 float t=clamp((a+.76)/4.7,0.,1.);
 float d=(length(p.xz)-(.216-.036*t+.012*sin(5.*t)))/(.14-.058*t-.042*t*t*t*t);
 float band=5.66*t-.29*d;
 float stripe=smoothstep(-.25,.68,cos((band-.12)*TAU));
 float orange=smoothstep(-.22,1.12,d+.65*stripe+.11*sin(p.x*71.)*sin(p.z*49.));
 vec3 meat=mix(vec3(1.,.86,.71),vec3(1.,.116,.028),orange);
 meat*=1.-.19*smoothstep(.91,1.,cos(band*TAU));
 ALBEDO=mix(mix(vec3(.38,.42,.41),meat,cooked),vec3(.07,.014,.005),toast);
 ROUGHNESS=.245;
 SPECULAR=.42;
}
