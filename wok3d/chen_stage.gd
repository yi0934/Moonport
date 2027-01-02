extends RefCounted
# A separate pass keeps the four burners in view without replacing the player's pan.
var g
var view
var theatre
var inset
var inset_cam
var scene
var skyline
var cam
var chen
var head
var eyes
var smile
var arms=[]
var fingers=[]
var spoon
var scoop
var jar
var supplies={}
const Recipe=preload("res://chen_recipe.gd")
var pots=[]
var dishes=[]
var x=0.
var clock=0.
var follow=0.
var rng=RandomNumberGenerator.new()
var sounds={}
var current
var story=""
var cast={}
var bowl
var supper
var sticks
var show_food=true
var open_book
var dining_table
var paired
var plate_displays=[null,null]
var plate_sources=[null,null]
var start_x=0.
var prev_idx=-1
var prev_age=0.
var inspect=false
const Beat=preload("res://wok_beat.gd")
const UP=Vector3.UP
const SPOON_GRIP=.83
const sides=[-1.,1.]
const StageDish=preload("res://chen_food.gd")
var assets
var supper_dish
const slots=[-2.37,-.79,.79,2.37]
func node(p,pos=Vector3.ZERO):
	var n=Node3D.new()
	p.add_child(n)
	n.position=pos
	return n
func ball(p,pos,scale1,color):
	return g.orb(p,pos,scale1,color)
func box(p,pos,size,color):
	var m=BoxMesh.new()
	m.size=size
	return g.piece(p,m,pos,color)
func glow(m,strength=.9):
	var a=m.material_override
	a.emission_enabled=true
	a.emission=a.albedo_color
	a.emission_energy_multiplier=strength
	m.cast_shadow=0
	return m
func ring(p,y,r,w,c):
	var m=TorusMesh.new()
	m.inner_radius=r-w;m.outer_radius=r+w;m.rings=52;m.ring_segments=8
	return g.piece(p,m,Vector3(0,y,0),c)
func rod(p,a,b,r,c):
	return g.beam(p,a,b,r,c)
func keylight(pos,c,e):
	var d=DirectionalLight3D.new()
	scene.add_child(d)
	d.light_color=Color(c);d.light_energy=e
	d.position=pos;d.look_at(Vector3.ZERO)
	d.shadow_enabled=e>1.
	d.directional_shadow_max_distance=14.
	d.shadow_bias=.025
func _init(game):
	g=game
	view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(1280,720)
	view.msaa_3d=Viewport.MSAA_2X
	g.add_child(view)
	scene=node(view)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("252345")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff0df")
	env.ambient_light_energy=.28
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.63
	view.find_world_3d().environment=env
	cam=Camera3D.new()
	scene.add_child(cam)
	cam.fov=30.
	# Both lenses see the same set. Only the active viewport renders.
	# Keep their attachments resident across the story / shift cut.
	theatre=view
	inset=SubViewport.new()
	inset.size=Vector2i(352,198)
	inset.msaa_3d=view.msaa_3d
	inset.world_3d=theatre.find_world_3d()
	inset.render_target_update_mode=SubViewport.UPDATE_DISABLED
	g.add_child(inset)
	inset_cam=Camera3D.new()
	inset_cam.fov=cam.fov
	inset.add_child(inset_cam)
	rng.seed=21991
	keylight(Vector3(-4,6,2),"fff0d8",1.08)
	keylight(Vector3(0,3,-5),"ffca8b",.64)
	keylight(Vector3(4,4,-3),"afdbff",.34)
	assets=StageDish.prepare(g)
	make_shop()
	# Players see Chen in the drawn panel. Rig review tools may still
	# mount the archival mesh to check the hand assets in isolation.
	if g.review_grip:model()
	else:chen=node(scene)
	for i in 4:pots.append(make_pan(i))
	mount_tools()
	if g.review_grip:set_props()
	for k in ["perfect","serve","land","scrape","egg","flip","fry"]:
		var player=AudioStreamPlayer.new()
		player.stream=g.audio[k].stream
		player.max_polyphony=3
		g.add_child(player)
		sounds[k]=player
func set_props():
	# Only the archived rig and plating diagnostics use the 3D dialogue set.
	dining_table=node(scene)
	paired=node(dining_table)
	paired.visible=false
	box(dining_table,Vector3(0,-.11,.23),Vector3(11,.54,2.05),"87402a")
	for i in 10:
		var plank=box(dining_table,Vector3(0,.182,-.68+i*.207),Vector3(11,.036,.204),["ab6136","a15837","a75930"][i%3])
		Atelier.paint_node(plank,Atelier.BOARD,.64)
	box(dining_table,Vector3(0,.074,1.273),Vector3(11,.03,.045),"eca65e")
	open_book=node(dining_table,Vector3(.21,.214,.28))
	open_book.rotation.y=.34
	box(open_book,Vector3.ZERO,Vector3(1.34,.053,.79),"64302c")
	for d in sides:
		var page=node(open_book,Vector3(.318*d,.04,0))
		page.rotation.z=d*.12
		box(page,Vector3.ZERO,Vector3(.606,.073,.745),"fbe4b8")
		for j in 7:box(page,Vector3(0,.037,j*.085-.23),Vector3(.52,.005,.008),"af8061")
		for j in 5:box(page,Vector3(-.06,.039,j*.085-.265),Vector3(.19+.16*absf(cos(j)),.006,.019),"5c392d")
		box(page,Vector3(.174,.039,.18),Vector3(.095,.01,.095),"cf3924")
	bowl=node(scene)
	g.disc(bowl,UP*.09,.133,.228,"fae7b8",.284)
	g.disc(bowl,UP*.2,.272,.015,"f3d297")
	ring(bowl,.192,.276,.013,"2b627a")
	ring(bowl,.147,.246,.009,"217271")
	supper=node(bowl,UP*.2)
	supper_dish=StageDish.new(g,assets,supper,0,.165)
	fill_supper({})
	sticks=node(scene)
	for d in sides:
		rod(sticks,Vector3(-.21,d*.036,.02),Vector3(.48,d*.009,.04),.013,"6c2519")
		rod(sticks,Vector3(-.207,d*.036,.02),Vector3(-.158,d*.033,.023),.016,"eead4b")
