extends RefCounted
# Grains share a draw call, not a transform. Eulerian density controls lateral pressure.
const N=7600
const W=32
var mm:MultiMesh
var draw:MultiMeshInstance3D
var data:PackedFloat32Array
var rest:PackedVector3Array
var pos:PackedVector3Array
var vel:PackedVector3Array
var bond:PackedFloat32Array
var noise:PackedFloat32Array
var bed:PackedFloat32Array
var density:PackedFloat32Array
var pressure:PackedVector3Array
var plate:PackedVector3Array
var travel:PackedFloat32Array
var spin:PackedFloat32Array
var topping:Array=[]
var released=PackedByteArray()
var delay=PackedFloat32Array()
var flight=PackedFloat32Array()
var bulk=PackedVector3Array()
var depth=PackedFloat32Array()
var last_time=-1.
var neighbours=PackedFloat32Array()
var launched=false
var poured=false
var served=false
static var initial=[]
func _init(g,mesh):
	draw=MultiMeshInstance3D.new()
	g.food.add_child(draw)
	mm=MultiMesh.new()
	draw.multimesh=mm
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=N
	mm.custom_aabb=AABB(Vector3(-4,-2,-4),Vector3(12,10,9))
	var rng=RandomNumberGenerator.new()
	rng.seed=428
	neighbours.resize(W*W)
	density.resize(W*W)
	bulk.resize(W*W)
	depth.resize(W*W)
	released.resize(N)
	delay.resize(N)
	flight.resize(N)
	pressure.resize(W*W)
	if not initial.is_empty():
		rest=initial[0]
		plate=initial[1]
		bond=initial[2]
		noise=initial[3]
		bed=initial[4]
		travel=initial[5]
		data=initial[6]
		pos.resize(N)
		vel.resize(N)
		spin.resize(N)
		if not data.is_empty():mm.buffer=data
		draw.scale=Vector3.ONE*.76
		return
	for i in N:
		var d=sqrt(rng.randf())
		var a=i*2.399963
		var z=rng.randf()
		var b=rng.randf()
		var p=Vector3(d*cos(a),0,d*sin(a))
		var h=sqrt(1.-d*d)
		rest.append(Vector3(p.x*.546,.06+.366*z*h,.546*p.z))
		var r=1.455*d+.052*sin(a*13.)
		var point=Vector3(r*cos(a),0,r*sin(a))
		point.y=.087+(g.mound(point.x,point.z)-.087)*pow(z,.61)+.048*(b-.32)
		plate.append(point)
		pos.append(Vector3.ZERO)
		vel.append(Vector3.ZERO)
		bond.append(.56+.44*b)
		noise.append(b)
		spin.append(0.)
		bed.append(z)
		travel.append(.35*clampf(.49-.49*p.z+.11*sin(6.*p.x+3.*p.z)+.08*sin(12.*p.z)+.12*(b-.5),.01,.99))
		var basis=Basis(Vector3.UP,TAU*rng.randf())*Basis(Vector3.RIGHT,PI*.5+rng.randf_range(-.67,.67))*Basis(Vector3.UP,TAU*b)
		basis=basis*Basis.from_scale(Vector3(rng.randf_range(.90,1.10),rng.randf_range(.65,.875),rng.randf_range(.89,1.075)))
		mm.set_instance_transform(i,Transform3D(basis,rest[i]))
		var hue=Color("fffcf2").lerp(Color("ffbd55"),pow(rng.randf(),1.4))
		if i%7==0:hue=Color("ffbf59")
		if i%14==0:hue=Color("c87326")
		mm.set_instance_color(i,hue.darkened(.088*(1.-z)))
	data=mm.buffer
	initial=[rest,plate,bond,noise,bed,travel,data]
	draw.scale=Vector3.ONE*.76
func add(index:int,part:int):
	var a=index*2.399963
	var d=.04+1.369*sqrt(fmod(.18+index*.558947,1.))
	a+=.33*sin(13.*index)
	if part==1:
		a=(index-14)*2.39996+.7
		d=.23+.91*sqrt((index-14.)/6.)
	var p=Vector3(d*cos(a),0,d*sin(a))
	topping.append([p,Vector3.ZERO,Vector3.ZERO,0.,part,0.])
