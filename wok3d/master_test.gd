extends "res://mouse_test.gd"
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	var line=s.line
	s.persist=false
	s.book.clear()
	s.book.set_value("shop","cash_cents",400000)
	s.book.set_value("shop","day",7)
	s.book.set_value("v2","xp",410)
	s.board()
	line.tick(200.)
	for slot in 3:
		line.buy(slot)
		assert(line.offer(slot)==slot)
	line.pick(0)
	line.advance()
	assert(line.day==8 and line.gear==[0,1,2])
	g.heat=220
	g.add_contact(8)
	assert(g.heat==209)
	assert(g.seasoning.tolerance()==.106)
	line.tick(200.)
	line.shop_view.open_prop(line.shop_view.Spot.TILL)
	await shot("master")
	for slot in 3:
		var balance=line.wallet()
		var cost=line.MASTER[slot][2]
		if line.panel==0:mouse(Vector2(1192,420),true)
		var p=line.shop_rect(slot).get_center()
		mouse(p,true)
		mouse(p,false)
		assert(line.wallet()==balance)
		mouse(line.shop_view.confirm_rect().get_center(),true)
		mouse(Vector2(1192,420),true)
		mouse(p,true)
		mouse(line.shop_view.confirm_rect().get_center(),true)
		assert(line.wallet()==balance-cost*100 and slot+8 in line.gear)
	var disk=s.book.encode_to_text()
	s.menu()
	s.book.clear()
	s.book.parse(disk)
	s.board()
	line.pick(0)
	line.advance()
	assert(line.day==9 and line.gear==[0,1,2,8,9,10])
	g.heat=220.
	g.add_contact(8)
	assert(g.heat==214.5)
	assert(g.seasoning.tolerance()==.1484)
	print("PASS day 7 gating, day 8 purchase once, day 9 reload, thermal and dose upgrades")
	var grades=[]
	for i in 2:
		g.clock=42.
		line.clear_pan()
		g.start_hob() # Both trials start at the same temperature, without residual heat.
		if i==1:line.gear.erase(9)
		g.phase="cook"
		g.add_contact(g.MAIN)
		for j in 175:
			move(center()+Vector2(153.*sin(j*.17),0),153.*(sin(j*.17)-sin((j-1)*.17)))
			step(1)
		grades.append([s.strikes,g.aroma])
	print("spatula A/B ",grades)
	assert(grades[0][0]>0 and grades[0][0]==grades[1][0])
	assert(absf(grades[0][1]-grades[1][1]-2*grades[0][0])<.01)
	print("PASS tier 2 aroma boost")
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