func fill_supper(meal):
	var serving=meal if not meal.is_empty() else {"noodle":false,"egg":true,"soy":.55}
	supper_dish.setup(serving,31)
# Each delivered dish is an immutable snapshot. Build at most one hidden
# plate per service frame, rather than both in the first close-up frame.
func prep_pair(orders):
	for i in 2:
		if orders.has(i+1) and not is_same(plate_sources[i],orders[i+1]):
			set_plate(i,orders[i+1])
			return
func plate_pair(orders):
	# The second dish may have arrived on the very last frame.
	for i in 2:
		if not is_same(plate_sources[i],orders[i+1]):set_plate(i,orders[i+1])
func set_plate(i,meal):
	if not dining_table:set_props()
	if not plate_displays[i]:
		var n=node(paired,Vector3(sides[i]*.56,.211,.24))
		g.disc(n,UP*.056,.26,.112,"fff9e4",.508)
		g.disc(n,UP*.11,.496,.019,"ffeecb")
		ring(n,.118,.487,.012,"196772")
		ring(n,.122,.455,.005,"d27838")
		var surface=node(n,UP*.115)
		plate_displays[i]=StageDish.new(g,assets,surface,i,.278)
	plate_displays[i].setup(meal,i+18)
	plate_sources[i]=meal
func actor(id):
	if not cast.has(id):
		var street=g.service.line.street
		street.spawn({"id":id,"token":-1})
		var a=street.actors.pop_back()
		a.node.reparent(scene,false)
		var tones={}
		for mesh in a.meshes:
			var source=mesh.material_override
			if source is BaseMaterial3D:
				var hue=source.albedo_color
				if not tones.has(hue):
					var paint=ShaderMaterial.new()
					paint.shader=preload("res://chen_gouache.gdshader")
					paint.set_shader_parameter("wash",hue)
					tones[hue]=paint
				mesh.material_override=tones[hue]
		cast[id]=a
		a.node.scale=Vector3.ONE*1.12
	return cast[id]