func tick(g,dt:float):
	join_transfer()
	var t:float=g.elapsed_item(g.MAIN)
	var source:Transform3D=g.food.transform.affine_inverse()*g.vessels[g.MAIN].transform
	if t<-.42:draw.transform=source.scaled_local(Vector3.ONE*.79)
	if data.is_empty():
		for j in g.portions.size():
			var item=g.portions[j]
			g.flight(item[0],Transform3D.IDENTITY,item[1],item[2],j)
		return
	if g.phase=="plate" and not grains.is_empty() and poured:
		dish_step(g,dt)
		return
	if g.phase=="cook" and ClassDB.class_exists("WokSoftRods") and ClassDB.class_has_method("WokSoftRods","mix_food"):
		granular(g,dt,t,source)
		return
	var toss:bool=g.launch_t>=0.
	var impulse:bool=toss and not launched
	launched=toss
	var cooking:bool=g.phase=="cook"
	var plate_t:float=g.clock-g.served_at if g.phase=="plate" else -1.
	var spoon:Vector3=g.pan.transform.affine_inverse()*g.tool
	var push:Vector3=g.spoon_v.limit_length(7.)
	var stirring:bool=g.active<0 and cooking and not toss and spoon.y<1.03 and (g.stir>0. or g.press>.1 or g.lift>.2)
	var drive:Vector3=Vector3(-g.speed.x*.94-g.pos.x*2.4,0,-g.speed.z*.9)
	var power:float=g.power
	var h:float=minf(.035,dt)
	if t>=-.42 and not served:
		draw.transform=Transform3D.IDENTITY
		if plate_t>=0:
			settle(plate_t)
		else:
			if not poured:
				pour(t,g.vessels[g.MAIN].transform,g.food.transform.affine_inverse(),h)
				poured=t>.51
			move(h,spoon,push,drive,stirring,impulse,toss,power,g.press,g.launch_t)
		mm.buffer=data
	# Soft contacts for peeled prawns and curds, lighter scallions can overlap.
	neighbours.fill(0.)
	for j in topping.size():
		if not g.portions[j][0].visible:continue
		var item_pos:Vector3=topping[j][1]
		var x=int(16.+item_pos.x*6.)
		var z=int(16.+item_pos.z*6.)
		if x<3 or x>28 or z<3 or z>28:continue
		var cell=z*W+x
		var weight:float=1.9 if topping[j][4]==1 else (.14 if topping[j][4]==6 else .85)
		for row in range(-2,3):
			for col in range(-2,3):
				neighbours[cell+row*W+col]+=weight*maxf(.0,1.-.156*(row*row+col*col))
	for j in topping.size():
		var info:Array=topping[j]
		var item=g.portions[j]
		var node:MeshInstance3D=item[0]
		var id:int=item[2]
		var since:float=g.elapsed_item(id)
		var home:Vector3=info[0]
		var part:int=info[4]
		var large:bool=part==1
		var r:float=home.length_squared()
		var fill:float=smoothstep(.0,.57,t)
		var floor_y:float=.106+.18*r+(.09 if large else .0)
		var y:float=lerpf(floor_y,.61-.055*r+(.098 if large else .022)+.046*sin(j*4.),fill)
		var p:Vector3=info[1]
		var v:Vector3=info[2]
		var target:Vector3=home*(.68+.32*fill)+Vector3.UP*y
		if (g.fraction(id,j)<1. if id in [g.EGG1,g.EGG2] else since<.38):
			var local:Transform3D=item[1]
			local.origin=target
			g.flight(node,Transform3D.IDENTITY,local,id,j)
			info[1]=node.position
			continue
		if plate_t>=0:
			target=home
			target.y=g.mound(target.x,target.z)+(.019 if large else (.012 if part==6 else -.012))+.035*sin(j*81.)
			target.z+=1.38*sin(PI*smoothstep(.31,.97,plate_t))
			p=p.lerp(target,1.-exp(-h*10.))
			info[3]=move_toward(info[3],0.,h*9.)
		else:
			if impulse:info[5]=clampf(.11+.063*p.z+noise[j]*.13,.06,.32)
			if toss and g.launch_t<info[5]:
				v.z=-(2.42+.82*power)*clampf(1.4+p.z,.0,1.)
				v.y=maxf(v.y,-v.z*.46*maxf(-p.z,0.))
			elif toss and last_time<info[5]:
				var vy=4.65+power*(3.03+2.63*noise[j])-(.32 if large else .0)
				v=Vector3(-p.x*.25+1.55*sin(j*2.4),minf(vy,14.*(.51+.34*power-info[5])),-p.z*2.1+1.22*cos(j*1.27)+.67)
			if not toss:
				var gap=Vector2(p.x-spoon.x,p.z-spoon.z).length()
				if stirring and gap<.7:
					v+=Vector3(push.x,2.2+push.y*.25,push.z)*h*(3.8 if large else 6.2)
					info[3]+=h*(3.+noise[j]*5.)
				var cell=int(16.+p.z*6.)*W+int(16.+p.x*6.)
				var current:Vector3=bulk[cell] if cell>=0 and cell<bulk.size() else Vector3.ZERO
				var pull=Vector3(-p.x,0,-p.z)*(1.68+maxf(0.,p.length_squared()-1.45)*7.)
				var shove=Vector3(neighbours[cell-1]-neighbours[cell+1],0,neighbours[cell-W]-neighbours[cell+W])
				v+=(drive+pull+(current*.75-v)*4.3+shove.limit_length(4.)*4.6)*h
			else:info[3]+=h*6.4
			v.y-=h*28.
			p+=v*h
			var xz=Vector2(p.x,p.z).limit_length(1.68)
			p.x=xz.x
			p.z=xz.y
			var floor_h=.082+.192*xz.length_squared()
			var pile=depth[int(16.+p.z*6.)*W+int(16.+p.x*6.)]
			var surface=floor_h+pile*(.68+.32*noise[j])+(.079 if large else .021)
			if t<.0:surface=maxf(surface,.092+.19*xz.length_squared()+(.082 if large else .016))
			if p.y<surface:
				p.y=surface
				v.y=0.
				if not toss:info[3]=move_toward(info[3],0.,h*5.)
		info[1]=p
		info[2]=v
		node.visible=true
		node.position=p
		node.basis=Basis(Vector3.UP,.38*info[3])*Basis(Vector3.RIGHT,.59*sin(info[3]))*item[1].basis
	last_time=g.launch_t

