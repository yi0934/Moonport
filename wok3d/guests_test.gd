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
	for cycle in 100:
		s.refill()
		var seen={}
		assert(s.waves.size()==10)
		for group in s.waves:
			var count=0
			assert(group.size()==3)
			for id in group:
				assert(not seen.has(id))
				seen[id]=true
				if id<6:count+=1
			assert(count<=1)
		assert(seen.size()==30)
		s.waves.clear()
	s.waves=[[6,8,3]]
	s.board()
	var line=s.line
	assert(line.street.actors.size()==3)
	line.tick(.5)
	assert(line.street.actors[0].node.position.z<0)
	assert(not line.street.actors[2].node.visible)
	assert(line.guest_at(0).left==line.guest_at(0).max)
	line.tick(3.)
	assert(line.street.actors[0].node.position.z==0)
	var old=line.guest_at(0).token
	line.guest_at(0).left=.01
	line.tick(.1)
	assert(line.lost==1 and line.guest_at(0).token!=old)
	assert(line.street.actors.size()==4)
	assert(not line.street.actors[0].happy)
	line.tick(2.)
	assert(line.street.actors.size()==3)
	g.phase="plate"
	assert(line.bill(8).pct==0)
	line.deliver(1)
	assert(line.paid and line.last_bill.pay==0)
	line.key(KEY_SPACE)
	assert(g.phase=="prep" and not line.paid)
	g.phase="plate"
	g.selected[1]=true
	line.requests[3].style=3
	g.seasoning.doses={5:.54,6:.44}
	g.entered={1:0.,4:0.,5:0.,6:0.,7:0.}
	g.seasoning.contact={5:32.,6:60.}
	g.seasoning.high=2
	assert(line.bill(3).pct==75)
	s.perfect=1
	assert(line.bill(3).pct==88)
	line.deliver(2)
	assert(line.paid and s.streak==0)
	var paid_once=line.cash()
	line.deliver(2)
	assert(line.cash()==paid_once)
	for id in range(6,30):
		s.waves=[[id,0,3]]
		s.board()
		line.tick(3.)
		line.requests[id].style=g.seasoning.PREF[id]
		line.requests[id].task=0
		g.noodles=s.ORDERS[id][2]
		for k in s.ORDERS[id][3]:g.selected[k]=true
		g.phase="cook"
		g.entered={g.MAIN:0.,g.EGG1:0.,g.ONION:0.}
		g.progress=96
		for vessel in g.SIDE_IDS:g.age[vessel]=0.
		g.heating=18.
		g.elapsed=120.
		g.char_level=0.
		g.mix=2.8
		g.aroma=25.
		g.wet=36.
		g.slick=1.
		var p=g.seasoning.profile(id)
		g.seasoning.doses={5:p[1],6:p[2]}
		g.entered[5]=1.
		g.entered[6]=2.
		g.seasoning.contact={5:40.,6:60.,3:50.,10:50.,8:32.}
		g.entered[4]=5.
		for k in s.ORDERS[id][3]:g.entered[g.SIDE_IDS[k]]=1.
		s.strikes=5
		s.green=true
		s.lifts=2
		g.sear=true
		g.chef.coated=true
		g.seasoning.high=2
		g.serve()
		assert(s.marks.is_empty())
		line.deliver(0)
		line.deliver(0)
		assert(line.served==1 and s.marks[0] and s.best(id)==s.marks.count(true))
		line.tick(.35)
		assert(line.street.actors[0].bag.visible)
		line.tick(1.6)
		assert(line.street.actors.size()==3)
		assert(line.guest_at(0).left==line.guest_at(0).max)
		await process_frame
	print("PASS expiry, refill, mismatch, special request, no double serving, 24 guests")
	g.queue_free()
	await create_timer(.2).timeout
	quit()
