extends RefCounted

# A single dining room and account. Each hob owns its complete kitchen,
# including the native rice/noodle solvers, timers, seasonings and undo stack.
var host
var holder
var rack
var stock={}
var pans=[]
var records=[]
var current=0
var queued=-1
const FEEDBACK=["green","strikes","perfect","run","longest","lifts","raised","marks","record","msg","until"]
const TICKETS=["focus","preset"]
const FINISH=["attempt","landed","catch_index"]
const SPECIAL=["token","code","born"]

func _init(game):
	host=game

func active():
	return pans[current] if pans.size() else host

func multiple():
	return pans.size()>1

func remember():
	var s=host.service
	var l=s.line
	var data=[]
	for group in [[s,FEEDBACK],[l,TICKETS],[l.encore,FINISH],[l.extra_tip,SPECIAL]]:
		var fields={}
		for key in group[1]:fields[key]=group[0].get(key)
		data.append(fields)
	return data

func restore(data):
	var s=host.service
	var l=s.line
	var parts=[s,l,l.encore,l.extra_tip]
	for i in parts.size():
		for key in data[i]:parts[i].set(key,data[i][key])

func bind(g):
	var s=host.service
	var l=s.line
	for obj in [s,l,s.mentor,l.career,l.encore,l.extra_tip,l.shop_view,l.house]:obj.g=g
	if host.frame_meter:host.frame_meter.game=g

func focus_panel(g,on):
	g.visible=true
	g.get_node("HUD").visible=on
	if on:
		g.cam.make_current()
		g.get_node("HUD/Panel").queue_redraw()


# Save only mechanical settings, never temporary boosts, holding or live temperatures.
# The book is flushed by the ordinary checkout/closing saves, not on every wheel tick.
func remember_dial(pan):
	var slot=pans.find(pan) if multiple() else 0
	if slot<0:return
	host.service.book.set_value("dials",str(slot),pan.burner)

func start_hob(pan,slot):
	pan.start_hob(int(host.service.book.get_value("dials",str(slot),pan.DEFAULT_DIAL)))

func open():
	close()
	start_hob(host,0)
	var s=host.service
	var l=s.line
	if not l.career.managed or l.day<5 or l.hobs()<2:return
	# A plain Node keeps the other stove transforms independent of the first.
	holder=Node.new()
	host.add_child(holder)
	pans=[host]
	records=[remember()]
	for i in range(1,l.hobs()):
		var g=load("res://main.tscn").instantiate()
		g.satellite=true
		g.sandbox=host.sandbox
		g.burners=self
		g.service=s
		g.audio=host.audio
		g.clock=host.clock
		g.chef.specs=host.chef.specs.duplicate()
		holder.add_child(g)
		start_hob(g,i)
		focus_panel(g,false)
		pans.append(g)
		records.append(remember())
	restore(records[0])
	focus_panel(host,true)
	arrange()

func close():
	if not multiple():return
	queued=-1
	if current!=0:
		focus_panel(active(),false)
		restore(records[0])
		bind(host)
		focus_panel(host,true)
	current=0
	batch=-1
	pouring=-1
	closeup=false
	arranged=false
	host.position=Vector3.ZERO
	host.visible=true
	host.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	host.cam.keep_aspect=Camera3D.KEEP_HEIGHT
	if host.dining.table:host.dining.table.show()
	tools(host)
	for other in pans:
		if other!=host:other.hide()
	pans.clear()
	records.clear()
	rack.hide()
	stock.clear()
	rack=null
	holder.queue_free()
	holder=null
	host.reset()

func owner(token):
	if token<0:return -1
	for i in pans.size():
		if i!=current and pans[i].phase=="cook" and pans[i].seasoning.marked==token:return i
	return -1