# Each kernel slides to the lip, then leaves the vessel in world space.
func pour(t:float,source:Transform3D,inv:Transform3D,dt:float):
	for i in N:
		if released[i]>=2:continue
		var a=rest[i]
		var b=noise[i]
		var f=t+.286-travel[i]
		var lip=Vector3(a.x*.74-.064,.08+.19*a.y,.502+.064*b)
		if f<0.:
			var q=smoothstep(-.134,0.,f)
			pos[i]=inv*(source*(a.lerp(lip,q)*(.79+.21*q)))
			continue
		if released[i]==0:
			released[i]=1
			pos[i]=source*lip
			var fan=sin(12.*a.x+9.*a.z)
			vel[i]=Vector3(-1.32+1.92*a.x+.46*fan+.77*(b-.5),-1.38-.87*b,1.81+2.36*a.z+.51*fan+1.48*(bed[i]-.5))
			spin[i]=14.*(b-.5)
		var v=vel[i]
		v.y-=24.*dt
		var p=pos[i]+v*dt
		var local=inv*p
		if local.y<.09+.194*(local.x*local.x+local.z*local.z)+minf(.47,density[int(16.+clampf(local.z,-2.,2.)*6.)*W+int(16.+clampf(local.x,-2.,2.)*6.)]*.005)*bed[i] or t>.49:
			released[i]=2
			pos[i]=local.clamp(Vector3(-1.96,.04,-1.96),Vector3(1.96,2.7,1.96))
			vel[i]=Vector3(v.x*.43,.22+b*.61,v.z*.44)
		else:
			pos[i]=p
			vel[i]=v
			var k=i*16
			data[k+3]=local.x
			data[k+7]=local.y
			data[k+11]=local.z
func settle(t:float):
	var f=smoothstep(.31,1.13,t)
	for i in N:
		var p=pos[i].lerp(plate[i],f)
		p.z+=(1.13+.42*noise[i])*sin(PI*f)
		var k=i*16
		data[k+3]=p.x
		data[k+7]=p.y
		data[k+11]=p.z
	served=t>=1.13

