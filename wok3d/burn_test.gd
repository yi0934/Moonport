extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	g.service.book.clear()
	g.service.board()
	var readings=[]
	for power in [1,2,3,4,4]:
		g.service.line.clear_pan()
		if readings.size()==4:g.service.line.gear=[0]
		g.phase="cook"
		g.burner=power
		g.add_contact(g.OIL)
		g.slick=1.
		g.add_contact(g.MAIN)
		g.heat=g.TEMPS[power]
		for i in 1440:
			g.clock+=1./120.
			g.physics(1./120.)
			if i==359:assert(g.char_level==0)
			if i in [599,959,1439]:print("fire=",power+1," gear=",g.service.line.gear," t=",(i+1)/120.," char=",g.char_level)
		readings.append(g.char_level)
	assert(readings[3]>10 and readings[2]<readings[3] and readings[1]<readings[2] and readings[0]<readings[1])
	assert(absf(readings[4]/readings[3]-.75)<.001)
	print("PASS delayed scorch, actual heat and seasoned wok")
	g.queue_free()
	await process_frame
	quit()