func assign_available():
	var g=active()
	var l=g.service.line
	if g.phase not in ["prep","cook"]:return
	# Batch prep starts multiple dishes at once. Link idle cooks to distinct
	# tickets as guests arrive, without disturbing an explicit selection.
	for i in pans.size():
		var pan=pans[i]
		if i==current or pan.phase!="cook" or pan.seasoning.customer()>=0:continue
		for a in l.guests:
			if a.time<a.walk+.26 or owner(a.token)>=0 or g.seasoning.marked==a.token:continue
			pan.seasoning.marked=a.token
			records[i][1].focus=a.seat
			break
	if g.seasoning.customer()>=0 and owner(g.seasoning.marked)<0:return
	g.seasoning.marked=-1
	var best=null
	for a in l.guests:
		if a.time<a.walk+.26 or owner(a.token)>=0:continue
		if best==null or a.left<best.left:best=a
	if best:
		l.focus=best.seat
		g.seasoning.marked=best.token

func busy(g):
	return g.launch_t>=0 or g.tossed_pending

func request(index):
	var g=active()
	if index<0 or index>=pans.size():return
	queued=-1
	if index==current:return
	if g.phase=="plate":
		if not g.service.line.paid:
			g.service.celebrate("先交餐，或退格回锅后切灶")
			return
		g.service.line.clear_pan()
		compose(g)
	if g.seasoning.holding>=0 or g.mouse_cook.dragging>=0 or g.mouse_cook.charging or g.counter.moving:
		g.service.celebrate("松开手里的操作再切灶")
		return
	if busy(g):
		queued=index
		return
	switch_to(index)

func switch_to(index):
	var old=active()
	old.keys.clear()
	old.mouse_cook.reset()
	old.boost=false
	records[current]=remember()
	focus_panel(old,false)
	current=index
	queued=-1
	var g=active()
	bind(g)
	restore(records[index])
	g.zoom_egg=old.zoom_egg
	g.muted=old.muted
	g.clock=old.clock
	focus_panel(g,true)
	compose(g)
	assign_available()

func has_main():
	for g in pans:
		if g.pending(g.MAIN) and (g!=active() or not g.service.line.paid):return true
	return false

func sync_layout(source):
	for pan in pans:
		if pan==source:continue
		var c=pan.counter
		for k in c.available():
			var from=source.counter.ids(k)
			var to=c.ids(k)
			for i in to.size():
				var id=to[i]
				pan.storage[id].origin=source.storage[from[i]].origin+source.position-pan.position
				if pan.active!=id:pan.vessels[id].transform=pan.storage[id]
		pan.previous_slots=c.places()
		if pan.noodles:
			pan.previous_slots[pan.MAIN]=pan.storage[pan.MAIN].origin
			pan.previous_slots[pan.OTHER]=pan.storage[pan.OTHER].origin
		c.align_rice()

func before_frame():
	if not multiple():return
	var g=active()
	if g.service.line.closed or g.service.mode!="order":return
	if batch>=0 and g.seasoning.holding!=10:batch=-1
	if queued>=0:
		if g.phase=="plate":queued=-1
		elif not busy(g):request(queued)

func simmer(dt):
	var g=active()
	for i in pans.size():
		var other=pans[i]
		if other==g:continue
		# A throw or a queued ingredient can finish after the cursor has
		# moved away. Attribute the contact to the pan that started it.
		if other.active<0 and other.jobs.is_empty() and not busy(other):
			other.simmer_tick(dt)
			continue
		var data=remember()
		bind(other)
		restore(records[i])
		other.simmer_tick(dt)
		records[i]=remember()
		bind(g)
		restore(data)

var backdrop
var arranged=false
var closeup=false
var batch=-1
var pouring=-1

