extends RefCounted
var g
const HOLD=.42
var moving=false
var candidate=-1
var held_for=0.
var destination=-1
var initial=[]
var draft=[]
var preview=[]
var cursor=Vector2.ZERO
const BASE=[11,2,0,1,8,9,10,7,3,4,5,6]
func _init(game):g=game
func available():
	var list=BASE.duplicate()
	if g.service:
		var gear=g.service.book.get_value("v2","gear",[])
		if 5 in gear:list.append(12)
		if 6 in gear:list.append(13)
	return list
func saved():
	var all=available()
	var order=g.service.book.get_value("counter","order",BASE).duplicate()
	var clean=[]
	for k in order+all:
		if k in all and k not in clean:clean.append(k)
	return clean
func places(order=[]):
	if order.is_empty():order=saved()
	var results=[]
	results.resize(15)
	results[13]=Vector3(7,-10,0)
	results[14]=Vector3(8,-10,0)
	for i in order.size():
		var k=order[i]
		var row=2-int(i/4.) if i<12 else 13-i
		var x=3.91+(i%4)*1.55
		if row==1 and order.size()>12 or row==0 and order.size()>13:
			x=3.76+(i%4 if i<12 else 4)*1.245
		var pos=g.shelf_slot(x,.46 if k in [10,1] else (.33 if k==11 else .36),row)
		var space=.31
		if g.burners.arranged:
			var columns=5 if (row==1 and order.size()>12 or row==0 and order.size()>13) else 4
			pos=g.burners.shelf(g,i%4 if i<12 else 4,row,columns)
			space*=58./g.burners.ppu()
		if k==11:
			results[1]=pos-Vector3.RIGHT*space
			results[2]=pos+Vector3.RIGHT*space
		else:results[[5,6,7,3,8,9,10,11,4,12,0,1,13,14][k]]=pos
	return results
# The usual drag is immediate. Holding still first gives the counter
# exclusive input until release, so a layout gesture can never add food.
func arm(k):
	if g.mouse_cook.charging or g.launch_t>=0. or g.active in ids(k):return
	candidate=k
	held_for=0.

func disarm():
	candidate=-1
	held_for=0.

func pointed(p):
	var pick=g.mouse_cook.source(p)
	if pick>=0:return pick
	# Empty spaces on a lightly stocked day are still valid destinations.
	var best=1.
	for k in initial:
		var d=(p-center(k))/Vector2(54,46)
		if d.length_squared()<best:
			best=d.length_squared()
			pick=k
	return pick

func ids(k):
	return [g.EGG1,g.EGG2] if k==11 else [g.station_id(k)]

func center(k):
	var list=ids(k)
	return g.project((g.storage[list[0]].origin+g.storage[list.back()].origin)*.5)

func target(p):
	cursor=p
	var over=pointed(p)
	if over>=0 and g.active in ids(over):over=-1
	if over==destination:return
	destination=over
	draft=initial.duplicate()
	if over>=0 and over!=candidate:
		draft[initial.find(over)]=candidate
		draft[initial.find(candidate)]=over
	preview=places(draft)
	if g.noodles:
		var temp=preview[g.MAIN]
		preview[g.MAIN]=preview[g.OTHER]
		preview[g.OTHER]=temp

func tick(dt):
	if candidate<0:return false
	if not moving:
		if g.mouse_cook.dragging!=candidate or g.active in ids(candidate) or g.close_cam>.035 or g.launch_t>=0. or g.mouse_cook.charging or not g.pantry.ready():
			disarm()
			return false
		held_for+=dt
		if held_for<HOLD:return false
		moving=true
		g.mouse_cook.hover=-1
		initial=saved()
		destination=-2
		target(g.mouse_cook.cursor)
	held_for+=dt
	var follow=1.-exp(-dt*26.)
	var selected=ids(candidate)
	var aim=Vector2(clampf(cursor.x,25.,1255.),clampf(cursor.y-24.,55.,660.))
	var depth=g.cam.to_local(g.to_global(g.storage[selected[0]].origin)).z
	var world=g.to_local(g.cam.project_position(aim,-depth*.82))
	var mid=(g.storage[selected[0]].origin+g.storage[selected.back()].origin)*.5
	for k in initial:
		for id in ids(k):
			if id==g.active:continue
			var prop=g.vessels[id]
			var to=preview[id]
			if k==candidate:to=world+(g.storage[id].origin-mid)
			prop.position=prop.position.lerp(to,follow)
			prop.rotation.z=.042*sin(held_for*19.+float(k)*3.4) if k!=candidate else -.055
	align_rice()
	return true

