extends "res://mouse_test.gd"
func button(k,pressed=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=pressed
	g._input(e)
func hotkeys():
	var f=g.seasoning
	for n in [6,21,30,39,60]:
		button(KEY_Z)
		step(n)
		assert(g.jobs.is_empty() and not g.pending(g.OIL))
		button(KEY_Z,false)
		assert(g.jobs==[g.OIL])
		assert(f.oil_level()==(-1 if n<21 else (1 if n>39 else 0)))
		step(100)
		assert(g.OIL in g.entered and absf(f.oil_dose()-n/60.)<.001)
		button(KEY_BACKSPACE)
		assert(g.phase=="prep" and not f.doses.has(g.OIL))
	button(KEY_Z)
	step(12)
	button(KEY_BACKSPACE)
	button(KEY_Z,false)
	assert(g.jobs.is_empty() and f.holding<0)
	mouse(g.counter.center(10),true)
	move(center(),-450.)
	step(30)
	mouse(center(),false)
	assert(g.jobs==[g.OIL] and absf(f.oil_dose()-.5)<.001)
	for k in [KEY_X,KEY_X,KEY_X,KEY_C,KEY_F,KEY_G]:button(k)
	assert(g.jobs==[g.OIL,g.EGG1,g.EGG2,g.ONION,g.MAIN])
	assert(not g.noodles and not g.zoom_egg)
	button(KEY_BACKSPACE)
	button(KEY_G)
	assert(g.jobs.back()==g.MAIN and g.noodles)
	while not g.jobs.is_empty():button(KEY_BACKSPACE)
	for k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:button(k)
	assert(g.jobs.is_empty() and f.doses.is_empty())
	print("PASS hotkeys, manual sides, both staples, two eggs, oil bands, mouse and undo")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	button(KEY_B)
	assert(s.screen=="home")
	button(KEY_3)
	step(2)
	var oil=g.counter.center(10)
	var eggs=g.counter.center(11)
	mouse(oil,true)
	step(30)
	assert(g.counter.moving)
	move(eggs,0.)
	mouse(eggs,false)
	assert(not g.counter.moving and g.jobs.is_empty())
	assert(g.counter.center(10).distance_to(eggs)<13.)
	hotkeys()
	s.menu()
	var disk=s.book.encode_to_text()
	s.book.clear()
	assert(s.book.parse(disk)==OK)
	assert(g.counter.saved()[0]==10)
	s.waves=[[3,9,6]]
	s.board()
	for a in s.line.guests:s.line.requests[a.id].style=g.seasoning.PREF[a.id]
	step(185)
	for k in 12:
		var p=g.cam.unproject_position(g.storage[g.station_id(k)].origin)
		assert(g.mouse_cook.source(p)==k)
	print("PASS all shelf hits after swap & save")
	mouse(Vector2(330,80),true)
	var f=g.seasoning
	assert(f.customer()==3)
	button(KEY_Q)
	step(32)
	button(KEY_Q,false)
	step(100)
	assert(absf(f.doses[5]-.53333)<.001 and f.problem(3,5)=="盐下早了")
	button(KEY_BACKSPACE)
	assert(not f.doses.has(5))
	mouse(tile(3),true)
	move(center(),-450.)
	step(25)
	mouse(center(),false)
	step(105)
	assert(absf(f.doses[6]-.4167)<.001)
	button(KEY_BACKSPACE)
	print("PASS holding Q, mouse soy, early and undo")
	g.phase="cook"
	g.add_contact(8)
	space(true)
	step(20)
	space(false)
	for i in 2:
		step(10)
		space(true)
		step(20)
		space(false)
		assert(g.tossed_pending)
		step(29)
		assert(g.launch_t>=0 and not g.tossed_pending)
	step(58)
	assert(g.impacts==3 and g.gold_count==3)
	print("PASS 3 consecutive bullseyes with airborne release")
	g.add_contact(g.MAIN)
	g.chef.state[8].heat=9.
	g.progress=96.
	g.slick=1.
	g.mix=4.
	g.wet=32.
	g.aroma=94.
	g.char_level=0.
	f.high=2
	g.add_contact(5)
	g.add_contact(6)
	f.contact[5]=32.
	f.contact[6]=64.
	f.doses={5:.54,6:.44}
	var line=s.line
	g.entered[g.EGG1]=0.
	g.entered[g.ONION]=g.clock
	var b=line.bill(3)
	assert(b.pct==100)
	print("BASE ",b.pct," ",b.pay)
	g.entered[g.OIL]=g.clock
	for sample in [[.2,"发干"],[.92,"腻"]]:
		f.doses[g.OIL]=sample[0]
		var oily=line.bill(3)
		assert(oily.pct<b.pct and oily.pay<b.pay and line.taste(3,oily).text.contains(sample[1]))
	f.doses.erase(g.OIL)
	g.entered.erase(g.OIL)
	for t in [[5,.13,32.,"盐太少"],[5,.91,32.,"太咸"],[6,.06,64.,"颜色太浅"],[6,1.1,64.,"太咸"],[5,.54,2.,"下早"],[6,.44,94.,"下晚"]]:
		f.doses[t[0]]=t[1]
		f.contact[t[0]]=t[2]
		var bad=line.bill(3)
		var comment=line.taste(3,bad).text
		print(comment," ",bad.pct," ",bad.pay)
		assert(bad.pct<b.pct and bad.pay<b.pay and comment.contains(t[3]))
		f.doses={5:.54,6:.44}
		f.contact[5]=32.
		f.contact[6]=64.
	g.entered.erase(6)
	assert(line.taste(3,line.bill(3)).text.contains("颜色不好看"))
	g.entered[6]=g.clock
	f.high=0
	assert(line.bill(3).pct==80)
	g.heat=245
	assert(not f.technique(9))
	g.heat=213
	assert(f.technique(9))
	f.contact[3]=14.
	assert(not f.technique(8))
	f.contact[3]=45.
	assert(f.technique(8))
	print("PASS feedback, heat, side timing, high toss")
	g.queue_free()
	await process_frame
	quit()