func drop_at(k,p):
	var g=active()
	var dest=hit(p)
	var duration=g.seasoning.amount if dest==pouring else 0.
	g.seasoning.cancel()
	pouring=-1
	if dest<0:
		g.pantry.message("已取消，拖入锅内才下料")
		return
	if dest!=current:
		if g.mouse_cook.charging:
			g.pantry.message("先松开蓄力")
			return
		switch_to(dest)
	var target=active()
	if target.pending(target.pantry.vessel(k)):
		target.pantry.message("这口锅已经下过料")
	elif k in g.pantry.METERED:
		target.seasoning.start(k)
		target.seasoning.amount=duration
		target.seasoning.finish(k)
	else:
		target.pantry.pick=k
		target.pantry.drop()

const SLOPE=.81
const HEIGHT=.586429876
func install(env):
	var canvas=CanvasLayer.new()
	canvas.layer=-1
	host.add_child(canvas)
	backdrop=preload("res://night_counter.gd").new(self)
	canvas.add_child(backdrop)
	backdrop.hide()
	env.background_mode=Environment.BG_CANVAS
	env.background_canvas_max_layer=-1

func ppu():
	return 52. if pans.size()==2 else 36.5

func center(i):
	if pans.size()==2:return Vector2(375.+i*318.,365.)
	if pans.size()==3 and i==2:return Vector2(528,473)
	return Vector2(370.+i%2*313.,274.+int(i/2.)*198.)

func on_table(p,y):
	var unit=ppu()
	return Vector3((p.x-640.)/unit,y,((p.y-360.)/unit+y*HEIGHT)/SLOPE)

func shelf(g,index,row,columns):
	var p=Vector2(864.+(index+.5)*398./columns,256.+111.*(2-row))
	return on_table(p,1.+row*.24)-g.position

func aim(g):
	g.cam.keep_aspect=Camera3D.KEEP_WIDTH
	g.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	g.cam.size=1280./ppu()
	g.cam.global_position=Vector3(0,30.*SLOPE,30.*HEIGHT)
	g.cam.look_at(Vector3.ZERO)

func arrange():
	arranged=true
	for i in pans.size():
		var g=pans[i]
		g.position=on_table(center(i),1.27)-Vector3.UP*1.27
		g.build_station()
		g.counter.align_rice()
		if g.dining.table:g.dining.table.hide()
		aim(g)
		tools(g)
		supplies(g)
	stock_rack()
	backdrop.display(true)

func tools(g):
	var selected=active()==g
	if g.phase!="plate":g.spoon.visible=selected and g.active<0

func stock_rack():
	# One permanent display for the entire shift. A half-used bowl or a
	# cracked shell belongs to the cook's animation, never the next order.
	rack=Node3D.new()
	holder.add_child(rack)
	for k in host.counter.available():
		if not host.service.line.career.usable(k):continue
		stock[k]=[]
		for id in host.counter.ids(k):
			var display=host.vessels[id].duplicate()
			rack.add_child(display)
			display.visible=true
			stock[k].append(display)
			if k==8:
				var rice=preload("res://rice.gd").new(host,host.reserve_seed)
				rice.draw.reparent(display,false)
				rice.draw.transform=Transform3D.IDENTITY.scaled_local(Vector3.ONE*.79)
	position_rack(host)

func position_rack(g):
	for k in stock:
		var ids=g.counter.ids(k)
		for i in ids.size():
			var id=ids[i]
			var at=g.vessels[id].position if g.counter.moving and id!=g.active else g.storage[id].origin
			stock[k][i].position=g.position+at
			stock[k][i].scale=Vector3.ONE*(58./ppu())

func supplies(g):
	for i in g.vessels.size():
		g.vessels[i].visible=g.active==i and g.motion>.76 and g.motion<2.47
	if g.noodles and is_instance_valid(g.spare_rice):g.spare_rice.visible=false
	if g.rice:g.rice.draw.visible=g.MAIN in g.entered or g.active==g.MAIN and g.motion>.76

func compose(g):
	if not arranged or g!=active():return
	var plated=g.phase=="plate"
	if plated!=closeup:
		closeup=plated
		rack.visible=not plated
		for item in pans:
			item.visible=not plated or item==g
			if item.dining.table:item.dining.table.visible=plated and item==g
			tools(item)
		if plated:
			g.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
			g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
	if not plated:
		aim(g)
		position_rack(g)
		for item in pans:
			tools(item)
			supplies(item)

