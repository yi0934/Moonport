extends "res://onboarding_test.gd"

func verify_shifts():
	var b=g.burners
	start_day(4,[11])
	check(not b.multiple(),"mentor days stay single")
	for n in [2,3,4]:
		var kit=[11,12,13].slice(0,n-1)
		start_day(n*2+1,kit)
		check(b.pans.size()==n and l.hobs()==n,"purchased hobs %d"%n)
		l.tick(18.)
		press(KEY_TAB)
		check(b.current==1 and l.g==b.active() and g!=s.g,"service follows tab")
		press(KEY_1)
		check(b.current==0 and g==s.g,"service returns to first kitchen")
		if n==4:break
		l.end_shift()
		check(not b.multiple(),"closed")
	var before=l.remaining
	var assigned=[]
	for i in 4:
		press(KEY_1+i)
		step(1)
		var pan=b.active()
		check(pan.is_visible_in_tree() and pan.cam.current and pan.get_node("HUD").visible,"visible %d"%i)
		for other in b.pans:
			if other!=pan:check(other.is_visible_in_tree() and not other.get_node("HUD").visible,"shared counter, single HUD")
		check(pan.seasoning.customer()>=0 and pan.seasoning.marked not in assigned,"unique customer")
		assigned.append(pan.seasoning.marked)
		if i%2:pan.change_main()
		pan.phase="cook"
		pan.add_contact(g.EGG1)
		pan.add_contact(g.MAIN)
		pan.burner=i
		s.strikes=i*3
		s.lifts=i
		l.extra_tip.code=i
		l.encore.attempt=i
	var first=b.pans[0]
	step(180)
	check(is_equal_approx(before-l.remaining,184./60.),"one shift clock")
	for i in 4:
		var pan=b.pans[i]
		check(pan.elapsed>=2.99 and pan.progress>4. and pan.chef.state[g.EGG1].heat>0.,"simultaneous cooking %d"%i)
		check(absi(int(pan.heat)-int(g.TEMPS[i]))<2,"independent heat")
		check(pan.noodles==bool(i%2),"retain dish")
		mouse(b.bounds(i).get_center(),true)
		mouse(b.bounds(i).get_center(),false)
		check(b.current==i and s.strikes==i*3 and s.lifts==i and l.extra_tip.code==i and l.encore.attempt==i,"isolated pan stats")
	press(KEY_V)
	press(KEY_1)
	step(180)
	check(b.pans[3].heat==110. and first.heat==145.,"holding heat only on #4")
	var focus=l.focus
	var other=b.pans[2]
	var wanted=l.guests.filter(func(a):return a.token==other.seasoning.marked)[0]
	mouse(Vector2(177+l.stride()*(wanted.seat+.5),32),true)
	check(l.focus==focus and first.seasoning.marked==assigned[0],"no duplicate orders")
	first.phase="plate"
	var cash=l.cash()
	l.xp=23
	l.deliver(wanted.seat)
	check(not l.paid and l.cash()==cash,"cannot take other ticket")
	l.deliver(focus)
	var earned=l.cash()
	var promoted_xp=l.xp
	check(l.level()==2 and l.last_bill.promoted and s.book.get_value("v2","xp")==promoted_xp,"promotion saved when serving")
	l.deliver(focus)
	check(l.xp==promoted_xp,"cannot earn experience twice from the same plate")
	check(l.paid and earned>cash and l.cash()==earned,"once per customer")
	# The last plate frame leaves the empty pan tilted and high above the hob.
	# Tab switches focus before that pan gets another active animation tick.
	first.pan.position=Vector3(0.,2.3,-2.4)
	first.pan.rotation.x=1.47
	press(KEY_TAB)
	check(first.pan.visible and first.pan.transform.is_equal_approx(Transform3D.IDENTITY),"served wok returns to its own hob on switch")
	check(s.g==b.pans[1] and first.phase=="prep" and not l.paid and b.pans[1].progress>0.,"new pan without erasing neighbours")
	press(KEY_C)
	press(KEY_3)
	check(b.current==2 and b.queued==-1,"switch immediately while reaching")
	step(110)
	check(b.current==2 and g.ONION in b.pans[1].entered and not g.ONION in b.pans[2].entered,"queued action completes at right stove")
	l.end_shift()
	check(s.g==g and b.pans.is_empty() and g.visible and g.after_hours(),"close at other stove")
	start_day(7,[11,12])
	s.book.set_value("shop","cash_cents",200000)
	l.xp=240
	l.end_shift()
	var funds=l.wallet()
	l.buy(8)
	l.buy(8)
	check(l.hobs()==4 and l.wallet()==funds-46000,"buy final upgrade once")
	l.advance()
	check(l.day==8 and b.pans.size()==4 and l.seats==4,"next morning")
	press(KEY_4)
	press(KEY_ESCAPE)
	check(s.g==g and not b.multiple() and s.screen=="home","menu from side pan")
	verify_table()
	return failed==0

func chord(code,down,ctrl=false,echo=false):
	var input=InputEventKey.new()
	input.keycode=code
	input.pressed=down
	input.echo=echo
	input.ctrl_pressed=ctrl
	input.shift_pressed=true
	g._input(input)

