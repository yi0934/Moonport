extends RefCounted
# Fixed lengths match WokLab/limbs.py. Local -Z runs from wrist/shoulder to elbow.
const ARM=3.
const FORE=2.51
const DIGITS=["Index","Middle","Ring","Little","Thumb"]
var sk
var anchor
var upper
var fore
var side
var chains=[]
var elbow=Vector3.ZERO
var wrist=Vector3.ZERO
var shoulder=Vector3.ZERO
var last_error=0.
var hits=0
var contacts=0
var angles=[0.,0.,0.,0.,0.]
var last_pole=Vector3.ZERO
var obstacles=[]
var pulse=0.
var watch
var squeeze=0.
var opposition=0.
func _init(g,hand,sign_value):
	side=sign_value
	anchor=hand[2]
	sk=hand[0]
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
	for j in 5:
		var links=[]
		for k in 3:
			var id=sk.find_bone(DIGITS[j]+str(k+1))
			var rest=sk.get_bone_global_rest(id)
			var last=rest * Vector3(0,[.18,.188,.176,.151,.185][j],0)
			if k<2:last=sk.get_bone_global_rest(sk.find_bone(DIGITS[j]+str(k+2))).origin
			links.append([id,rest,rest.affine_inverse()*last,sk.get_bone_rest(id)])
		chains.append(links)
func frame(direction):
	var x=Vector3.UP.cross(-direction).normalized()
	if x.length_squared()<.01:x=Vector3.RIGHT
	return Basis(x,(-direction).cross(x).normalized(),-direction)
func solve(dt,move,active):
	upper.visible=anchor.is_visible_in_tree()
	fore.visible=upper.visible
	if not upper.visible:return
	wrist=anchor.global_transform*Vector3(.49,.28,0)
	# Reach with the shoulder girdle when the counter is beyond neutral reach.
	var home=Vector3(side*7.34,2.34,3.69) if side<0 else Vector3(3.65,2.3,8.3)
	if side>0:
		var reach=1.-smoothstep(-.9,2.25,wrist.z)
		home=home.lerp(wrist+Vector3(.25,-.36,5.62),reach)
	var to=home-wrist
	var distance=clampf(to.length(),2.36,ARM+FORE-.19)
	var aim=to.normalized()
	shoulder=wrist+aim*distance
	var hint=Vector3(side*1.42,-.48,-.18) if side<0 else Vector3(1.14,lerpf(.35,-.85,smoothstep(-.7,2.1,wrist.z)),.6)
	var pole=hint.slide(aim).normalized()
	if last_pole!=Vector3.ZERO:
		pole=last_pole.lerp(pole,1.-exp(-dt*15.)).slide(aim).normalized()
	last_pole=pole
	var u=(FORE*FORE-ARM*ARM+distance*distance)/(2.*distance)
	elbow=wrist+aim*u+pole*sqrt(maxf(0.,FORE*FORE-u*u))
	last_error=maxf(absf(elbow.distance_to(shoulder)-ARM),absf(wrist.distance_to(elbow)-FORE))
	fore.transform=Transform3D(frame((elbow-wrist).normalized()),wrist)
	upper.transform=Transform3D(frame((elbow-shoulder).normalized()),shoulder)
	pulse=lerpf(pulse,move,1.-exp(-dt*18.))
	var handle_up=anchor.global_basis.y
	var bend=atan2(handle_up.dot(fore.basis.x),handle_up.dot(fore.basis.y))
	fore.rotate_object_local(Vector3.BACK,clampf(-bend*.64,-.82,.82))
	squeeze=lerpf(squeeze,pulse,1.-exp(-dt*11.))
func obstacle(a,b,radius):
	var inv=anchor.global_transform.affine_inverse()
	obstacles.append([inv*a,inv*b,radius])
