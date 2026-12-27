extends RefCounted
# The grip's +X follows the handle. Both cooks read the same posed wrist
# and middle knuckle, including during finger pose transitions.
const Poses=preload("res://kitchen_hands/kitchen_poses.gd")
const RIGHT=preload("res://kitchen_hands/cook_r.gltf")
const LEFT=preload("res://kitchen_hands/cook_l.gltf")
const START=[5,10,15,20,1]
const RADII=[.0087,.0091,.008,.007,.0104]
var root
var sk
var sign_x
var unit
var poses={}
var bones=[]
var rests=[]
var angles=[0.,0.,0.,0.,0.]
var contacts=0
var active=""
var wrist
var sleeve_axis
var wrist_degrees=Vector2.ZERO
const WRIST=0
const MIDDLE_KNUCKLE=11
var ref_pose
var last=[]
var ready=false

func _init(anchor,left,scale_factor):
	sign_x=-1. if left else 1.
	unit=scale_factor
	root=(LEFT if left else RIGHT).instantiate()
	anchor.add_child(root)
	sk=root.find_children("*","Skeleton3D",true,false)[0]
	for n in Poses.NAMES:
		var id=sk.find_bone(n+("_L" if left else "_R"))
		assert(id>=0,"Missing joint "+n)
		bones.append(id)
		rests.append(sk.get_bone_rest(id))
		last.append(sk.get_bone_pose_rotation(id))
	var shader=ShaderMaterial.new()
	shader.shader=preload("res://skin.gdshader")
	shader.set_shader_parameter("hand",true)
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=shader
		mesh.custom_aabb=AABB(Vector3(-.24,-.22,-.25),Vector3(.48,.44,.48))
	for key in Poses.SET:
		var data=Poses.SET[key]
		var m=data.frame
		var q=Basis(rows(m[0]),rows(m[1]),rows(m[2])*sign_x).transposed().orthonormalized()
		var c=rows(data.center)*.001
		var joints=[]
		for v in data.rot:
			joints.append(Quaternion(v[0],sign_x*v[1],sign_x*v[2],v[3]).normalized())
		poses[key]=[Transform3D(q,-(q*c)),joints]
	ref_pose=poses.wok[0]
	pose("wok" if left else "ladle",0.,0.,0.,0.)
	ready=false

func rows(v):
	return Vector3(v[0]*sign_x,v[1],v[2])

# Measure the closest contact of each phalanx with nearby handles or half-shells.
# Only relax a grip if the relaxed fingertip path clears the obstruction.
func pressure(j,rotations,obstacles):
	var base=START[j]
	var at=root.transform*rests[0]
	var depth=-1.
	for k in (3 if j==4 else 4):
		var id=base+k
		at=at*Transform3D(Basis(rotations[k]),rests[id].origin)
		if k==0 and j!=4:continue
		var a=at.origin
		var b=at*rests[id+1].origin
		var r=unit*RADII[j]*(.83 if k==(2 if j==4 else 3) else 1.)
		for shape in obstacles:
			var closest=Geometry3D.get_closest_points_between_segments(a,b,shape[0],shape[1])
			depth=maxf(depth,r+shape[2]-closest[0].distance_to(closest[1]))
	return depth

func pose(key,release,split,load_factor,dt,obstacles=[]):
	var state=poses[key]
	var frame=state[0]
	if split>0.:frame=frame.interpolate_with(poses.egg_split[0],split)
	# The prop is driven by the animation. Never integrate its motion a second time.
	var blend=1.-exp(-maxf(dt,.0001)*43.) if ready and dt>0. else 1.
	ref_pose=ref_pose.interpolate_with(frame,blend)
	root.transform=Transform3D(ref_pose.basis.scaled(Vector3.ONE*unit),ref_pose.origin*unit+Vector3.UP*.085*unit*release)
	contacts=0
	active=key
	for j in 5:
		var amount=clampf(release*1.25-[.0,.06,.14,.22,.035][j],0.,1.)
		var r=[]
		var start=START[j]
		var n=3 if j==4 else 4
		for k in n:
			var id=start+k
			var goal=state[1][id]
			if split>0.:goal=goal.slerp(poses.egg_split[1][id],split)
			if load_factor>0. and amount<.4 and j!=4 and k>0:
				goal=goal.slerp(poses.sticks[1][id],load_factor*(.032 if k==1 else .048))
			var uncurled=poses.relaxed[1][id].slerp(poses.open[1][id],.48)
			r.append(last[id].slerp(goal.slerp(uncurled,amount),blend))
		if not obstacles.is_empty():
			var depth=pressure(j,r,obstacles)
			if depth>-.029:contacts+=1
			if depth>.021:
				var relaxed=[]
				for k in n:relaxed.append(r[k].slerp(poses.open[1][start+k],.21))
				var other=pressure(j,relaxed,obstacles)
				if other<depth-.003:
					var correction=clampf((depth-.018)/(depth-other),0.,1.)
					for k in n:r[k]=r[k].slerp(relaxed[k],correction)
		for k in n:
			var id=start+k
			last[id]=r[k].normalized()
			sk.set_bone_pose_rotation(bones[id],last[id])
		angles[j]=r[1].angle_to(poses.open[1][start+1])
	wrist=root.transform*sk.get_bone_global_pose(bones[WRIST]).origin
	var knuckle=root.transform*sk.get_bone_global_pose(bones[MIDDLE_KNUCKLE]).origin
	sleeve_axis=(wrist-knuckle).normalized()
	ready=true

# Degrees towards the palm and the thumb. Give the wrist more travel
# into a stroke than away from the grip. Filter here, never the grip itself.
func forearm_axis(load:Vector2,dt:float)->Vector3:
	var target=Vector2(clampf(load.x,-3.,8.),clampf(load.y,-2.5,2.5))
	wrist_degrees=wrist_degrees.lerp(target,1.-exp(-dt*24.)) if dt>0. else target
	var palm=(-sign_x*root.basis.x).slide(sleeve_axis).normalized()
	var thumb=sign_x*palm.cross(sleeve_axis)
	var bend=palm*tan(deg_to_rad(wrist_degrees.x))+thumb*tan(deg_to_rad(wrist_degrees.y))
	return (sleeve_axis+bend).normalized()

# Hold, snap, follow through, then absorb the catch. Each release has
# its own clock so even a buffered throw starts a fresh impulse.
static func toss_flex(hold,flight,power,impact):
	var windup=-2.7*smoothstep(0.,.33,hold)
	if flight<0.:return windup+impact*5.5
	var snap=smoothstep(.0,.13,flight)*(1.-smoothstep(.14,.32,flight))
	var settle=smoothstep(.20,.35,flight)*(1.-smoothstep(.36,.56,flight))
	return (-2.7*(1.-smoothstep(.0,.10,flight))+8.*snap-2.1*settle)*power+windup*smoothstep(.32,.64,flight)
