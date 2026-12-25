extends RefCounted
# Each link is a capsule. Bucket its midpoint, then project overlapping pairs.
const N=24
const WIDTH=.068
var near:Array[int]=[]
var bowl=Basis.IDENTITY
var previous=PackedVector3Array()
var contacts=0
var caught=0
var slipped=0
var load_ratio=0.
var scooping=false
var pins={}
var xyz=PackedVector3Array()
var mid=PackedVector3Array()
var links=PackedInt32Array()
var heads:Dictionary[int,int]={}

func _init():
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):near.append(x+64*y+4096*z)

func lift(bundle, spoon:Vector3, rising:bool, tilt:float, speed:float, dt:float):
	if not rising:
		pins.clear()
		scooping=false
	elif not scooping:
		# One scoop per stroke. Only catch segments inside the metal bowl.
		scooping=true
		var candidates=[]
		for s in bundle:
			var best=.53*.53
			var at=-1
			for k in range(3,s.pts.size()-3):
				var d:Vector3=s.pts[k]-spoon
				if d.y<-.29 or d.y>.52:continue
				var r=d.x*d.x+d.z*d.z
				if r<best:
					best=r
					at=k
			if at>=0:candidates.append([best,s,at])
		candidates.sort_custom(func(a,b):return a[0]<b[0])
		for n in mini(15,candidates.size()):
			var s=candidates[n][1]
			var k=candidates[n][2]
			var angle=(s.pts[k+2]-s.pts[k-2]).signed_angle_to(Vector3.RIGHT,Vector3.UP)
			pins[s.mesh]={at=k,angle=angle,age=0.,speed=0.,slide=0.,lane=(n%5-2)*.089,level=n/5}
			caught+=1
	for key in pins.keys():
		var pin=pins[key]
		pin.age+=dt
		var imbalance=absf(pin.at-11.5)/9.
		var friction=.18+.055*pin.level+.14*absf(sin(pin.angle*5.))
		if pin.age>friction:
			pin.speed+=dt*(1.5+imbalance*4.8+absf(tilt)*6.+speed*.27)
			pin.slide+=pin.speed*dt
		if pin.slide>.72+.12*pin.level:
			pins.erase(key)
			slipped+=1
	load_ratio=lerpf(load_ratio,pins.size()/15.,1.-exp(-dt*15.))

func drape(pin, k:int, spoon:Vector3, end:Vector3, tilt:float)->Vector3:
	# Longer tail pulls the contact point toward the shorter end.
	var along=(k-pin.at)*.132+signf(11.5-pin.at)*pin.slide
	var edge=absf(along)
	var arc=minf(edge,.64)
	var theta=pin.angle+.54*sin(along*3.)+.68*pin.slide+tilt
	var drop=maxf(0.,edge-.64)
	var y=.117+.072*pin.level+.67*arc*arc-drop*.96
	var offset=Vector3(signf(along)*(arc+.09*sin(drop*4.)),y,pin.lane).rotated(Vector3.UP,theta)
	var draped=spoon+bowl*offset
	draped.y-=drop*.18
	return draped.lerp(end,.72*smoothstep(.76,2.1,edge))

func support(p:Vector3, origin:Vector3)->Vector3:
	var v=bowl.transposed()*(p-origin)
	var r2=v.x*v.x+v.z*v.z/0.7744
	if r2<.36:v.y=maxf(v.y,.083+.71*r2)
	return origin+bowl*v

func separate(bundle):
	contacts=0
	heads.clear()
	var size=bundle.size()*N
	xyz.resize(size)
	mid.resize(size)
	links.resize(size)
	for i in bundle.size():
		var pts:PackedVector3Array=bundle[i].pts
		for k in N:xyz[i*N+k]=pts[k]
	for i in size:
		if i%N==N-1:continue
		var m=(xyz[i]+xyz[i+1])*.5
		mid[i]=m
		var cell=Vector3i((m*4.).floor())
		var id=cell.x+cell.y*64+cell.z*4096
		for offset in near:
			var j:int=heads.get(id+offset,-1)
			while j>=0:
				if i/N!=j/N and m.distance_squared_to(mid[j])<.061:
					resolve(i,j)
				j=links[j]
		links[i]=heads.get(id,-1)
		heads[id]=i
	previous=xyz.duplicate()
	for i in bundle.size():
		bundle[i].pts=xyz.slice(i*N,(i+1)*N)

func resolve(i:int,j:int):
	var a=xyz[i]
	var b=xyz[i+1]
	var c=xyz[j]
	var d=xyz[j+1]
	if absf(mid[i].y-mid[j].y)>WIDTH+.5*(absf(a.y-b.y)+absf(c.y-d.y)):return
	var pair=Geometry3D.get_closest_points_between_segments(a,b,c,d)
	var diff:Vector3=pair[0]-pair[1]
	var dist=diff.length()
	if dist>=WIDTH:return
	var normal=diff/dist if dist>.00001 else Vector3.UP
	var u=clampf((pair[0]-a).dot(b-a)/maxf(.000001,a.distance_squared_to(b)),0.,1.)
	var v=clampf((pair[1]-c).dot(d-c)/maxf(.000001,c.distance_squared_to(d)),0.,1.)
	var push=normal*((WIDTH-dist)*.86/(2.-2.*(u*(1.-u)+v*(1.-v))))
	# Friction transfers a little tangential travel between touching strands.
	if previous.size()==xyz.size():
		var relative=(mid[i]-mid[j])-(previous[i]+previous[i+1]-previous[j]-previous[j+1])*.5
		push-=relative.slide(normal).limit_length(push.length()*.37)
	xyz[i]+=push*(1.-u)
	xyz[i+1]+=push*u
	xyz[j]-=push*(1.-v)
	xyz[j+1]-=push*v
	contacts+=1