func dialogue(k):
	var diner=story in ["table","promise","dinner"]
	var id=-1
	if story in ["first","return","table"]:id=6
	if story=="retry":id=17 if g.service.line.day==3 else 6
	if story in ["medal","judge"]:id=17
	if story=="pair":id=8
	if story=="promise" and clock>6.:id=17
	var guest_here=id>=0
	var chef_x=-.945 if guest_here else -.17
	if story=="promise":chef_x=lerpf(-.17,-.945,smoothstep(5.,6.7,clock))
	chen.position.x=chef_x
	if story=="pair":chen.position.x=-1.68
	chen.position.y=-.059+.015*sin(clock*3.)
	chen.position.z=-.865 if diner else -.98
	chen.rotation.x=.077 if diner else .038
	chen.rotation.y=.38 if guest_here else .06
	chen.rotation.z=sin(clock*2.27)*.022
	var eating=sin(PI*smoothstep(3.63,6.73,clock)) if story=="table" and show_food else 0.
	head.rotation=Vector3(.028+.06*cos(clock*3.)+.215*eating,.159*sin(clock*1.63)+(.27 if guest_here else 0.),.046*sin(clock*2.5))
	eyes.scale.y=.06+.94*smoothstep(.0,.094,absf(fposmod(clock+.8,3.41)-1.705))
	smile.scale.y=.8+.36*cos(clock*16.)
	for c in cast.values():c.node.visible=false
	if guest_here:
		var a=actor(id)
		a.node.visible=true
		var walk=smoothstep(0.,1.04,clock-(6. if story=="promise" else 0.))
		a.node.position=Vector3(1.08+(1.-walk)*2.7,-.287+.022*sin(clock*3.2),-1.16)
		a.node.rotation.y=-.47
		a.head.rotation=Vector3(-.145+.069*sin(clock*3.),-.19,.082*sin(clock*2.64))
		a.arms[0].rotation.z=-1.07-.32*sin(clock*4.1)
		a.arms[0].rotation.x=-.75
		a.arms[1].rotation.z=.42+.2*sin(clock*2.5)
		a.mouth.scale.y=.028+.015*cos(clock*14.)
		for eye in a.eyes:eye.scale.y=.055+.945*smoothstep(.0,.088,absf(fposmod(clock+.86,3.9)-1.95))
		if story=="pair":
			a.node.position.x-=1.015
			var elder=actor(11)
			elder.node.visible=true
			elder.node.position=Vector3(1.68+2.8*(1.-smoothstep(1.23,2.5,clock)),-.287+.024*sin(clock*3.),-1.29)
			elder.node.rotation.y=-.62
			elder.head.rotation.x=.09*sin(clock*3.)
			elder.arms[0].rotation.z=-.38-.39*sin(clock*4.)
			elder.mouth.scale.y=.024+.017*sin(clock*14.) if clock>2.54 and clock<4.56 else .015
			a.mouth.scale.y=.015 if clock>2.54 else a.mouth.scale.y
			chef_x=chen.position.x
	var is_book=story in ["book","medal"]
	open_book.visible=is_book
	spoon.visible=false;jar.visible=false
	sticks.visible=diner
	bowl.visible=diner
	bowl.position=Vector3(chef_x+.024,.464+.52*eating,-.234+.102*eating)
	bowl.rotation.x=eating*.27
	supper.visible=story!="table" or clock<5.8
	supper.scale.y=1.-.86*smoothstep(4.6,5.8,clock)
	sticks.position=Vector3(chef_x-.46,.85+.295*eating,-.131)
	sticks.rotation.z=-.47+.73*eating
	var left=Vector3(chef_x+.685,.58+.045*cos(clock*3.),-.315)
	var right=Vector3(chef_x-.48,.435+.023*sin(clock*3.),-.352)
	if diner:
		left=bowl.position+Vector3(.215,.01,.022);right=sticks.position
	elif guest_here:
		left.y+=.234+.141*sin(clock*2.5)
	if is_book:left=Vector3(chef_x+.639,.425,-.16)
	if diner:
		reach(0,right,grasp_frame(-sticks.basis.x,.94+.28*eating),"sticks",0.,0.,0.,1.)
		# Wrap the left fingers around the rim, thumb above the other digits.
		var support=Basis(UP,-.84)*Basis(Vector3.BACK,-.10)*Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK)
		reach(1,left+Vector3(-.01,.055,.126),support,"cup")
	else:
		var wave=.36+.18*sin(clock*3.15)
		reach(0,right,grasp_frame(Vector3(-.82,.24,-.19),.08),"relaxed",.06)
		var palm=-.13 if is_book else -.86-.52*wave
		reach(1,left,grasp_frame(Vector3(.89,.14,-.33),palm),"rest",wave)
	var aim=Vector3(0.,1.449,-.41)
	var lens=Vector3(.52*sin(clock*.33),1.59,6.61-.31*smoothstep(0.,5.,clock))
	if story=="pair":lens=Vector3(.0,1.46,7.25)
	paired.visible=story=="plates"
	if paired.visible:
		aim=Vector3(.037*sin(clock),.33,.26)
		lens=Vector3(-.17*cos(clock*.6),2.3,.95)*lerpf(1.15,1.,smoothstep(0.,5.,clock))
	if story=="book":
		var t=1.-smoothstep(1.6,3.5,clock)
		aim=aim.lerp(Vector3(.22,.29,.27),t)
		lens=lens.lerp(Vector3(.04,2.8,1.04),t)
	cam.position=aim+lens
	cam.look_at(aim)
	sounds.fry.stop()
const Atelier=preload("res://atelier.gd")
func make_shop():
	box(scene,Vector3(0,-.42,.22),Vector3(12,.22,3.2),"934129")
	box(scene,Vector3(0,-.858,1.66),Vector3(11,.73,.19),"552433")
	for i in 16:
		var plank=box(scene,Vector3(0,-.291,-1.24+i*.2),Vector3(12,.04,.198),["a75734","9f5432","974324"][i%3])
		Atelier.paint_node(plank,Atelier.BOARD,.58)
	for y in [-.3,-.53]:
		box(scene,Vector3(0,y,1.795),Vector3(12,.033,.06),"f0ac58")
	# Moonport skyline behind the serving hatch
	skyline=node(scene)
	# Painted depth plane behind the practical bar, shared by both lenses.
	var back=QuadMesh.new()
	back.size=Vector2(11.6,6.53)
	var backing=g.piece(skyline,back,Vector3(0,.13,-3.46),"ffffff")
	backing.material_override.albedo_texture=preload("res://title/master_window.png")
	backing.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d in sides:
		box(scene,Vector3(d*7.97,.13,-3.49),Vector3(4.37,7.,.08),"3f2422")
		box(scene,Vector3(d*5.8,.13,-3.34),Vector3(.16,7.,.21),"73432e")
	box(scene,Vector3(0,3.5,-2.93),Vector3(14,.27,.45),"8d3625")
	for j in range(-7,8):
		var p=node(scene,Vector3(j*.735,3.75,-2.78))
		var c="18535c" if abs(j)<4 else "932b2c"
		box(p,Vector3.ZERO,Vector3(.71,1.22,.12),c)
		box(p,Vector3(0,-.54,.067),Vector3(.71,.021,.017),"e5ae66")
		glow(ring(p,.0,.16,.014,"ecc07a"),.38).rotation.x=PI*.5
		var label=Label3D.new()
		p.add_child(label);label.font=g.font
		label.text="月港夜市陈家炒档月港夜市陈家炒"[j+7]
		label.font_size=64;label.pixel_size=.0036
		label.position=Vector3(0,0,.131)
		label.modulate=Color("ffdf90");label.outline_size=0
	# Recessed work lights and a continuous strip along the serving window.
	box(scene,Vector3(0,3.105,-2.75),Vector3(12,.119,.35),"1b3546")
	glow(box(scene,Vector3(0,3.091,-2.565),Vector3(11.88,.023,.022),"59d9e8"),1.25)
	for px in [-3.7,-1.9,0.,1.9,3.7]:
		glow(box(scene,Vector3(px,3.04,-2.69),Vector3(1.48,.028,.207),"ffb451"),1.52)
	var sill=box(scene,Vector3(0,-.55,-2.85),Vector3(16,.55,2.99),"62321e")
	Atelier.paint_node(sill,Atelier.BOARD)
	for z in [-3.39,-3.28]:
		Atelier.paint_node(box(scene,Vector3(0,-.265,z),Vector3(16,.036,.056),"d88b37"),Atelier.BRASS)
	# Brass hooks and a stack of blue-rimmed bowls
	for d in sides:
		for j in 4:
			var p=node(scene,Vector3(d*3.41,-.26+j*.08,.05))
			g.disc(p,UP*.12,.14,.24,"f9e4b6",.35)
			ring(p,.225,.347,.013,"1e5b68")