func move(dt:float,spoon:Vector3,push:Vector3,drive:Vector3,stirring:bool,impulse:bool,toss:bool,power:float,press:float,phase:float):
	density.fill(0.)
	bulk.fill(Vector3.ZERO)
	for i in N:
		if not poured and released[i]!=2:continue
		var p=pos[i]
		var cell=int(16.+p.z*6.)*W+int(16.+p.x*6.)
		if p.y>.23+.194*(p.x*p.x+p.z*p.z)+depth[cell]:continue
		density[cell]+=1.
		bulk[cell]+=vel[i]
	for z in range(2,30):
		for x in range(2,30):
			var k=z*W+x
			var dx=density[k-1]-density[k+1]+.4*(density[k-2]-density[k+2])
			var dz=density[k-W]-density[k+W]+.4*(density[k-W*2]-density[k+W*2])
			pressure[k]=Vector3(dx,0,dz).limit_length(80.)
			var total=density[k]*2.+density[k-1]+density[k+1]+density[k-W]+density[k+W]
			bulk[k]=(bulk[k]/maxf(1.,density[k])).limit_length(4.)
			bulk[k].y=0.
			depth[k]=lerpf(depth[k],minf(.76,total*.00152),minf(1.,dt*15.))
	var drag=exp(-dt*4.25)
	var duration=.51+.34*power
	var sweep=Vector3(push.x,0,push.z).limit_length(6.)
	for i in N:
		var k=i*16
		var p=pos[i]
		if not poured and released[i]!=2:
			if released[i]==0:
				data[k+3]=p.x
				data[k+7]=p.y
				data[k+11]=p.z
			continue
		var v=vel[i]
		var b=noise[i]
		var layer=bed[i]
		var cell=int(16.+p.z*6.)*W+int(16.+p.x*6.)
		var r=p.x*p.x+p.z*p.z
		var base=.049+.194*r
		var in_air=p.y>base+depth[cell]+.085
		if impulse:
			# A wave of rice starts to climb the back wall before the pan pulls back.
			delay[i]=duration*clampf(.22+.113*p.z+.062*(b-.5)+.045*sin(p.x*6.+p.z*5.),.10,.455)
			bond[i]*=.64
		if toss and phase<delay[i]:
			var ramp=clampf(phase/.078,.0,1.)
			v.z=-ramp*(2.95+power*1.13)*clampf(p.z+1.61,.0,1.)
			v.x*=drag
			v.y=maxf(.0,.415*v.z*p.z)
		elif toss and last_time<delay[i]:
			# Stronger strokes lift more of the bed. Some loose grains fall short.
			var speed=(4.18+5.14*power)*(.46+.36*layer+.31*b+.116*sin(i*14.3))
			var vf=minf(speed,14.6*(duration-delay[i]+.018))
			v=Vector3(-.51*p.x+1.5*sin(i*6.77)+.31*sin(5.*p.z),vf,(-p.z*2.18+.64+1.15*sin(4.78*i)+.41*cos(p.x*4.)))
			spin[i]=(b-.5)*20.+4.
			bed[i]=clampf(.9-.82*layer+.13*(b-.5),.02,.98)
		elif not in_air and (not toss or phase>delay[i]+.13):
			var glue=bond[i]
			var drift=pressure[cell]*(.053+.047*(1.-glue))-Vector3(p.x,0,p.z)*(1.72+maxf(0.,r-1.77)*12.)
			var stick=minf(1.,dt*glue*10.)
			v.x=lerpf(v.x,bulk[cell].x,stick)*drag+(drive.x+drift.x)*dt
			v.z=lerpf(v.z,bulk[cell].z,stick)*drag+(drive.z+drift.z)*dt
			if stirring:
				var sx=p.x-spoon.x
				var sz=p.z-spoon.z
				var gap=sx*sx+sz*sz
				if gap<.47 and p.y>spoon.y-.69:
					var force=(1.-gap/.47)*dt
					bond[i]=maxf(0.,glue-force*(3.6+press*7.))
					var leading=clampf(.56+.53*(sweep.x*sx+sweep.z*sz),.09,1.)
					var scoop=force*leading
					v.x+=(sweep.x*6.+sx*(18.+42.*press))*scoop*(.77+b*.42)
					v.z+=(sweep.z*6.+sz*(18.+42.*press))*scoop
					v.y+=scoop*(maxf(0.,push.y)*8.+45.-press*62.)*(.81+layer*.74)
					spin[i]+=scoop*(push.x+push.z)*11.
			spin[i]*=drag
		v.y-=dt*28.
		p+=v*dt
		var r2=p.x*p.x+p.z*p.z
		if r2>3.96:
			var ratio=1.99/sqrt(r2)
			p.x*=ratio
			p.z*=ratio
			v.x*=-.32
			v.z*=-.32
			r2=3.96
		var floor_y=.049+.194*r2
		var surface=floor_y+depth[cell]*layer+.023*b
		if p.y<surface:
			p.y=maxf(floor_y,lerpf(p.y,surface,minf(1.,dt*32.)))
			if v.y< -3.:
				v.x+=.96*(b-.5)
				v.z+=.95*(layer-.5)
				bond[i]*=.86
			v.y=maxf(0.,-v.y*.083)
		if absf(spin[i])>.15:
			var a=spin[i]*dt
			var c=cos(a)
			var s=sin(a)
			for j in 3:
				var u=data[k+j]
				data[k+j]=c*u-s*data[k+j+4]
				data[k+j+4]=s*u+c*data[k+j+4]
		pos[i]=p
		vel[i]=v
		data[k+3]=p.x
		data[k+7]=p.y
		data[k+11]=p.z


