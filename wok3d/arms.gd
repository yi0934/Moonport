extends RefCounted
# Fixed lengths match WokLab/limbs.py. Local -Z runs from wrist/shoulder to elbow.
const ARM=3.
const FORE=2.51
var rig
var sk
var anchor
var upper
var fore
var side
var elbow=Vector3.ZERO
var wrist=Vector3.ZERO
var shoulder=Vector3.ZERO
var last_error=0.
var hits=0
var contacts=0
var angles=[0.,0.,0.,0.,0.]
var obstacles=[]
var pulse=0.
var watch
var squeeze=0.
func _init(g,hand,sign_value):
	side=sign_value
	anchor=hand[2]
	sk=hand[0]
	rig=hand[1]
	angles=rig.angles
	upper=g.model("upper",g)
	fore=g.model("forearm",g)
	for mesh in [fore,upper]:mesh.get_child(0).rotation.x=-PI*.5
	upper.get_child(0).scale=Vector3(.745,1.,.745)
	fore.get_child(0).scale=Vector3(.885,1.,.885)
	# Fitted double-knit cuff covers the joint across the full IK range.
	for band in [[-.134,.26,.35,"762739"],[-.008,.251,.061,"b44132"],[-.072,.264,.021,"f5b850"],[-.267,.263,.02,"f5b850"]]:
		g.disc(fore,Vector3(0,0,band[0]+.064),band[1],band[2],band[3]).rotation.x=PI*.5
	if side<0:
		watch=g.disc(fore,Vector3(0,0,-.47),.267,.216,"322431")
		watch.rotation.x=PI/2.
		for z in [-.36,-.58]:
			g.disc(fore,Vector3(0,0,z),.27,.025,"dc8c35").rotation.x=PI/2.
		g.disc(fore,Vector3(0,.247,-.47),.177,.077,"d49b43")
		g.disc(fore,Vector3(0,.293,-.47),.149,.028,"192338")
		for i in range(-1,2):g.orb(fore,Vector3(.051*i,.315,-.47),Vector3(.011,.012,.053),"6dffff")
func frame(direction):
	var x=Vector3.UP.cross(-direction).normalized()
	if x.length_squared()<.01:x=Vector3.RIGHT
	return Basis(x,(-direction).cross(x).normalized(),-direction)
func wrist_load(g):
	if g.phase=="plate":
		var t=g.clock-g.served_at
		var drive=smoothstep(.12,.8,t)*(1.-smoothstep(1.,1.6,t))
		return Vector2(5.8*drive,side*1.3*drive)
	if side<0:
		var flex=rig.toss_flex(g.wind,g.launch_t,g.power,g.catch_flex/.17)
		if g.launch_t<0. and g.wind<=0.:
			flex+=1.6*g.blade_load+1.1*g.bundle_mass*g.remaining_load
		return Vector2(flex,clampf(-g.speed.z*.42,-2.,2.))
	if g.active>=0:
		var t=g.motion
		return Vector2(3.6*smoothstep(.76,1.46,t)*(1.-smoothstep(1.84,2.47,t)),0.)
	if g.scoop_age>0.:
		var rise=smoothstep(.12,.55,g.scoop_age)
		var release=smoothstep(g.release_at,g.release_at+.55,g.scoop_age)
		var weight=g.bundle_mass*g.remaining_load
		return Vector2(-2.*(1.-rise)+(5.5+2.5*weight)*rise-7.5*release,2.*g.mouse_cook.roll_input)
	if g.launch_t>=0.:return Vector2.ZERO
	var drive=clampf(-g.spoon_v.x/13.,-1.,1.)
	var pressure=clampf(g.blade_load+g.press,0.,1.)
	return Vector2(3.*pressure+(3.5+2.*pressure)*drive,2.2*g.ladle_roll)

func solve(g,dt,move):
	upper.visible=anchor.is_visible_in_tree()
	fore.visible=upper.visible
	if not upper.visible:return
	wrist=g.to_local(anchor.global_transform*rig.wrist)
	# Keep the grip fixed to the prop. In first person the shoulder can
	# follow the reach below the camera, leaving both bones at full length.
	var back=anchor.global_basis*rig.forearm_axis(wrist_load(g),dt)
	elbow=wrist+back.normalized()*FORE
	var home=Vector3(-6.4,.3,6.) if side<0 else Vector3(3.65,.3,8.3)
	var low=Vector3(-.62,-.35,1.) if side<0 else Vector3(.24,-.62,1.)
	var toward_body=low.normalized().lerp((home-elbow).normalized(),.40)
	shoulder=elbow+toward_body.normalized()*ARM
	last_error=maxf(absf(elbow.distance_to(shoulder)-ARM),absf(wrist.distance_to(elbow)-FORE))
	fore.transform=Transform3D(frame((elbow-wrist).normalized()),wrist)
	upper.transform=Transform3D(frame((elbow-shoulder).normalized()),shoulder)
	pulse=lerpf(pulse,move,1.-exp(-dt*18.))
	var handle_up=rig.root.global_basis.x.normalized()*side
	var bend=atan2(handle_up.dot(fore.basis.x),handle_up.dot(fore.basis.y))
	fore.rotate_object_local(Vector3.BACK,clampf(-bend*.64,-.82,.82))
	squeeze=lerpf(squeeze,pulse,1.-exp(-dt*11.))
var origin
func obstacle(a,b,radius):
	var inv=anchor.global_transform.affine_inverse()*origin
	obstacles.append([inv*a,inv*b,radius])
func configure(g):
	origin=g.global_transform
	obstacles.clear()
	if side<0:
		obstacles.append([Vector3(-.78,0,0),Vector3(.71,0,0),.151])
		return
	var grip=g.spoon_grip()
	obstacle(grip*Vector3(-.78,0,0),grip*Vector3(.71,0,0),.151)
	for i in g.vessels.size():
		var vessel=g.vessels[i]
		if i!=g.active or vessel.position.distance_squared_to(anchor.position)>3.8:continue
		if i in [1,2]:
			for half in g.shell[i-1]:
				var h=origin.affine_inverse()*half.global_transform
				obstacle(h*Vector3(0,.016,0),h*Vector3(0,.124,0),.214)
		else:
			var x=g.handle_end(i)
			obstacle(vessel.transform*Vector3(.25,0,0),vessel.transform*Vector3(x,0,0),.097 if g.is_side(i) else .122)
			if i in [0,5,6]:
				obstacle(vessel.transform*Vector3(0,-.19,0),vessel.transform*Vector3(0,.12,0),.31)
func update(g,amount,effort,dt):
	var key="wok" if side<0 else "ladle"
	var split=0.
	if side>0 and g.active>=0 and g.motion>=.46 and g.motion<2.715:
		if g.active in [g.EGG1,g.EGG2]:
			key="egg"
			split=g.peel
		elif g.active in [g.MAIN,g.OTHER]:key="bowl"
		elif g.is_side(g.active):key="tray"
		else:key="bottle"
	configure(g)
	rig.pose(key,clampf(amount,0.,1.),split,squeeze if key in ["wok","ladle"] else 0.,dt,obstacles)
	contacts=rig.contacts
	hits+=contacts
	solve(g,dt,effort)
