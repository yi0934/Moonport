extends Node3D
var cam=Camera3D.new()
var pan
var spoon
var food=Node3D.new()
var stove
var plate
var fire=OmniLight3D.new()
var vapor
var prawn_finish
var dining
var flame
# Only the dedicated rig inspection scenes opt into player meshes.
# Utensils, ingredient contacts and the mentor all animate independently.
var review_grip=false
var hands=[]
var arms=[]
var peel=0.
var zoom_egg=false
var close_cam=0.
var on_egg=false
var anchor_roll=0.
var ladle_roll=0.
var wrist_speed=0.
var catch_flex=0.
var pan_grip_rest:Basis
var shell_roll=0.
var egg_drip
var fracture=0.
var camera_follow=Vector3.ZERO
var portions=[]
var rice
var chain=false
var from_pose
var closing=false
var audio={}
var rng=RandomNumberGenerator.new()
var font=preload("res://lab.ttf")
var mascot=preload("res://shop_cat.gd").new(self)
var selected=[false,false,false,false,false,false,false]
var noodles=false
var phase="prep"
var elapsed=0.
var clock=0.
const TEMPS=[145.,180.,218.,250.,285.]
# Dials are zero-based. Only an explicit wheel adjustment changes the setting.
const DEFAULT_DIAL=1
var burner=DEFAULT_DIAL
var boost=false
func level():
	return 4 if boost else burner
func start_hob(dial=DEFAULT_DIAL):
	burner=clampi(dial,0,TEMPS.size()-1)
	heat=TEMPS[burner]
	boost=false
	keep_warm=false
func adjust_fire(direction):
	keep_warm=false
	burner=clampi(burner+direction,0,TEMPS.size()-1)
	boost=false
	if not sandbox and service.mode=="order" and not service.line.closed:
		burners.remember_dial(self)
func auxiliary_heat():
	return chef.gear(service.line.DOUBLE_BURNER) and heat<TEMPS[level()]
func adjust_heat(dt):
	if keep_warm:
		heat=move_toward(heat,110.,dt*65.)
		return
	heat=move_toward(heat,TEMPS[level()],dt*(69. if auxiliary_heat() else 46.))
func fire_text():
	if keep_warm:return "保温  →  110°C"
	return "火力"+" %d 档  →  %d°C"%[level()+1,TEMPS[level()]]
var heat=TEMPS[DEFAULT_DIAL]
var hot=false
var wet=66.
var char_level=0.
var aroma=0.
var progress=0.
var mix=0.
var pairing_type=-1
var launch_t=-1.
var power=0.
var impacts=0
var note=""
var timeout=0.
var grip_test=0.
var pos=Vector3.ZERO
var speed=Vector3.ZERO
var goal=Vector3.ZERO
var stir=0.
var lift=0.
var clearance=0.
var noodle_roll=0.
var press=0.
var spoon_v=Vector3.ZERO
var tool=Vector3.ZERO
var food_meshes={}
var chunks=[]
var garnish=[]
var strands=[]
var served_at=0.
var last_hit=-1.
var count=0
var wind=0.
var keys={}
var seasoning=preload("res://season.gd").new(self)
var counter=preload("res://layout.gd").new(self)
var rebound=0.
var wrist_load=0.
var mouse_cook=preload("res://mouse_cook.gd").new(self)
var touch={}
var muted=false
const Visuals=preload("res://dish_visuals.gd")
const SIDES=Visuals.MESHES
const NAMES=["青菜","虾仁","牛肉","豆芽","腊肠","玉米","豌豆"]
const SECONDS=[5.,8.,12.,4.,10.,6.,1.]
# The old hob asset includes a room-sized tile floor and seams in two
# material slots. Keep only faces belonging to the induction unit.
static var burner_mesh
func bare_hob(root):
	var model_part=root.find_children("*","MeshInstance3D",true,false)[0]
	if not burner_mesh:
		var src=model_part.mesh
		burner_mesh=ArrayMesh.new()
		for surface in src.get_surface_count():
			var arrays=src.surface_get_arrays(surface)
			var verts=arrays[Mesh.ARRAY_VERTEX]
			var indices=arrays[Mesh.ARRAY_INDEX]
			var kept=PackedInt32Array()
			for off in range(0,indices.size(),3):
				var inside=true
				for j in 3:
					var p=verts[indices[off+j]]
					if p.y<-.95 or absf(p.x)>2.5 or absf(p.z)>2.5:
						inside=false
						break
				if not inside:continue
				kept.append(indices[off])
				kept.append(indices[off+1])
				kept.append(indices[off+2])
			if kept.is_empty():continue
			arrays[Mesh.ARRAY_INDEX]=kept
			var entry=burner_mesh.get_surface_count()
			burner_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			burner_mesh.surface_set_material(entry,src.surface_get_material(surface))
	model_part.mesh=burner_mesh
	Atelier.ware(root,"hob")

const Atelier=preload("res://atelier.gd")
func model(id,parent):
	var n=load("res://"+id+".glb").instantiate()
	parent.add_child(n)
	if id in ["wok","spoon","dish"]:Atelier.ware(n,id)
	return n
func mat(col,rough=.38):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.roughness=rough
	return m
# Shared by all four stoves, even when another wok takes over the camera.
var kitchen_lights:Node
func light(at,c,e):
	if satellite:return
	if not kitchen_lights:
		kitchen_lights=Node.new()
		add_child(kitchen_lights)
	var d=DirectionalLight3D.new()
	kitchen_lights.add_child(d)
	d.light_color=Color(c)
	d.light_energy=e
	d.position=at
	d.look_at(Vector3.ZERO)
	d.shadow_enabled=e>.94
	d.directional_shadow_max_distance=22
	d.shadow_bias=.025
func hand(left):
	var anchor=Node3D.new()
	if left:
		pan.add_child(anchor)
		anchor.position=Vector3(-2.04,1.07,0)
		anchor.basis=Basis(Vector3.UP,PI+.2)*Basis(Vector3.BACK,.22)
		anchor.translate_object_local(Vector3(1.04,0,0))
		anchor.rotate_object_local(Vector3.RIGHT,-.32)
		pan_grip_rest=anchor.basis
	else:
		spoon.add_child(anchor)
		anchor.position=Vector3(2.47,.29,0)
	var rig=preload("res://kitchen_hand.gd").new(anchor,left,7.95)
	hands.append([rig.sk,rig,anchor])
func puff(steam):
	var fx=CPUParticles3D.new()
	fx.emitting=false
	add_child(fx)
	fx.amount=32 if steam else 65
	fx.lifetime=1.02 if steam else .19
	fx.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING
	fx.emission_ring_axis=Vector3.UP
	fx.emission_ring_radius=1.25 if steam else 1.78
	fx.emission_ring_inner_radius=.3 if steam else 1.68
	fx.direction=Vector3.UP
	fx.spread=18
	fx.gravity=Vector3(0,.8,0)
	fx.initial_velocity_min=.4 if steam else 1.
	fx.initial_velocity_max=1.4 if steam else 1.34
	var q=QuadMesh.new()
	q.size=Vector2(.79,.94) if steam else Vector2(.17,.46)
	var m=mat("ffffff")
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color(1,.94,.81,.047) if steam else Color(1,.7,.18,.94),Color(1,.95,.87,0) if steam else Color(1,.15,.02,0)])
	m.albedo_texture=tex
	q.material=m
	fx.mesh=q
	fx.color_ramp=Gradient.new()
	fx.color_ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	return fx
const WokBeat=preload("res://wok_beat.gd")
var service
var satellite=false
var unattended=false
var keep_warm=false
var burners=preload("res://burners.gd").new(self)
var pantry=preload("res://pantry.gd").new(self)
var sandbox=false
var spare_rice
var chef=preload("res://cuisine.gd").new(self)
const MenuArt=preload("res://title/menu_art.gd")
func _ready():
	$HUD/Panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if satellite:
		set_process(false)
		set_process_input(false)
	else:MenuArt.begin_art()
	if OS.get_name()=="Windows" and FileAccess.file_exists("res://rope.gdextension") and FileAccess.file_exists("res://rope.dll") and not ClassDB.class_exists("WokSoftRods"):
		GDExtensionManager.load_extension("res://rope.gdextension")
	if font.fallbacks.is_empty():
		var cjk=SystemFont.new()
		cjk.font_names=PackedStringArray(["Microsoft YaHei","PingFang SC","Noto Sans CJK SC"])
		cjk.font_weight=700
		font.fallbacks=[cjk]
	add_child(cam)
	cam.fov=32
	if not satellite:
		var world=WorldEnvironment.new()
		add_child(world)
		world.environment=Environment.new()
		var env=world.environment
		burners.install(env)
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("fff0df")
		env.ambient_light_energy=.24
		env.tonemap_exposure=.62
		env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	light(Vector3(-4,6,2),"fff0d8",1.08)
	light(Vector3(4,4,-3),"afdbff",.34)
	light(Vector3(0,3,-5),"ffca8b",.64)
	add_child(fire)
	fire.light_color=Color("ff692f")
	fire.position=Vector3(0,.25,1.74)
	fire.omni_range=3.
	vapor=puff(true)
	flame=puff(false)
	stove=model("hob",self)
	if DisplayServer.get_name()!="headless":bare_hob(stove)
	pan=model("wok",self)
	spoon=model("spoon",self)
	if review_grip:
		hand(true)
		hand(false)
		hands[1][2].reparent(self)
		for j in 2:arms.append(preload("res://arms.gd").new(self,hands[j],2*j-1))
	plate=model("dish",self)
	var ceramic=plate.find_children("*","MeshInstance3D",true,false)[0]
	
	dining=preload("res://table.gd").new(self,ceramic)
	prawn_finish=dining.shade("shrimp")
	add_child(food)
	for id in SIDES+["curd0","curd1","curd2","curd3","curd4","jasmine","nest"]:
		var n=model(id,self)
		food_meshes[id]=n.find_children("*","MeshInstance3D",true,false)[0].mesh
		# Stylise the prep stock as well as cooked batches. The mutable
		# doneness colours are always instantiated per pan in Visuals.surface.
		for j in food_meshes[id].get_surface_count():
			var material=food_meshes[id].surface_get_material(j)
			if material is BaseMaterial3D:
				var paint=Atelier.ingredient(material)
				match id:
					"beef":paint.recipe=Atelier.FoodPaint.BEEF
					"onion":paint.recipe=Atelier.FoodPaint.SCALLION
					"nest":paint.recipe=Atelier.FoodPaint.NOODLES
					_:
						if id.begins_with("curd"):paint.recipe=Atelier.FoodPaint.EGG
				food_meshes[id].surface_set_material(j,paint)
		n.queue_free()
	if satellite:
		kitchen_layers=cam.cull_mask
		init_pasta_cache()
		$HUD/Panel.draw.connect(hud)
		reset()
		return
	for id in ["flip","fry","land","perfect","egg","serve","midnight","stamp","till"]:
		var a=AudioStreamPlayer.new()
		add_child(a)
		audio[id]=a
		a.stream=load("res://"+id+(".ogg" if id=="midnight" else ".wav"))
		a.volume_db=-10.
	audio.stamp.volume_db=-6.
	audio.till.volume_db=-5.
	for id in ["scrape","fold"]:
		var sound=AudioStreamPlayer.new()
		add_child(sound)
		sound.stream=audio.land.stream if id=="scrape" else audio.flip.stream
		audio[id]=sound
	audio.fry.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.fry.stream.loop_end=int(audio.fry.stream.get_length()*audio.fry.stream.mix_rate)
	audio.midnight.stream.loop=true
	audio.midnight.volume_db=-16
	if DisplayServer.get_name()!="headless":
		audio.midnight.play()
		audio.fry.play()
	service=preload("res://service.gd").new(self)
	if sandbox:service.screen=""
	init_pasta_cache()
	service.line.street=preload("res://street.gd").new(self)
	$HUD/Panel.draw.connect(hud)
	reset()
	MenuArt.finish_art()
	if not sandbox:
		kitchen_layers=cam.cull_mask
		cam.cull_mask=0
		service.home.begin(service)
func say(t):
	timeout=1.1
	note=t
var early_warning=-1.
func reset():
	keep_warm=false
	service.line.encore.reset_pan()
	service.line.extra_tip.clear_pan()
	seasoning.reset()
	rebound=0.
	wrist_load=0.
	early_warning=-1.
	chef.reset()
	service.new_pan()
	touch.clear()
	mouse_cook.reset()
	blade_load=0.
	blade_sound=0.
	blade_direction=0.
	blade_turn=0.
	phase="prep"
	elapsed=0.
	energy=0.
	# Clearing a dish leaves this hob's dial and residual heat intact.
	boost=false
	wet=66.
	aroma=0.
	progress=0.
	char_level=0.
	mix=0.
	launch_t=-1.
	impacts=0
	gold_count=0
	ladle_roll=0.
	wrist_speed=0.
	catch_flex=0.
	anchor_roll=0.
	flare_at=-99.
	wind=0.
	pos=Vector3.ZERO
	speed=Vector3.ZERO
	tool=Vector3(.74,.87,.38)
	spoon_v=Vector3.ZERO
	press=0.
	lift=0.
	clearance=0.
	noodle_roll=0.
	stir=0.
	last_hit=-1.
	timeout=0.
	plate.visible=false
	stove.position.y=0.
	# A just-served wok may lose focus before its next animated frame.
	# Reset the visible mesh alongside its simulated position and the food.
	pan.transform=Transform3D.IDENTITY
	pan.visible=true
	spoon.visible=true
	food.transform=Transform3D.IDENTITY
	pantry.reset()
	selected.fill(false)
	pairing_type=-1
	egg_rng.randomize()
	egg_start=egg_rng.state
	paths.clear()
	pasta.seed=egg_start
	broken=[0.,0.]
	chain=false
	closing=false
	build_station()
	rebuild_food()
func swap_bowls():
	for slots in [vessels,storage,trays,discharge]:
		var swap=slots[MAIN]
		slots[MAIN]=slots[OTHER]
		slots[OTHER]=swap
func change_main():
	if pending(MAIN):return
	noodles=not noodles
	swap_bowls()
	var old=rng.state
	rebuild_food()
	rng.state=old
var kernels={}
func kernel_mesh(corn):
	if not kernels.has(corn):
		var mesh=SphereMesh.new()
		mesh.radial_segments=12
		mesh.rings=6
		mesh.radius=.079 if corn else .067
		mesh.height=.112 if corn else .134
		mesh.material=mat("ffbd21" if corn else "78bc39",.29)
		var arrays=mesh.get_mesh_arrays()
		if corn:
			var verts=arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				var v=verts[i]
				v.x*=1.+v.y*4.
				v.z*=.77
				verts[i]=v
			arrays[Mesh.ARRAY_VERTEX]=verts
		var src=ArrayMesh.new()
		src.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		src.surface_set_material(0,mesh.material)
		kernels[corn]=src
	return kernels[corn]