# Native grain packet. Each plane has CAP entries, followed by three bonds per grain.
const CAP=7840
const HEAD=12
const RADII=[.126,.186,.116,.066,.138,.089,.039,.071,.067]
const HEIGHTS=[.067,.111,.068,.041,.069,.064,.034,.056,.067]
const INVERSE=[.29,.071,.16,.48,.115,.34,.91,.53,.57]
var native_buffer=ClassDB.class_exists("WokSoftRods") and ClassDB.class_has_method("WokSoftRods","rice_buffer")
var grains=PackedVector3Array()
var debug_counts=Vector3.ZERO

# Solve the grains concurrently with presenting the last complete packet.
# The worker never touches scene nodes or the live grain array. Join before
# the next step, serving, replacing the pan, or unloading the extension.
var transfer_task=-1
var solved:PackedVector3Array
func solve_packet(packet):
	solved=ClassDB.class_call_static("WokSoftRods","mix_food",packet)

func join_transfer():
	if transfer_task<0:return
	WorkerThreadPool.wait_for_task_completion(transfer_task)
	transfer_task=-1
	grains=solved
	solved=PackedVector3Array()
	if grains[6].x==2.:pushed+=int(grains[11].z)
	else:finish_step()

func dispatch():
	transfer_task=WorkerThreadPool.add_task(solve_packet.bind(grains),true,"Wok grain integration")

# Quantize vessel transfers to the solver's 120 Hz clock. Fractional time
# carries over instead of occasionally triggering a full third iteration.
var transfer_debt=0.
func transfer_delta(dt):
	var due=dt+transfer_debt
	if due<1./120.:return dt
	var step=roundi(due*120.)/120.
	transfer_debt=due-step
	return step

func granular(g,dt,t,source):
	if data.is_empty():data.resize(16*N) # Headless renderer supplies no GPU buffer.
	var spoon:Vector3=g.pan.transform.affine_inverse()*g.tool
	var tossing=g.launch_t>=0.
	var stir=g.active<0 and not tossing and spoon.y<1.04 and (g.stir>0 or g.press>.1 or g.lift>.2)
	if grains.is_empty():
		grains.resize(HEAD+CAP*7)
		grains[2]=spoon
	grains[0]=Vector3(dt,g.launch_t,g.power)
	grains[1]=grains[2]
	grains[2]=spoon
	grains[3]=Vector3(float(stir),g.press,0)
	grains[4]=Vector3(-g.speed.x*.94-g.pos.x*2.4,0,-g.speed.z*.9)
	var in_pan=t>=-.45 or pouring or poured
	if in_pan:
		draw.transform=Transform3D.IDENTITY
		if not poured:
			if not pouring:fill_bowl(source)
			frame_for(source,1)
			grains[0].x=transfer_delta(dt)
	grains[3].z=float(in_pan)
	grains[5]=Vector3(float(in_pan),1.+g.mouse_cook.flick if g.mouse_cook.reach>0. else 0.,float(tossing and not launched))
	launched=tossing
	for j in topping.size():
		var info=topping[j]
		var item=g.portions[j]
		var node=item[0]
		var part=info[4]
		var id=item[2]
		var a=HEAD+N+j
		var since=g.elapsed_item(id)
		var egg=part==5
		var frac=g.fraction(id,j) if egg else (since+.245-fmod(j*.382,1.)*.19)/.32
		if frac<=0. or since<-.25:
			grains[a+CAP*2]=Vector3.ZERO
			node.visible=false
			continue
		var pose:Transform3D=item[1]
		var land:Vector3=info[0]*(.46 if egg else .68)
		if egg:land.x+=-.39 if id==g.EGG1 else .39
		land.y=.17+.23*land.length_squared()+(.49 if in_pan else 0.)
		if not egg and frac<1.:
			pose.origin=land
			g.flight(node,Transform3D.IDENTITY,pose,id,j)
			continue
		if grains[a+2*CAP].x<=0:
			grains[a]=land
			grains[a+CAP]=Vector3(.26*sin(j),-.4,.17*cos(j))
			grains[a+3*CAP]=Vector3.ZERO
		var scale_factor=clampf(pose.basis.get_scale().x,.58,1.18)
		if part==1:scale_factor=1.
		var r=RADII[part]*scale_factor*clampf(frac,.14,1.)
		grains[a+CAP*2]=Vector3(r,INVERSE[part],r*RADII[part]/HEIGHTS[part])
		node.visible=true
	# The unbroken egg is a flat body until individual curds are released.
	for i in 2:
		var a=HEAD+N+topping.size()+i
		var r=.435*sqrt(1.-g.broken[i])
		if not g.entered.has(i+1) or r<.03:
			grains[a+2*CAP]=Vector3.ZERO
			continue
		if grains[a+2*CAP].x<=0:
			grains[a]=g.pan.transform.affine_inverse()*g.wet_eggs[i].position
			grains[a+CAP]=Vector3.ZERO
		grains[a+2*CAP]=Vector3(r,.042,r*r/.078)
	if in_pan and native_buffer:
		# Vessel transforms remain current even while the next solve is in flight.
		draw_food(g,dt,in_pan,source)
		dispatch()
		return
	grains=ClassDB.class_call_static("WokSoftRods","mix_food",grains)
	finish_step()
	draw_food(g,dt,in_pan,source)

