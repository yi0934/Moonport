extends RefCounted
var g
var view
var actors=[]

func group(parent,p=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n
func block(parent,p,sz,c):
	var m=BoxMesh.new()
	m.size=sz
	return g.piece(parent,m,p,c)
func ball(parent,x,y,z,w,h,d,c):
	return g.orb(parent,Vector3(x,y,z),Vector3(w,h,d),c)
var rail
func neon(root,p,size,col):
	var m=block(root,p,size,col)
	m.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func _init(game):
	g=game
	view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(1280,196)
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	g.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.position=Vector3(0,2.9,16)
	cam.look_at(Vector3(0,1.59,0))
	cam.fov=12.08
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe7fa")
	env.ambient_light_energy=.63
	cam.environment=env
	for j in 2:
		var sun=DirectionalLight3D.new()
		view.add_child(sun)
		sun.rotation_degrees=Vector3(-44 if j==0 else -24,-32 if j==0 else 145,0)
		sun.light_color=Color("ffe5bd" if j==0 else "89daff")
		sun.light_energy=1.16 if j==0 else 1.85
	block(view,Vector3(0,-.08,-4),Vector3(44,.15,19),"56445c").material_override.roughness=.97
	block(view,Vector3(0,3,-9),Vector3(44,8,.5),"23233b")
	for i in range(-9,10):
		var x=i*2.25
		block(view,Vector3(x,1.5,-8.68),Vector3(2.05,2.8,.1),"372940")
		for j in 3:
			block(view,Vector3(x-.6+.6*j,1.63,-8.58),Vector3(.52,2.12,.07),["bd6954","3b7086","83608c","de925a"][posmod(i,4)])
		block(view,Vector3(x,2.67,-8.38),Vector3(2.2,.46,.6),"773048" if i%2 else "27485b")
		block(view,Vector3(x,2.41,-8.21),Vector3(2.14,.046,.39),"ffc684")
		ball(view,x+1,2.02,-8,.19,.31,.19,"ff5938")
		g.disc(view,Vector3(x+1,1.7,-8),.102,.08,"ffd47b")
		block(view,Vector3(x,0,-3),Vector3(.017,.01,11),"392d49")
	for i in range(-8,9):
		var x=i*2.25
		var tint=["65fff2","ff839f","8b98ff"][posmod(i,3)]
		neon(view,Vector3(x,2.23,-8.1),Vector3(1.82,.058,.08),tint)
		neon(view,Vector3(x-.9,1.39,-8.1),Vector3(.045,1.7,.08),tint)
		if i%2==0:
			block(view,Vector3(x,1.2,-7.88),Vector3(1.26,2.34,.54),"162445")
			neon(view,Vector3(x,1.65,-7.56),Vector3(1.02,.63,.05),"289db1")
			neon(view,Vector3(x,.67,-7.56),Vector3(.87,.09,.05),"ffba69")
			var sign=Label3D.new()
			view.add_child(sign)
			sign.font=g.font
			sign.font_size=42
			sign.pixel_size=.01
			sign.text="合成餐" if i%4 else "月港"
			sign.position=Vector3(x,1.64,-7.47)
	for j in [-1,1]:
		neon(view,Vector3(0,.023,-3.6+j*.38),Vector3(39,.015,.028),"6be5da")
	rail=group(view,Vector3(-16,.53,-5.4))
	block(rail,Vector3.ZERO,Vector3(2.85,.64,.72),"30335f")
	neon(rail,Vector3(0,.17,.38),Vector3(2.65,.12,.03),"6be5ff")
	for j in [-1,1]:neon(rail,Vector3(j*1.23,-.18,.38),Vector3(.21,.09,.03),"ff7060")
	for i in 6:block(view,Vector3(0,.002,-1.1*i),Vector3(36,.01,.027),"392d49")
var annex
func reset():
	if is_instance_valid(annex):annex.queue_free()
	annex=group(view)
	var gear=g.service.line.gear
	if 4 in gear:
		for x in [-4.15,4.15]:
			block(annex,Vector3(x,.46,-1.31),Vector3(6.6,.18,.66),"b8603d")
			block(annex,Vector3(x,.92,-1.59),Vector3(6.6,.47,.16),"803729")
			for dx in [-2.8,2.8]:block(annex,Vector3(x+dx,.38,-1.54),Vector3(.18,1.2,.18),"442235")
			neon(annex,Vector3(x,.46,-.96),Vector3(6.5,.036,.03),"ffbf4c")
	if 7 in gear:
		for x in [-7.8,7.8]:
			neon(annex,Vector3(x,1.4,-1.8),Vector3(1.28,2.44,.22),"ffb450")
			block(annex,Vector3(x,1.4,-1.62),Vector3(1.16,2.3,.2),"842c29")
			var sign=Label3D.new()
			annex.add_child(sign)
			sign.font=g.font
			sign.font_size=48
			sign.pixel_size=.014
			sign.text="招\n牌"
			sign.position=Vector3(x,1.41,-1.48)

	for a in actors:a.node.queue_free()
	actors.clear()
func spawn(a):
	var id=a.id
	var n=group(view)
	var skin=["ffc49b","ffbc8c","ffd5ab","da926f"][id%4]
	if id in [3,20,21,23,26]:skin="85e9dc"
	var hair=["392336","663836","392739","192840","9b4e30","382331","4a2935"][id%7]
	if id in [0,11,17,22]:hair="dccec0"
	var coat=["ca4854","228e92","ffc13f","6454ab","f7e5c3","5073bb","ff8a34","517077","e64e75","6dcbbd"][id%10]
	var kind=g.service.line.career.kind(id)
	if kind>0:
		coat=["","912532","7f40a6","438bea","ad3221"][kind]
		if kind>=3:skin="8cf4fc" if kind==3 else "ff9357"
	var trim=["ffdf87","ffc44b","f9efe5"][id%3]
	var dark="302037"
	var shadow=ball(n,0,.02,0,.53,.013,.27,"33273f")
	shadow.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var body=group(n)
	var head=group(body,Vector3(0,1.65,0))
	if kind>0:
		var tint=["","ffe196","f6adff","95fbff","ffcb62"][kind]
		for j in [-1,0,1]:
			var jewel=ball(head,j*.155,.55-.05*abs(j),.15,.086,.135-.033*abs(j),.081,tint)
			jewel.rotation.z=-.45*j
		g.disc(head,Vector3(0,.45,0),.389,.078,tint)
	var arms=[]
	var legs=[]
	var eyes=[]
	for d in [-1,1]:
		var leg=group(n,Vector3(d*.15,.67,0))
		legs.append(leg)
		g.disc(leg,Vector3(0,-.24,0),.105,.48,"272945",.135)
		ball(leg,0,-.53,.065,.144,.115,.21,coat)
		ball(leg,0,-.59,.068,.15,.059,.218,"fff0ce")
		var arm=group(body,Vector3(d*.327,1.114,0))
		arms.append(arm)
		ball(arm,0,-.163,0,.123,.235,.137,coat)
		g.disc(arm,Vector3(0,-.345,0),.11,.068,trim)
		ball(arm,0,-.453,.01,.106,.13,.108,skin)
		ball(arm,-d*.082,-.425,.062,.054,.073,.055,skin)
		ball(head,d*.501,-.027,0,.094,.127,.089,skin)
		ball(head,d*.495,-.035,.069,.047,.064,.026,"ed8977")
		var eye=group(head,Vector3(d*.192,-.043,.429))
		eyes.append(eye)
		ball(eye,0,0,0,.049,.079,.04,"291b2b")
		ball(eye,-.014,.031,.036,.015,.018,.009,"ffffff")
		ball(head,d*.291,-.128,.371,.074,.032,.028,"f17c6e")
		ball(head,d*.19,.077,.43,.065,.016,.016,hair).rotation.z=-d*.16
		if id in [2,5,7,11,12,17,21,23]:
			var rim=TorusMesh.new()
			rim.inner_radius=.135
			rim.outer_radius=.16
			g.piece(head,rim,Vector3(d*.19,-.044,.477),dark).rotation.x=PI/2
			g.beam(head,Vector3(0,-.035,.48),Vector3(d*.051,-.035,.48),.014,dark)
		if id in [8,14,22,29]:
			ball(head,d*.446,.281,-.087,.203,.198,.206,hair)
			ball(head,d*.443,.24,.106,.086,.072,.038,trim)
		if id in [3,20,21,23,26]:
			g.beam(head,Vector3(d*.26,.34,0),Vector3(d*.39,.604,0),.023,skin)
			ball(head,d*.39,.604,0,.066,.067,.064,trim)
	ball(body,0,.886,0,.385,.429,.278,coat)
	g.disc(body,Vector3(0,.625,0),.343,.083,coat,.365).scale.z=.73
	g.disc(body,Vector3(0,1.195,0),.282,.143,trim,.247)
	for j in 3:ball(body,0,.749+j*.135,.274,.028,.028,.024,trim)
	if id in [6,13,19,25,28]:
		ball(body,0,.969,-.256,.422,.437,.22,"904532")
		for d in [-1,1]:ball(body,d*.219,1.01,.198,.047,.234,.037,"683545")
	ball(head,0,0,0,.526,.493,.466,skin)
	ball(head,0,.122,-.087,.553,.487,.503,hair)
	for j in 6:
		var x=(j-2.5)*.154
		ball(head,x,.315+.046*sin(j*1.4+id),.356-x*x*.98,.139,.179,.126,hair).rotation.z=.32*sin(id+1.)
	if id in [1,4,6,9,10,13,18,19,25,27]:
		ball(head,0,.426,-.026,.57,.273,.515,coat)
		ball(head,0,.357,.351,.52,.059,.335,coat)
		ball(head,0,.505,.461,.087,.088,.026,trim)
	if id in [8,29]:
		for j in 5:ball(head,.423+.085*cos(j*TAU/5),.262+.085*sin(j*TAU/5),.291,.055,.055,.03,"fff0e1")
		ball(head,.423,.262,.32,.048,.048,.034,"ffbc31")
	var mouth=ball(head,0,-.166,.442,.065,.026,.024,"6a2936")
	var bag=group(body,Vector3(-.47,.67,.27))
	g.disc(bag,Vector3.ZERO,.184,.3,"fff0cd",.218)
	g.disc(bag,Vector3(0,.133,0),.235,.067,"d84832")
	bag.visible=false
	actors.append({"meshes":n.find_children("*","MeshInstance3D",true,false),"opacity":1.,"node":n,"guest":a,"body":body,"head":head,"arms":arms,"legs":legs,"eyes":eyes,"mouth":mouth,"bag":bag,"exit":-1.,"happy":false})
func leave(guest,happy,tasting=false):
	for a in actors:
		if a.guest.token==guest.token:
			a["tasting"]=tasting
			a.exit=0.
			a.happy=happy
func update(dt):
	rail.position.x=fposmod(g.clock*3.8,41.)-20.
	for a in actors.duplicate():
		var b=a.guest
		var n=a.node
		var t=b.time
		var u=clampf(t/b.walk,0.,1.)
		var at=t-b.walk
		var step=1.-smoothstep(.83,1.,u)
		var dx=[-5.6,2.55,5.6,5.6][b.seat]
		var x=(b.seat-(g.service.line.seats-1)*.5)*15.66/g.service.line.seats
		var z=-5.7*(1.-u)
		var yaw=-atan2(dx,5.7)*step
		x+=dx*(1.-u)
		var wave=smoothstep(-.08,.25,at)*(1.-smoothstep(.74,1.18,at))
		var talk=wave
		var nod=0.
		if a.exit>=0:
			a.exit+=dt
			var tasting=a.get("tasting",false)
			var v=clampf((a.exit-1.22)/.62 if tasting else (a.exit-.46)/1.38,0.,1.)
			nod=sin(PI*minf(1.,a.exit/.48))*(.36 if a.happy else -.21)
			wave=0.
			talk=1. if tasting and a.exit<1.23 else 0.
			at=a.exit
			a.bag.visible=tasting or a.happy
			a.bag.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.22,a.exit))
			step=smoothstep(0.,.24,v)
			yaw=signf(dx)*2.19*step
			if tasting and not a.happy:yaw+=.28*sin(a.exit*14.)*(1.-step)
			x+=dx*v
			z=-6.*v
			t=a.exit
			if v>=1.:
				actors.erase(a)
				n.queue_free()
				continue
		n.visible=t>=0.
		if t<0.:continue
		n.position=Vector3(x,0,z)
		n.rotation.y=yaw
		var swing=sin(t*13.5)
		a.body.position.y=.057*absf(swing)*step+.014*sin(3.*t)
		a.body.rotation.z=.041*swing*step+.018*sin(2.*t)
		var impatient=b.left<b.max*.22 and a.exit<0
		if impatient:wave=.62*maxf(0.,sin(t*2.))
		a.head.rotation.x=nod+.118*wave*sin(at*8.)+.04*sin(2.4*t)
		a.head.rotation.y=(.33*sin(t*3.1) if impatient else 0.)-.105*(b.seat-1)+.084*sin(2.*t)
		a.mouth.scale.y=.022+talk*.045*absf(sin(at*16.))
		for j in 2:
			var d=2*j-1
			a.eyes[j].scale.y=.07 if fmod(t+b.id*.33,3.13)<.109 else 1.
			a.legs[j].position.y=.67+step*.12*maxf(0.,d*cos(t*13.5))
			a.legs[j].rotation.x=-d*.64*swing*step
			a.arms[j].rotation.x=d*.68*swing*step-.12
			a.arms[j].rotation.z=d*(.27+.035*sin(t*3.))
			if j==1:a.arms[j].rotation.z+=wave*(2.05+.32*sin(at*15.))
			if j==0 and a.happy:a.arms[j].rotation.x=-.67
		var fade=smoothstep(0.,.15,u) if a.exit<0 else 1.-smoothstep(1.57,1.84,a.exit)
		n.scale=Vector3.ONE*(.917 if b.id in [1,4,6,9,10,13,18,19,25,27] else .96)
		if a.opacity!=fade:
			for mesh in a.meshes:mesh.transparency=1.-fade
			a.opacity=fade


