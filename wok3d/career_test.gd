extends "res://mouse_test.gd"
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	var l=s.line
	var c=l.career
	s.persist=false
	s.book.clear()
	s.book.set_value("shop","cash_cents",200000) # 21 menu-only shifts, no sales
	l.random.seed=451
	s.board(true)
	assert(s.screen=="" and l.remaining==130. and c.stock.is_empty())
	assert(l.guests[0].id==6)
	for day in range(1,22):
		assert(day==l.day)
		for i in 40:
			for a in l.guests:
				var ticket=l.requests[a.id]
				var sides=ticket.dish[3]
				for k in sides:assert(k in c.stock)
				assert(sides.size()<=1 or day>2)
				assert(day>=3 or (ticket.kind==0 and not ticket.task and ticket.style in [0,1,4]))
				if not ticket.kind and a.id>=s.SPECIAL and not l.critic(a.id):
					assert(sides.size()<=1 and not ticket.task and ticket.style in [0,1,4])
				if ticket.style==6:assert(0 in sides or 3 in sides)
				if ticket.style==7:assert(1 in sides)
				if ticket.style==8:assert(2 in sides or 4 in sides)
				if ticket.style==9:assert(ticket.dish[2])
				if ticket.style==10:assert(not ticket.dish[2])
			var a=l.guests.front()
			l.guests.erase(a)
			l.arrive(a.seat)
		l.tick(190.)
		assert(l.closed)
		assert(c.can_study()==(day%3==0))
		if day%3==0:
			l.advance()
			assert(l.closed and l.panel==1)
			if day==3:
				l.closed_key(KEY_R)
				assert(c.choices()[0][0]==12)
			var branch=[0,1,2,0,0,0,1][int(day/3.)-1]
			l.pick(branch)
			assert(l.picked==branch and not c.can_study())
			var learned=c.picked_name
			l.pick((branch+1)%3)
			assert(c.picked_name==learned)
		else:
			l.closed_key(KEY_TAB)
			assert(l.shop_view.cursor==0)
			l.closed_key(KEY_S)
			assert(l.panel==2)
			l.closed_key(KEY_LEFT)
			assert(l.shop_view.chosen==8)
			l.closed_click(l.shop_view.close_rect().get_center())
			assert(l.panel==0)
			l.pick(0)
			assert(l.picked<0 and c.picked_name=="")
		var disk=s.book.encode_to_text()
		var previous=c.picked_name
		s.menu()
		s.book.clear()
		assert(s.book.parse(disk)==OK)
		s.board(true)
		assert(l.closed and c.picked_name==previous and not c.can_study())
		var v=l.shop_view
		v.open_prop(0)
		if day==1:
			mouse(v.side_rect(1).get_center(),true)
			assert(not 1 in c.draft)
			c.toggle(3)
			assert(not c.toggle(0) and c.draft.is_empty())
		if day==3:c.toggle(2)
		if day==12:c.toggle(1)
		if day==15:c.toggle(4)
		v.back()
		l.advance()
		assert(s.screen=="" and not l.closed and l.day==day+1)
		if day==1:
			assert(c.stock.is_empty())
			for k in c.SLOTS:
				assert(not g.vessels[g.pantry.vessel(k)].visible)
				g.pantry.pick=k
				g.pantry.drop()
				assert(g.jobs.is_empty())
		if day>=3:assert(c.known.has(2) and 2 in c.stock)
		if day>=9:assert(0 in l.perks and 4 in l.perks)
		if day==18:assert(c.boost(20))
		await process_frame
	print("PASS 21 days, 840 arrivals, save and resume, study every third night")
	for v in 8:
		l.clear_pan()
		var n=1+int(v/2.)
		var id=[0,17,12,26,20][n]
		l.history[id]=l.Trials.STYLES[v^1]
		l.invitation=n
		l.roll(id)
		l.invitation=0
		var ticket=l.requests[id]
		assert(ticket.trial==v)
		g.noodles=ticket.dish[2]
		g.selected[ticket.dish[3][0]]=true
		var p=g.seasoning.profile(id)
		g.entered={1:0.,4:1.,5:2.,6:3.,7:4.}
		g.seasoning.doses={5:p[1],6:p[2]}
		g.phase="plate"
		g.heat=[210,220,250,250,250,180,175,250][v]
		g.progress=[30,25,25,25,40,45,25,25][v]
		s.strikes=6
		g.gold_count=1 if v==2 else 0
		g.impacts=g.gold_count
		s.lifts=1 if v==5 else 0
		g.chef.enter(5)
		g.seasoning.record(5)
		var snap=g.chef.snapshot()
		g.heat=[218,250,250,250,150,245,250,180][v]
		g.progress=[60,50,50,55,65,67,55,55][v]
		g.gold_count=2 if v==2 else 0
		g.impacts=g.gold_count
		g.sear=g.heat>=220
		g.chef.enter(6)
		g.seasoning.record(6)
		g.seasoning.high=3 if v in [2,3,6,7] else 0
		g.gold_count=g.seasoning.high
		g.impacts=g.gold_count
		g.progress=96.
		s.lifts=2 if v==5 else 0
		g.heat=[218,180,250,250,145,180,270,270][v]
		g.aroma=100
		g.mix=7
		s.strikes=12
		g.slick=1.
		g.wet=39 if g.noodles else 31
		var good=l.bill(id)
		print(v," ",good.pct," ",good.dish.score," ",good.why)
		assert(good.won and good.stages==[1,1,1])
		assert(g.chef.advice(good.dish)!="")
		assert(l.Trials.check(g,v^1,good.dish.score).reason!="")
		var saved=g.chef.snapshot()
		for stage in 3:
			match stage:
				0:g.chef.checkpoints[5].p=-1
				1:g.chef.checkpoints[6].p=0
				2:
					g.heat=220.
					g.progress=90.
					g.gold_count=0
					g.seasoning.high=0
			var bad=l.bill(id)
			assert(bad.stages[stage]==-1 and not bad.won and bad.pct<good.pct and bad.pay>0 and bad.pay<good.pay)
			g.chef.restore(saved.duplicate(true))
		g.chef.restore(snap)
		assert(not g.chef.checkpoints.has(6) and not l.bill(id).won)
	print("PASS 8 variants, 24 dropped stages, 8 incompatible pairs, undo and partial pay")
	l.clear_pan()
	g.phase="cook"
	g.add_contact(g.MAIN)
	g.heat=220.
	g.power=1.
	g.chef.catch_wok()
	var key=InputEventKey.new()
	key.keycode=KEY_K
	key.pressed=true
	g._input(key)
	assert(g.held(KEY_K))
	g.press=.45
	g.chef.stroke(.25)
	assert(g.heat==238.)
	g.chef.stroke(.01)
	assert(g.heat==238.)
	key.pressed=false
	g._input(key)
	assert(not g.held(KEY_K))
	g.stir=.1
	var moisture=g.wet
	var prior=g.mix
	g.chef.stroke(.01)
	assert(g.wet==moisture-2. and g.mix==prior+1.)
	print("PASS active skills heat once and scrape")
	g.queue_free()
	await process_frame
	quit()