func model():
	chen=node(scene)
	var asset=g.model("chen",chen)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://chen_gouache.gdshader")
	var outline=ShaderMaterial.new()
	outline.shader=preload("res://chen_ink.gdshader")
	paint.next_pass=outline
	var list={}
	for child in asset.get_children():
		child.material_override=paint
		list[child.name]=child
	head=list.Head
	head.position.y=1.825
	eyes=list.Eyes;smile=list.Smile
	eyes.reparent(head,false);smile.reparent(head,false)
	eyes.position=Vector3(0,-.058,.731)
	smile.position=Vector3(0,-.347,.727)
	for i in 2:
		var upper=list.Sleeve if not i else list.Sleeve.duplicate()
		var lower=list.Forearm if not i else list.Forearm.duplicate()
		var hand=node(scene)
		var rig=preload("res://kitchen_hand.gd").new(hand,i==1,3.32)
		rig.root.find_children("*","MeshInstance3D",true,false)[0].material_override.set_shader_parameter("base_skin",Vector3(.895,.41,.18))
		fingers.append(rig)
		for part in [upper,lower]:
			if part.get_parent():part.reparent(scene,false)
			else:scene.add_child(part)
		arms.append([upper,lower,hand])
func mount_tools():
	spoon=node(scene)
	rod(spoon,Vector3.ZERO,UP*.95,.026,"a9b1bb")
	rod(spoon,UP*.623,UP*1.09,.072,"a83f23")
	for f in [.623,1.055]:rod(spoon,UP*f,UP*(f+.03),.076,"ffb643")
	scoop=ball(spoon,Vector3.ZERO,Vector3(.165,.049,.184),"e0d3be")
	Atelier.paint_node(scoop,Atelier.STEEL,3.)
	jar=node(scene)
	g.disc(jar,UP*.1,.085,.2,"742615",.073)
	g.disc(jar,UP*.11,.09,.088,"ffcf74")
	g.disc(jar,UP*.245,.049,.09,"ad3221")
	for i in 4:
		var n=node(scene,Vector3(slots[i],-.248,1.365))
		g.disc(n,UP*.072,.235,.14,"ffedcd",.396)
		ring(n,.146,.38,.017,"236479")
		g.disc(n,UP*.154,.377,.014,"ffeccc")
		dishes.append(n)
func make_supply(slot):
	var prop=node(scene)
	prop.visible=false
	if slot in [0,1,10]:
		var tone={0:"fffae5",1:"762513",10:"ffb42e"}[slot]
		g.disc(prop,UP*.105,.104,.21,tone,.094)
		g.disc(prop,UP*.11,.105,.069,"277d82" if slot==0 else "ffe9a7")
		g.disc(prop,UP*.237,.042,.094,tone)
		g.disc(prop,UP*.286,.066,.034,"fce7b4" if slot==0 else "5d2131")
	elif slot==11:
		ball(prop,UP*.108,Vector3(.12,.152,.119),"ffdfab")
	else:
		g.disc(prop,UP*.09,.093,.18,"256574",.204)
		ring(prop,.18,.205,.013,"ffca7c")
		g.disc(prop,UP*.18,.2,.02,"fff4cd")
		var meal=StageDish.new(g,assets,prop,slot,.113)
		var side=Recipe.SIDE_SLOT.find(slot)
		meal.setup({"noodle":slot==9,"sides":[] if side<0 else [side],"egg":false,"onion":slot==2,"p":0.},slot)
		meal.root.position.y=.18
		for m in meal.main:m.visible=m.visible and slot in [8,9]
	var stream=node(scene)
	stream.visible=false
	var color={0:"fff9e9",1:"81331a",2:"8be236",3:"6ab833",4:"ffbb8c",5:"b05339",6:"ffe5a2",7:"ba3c22",8:"fff7de",9:"fac962",10:"ffbf38",11:"ffb324",12:"ffcb48",13:"79b447"}[slot]
	for j in 14:
		var r=.014 if slot in [0,1,10] else .032
		var len1=.076 if slot in [1,9,10,11] else r*1.13
		ball(stream,Vector3.ZERO,Vector3(r,len1,r),color)
	return [prop,stream]

func pour_food(slot,right,t,amount,base):
	jar.visible=false
	if not supplies.has(slot):supplies[slot]=make_supply(slot)
	var prop=supplies[slot][0]
	prop.visible=true
	prop.rotation.z=-amount*(2.39 if slot in [0,1,10] else 1.87)
	prop.position=right-prop.basis.y*.093
	var stream=supplies[slot][1]
	stream.visible=t>.38 and t<.86
	if not stream.visible:return
	var tip=prop.position+prop.basis.y*(.31 if slot in [0,1,10] else .205)
	for j in stream.get_child_count():
		var obj=stream.get_child(j)
		var u=(t-.396-j*.017)/.224
		obj.visible=u>=0. and u<1.
		if not obj.visible:continue
		var spread=.036 if slot in [1,10,11] else .17
		var dest=base+Vector3(cos(j*4.2)*spread,.18,sin(j*4.2)*spread)
		obj.position=tip.lerp(dest,u)+UP*(.14*sin(u*PI))
		obj.rotation.z=.14*sin(j*21.)

