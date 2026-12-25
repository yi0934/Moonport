extends "res://mouse_test.gd"
func button(k,pressed=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=pressed
	g._input(e)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	button(KEY_B)
	mouse(Vector2(260,238),true)
	mouse(Vector2(744,347),false)
	button(KEY_ENTER)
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
	button(KEY_Z)
	assert(not f.doses.has(5))
	mouse(tile(3),true)
	move(center(),-450.)
	step(25)
	mouse(center(),false)
	step(105)
	assert(absf(f.doses[6]-.4167)<.001)
	button(KEY_Z)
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
	var b=line.bill(3)
	assert(b.pct==100)
	print("BASE ",b.pct," ",b.pay)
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