func finish_step():
	if pouring:
		if grains[11].x==0:
			pouring=false
			poured=true
			grains[6]=Vector3.ZERO
	debug_counts=grains[7]

func draw_food(g,dt,in_pan,carrier):
	var plating=g.phase=="plate"
	if in_pan and native_buffer:
		data=ClassDB.class_call_static("WokSoftRods","rice_buffer",data,grains,carrier)
		mm.buffer=data
	elif in_pan:
		for i in N:
			var a=HEAD+i
			var k=i*16
			if released[i]==3:
				pos[i]=carrier*grains[a] if grains[a+3*CAP].z==-10. else grains[a]
				var speed=grains[a+CAP*3].x
				if absf(speed)>.18:
					var angle=dt*speed
					var cs=cos(angle)
					var sn=sin(angle)
					for j in 3:
						var u=data[k+j]
						data[k+j]=cs*u-sn*data[k+j+4]
						data[k+j+4]=sn*u+cs*data[k+j+4]

			data[k+3]=pos[i].x
			data[k+7]=pos[i].y
			data[k+11]=pos[i].z
		mm.buffer=data
	for j in topping.size():
		var a=HEAD+N+j
		if grains[a+CAP*2].x<=0:continue
		var info=topping[j]
		var item=g.portions[j]
		info[1]=carrier*grains[a] if grains[a+3*CAP].z==-10. else grains[a]
		info[2]=grains[a+CAP]
		info[3]=grains[a+CAP*3].y
		var node=item[0]
		node.position=info[1]
		var tilt=.22 if info[1].y<.84 else .86
		if plating and grains[a+CAP*3].z!=-10.:
			# A prawn resting high on a heap is no longer airborne.
			tilt=lerpf(.13,.79,smoothstep(.42,3.8,absf(info[2].y)))
		node.basis=Basis(Vector3.UP,.48*info[3])*Basis(Vector3.RIGHT,tilt*sin(info[3]))*item[1].basis
		if info[4]==5:node.scale*=maxf(.01,g.fraction(item[2],j))
	for i in 2:
		var a=HEAD+N+topping.size()+i
		if grains[a+2*CAP].x>0:
			g.wet_eggs[i].position=carrier*grains[a] if not plating or grains[a+3*CAP].z==-10. else grains[a]
			if not plating:g.wet_eggs[i].position=g.pan.transform*grains[a]


var pouring=false
var saved=PackedVector3Array()
var frozen=false
var centre=Vector2.ZERO
var spread=0.
var pre_plate_mesh=PackedFloat32Array()
var crossed_lip=PackedByteArray()
var pending_grains=PackedInt32Array()
var waiting=0
var cleared_at=-1.