func make_pan(i):
	var root=node(scene,Vector3(slots[i],0.,.11-.15*absf(i-1.5)))
	Atelier.paint_node(g.disc(root,-UP*.16,.607,.19,"192637",.578))
	ring(root,-.238,.604,.019,"d78841")
	glow(ring(root,-.109,.58,.013,"49f2ff"),1.6)
	# Three iron supports remain visible when the flame is off.
	for j in 3:
		var a=j*TAU/3.
		var support=box(root,Vector3(.398*sin(a),.037,.398*cos(a)),Vector3(.067,.215,.175),"34242a")
		support.rotation.y=a
		Atelier.paint_node(support)
	var fire=node(root)
	var sleeve=CylinderMesh.new()
	sleeve.radial_segments=64
	sleeve.cap_top=false
	sleeve.cap_bottom=false
	sleeve.height=.305
	sleeve.top_radius=.565
	sleeve.bottom_radius=.535
	var gas=g.mesh_at(sleeve,fire)
	gas.position.y=.075
	gas.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gas.material_override=ShaderMaterial.new()
	gas.material_override.shader=preload("res://chen_flame.gdshader")
	var pan=node(root)
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 12:
		for j in 48:
			for offset in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var a=(offset.x+j)*TAU/48.
				var r=(k+offset.y)/12.
				var v=Vector3(cos(a)*r*.664,.031+.333*r*r,sin(a)*r*.664)
				mesh.set_normal(Vector3(-v.x*1.5,1.,-v.z*1.5).normalized())
				mesh.add_vertex(v)
	var iron=g.piece(pan,mesh.commit(),Vector3.ZERO,"273042")
	iron.material_override=Atelier.finish(Atelier.IRON,"263046",3.5)
	Atelier.paint_node(ring(pan,.365,.663,.014,"ffb64d"),Atelier.BRASS)
	var h=Vector3(.91,.50,-.552)
	var a=Vector3(.533,.342,-.366)
	rod(pan,a,a.lerp(h,.22),.07,"4c2630")
	Atelier.paint_node(rod(pan,a.lerp(h,.21),h,.07,"a34b25"),Atelier.GRIP,3.)
	for k in [.16,.91]:rod(pan,a.lerp(h,k),a.lerp(h,k+.08),.074,"df9949")
	var aux=ring(pan,.375,.086,.028,"363042")
	aux.position.x=-.656
	var dish=StageDish.new(g,assets,root,i)
	var light1=OmniLight3D.new()
	root.add_child(light1)
	light1.light_color=Color("ff701d");light1.position=Vector3(0,.35,.42)
	light1.omni_range=1.44
	return {"base":root,"pan":pan,"grip":a.lerp(h,.56),"shaft":h-a,"fire":fire,"dish":dish,"lamp":light1,"rotate":0.,"plate":0.,"batch":null}

func grains(p,b,k,stir,lift,a):
	if b.job.is_empty():
		if p.plate>0. and p.plate<1.:
			p.plate=1.
			p.dish.update(p,b,k,0.,0.)
		p.dish.root.visible=p.plate>=1.
		return
	if not is_same(p.batch,b):
		p.batch=b
		p.rotate=0.
		p.loaded=-1
	if p.loaded!=b.next:
		p.loaded=b.next
		var visible=b.job.duplicate(true)
		if k.demo=="":
			visible.sides=b.job.sides.filter(func(id):return b.added.has(Recipe.SIDE_SLOT[id]))
			visible.egg=b.added.has(11)
			visible.onion=b.added.has(2)
		p.dish.setup(visible,b.job.get("token",b.slot))
		if k.demo=="" and not b.main:
			for item in p.dish.main:item.visible=false
	var serving=k.action=="serve" and b.slot==k.focus
	p.plate=smoothstep(.52,.86,a) if serving else 0.
	p.dish.update(p,b,k,stir,lift)
func aim_bone(n,src,dst):
	n.position=src
	n.quaternion=Quaternion(UP,(dst-src).normalized())
func grasp_frame(direction,roll):
	var along=direction.normalized()
	var across=along.cross(UP).normalized()
	if across.length_squared()<.01:across=Vector3.BACK
	return Basis(along,across.cross(along),across)*Basis(Vector3.RIGHT,roll)

const ARM_LENGTH=.56