func drag_food(k,n,frames=0):
	var b=g.burners
	var src=b.active().counter.center(k)
	var dst=b.center(n)
	mouse(src,true)
	move(dst,dst.x-src.x)
	if frames:step(frames)
	mouse(dst,false)

func verify_table():
	var b=g.burners
	start_day(6,[4,11,12,13])
	l.tick(18.)
	step(4)
	for i in 4:
		var p=b.pans[i]
		check(p.visible and b.hit(b.center(i))==i,"direct pan hit %d"%i)
		check(p.arms.is_empty() and p.hands.is_empty(),"no player arm rigs on stove %d"%i)
		var rim=Vector3(0,1.27,0)
		var a=g.cam.unproject_position(p.pan.to_global(rim+Vector3.LEFT*2.34))
		var z=g.cam.unproject_position(p.pan.to_global(rim+Vector3.RIGHT*2.34))
		check(absf(a.distance_to(z)-4.68*b.ppu())<.1,"same projected rim %d"%i)
		check(p.position!=Vector3.ZERO and p.counter.center(8).distance_to(g.counter.center(8))<1.,"shared rice target %d"%i)
	for i in [2,0,3,1]:
		drag_food(10,i,23+i*4)
		var pan=b.active()
		check(b.current==i and pan.pending(g.OIL),"drop into different pan while reaching")
		check(absf(pan.seasoning.oil_dose()-(23+i*4)/60.)<.003,"separate oil dose")
	for i in [0,1,3,2]:drag_food(11,i)
	step(204)
	var tokens=[]
	for pan in b.pans:
		check(pan.entered.has(g.OIL) and pan.entered.has(g.EGG1),"oil and egg contacts on each stove")
		check(pan.seasoning.marked>=0 and pan.seasoning.marked not in tokens,"background ticket is exclusive")
		tokens.append(pan.seasoning.marked)
	drag_food(9,3)
	drag_food(8,0)
	drag_food(0,3,22)
	drag_food(1,0,30)
	step(195)
	check(b.pans[3].noodles and g.SALT in b.pans[3].entered and g.SOY not in b.pans[3].entered,"salt went to noodles")
	check(not g.noodles and g.SOY in g.entered and g.SALT not in g.entered,"soy went to rice")
	var cash=l.wallet()
	var tonight=l.incomes()
	chord(KEY_M,true,true)
	chord(KEY_M,true,true,true)
	chord(KEY_M,false,true)
	check(l.wallet()==cash+100000 and l.incomes()==tonight,"debug funds once, no change to turnover")
	press(KEY_4)
	chord(KEY_END,true,true)
	chord(KEY_END,false,true)
	check(l.closed and not b.multiple() and l.wallet()==cash+100000-l.rent_cents(6),"early close charges rent, all stoves released")
	var balance=l.wallet()
	chord(KEY_M,true,true)
	check(l.wallet()==balance+100000 and l.incomes()==tonight,"cash after closing")
	start_day(5,[11,12])
	l.tick(18.)
	step(1)
	var bar=b.BAR[0].get_center()
	mouse(bar,true)
	step(27)
	mouse(Vector2(550,619),false)
	check(b.pans.all(func(p):return not p.pending(p.OIL)),"release outside to cancel")
	chord(KEY_Z,true)
	step(30)
	chord(KEY_Z,false)
	chord(KEY_X,true)
	chord(KEY_X,false)
	mouse(b.BAR[1].get_center(),true)
	mouse(b.BAR[1].get_center(),false)
	step(200)
	for pan in b.pans:
		check(g.EGG1 in pan.entered and not pan.pending(g.EGG2) and g.OIL in pan.entered,"batch ignores duplicate ingredients")
		check(absf(pan.seasoning.oil_dose()-.5)<.001,"keyboard oil timing")
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_WHEEL_UP
	e.position=b.center(2)
	g._input(e)
	check(b.pans[2].burner==2 and b.current==0 and g.burner==1,"wheel affects only hovered pan")
	b.pans[2].reset()
	check(b.pans[2].burner==2,"clearing the third pan preserves its dial")
	b.pans[1].adjust_fire(-1)
	b.pans[1].keep_warm=true
	b.pans[2].boost=true
	l.end_shift()
	l.advance()
	check(b.pans.map(func(p):return p.burner)==[1,0,2],"restore independent dials next day")
	check(not b.pans[1].keep_warm and not b.pans[2].boost,"temporary modes do not persist")
	l.end_shift()
	start_day(1)
	check(g.burner==1 and g.heat==180.,"new story starts on the second dial")
	g.adjust_fire(2)
	l.clear_pan()
	check(g.burner==3,"single pan remembers the wheel setting")
	check(not b.multiple() and g.position==Vector3.ZERO and g.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"single stove restored")
	for id in s.ORDERS.size():
		check(b.backdrop.identity(l,id)==id,"stable portrait %d"%id)
	for kind in range(1,5):
		l.requests[7]={"kind":kind}
		check(b.backdrop.identity(l,7)==29+kind,"distinct visitor")
