shader_type spatial;
render_mode unshaded;
#include "res://pigment.gdshaderinc"
uniform vec4 wash:source_color=vec4(1.);
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	ALBEDO=pigment(COLOR.rgb*wash.rgb,normalize(NORMAL),VIEW,brush(local));
}