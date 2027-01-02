extends RefCounted
const Atelier=preload("res://atelier.gd")
var table
var place
var china
var supper=preload("res://supper_light.gd").new()
func shade(path):
	var m=ShaderMaterial.new()
	m.shader=load("res://"+path+".gdshader")
	return m
func flesh(n):
	var m=shade("skin")
	m.set_shader_parameter("hand",false)
	for part in n.find_children("*","MeshInstance3D",true,false):
		part.set_surface_override_material(0,m)
func block(g,parent,p,sz,tint):
	var m=BoxMesh.new()
	m.size=sz
	return g.piece(parent,m,p,tint)
func _init(g,dish):
	if DisplayServer.get_name()=="headless":return
	for arm in g.arms:flesh(arm.fore)
	china=shade("porcelain")
	dish.set_surface_override_material(0,china)
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(180,180)
	table=g.mesh_at(mesh,g)
	table.material_override=shade("walnut")
	place=Node3D.new()
	table.add_child(place)
	var rim=OmniLight3D.new()
	place.add_child(rim)
	rim.position=Vector3(-1.6,2.7,-1.65)
	rim.light_color=Color("ffdb9a")
	rim.omni_range=5.3
	rim.light_energy=1.24
	var glint=SpotLight3D.new()
	place.add_child(glint)
	glint.position=Vector3(2.25,3.7,-2.8)
	glint.rotation_degrees=Vector3(-46.,142.,0.)
	glint.spot_angle=37.
	glint.spot_range=8.
	glint.light_specular=1.6
	glint.light_energy=.88
	glint.light_color=Color("fff3d6")
	glint.shadow_enabled=true
	glint.shadow_bias=.04
	for j in 2:
		var ring=TorusMesh.new()
		ring.inner_radius=2.36+.075*j
		ring.outer_radius=ring.inner_radius+.025
		var halo=g.piece(place,ring,Vector3(0,.061,0),"50ffde" if not j else "ffb754")
		Atelier.paint_node(halo,Atelier.BRASS)
	var cloth=Node3D.new()
	place.add_child(cloth)
	cloth.position=Vector3(2.96,.02,.45)
	cloth.rotation.y=-.34
	block(g,cloth,Vector3.ZERO,Vector3(1.16,.035,3.81),"174a50")
	for x in [-.48,.48]:
		for dx in [0,.036]:block(g,cloth,Vector3(x+dx,.019,0),Vector3(.013,.006,3.79),"dba962")
	for i in 2:
		var x=i*.23-.115
		var stick=g.disc(cloth,Vector3(x,.116,-.24),.054,3.74,"40191c",.027)
		stick.rotation.x=-PI/2.
		for z in [1.04,1.11,1.42]:
			g.disc(cloth,Vector3(x,.116,z),.055,.041,"ffba55").rotation.x=PI/2.
	block(g,cloth,Vector3(0,.061,-.99),Vector3(.76,.077,.162),"ffefd4")
	var cup=Vector3(-2.95,0,-1.24)
	Atelier.paint_node(g.disc(place,cup+Vector3.UP*.06,.85,.10,"173a45"))
	Atelier.paint_node(g.disc(place,cup+Vector3.UP*.094,.86,.019,"f2b655"),Atelier.BRASS)
	Atelier.paint_node(g.disc(place,cup+Vector3.UP*.33,.38,.54,"175562",.61),Atelier.PORCELAIN,3.2)
	Atelier.paint_node(g.disc(place,cup+Vector3.UP*.605,.545,.02,"642307"))
	Atelier.paint_node(g.disc(place,cup+Vector3.UP*.565,.607,.032,"f7b343"),Atelier.BRASS)
	for j in 8:
		var sheet=QuadMesh.new()
		sheet.size=Vector2(.72,1.49+.29*sin(j*4.))
		var mist=g.mesh_at(sheet,place)
		mist.position=Vector3(-1.13+j*.32,1.18,-.32+.26*cos(j*2.))
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var vapor=shade("mist")
		vapor.set_shader_parameter("shift",j*2.84)
		mist.material_override=vapor
	for i in 3:
		var leaf=g.orb(place,Vector3(-3.17+.155*i,.043,1.04+.11*i),Vector3(.091,.023,.29),"547337")
		leaf.rotation.y=.69+i*.54
		g.beam(place,leaf.position+Vector3.UP*.022,Vector3(-2.74,.052,1.53),.009,"a1b861")
func update(u):
	if not table:return
	table.position.y=lerpf(-.94,-.018,u)
	place.visible=u>.01
	place.position.y=-1.2*(1.-u)