func configure(g):
	obstacles.clear()
	if side<0:
		obstacles.append([Vector3(-.78,0,0),Vector3(.71,0,0),.151])
		return
	var grip=g.spoon_grip()
	obstacle(grip*Vector3(-.78,0,0),grip*Vector3(.71,0,0),.151)
	for i in g.vessels.size():
		var vessel=g.vessels[i]
		if vessel.position.distance_squared_to(anchor.position)>3.8:continue
		if i in [1,2]:
			for half in g.shell[i-1]:
				var h=half.global_transform
				obstacle(h*Vector3(0,.076,0),h*Vector3(0,.15,0),.179)
		else:
			var x=g.handle_end(i)
			obstacle(vessel.transform*Vector3(.25,0,0),vessel.transform*Vector3(x,0,0),.122)
			if i in [0,5,6]:
				obstacle(vessel.transform*Vector3(0,-.19,0),vessel.transform*Vector3(0,.12,0),.31)
# Capsule/capsule intersection in palm space, on all three phalanges.
func collides(a,b,r):
	for shape in obstacles:
		var pts=Geometry3D.get_closest_points_between_segments(a,b,shape[0],shape[1])
		if pts[0].distance_squared_to(pts[1])<pow(r+shape[2],2):return true
	return false
func pose(j,q,spread,apply):
	var parent=sk.get_bone_global_rest(1)
	var finger=chains[j]
	for k in 3:
		var link=finger[k]
		var rest=link[1]
		var rot=Basis(Vector3.RIGHT,-side*q*([.21,.91,.86][k]+squeeze*[-.036,-.028,.127][k]))
		if j==4:
			rot=Basis(Vector3.BACK,q*[.16,.21,.34][k])*Basis(Vector3.RIGHT,-side*q*[.075,.165,.325][k])
		if k==0 and j==4:
			rot=Basis(Vector3.BACK,-opposition*.038)*Basis(Vector3.UP,-side*opposition*.025)*rot
		if k==0:rot=Basis(Vector3.UP,spread)*rot
		var transform=parent*link[3]
		var local=rest.basis.inverse()*rot*rest.basis
		transform.basis=transform.basis*local
		if apply:
			sk.set_bone_pose_rotation(link[0],(link[3].basis*local).get_rotation_quaternion())
		elif collides(transform.origin,transform*link[2],[.089,.093,.086,.074,.104][j]*(.9 if k==2 else 1.)):
			return true
		parent=transform
	return false
func update(g,amount,effort,dt):
	var cracking=side>0 and g.active in [1,2]
	var peel=g.peel if cracking else 0.
	opposition=lerpf(opposition,(0. if cracking else 1.-amount),1.-exp(-dt*20.))
	solve(dt,effort,peel)
	if not fore.visible:return
	configure(g)
	contacts=0
	for j in 5:
		var release=clampf(amount*1.29-[.0,.09,.16,.22,.04][j],0.,1.)
		var spread=-side*((j-1.5)*(.046*release+.095*peel) if j<4 else -.13*release+.12*peel)
		if j<4:spread-=side*(-.079 if j<2 else .079)*peel
		var goal=lerpf(1.04+.046*pulse+.032*j,.18+.054*j,release)
		if j==4:goal=lerpf(.135,-.42,release)
		if cracking and g.motion>.716 and g.motion<2.46:
			goal+=[-.13,.03,.08,-.12,-.16][j]*peel
		var high=goal
		var low=minf(goal,.025 if j!=4 else -.46)
		if pose(j,goal,spread,false):
			contacts+=1
			hits+=1
			for step in 7:
				var mid=(low+high)*.5
				if pose(j,mid,spread,false):high=mid
				else:low=mid
			goal=low
		var rate=[30.,34.,31.,26.,26.][j]
		angles[j]=lerpf(angles[j],goal,1.-exp(-dt*rate)) if goal>angles[j] or release>.1 else maxf(goal,angles[j]-dt*8.5)
		pose(j,angles[j],spread,true)