func fill_main(props):
	mesh_at(food_meshes.nest,props)
func jasmine(material):
	var kernel=food_meshes.jasmine.duplicate()
	kernel.surface_set_material(0,material)
	return kernel
var garnish_pool=[]
func rebuild_food():
	dining.supper.clear()
	join_rods()
	if rice:rice.join_transfer()
	# Keep the static instances alive across orders. All dynamic state is rebuilt.
	for inst in garnish:
		if inst.get_parent()!=food:inst.reparent(food,false)
		inst.visible=false
	for n in food.get_children():
		if n is MeshInstance3D and n.has_meta("pooled"):continue
		food.remove_child(n)
		n.queue_free()
	chunks.clear()
	garnish.clear()
	strands.clear()
	soft_state.clear()
	scoop_age=0.
	bundle_count=0
	bundle_mass=0.
	pasta_sim=preload('res://pasta_physics.gd').new()
	rng.seed=161
	egg_rng.state=egg_start
	portions.clear()
	rice=null
	noodle_base=null
	tube_instance=null
	build_food()

	update_load()
func rr(a,b):
	return rng.randf_range(a,b)
func ball(x,z):
	return 1.27*pow(Vector2(x,z).length()/2.34,2.25)
func mesh_at(m,parent):
	var inst=MeshInstance3D.new()
	parent.add_child(inst)
	inst.mesh=m
	return inst
var grain_mat
var strand_mat
var colors=[]
# Shared plating surface for kernels, ribbons and garnish.
static func mound(x,z):
	var r=x*x+z*z
	var base=maxf(0.,1.-r*.46)
	return .101+.824*pow(base,.68)+base*(.043*sin(7*x+4*z)+.035*cos(9*z-2*x)+.024*sin(x*17-z*12))
func plate_strand(index):
	var run=PackedVector3Array()
	var phi=index*2.39996
	var d=.22+1.07*sqrt(fmod(index*.75488+.21,1.))
	var phase_shift=sin(index*71.)*3.
	for k in 24:
		var s=k-11.5
		var a=phi+s*.104/maxf(.55,d)+.12*sin(.48*s+phase_shift)
		var r=d+.164*sin(.39*s+phi)+.087*sin(.64*s+phase_shift)
		var x=r*cos(a)
		var z=r*sin(a)
		var y=mound(x,z)-.127+.133*sin(.39*s+phase_shift)+.058*sin(phi*6.+s*.79)
		run.append(Vector3(x,maxf(.128,y),z))
	# Round tight bends in the final drape. Keep all 24 control points
	# and the original dynamic strands during cooking and transfer.
	for pass_id in 2:
		var curve=run.duplicate()
		for i in range(1,run.size()-1):
			var mid=(curve[i-1]+curve[i+1])*.5
			run[i]=curve[i].lerp(mid,.44)
	return run
var pasta=RandomNumberGenerator.new()
var paths=[]
func prepare_paths(i,at):
	for j in 3:
		var pts=PackedVector3Array()
		var phi=pasta.randf_range(0.,TAU)
		var bend=pasta.randf_range(.26,.56)
		var heading=pasta.randf_range(0.,TAU)
		var step=pasta.randf_range(.107,.146)
		var origin=Vector2(at.x,at.z)*.74+Vector2.from_angle(phi)*.32
		pts.resize(24)
		for sign_dir in [-1,1]:
			var point=origin
			var angle=heading
			for m in 12:
				var k=11-m if sign_dir<0 else 12+m
				angle+=sign_dir*(.38*sin(k*bend+phi)+.15*cos(k*.73+heading))
				var tangent=Vector2.from_angle(angle)*sign_dir
				var edge=smoothstep(1.04,1.56,point.length())
				tangent=(tangent-point.normalized()*edge*1.35).normalized()
				angle=(tangent*sign_dir).angle()
				point+=tangent*step*(.5 if m==0 else 1.)
				var layer=.093*sin(k*.57+phi)+.064*cos(k*.31+heading)+.085*(j-1)
				pts[k]=Vector3(point.x,layer,point.y)
		paths.append([pts,phi])
var serving_seed
var reserve_seed
func build_food():
	colors.clear()
	# ArrayMesh.duplicate() may force a GPU readback. Keep the two immutable
	# kernel meshes across pans and only reset per-dish material parameters.
	if not serving_seed:
		grain_mat=Atelier.FoodPaint.new(Color.WHITE,true,Atelier.FoodPaint.RICE)
		strand_mat=Atelier.FoodPaint.new(Color("ffa636"),true,Atelier.FoodPaint.NOODLES)
		serving_seed=jasmine(grain_mat)
		reserve_seed=jasmine(Atelier.FoodPaint.new(Color("fff1cf"),true,Atelier.FoodPaint.RICE))
	grain_mat.albedo_color=Color.WHITE
	strand_mat.albedo_color=Color("ffa636")
	if not noodles:rice=preload("res://rice.gd").new(self,serving_seed)
	else:
		var reserve=preload("res://rice.gd").new(self,reserve_seed)
		spare_rice=reserve.draw
		reserve.draw.top_level=not burners.multiple()
		reserve.draw.transform=storage[OTHER].scaled_local(Vector3.ONE*.79)
	for i in 19:
		var n=Node3D.new()
		food.add_child(n)
		var a=i*2.39996
		var d=sqrt(i/18.)*1.33
		var at=Vector3(d*cos(a),.74-.12*d,d*sin(a))
		chunks.append({"node":n,"home":at,"pos":at,"v":Vector3.ZERO,"contact":0.,"fold":0.,"gold":0.})
		if noodles:
			if paths.size()==3*i:prepare_paths(i,at)
			for j in 3:
				var pts=paths[i*3+j][0]
				var phi=paths[i*3+j][1]
				var im=ImmediateMesh.new()
				if not native_tubes:
					var inst=mesh_at(im,food)
					inst.material_override=strand_mat
					inst.custom_aabb=AABB(Vector3(-3,-1,-3),Vector3(6,6,6))
				strands.append({"plated":plated_paths[i*3+j],"shade":Visuals.strand_color(i*3+j),"offsets":pts,"flow":pts.duplicate(),"twist":sin(phi)*.92,"pts":PackedVector3Array(),"mesh":im,"chunk":i,"hook":0.})
	for id in 9:
		if id>=7 and id+5 not in counter.available():continue
		var src=Visuals.mesh(self,id)
		var folds=[]
		if id==5:
			for k in Visuals.COUNT[id]:folds.append(Visuals.mesh(self,id,egg_rng.randi_range(0,4)))
			src=folds[0]
		var mats=[]
		for j in src.get_surface_count():
			var m=Visuals.surface(src,id,j)
			colors.append([m,m.albedo_color,id])
			mats.append(m)
		for j in Visuals.COUNT[id]:
			var index=(j*7+id*3)%19
			if id==1:index=[1,5,7,11,14,17][j]
			var c=chunks[index]
			var model_mesh=folds[j] if id==5 else src
			var inst
			if garnish.size()==garnish_pool.size():
				inst=mesh_at(model_mesh,food)
				inst.set_meta("pooled",true)
				garnish_pool.append(inst)
			else:
				inst=garnish_pool[garnish.size()]
				if inst.mesh!=model_mesh:inst.mesh=model_mesh
				inst.transform=Transform3D.IDENTITY
			if noodles:inst.reparent(c.node,false)
			if id!=1 or src.has_meta("market_id"):
				inst.material_override=null
				for k in mats.size():inst.set_surface_override_material(k,mats[k])
			elif DisplayServer.get_name()!="headless":inst.material_override=prawn_finish
			var a=rr(0,TAU)
			var offset=rr(.04,.28)
			inst.position=Vector3(cos(a)*offset,.17+rr(-.055,.06)+(.082 if id==1 else 0.),sin(a)*offset)
			inst.rotation=Vector3(rr(-.37,.37),rr(0,TAU),rr(-.25,.25))
			if id==1:
				inst.position=Vector3(.12*cos(a),.196+.052*sin(3*a),.12*sin(a))
				inst.rotation.x*=.55
				inst.rotation.z*=.55
			inst.scale*=Visuals.scale_for(id,j,a,egg_rng)
			if id==5:
				inst.rotate_y(egg_rng.randf_range(0.,TAU))
				inst.position.y+=.016
			if rice:rice.add(garnish.size(),id)
			garnish.append(inst)
			portions.append([inst,inst.transform,(EGG1+j%2 if id==5 else (ONION if id==6 else (id+6 if id>=7 else SIDE_IDS[id])))])

func has_food():
	for id in entered:
		if id in [EGG1,EGG2,MAIN] or is_side(id):return true
	return false
var blade=Vector3.ZERO
var plate_aim=0.
func physical_plate():
	return phase=="plate" and rice and rice.poured and not rice.grains.is_empty()
func serve():
	join_rods()
	if rice:rice.join_transfer()
	if phase!="cook":return
	if seasoning.holding>=0 or active>=0 or jobs.size():
		say("先把手里的料加完")
		return
	if launch_t>=0:
		say("先接住这一锅")
		return
	if MAIN not in entered:
		say("还没下米饭或面条")
		return
	var unready=chef.under()
	if unready=="" and progress<85:unready=("面" if noodles else "饭")+"还没熟"
	if unready!="" and (service.mode!="order" or clock>early_warning):
		early_warning=clock+2.
		pantry.message(unready+("，再按出锅确认" if service.mode=="order" else ""))
		return
	early_warning=-1.
	plate_aim=0.
	phase="plate"
	mouse_cook.reset()
	if service.mode!="order":service.finish()
	else:service.msg=""
	served_at=clock
	play_effect(audio.serve)
	plate.visible=true
func after_hours():
	return service.mode=="order" and service.line.closed
func key_down(k):
	if after_hours():
		service.line.closed_key(k)
		return
	if phase=="plate" and service.mode=="order" and not service.line.paid and k==KEY_BACKSPACE:
		phase="cook"
		plate.visible=false
		stove.position.y=0.
		pan.visible=true
		spoon.visible=true
		if review_grip:hands[1][2].visible=true
		if rice:rice.back_to_wok()
		if is_instance_valid(noodle_base):
			noodle_base.queue_free()
			noodle_base=null
		pantry.message("已回锅，可以继续炒")
		return
	if service.screen=="":
		if k in [KEY_R,KEY_ESCAPE] and pantry.protect(k):return
		if pantry.ready():
			if k==KEY_BACKSPACE:
				var cancelling=seasoning.holding>=0 or mouse_cook.dragging>=0
				mouse_cook.reset()
				if cancelling:
					pantry.message("已取消下料")
					return
				pantry.undo()
				return
			if k==KEY_E:pantry.drop();return
			if k==KEY_ENTER:
				if phase=="prep":pantry.message("先下料再出锅")
				else:serve()
				return
			var slot=[KEY_6,KEY_7,KEY_8,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_9,KEY_0,KEY_O,KEY_P].find(k)
			if slot>=0:pantry.select(slot);return
			if k==KEY_N:pantry.select(8 if pantry.pick==9 else 9);return
	if service.handle(k):return
	if k==KEY_F7:zoom_egg=not zoom_egg
	if k==KEY_M:
		muted=not muted
		AudioServer.set_bus_mute(0,muted)
	if k==KEY_R:
		reset()
	elif phase=="plate" and k in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_N]:reset()
	elif phase=="cook" and k==KEY_S:toss()
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mouse_cook:
		keys.clear()
		mouse_cook.reset()
		if seasoning:seasoning.cancel()
		burners.batch=-1
var frame_meter
func _input(e):
	if not satellite and burners.active()!=self:
		burners.active()._input(e)
		return
	if burners.input(e):return
	if counter.input(e):
		$HUD/Panel.queue_redraw()
		return
	if service.mentor.input(e):
		$HUD/Panel.queue_redraw()
		return
	if e is InputEventKey and e.keycode==KEY_F3 and e.pressed and not e.echo:
		var main=burners.host
		if not main.frame_meter:
			main.frame_meter=preload("res://frame_meter.gd").new()
			main.add_child(main.frame_meter)
			main.frame_meter.game=self
		else:main.frame_meter.visible=not main.frame_meter.visible
		return
	if service.line.shop_view.practicing:
		var leave=e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			leave=Rect2(20,14,277,69).has_point(e.position)
		if leave:
			service.line.shop_view.end_practice()
			$HUD/Panel.queue_redraw()
			return
	if service.screen in ["home","load"]:
		if e is InputEventMouseMotion:service.home.motion(service,e.position)
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			service.home.click(service,e.position)
		elif e is InputEventKey and e.pressed and not e.echo:
			service.home.key(service,e.physical_keycode if e.physical_keycode else e.keycode)
		$HUD/Panel.queue_redraw()
		return
	if pantry.ready() and not after_hours() and e is InputEventKey and not e.echo:
		var code=e.physical_keycode if e.physical_keycode else e.keycode
		if pantry.shortcut(code,e.pressed):return
	if after_hours():
		if e is InputEventMouseMotion:service.line.shop_view.motion(e.position)
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:service.line.closed_click(e.position)
			elif e.button_index==MOUSE_BUTTON_RIGHT:service.line.shop_view.close_detail()
		elif e is InputEventKey and e.pressed and not e.echo:key_down(e.keycode)
		return
	if e is InputEventMouse:
		if physical_plate() and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			plate_aim=clampf(plate_aim+e.relative.x*.005,-.62,.62)
		mouse_cook.input(e)
	elif e is InputEventKey and not e.echo:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		if k==KEY_ESCAPE and mouse_cook.dragging>=0 and e.pressed:
			mouse_cook.reset()
			return
		if k==KEY_SPACE and pantry.ready():
			mouse_cook.space(e.pressed)
			return
		if pantry.ready() and k in [KEY_E,KEY_N,KEY_O,KEY_P,KEY_J,KEY_L,KEY_W,KEY_S,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0]:return
		keys[k]=e.pressed
		if e.pressed:key_down(k)
func held(k):
	return int(keys.get(k,false))
var bullseye=false
var gold_count=0
var flare_at=-99.
var energy=0.
func toss():
	if wind<.07 or not has_food():return
	if active>=0 or launch_t>=0 or rebound>0:
		if not tossed_pending:
			tossed_pending=true
			queued_wind=wind
			say("已蓄力，落锅自动接颠")
		return
	bullseye=WokBeat.gold(wind)
	power=WokBeat.power(wind)
	wind=0.
	service.line.encore.launch()
	launch_t=0.
	for i in 2:break_egg(i,.4+.3*power)
	speed+=Vector3(0,3.1,6.9)
	play_effect(audio.flip)
