extends SceneTree
# Deterministic input driver. No player save writes, no score or timer overrides.
var g
var line
var frame=0
var steps=24
var fast=false
var debug=false
var meals=0
var phase_time=0.
var focus_slot=0
var requests=[]
var drag_t=0
var beat=0
var first=true
var finishing=false
var last_mode=""
var aim=0
var vip=0
var trial=-1
var delayed=[]
var style=0
var pour=-1
var flip=false
var last_flip=-50
var lifts=0
func _initialize():call_deferred("start")
func start():
	seed(2186)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio.midnight.stop()
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	g.service.book.clear()
	g.service.waves.clear()
	line=g.service.line
	line.random.seed=27186
	fast=DisplayServer.get_name()=="headless"
	debug="quick" in OS.get_cmdline_user_args()
	for i in 24:
		g._process(1./steps)
		if not fast:await process_frame
	# Exercise the managed daily loop without story cutscenes or disk saves.
	g.service.home.ready_menu(g.service)
	g.service.board(true)
	for n in 29000:
		frame+=1
		run_input()
		g._process(1./steps)
		if not fast or n%60==0:await process_frame
		if finishing:break
	print("FINISH ",frame," total=",line.cash()," xp=",line.xp," found=",line.found," gear=",line.gear)
	assert(finishing and (debug or (line.day==7 and meals>=28)))
	g.queue_free()
	await process_frame
	quit()
