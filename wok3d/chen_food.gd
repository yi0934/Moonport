extends RefCounted
# The stove, the tasting bowl and the two comparison plates all use the same
# food assets as lab.gd. Only the trajectories are specific to this stage.
const Food=preload("res://dish_visuals.gd")
const Rice=preload("res://rice.gd")
const Motion=preload("res://chen_staple.gdshader")
const UNIT=.27
const BOUNDS=AABB(Vector3(-4,-2,-5),Vector3(8,14,14))
var g
var bank
var root
var main=[]
var shader
var groups={}
var live=[]
var noodle=false
var egg=false
var coated=false
var salt_seed=0.
var fixed=false
var recipe={}
var pieces=[]
var condition={}
var rng=RandomNumberGenerator.new()

# Reuse the original 7,600 grains, including orientation, gold flecks, and
# target mound positions. Never edit the player's live physics buffer.
static func prepare(game):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=game.serving_seed
	mm.instance_count=Rice.N
	mm.custom_aabb=BOUNDS
	var xyz=Rice.initial[1]
	var noise=Rice.initial[3]
	var data:PackedFloat32Array=Rice.initial[6].duplicate()
	if data.size()==Rice.N*16:
		for i in Rice.N:
			var p=xyz[i]
			data[16*i+3]=p.x
			data[16*i+7]=p.y
			data[16*i+11]=p.z
			# A separate seed, independent of the golden angle that laid out the rice.
			data[16*i+15]=noise[i]
		mm.buffer=data
	return {"rice":mm,"noodles":[game.bed_mesh,game.bake_bed(false)]}

func _init(game,shared,parent,index,static_size=0.):
	g=game
	bank=shared
	root=Node3D.new()
	parent.add_child(root)
	root.name="KitchenFood"
	fixed=static_size>0.
	root.scale=Vector3.ONE*(static_size if fixed else UNIT)
	salt_seed=fposmod(.257*index,1.)
	shader=ShaderMaterial.new()
	shader.shader=Motion
	shader.set_shader_parameter("fixed_plate",fixed)
	shader.set_shader_parameter("unit_size",UNIT)
	shader.set_shader_parameter("offset_seed",salt_seed)
	var rice=MultiMeshInstance3D.new()
	root.add_child(rice)
	rice.multimesh=bank.rice
	main.append(rice)
	for tubes in bank.noodles:main.append(g.mesh_at(tubes,root))
	for node in main:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.custom_aabb=BOUNDS
		node.material_override=shader
	root.visible=false

func batch(id,variant):
	var key=id*10+variant
	if id<5 and g.service.line.career.menu_ids[id]>=7:key+=100*g.service.line.career.menu_ids[id]
	if groups.has(key):return groups[key]
	var src=Food.mesh(g,id,variant)
	var draw=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var colors=[]
	if id==1 and not src.has_meta("market_id"):
		mm.mesh=src
		draw.material_override=g.prawn_finish.duplicate()
	elif src.get_surface_count()==1:
		# A shared market mesh can still brown independently on every stove.
		# Avoid reading back its vertices from the renderer during a live order.
		mm.mesh=src
		var m=Food.surface(src,id,0)
		draw.material_override=m
		colors.append([m,m.albedo_color])
	else:
		# A separate material set for each stove keeps searing and raw colours
		# independent. The instances within one batch share all surfaces.
		var model=src.duplicate()
		for j in model.get_surface_count():
			var m=Food.surface(src,id,j)
			model.surface_set_material(j,m)
			colors.append([m,m.albedo_color])
		mm.mesh=model
	mm.instance_count=Food.COUNT[id] if id!=Food.EGG else 12
	mm.custom_aabb=BOUNDS
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	draw.multimesh=mm
	root.add_child(draw)
	var batch_info={"id":id,"mm":mm,"draw":draw,"colors":colors,"count":0}
	groups[key]=batch_info
	return batch_info

func add_part(id,count):
	var phase=rng.randf_range(0.,TAU)
	var first=rng.randi_range(0,4)
	for j in count:
		var variant=(first+j*3)%5 if id==Food.EGG else 0
		var group=batch(id,variant)
		if group.count==0:
			live.append(group)
			group.draw.visible=true
		var a=j*2.399963+phase+.19*sin(13.*j)
		var r=.08+1.26*sqrt(fmod(.18+j*.558947+phase*.17,1.))
		if id==1:r=.23+.91*sqrt(j/6.)
		var x=cos(a)*r
		var z=sin(a)*r
		var depth=-.069 if id in [0,1,2,4] else rng.randf_range(-.095,.004)
		if j%4==2 and id!=1:depth+=.24
		var home=Vector3(x,g.mound(x,z)-depth,z)
		var size=Food.scale_for(id,j,a,rng)
		var b=Basis(Vector3.UP,a*2.51)*Basis(Vector3.RIGHT,.31*sin(a))*Basis(Vector3.BACK,.21*cos(j))
		b=b.scaled_local(size)
		pieces.append([group.mm,group.count,home,b,rng.randf()])
		group.mm.set_instance_transform(group.count,Transform3D(b,home))
		group.count+=1