var blade_load=0.
var blade_sound=0.
var blade_direction=0.
var blade_turn=0.
func contact_feedback(dt):
	blade_sound=maxf(0.,blade_sound-dt)
	var pressure=0.
	if phase=="cook" and active<0 and launch_t<0 and has_food():
		if rice and not rice.pouring:pressure=minf(1.,rice.debug_counts.z/(1520. if rice.poured else 11.))
		elif noodles and not soft_state.is_empty():pressure=minf(1.,soft_state[7].x/(6. if mouse_cook.scoop>0. else 9.))
	blade_load=lerpf(blade_load,pressure,1.-exp(-dt*(30. if pressure>blade_load else 10.)))
	var lifting=mouse_cook.scoop>0.
	var drive=absf(mouse_cook.velocity)
	if pressure<.018 or (not lifting and (drive<32. or mouse_cook.reach<=0.)):return
	var direction=2. if lifting else signf(mouse_cook.velocity)
	if blade_sound>0. or direction==blade_direction:return
	blade_direction=direction
	blade_sound=.13
	var force=.64 if lifting else mouse_cook.flick
	blade_turn=clampf(-spoon_v.x*.022,-.23,.23)*force
	audio.scrape.volume_db=-21.+pressure*6.+force*5.
	audio.scrape.pitch_scale=1.32+force*.43-pressure*.31
	play_effect(audio.scrape)
	if force>.42:
		audio.fold.volume_db=-16.+pressure*4.
		audio.fold.pitch_scale=.83+force*.31
		play_effect(audio.fold)
func physics(dt):
	var left=Vector2(held(KEY_D)-held(KEY_A),held(KEY_S)-held(KEY_W))
	var right=Vector2(held(KEY_L)-held(KEY_J),held(KEY_K)-held(KEY_I))
	boost=held(KEY_SHIFT)>0 and not keep_warm and burners.batch<0
	hot=level()>=3 and not keep_warm
	if mouse_cook.scoop>0.:right.y=-1.
	var following=mouse_cook.reach>0. and active<0 and launch_t<0 and right==Vector2.ZERO
	var swiping=following and absf(mouse_cook.velocity)>32.
	if swiping:right.x=signf(mouse_cook.velocity)*clampf(absf(mouse_cook.velocity)/850.,.25,1.)
	if phase!="cook":
		left=Vector2.ZERO
		right=Vector2.ZERO
		hot=false
		if phase=="prep":adjust_heat(dt)
	else:
		prep_tick(dt)
		if active>=0:right=Vector2.ZERO
		if mouse_cook.charging:
			wind=minf(.72,wind+dt)
			left.y=-minf(1.,wind*3.6)
		adjust_heat(dt)
		var delta=dt*(heat-100.)/118.*(.29 if launch_t>.11 else 1.)
		heating+=delta
		chef.tick(dt,delta)
		if MAIN in entered:energy+=delta
		if service.mode=="lesson":energy=minf(energy,98./6.2)
		progress=energy*(7. if noodles else 6.2)
		if MAIN in entered:wet=maxf(0,wet-delta*2.68*(.85 if pairing_type==3 else 1.))
		if launch_t>=0:
			var old=launch_t
			launch_t+=dt
			if old<.116 and launch_t>=.116:
				for c in chunks:
					c.v=Vector3(-c.pos.x*1.4+rr(-.55,.55),rr(4.2,5.2)+power*4.55,-c.pos.z*1.3+rr(-.4,.4))
					c.fold=0.
					c.contact=0.
			if launch_t>WokBeat.flight(power):
				launch_t=-1.
				impacts+=1
				service.line.encore.catch_bonus(bullseye)
				rebound=.083
				if heat>=230 and power>.78 and MAIN in entered:seasoning.high+=1
				catch_flex=.17*power
				service.landed()
				chef.catch_wok()
				if bullseye:
					gold_count+=1
					flare_at=clock
					aroma+=12.
					if MAIN in entered and progress<96.:energy=minf(energy+1.,96./(7. if noodles else 6.2))
					service.celebrate("金心完美！  锅气 +12")

				mix+=1
				speed.y-=1.8
				aroma+=power*11.
				if power>.78:
					say("金心完美！  锅气 +12" if bullseye else "漂亮！  高抛接锅")
					play_effect(audio.perfect)
				else:play_effect(audio.land)
	var arc=sin(PI*clampf(launch_t/.38,0,1))
	arc*=arc
	goal=Vector3(left.x*.35,arc*.28,left.y*.32)
	speed+=((goal-pos)*232.-speed*22.)*dt
	pos+=speed*dt
	pan.position=pos+Vector3.UP*(1.4*absf(pos.x)+.62*absf(pos.z))
	pan.rotation=Vector3(.27*arc+.1*pos.z,0,(-.59 if OIL in entered and not EGG1 in entered else -.42)*pos.x)
	food.transform=pan.transform
	if phase=="plate":
		var since=clock-served_at
		var tip=smoothstep(0.,.81,since)
		var away=smoothstep(.74,1.47,since)
		pan.position+=Vector3(0.,tip*1.74+away*2.7,-tip*1.44-away*2.6)
		pan.rotation.x+=tip*1.12-away*.75
		plate.position=Vector3(0.,.05,5.9*(1.-smoothstep(0.,.71,since)))
		stove.position.y=-1.12*smoothstep(0.,.57,since)
		food.transform=pan.transform.interpolate_with(Transform3D.IDENTITY,smoothstep(.44,1.06,since))
		food.position.y+=.36*sin(PI*smoothstep(.44,1.06,since))
		pan.visible=since<1.49
		if physical_plate():
			var raise_pan=smoothstep(0.,.66,since)
			var tilt=smoothstep(.08,1.23,since)
			var retreat=smoothstep(0.,.44,clock-rice.cleared_at) if rice.cleared_at>=0. else 0.
			pan.rotation=Vector3(1.47*tilt,0,0)
			# Rotate around the leading rim once the plate is underneath.
			# Sweep the lip back across the plate on the return stroke.
			var pour_arc=smoothstep(1.04,1.88,since)
			var lip=Vector3(plate_aim-.12+.11*sin(TAU*pour_arc),1.08,-.64+.85*pour_arc-.57*smoothstep(1.7,2.21,since))
			pan.position=(lip-pan.basis*Vector3(0,1.27,2.34))*raise_pan+Vector3(0,2.3,-2.4)*retreat
			pan.visible=retreat<1.
			food.transform=Transform3D.IDENTITY
			plate.position=Vector3(0,.05,5.9*(1.-smoothstep(.04,.55,since)))
	stir=stir+dt if absf(right.x)>.2 else 0.
	var axis=mouse_cook.sweep if following else right.x*cos(maxf(0,stir-.19)*9.)
	var depth=-.26+.58*mouse_cook.depth-.47*right.x*(1.-.55*axis*axis) if following else 0.
	lift=move_toward(lift,maxf(-right.y,1. if launch_t>=0 else 0.),dt*4.4)
	press=move_toward(press,maxf(right.y,0.),dt*4.7)
	var dest=Vector3(axis*1.24+.16,.51+.32*absf(axis)-.24*press,depth+.29)
	if following:
		dest.x=axis*1.43
		dest.y=maxf(.38+.29*axis*axis,ball(dest.x,dest.z)+.12)
	elif right.length()<.2:dest=REST_TOOL
	# Park the ladle above the near rim during a toss. Follow the same
	# path back to rest instead of crossing over the ingredient trays.
	clearance=move_toward(clearance,1. if launch_t>=0. else 0.,dt*4.4)
	dest=dest.lerp(Vector3(.29,1.78,-.07),lift)+Vector3(.50,.07,2.11)*clearance
	if noodles and phase=="cook" and active<0 and launch_t<0 and not soft_state.is_empty():
		if right.y<-.5:
			scoop_age+=dt
			var rise=smoothstep(.15,.60,scoop_age)
			if mouse_cook.scoop>0.:
				var x=mouse_cook.scoop_x
				var drive=smoothstep(140.,830.,mouse_cook.lift_speed)
				var loaded_rise=smoothstep(.20,.55+.12*bundle_mass-.10*drive,scoop_age)
				var settle=1.-.50*smoothstep(1.40,1.70,scoop_age)
				var h=mouse_cook.lift_height()/(1.+.37*bundle_mass)
				dest=Vector3(x*(1.-.18*loaded_rise),.39+.17*x*x+h*loaded_rise*settle,.16-.26*loaded_rise)
			else:dest=Vector3(.85,.34,.38).lerp(Vector3(.58,1.62,.05),rise)
		else:
			scoop_age=0.
			if following:dest.y=maxf(ball(dest.x,dest.z)+.11,dest.y-.14)
			elif absf(right.x)>.15:dest.y-=.26
	else:scoop_age=0.
	var weight=pasta_sim.load_ratio if noodles and launch_t<0 and phase=="cook" else 0.
	if rice and phase=="cook" and launch_t<0:
		weight=clampf(rice.debug_counts.z/3900.,0.,1.)
	if following:weight=maxf(weight,blade_load)
	if mouse_cook.scoop>0.:weight=bundle_mass*remaining_load
	dest.y-=weight*.112
	if following and noodles:
		dest.y+=.22*mouse_cook.flick*smoothstep(.06,.76,axis*signf(mouse_cook.velocity))
	if following and not noodles:
		dest.y+=mouse_cook.flick*.34*smoothstep(.12,.87,axis*signf(mouse_cook.velocity))
	if following:
		dest=REST_TOOL.lerp(dest,mouse_cook.reach)
		var omega=36./sqrt(1.+weight*1.18)
		spoon_v+=((dest-tool)*omega-spoon_v*1.76)*omega*dt
		spoon_v=spoon_v.limit_length(24.)
	else:spoon_v+=((dest-tool)*325.-spoon_v*29.)*dt/(1.+weight*.62)
	tool+=spoon_v*dt
	# Wrist follows the spoon shaft, damping the reversal at the end of each sweep.
	var load_roll=clampf(-spoon_v.x*.055+spoon_v.z*.037,-.42,.42) if stir>0. else 0.
	load_roll+=blade_turn
	blade_turn=move_toward(blade_turn,0.,dt*1.85)
	wrist_speed+=((load_roll-ladle_roll)*241.-wrist_speed*23.)*dt
	ladle_roll+=wrist_speed*dt
	if review_grip:
		catch_flex*=exp(-dt*9.)
		wrist_load=lerpf(wrist_load,minf(.54,wind),1.-exp(-dt*19.))
		var pitch=wrist_load*.37-.215*arc+.037*speed.z+catch_flex
		anchor_roll=lerpf(anchor_roll,clampf(pitch,-.19,.23),1.-exp(-dt*18.))
		# As the wok tips, turn the handle in the palm so the elbow stays down.
		var tip_roll=.68*pan.rotation.x if phase=="plate" else 0.
		hands[0][2].basis=pan_grip_rest*Basis(Vector3.RIGHT,anchor_roll+tip_roll)
	if active<0:
		spoon.position=tool
		var yaw=SHAFT_YAW+.16*lift-.25*clearance
		spoon.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,SHAFT_TILT-.22*lift+.11*press+.065*axis)*Basis(Vector3.RIGHT,ladle_roll)
	var roll_goal=0.
	if scoop_age>0:
		var tip=smoothstep(release_at,release_at+.78,scoop_age) if mouse_cook.scoop>0. else smoothstep(.64,1.55,scoop_age)
		if mouse_cook.scoop>0.:
			# Positive input lowers the outer lip. Ease into a final dump on return.
			var roll=mouse_cook.roll_input*smoothstep(.26,.53,scoop_age)
			tip=lerpf(tip,1. if roll>0. else 0.,absf(roll))
			tip=lerpf(tip,1.,smoothstep(.89,1.21,scoop_age))
		roll_goal=-.36+.93*tip
	# Recover from a tilted scoop without snapping the blade flat in one step.
	noodle_roll=move_toward(noodle_roll,roll_goal,dt*5.6)
	if active<0 and noodle_roll!=0.:spoon.basis=spoon.basis*Basis(Vector3.RIGHT,noodle_roll)
	if phase=="plate":
		var carry=smoothstep(.01,.84,clock-served_at)
		spoon.position+=Vector3(carry*5.7,carry*1.6,0)
		spoon.visible=carry<1.
		if physical_plate():
			var t=clock-served_at
			# Press the rice down the bowl, cup the last spoonful at the lip
			# and rotate the blade to let the larger pieces roll off.
			var stroke=smoothstep(.38,1.19,t)
			var finish=smoothstep(1.39,1.80,t)
			var back=smoothstep(1.81,2.18,t)
			var z=lerpf(-1.23,1.63,stroke)+.57*finish
			blade=Vector3(-.85+.97*stroke-.27*finish,.105+.225*z*z+.28*stroke+.68*back,z)
			var reach=smoothstep(.01,.28,t)
			spoon.position=tool.lerp(pan.transform*blade,reach)+Vector3(3,2,0)*back
			spoon.basis=Basis(Vector3.UP,SHAFT_YAW+.34*stroke)*Basis(Vector3.BACK,SHAFT_TILT)*Basis(Vector3.RIGHT,.46*reach+.31*stroke-.9*finish)
			spoon.visible=t<2.18
	noodle_sweep=right.length()>.22
	var local=pan.transform.affine_inverse()*tool
	if phase=="cook" and active<0 and right.length()>.22 and launch_t<0 and local.y<.96:
		for i in 2:
			var reach=Vector2(local.x-(.43 if i else -.43),local.z).length()
			if reach<.94:break_egg(i,dt*(.78+minf(11.,spoon_v.length())*.35)*(1.-smoothstep(.58,.94,reach)))
	var burning=0
	var contacts=0
	var first_side=-100.
	for id in SIDE_IDS:first_side=maxf(first_side,elapsed_item(id))
	for c in chunks:
		var near=Vector2(c.pos.x-local.x,c.pos.z-local.z).length()
		var target=c.home
		if MAIN not in entered:
			var spread=.52+.24*smoothstep(0.,1.2,first_side)
			target=Vector3(c.home.x*spread,0.,c.home.z*spread)
			target.y=ball(target.x,target.z)-.03+.07*smoothstep(0.,.5,first_side)
		elif phase=="cook":
			var fill=smoothstep(.04,.47,elapsed_item(MAIN))
			target.y=lerpf(ball(target.x,target.z)+.035,target.y,fill)
		if phase=="plate":
			var radius2=c.home.x*c.home.x+c.home.z*c.home.z
			var bed=.134+.30*exp(-radius2*1.74) if noodles else .51-.189*radius2
			target=Vector3(c.home.x*.79,bed,c.home.z*.79)
			var fall=smoothstep(.31,.97,clock-served_at)
			target.z+=1.38*sin(PI*fall)
			c.pos=c.pos.lerp(target,1.-exp(-dt*14))
			c.fold=0
		elif launch_t>.116:
			c.v.y-=29.*dt
			c.pos+=c.v*dt
			if c.pos.y<target.y:
				c.pos.y=target.y
				c.v.y=maxf(0.,-c.v.y*.09)
		else:
			var touching=has_food() and active<0 and near<.76 and local.y<1.05 and right.length()>.24
			if touching:
				contacts+=1
				c.v.x+=spoon_v.x*dt*3.8
				c.v.z+=spoon_v.z*dt*3.8
				c.v.y+=dt*(maxf(spoon_v.y,0.)*8.-press*28.)
				if spoon_v.length()>1. and c.contact>.38:
					aroma+=minf(1.5,c.contact*.32)*(1.3 if chef.talent(1) else 1.)
					c.gold=minf(1.,c.gold+maxf(0,c.contact-.7)*.14)
					c.contact=0.
					c.fold=1.
					mix+=.075*(1.25 if pairing_type==1 else 1.)
			if phase=="cook":
				if MAIN in entered:c.contact+=dt*(heat/218.)
				if c.contact>4.2+slick*1.3:burning+=1
			c.fold=maxf(0.,c.fold-dt*2.3)
			target.y+=.34*sin(c.fold*PI)
			c.v+=((target-c.pos)*46.-c.v*8.-speed*2.4)*dt
			c.pos+=c.v*dt
		var xz=Vector2(c.pos.x,c.pos.z).limit_length(1.55)
		c.pos.x=xz.x
		c.pos.z=xz.y
		if phase!="plate":
			var base=-.085 if MAIN not in entered else .16
			c.pos.y=maxf(c.pos.y,ball(xz.x,xz.y)+base+.75*maxf(0.,xz.length()-1.31))
		c.node.position=c.pos
		c.node.rotation.z=sin(c.fold*PI)*.49
		if launch_t>.116:c.node.rotation.z=sin(PI*(launch_t-.116)/(.394+.34*power))*.64
	if burning>0 and service.mode!="lesson":
		var exposed=float(burning)/maxi(1,chunks.size())
		var intensity=clampf((heat-130.)/120.,.1,1.4)
		var rate=(2.95-1.1*slick)*intensity*intensity
		char_level+=dt*rate*exposed*(.8 if pairing_type==0 else 1.)*(.75 if chef.gear(0) else 1.)*(.74 if active>=0 else 1.)
	if not unattended and contacts>0 and spoon_v.length()>2.5 and elapsed-last_hit>.33:
		last_hit=elapsed
		if right.length()>.2 and active<0 and has_food():
			service.strikes+=1
			if chef.gear(9):aroma+=2.
		if not following and mouse_cook.scoop<=0.:
			audio.land.pitch_scale=1.6
			audio.land.volume_db=-19.
			play_effect(audio.land)
	if phase!="cook":return
	if mix>2 and progress>=85 and timeout<=0:note=""
