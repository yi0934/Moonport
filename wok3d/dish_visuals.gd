extends RefCounted
# The menu uses 5/6 for corn and peas. The kitchen keeps those slots for
# scrambled egg and scallion. Convert only at the ticket boundary.
const COUNT=[14,6,16,25,16,52,54,26,26]
const EGG=5
const ONION=6
const SIDE_MODELS=[0,1,2,3,4,7,8]
const MESHES=["greens","shrimp","beef","sprouts","sausage","egg","onion"]
const RADIUS=.034

static func sides(ticket):
	if ticket.has("sides"):return ticket.sides.duplicate()
	return [] if ticket.get("side",-1)<0 else [ticket.side]

static func player(g):
	var picks=[]
	var condition={}
	for j in g.SIDE_IDS.size():
		if g.SIDE_IDS[j] in g.entered:picks.append(j)
	for id in COUNT.size():
		var item=ingredient(g,id)
		if item in g.entered:condition[id]=Vector2(clampf(g.chef.fraction(item),0.,1.),g.chef.texture(item))
	var eggs=int(g.EGG1 in g.entered)+int(g.EGG2 in g.entered)
	return {"noodle":g.noodles,"sides":picks,"egg":eggs>0,"eggs":eggs,"onion":g.ONION in g.entered,
		"soy":g.seasoning.doses.get(g.SOY,0.),"char":g.char_level,"p":g.progress,"coated":g.chef.coated,"condition":condition}

static func ingredient(g,id):
	if id==EGG:return g.EGG1
	if id==ONION:return g.ONION
	return id+6 if id>=7 else g.SIDE_IDS[id]

static func toast_level(brown,texture):
	return clampf(brown*.82+(1.-texture)*.26,0.,1.)

static func mesh(g,id,fold=0):
	if id<5 and g.service.line.career.menu_ids[id]>=7:return g.service.line.career.model(id)
	if id>=7:return g.kernel_mesh(id==7)
	return g.food_meshes["curd"+str(fold) if id==EGG else MESHES[id]]

static func scale_for(id,j,a,rng):
	var size=Vector3.ONE
	match id:
		0:size*=.61+.1*sin(j)
		1:size*=.773+.086*cos(a)
		2:size*=.76+.15*sin(j*3.)
		4:size*=.86+.22*cos(j*7.)
		EGG:
			var v=rng.randf_range(.55,1.12)
			size=Vector3(v,rng.randf_range(.62,1.25),v*rng.randf_range(.53,1.39))
		ONION:size*=rng.randf_range(.56,1.04)
	return size

static func surface(src,id,j):
	var m=preload("res://atelier.gd").ingredient(src.surface_get_material(j))
	if id==1 and not src.has_meta("market_id"):m.albedo_color=Color(["fff1dc","ffb492","fc7141","d34224"][j])
	if id==EGG:m.albedo_color=Color(["ffbc15","ffdf4a","ef8613"][j])
	return m

static func scorch(char_level,progress):
	return clampf((char_level+maxf(0.,progress-108.)*.74)*.012,0.,1.)

static func staple_color(noodle,progress,brown,egg,coated,soy,age):
	var done=clampf(progress*.01,0.,1.)
	var stain=smoothstep(0.,1.08,age)*minf(1.65,soy/.55)
	if noodle:
		return Color("ffe189").lerp(Color("ffb353"),done).lerp(Color("652609"),brown)*Color.WHITE.lerp(Color("e4aa71"),stain)
	var glaze=Color("ffdc87") if coated else (Color("ffe6aa") if egg else Color("fff6d6"))
	return Color.WHITE.lerp(glaze,done).lerp(Color("603018"),brown)*Color.WHITE.lerp(Color("ffdf9c"),stain)

static func side_color(id,base,done,toast):
	var raw=Color("abb0af") if id==1 else (Color("e2796e") if id==2 else base.lightened(.25))
	return raw.lerp(base,done).lerp(Color("4b2010"),toast)

static func strand_color(i):
	return Color("fff2cb").lerp(Color("b76330"),.28+.26*sin(i*2.37))