func hit(p):
	if not arranged or closeup or p.y<202 or p.y>=613:return -1
	for i in pans.size():
		var r=ppu()*2.41
		if ((p-center(i))/Vector2(r,r*SLOPE)).length_squared()<=1.:return i
	return -1

func bounds(i):
	var y=111. if pans.size()==2 else 76.
	return Rect2(center(i)+Vector2(-114,y),Vector2(228,42))

func season_all(k,amount):
	for pan in pans:
		if pan.pending(pan.pantry.vessel(k)):continue
		pan.seasoning.start(k)
		pan.seasoning.amount=amount
		pan.seasoning.finish(k)

const BAR=[Rect2(863,550,196,49),Rect2(1070,550,196,49)]
func start_oil(source):
	if pans.all(func(pan):return pan.pending(pan.OIL)):return
	batch=source
	active().seasoning.holding=10
	active().seasoning.amount=0.

func cancel_batch():
	active().seasoning.cancel()
	batch=-1

func finish_oil():
	var amount=active().seasoning.amount
	cancel_batch()
	season_all(10,amount)

func egg_all():
	for pan in pans:
		if pan.pending(pan.EGG1) or pan.pending(pan.EGG2):continue
		pan.pantry.pick=11
		pan.pantry.drop()

func batch_input(e,k):
	var g=active()
	if batch>=0:
		if k in [KEY_ESCAPE,KEY_BACKSPACE]:
			cancel_batch()
			return true
		if batch==10 and k==KEY_Z and not e.pressed:finish_oil()
		return e.pressed or k==KEY_Z
	if not e.pressed or not e.shift_pressed or g.mouse_cook.dragging>=0 or g.seasoning.holding>=0:return false
	if k==KEY_Z:
		start_oil(10)
		return true
	if k==KEY_X:
		egg_all()
		return true
	return false

func debug_key(e):
	if not (e is InputEventKey and e.ctrl_pressed and e.shift_pressed):return false
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if k not in [KEY_M,KEY_END]:return false
	var s=host.service
	var l=s.line
	if s.screen!="" or s.mode!="order" or not l.career.managed or l.insolvent():return false
	if not e.pressed or e.echo:return true
	if k==KEY_M:
		s.book.set_value("shop","cash_cents",l.cash()+100000)
		l.opening_cash+=100000
		if l.closed:l.persist_close()
		else:s.save()
	elif not l.closed and not s.mentor.watching():
		var g=active()
		g.counter.finish(false)
		g.mouse_cook.reset()
		g.seasoning.cancel()
		g.keys.clear()
		s.mentor.observing=false
		l.end_shift()
	host.get_node("HUD/Panel").queue_redraw()
	return true