func animate_hands(dt=1./60.):
	if arms.is_empty():return
	var left_effort=minf(1.,speed.length()*.24+(.5 if launch_t>=0 else 0.))
	var right_effort=minf(1.,spoon_v.length()*.13+press*.8+lift*.31)
	arms[0].update(self,grip_test,left_effort,dt)
	arms[1].update(self,maxf(grip_test,opened),right_effort,dt)
# Continue each visible strand beneath the top layer. Bake once at plating.
var soft_state=PackedVector3Array()
var scoop_age=0.
var bundle_mass=0.
var remaining_load=0.
var blade_angle=0.
var bundle_count=0
var release_at=.54
# Keep one support point per strand, selected once when the spoon reaches the food.
func catch_noodles(origin):
	var best=[]
	for r in 57:
		var nearest=-1
		var cost=.17
		for j in range(7,17):
			var i=r*24+j
			var d=soft_state[12+i]-origin
			if d.y<-.08 or d.y>.39:continue
			# Prefer exposed middles. Leave both tails available to fall under gravity.
			var score=.86*d.x*d.x+d.z*d.z+1.05*(d.y-.30)*(d.y-.30)+.0023*(j-11.5)*(j-11.5)
			if score<cost:
				nearest=i
				cost=score
		if nearest>=0:best.append(Vector2(cost,nearest))
	# Check for overlying segments along the lift path, including oblique crossings.
	for n in best.size():
		var id=int(best[n].y)
		var at=soft_state[12+id]
		var cover=0.
		for r in 57:
			if r==id/24:continue
			for k in 24:
				var d=soft_state[12+24*r+k]-at
				if d.y>.038 and d.x*d.x+d.z*d.z<.015:
					cover+=.105
					break
		best[n].x+=cover
	best.sort()
	# A glancing pass may have just one candidate. Never grow the list
	# with null entries when choosing which strands to carry.
	bundle_count=mini(best.size(),mini(6,ceili(sqrt(float(best.size()))*1.24)))
	bundle_mass=0.
	# Keep the original order across the blade so the supports never cross.
	while bundle_count>3 and best[bundle_count-1].x>.34:
		bundle_count-=1
	best.resize(bundle_count)
	best.sort_custom(func(a,b):return soft_state[12+int(a.y)].z<soft_state[12+int(b.y)].z)
	for j in bundle_count:
		var i=int(best[j].y)
		var slot=8 if j<3 else 10
		soft_state[slot][j%3]=i+1
		bundle_mass+=.83+.17*(1.-absf((i%24)-11.5)/11.5)
	bundle_mass/=6.
	release_at=.58+.075*bundle_mass+.085*(1.-smoothstep(170.,760.,mouse_cook.lift_speed))

var was_flying=false
var pasta_sim
var noodle_sweep=false
var noodle_base
var bed_mesh
var tube_index=PackedInt32Array()
var tube_color=PackedColorArray()
var tube_instance
var tube_points=PackedVector3Array()
const TUBE_N=57*47*6
var native_tubes=false
var stream_tubes=false
var tube_surface:ArrayMesh
var plated_paths=[]
func init_pasta_cache():
	for i in 57:plated_paths.append(plate_strand(i))
	native_tubes=ClassDB.class_exists("WokSoftRods") and ClassDB.class_has_method("WokSoftRods","build_tubes")
	bed_mesh=bake_bed()
	if not native_tubes:return
	tube_points.resize(57*24+1+2*TUBE_N)
	stream_tubes=ClassDB.class_has_method("WokSoftRods","upload_tubes") and DisplayServer.get_name()!="headless"
	for i in 57:
		var shade=Visuals.strand_color(i)
		for j in 47*6:tube_color.append(shade)
		for k in 46:
			for j in 6:
				var a=(i*47+k)*6+j
				var b=(i*47+k)*6+(j+1)%6
				for idx in [a,a+6,b,b,a+6,b+6]:tube_index.append(idx)
func make_bed():
	noodle_base=mesh_at(bed_mesh,food)
	noodle_base.material_override=strand_mat
func bake_bed(underlay=true):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for j in (114 if underlay else 57):
		var pts=plate_strand(j+57 if underlay else j)
		var h=.14+.47*fmod(.67+j*.75488,1.)
		if underlay:
			for i in pts.size():pts[i].y=.113+maxf(.0,pts[i].y-.109)*h
		var prev=Vector3.UP
		for i in 47:
			var at=i/2
			var here=pts[at]
			if i%2:here=here.cubic_interpolate(pts[at+1],pts[maxi(0,at-1)],pts[mini(23,at+2)],.5)
			var dir=(pts[mini(23,at+1)]-pts[maxi(0,at-1)]).normalized()
			prev=prev.slide(dir).normalized()
			for k in 7:
				var normal=prev.rotated(dir,k*TAU/7.)
				st.set_normal(normal)
				st.set_color(Color("b78159").lerp(Color("ffda9e"),h+.17*sin(j)) if underlay else Visuals.strand_color(j))
				st.set_uv(Vector2(fmod((j+int(underlay)*57)*.618034+.318,1.),i/46.))
				st.add_vertex(here+normal*(.038 if underlay else Visuals.RADIUS))
				if i:
					var x=count-k+(k+1)%7
					for idx in [count-7,count,x-7,x-7,count,x]:st.add_index(idx)
				count+=1
	return st.commit()
func draw_noodles(dt):
	if phase=="plate":
		if not is_instance_valid(noodle_base):make_bed()
		var pct=smoothstep(.34,1.05,clock-served_at)
		noodle_base.scale=Vector3.ONE*maxf(.001,pct)
		noodle_base.position.z=1.3*sin(PI*pct)

	if ClassDB.class_exists("WokSoftRods") and elapsed_item(MAIN)>.28 and strands.size()==57 and strands[0].pts.size()==24:
		step_rods(dt)
	else:legacy_rods(dt)
	if not unattended or not burners.closeup:render_rods()

# Keep the previous completed strand packet available for the current draw.
# Only the packed data crosses threads, never nodes, meshes or stroke input.
var rod_task=-1
var solved_rods:PackedVector3Array
func solve_rods(packet):
	solved_rods=ClassDB.class_call_static("WokSoftRods","advance",packet)

func join_rods():
	if rod_task<0:return
	WorkerThreadPool.wait_for_task_completion(rod_task)
	rod_task=-1
	soft_state=solved_rods
	solved_rods=PackedVector3Array()

func step_rods(dt):
	join_rods()
	var origin=pan.transform.affine_inverse()*tool
	var basis=pan.basis.inverse()*spoon.basis*Basis(Vector3.BACK,.22)*Basis(Vector3.RIGHT,.42)
	var start=soft_state.is_empty()
	if start:
		soft_state.resize(2748+6)
		for i in 57:
			for k in 24:soft_state[12+i*24+k]=strands[i].pts[k]
		soft_state[2]=origin
		was_flying=false
	var flying=launch_t>.116
	var impulse=4.35+power*4.4 if flying and not was_flying else 0.
	was_flying=flying
	soft_state[0]=Vector3(dt,impulse,float(start))
	soft_state[1]=soft_state[2]
	soft_state[2]=origin
	soft_state[3]=basis.x
	soft_state[4]=basis.y
	soft_state[5]=basis.z
	var picking=mouse_cook.scoop>0. and active<0 and launch_t<0 and phase=="cook"
	if not picking or scoop_age<.18:
		bundle_count=0
		bundle_mass=0.
		soft_state[8]=Vector3.ZERO
		soft_state[10]=Vector3.ZERO
		soft_state[11]=Vector3.ZERO
	if picking and scoop_age>=.18 and soft_state[11].z==0.:
		catch_noodles(origin)
		soft_state[11].z=2.
		remaining_load=1.
		for k in 6:soft_state[2748+k]=Vector3.ZERO
	blade_angle=rad_to_deg(asin(clampf(-basis.z.y,-1.,1.)))
	soft_state[11].x=float(picking)
	soft_state[11].y=release_at
	soft_state[6]=Vector3(float(active<0 and launch_t<0 and noodle_sweep),0,scoop_age if picking else 0.)
	if phase=="cook":
		rod_task=WorkerThreadPool.add_task(solve_rods.bind(soft_state),true,"Wok strand integration")
	if picking and bundle_count:
		remaining_load=0.
		for k in bundle_count:remaining_load+=(1.-smoothstep(.68,1.,soft_state[2748+k].x))/bundle_count
	pasta_sim.load_ratio=lerpf(pasta_sim.load_ratio,clampf(soft_state[7].x/12.,0.,1.),1.-exp(-dt*15.))
	for i in 57:
		var pts=soft_state.slice(12+i*24,36+i*24)
		if phase=="plate":
			var pct=smoothstep(.22,1.08,clock-served_at)
			for k in 24:
				pts[k]=pts[k].lerp(strands[i].plated[k],pct)
				pts[k].z+=1.3*sin(PI*pct)
		strands[i].pts=pts

func legacy_rods(dt):
	var spoon=pan.transform.affine_inverse()*tool
	var sweep=Vector2(spoon_v.x,spoon_v.z).limit_length(8.)*dt
	var stirring=phase=="cook" and active<0 and launch_t<0 and noodle_sweep and spoon.y<1.12
	var flying=phase=="cook" and launch_t>.116
	var can_lift=phase=="cook" and active<0 and launch_t<0 and (held(KEY_I)>0 or mouse_cook.scoop>0.) and elapsed_item(MAIN)>.36
	# Blender ladle rotation XYZ (.42, -.22, 0) mapped from Z-up.
	pasta_sim.bowl=pan.basis.inverse()*self.spoon.basis*Basis(Vector3.BACK,.22)*Basis(Vector3.RIGHT,.42)
	pasta_sim.lift(strands,spoon,can_lift,ladle_roll,spoon_v.length(),dt)
	var spread=.63+.37*smoothstep(.0,.58,elapsed_item(MAIN))
	for strand in strands:
		var c=chunks[strand.chunk]
		var im=strand.mesh
		var pts=strand.pts
		var pin=pasta_sim.pins.get(im)
		if pin!=null:strand.hook=1.
		var flow=strand.flow
		var turn=dt*strand.twist*(.55+power) if flying else 0.
		for k in 24:
			var v=flow[k]
			var p=Vector2(v.x,v.z)
			if stirring:
				var delta=p-Vector2(spoon.x,spoon.z)
				var influence=1.-smoothstep(.12,.87,delta.length())
				p+=(sweep*.43+delta.orthogonal()*sweep.x*.64)*influence
			elif flying:
				p=p.rotated(turn*(1.+.32*sin(k*.24)))
			p=p.limit_length(1.63)
			flow[k]=Vector3(p.x,v.y,p.y)
		# Preserve arc lengths in the pan after the spoon passes.
		if stirring or flying:
			for pass_id in 3:
				for q in 23:
					var k=q if pass_id%2==0 else 22-q
					var d=flow[k+1]-flow[k]
					d.y=0.
					var rest=strand.offsets[k+1]-strand.offsets[k]
					rest.y=0.
					var correction=d.normalized()*(d.length()-rest.length())*.48
					flow[k]+=correction
					flow[k+1]-=correction
			strand.flow=flow
		var motion=c.pos-c.home
		for k in 24:
			var v=flow[k]
			var r=Vector2(v.x,v.z).length()
			var dest=Vector3(v.x*spread,.77-.126*r*r+v.y,v.z*spread)
			dest+=motion*Vector3(.58,1.,.58)
			if phase!="plate":dest.y=maxf(dest.y,ball(dest.x,dest.z)+.058)

			if phase=="plate":
				var settle=smoothstep(.32,1.12,clock-served_at)
				dest=dest.lerp(strand.plated[k],settle)
			var u=clampf((elapsed_item(MAIN)+.24-.14*absf(strand.twist)-.008*k)/.33,0.,1.)
			if u<1.:
				var source=vessels[MAIN].transform*discharge[MAIN]
				dest=(food.transform.affine_inverse()*source+strand.offsets[k]*.32).lerp(dest,u)
				dest.y+=.48*sin(PI*u)
			if pin!=null:
				dest=pasta_sim.drape(pin,k,spoon,dest,ladle_roll)
			if pts.size()<=k:pts.append(dest)
			elif strand.hook>0 and phase=="cook" and not flying:
				# Free fall, retaining the shape of the trailing ends.
				var old=pts[k]
				var drop_speed=22.*(.38-strand.hook*.38)
				pts[k]=old.lerp(dest,1.-exp(-dt*6.))
				pts[k].y=maxf(dest.y,old.y-(drop_speed+11.*dt)*dt)
			else:
				var response=33.-k*.53 if pin==null else 38.-minf(28.,absf(k-pin.at)*2.3)
				pts[k]=pts[k].lerp(dest,1.-exp(-dt*response))
		if pin==null:strand.hook=maxf(0.,strand.hook-dt/.38)
		var pivot=pin.at if pin!=null else 11
		for side in [-1,1]:
			for i in range(pivot+side,-1 if side<0 else 24,side):
				var last=pts[i-side]
				pts[i]=last+(pts[i]-last).limit_length(.171)
		strand.pts=pts
	if phase=="cook" and elapsed_item(MAIN)>.28:pasta_sim.separate(strands)