func reach(i,grip,frame,key,release=0.,effort=0.,dt=0.,shaft_weight=0.,load=Vector2.ZERO):
	var rig=fingers[i]
	rig.pose(key,release,0.,effort,dt)
	# Bend in the hand's own plane before solving the lever. The pivot on
	# the prop stays fixed while the elbow absorbs the follow-through.
	var wrist=rig.wrist
	var lever=frame*(wrist+rig.forearm_axis(load,dt)*ARM_LENGTH)
	var shoulder=chen.transform*Vector3(.60*sides[i],.925,0)
	var delta=shoulder-grip
	var axis=delta.normalized() if delta.length_squared()>.000001 else lever.normalized()
	var radius=lever.length()
	var distance=clampf(delta.length(),absf(radius-ARM_LENGTH)+.001,radius+ARM_LENGTH-.001)
	shoulder=grip+axis*distance
	var target=elbow_offset(i,grip,axis,distance,lever,frame.x,shaft_weight)
	# Swing around the contact point, then roll around the solved lever
	# to keep the fingers wrapped around the shaft without moving the wrist.
	var direction=target.normalized()
	var swing=Basis(Quaternion(lever.normalized(),direction))
	if shaft_weight>0.:
		var twist=(swing*frame.x).slide(direction).signed_angle_to(frame.x.slide(direction),direction)
		swing=Basis(direction,twist*shaft_weight)*swing
	var arm=arms[i]
	arm[2].transform=Transform3D(swing*frame,grip)
	var elbow=grip+target
	aim_bone(arm[0],shoulder,elbow)
	aim_bone(arm[1],elbow,arm[2].transform*wrist)

func elbow_offset(i,grip,axis,distance,lever,shaft,shaft_weight):
	# The two reach spheres intersect in a circle around the grip-shoulder line.
	var run=(lever.length_squared()+distance*distance-ARM_LENGTH*ARM_LENGTH)/(2.*distance)
	var span=sqrt(maxf(0.,lever.length_squared()-run*run))
	var outward=chen.basis.x*sides[i]
	var radial=outward.slide(axis)
	var pole=(lever+outward*.13-UP*.1).slide(axis)
	if pole.length_squared()<.000001:
		pole=radial if radial.length_squared()>.001 else -UP.slide(axis)
	var target=axis*run+pole.normalized()*span
	# One damped step along the circle preserves the grip angle, even
	# as the shaft turns end-on. Fade this constraint when changing tools.
	if shaft_weight>0.:
		var slope=axis.cross(target).dot(shaft)
		var error=(lever-target).dot(shaft)
		target=target.rotated(axis,shaft_weight*clampf(slope*error/(slope*slope+.028),-.48,.48))
	# Limit the inward arc so the elbow clears the coat during a toss.
	if radial.length_squared()>.001:
		var center=grip+axis*run-chen.position
		var limit=acos(clampf((.815-center.dot(outward))/maxf(.001,span*radial.length()),-.99,.975))
		var angle=radial.signed_angle_to(target.slide(axis),axis)
		target=target.rotated(axis,clampf(angle,-limit,limit)-angle)
	return target

func reset(k):
	x=slots[k.last]
	start_x=x;prev_idx=-1
	current=k
	for p in pots:
		p.plate=0.
		p.batch=null
		p.dish.root.visible=false
