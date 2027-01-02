extends RefCounted

# Material overrides belong to render instances, never the shared imported meshes.
enum { ENAMEL, IRON, STEEL, BRASS, GRIP, BOARD, PORCELAIN }
const SURFACES={
	"Seasoned steel":[IRON,"263046"], "Steel":[STEEL,"b2c0cf"],
	"Brass":[BRASS,"ffae36"], "Walnut":[GRIP,"9e4822"],
	"Celadon":[PORCELAIN,"166473"], "Canvas":[ENAMEL,"ffedce"],
	"Black enamel":[ENAMEL,"28364b"]
}
static var paint_cache={}
static func finish(kind,hue,zoom=1.):
	var key=[kind,hue,zoom]
	if not paint_cache.has(key):
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://cookware.gdshader")
		paint.set_shader_parameter("finish",kind)
		paint.set_shader_parameter("tint",Color(hue))
		paint.set_shader_parameter("scale_of_marks",zoom)
		paint_cache[key]=paint
	return paint_cache[key]

static func ware(root,id):
	for obj in root.find_children("*","MeshInstance3D",true,false):
		for i in obj.mesh.get_surface_count():
			var material=obj.mesh.surface_get_material(i)
			if not material:continue
			var label=material.resource_name
			if id=="wok" and label=="Steel":label="Brass"
			if label in SURFACES:
				var spec=SURFACES[label]
				obj.set_surface_override_material(i,finish(spec[0],spec[1]))

static func paint_node(node,kind=ENAMEL,zoom=1.):
	var m=node.material_override
	if m is BaseMaterial3D:
		node.material_override=finish(kind,m.albedo_color.to_html(false),zoom)
	return node

static func vessel(holder):
	for obj in holder.get_children():
		if not obj is MeshInstance3D:continue
		var m=obj.material_override
		if not m is BaseMaterial3D:continue
		var tone=m.albedo_color.to_html(false)
		var kind=ENAMEL
		if tone in ["743b25","622f22"]:kind=GRIP
		elif tone in ["f1b249","c88437","d36322"]:kind=BRASS
		paint_node(obj,kind,1.7)

const FoodPaint=preload("res://food_paint.gd")
static func ingredient(material):
	var style=material.recipe if material is FoodPaint else FoodPaint.PRODUCE
	return FoodPaint.new(material.albedo_color,material.vertex_color_use_as_albedo,style)
