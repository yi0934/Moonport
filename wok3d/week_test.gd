extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	s.book.set_value("shop","day",2)
	s.book.set_value("shop","cash_cents",11000)
	s.book.set_value("v2","found",[1,4])
	s.book.set_value("v2","xp",67)
	s.book.set_value("v2","gear",[1])
	s.book.set_value("v2","perks",[])
	s.board()
	var line=s.line
	assert(line.level()==2 and line.gear==[1] and line.day==2 and line.found==[1,4])
	for pair in [[0,1],[23,1],[24,2],[35,2],[71,2],[72,3],[131,3],[132,4],[192,5]]:
		line.xp=pair[0]
		assert(line.level()==pair[1])
	line.xp=67
	assert(line.order_xp(100,70)==8 and line.order_xp(50,70)==4 and line.order_xp(0,95)==0)
	var dish={"score":74,"tags":[1,3,0]}
	line.learn(dish,100)
	dish.score=90
	line.learn(dish,99)
	assert(line.practice=={3:0,0:0} and line.studied_today.is_empty())
	line.learn(dish,100)
	line.learn(dish,100)
	assert(line.practice[3]==1 and line.practice[0]==1 and line.found==[1,4])
	line.store()
	var disk=s.book.encode_to_text()
	s.menu()
	s.book.clear()
	assert(s.book.parse(disk)==OK)
	s.board()
	line.learn(dish,100)
	assert(line.practice[0]==1 and line.practice[3]==1)
	print("PASS V2 save, same-day replay and restore, rating threshold")
	for d in range(2,9):
		line.learn(dish,100)
		assert(line.found.has(0)==(d>=4) and line.found.has(3)==(d>=6))
		assert(line.level()==2 and line.gear==[1] and line.found.has(4))
		assert(line.target()==68+(d-1)*3)
		if d==7:
			assert(line.premium(8))
			line.requests[8]={"style":6,"task":0,"dish":s.ORDERS[8]}
			g.noodles=true
			g.selected[0]=true
			g.add_contact(g.MAIN)
			g.entered[g.EGG1]=0.
			g.entered[g.ONION]=2.
			g.seasoning.doses={5:.38,6:.49}
			g.progress=32.
			g.add_contact(g.SALT)
			g.progress=62.
			g.add_contact(g.SOY)
			g.seasoning.contact[3]=45.
			g.wet=34
			g.mix=8
			s.strikes=12
			g.slick=1.
			g.aroma=100.
			g.progress=96.
			g.char_level=0.
			var good=line.bill(8)
			g.char_level=6.
			var bad=line.bill(8)
			print("Day 7 critic: clean ",good.pct,"% vs excess char ",bad.pct,"%")
			assert(good.pct==100 and bad.pct<good.pct and bad.pay<good.pay)
		line.tick(180.)
		assert(line.closed)
		line.pick(0)
		line.advance()
		await process_frame
	print("PASS 3/5 separate days to master, critic, no permanent reset")
	g.queue_free()
	await process_frame
	quit()