func render(k,dt,full,slow=false):
	if current!=k:reset(k)
	var wide=full or inspect
	var lens=theatre if wide else inset
	if view!=lens:
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view=lens
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	clock=k.time
	var talk=full and k.demo=="" and g.review_grip
	var comparison=talk and story=="plates"
	chen.visible=not comparison
	for arm in arms:
		for part in arm:part.visible=not comparison
	if dining_table:dining_table.visible=talk
	for p in pots:p.base.visible=not talk
	for d in dishes:d.visible=not talk
	for c in cast.values():c.node.visible=false
	if bowl:
		bowl.visible=false
		sticks.visible=false
	for kit in supplies.values():
		kit[0].visible=false;kit[1].visible=false
	if talk:
		dialogue(k)
		return
	if open_book:open_book.visible=false
	var idx=k.last
	var a=clampf(k.age/maxf(.01,k.span),0.,1.)
	var b=k.pans[idx]
	var w=smoothstep(.03,.30,a)*(1.-smoothstep(.86,1.,a))
	var stirring=w if k.action=="stir" else 0.
	var lifting=sin(PI*smoothstep(.27,.91,a)) if k.action=="lift" else 0.
	var adding=k.action in k.ADD
	var pour=sin(PI*smoothstep(.17,.99,a)) if adding else 0.
	var grab=w if adding or k.action in ["serve","chain","lift","stir","slide"] else 0.
	if k.action=="chain":grab=smoothstep(.0,.19,a)*(1.-smoothstep(.94,1.,a))
	# Spring-like deceleration between stations. Reach is gated by proximity.
	var target=slots[idx]
	# Repeating a move on the same burner restarts its clock, not the walk.
	if prev_idx!=idx or k.age<prev_age:
		start_x=x;prev_idx=idx
	prev_age=k.age
	# Animation can render twice between kitchen ticks. Use the slope of
	# the walk curve so a repeated tick can't jolt both shoulders to rest.
	var travel=.34+.068*absf(target-start_x)
	var stride=clampf((k.age+k.carry)/travel,0.,1.)
	x=lerpf(start_x,target,smoothstep(0.,1.,stride))
	var velocity=clampf((target-start_x)*6.*stride*(1.-stride)/travel*.14,-1.,1.)
	var contact=1.-smoothstep(.04,.41,absf(target-x))
	grab*=contact
	var tw=0.
	for i in 4:
		var p=pots[i]
		var state=k.pans[i]
		var shaking=.017*sin(clock*17.)*stirring if idx==i else 0.
		if k.action=="slide" and i==idx:shaking=.275*sin(a*TAU*1.5)*w
		var air=state.turn
		var lift=sin(PI*clampf(air/.39,0.,1.))
		var force=lift*lift*[.88,1.11,1.][clampi(k.turns-1,0,2)]
		var thrust=sin(TAU*clampf(air/.56,0.,1.))*force
		var land=clock-state.jolt
		var recoil=exp(-11.*land)*sin(land*24.) if land>=0. else 0.
		var tilt=smoothstep(.3,.54,a)*(1.-smoothstep(.81,.995,a)) if k.action=="serve" and i==idx else 0.
		p.pan.rotation=Vector3(-thrust*.49+.21*force+tilt*.87,0.,shaking+.17*force)
		# Bring the handle back towards the palm as the pan tips forward.
		if tilt>0. or force>0.:p.pan.basis=Basis(UP,.206*tilt-.10*force)*p.pan.basis
		p.pan.position=Vector3(-.066*force,.25*force-.061*recoil+.32*tilt+.28*absf(shaking),.049*force+.232*thrust+tilt*.48)
		if idx==i:tw=force-.28*recoil
		p.fire.visible=state.flame>0
		p.fire.scale.y=.6+state.flame*.52+.23*sin(clock*29.+i)+2.36*force+recoil
		p.fire.rotation.y=clock*.18+i*1.66
		p.lamp.light_energy=state.flame*.045+.36*force+maxf(0.,recoil)*1.28
		p.rotate=lerpf(p.rotate,state.mix*.48,1.-exp(-dt*11.))
		grains(p,state,k,stirring if i==idx else 0.,lifting if i==idx else 0.,a)
	var walk=absf(velocity)
	# Step into the pour slightly ahead of the wok. The centre burners sit
	# further forward, so matching the pan there requires a deeper lean.
	var lean=0.
	if k.action=="serve":
		lean=smoothstep(.246,.516,a)*(1.-smoothstep(.825,1.,a))*contact
	var step=lean*(.258+pots[idx].base.position.z)
	chen.position=Vector3(x,.022*sin(clock*3.)+.047*walk*absf(sin(clock*15.))+.068*tw,-1.12-.11*grab-.086*tw+step)
	chen.rotation=Vector3(.045+.052*stirring-.041*tw+.122*lean,.18*velocity,-.067*velocity+.032*sin(clock*9.)*stirring)
	if g.review_grip:
		head.rotation=Vector3(.038+.075*stirring-.148*tw+.017*sin(clock*4.),.29*velocity-.076*cos(clock*3.),.047*sin(clock*3.3)+.08*tw)
		eyes.scale.y=.07+.93*smoothstep(.0,.082,absf(fposmod(clock+.5,3.14)-1.57))
		# At the catch he lifts his cheeks, then returns to following the pan.
		var delight=smoothstep(.33,.9,tw)
		eyes.scale.y*=1.-.57*delight
		smile.scale.y=.84+.14*sin(clock*6.3)+.285*delight
		var lp=pots[idx].base.position+pots[idx].pan.transform*pots[idx].grip
		var idle=chen.position+Vector3(.72,.514+.049*sin(clock*5.),.633)
		var left=idle.lerp(lp,grab)
		if k.action=="low":left=idle.lerp(Vector3(target+.59,.178,-.125),contact*w)
		var handle_axis=pots[idx].pan.basis*pots[idx].shaft
		var hinge=grasp_frame(Vector3(.84,.12,-.23),-.23).slerp(grasp_frame(handle_axis,-.41-.38*tw),grab)
		var hold=k.hold if k.action=="chain" else 0.
		var flex=fingers[1].toss_flex(hold,b.turn,b.power,exp(-maxf(.0,clock-b.jolt)*9.))
		var support=Vector2(flex+3.4*lean+1.6*stirring,1.7*tw)*grab
		reach(1,left,hinge,"wok",.59*(1.-grab),clampf(absf(tw),0.,1.),dt,1.,support)
	var sweep=sin(clock*10.)*stirring
	var blade=Vector3(target-.08+.27*sweep,.26+.12*absf(cos(clock*10.))*stirring+.69*lifting,pots[idx].base.position.z-.025+.16*cos(clock*10.)*stirring)
	var rest=chen.position+Vector3(-.75,.702+.052*cos(clock*4.),.81)
	# Raise the forearm while levelling the spoon, leaving the wrist below the face.
	# Fan the spoon inward from the elbow, keeping the grip outside the coat.
	var inside=smoothstep(-.2,1.,sweep)*stirring
	var rgoal=blade+Vector3(-.635-.22*inside,.41-.183*lifting,-.375+.14*inside).normalized()*SPOON_GRIP
	var active=contact*w if k.action in ["stir","lift","serve"] else 0.
	if k.action=="serve":
		var push=smoothstep(.26,.64,a)*(1.-smoothstep(.67,.94,a))
		rgoal+=Vector3(-.07,.045,.34)*push
		blade+=Vector3(.115,.034,.73)*push
	var right=rest.lerp(rgoal,active)
	if pour>0.:right=right.lerp(Vector3(target-.35,.94,-.04),pour*contact)
	var dir=(right-blade).normalized().lerp(Vector3(-.7,.41,-.58),1.-active).normalized()
	spoon.position=right-dir*SPOON_GRIP
	spoon.quaternion=Quaternion(UP,dir)
	scoop.quaternion=spoon.quaternion.inverse()*Quaternion(UP,UP.lerp(dir,.53-.39*lifting).normalized())
	spoon.visible=pour<.06
	jar.visible=not spoon.visible
	jar.rotation.z=-pour*2.37
	jar.position=right-jar.basis.y*.097
	var container=jar
	if adding and k.demo=="" and b.item>=0 and pour>.06:
		pour_food(b.item,right,a,pour,pots[idx].base.position)
		container=supplies[b.item][0]
	if g.review_grip:
		# Both wooden handles use the closed cylindrical grip. Roll around
		# the shaft instead of bending the wrist to compensate for its slope.
		var tool_frame=grasp_frame(dir,.893+.35*lifting)
		var pour_frame=container.basis*Basis(Vector3.DOWN,Vector3.LEFT,Vector3.FORWARD)
		var swap=smoothstep(.0,.40,pour)
		# Load as the blade moves in, soften the return, curl under lifted noodles.
		var drive=cos(clock*10.)*stirring
		var curl=7.6*lifting-2.8*sin(TAU*smoothstep(.27,.91,a))*float(k.action=="lift")
		var effort=Vector2(2.*stirring+5.2*drive+curl+3.8*lean+2.5*pour,2.2*sweep-1.5*lifting)
		reach(0,right,tool_frame.slerp(pour_frame,swap),"cup" if swap>.36 else "wok",.34*sin(swap*PI),.36*stirring,dt,1.-swap,effort*contact)
	if not g.review_grip:
		# Inset follows the working wok. The large panel holds all four
		# hobs still, so the next toss never carries one out of shot.
		follow=lerpf(follow,x,1.-exp(-dt*10.))
		if wide:
			cam.position=Vector3(0.,4.91,5.52)
			cam.look_at(Vector3(0.,.38,.0))
		else:
			inset_cam.position=Vector3(follow,2.58,2.48)
			inset_cam.look_at(Vector3(follow,.34,.0))
			inset.render_target_update_mode=SubViewport.UPDATE_ONCE
		play_audio(k,full)
		return
	var close=0.
	var detail=0.
	if wide and k.demo=="opening":
		close=smoothstep(2.37,4.93,clock)*(1.-smoothstep(9.27,10.95,clock))
		detail=smoothstep(4.2,5.95,clock)*(1.-smoothstep(8.9,10.1,clock))
	elif wide:close=.92
	else:close=.81
	follow=lerpf(follow,x,1.-exp(-dt*6.2))
	var aim=Vector3(follow*close,1.105+.246*close-.069*detail,-.38)
	if k.demo=="opening":aim.y-=.395*smoothstep(14.,17.4,clock)
	cam.position=aim+Vector3(.56*sin(clock*.48)-1.46*detail,2.78-.51*close+.42*detail,8.28-1.54*close-.26*detail)
	if k.demo=="":
		aim.y=1.15
		cam.position=aim+Vector3(.34*sin(clock*.46),2.96,7.25 if wide else 6.81)
	cam.look_at(aim)
	if not wide:inset_cam.global_transform=cam.global_transform
	if not full and k.demo=="":view.render_target_update_mode=SubViewport.UPDATE_ONCE
	play_audio(k,full)