func setup(ticket,seed_id):
	root.visible=true
	recipe=ticket.duplicate(true)
	condition=recipe.get("condition",{})
	noodle=ticket.noodle
	egg=ticket.get("egg",false)
	coated=ticket.get("coated",egg and ticket.get("style",0)==10)
	shader.set_shader_parameter("pasta",noodle)
	for i in main.size():main[i].visible=(i>0)==noodle
	for group in live:
		group.draw.visible=false
		group.count=0
	live.clear()
	pieces.clear()
	rng.seed=seed_id+17003
	for j in Food.sides(ticket):
		var id=Food.SIDE_MODELS[j]
		add_part(id,Food.COUNT[id])
	if egg:add_part(Food.EGG,26*clampi(ticket.get("eggs",1),1,2))
	if ticket.get("onion",ticket.get("style",0)==5):add_part(Food.ONION,Food.COUNT[Food.ONION])
	for group in live:group.mm.visible_instance_count=group.count
	if fixed:colorize(ticket.get("p",96.),ticket.get("char",0.),ticket.get("soy",0.),2.)

func colorize(progress,char_level,soy,age):
	var brown=Food.scorch(char_level,progress)
	shader.set_shader_parameter("tint",Food.staple_color(noodle,progress,brown,egg,coated,soy,age))
	for group in live:
		var id=group.id
		var entry=0.
		var style=recipe.get("style",0)
		if id==Food.ONION:entry=70.
		if style==6 and id in [0,3]:entry=40.
		if style==7 and id==1:entry=20.
		# Approximate elapsed heat from the AI's progress rate using the same
		# target seconds as the player. Served player dishes have measured values.
		var seconds=g.chef.specs[Food.ingredient(g,id)][0]
		var f=clampf((progress-entry)/((6.45 if noodle else 5.95)*seconds),0.,1.)
		group.draw.visible=progress>=entry or fixed
		var texture=1.
		if condition.has(id):
			f=condition[id].x
			texture=condition[id].y
		var toast=Food.toast_level(brown,texture)
		if id==1 and group.colors.is_empty():
			group.draw.material_override.set_shader_parameter("cooked",f)
			group.draw.material_override.set_shader_parameter("toast",toast)
		else:
			for pair in group.colors:pair[0].albedo_color=Food.side_color(-1 if pair[0].vertex_color_use_as_albedo else id,pair[1],f,toast)

func update(p,b,k,stir,lift):
	var serving=p.plate
	var angle=p.rotate
	var rot=Basis(Vector3.UP,angle)
	var target=Vector3(0.,-.097,1.365-p.base.position.z)
	var force=b.power*[.86,1.15,.98][clampi(k.turns-1,0,2)]
	var timing=22.*k.time
	var load_fraction=1. if not b.main or (k.action=="serve" and k.last==b.slot) else clampf(b.load,0.,1.)
	colorize(b.p,b.char,b.doses[1],b.soy_age)
	shader.set_shader_parameter("origin",p.base.global_position)
	shader.set_shader_parameter("target",target)
	shader.set_shader_parameter("pan",p.pan.transform)
	shader.set_shader_parameter("swirl",angle)
	shader.set_shader_parameter("stir",stir)
	shader.set_shader_parameter("timing",timing)
	shader.set_shader_parameter("lift",lift)
	shader.set_shader_parameter("flight",b.turn)
	shader.set_shader_parameter("force",force)
	shader.set_shader_parameter("serving",serving)
	shader.set_shader_parameter("loading",load_fraction)
	for piece in pieces:
		var home=piece[2]
		var v=piece[4]
		var q=rot*home*1.21
		var sweep=stir*maxf(0.,1.-absf(q.x-.89*sin(k.time*10.))*.84)
		q.x+=sweep*.49*cos(k.time*10.)
		q.z+=sweep*.28*sin(k.time*10.)
		q.y=.07+.23*home.y+.056*(q.x*q.x+q.z*q.z)+stir*(.055+.053*sin(timing+TAU*v+q.x*2.4))
		if not b.main:q.y-=.125*home.y
		q.x*=UNIT;q.z*=UNIT
		var at=p.pan.transform*q
		var basis=p.pan.basis*rot
		if b.turn>=0.:
			var t=clampf((b.turn-.038-.174*v)/(.615+.124*(1.-v)),0.,1.)
			var arc=4.*t*(1.-t)
			var orbit=Basis(Vector3.RIGHT,-3.83*t)
			var air=orbit*Vector3(q.x*1.17,(q.y-.27)*1.38,q.z*.83)
			air+=Vector3((-.2+.175*sin(41.*v))*arc,.3+arc*(.63+.96*v)*force,.35*sin(TAU*t)*arc+.24*arc)
			at=at.lerp(air,smoothstep(.0,.16,t)*(1.-smoothstep(.78,1.,t)))
			basis=basis*Basis(Vector3.RIGHT,-TAU*t)
		at.y+=(1.-load_fraction)*(.38+.28*v)
		var scale_factor=1.
		if serving>0.:
			var t=clampf(serving*1.42-.41*v,0.,1.)
			at=at.lerp(target+home*.219,t)
			at.y+=1.16*t*(1.-t)
			basis=basis.slerp(Basis.IDENTITY,t)
			scale_factor=lerpf(1.,.219/UNIT,t)
		piece[0].set_instance_transform(piece[1],Transform3D((basis*piece[3]).scaled(Vector3.ONE*scale_factor),at/UNIT))