func render_rods():
	if not native_tubes:
		draw_immediate_rods()
		return
	if not is_instance_valid(tube_instance):
		if not tube_surface:tube_surface=ArrayMesh.new()
		tube_instance=mesh_at(tube_surface,food)
		tube_instance.material_override=strand_mat
		tube_instance.custom_aabb=AABB(Vector3(-4,-2,-4),Vector3(9,12,9))
	var i=0
	var on_plate=phase=="plate"
	for strand in strands:
		var pts:PackedVector3Array=strand.pts
		var pinned=pasta_sim.pins.has(strand.mesh)
		for k in 24:
			if pinned:pts[k]=pasta_sim.support(pts[k],pan.transform.affine_inverse()*tool)
			var point=pts[k]
			point.y=maxf(point.y,.135 if on_plate else ball(point.x,point.z)+.056)
			pts[k]=point
			tube_points[i]=point
			i+=1
		strand.pts=pts
	tube_points[i]=Vector3(float(not soft_state.is_empty() and phase=="cook"),0,0)
	# Only the 12-byte positions and 8-byte normal/tangent pairs change.
	# Preserve indices, colors, material and buffer allocation across dishes.
	if stream_tubes and tube_surface.get_surface_count():
		var packet:PackedVector3Array=ClassDB.class_call_static("WokSoftRods","upload_tubes",tube_points)
		var offset=(i+1)*12
		tube_surface.surface_update_vertex_region(0,0,packet.to_byte_array().slice(offset,offset+20*TUBE_N))
		return
	var data:PackedVector3Array=ClassDB.class_call_static("WokSoftRods","build_tubes",tube_points)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=data.slice(i+1,i+1+TUBE_N)
	arrays[Mesh.ARRAY_NORMAL]=data.slice(i+1+TUBE_N)
	arrays[Mesh.ARRAY_COLOR]=tube_color
	arrays[Mesh.ARRAY_INDEX]=tube_index
	if tube_surface.get_surface_count():tube_surface.clear_surfaces()
	tube_surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	if stream_tubes:
		var fmt=tube_surface.surface_get_format(0)
		stream_tubes=RenderingServer.mesh_surface_get_format_vertex_stride(fmt,TUBE_N)==12 and RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt,TUBE_N)==8
func draw_immediate_rods():
	for strand in strands:
		var pts=strand.pts
		var im=strand.mesh
		for i in 24:
			if pasta_sim.pins.has(im):pts[i]=pasta_sim.support(pts[i],pan.transform.affine_inverse()*tool)
			var floor_y=.135 if phase=="plate" else ball(pts[i].x,pts[i].z)+.056
			pts[i].y=maxf(floor_y,pts[i].y)
		strand.pts=pts
		im.clear_surfaces()
		var prev=[]
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		im.surface_set_color(strand.shade)
		var display_pts=PackedVector3Array()
		for q in 23:
			display_pts.append(pts[q])
			var mid=pts[q].lerp(pts[q+1],.5)
			var curve=pts[q].cubic_interpolate(pts[q+1],pts[maxi(0,q-1)],pts[mini(23,q+2)],.5)
			display_pts.append(mid+(curve-mid).limit_length(.0024) if not soft_state.is_empty() and phase=="cook" else curve)
		display_pts.append(pts[23])
		for i in display_pts.size():
			var dir=(display_pts[mini(display_pts.size()-1,i+1)]-display_pts[maxi(i-1,0)]).normalized()
			var side=dir.cross(Vector3.UP).normalized() if prev.is_empty() else dir.cross(prev[0].cross(dir)).normalized()
			if side.length_squared()<.1:side=Vector3.RIGHT
			var normals=[]
			
			for j in 7:
				var n=side.rotated(dir,j*TAU/6.)
				normals.append(n)
				if i>0:
					im.surface_set_normal(prev[j])
					im.surface_add_vertex(display_pts[i-1]+prev[j]*Visuals.RADIUS)
					im.surface_set_normal(n)
					im.surface_add_vertex(display_pts[i]+n*Visuals.RADIUS)
			
			prev=normals
		im.surface_end()
# Only the main camera is covered. The street and the mentor use their own worlds.
var kitchen_layers=-1
# Neighbouring pans still run ingredient heat, contact, moisture, charring and
# native particle/strand integration. Only the focused pan ticks service.
func simmer_tick(dt):
	clock+=dt
	timeout-=dt
	if phase=="prep":
		adjust_heat(dt)
		flame.emitting=false
		vapor.emitting=false
		fire.light_energy=0.
		return
	if phase!="cook":return
	join_rods()
	if rice:rice.join_transfer()
	unattended=true
	var steps=clampi(ceili(dt*120),1,24)
	for i in steps:physics(dt/steps)
	update_prep()
	update_load(dt)
	if noodles and elapsed_item(MAIN)>-.245:draw_noodles(dt)
	finish_appearance()
	update_flame()
	unattended=false

func _process(dt):
	burners.before_frame()
	burners.active().run_frame(dt)
func run_frame(dt):
	update_shift(dt)
	if self!=burners.active():return
	var cooking=service.screen=="" and service.mode=="order" and not after_hours() and not service.mentor.watching() and not service.mentor.observing
	burners.backdrop.display(cooking)
	if dining.table:dining.table.visible=not cooking or phase=="plate"
	if cooking and seasoning.demo_style<0:service.line.pictures.prepare(service.line)
	if cooking and burners.multiple():burners.compose(self)
	if not sandbox:
		var covered=service.screen in ["home","load"] or service.mentor.watching() or after_hours() or service.mentor.observing
		var layers=0 if covered else kitchen_layers
		if cam.cull_mask!=layers:cam.cull_mask=layers
func update_shift(dt):
	if counter.tick(minf(dt,.2)):
		$HUD/Panel.queue_redraw()
		return
	if service.mentor.running:
		var was_playing=service.mentor.watching()
		service.mentor.tick(minf(dt,.2))
		if was_playing or service.mentor.watching():
			if service.line.street:service.line.street.prepare_walk()
			$HUD/Panel.queue_redraw()
			return
	if paths.size()<57 and chunks.size()==19:
		var idx=paths.size()/3
		prepare_paths(idx,chunks[idx].home)
	if service.screen in ["home","load"]:
		service.home.tick(service,minf(dt,.1))
		audio.fry.volume_db=-80.
		$HUD/Panel.queue_redraw()
		return
	if after_hours():
		service.line.shop_view.tick(minf(dt,.1))
		$HUD/Panel.queue_redraw()
		return
	dt=minf(dt,.2)
	if burners.multiple():burners.simmer(dt)
	join_rods()
	if rice:rice.join_transfer()
	clock+=dt
	mouse_cook.tick(dt)
	seasoning.tick(dt)
	timeout-=dt
	var steps=clampi(ceili(dt*120),1,24)
	for i in steps:physics(dt/steps)
	if review_grip:grip_test=move_toward(grip_test,1. if phase=="prep" and held(KEY_F8) else 0.,dt*3.)
	update_prep()
	if review_grip:animate_hands(dt)
	service.tick(dt)
	if after_hours():
		audio.fry.volume_db=-80.
		flame.emitting=false
		vapor.emitting=false
		keys.clear()
		mouse_cook.reset()
		$HUD/Panel.queue_redraw()
		return
	update_load(dt)
	if noodles and elapsed_item(MAIN)>-.245:draw_noodles(dt)
	finish_appearance()
	var u=smoothstep(.61,1.57,clock-served_at) if phase=="plate" else 0.
	if physical_plate():u=smoothstep(1.28,2.58,clock-served_at)
	dining.update(u)
	dining.supper.update(self)
	flame.visible=u<.18
	vapor.visible=u<.65
	if not burners.arranged or phase=="plate":frame_dish(u,dt)
	update_flame()
	contact_feedback(dt)
	if mouse_cook.quiet>.15 and mouse_cook.scoop<=0.:blade_direction=0.
	audio.fry.volume_db=-17.+(4 if hot else 0)+blade_load*3. if phase=="cook" and has_food() else -80.
	$HUD/Panel.queue_redraw()

func finish_appearance():
	var brown=Visuals.scorch(char_level,progress)
	var dose=seasoning.doses.get(SOY,.55) if SOY in entered else 0.
	var age_soy=elapsed_item(SOY) if SOY in entered else 0.
	grain_mat.albedo_color=Visuals.staple_color(false,progress,brown,EGG1 in entered,chef.coated,dose,age_soy)
	strand_mat.albedo_color=Visuals.staple_color(true,progress,brown,EGG1 in entered,chef.coated,dose,age_soy)
	for pair in colors:
		var id=pair[2]
		var item=Visuals.ingredient(self,id)
		var f=clampf(chef.fraction(item),0.,1.)
		var toast=Visuals.toast_level(brown,chef.texture(item))
		if id==1 and service.line.career.menu_ids[1]==1:
			prawn_finish.set_shader_parameter("cooked",f)
			prawn_finish.set_shader_parameter("toast",toast)
		pair[0].albedo_color=Visuals.side_color(-1 if pair[0].vertex_color_use_as_albedo else id,pair[1],f,toast)

func frame_dish(u,dt):
	var framing=2.53 if service.screen=="" else .8
	var reveal=smoothstep(.95,6.2,clock-served_at) if u>0. else 0.
	var offset=lerpf(-.61,.39,reveal)
	var close=Vector3(offset,3.61-.42*reveal,4.92-.27*reveal)
	if service.mode=="order":close+=Vector3(0,-.18,.74)
	cam.position=Vector3(framing,9.35,11.53).lerp(close,u)
	cam.position=cam.position.lerp(Vector3(-2.83,3.3,3.88),grip_test)
	var target=Vector3(framing*(1.-u),lerpf(.75,.54 if noodles else .42,u),0).lerp(Vector3(-3.,1.12,.18),grip_test)
	if service.mode=="order":target.y+=.21*u
	if physical_plate():
		var follow=smoothstep(.04,.64,clock-served_at)*(1.-u)
		# Keep the moving blade below the customers' order bubbles.
		cam.position+=Vector3(-2.15,1.5,1.)*follow
		target+=Vector3(-2.15,1.45,0)*follow
	var egg_view=active in [EGG1,EGG2] and phase=="cook"
	var magnify=0.
	if egg_view:
		magnify=smoothstep(.16,.9,motion)*(1.-smoothstep(2.15,2.88,motion))
		if active==EGG1 and EGG2 in jobs and motion>2.:magnify=1.
		if active==EGG2 and motion<1.:magnify=1.
	close_cam=lerpf(close_cam,magnify*(1. if zoom_egg else .235),1.-exp(-dt*9.))
	if egg_view:
		var focus=vessels[active].position
		focus.y=lerpf(1.08,1.99,smoothstep(.64,1.45,motion))
		camera_follow=camera_follow.lerp(focus,1.-exp(-dt*11.))
	cam.position=cam.position.lerp(camera_follow+Vector3(-1.39,1.69,5.42),close_cam)
	cam.look_at(to_global(target.lerp(camera_follow,close_cam)))

func update_flame():
	var flash=maxf(0.,1.-(clock-chef.splash)/.48)*(.6+chef.burst*.18)
	fire.light_energy=([.15,.26,.42,.76,1.1][level()]+flash*2.7) if phase=="cook" else 0.
	flame.emitting=phase=="cook" and not keep_warm
	flame.position.y=-.18
	flame.speed_scale=.55+.27*level()
	flame.scale.y=.57+.22*level()+flash*1.9+(.22 if auxiliary_heat() else 0.)
	vapor.position=Vector3(0,.94,0)
	vapor.scale=Vector3.ONE*(.34 if MAIN not in entered else 1.)
	vapor.emitting=has_food()

const PAPER="fff1d0"
const INK="311e28"
const GOLD="ffce65"
const JADE="76ebbb"
var panels={}
func box(x,y,w,h,col,r=17):
	var key=(Color(col).to_rgba32()<<8)+int(r)
	var b=panels.get(key)
	if b==null:
		b=StyleBoxFlat.new()
		b.bg_color=Color(col)
		if col in ["502335ec","24182af5","241829f5","381f2aee","261927f0","261927ef","261927ed","201521e6","24182aea","281928ed","392331ed","251726f5","231621ee","291a29ed"]:
			b.bg_color=Color("0a2232f4")
			b.set_border_width_all(1)
			b.border_color=Color("deaa67bf")
		b.set_corner_radius_all(r)
		if panels.size()<192:panels[key]=b
	$HUD/Panel.draw_style_box(b,Rect2(x,y,w,h))
func t(x,y,w,txt,size=18,color=PAPER):
	$HUD/Panel.draw_string(font,Vector2(x,y),txt,HORIZONTAL_ALIGNMENT_CENTER,w,size,Color(color))
func gold_fx():
	var u=(clock-flare_at)/.64
	if phase!="cook":return
	var flash=(clock-chef.splash)/.78
	if flash>=0 and flash<1:
		var p=project(pan.position+Vector3.UP*.87)
		var glow=Color("ffb445")
		glow.a=1.-flash
		for j in 12+chef.burst*4:
			var angle=j*2.4
			var at=p+Vector2(172.*cos(angle),68.*sin(angle)-flash*(100.+64.*sin(j*6.)))
			$HUD/Panel.draw_line(at,at+Vector2(3.*cos(j),-8.),glow,3.,true)
		box(212,216,210,38,"32192bea",19)
		t(212,242,210,("金心" if bullseye else "高抛")+"  × %d   锅气 %d"%[service.run,aroma],19,GOLD)
	if u<0 or u>=1:return
	var ui=$HUD/Panel
	var center=project(pan.position+Vector3.UP*.87)
	var col=Color(1.,.73,.18,1.-u)
	ui.draw_arc(center,72+145*sqrt(u),0,TAU,80,Color(1.,.8,.3,(1.-u)*.43),6.*(1.-u),true)
	for j in 36:
		var d=Vector2.RIGHT.rotated(j*2.4)
		var p=center+d*(68.+(132.+67.*sin(j*7.))*sqrt(u))+Vector2.DOWN*(u*u*85.-u*81.)
		ui.draw_line(p,p+d*(24.-21.*u),col,3.,true)
		ui.draw_circle(p,3.*(1.-u),Color(1,1,.76,1.-u))
