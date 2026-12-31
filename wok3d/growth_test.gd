extends "res://mouse_test.gd"
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	var line=s.line
	s.board()
	for id in 30:
		for i in 20:
			var last=line.history.get(id,-1)
			line.roll(id)
			var style=g.seasoning.style(id)
			assert(style!=last)
			var card=line.order_for(id)
			assert(not card[3].has(5) and not card[3].has(6))
			if style==9:assert(card[2])
			if style==7:assert(1 in card[3])
			if style==8:assert(2 in card[3] or 4 in card[3])
			if style==6:assert(0 in card[3] or 3 in card[3])
			if style==10:assert(not card[2] and line.recipe(id).contains("鸡蛋"))
	print("PASS 600 rerolls, no impossible ingredients")
	line.tick(182.)
	line.buy(5)
	assert(line.wallet()==0 and line.gear.is_empty())
	s.book.set_value("shop","cash_cents",180000)
	line.buy(4)
	assert(line.gear.is_empty())
	line.xp=247
	for i in [0,1,4,5,6,7]:
		var amount=line.wallet()
		line.buy(i)
		line.buy(i)
		assert(line.wallet()==amount-line.SHOP[i][2]*100)
	var data=s.book.encode_to_text()
	var money=line.wallet()
	s.menu()
	s.book.clear()
	assert(s.book.parse(data)==OK)
	s.board()
	assert(line.closed and line.wallet()==money)
	line.pick(0)
	line.advance()
	assert(line.day==2 and line.seats==4 and line.guests.size()==4)
	step(220)
	print("PASS purchases, level & money guards, save, reload, 4 seats")
	for k in 14:
		var pos=g.cam.unproject_position(g.storage[g.station_id(k)].origin)
		print("HIT ",k," ",pos)
		assert(g.mouse_cook.source(pos)==k)
	await shot("expanded")
	for k in [10,8,12,13]:
		var pos=g.cam.unproject_position(g.storage[g.station_id(k)].origin)
		mouse(pos,true)
		move(center(),-550)
		mouse(center(),false)
		step(139)
	assert(13 in g.entered and 14 in g.entered and g.selected[5] and g.selected[6])
	assert(g.chef.under()!="")
	for i in 940:
		move(center(),30.*cos(i*.15))
		step(1)
		if g.progress>=96:break
	assert(g.chef.under()=="")
	await shot("kitchen")
	g.serve()
	assert(g.phase=="plate")
	step(168)
	await shot("meal")
	var dest=line.guest_at(3)
	assert(dest!=null)
	mouse(Vector2(990,50),true)
	assert(line.paid and s.order==dest.id)
	print("PASS corn + pea contact, texture, plate, click fourth seat")
	g.queue_free()
	await process_frame
	quit()
func shot(tag):
	if DisplayServer.get_name()=="headless":return
	g.get_node("HUD/Panel").queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../growth/"+tag+".png")
