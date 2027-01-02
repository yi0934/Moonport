extends RefCounted
var g
var cursor=Vector2(-100,-100)
var origin=Vector2.ZERO
var dragging=-1
var layout_only=false
var charging=false
var travel=0.
var velocity=0.
var sweep=0.
var hover=-1
# Keep pose and stirring separate. Brief pauses must not count as strokes.
var reach=0.
var quiet=1.
var depth=0.
var aim=Vector2.ZERO
var armed=false
var segment=0.
var flick=0.
var scoop=0.
var scoop_x=0.
var roll_input=0.
var roll_target=0.
var climb=0.
var drift=0.
var last_up=-1.
var upward_samples=0
var up_start=0.
var lift_distance=0.
var lift_speed=0.
func measure_lift():
	lift_distance=minf(205.,climb)
	lift_speed=clampf(climb/maxf(.045,last_up-up_start),0.,1150.)
func lift_height():
	var distance=clampf((lift_distance-38.)/135.,0.,1.)
	var speed=smoothstep(100.,850.,lift_speed)
	return .34+distance*.79+speed*(.29+.44*distance)
func release_spoon():
	roll_target=0.
	roll_input=0.
	flick=0.
	scoop=0.
	climb=0.
	drift=0.
	velocity=0.
	travel=0.
	sweep=0.
	reach=0.
	quiet=1.
	depth=0.
	segment=0.
	armed=false
	g.chef.buffered=0.

func _init(game):
	g=game
func reset():
	g.counter.finish(false)
	g.seasoning.cancel()
	charging=false
	g.wind=0.
	dragging=-1
	release_spoon()
	hover=-1
func rim():
	var points=PackedVector2Array()
	for j in 64:
		var a=TAU*j/64.
		points.append(g.project(g.pan.transform*Vector3(2.34*cos(a),1.27,2.34*sin(a))))
	return points
func inside(p):
	if dragging>=0 and g.burners.arranged:return g.burners.hit(p)>=0
	return p.y<613 and (g.service.mode!="order" or p.y>202) and Geometry2D.is_point_in_polygon(p,rim())
func source(p):
	if g.close_cam>.035 or g.grip_test>.01:return -1
	var best=1.
	var result=-1
	for k in g.counter.available():
		if not g.service.line.career.usable(k):continue
		var id=g.station_id(k)
		var delta=(p-g.station_label(k)).abs()
		if delta.x<= (41 if g.is_side(id) and id in g.entered else 22) and delta.y<=11:return k
		for i in ([1,2] if k==11 else [id]):
			var pos=g.project(g.storage[i].origin)
			var radius=Vector2(45,35)
			if k in [8,9]:radius=Vector2(55,39)
			elif k==11:radius=Vector2(27,24)
			elif k in [0,1,10]:
				pos.y-=14
				radius=Vector2(36,51)
			var v=(p-pos)/radius
			if v.length_squared()<best:
				best=v.length_squared()
				result=k
	return result
func space(pressed):
	if pressed:
		if g.phase=="cook" and g.has_food() and not g.tossed_pending and not charging:
			charging=true
			g.wind=0.
	elif charging:
		charging=false
		g.toss()
		g.wind=0.