# Rasterizing several sizes of Chinese glyphs on the first order can block a
# high-DPI frame. Populate the real canvas font atlas gradually under the film.
const SIDE_GLYPHS="胡萝卜香菇甜椒洋葱西兰花木耳番茄鸡丁叉烧培根鱿鱼蟹柳豆干腰果虾仁牛肉腊肠玉米豌"
const FIRST_GLYPHS=[
	[14,"鸡蛋葱花盐酱油米饭面条青菜豆芽第天·轻松营业房租¥0123456789~%.s陈师傅单金心元家常咸淡适中你掌勺"],
	[15,"已送离开余额¥.火力档→0123456789°C家常·咸淡适中每单必备/熟度区间按实际入锅算Q盐E酱油H帮忙掌勺鸡蛋炒饭面"],
	[16,"Esc菜单Lv.·连0123456789秒陈师傅最右边归你，其他的我来。按T看示范"],
	[17,"按住Z倒油，绿区松开·X蛋C葱F饭G面拖配菜入锅"],
	[19,"退格键撤回Enter出锅最右边·你掌勺鸡蛋炒饭面家常"],
	[13,"XCQEFGZT学这单Y看师傅"],[12,"XFQEC1234放学的小满"],[33,"0123456789:"],[22,"0123456789.秒°C"],
	[14,SIDE_GLYPHS],[15,SIDE_GLYPHS],[19,SIDE_GLYPHS],
	[14,"入锅灶等客人点餐下滑翻炒完成度预计先把主食和配菜熟"],
	[15,"豆芽陈师傅正在手法达标留意候可空格蓄下次颠"],
	[17,"熟度看瞬间Q盐/E酱油到滚轮调火顺着底摊再翻起空格蓄力金色中心+气可下一颠完美！过久仍能"],
	[19,"熟度%水分气焦化金心0123456789×"],[16,"号连单×小费+元锅气焦化%"],
	[18,"鸡蛋炒饭面青菜豆芽退格键回锅品质×0123456789."],[20,"空格送给1234号"],[24,"未熟家常招牌绝品欠佳焦糊0123456789分"],
	[17,"这单还缺盐、酱油葱花退格回锅或按完成度交餐冲刺97分"],
	[18,SIDE_GLYPHS],[17,SIDE_GLYPHS],
	# The serving UI appears in two waves, on plating and 0.85 s later.
	[14,"完成度预计元0123456789.¥%师傅负责本锅触发已掌握需匹配分今日练"],
	[16,"完成度预计元0123456789.¥%号连单小费+×"],[19,"+鸡蛋炒饭面青菜豆芽已交餐"],
	[15,"传承进度本锅技法交餐后记入图鉴"],[17,"宗师火候点击最右边的顾客或按Enter交餐1234/按住鼠标左右拖动，调整落盘位置"],
	[14,"先把主食和配菜炒熟油太少多绿区松开Z焦化偏高早点翻底熟度尽量贴近%别忘撒盐和淋酱油，旺火锅气冲到"],
	[14,"下料前滑匀收汁时水分颠锅路线试次金心纯铲看看图鉴叠加更多技法兼顾嫩度调味时机保持火候挑战另一种口味"],
	[17,"黄金包裹粒分明锅铲大师凌空飞舞左右开弓肉嫩菜脆恰到好处边酱香葱扑鼻百味归一银丝不粘炉火纯青"]]
var glyph_run=0
var glyph_at=0
var glyph_delay=6
func prime_hud():
	if glyph_delay>0:
		glyph_delay-=1
		return
	var part=FIRST_GLYPHS[glyph_run]
	$HUD/Panel.draw_string(font,Vector2(0,-96),part[1].substr(glyph_at,6),HORIZONTAL_ALIGNMENT_LEFT,-1,part[0])
	glyph_at+=6
	if glyph_at>=part[1].length():
		glyph_run+=1
		glyph_at=0
func hud():
	if burners.active()!=self or is_queued_for_deletion():return
	if glyph_run<FIRST_GLYPHS.size() and (phase=="prep" or phase=="cook" or service.screen=="home" or service.mentor.watching()):prime_hud()
	if service.screen in ["home","load"]:
		service.draw_menu()
		return
	if service.mentor.watching():
		service.mentor.draw()
		return
	if after_hours():
		service.line.summary()
		return
	draw_hud()
	mouse_cook.draw()
	seasoning.draw()
	service.mentor.draw()
	if burners.multiple():burners.draw()
	if service.mode=="order" and service.screen=="" and not service.mentor.observing:
		if not service.mentor.running and not service.line.house.owned().is_empty():mascot.at_stove(clock)
		burners.backdrop.close_up(service.line,$HUD/Panel)
		service.line.pictures.detail(service.line,$HUD/Panel)
	if counter.moving:counter.draw()
func draw_hud():
	gold_fx()
	if service.screen!="":
		service.draw_menu()
		return
	draw_sides()
	if service.mode!="free":service.draw_game();return
	var ui=$HUD/Panel
	if phase=="cook":service.meter()
	service.line.encore.draw_retry()
	if phase=="plate":
		if service.line.shop_view.practicing:
			box(20,14,277,69,INK,32)
			t(20,57,277,"Esc  回柜台",24)
		if service.line.encore.replay<0:
			var dish_name=plated_name()
			box(390,17,500,68,"281922ed",34)
			t(390,60,500,"趁热上桌   ·   "+flavor+dish_name,26,GOLD)
		box(32,639,196,55,"2d1a22ed",28)
		t(32,675,196,"R   重炒",20)
		var result=chef.evaluate()
		if service.line.encore.replay<0:
			box(373,91,534,49,"281922ed",20)
			t(373,123,534,"%s  %d 分    ·    %s"%[result.rank,result.score,result.why],18,JADE)
		for j in mini(6,result.tags.size()):
			box(34,178+j*46,188,38,"502335ec",18)
			t(34,204+j*46,188,chef.BOOK[result.tags[j]][0],19,GOLD)
		box(370,640,540,53,"2d1a22e8",27)
		t(370,675,540,"%.1f 秒    ·    锅气 %d    ·    焦化 %d%%    ·    颠锅 %d 次"%[elapsed,aroma,minf(100,char_level),impacts],19)
		box(1052,639,196,55,"c44023",28)
		t(1052,675,196,"空格   再来",20)
		return
	box(20,14,390,69,INK,32)
	mascot.show(Vector2(69,83),71.,mascot.Pose.PEEK,clock)
	t(109,57,193,"Esc  回柜台" if service.line.shop_view.practicing else "Esc  菜单",24)
	t(306,56,86,"炒面" if noodles else "炒饭",20,GOLD)
	box(1022,18,236,60,INK,29)
	t(1022,42,236,"%.1f 秒   ·   %d°C"%[elapsed,heat],18,GOLD)
	t(1022,66,236,fire_text(),16)
	if phase!="plate":
		box(344,97,592,43,"281c26d9",22)
		var hint=hint_prep()
		if phase=="cook":
			hint=hint_prep()
			if noodles and lift>.15:hint="左移倾铲快落   ·   右移放平慢落"
			if wind>.02:hint="松开空格颠锅"
			if timeout>0:hint=note
		if clock<service.until and service.msg!="":hint=service.msg
		var retry_hint=service.line.encore.retry_hint()
		if retry_hint!="" and wind<=.02:hint=retry_hint
		t(344,125,592,hint,19,JADE if progress>=85 else PAPER)
		box(254,555,772,51,"241926ed",25)
		t(259,588,762,"熟度 %d%%     水分 %d%%     焦化 %d%%     锅气 %d     颠锅 %d 次"%[progress,wet,minf(100,char_level),aroma,impacts],20,GOLD)
	else:
		box(336,555,608,51,INK,25)
		t(336,589,608,"趁热上桌  ·  %s%s    锅气 %d   焦化 %d%%"%[flavor,"炒面" if noodles else "炒饭",aroma,minf(100,char_level)],20,GOLD)
	box(0,620,1280,100,"231b25fa",0)
	draw_actions()
	var controls="拖料入锅    上滑挑面    左移快落    右移慢落    空格颠锅" if noodles else "拖入锅下料    长按换位    慢推快翻    空格颠锅"
	if not pending(OIL):controls="按住 Z 倒油，绿区松开    X 蛋    C 葱    F 饭    G 面"
	t(220,660,620,controls,18)
	t(220,691,620,"A / D 摇锅    I 挑面    K 压饭    滚轮调火    R 重来",17,JADE)
func draw_actions():
	for j in 2:
		var x=[16,1056][j]
		var label=["退格键  撤回","Enter 出锅"][j]
		var w=206 if j==1 else 189
		box(x,639,w,55,["284653","bb451e"][j])
		t(x,675,w,label,19)
func _exit_tree():
	join_rods()
	if rice:rice.join_transfer()
	if satellite:return
	for player in audio.values():
		player.stop()
		player.stream=null



# Preparation rail. Each prop stays on the counter until the fingers close.
const OIL=0
const EGG1=1
const EGG2=2
const SIDE=3
const SIDE_IDS=[SIDE,8,9,10,11,13,14]
func is_side(id):
	return SIDE_IDS.has(id)
func side_name(slot):
	var c=service.line.career
	return c.Market.NAMES[c.menu_ids[slot]]
func plated_name():
	var sides=[]
	for slot in SIDE_IDS.size():
		if SIDE_IDS[slot] in entered:sides.append(side_name(slot))
	var title="".join(sides) if sides.size()<3 else "什锦"
	if (EGG1 in entered or EGG2 in entered) and (not noodles or sides.is_empty()):title+="蛋"
	return title+("炒面" if noodles else "炒饭")
func label_for(id):
	return side_name(SIDE_IDS.find(id)) if is_side(id) else LABELS[id]
func handle_end(id):
	return grip_offset(id).x+(.21 if is_side(id) else (.18 if id in [MAIN,OTHER] else .28))
func station_id(k):
	if k in [8,9] and noodles!=(k==9):return OTHER
	return pantry.vessel(k)
func project(at):
	return cam.unproject_position(to_global(at))
func station_label(k):
	var at=storage[station_id(k)].origin
	if k==11:at=(storage[EGG1].origin+storage[EGG2].origin)*.5
	if burners.arranged:return project(at)+Vector2(0,36)
	return project(at)+Vector2(0,39 if k in [8,9] else (32 if k in [11,2,0] else 37))
func draw_sides():
	if phase=="plate" or (not burners.arranged and (close_cam>.035 or grip_test>.01)):return
	for k in counter.available():
		if not service.line.career.usable(k):continue
		var id=station_id(k)
		if counter.moving and k in [counter.candidate,counter.destination]:continue
		var p=station_label(k)
		var on=mouse_cook.dragging==k or (mouse_cook.hover==k and mouse_cook.dragging<0)
		var caption=pantry.item_name(k)
		var color="392331ed"
		if is_side(id) and id in entered:
			var pct=clampi(int(100.*chef.fraction(id)),0,100)
			caption+=(" 熟" if pct==100 else " %d%%"%pct)
			color="146557" if pct==100 else "873928"
			if chef.texture(id)<.8:
				caption=pantry.item_name(k)+" 过火"
				color="a42f22"
		elif k==11 and EGG1 in entered:
			var egg_id=EGG2 if EGG2 in entered else EGG1
			caption="蛋 "+("熟" if chef.fraction(egg_id)>=1 else "%d%%"%int(chef.fraction(egg_id)*100))
			color="116451" if chef.fraction(egg_id)>=1 else "873928"
		elif pending(id):color="116451"
		if id not in entered and (id in jobs or active==id):
			caption+=(" · "+str(jobs.find(id)+1) if id in jobs else " 入锅")
			color="a45829"
		var hot=pantry.KEY_LABELS.get(k,"")
		var badge=22 if hot!="" else 0
		if k==10 and OIL in entered:
			caption=["少油","适量","多油"][seasoning.oil_level()+1]
			if seasoning.oil_level()!=0:color="873928"
		var w=clampi(caption.length()*14+15+badge,46,102)
		box(p.x-w*.5,p.y-11,w,22,GOLD if on else color,11)
		if badge:
			box(p.x-w*.5+3,p.y-9,19,18,INK if on else GOLD,7)
			t(p.x-w*.5+3,p.y+5,19,hot,13,GOLD if on else INK)
		t(p.x-w*.5+badge,p.y+5,w-badge,caption,14,INK if on else PAPER)
const OTHER=12
const MAIN=4
const SALT=5
const SOY=6
const ONION=7
const LABELS=["倒油","磕蛋","第二颗蛋","配菜","主食","撒盐","淋酱油","撒葱花"]
const REST_TOOL=Vector3(1.04,1.02,1.12)
const SHAFT_YAW=-.72
const SHAFT_TILT=.33
const SPOON_GRIP=Vector3(2.47,.29,0)
var station
var vessels=[]
var storage=[]
var discharge=[]
var wet_eggs=[]
var broken=[0.,0.]
var egg_rng=RandomNumberGenerator.new()
var egg_start=0
func break_egg(index,amount):
	if index+1 not in entered:return
	broken[index]=minf(1.,broken[index]+amount)
func fraction(id,j):
	var threshold=fmod(.618034*j,.82)
	return smoothstep(threshold,threshold+.18,broken[id-1])

var shell=[]
var oil_film=[]
var jets=[]
var specks=[]
var rack=Transform3D(Basis(Vector3.UP,-.08),Vector3(-.73,.28,3.07))
var jobs=[]
var active=-1
var motion=0.
var opened=0.
var start_tool
var entered={}
var age={}
var heating=0.
var slick=0.
var slid=0
var last_dir=0
var sear=false
var queued_wind=0.
var tossed_pending=false
var flavor=""
var trays=[]
func piece(parent,mesh,at,color):
	var n=mesh_at(mesh,parent)
	n.position=at
	n.material_override=mat(color)
	return n
var discs={}
func disc(parent,at,r,h,col,top=-1.):
	var key=Vector3(r,h,top)
	var mesh=discs.get(key)
	if not mesh:
		mesh=CylinderMesh.new()
		mesh.top_radius=top if top>=0 else r
		mesh.bottom_radius=r
		mesh.height=h
		mesh.radial_segments=32
		discs[key]=mesh
	return piece(parent,mesh,at,col)
