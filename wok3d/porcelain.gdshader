shader_type spatial;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
float stroke(float d,float w){return 1.-smoothstep(w,w+.005,abs(d));}
void fragment(){
 float r=length(pos);
 float angle=atan(pos.y,pos.x);
 float arc=fract(angle*5.093+.5)-.5;
 float ink=max(stroke(r-2.108,.022),max(stroke(r-2.052,.006),stroke(r-1.71,.011)));
 if(r>1.75&&r<2.03){
  float fan=length(vec2(arc*.368,r-1.78));
  ink=max(ink,stroke(fan-.168,.011)+stroke(fan-.119,.009)+stroke(fan-.066,.009));
 }
 ALBEDO=mix(vec3(.83,.876,.84),vec3(.012,.077,.158),min(ink,1.)) *mix(.49,1.,smoothstep(1.29,1.65,r));
 ROUGHNESS=.33;
 SPECULAR=.32;
}