func input(e):
	if e is InputEventMouseMotion:
		cursor=e.position
		if dragging in g.pantry.METERED and not layout_only:
			if g.burners.arranged:
				var dest=g.burners.hit(cursor)
				if dest!=g.burners.pouring:
					g.seasoning.cancel()
					g.burners.pouring=dest
				if dest>=0:g.seasoning.holding=dragging
			elif inside(cursor):g.seasoning.start(dragging)
			else:g.seasoning.cancel()
		if g.phase=="plate" and g.service.mode=="order" and not g.service.mentor.split_shift() and cursor.y<195 and cursor.x>=177 and cursor.x<1107:
			g.service.line.focus=g.service.line.slot_at(cursor.x)
		if not g.pantry.ready():return
		hover=source(cursor)
		if dragging<0 and g.phase=="cook" and g.launch_t<0:
			if scoop>0. and g.bundle_count>0 and g.remaining_load<.02 and g.scoop_age>.54 and absf(e.relative.x)>1.:
				scoop=0.
				climb=0.
				drift=0.
			if scoop>0.:
				roll_target=clampf(roll_target-e.relative.x/88.,-1.,1.)
				if e.relative.y<0. and drift<10. and g.clock-last_up<.17:
					climb-=e.relative.y
					last_up=g.clock
					measure_lift()
				if e.relative.y>0.:
					drift+=e.relative.y
					if drift>26. and scoop<1.40:
						scoop=0.
						climb=0.
				return
			if not inside(cursor):
				climb=0.
				drift=0.
				armed=false
				segment=0.
				g.chef.buffered=0.
				return
			# Reject the part of a stroke spent crossing the counter.
			var dx=e.relative.x
			if not armed and not inside(cursor-e.relative):
				armed=true
				return
			armed=true
			var center=g.project(g.pan.transform*Vector3(0,1.27,0))
			var radius=maxf(50.,absf(g.project(g.pan.transform*Vector3(2.34,1.27,0)).x-center.x))
			aim=Vector2(clampf((cursor.x-center.x)/(radius*.70),-1.,1.),clampf((cursor.y-center.y)/(radius*.56),-1.,1.))
			if g.noodles and g.active<0 and g.MAIN in g.entered and g.elapsed_item(g.MAIN)>.36:
				if e.relative.y>1. or g.clock-last_up>.16 or climb==0.:
					upward_samples=0
					climb=0.
					drift=0.
				if e.relative.y<0.:
					if upward_samples==0:up_start=g.clock
					upward_samples+=1
					last_up=g.clock
					climb-=e.relative.y
				drift+=absf(dx)
				if (upward_samples>=2 or climb>=85.) and climb>=38. and climb>drift*1.32 and absf(aim.x)<.98:
					measure_lift()
					scoop=1.62
					roll_input=0.
					roll_target=0.
					scoop_x=clampf(aim.x*1.23,-.99,.99)
					drift=0.
					return
			if is_zero_approx(dx):return
			segment=dx if dx*segment<0. else segment+dx
			if absf(segment)<1.5:return
			if g.active>=0:
				g.chef.buffered=clampf(g.chef.buffered+segment,-40.,40.)
				g.chef.buffer_until=g.clock+.13
			else:travel+=segment
			segment=0.
		return
	if not e is InputEventMouseButton:return
	cursor=e.position
	if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if g.pantry.ready():g.adjust_fire(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		g.counter.disarm()
		dragging=-1
		g.seasoning.cancel()
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	if not e.pressed:
		g.counter.disarm()
		var k=dragging
		dragging=-1
		if k<0 or not g.pantry.ready():return
		if g.burners.arranged:
			g.burners.drop_at(k,cursor)
			return
		if layout_only:
			g.pantry.message("这份已下料，按退格键可撤回")
			return
		if origin.distance_to(cursor)>10 and inside(cursor):
			if k in g.pantry.METERED:
				g.seasoning.start(k)
				g.seasoning.finish(k)
				return
			g.pantry.pick=k
			g.pantry.drop()
		else:
			if k in g.pantry.METERED:g.seasoning.cancel()
			g.pantry.message("已取消，拖进锅里松开才下料")
		return
	if g.service.screen!="":
		g.service.home.click(g.service,cursor)
		return
	if cursor.x<190 and cursor.y<85:g.key_down(KEY_ESCAPE);return
	if g.phase=="plate":
		if g.service.mode=="order":g.service.line.tap(cursor)
		elif cursor.y>620 and cursor.x>990:g.key_down(KEY_ENTER)
		elif cursor.y>620 and cursor.x<240:g.key_down(KEY_R)
		return
	if cursor.y>=630:
		if cursor.x<210:g.key_down(KEY_BACKSPACE)
		elif cursor.x>1050:g.key_down(KEY_ENTER)
		return
	if g.service.mode=="order" and cursor.y<195 and cursor.x>=177 and cursor.x<1107:
		var line=g.service.line
		if g.service.mentor.split_shift():return
		var seat=line.slot_at(cursor.x)
		var guest=line.guest_at(seat)
		if guest and g.burners.owner(guest.token)>=0:
			g.service.celebrate("这位客人在 %d 号灶"%(g.burners.owner(guest.token)+1))
			return
		line.focus=seat
		if guest:g.seasoning.marked=guest.token
		return
	if g.seasoning.holding>=0:return
	var k=source(cursor)
	if k<0:return
	# Rice and noodles share the cooking slot, but still occupy separate
	# places on the counter. A used vessel can be rearranged for the next dish.
	layout_only=not g.burners.arranged and g.pending(g.pantry.vessel(k))
	if layout_only and g.active in g.counter.ids(k):return
	g.timeout=0.
	g.service.msg=""
	origin=cursor
	dragging=k
	g.counter.arm(k)
	release_spoon()
func tick(dt):
	var dx=travel
	travel=0.
	if g.phase!="cook" or dragging>=0 or g.launch_t>=0:
		release_spoon()
		return
	if g.active>=0:
		scoop=0.
		climb=0.
		drift=0.
		flick=0.
		velocity=0.
		reach=0.
		quiet=1.
		return
	if scoop>0.:
		roll_input=lerpf(roll_input,roll_target,1.-exp(-dt*17.))
		if drift>26. and scoop<1.40:scoop=0.
		scoop=maxf(0.,scoop-dt)
		if scoop==0.:climb=0.
		velocity=0.
		reach=0.
		quiet=1.
		flick=0.
		g.chef.buffered=0.
		return
	if g.chef.buffered!=0.:
		if g.clock<=g.chef.buffer_until:dx+=g.chef.buffered
		g.chef.buffered=0.
	quiet+=dt
	if absf(dx)>.01:
		quiet=0.
		if dx*velocity<0.:velocity*=.06
	# Integrate distance using a time-based filter even for low-polling mice.
	var decay=exp(-dt*32.)
	velocity=clampf(velocity*decay+dx*(1.-decay)/maxf(.001,dt),-2300.,2300.)
	if quiet>.075:velocity=0.
	flick=move_toward(flick,smoothstep(355.,850.,absf(velocity)),dt*18.)
	reach=1.-smoothstep(.095,.265,quiet)
	if reach>0.:
		sweep=aim.x
		depth=aim.y
	else:
		sweep=0.
		depth=0.
func draw():
	if dragging<0 or g.counter.moving:return
	var ui=g.get_node("HUD/Panel")
	g.counter.draw_hold(ui)
	if layout_only:return
	var valid=inside(cursor)
	var color=Color("6dfbc4" if valid else "ffd377")
	if not g.burners.arranged:
		var line=rim()
		line.append(line[0])
		ui.draw_polyline(line,color,4,true)
	var pos=Vector2(clampf(cursor.x-63,6.,1148.),clampf(cursor.y-65,5.,650.))
	g.box(pos.x,pos.y,126,49,"24182bf2",16)
	g.pantry.icon(ui,dragging,pos+Vector2(23,24))
	g.t(pos.x+40,pos.y+20,80,g.pantry.item_name(dragging),16)
	var action="绿区松开" if dragging in g.pantry.METERED else "松开下锅"
	g.t(pos.x+40,pos.y+39,80,action if valid else ("长按换位" if g.counter.candidate>=0 else "拖入锅内"),14,color)