var unit_ball:SphereMesh
func orb(parent,at,sz,col):
	if not unit_ball:
		unit_ball=SphereMesh.new()
		unit_ball.height=2.
		unit_ball.radius=1.
		unit_ball.radial_segments=20
		unit_ball.rings=10
	var o=piece(parent,unit_ball,at,col)
	o.scale=sz
	return o
func beam(parent,a,b,width,col):
	var n=disc(parent,(a+b)*.5,width,a.distance_to(b),col)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n
func slab(at,sz,col):
	var m=BoxMesh.new()
	m.size=sz
	return Atelier.paint_node(piece(station,m,at,col),Atelier.BRASS if col=="f7be65" else Atelier.BOARD)
const SHELF_RISE=.475
const SHELF_DEPTH=1.19
const FRONT_Z=.96
func shelf_slot(x,height,tier):
	# Keep the back rows within reach and compensate for perspective.
	return Vector3(2.53+(x-2.53)*(1.-.048*tier),height+SHELF_RISE*tier,FRONT_Z-SHELF_DEPTH*tier)
# A full bowl moves as one prop until contact. Keep every piece and transform.
func bowl_batch(parent,src,count):
	var inst=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=src
	mm.instance_count=count
	inst.multimesh=mm
	parent.add_child(inst)
	return mm
var previous_slots=[]
var station_menu=[]
var side_batches={}
func build_station():
	jobs.clear()
	entered.clear()
	age.clear()
	heating=0.
	slick=0.
	slid=0
	last_dir=0
	sear=false
	flavor=""
	active=-1
	peel=0.
	opened=0.
	motion=0.
	tossed_pending=false
	if review_grip:hands[1][2].visible=true
	var locations=counter.places()
	if noodles:
		var temp=locations[MAIN]
		locations[MAIN]=locations[OTHER]
		locations[OTHER]=temp
	if is_instance_valid(station) and locations==previous_slots and storage[OTHER].origin==locations[MAIN]:swap_bowls()
	# Same counter, new order. Restore the moved props and shells in place.
	if is_instance_valid(station) and locations==previous_slots and storage[MAIN].origin==locations[MAIN]:
		# The bowl transforms and instance counts belong to the slots. A new
		# menu only changes the food mesh in the affected bowls.
		var menu=service.line.career.menu_ids
		if menu!=station_menu:
			for id in side_batches:
				if menu[id]!=station_menu[id]:
					side_batches[id].mesh=Visuals.mesh(self,Visuals.SIDE_MODELS[id])
			station_menu=menu.duplicate()
		station.transform=Transform3D.IDENTITY
		station.visible=true
		for i in vessels.size():
			vessels[i].transform=storage[i]
			vessels[i].visible=true
			if is_side(i):vessels[i].visible=service.line.career.usable(service.line.career.SLOTS[SIDE_IDS.find(i)]) and (i<13 or i-1 in counter.available())
			trays[i].scale=Vector3.ONE
		for halves in shell:
			for i in 2:
				halves[i].position=Vector3.ZERO
				halves[i].rotation=Vector3(0,0,(2*i-1)*PI*.5)
		for group in [wet_eggs,oil_film,jets,specks]:
			for item in group:item.visible=false
		egg_drip.visible=false
		return
	previous_slots=locations
	station_menu=service.line.career.menu_ids.duplicate()
	side_batches.clear()
	if is_instance_valid(station):
		station.visible=false
		station.queue_free()
	station=Node3D.new()
	add_child(station)
	for a in [vessels,storage,discharge,wet_eggs,shell,oil_film,jets,specks,jobs,trays]:a.clear()
	if not burners.arranged:
		for tier in 3:
			var z=FRONT_Z-SHELF_DEPTH*tier
			var y=SHELF_RISE*tier
			var w=6.46-.25*tier
			var x=3.02+w*.5
			slab(Vector3(x,y*.5-.48,z),Vector3(w-.04,.92+y,1.18),"472321")
			slab(Vector3(x,y-.066,z),Vector3(w,.16,1.19),"874129")
			slab(Vector3(x,y+.02,z+.55),Vector3(w,.02,.042),"f7be65")
		slab(Vector3(.59,-.4,3.07),Vector3(3.96,1.,.88),"422330")
		slab(Vector3(.59,.113,3.07),Vector3(3.96,.055,.88),"ae5d37")
		for x in [-.67,1.91]:
			disc(station,Vector3(x,.18,3.12),.3,.11,"1c4146")
			if x>1:disc(station,Vector3(x,.32,3.26),.18,.19,"bc773a")
	for i in locations.size():
		var holder=Node3D.new()
		station.add_child(holder)
		holder.position=locations[i]
		if is_side(i) and not service.line.career.usable(service.line.career.SLOTS[SIDE_IDS.find(i)]):holder.visible=false
		if i>=13 and i-1 not in counter.available():holder.visible=false
		vessels.append(holder)
		storage.append(holder.transform)
		var props=Node3D.new()
		holder.add_child(props)
		trays.append(props)
		var spout=Vector3.ZERO
		if i in [EGG1,EGG2]:
			if not burners.arranged:disc(station,locations[i]-Vector3.UP*.256,.26,.114,"233b46")
			var halves=[]
			for sign_value in [-1,1]:
				var half=eggshell(sign_value)
				var part=piece(holder,half,Vector3.ZERO,"f6c795")
				part.rotation.z=sign_value*PI*.5
				part.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
				halves.append(part)
			shell.append(halves)
			var raw=Node3D.new()
			station.add_child(raw)
			raw.visible=false
			orb(raw,Vector3.ZERO,Vector3(.58,.065,.47),"fff1bc")
			orb(raw,Vector3(0,.073,0),Vector3(.26,.158,.25),"ff960c")
			wet_eggs.append(raw)
		elif i in [OIL,SOY,SALT]:
			var h=.5 if i!=SALT else .35
			var tint=["ee9512","fff1d4","62221b"][[OIL,SALT,SOY].find(i)]
			disc(holder,Vector3(0,-.065,0),.321,h*1.5,tint,.3)
			disc(holder,Vector3(0,h*.73,0),.303,.21,tint,.133)
			disc(holder,Vector3(0,.006,0),.328,.29,"fff0ce" if i==OIL else ("13665e" if i==SALT else "92292a"))
			disc(holder,Vector3(0,h*.73+.087,0),.181,.042,"f1b249")
			for k in [-1,1]:disc(holder,Vector3(0,.14*k,0),.33,.022,"d36322")
			orb(holder,Vector3(0,.01,.334),Vector3(.112,.116,.024),"f1b249")
			orb(holder,Vector3(0,.01,.352),Vector3(.087,.091,.018),tint)
			disc(holder,Vector3(0,h*.73+.13,0),.148,.11,"2d3131")
			spout=Vector3(-.143,h*.73+.315,.157)
			beam(holder,Vector3(0,h*.73+.16,0),spout,.071,"c88437")
			beam(holder,Vector3(.18,.19,0),Vector3(.48,0,0),.09,"622f22")
		else:
			var rad=.446 if is_side(i) else (.604 if i in [MAIN,OTHER] else .274)
			var h=.51 if is_side(i) else (.3 if i in [MAIN,OTHER] else .18)
			var cup=model("dish",holder)
			cup.scale=Vector3(rad/2.2,h*2.,rad/2.2)
			cup.position.y=-.125 if is_side(i) else -.18
			disc(holder,Vector3(0,-.27,0),rad*.58,.14,"17404a")
			spout=Vector3(-.17,.14 if is_side(i) else 0.,rad*.94)
			if is_side(i):
				var id=SIDE_IDS.find(i)
				var count=[14,8,14,24,10,38,38][id]
				var batch=bowl_batch(props,Visuals.mesh(self,Visuals.SIDE_MODELS[id]),count)
				side_batches[id]=batch
				for j in count:
					var r=.25*sqrt(1.-float(j)/count)
					var a=j*2.4
					var at=Vector3(r*cos(a),.042+.16*(1.-r/.25)+.022*sin(j*4.),r*sin(a))
					var basis=Basis.from_euler(Vector3(.26*sin(a),a+.3,.21*cos(j)))
					var size=[.57,.58,.75,.68,.78,1.12,1.08][id]*(1.+.12*sin(j))
					batch.set_instance_transform(j,Transform3D(basis.scaled(Vector3.ONE*size),at))
			elif i in [MAIN,OTHER]:
				if (i==MAIN)==noodles:fill_main(props)
			else:
				var batch=bowl_batch(props,food_meshes.onion,21)
				for j in 21:
					var at=Vector3(.136*cos(j*2.4),-.066+.005*j,.136*sin(j*2.4))
					batch.set_instance_transform(j,Transform3D(Basis.IDENTITY,at))
		if i not in [EGG1,EGG2]:
			var end=handle_end(i)
			beam(holder,Vector3(.38 if is_side(i) else (.55 if i in [MAIN,OTHER] else .21),0,0),Vector3(end,0,0),.097 if is_side(i) else .122,"743b25")
			beam(holder,Vector3(end-.056,0,0),Vector3(end,0,0),.11 if is_side(i) else .14,"f1b249")
		Atelier.vessel(holder)
		discharge.append(spout)
	egg_drip=mesh_at(ImmediateMesh.new(),station)
	egg_drip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	egg_drip.material_override=mat("ffe4a1",.16)
	egg_drip.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	egg_drip.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	egg_drip.material_override.albedo_color=Color(1.,.81,.47,.63)
	for i in 16:
		var drop=disc(station,Vector3.ZERO,.04,1.,"ffbf25")
		drop.visible=false
		jets.append(drop)
	for i in 42:
		var dot=orb(station,Vector3.ZERO,Vector3.ONE*.027,"fffde2")
		dot.visible=false
		specks.append(dot)
	var sheet=ImmediateMesh.new()
	var pool=mesh_at(sheet,station)
	var glaze=mat("e49224",.14)
	glaze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glaze.cull_mode=BaseMaterial3D.CULL_DISABLED
	glaze.metallic=.29
	pool.material_override=glaze
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oil_film.append(pool)
func oil_point(a,r):
	var radius=(1.+.041*sin(3*a+clock*2)+.057*sin(5*a-clock*2))*r
	var offset=Vector2(pos.x,-pos.z)*.93
	var v=Vector2(cos(a),sin(a))*radius+offset
	return Vector3(v.x,ball(v.x,v.y)+.028,v.y)
func grip_offset(id):
	if id in [EGG1,EGG2]:return Vector3.ZERO
	return Vector3(.74 if is_side(id) else (.94 if id in [MAIN,OTHER] else .72),0,0)
func pending(id):
	return entered.has(id) or active==id or id in jobs
func action_name():
	return pantry.action()
func place(a,b,t,h):
	var u=smoothstep(0.,1.,clampf(t,0.,1.))
	var result=a.interpolate_with(b,u)
	var arc=4.*u*(1.-u)*h
	result.origin.y+=arc
	# Sweep towards the cook during a high reach, keeping the cuff clear of
	# the bottles and the shoulder below the first-person camera.
	result.origin.z+=arc*.88*(1.-smoothstep(-.34,1.,result.origin.z))
	return result
func grip_pose(id):
	var prop=vessels[id]
	var tilt=prop.rotation.x
	var shelf=1.-smoothstep(-1.39,-.67,prop.position.z)
	var wrist=Basis(Vector3.RIGHT,.19+tilt*.14+.11*shelf)
	if id in [EGG1,EGG2]:
		wrist=prop.basis*Basis(Vector3.RIGHT,-.17*(1.-peel)+.39*shelf)
	return Transform3D(wrist,prop.transform*grip_offset(id))
func spoon_grip():
	# Let the shaft roll in the fingers while the forearm stays below the hand.
	var roll=atan2(-spoon.basis.z.y,spoon.basis.y.y)
	return Transform3D(spoon.basis*Basis(Vector3.RIGHT,.46+.10*press-.08*lift-.69*roll),spoon.transform*SPOON_GRIP)
func setup_move(id):
	early_warning=-1.
	pantry.remember(id)
	active=id
	motion=0.
	start_tool=spoon.transform
func add_contact(id):
	entered[id]=clock
	age[id]=heating
	chef.enter(id)
	audio.egg.pitch_scale=1.16 if id in [EGG1,EGG2] else .88
	play_effect(audio.egg)
	match id:
		OIL:
			slick=[.10,.19,.29][seasoning.oil_level()+1]
			say("A / D"+" 左右晃锅，让油铺开")
		EGG1,EGG2:pass
		_ when is_side(id):
			selected[SIDE_IDS.find(id)]=true
			pairing_type=-1
			if selected.count(true)==2:
				var c=service.line.career
				var duo=c.Market.pair(c.menu_ids[selected.find(true)],c.menu_ids[selected.rfind(true)])
				if not duo.is_empty():
					pairing_type=duo[3]
					say(duo[2]+"  ·  "+c.Market.EFFECT[pairing_type])
					if pairing_type==2 and sear:aroma+=8.

		MAIN:
			heat=maxf(90,heat-(24. if chef.gear(0) else 36.))
			energy=0.
			for c in chunks:c.contact=0.
			say("顺着锅底摊开，再翻起")
		SALT:flavor="咸鲜"
		SOY:
			sear=heat>=220.
			wet+=9.*seasoning.doses.get(SOY,.55)
			aroma+=(22. if pairing_type==2 else 14.) if sear else 5.
			flavor="锅边酱香" if sear else "酱香"
		ONION:
			service.green=progress>=70
			aroma+=10. if progress>=70 else 3.
	seasoning.record(id)
	if id==MAIN:
		mix+=slick
		if slick>=.95:aroma+=5.