func key(k,on=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=on
	g._input(e)
func mouse(p,button=1,on=true):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=button
	e.pressed=on
	g._input(e)
func move(p,dx):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=Vector2(dx,0)
	g._input(e)
func pick_guest():
	var priority=-1e5
	for a in line.guests:
		if a.left<17. or a.time<a.walk+.26:continue
		var v=(90.-a.left)*.4+line.bill(a.id).price
		if line.career.kind(a.id)>0:v+=100
		if a.id<6:v+=6
		if 5 in line.order_for(a.id)[3] or 6 in line.order_for(a.id)[3]:v+=4
		if v>priority:
			priority=v
			focus_slot=a.seat
	if priority<0:return
	aim=line.guest_at(focus_slot).id
	var dish=line.order_for(aim)
	mouse(Vector2(177+line.stride()*(focus_slot+.5),55))
	style=g.seasoning.style(aim)
	vip=line.career.kind(aim)
	trial=line.requests[aim].trial
	print("PLAN ",frame," ",aim," ",line.recipe(aim)," style=",style," task=",line.requests[aim].task," seats=",line.seats," vip=",vip," trial=",trial)
	delayed=[]
	pour=-1
	flip=false
	last_flip=-50
	lifts=0
	requests=[10]
	for side in [2,4]:
		if side in dish[3]:requests.append(side+3)
	requests.append(11)
	requests.append(9 if dish[2] else 8)
	for side in [5,6]:
		if side in dish[3]:delayed.append([side+7,12])
	for side in [1,0,3]:
		if side in dish[3]:delayed.append([side+3,20 if side==1 and style==7 else (4 if trial>=6 or side==1 else (40 if style==6 else 24))])
	key(KEY_A)
	if trial in [4,7] or (trial!=6 and (style in [2,3,5,8] or aim in [2,3])):mouse(Vector2(440,411),MOUSE_BUTTON_WHEEL_UP)
	first=false
	drag_t=0
	beat=0
func run_input():
	var mode="night" if line.closed else ("paid" if line.paid else g.phase)
	if mode!=last_mode:
		phase_time=0.
		last_mode=mode
		if mode=="night":
			print("CLOSE frame=",frame," day=",line.day," served=",line.served," left=",line.lost," sales=",line.cash()-line.opening_cash," score=",line.total_quality," best=",line.best_dish," xp=",line.xp," gear=",line.gear," perks=",line.perks)
			assert(line.served>0)
			first=true
			requests.clear()
		if mode=="paid":
			meals+=1
			print("DISH ",frame," ",line.response," ",line.receipt," style=",style," toss=",g.impacts," gold=",g.gold_count," at=",g.seasoning.contact," dose=",g.seasoning.doses," stages=",line.last_bill.stages," trace=",g.chef.checkpoints," finish=",g.heat," wet=",g.wet," won=",line.last_bill.won," comment=",line.last_bill.feedback)
	phase_time+=1./steps
	var f=roundi(phase_time*steps)
	if line.closed:
		match f:
			65:
				if line.career.can_study():mouse(Vector2(286,425))
			88:
				if line.career.can_study():mouse(line.shop_view.side_rect(7).get_center())
			105:
				if line.career.can_study():
					mouse(line.shop_view.confirm_rect().get_center())
					print("STUDY ",line.day," ",line.career.picked_name)
			120:
				if line.panel==4:
					mouse(line.shop_view.side_rect(1 if line.day==3 else 2).get_center())
					mouse(line.shop_view.DONE.get_center())
			140:mouse(Vector2(1190,421))
			180:
				for i in [0,4,1,7,2,3]:
					if i not in line.gear and line.level()>=line.SHOP[i][3] and line.wallet()>=line.SHOP[i][2]*100:
						mouse(line.shop_rect(i).get_center())
						mouse(line.shop_view.confirm_rect().get_center())
						print("BUY ",line.day," ",line.SHOP[i][0]," balance=",line.wallet())
						break
			209:
				if line.panel==2:key(KEY_ESCAPE)
			215:mouse(Vector2(971,482))
			265:key(KEY_ESCAPE)
			282:
				if line.day==7:finishing=true
				else:
					mouse(line.shop_view.NEXT.get_center())
					print("OPEN ",frame," day=",line.day," stock=",line.career.stock)
		return
	if mode=="paid":
		if f==34:
			if debug:finishing=true;return
			key(KEY_SPACE)
			first=true
		return
	if mode=="plate":
		if f>=60 or line.remaining<.65:
			var best=-1
			var seat=-1
			for a in line.guests:
				if a.time<a.walk+.27 or (vip and a.id!=aim):continue
				var pay=line.bill(a.id).pay
				if pay>best:
					best=pay
					seat=a.seat
			if seat>=0:mouse(Vector2(177+line.stride()*(seat+.5),65))
		return
	if first:
		if f>=(65 if line.served==0 else 18) and line.remaining>7:pick_guest()
		return
	if g.elapsed>0.:
		key(KEY_A,false)
		var r=int(g.elapsed*4.)%2
		key(KEY_A,r==0 and g.elapsed<1.5)
		key(KEY_D,r==1 and g.elapsed<1.5)
	var center=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
	if g.progress>=100 and g.active<0 and g.jobs.is_empty() and g.launch_t<0 and not g.tossed_pending:
		if g.mouse_cook.dragging>=0:mouse(Vector2(22,410),1,false)
		if g.mouse_cook.charging:key(KEY_SPACE,false)
		if pour>=0:key(KEY_Q if pour==0 else KEY_E,false)
		key(KEY_I,false)
		key(KEY_ENTER)
		return
	if flip and g.wind>=.30:
		key(KEY_SPACE,false)
		flip=false
	if trial>=0 and g.MAIN in g.entered:
		var heat=3
		match trial:
			0:heat=2
			1:heat=2 if 6 in g.entered else 3
			4:heat=0 if 5 in g.entered else 3
			5:heat=1 if not 5 in g.entered else (3 if not 6 in g.entered else 0)
			6:heat=1 if not 5 in g.entered else 3
			7:heat=3 if not 5 in g.entered else (1 if not 6 in g.entered else 3)
		if heat!=g.burner:mouse(center,MOUSE_BUTTON_WHEEL_UP if heat>g.burner else MOUSE_BUTTON_WHEEL_DOWN)
	if pour>=0 and g.seasoning.holding!=pour:pour=-1
	if pour>=0:
		var x=134*sin(beat*.31)
		move(center+Vector2(x,0),x-134*sin((beat-1)*.31))
		beat+=1
		if g.seasoning.amount>=g.seasoning.profile(aim)[pour+1]:
			key(KEY_Q if pour==0 else KEY_E,false)
			pour=-1
		return
	if g.MAIN in g.entered and requests.is_empty() and g.active<0 and not g.jobs.size() and not flip and not g.tossed_pending:
		var p=g.seasoning.profile(aim)
		if delayed.size() and g.progress>=delayed[0][1]:
			requests=[delayed.pop_front()[0]]
			drag_t=0
		elif not g.pending(g.SALT) and g.progress>=([24,14,28,18,32,39,17,11][trial] if trial>=0 else p[3]+3):pour=0
		elif not g.pending(g.SOY) and g.progress>=([48,35,46,37,61,51,33,42][trial] if trial>=0 else p[5]+1):pour=1
		elif not g.pending(g.ONION) and g.progress>=70:
			requests=[2]
			drag_t=0
		if pour>=0:
			key(KEY_Q if pour==0 else KEY_E)
			return
	if not requests.is_empty():
		if drag_t==0 and g.close_cam>.032:return
		var k=requests[0]
		if k==10:
			# Pour the same measured dose as a player using the Z gauge.
			if g.seasoning.holding!=10:key(KEY_Z)
			elif g.seasoning.amount>=g.seasoning.OIL_TARGET:
				key(KEY_Z,false)
				if g.pending(g.OIL):requests.pop_front()
			return
		var pos=g.cam.unproject_position(g.storage[g.station_id(k)].origin)
		if drag_t==0:mouse(pos)
		if drag_t<=9:move(pos.lerp(center,drag_t/9.),0)
		if drag_t==10:
			mouse(center,1,false)
			if (k==11 and g.pending(1)) or g.pending(g.pantry.vessel(k)):requests.pop_front()
		drag_t=(drag_t+1)%16
		return
	if g.active>=0 or not g.jobs.is_empty():return
	if g.progress>=95 and g.chef.under()=="" and g.launch_t<0 and not g.mouse_cook.charging and not g.tossed_pending:
		key(KEY_I,false)
		key(KEY_ENTER)
		return
	
	if not vip and g.progress>78 and g.burner>1:mouse(center,MOUSE_BUTTON_WHEEL_DOWN)
	if trial==5 and (g.service.lifts==0 or (6 in g.entered and g.service.lifts<3)):
		key(KEY_I,lifts%32<15)
		lifts+=1
	elif (style==9 or aim==4) and g.service.lifts<2:
		key(KEY_I,lifts%32<15)
		lifts+=1
	else:key(KEY_I,false)
	var perform=trial==2 and ((g.impacts==0 and g.progress>=4) or (5 in g.entered and g.impacts==1) or (6 in g.entered and g.impacts==2))
	if trial in [3,6,7]:perform=6 in g.entered and g.launch_t<0 and g.impacts<(3 if trial==3 else 2) and (trial!=7 or g.heat>=225)
	if (perform or (trial<0 and (style in [2,3,5,7,8] or aim==3) and aim!=0 and g.progress>(13 if style==3 or aim==3 else 51) and g.progress<76 and g.impacts<(3 if style==3 else 2))) and not flip and not g.tossed_pending and frame-last_flip>=20:
		key(KEY_SPACE)
		flip=g.mouse_cook.charging
		last_flip=frame
	if g.launch_t<0:
		var x=130*sin(beat*.31)
		move(center+Vector2(x,0),x-130*sin((beat-1)*.31))
	beat+=1
