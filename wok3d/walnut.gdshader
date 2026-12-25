shader_type spatial;
varying vec2 pos;
float hash(float p){return fract(sin(p*12.37)*4433.81);}
float noise(float x){return mix(hash(floor(x)),hash(floor(x)+1.),smoothstep(0.,1.,fract(x)));}
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec2 p=mat2(vec2(.959,.283),vec2(-.283,.959))*pos;
 float k=floor(p.y*.76);
 float u=p.y+.032*sin(2.*p.x+k)+.009*sin(5.*p.x+3.*p.y)+.06*noise(p.x*.91+k);
 float grain=.50*noise(u*27.)+.28*noise(68.*u)+.22*noise(9.*u);
 float edge=smoothstep(.001,.006,min(fract(p.y*.76),1.-fract(p.y*.76)));
 ALBEDO=mix(vec3(.063,.018,.014),vec3(.255,.091,.039),(.24+.5*grain))*(.84+.32*hash(k))*(.53+.47*edge);
 ALBEDO*=mix(.36,1.,smoothstep(1.76,2.37,length(pos)))*(1.-.58*smoothstep(2.,6.,length(pos)));
 ROUGHNESS=.68;
 SPECULAR=.18;
}
