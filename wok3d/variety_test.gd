extends "res://cycle_test.gd"

func verify_shifts():
	check_window()
	check_tickets()
	check_money()
	return true

func check_window():
	# Other hobs must not consume the apprentice's turn in the rotation.
	for day in [1,2,3]:
		for bench in [[],[4]]:
			s.menu()
			s.waves.clear()
			s.book.clear()
			s.book.set_value("shop","day",day)
			s.book.set_value("v2","gear",bench)
			s.mentor.enabled=true
			s.board(true)
			var seat=s.mentor.my_seat()
			var first=l.guest_at(seat)
			check(first.id==6 and not l.order_for(6)[2],"first rice")
			if day==2:s.mentor.pair=true
			for n in 18:
				var guest=l.guest_at(seat)
				var prior=l.order_for(guest.id).duplicate(true)
				var other=l.guest_at(0)
				l.guests.erase(other)
				l.street.leave(other,false)
				l.arrive(0)
				check(l.order_for(guest.id)==prior,"waiting order unchanged")
				l.rotation.served(prior)
				l.guests.erase(guest)
				l.street.leave(guest,false)
				l.arrive(seat)
				var next=l.order_for(l.guest_at(seat).id)
				var lane=l.rotation.lanes[0]
				check(absi(lane.counts[0]-lane.counts[1])<=2,"balanced apprentice window")
				check(next[3].size()==1 and next[3][0] in c.stock,"stocked single side")
				if prior[3].size():check(next[3]!=prior[3],"rotate extra")
				if n==3:check(lane.counts.min()>=2,"both staples twice in five")
			check(l.rotation.lanes[0].uses.size()==c.stock.size(),"all sides represented")
			s.mentor.clear()
	start_day(5)
	c.configure([0])
	l.rotation.reset()
	var seen_plain=false
	for n in 9:
		var dish=s.ORDERS[7].duplicate(true)
		l.rotation.plan(0,dish,0,false)
		l.rotation.remember(0,dish)
		check(dish[3].is_empty() or dish[3]==[0],"nothing unstocked")
		if dish[3].is_empty():seen_plain=true
	check(seen_plain,"one-item basket includes egg-only breaks")

func check_tickets():
	start_day(1)
	l.tick(18.)
	var e=l.extra_tip
	var guest=l.guest_at(1)
	var id=guest.id
	g.seasoning.marked=guest.token
	g.phase="cook"
	g.noodles=l.order_for(id)[2]
	g.add_contact(g.MAIN)
	g.progress=6.
	e.tick()
	check(e.token<0,"no offer before the player has begun")
	g.progress=12.
	l.requests[id]["breather"]=true
	e.tick()
	check(e.token<0,"breather stays simple")
	l.requests[id]["breather"]=false
	l.requests[id].kind=1
	e.tick()
	check(e.token<0,"no bonus stacked on a challenge")
	l.requests[id].kind=0
	e.tick()
	var kind=e.code
	check(kind in [e.COOL,e.SPRING] and e.active(id),"optional offer")
	var snapshot=e.rng.state
	e.clear_pan()
	e.tick()
	check(e.code==kind and e.rng.state==snapshot,"restart cannot roll again")
	var other=l.guest_at(2)
	check(not e.active(other.id),"fixed recipient")
	var token=guest.token
	guest.token=400
	check(not e.active(id),"new customer cannot collect old tip")
	guest.token=token
	var salt={"t":180.,"p":34.,"gold":0,"lifts":0}
	var soy={"t":250.,"p":60.,"gold":1,"lifts":1}
	g.chef.checkpoints={5:salt,6:soy}
	g.seasoning.contact[7]=88.
	g.entered[7]=0.
	g.heat=180.
	s.lifts=2
	for k in e.PAY.size():
		e.code=k
		check(e.status()==1 and e.bonus(id,100,{"score":60,"raw":false})==e.PAY[k],"event payout "+str(k))
		check(e.bonus(id,99,{"score":90,"raw":false})==0 and e.bonus(id,100,{"score":59,"raw":false})==0 and e.bonus(id,100,{"score":90,"raw":true})==0,"guard payouts")
	g.heat=220.
	soy.t=210.
	soy.gold=0
	salt.t=210.
	g.seasoning.contact[7]=74.
	s.lifts=1
	for k in e.PAY.size():
		e.code=k
		check(e.status()!=1,"missed "+str(k))
	e.code=e.HOT
	g.chef.checkpoints.erase(6)
	check(e.status()==0,"undo contact reopens the condition")
	l.end_shift()
	check(e.bonus(id,100,{"score":90,"raw":false})==0,"closed counter")

func check_money():
	start_day(1)
	l.tick(3.)
	var a=l.guest_at(0)
	g.seasoning.marked=a.token
	make_dish()
	g.heat=180.
	g.serve()
	l.drawn.append(a.token)
	var baseline=l.bill(a.id)
	var e=l.extra_tip
	e.token=a.token
	e.code=e.COOL
	var win=l.bill(a.id)
	check(win.pay==baseline.pay+300 and win.pct==baseline.pct,"exact tip")
	g.heat=230.
	var miss=l.bill(a.id)
	check(miss.pay==baseline.pay and miss.pct==baseline.pct,"decline has no penalty")
	g.heat=180.
	var before=l.cash()
	l.deliver(a.seat)
	l.deliver(a.seat)
	check(l.cash()==before+win.pay and l.last_bill.surprise==300,"one payment")