func input(e):
	if e is InputEventMouse:backdrop.pointer=e.position
	if debug_key(e):return true
	if not multiple():return false
	var g=active()
	if g.service.screen!="" or g.after_hours():return false
	if g.phase!="plate" and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		cancel_batch()
		pouring=-1
	if g.phase!="plate" and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if batch==0 and not e.pressed:
			if BAR[0].has_point(e.position):finish_oil()
			else:cancel_batch()
			return true
		if e.pressed and g.mouse_cook.dragging<0 and g.seasoning.holding<0:
			if BAR[0].has_point(e.position):
				start_oil(0)
				return true
			if BAR[1].has_point(e.position):
				egg_all()
				return true
	if e is InputEventKey and not e.echo:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		if g.phase!="plate" and batch_input(e,k):return true
		if not e.pressed:return false
		if k==KEY_TAB:
			request(posmod(current+(-1 if e.shift_pressed else 1),pans.size()))
			return true
		if g.phase=="plate":return false
		if k>=KEY_1 and k<=KEY_4:
			request(k-KEY_1)
			return true
		if k==KEY_V:
			g.keep_warm=not g.keep_warm
			g.service.celebrate("转保温，余热仍会加熟" if g.keep_warm else "恢复火力")
			return true
	if e is InputEventMouseButton and e.pressed and g.mouse_cook.dragging<0 and not g.counter.moving and g.phase!="plate":
		var target=hit(e.position)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and target>=0:
			pans[target].adjust_fire(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			return true
		if e.button_index!=MOUSE_BUTTON_LEFT:return false
		if target>=0:
			request(target)
			return true
		for i in pans.size():
			if bounds(i).has_point(e.position):
				request(i)
				return true
	return false

func draw():
	var g=active()
	var l=g.service.line
	if g.phase=="plate":return
	var ui=g.get_node("HUD/Panel")
	for j in 2:
		var x=BAR[j].position.x
		var filled=pans.all(func(p):return p.pending(p.OIL) if j==0 else p.pending(p.EGG1) or p.pending(p.EGG2))
		var over=BAR[j].has_point(backdrop.pointer) or j==0 and batch>=0
		var accent="82a39c" if filled else ("ffd284" if j==0 else "85f9e4")
		g.box(x,550,196,49,accent,13)
		g.box(x+2,552,192,45,"0c2834" if not over or filled else "215461",11)
		g.pantry.icon(ui,[10,11][j],Vector2(x+28,574))
		g.t(x+46,572,139,["按住整排倒油","整排打蛋"][j] if not filled else ["已倒油","已打蛋"][j],16,accent)
		g.t(x+46,590,139,["Shift + Z","Shift + X"][j],13,"ffe9c6")
	var landing=hit(g.mouse_cook.cursor) if g.mouse_cook.dragging>=0 else -1
	for i in pans.size():
		var pan=pans[i]
		var b=bounds(i)
		var x=b.position.x
		var y=b.position.y
		var w=b.size.x
		var warn=pan.phase=="cook" and (pan.progress>=94. or pan.char_level>=6.)
		var ready=pan.progress>=85. and pan.phase=="cook"
		var edge="ff7157" if warn else ("ffcf76" if i==current else ("80e8c6" if ready else "c1865a"))
		var focus=i==current or landing==i
		# Keep the same projected rim on every stove. Only highlight
		# the status strip, even while aiming a drag at another pan.
		if landing==i:edge="7affea"
		g.box(x,y,w,42,edge,13)
		var margin=3 if focus else 1
		g.box(x+margin,y+margin,w-2*margin,42-2*margin,"114349" if focus else "0f2433",11)
		g.box(x+7,y+6,29,28,edge,9)
		g.t(x+7,y+27,29,str(i+1),18,"0e2232")
		var meal="空锅"
		if pan.phase=="cook":
			if pan.MAIN in pan.entered:meal=("面" if pan.noodles else "饭")+" %d%%"%pan.progress
			elif pan.active>=0:meal=pan.label_for(pan.active)
			elif pan.pending(pan.EGG1):meal="鸡蛋"
			elif pan.pending(pan.OIL):meal="热油"
			else:meal="下料"
		var seat=""
		for a in l.guests:
			if a.token==pan.seasoning.marked:seat="%d号 · "%(a.seat+1)
		if queued==i:seat="待切 · "
		if warn:meal="快起锅"
		g.t(x+37,y+25,100,seat+meal,14,"fff2d6")
		var heat="保温" if pan.keep_warm else "%d档"%(pan.level()+1)
		g.t(x+137,y+25,86,heat+" %d°"%pan.heat,14,edge if warn else "8be9cf")
		ui.draw_rect(Rect2(x+42,y+32,w-56,4),Color("455463"))
		ui.draw_rect(Rect2(x+42,y+32,(w-56)*clampf(pan.progress*.01,0.,1.),4),Color(edge))