func play_audio(k,full):
	for event in k.events:
		var snd=sounds[event[0]]
		snd.volume_db=(-9. if full else -23.)+(-6. if event[0]=="scrape" else 0.)
		snd.pitch_scale=1.+.055*(k.total_gold%4)
		g.play_effect(snd)
	k.events.clear()
	if not sounds.fry.playing:g.play_effect(sounds.fry)
	sounds.fry.volume_db=-21. if full else (-33. if k.focus>=0 else -80.)
func hide():
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	sounds.fry.stop()
func overlay(ui,k,frame=Rect2(0,0,1280,720)):
	if k.demo=="" and not inspect:return
	var b=k.pans[k.last]
	var scale=frame.size/Vector2(1280,720)
	ui.draw_set_transform(frame.position,0.,scale)
	for i in 4:
		var p=pots[i]
		var state=k.pans[i]
		if state.job.is_empty():continue
		var point=cam.unproject_position(p.base.position+Vector3(0,.42,0))
		var t=clock-state.jolt
		for j in 9:
			var v=fposmod(clock*.63+j*.31,1.)
			var pos=point+Vector2(44.*sin(j*8.1+v*2.)+v*14.,-v*109.)
			ui.draw_circle(pos,5.+v*17.,Color(1.,.89,.73,.093*sin(PI*v)))
		if t<.61 and t>=0 and state.golden:
			var amount=t/.61
			for j in 46:
				var q=Vector2.RIGHT.rotated(j*2.4)
				var s=point+q*Vector2(1.,.62)*(65.+sqrt(amount)*(90.+48.*sin(j*4.)))
				var c=Color(1.,.68+.24*cos(j),.24,1.-amount)
				ui.draw_line(s,s+q*16.*(1.-amount),c,3.,true)
				ui.draw_circle(s,2.6,c)
			ui.draw_arc(point,52.+125.*amount,0.,TAU,80,Color(1.,.78,.25,(1.-amount)*.74),3.,true)
	if k.demo!="" and k.action in ["soy","salt"]:
		var u=k.age/k.span
		var amount=preload("res://season.gd").TYPES[b.style][1 if k.action=="salt" else 2]
		if absf(u-.6)<.26*amount:
			var src=cam.unproject_position(jar.transform*(UP*.29))
			var dst=cam.unproject_position(pots[k.last].base.position+UP*.31)
			for j in 14:
				var v=fposmod(clock*3.+float(j)/14.,1.)
				ui.draw_circle(src.lerp(dst,v)+Vector2((4.+2.*cos(j))*sin(PI*v),-17.*sin(PI*v)),2.5,Color("8a3219" if k.action=="soy" else "ffffff"))
	ui.draw_set_transform(Vector2.ZERO)
