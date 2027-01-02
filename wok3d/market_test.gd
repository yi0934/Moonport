extends "res://cycle_test.gd"
# No disk saves. Cover the exact cent boundary and the overnight menu mapping.
func verify_shifts():
	for d in [3,6,9,12,15,18]:
		for delta in [-1,0,1]:
			start_day(d)
			var price=l.rent_cents(d)
			s.book.set_value("v2","spent",80)
			s.book.set_value("lease","paid",9000)
			s.book.set_value("shop","cash_cents",price+delta+9080)
			l.end_shift()
			check(l.insolvent()==(delta<0),"insolvency boundary")
			var left=l.wallet()
			check(left==(price-1 if delta<0 else delta),"rent paid once from wallet")
			reload_night()
			l.collect_rent()
			check(l.wallet()==left and l.closed and l.insolvent()==(delta<0),"reload and idempotence")
			if delta<0:
				l.advance()
				check(l.closed and not c.can_study() and s.book.get_value("shop","day")==d,"debt stops career")
				press(KEY_R)
				check(s.mentor.day==1 and not l.insolvent() and l.wallet()==0,"restart bankrupt career")
	# Select the first seasonal extras with ordinary counter controls.
	start_day(4)
	l.end_shift()
	step(90)
	var v=l.shop_view
	v.open_prop(v.Spot.FOOD)
	check(c.known.has(3) and not c.draft.has(3),"bean sprouts unlocked without changing the saved menu")
	press(KEY_4)
	v.click(v.tab_rect(1).get_center())
	press(KEY_1)
	press(KEY_2)
	press(KEY_3)
	check(c.draft==[0,3,7,8],"two arrivals, third locked")
	v.back()
	reload_night()
	l.advance()
	check(l.day==5 and c.draft==[0,3,7,8],"saved menu")
	for j in c.stock:
		check(g.pantry.item_name(c.SLOTS[j])==g.side_name(j),"bowl label")
	var counter_node=g.station
	for k in range(7,21):
		s.menu()
		s.book.clear()
		s.book.set_value("shop","day",8)
		s.book.set_value("study","stock",[k])
		s.board(true)
		check(c.draft==[k] and c.stock.size()==1,"catalog id %d"%k)
		var j=c.stock[0]
		var id=g.SIDE_IDS[j]
		var src=g.Visuals.mesh(g,j)
		check(g.station==counter_node,"menu change reuses the physical counter")
		check(g.side_batches[j].mesh==src,"catalog mesh in the visible bowl")
		check(src.get_meta("market_id")==k and src.get_surface_count()==1 and src.surface_get_array_len(0)>0,"mesh")
		check(g.chef.specs[id]==c.Market.PROFILE[k-7],"heating profile")
		for a in l.guests:
			if l.order_for(a.id)[3].is_empty():continue
			var ticket=Recipe.from_guest(l,a)
			check(ticket.sides==[j] and ticket.title.contains(c.Market.NAMES[k]),"guest order on menu")
			check(Recipe.plan(ticket).any(func(p):return p.name==c.Market.NAMES[k]),"mentor order on menu")
			check(l.requests[a.id].style not in [6,7,8],"no contradictory special")
		g.pantry.select(c.SLOTS[j])
		g.pantry.drop()
		step(115)
		check(id in g.entered and g.selected[j],"actual bowl contact")
	start_day(2)
	for p in c.Market.PAIRS:
		check(c.Market.pair(p[1],p[0])==p,"order-independent pair")
		c.configure([p[0],p[1]])
		l.clear_pan()
		make_dish()
		g.sear=true
		var ticket=6
		var card=s.ORDERS[ticket].duplicate(true)
		card[3]=[c.stock[0]]
		l.requests[ticket]={"dish":card,"kind":0,"style":0,"trial":-1}
		for side in c.stock:
			var item=g.SIDE_IDS[side]
			g.add_contact(item)
			g.chef.state[item].heat=g.chef.specs[item][0]+1.
		check(g.pairing_type==p[3],"active cooking effect "+p[2])
		var b=l.bill(ticket)
		check(b.pct==100 and b.combo==p[2] and b.extra==c.Market.TIP[p[3]],"earned "+p[2])
		var goal=p[3]
		if goal==0:g.char_level=6.
		if goal==1:g.progress=91.
		if goal==2:g.sear=false
		if goal==3:g.wet=29.
		var missed=l.bill(ticket)
		check(missed.extra==0 and missed.pct==100,"missed bonus still accepts the combination")
		card[3]=[]
		check(l.bill(ticket).extra==0 and l.bill(ticket).pct<100,"plain order rejects extras")
	start_day(5)
	for k in [3,6]:
		g.pantry.select(k)
		g.pantry.drop()
		step(120)
	check(g.pairing_type==0,"vegetable pairing")
	g.pantry.undo()
	check(g.pairing_type==-1 and g.selected.count(true)==1,"undo removes the effect")
	start_day(2)
	check(g.chef.specs==g.chef.FOOD and g.side_name(0)=="青菜","stock reset")
	return true