func align_rice():
	# The rice grains live outside the crockery hierarchy. Only follow a
	# bowl on the shelf. Never touch a grain already in the wok.
	if g.noodles and is_instance_valid(g.spare_rice):
		var local=g.food.transform.affine_inverse() if g.burners.arranged else Transform3D.IDENTITY
		g.spare_rice.transform=(local*g.vessels[g.OTHER].transform).scaled_local(Vector3.ONE*.79)
	elif g.rice and not g.MAIN in g.entered and g.active!=g.MAIN:
		g.rice.draw.transform=(g.food.transform.affine_inverse()*g.vessels[g.MAIN].transform).scaled_local(Vector3.ONE*.79)

func finish(commit):
	if moving:
		var changed=commit and destination>=0 and destination!=candidate
		if changed:
			g.service.book.set_value("counter","order",draft.duplicate())
			g.service.save()
			g.previous_slots=places()
			for k in initial:
				for id in ids(k):g.storage[id].origin=preview[id]
		for k in initial:
			for id in ids(k):
				if id!=g.active:g.vessels[id].transform=g.storage[id]
		align_rice()
		moving=false
		g.mouse_cook.dragging=-1
		g.mouse_cook.hover=-1
		g.mouse_cook.release_spoon()
		if changed:
			g.burners.sync_layout(g)
			g.pantry.message("备菜台已换位")
	disarm()

func input(e):
	if not moving:
		if candidate>=0 and e is InputEventMouseMotion and e.position.distance_to(g.mouse_cook.origin)>12.:
			disarm()
		return false
	if e is InputEventMouseMotion:target(e.position)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			target(e.position)
			finish(not e.canceled)
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:finish(false)
	elif e is InputEventKey:
		if not e.pressed:g.keys[e.keycode]=false
		if e.pressed and e.keycode==KEY_ESCAPE:finish(false)
	return true

func draw_hold(ui):
	if candidate<0 or held_for<.07:return
	var at=g.mouse_cook.origin
	ui.draw_arc(at,20.,0.,TAU,40,Color("241729ce"),6.,true)
	ui.draw_arc(at,20.,-PI*.5,-PI*.5+TAU*minf(held_for/HOLD,1.),40,Color("ffe290"),4.,true)

func draw():
	var ui=g.get_node("HUD/Panel")
	var ok=destination>=0 and destination!=candidate
	for k in initial:
		var at=center(k)
		if g.active in ids(k):continue
		if k==destination or k==candidate:
			var col=Color("78ffcf" if k==destination and ok else "ffdf88")
			ui.draw_arc(at,42.,0.,TAU,48,col,3.,true)
		elif not g.service.line.career.usable(k):
			ui.draw_arc(at,29.,0.,TAU,40,Color("fff3c570"),2.,true)
			g.t(at.x-22,at.y+8,44,"＋",23)
	g.box(0,613,1280,107,"251927",0)
	var text="拖到想放的位置"
	if ok:
		text="松开把"+g.pantry.item_name(candidate)+"放在这里"
		if g.service.line.career.usable(destination):
			text="松开交换   "+g.pantry.item_name(candidate)+"  ↔  "+g.pantry.item_name(destination)
	elif destination<0:text="松开取消换位"
	g.t(15,659,1250,text,24,"ffda89")
	g.t(15,693,1250,"已暂停   ·   拖出备菜台或按 Esc 取消",16,"94e8ce")