# Chunky ingredients roll over the curved lip on their outer edge. Turn
# part of their downward speed inward once, then let the contact solver
# carry the whole descent. No destination or final pose is imposed.
func roll_over_lip(aim:float,t:float,dt:float):
	# Split the stream with the curved back of the spatula. Only inspect
	# grains still in the wok. No decimation or changes to solver substeps.
	var cursor=waiting
	while cursor>0:
		cursor-=1
		var id=pending_grains[cursor]
		var k=HEAD+id
		if grains[k+3*CAP].z==-10.:continue
		waiting-=1
		pending_grains[cursor]=pending_grains[waiting]
		var speed=grains[k+CAP]
		var incoming=speed.length()
		var skew=grains[k].x-aim
		speed.x-=skew*minf(2.42,incoming*.80)
		speed.z+=(noise[id]-.5)*1.38
		grains[k+CAP]=speed.limit_length(incoming)
	for j in topping.size():
		var a=HEAD+N+j
		if crossed_lip[j] or grains[a+2*CAP].x<=0.:continue
		if grains[a+3*CAP].z==-10.:
			# The broad blade holds back chunks while grains slide past it.
			# Ease out the support during the finishing stroke. The solver
			# still carries each piece over the rim and onto the rice.
			var part=topping[j][4]
			var edge=1.68+.19*sin(float(j)*1.72)
			var backstop=smoothstep(edge-.45,edge-.16,grains[a].z+.26*grains[a].x*grains[a].x)
			var release=1.61+.15*sin(float(j)*2.74)
			if (part==5 or part==6) and j%3==0:release-=.57
			var load=backstop*smoothstep(.36,.80,t)*(1.-smoothstep(release-.15,release,t))
			if load>0.:
				var velocity=grains[a+CAP]
				# Project contact against the spoon in wok space, just as
				# for the bowl. Its edge frees the sides before the centre.
				var contact=grains[a]
				var stop=edge-.26*contact.x*contact.x
				contact.z-=maxf(0.,contact.z-stop)*load
				grains[a]=contact
				velocity.z-=maxf(0.,velocity.z+14.*dt)*load
				grains[a+CAP]=velocity
			continue
		crossed_lip[j]=1
		var v=grains[a+CAP]
		if v.y>=0.:continue
		var offset=grains[a].x-aim
		var width=grains[a+2*CAP].x
		var speed=v.length()
		var roll=clampf(width*4.6,.14,.85)
		var spin=sin(grains[a+3*CAP].y+float(j)*2.4)
		v.x-=offset*minf(2.45,speed*.93)*(.86+.41*roll)
		v.z+=spin*minf(2.55,speed*.85)-1.08*grains[a].z
		v.y+=minf(5.1,speed)*(1.32+.37*roll+.23*spin)
		grains[a+CAP]=v.limit_length(speed)

func back_to_wok():
	join_transfer()
	served=false
	cleared_at=-1.
	if saved.is_empty():return
	grains=saved
	saved=PackedVector3Array()
	data=pre_plate_mesh
	pre_plate_mesh=PackedFloat32Array()
	mm.buffer=data
	frozen=false
	pushed=0
var pushed=0
var pitch_angle=0.
var previous=Vector3.ZERO
func frame_for(container:Transform3D,mode):
	var tilt=atan2(container.basis.y.z,container.basis.y.y)
	grains[6]=Vector3(mode,0,0)
	grains[8]=previous
	grains[9]=container.origin
	grains[10]=Vector3(pitch_angle,tilt,0)
	previous=container.origin
	pitch_angle=tilt

