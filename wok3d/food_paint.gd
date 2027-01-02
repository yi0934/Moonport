extends ShaderMaterial
# Matches the two live inputs used by the serving simulator. Each pan has
# its own uniforms. The mesh and shader code stay shared between all four.
var albedo_color:Color:
	set(value):
		albedo_color=value
		set_shader_parameter("shade",value)
var vertex_color_use_as_albedo:bool:
	set(value):
		vertex_color_use_as_albedo=value
		set_shader_parameter("vertex_tint",value)

enum { PRODUCE, RICE, NOODLES, BEEF, EGG, SCALLION }
var recipe=PRODUCE:
	set(value):
		recipe=value
		set_shader_parameter("recipe",value)

func _init(hue=Color.WHITE,per_vertex=false,style=PRODUCE):
	shader=preload("res://food_paint.gdshader")
	albedo_color=hue
	vertex_color_use_as_albedo=per_vertex
	recipe=style
