shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
void vertex(){ VERTEX+=NORMAL*.008; }
void fragment(){ALBEDO=vec3(.047,.015,.019);}