func fill_bowl(source:Transform3D):
	pouring=true
	previous=source.origin
	pitch_angle=atan2(source.basis.y.z,source.basis.y.y)
	if native_buffer:
		var seed_rng=RandomNumberGenerator.new()
		seed_rng.randomize()
		grains[6].y=float(seed_rng.randi()&0xffffff)
		grains=ClassDB.class_call_static("WokSoftRods","prepare_bowl",grains)
		released.fill(3)
		return
	var id=0
	var rng=RandomNumberGenerator.new()
	rng.randomize()
	var grid={}
	for y in range(24):
		for z in range(-17,18):
			for x in range(-17,18):
				var cell=Vector3i(x,y,z)
				var q=Vector3(cell)*.034
				var r=Vector2(q.x,q.z).length()
				if r>.54 or .034*y<3.25*pow(maxf(0.,r-.4),2.) or .034*y>.61-1.55*r*r:continue
				var a=HEAD+id
				grains[a]=q+Vector3(0,-.136,0)
				grains[a+CAP]=Vector3.ZERO
				grains[a+2*CAP]=Vector3(.0168,1.,.0168)
				grains[a+3*CAP]=Vector3(0,0,-10)
				released[id]=3
				var n=0
				var patch=.37+.45*sin(17*q.x+7*q.z)*cos(18*q.z-12*q.y)
				for axis in [Vector3i.LEFT,Vector3i.DOWN,Vector3i.FORWARD]:
					if grid.has(cell+axis) and rng.randf()>.18:
						grains[HEAD+4*CAP+id*3+n]=Vector3(grid[cell+axis],.066,patch+rng.randf_range(-.19,.39))
						n+=1
				grid[cell]=id
				id+=1
				if id==N:return
	assert(false,"bowl lattice too small")

func dish_step(g,dt):
	if frozen:return
	if saved.is_empty():
		saved=grains.duplicate()
		pre_plate_mesh=data.duplicate()
		pending_grains.resize(N)
		for i in N:pending_grains[i]=i
		waiting=N
		crossed_lip.resize(topping.size())
		crossed_lip.fill(0)
		previous=Vector3.ZERO
		pitch_angle=0.
		grains[2]=g.blade
		for i in CAP:
			var a=HEAD+i
			if grains[a+CAP*2].x>0:grains[a+CAP*3].z=-10.
	grains[0]=Vector3(transfer_delta(dt),-1,0)
	grains[1]=grains[2]
	grains[2]=g.blade
	frame_for(g.pan.transform,2)
	if not native_buffer:
		grains=ClassDB.class_call_static("WokSoftRods","mix_food",grains)
		pushed+=int(grains[11].z)
	roll_over_lip(g.plate_aim,g.clock-g.served_at,grains[0].x)
	draw_food(g,dt,true,g.pan.transform)
	# Leaving the wok and coming to rest are different events. The last
	# pieces still need a full flight and contact pass before we bake light.
	if cleared_at<0. and g.clock-g.served_at>1. and grains[11].x==0:
		cleared_at=g.clock
	if cleared_at>=0. and g.clock-cleared_at>.61 and g.clock-g.served_at>2.55:
		frozen=true
		shade_plate()
		mm.buffer=data
	elif native_buffer:dispatch()

# Contact darkening from the actual top surface, leaving rice tips glossy.
func shade_plate():
	if native_buffer and ClassDB.class_has_method("WokSoftRods","shade_rice"):
		data=ClassDB.class_call_static("WokSoftRods","shade_rice",data,grains,Transform3D.IDENTITY)
		centre=Vector2.ZERO
		spread=0.
		for i in N:
			var point=grains[HEAD+i]
			pos[i]=point
			centre+=Vector2(point.x,point.z)/N
			spread+=(point.x*point.x+point.z*point.z)/N
		return
	var height=PackedFloat32Array()
	height.resize(64*64)
	centre=Vector2.ZERO
	spread=0.
	for i in CAP:
		var m=grains[HEAD+2*CAP+i]
		if m.x<=0:continue
		var q=grains[HEAD+i]
		var cell=64*clampi(int(32+q.z*13),3,60)+clampi(int(32+q.x*13),3,60)
		height[cell]=maxf(height[cell],q.y+m.x*m.x/m.z)
		if i<N:
			centre+=Vector2(q.x,q.z)/N
			spread+=(q.x*q.x+q.z*q.z)/N
		else:
			var extent=mini(3,ceili(m.x*13))
			for z in range(-extent,extent+1):
				for x in range(-extent,extent+1):
					var k=cell+64*z+x
					if x*x+z*z<=extent*extent:height[k]=maxf(height[k],q.y+.04)
	for i in N:
		var q=grains[HEAD+i]
		pos[i]=q
		var cell=64*clampi(int(32+q.z*13),3,60)+clampi(int(32+q.x*13),3,60)
		var shadow=0.
		for offset in [-64,64,1,-1,-63,63,-65,65]:
			shadow+=clampf((height[cell+offset]-q.y-.04)*7.,0.,1.)*.125
		for channel in 3:
			var j=i*16+12+channel
			data[j]*=1.-shadow*(.39+channel*.09)