func prep_tick(dt):
	if phase!="cook":return
	rebound=maxf(0.,rebound-dt)
	if active<0 and launch_t<0 and rebound<=0:
		if tossed_pending:
			tossed_pending=false
			wind=queued_wind
			toss()
		elif jobs.size():setup_move(jobs.pop_front())
	if not entered.is_empty():elapsed+=dt
	if OIL in entered:
		if not has_food():
			var dir=signi(int(signf(pos.x))) if absf(pos.x)>.16 else 0
			if dir!=0 and dir!=last_dir:
				last_dir=dir
				slid+=1
				slick=minf(.69 if seasoning.oil_level()<0 else 1.,slick+.32)
				if slid==3:
					say("滑锅完成")
					play_effect(audio.perfect)
	if active<0:return
	var rate=1.27
	var reach_time=clampf(storage[active].origin.distance_to(rack.origin+SPOON_GRIP)*.075+.12,.235,.45)
	if chain and motion<.7:reach_time=.19
	if motion<.39 or motion>2.92:rate=1.07
	elif (motion>.43 and motion<.69) or (motion>2.56 and motion<2.88):rate=.265/reach_time
	elif motion>.76 and motion<1.19 or motion>2.04 and motion<2.47:rate=1.07
	elif motion>1.2 and motion<2.:rate=1.35
	if active in [EGG1,EGG2] and motion>.775 and motion<2.47:
		rate=.89 if motion<1.12 else (.79 if motion<1.96 else .99)
	if is_side(active):rate*=1.35
	rate*=1.86 if active in [EGG1,EGG2] else 2.24
	if chef.talent(2):rate*=1.25
	if chef.gear(2):rate*=1.15
	if active==MAIN and rice and ClassDB.class_exists("WokSoftRods") and motion>1.16 and motion<2.05:
		rate=.91
	motion+=dt*rate
	var id=active
	var egg=id in [EGG1,EGG2]
	var vessel=vessels[id]
	var t=motion
	var home=storage[id]
	if burners.arranged:home=home.scaled_local(Vector3.ONE*(58./burners.ppu()))
	var tip=Vector3(.44,2.03,-.66)
	if id==SOY:tip=Vector3(1.53,2.17,-.58)
	if id==SALT:tip=Vector3(.19,2.33,-.51)
	if egg:tip=Vector3(-.19 if id==EGG1 else .54,1.96,.05)
	var turn=smoothstep(1.23,1.56,t)*(1.-smoothstep(1.78,2.09,t))
	var angle=1.81 if (is_side(id) or id in [MAIN,ONION]) else 2.05
	if id in [SALT,ONION]:angle+=.17*sin(t*36.)
	var carry=Transform3D(Basis(Vector3.RIGHT,turn*angle if not egg else 0.),tip)
	peel=0.
	if egg:
		var knock=pan.transform*Vector3(2.335,1.536,.04)
		var tap=smoothstep(1.01,1.12,t)*(1.-smoothstep(1.12,1.21,t))
		var rise=smoothstep(1.12,1.49,t)
		var reach=smoothstep(.76,1.04,t)
		var relax=smoothstep(1.96,2.41,t)
		var crack=smoothstep(1.39,1.66,t)
		peel=crack*(1.-.38*relax)
		var roll=(-.17*reach+.38*tap+.10*rise+.18*crack)*(1.-relax)
		var flick=(.23*reach-.52*tap+.14*rise-.23*crack)*(1.-relax)
		carry.basis=Basis(Vector3.UP,.48*rise*(1.-relax))*Basis(Vector3.BACK,flick)*Basis(Vector3.RIGHT,roll)
		carry.origin=knock.lerp(tip,rise)
		carry.origin.y+=.34*(1.-tap)*(1.-rise)+.16*sin(PI*rise)-.074*crack
		carry.origin.z+=.28*sin(PI*rise)
		for i in 2:
			var part=shell[id-1][i]
			var side=2*i-1
			var split=smoothstep(1.39+i*.025,1.65+i*.018,t)
			part.position=Vector3(-side*split*(.177+.073*relax),.028*side*split,.025*side*split)
			part.rotation.z=side*(PI*.5-split*(.62+.18*i)+relax*2.32)
	if t-dt*rate<1.12 and t>=1.12 and egg:
		audio.land.pitch_scale=1.82
		audio.land.volume_db=-9.
		play_effect(audio.land)
	if t<.76:vessel.transform=home
	elif t<(1.12 if egg else 1.19):vessel.transform=place(home,carry,(t-.76)/(.36 if egg else .43),.48)
	elif t<2.04:vessel.transform=carry
	else:vessel.transform=place(carry,home,(t-2.04)/.43,.54)
	var blend=(1. if chain else smoothstep(0.,.38,t))*(1.-smoothstep(2.93,3.33,t))
	spoon.transform=place(start_tool if t<1. else Transform3D(Basis(Vector3.UP,SHAFT_YAW)*Basis(Vector3.BACK,SHAFT_TILT),REST_TOOL),rack,blend,1.05)
	if review_grip:
		var travel=smoothstep(.43,.687,t)*(1.-smoothstep(2.56,2.876,t))
		var hand=hands[1][2]
		hand.transform=place(spoon_grip(),grip_pose(id),travel,.62)
		if chain and t<.69:hand.transform=place(from_pose,grip_pose(id),(t-.39)/.297,.45)
		opened=smoothstep(.29,.495,t)*(1.-smoothstep(.566,.72,t))+smoothstep(2.44,2.615,t)*(1.-smoothstep(2.76,2.946,t))
		if egg:opened+=.045*peel
		if travel>0:
			var arc=sin(PI*travel)
			hand.rotate_object_local(Vector3.RIGHT,-.27*arc)
			hand.rotate_object_local(Vector3.UP,.18*arc)
			hand.rotate_object_local(Vector3.BACK,.16*arc)
	if t>=1.645 and id not in entered:add_contact(id)
	if (is_side(id) or id in [MAIN,ONION]):trays[id].scale=Vector3.ONE*maxf(.001,1.-smoothstep(1.37,1.65,t))
	if t>=2.555 and jobs.size() and not tossed_pending and not closing:
		if review_grip:from_pose=grip_pose(id)
		chain=true
		setup_move(jobs.pop_front())
		motion=.44
		return
	if t>=2.555:closing=true
	if t>=3.33:
		peel=0.
		chain=false
		closing=false
		active=-1
		opened=0.
		tool=spoon.position
		spoon_v=Vector3.ZERO
		if tossed_pending:
			tossed_pending=false
			wind=queued_wind
			toss()

func update_prep():
	station.position.x=4.3*smoothstep(.46,1.58,clock-served_at) if phase=="plate" else 0.
	station.visible=phase!="plate" or clock-served_at<1.60
	if noodles and is_instance_valid(spare_rice):
		spare_rice.visible=station.visible
		spare_rice.position=food.transform.affine_inverse()*(station.transform*storage[OTHER].origin) if burners.arranged else station.transform*storage[OTHER].origin
	if review_grip:
		if phase=="plate" or active<0:hands[1][2].transform=spoon_grip()
		if phase=="plate":hands[1][2].visible=spoon.visible
	if phase=="plate":return
	egg_drip.visible=false
	for j in jets:j.visible=false
	for j in specks:j.visible=false
	var t=motion
	if active>=0 and t>1.4 and t<2.04:
		var tip=vessels[active].transform*discharge[active]
		if active in [EGG1,EGG2]:tip+=Vector3(0,-.062,.026)
		var dest=pan.transform*Vector3(0,.07,0)
		if active==SOY:dest=pan.transform*Vector3(1.72,.79,.15)
		if active in [EGG1,EGG2]:dest=pan.transform*Vector3(-.41 if active==1 else .41,.09,0.)
		var lo=smoothstep(1.76,1.99,t)
		var hi=smoothstep(1.46 if active in [EGG1,EGG2] else 1.405,1.65,t)
		if active in [EGG1,EGG2] and hi-lo>.02:
			egg_stream(tip,dest,lo,hi,t)
		elif active in [OIL,SOY] and hi-lo>.02:
			var tint="f5a51b" if active==OIL else "622718"
			var thickness=clampf(sqrt(seasoning.oil_dose()/seasoning.OIL_TARGET),.54,1.5) if active==OIL else 1.
			for i in jets.size():
				var f=lerpf(lo,hi,i/16.)
				var e=lerpf(lo,hi,(i+1)/16.)
				var a=tip.lerp(dest,f*f)
				var b=tip.lerp(dest,e*e)
				a.z+=.71*f*(1.-f)
				b.z+=.71*e*(1.-e)
				var j=jets[i]
				j.visible=true
				j.position=(a+b)*.5
				j.scale=Vector3(thickness,a.distance_to(b)+.009,thickness)
				j.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
				j.material_override.albedo_color=Color(tint)
		elif active==SALT:
			for j in specks.size():
				var u=(t-1.41-j*.006)/.33
				var d=specks[j]
				d.visible=u>=0 and u<=1.
				d.position=tip.lerp(Vector3(cos(j*1.4)*1.04,.69,sin(j*1.4)),clampf(u*u,0.,1.))
	for i in 2:
		var egg=wet_eggs[i]
		var a=clock-entered.get(i+1,clock+2.)
		if active==i+1 and not entered.has(i+1):a=t-1.645
		egg.visible=a>-.155 and broken[i]<1.
		if not egg.visible:continue
		var u=pow(clampf((a+.155)/.155,0.,1.),2.)
		var land=Vector3(.49 if i else -.49,.122,0.)
		if MAIN in entered:land.y+=smoothstep(0.,.55,elapsed_item(MAIN))*(.54 if noodles else .46)
		egg.position=pan.transform*land
		if phase=="plate":egg.position=food.transform*Vector3(land.x,.74,.06)
		if u<1.:egg.position=(vessels[i+1].position+Vector3(0,-.147,.032)).lerp(egg.position,u)
		var f=sqrt(1.-broken[i])
		var cooked=smoothstep(0.,5.,heating-age.get(i+1,heating))
		egg.get_child(0).material_override.albedo_color=Color("f5dfad").lerp(Color("fff8df"),cooked).lerp(Color("ffc031"),broken[i])
		egg.get_child(1).scale=Vector3(.239,.15,.228)*(1.-smoothstep(.01,.34,broken[i]))
		var flatten=smoothstep(.74,1.,u)
		egg.scale=Vector3(.62+.38*flatten,1.08-.08*flatten,.63+.37*flatten)*maxf(.001,f)*maxf(.02,smoothstep(-.16,-.103,a))
		egg.get_child(0).scale=Vector3(.565,.06,.46 if i else .53)*(.36+.64*flatten)
		egg.get_child(1).position.y=lerpf(-.042,.073,flatten)
	var pool=oil_film[0]
	pool.visible=OIL in entered and not MAIN in entered
	if pool.visible:
		var m=pool.mesh
		m.clear_surfaces()
		pool.transform=pan.transform
		var radius=(.46+slick*.92)*smoothstep(-.04,.44,elapsed_item(OIL))
		radius*=clampf(sqrt(seasoning.oil_dose()/seasoning.OIL_TARGET),.65,1.23)
		pool.material_override.albedo_color=Color(.99,.63,.14,(.33-.2*slick)*(1.-.83*smoothstep(0.,1.,elapsed_item(EGG1))))
		for k in 6:
			m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in 49:
				for l in 2:
					var v=oil_point(j*TAU/48.,radius*(k+l)/6.)
					m.surface_set_normal(Vector3(-.43*v.x,1.,-.43*v.z).normalized())
					m.surface_add_vertex(v)
			m.surface_end()
func elapsed_item(id):
	if id in entered:return clock-entered[id]
	if active==id:return motion-1.645
	return -100.
func flight(node,parent_pose,local_pose,id,j):
	var t=elapsed_item(id)
	var delay=fmod(j*.382,1.)*.19
	if id==EGG1 or id==EGG2:
		var part=fraction(id,j)
		node.visible=part>0.
		if node.visible:
			var u=part
			node.transform=local_pose
			node.position=Vector3((-.4 if id==EGG1 else .4),.17,0.).lerp(parent_pose*local_pose.origin,u)
			node.position=parent_pose.affine_inverse()*node.position
			node.scale*=maxf(.01,u)
		return
	var f=(t+.245-delay)/.32
	node.visible=f>=0
	if f<0:return
	if f>=1:
		node.transform=local_pose
		return
	var tip=vessels[id].transform*discharge[id]
	var point=tip.lerp(food.transform*parent_pose*local_pose.origin,f)
	point.y+=.47*sin(f*PI)
	node.transform=local_pose
	node.position=(food.transform*parent_pose).affine_inverse()*point
	node.rotate_x((1.-f)*2.55)
	if id==MAIN:node.scale*=lerpf(.242,1.,f)
func update_load(dt=0.):
	if rice:
		rice.tick(self,dt)
		return
	for j in portions.size():
		var data=portions[j]
		var node=data[0]
		var parent=node.get_parent().transform
		flight(node,parent,data[1],data[2],j)
		if phase=="plate" and node.visible:
			var u=smoothstep(.31,1.18,clock-served_at)
			var radius=.068+1.26*sqrt(fmod(j*.576871+.18,1.))
			var a=j*2.39996+.48*sin(7.*j)
			var p=Vector3(radius*cos(a),0,radius*sin(a))
			var chunky=data[2] in [SIDE_IDS[1],SIDE_IDS[2]]
			p.y=maxf(.143,mound(p.x,p.z)+.059*sin(j*83.)+(.032 if chunky else -.022))
			node.position=node.position.lerp(parent.affine_inverse()*p,u)
			node.rotation.z+=u*.28*sin(a)
			if data[2]==ONION:
				node.rotate_object_local(Vector3.RIGHT,u*(.36+1.12*sin(7.4*j)))
func hint_prep():
	if active>=0:return label_for(active)+"   ·   排队 %d 份   ·   退格键撤回"%jobs.size()
	if phase=="cook" and MAIN in entered:
		if progress>=85:
			var waiting=chef.under()
			if waiting!="":return waiting+"   ·   滚轮降火，继续翻炒"
			return "现在出锅！   "+chef.evaluate().rank+"   ·   Enter 装盘"
		if char_level>6:return "锅底开始变焦，降火或翻面"
		if heat>=210 and wet<70:return "旺火收香   ·   金心额外 +6 锅气"

	return "上滑挑面    左移快落    右移慢落    下滑回锅" if noodles else "拖食材入锅    慢推快翻    按住空格蓄力，松开颠锅"
var shells_by_side={}
func eggshell(sign_value):
	if shells_by_side.has(sign_value):return shells_by_side[sign_value]
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	for j in 13:
		var a=j*PI/24.
		for k in 40:
			var phi=TAU*k/40.
			var crack=.019*sin(17.*phi)+.009*sin(7.*phi)
			var v=Vector3(cos(phi)*cos(a),sin(a),sin(phi)*cos(a))
			var xyz=v*Vector3(.244,.334,.244)
			xyz.y+=crack*sign_value*pow(cos(a),18)
			verts.append(xyz)
			normals.append(v)
			if j>0:
				var i=(j-1)*40+k
				var p=(j-1)*40+(k+1)%40
				indices.append_array(PackedInt32Array([i,p,i+40,p,p+40,i+40]))
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shells_by_side[sign_value]=shape
	return shape

func egg_stream(src,dest,low,high,t):
	egg_drip.visible=true
	var m=egg_drip.mesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 18:
		for j in 11:
			for k in 2:
				var f=lerpf(low,high,(i+k)/18.)
				var axis=Vector3(cos(j*TAU/10.),0,sin(j*TAU/10.))
				var point=src.lerp(dest,f)
				var wave=.04*sin(f*7.-17.*t)*sin(PI*f)
				var rad=(.043+.071*exp(-9.*f)+.02*sin(f*8.+t*22.))*(1.-.86*low)
				m.surface_set_normal(axis)
				m.surface_add_vertex(point+axis*rad+Vector3(wave,0,.05*sin(PI*f)))
	m.surface_end()

func play_effect(player):
	if DisplayServer.get_name()!="headless":player.play()

