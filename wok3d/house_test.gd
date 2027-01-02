extends "res://cycle_test.gd"

func verify_shifts():
	var h=l.house
	for d in range(1,4):
		s.menu()
		s.book.clear()
		s.book.set_value("shop","day",d)
		s.book.set_value("study","stock",[0,3,5,7])
		s.book.set_value("study","food",[1,2])
		s.book.set_value("v2","gear",[5,6])
		s.board(true)
		check(c.stock.is_empty() and c.known.is_empty(),"early load only eggs")
		for k in c.SLOTS:check(not c.usable(k),"no garnish on counter")
		for guest in l.guests:
			var job=Recipe.from_guest(l,guest)
			check(job.sides.is_empty() and job.egg and job.title in ["鸡蛋炒饭","鸡蛋炒面"],"early customer and demonstration")
			check(not Recipe.plan(job).any(func(part):return part.slot in c.SLOTS),"no side action")
	start_day(1)
	var v=l.shop_view
	s.book.set_value("shop","cash_cents",6500)
	l.end_shift()
	step(95)
	mouse(v.CAT.get_center(),true)
	mouse(v.CAT.get_center(),false)
	check(l.panel==v.GIFTS,"click cat opens gifts")
	check(not h.purchase(h.BELL) and l.wallet()==6500,"insufficient balance")
	s.book.set_value("shop","cash_cents",80000)
	for i in 3:
		var p=v.gift_button(i).get_center()
		mouse(p,true)
		mouse(p,false)
		check(i in h.owned() and not h.purchase(i),"one purchase")
	check(l.wallet()==15800 and l.incomes()==[0,80000],"purchases debit wallet not earnings")
	reload_night()
	check(h.owned()==[0,1,2] and l.wallet()==15800,"permanent gifts")
	l.advance()
	check(l.day==2 and not h.purchase(0),"gifts only after hours")
	l.tick(17.)
	var a=l.guest_at(0)
	var b=l.guest_at(1)
	l.requests[a.id].style=0
	l.requests[a.id].dish[2]=false
	make_dish()
	var expected={79:0,80:300,91:300,92:700,96:700,97:1300,100:1300}
	for score in expected:
		var offer=l.bill(a.id,{"raw":false,"score":score,"mult":1.})
		check(offer.pct==100 and offer.craft==expected[score],"craft threshold "+str(score))
		check(offer.double_pay==(score>=80),"preview only")
		check(offer.pay==(offer.price*100+offer.tip)*(2 if score>=80 else 1),"exact cash")
	check(l.bill(a.id,{"raw":true,"score":100,"mult":1.}).craft==0,"no raw bonus")
	g.entered.erase(g.ONION)
	check(not l.bill(a.id,{"raw":false,"score":100,"mult":1.}).craft,"missing essential disqualifies")
	g.entered[g.ONION]=1.
	g.serve()
	var sale=l.bill(a.id)
	var before=l.cash()
	var pending=b.left
	var time=l.remaining
	check(h.ready("double_day") and h.ready("show_day"),"previews consume nothing")
	check(sale.dish.score>=92 and sale.double_pay,"test dish reaches premier grade")
	l.deliver(a.seat)
	l.deliver(a.seat)
	check(l.cash()==before+sale.pay and l.served==1,"single double payment")
	check(l.reaction.mood==1 and l.last_bill.get("fireworks",false),"customer and fireworks")
	var show_hits=l.show_hits
	var posted=s.book.encode_to_text()
	check(show_hits.active() and show_hits.visible_count==0,"start on the base quality")
	check(show_hits.rows.size()==sale.dish.tags.size() and show_hits.rows.size()>=3,"each technique gets a hit")
	var running_score=show_hits.initial
	var running_pay=show_hits.initial_pay
	for i in show_hits.rows.size():
		var row=show_hits.rows[i]
		check(row.tag==sale.dish.tags[i] and row.cash>=0 and row.points>=0,"preserve book order")
		running_score+=row.points
		running_pay+=row.cash
		show_hits.tick(show_hits.at(i)-show_hits.elapsed+.001)
		check(show_hits.visible_count==i+1 and show_hits.score()==running_score and show_hits.money()==running_pay,"one hit per beat")
	show_hits.tick(1.)
	check(show_hits.complete and show_hits.score()==sale.dish.score and show_hits.money()==sale.pay,"full score and receipt reconcile")
	check(s.book.encode_to_text()==posted,"reveal never awards twice")
	l.clear_pan()
	check(not show_hits.active() and show_hits.rows.is_empty(),"quick next ends old animation")
	make_dish()
	check(is_equal_approx(l.remaining,time+12.) and is_equal_approx(b.left,minf(pending+8.,b.max)),"time and patience")
	l.requests[b.id].style=0
	l.requests[b.id].dish[2]=false
	var again=l.bill(b.id)
	check(not again.double_pay and again.craft>0,"later plates still earn craft")
	h.settle(b,again)
	check(is_equal_approx(l.remaining,time+12.),"no repeated time extension")
	s.menu()
	s.board(true)
	check(not h.ready("double_day") and not h.ready("show_day"),"no replay on same-day reload")
	l.end_shift()
	l.advance()
	check(h.ready("double_day") and h.ready("show_day"),"new day refreshes")
	l.end_shift()
	check(c.draft==[0] and c.known==[0],"greens on day four")
	l.pick(1)
	l.advance()
	l.end_shift()
	check(3 in c.known and 3 not in c.draft and c.toggle(3),"optional sprouts on day five")
	l.advance()
	check(c.stock==[0,3],"chosen veggies reach the counter")
	check_mismatches()
	return true

func check_mismatches():
	start_day(1)
	l.tick(18.)
	var a=l.guest_at(0)
	var b=l.guest_at(1)
	var ticket=l.requests[b.id]
	ticket.style=0
	ticket.dish[2]=true
	make_dish()
	g.serve()
	var dish=g.chef.evaluate()
	var base=dish.foundation
	var mult=g.chef.quality_multiplier(base)
	check(not dish.tags.is_empty() and dish.score>base,"fixture has real techniques")
	var wrong=l.bill(b.id,dish)
	check(wrong.pct<100 and wrong.why.contains("主食不符"),"rice for noodle order")
	check(wrong.dish.score==base and wrong.dish.tags.is_empty() and wrong.dish.mult==mult,"no technique points or multiplier")
	check(wrong.pay==roundi(wrong.price*wrong.pct*mult) and not wrong.tip and not wrong.craft,"partial pay at base quality")
	ticket.dish[2]=false
	ticket.dish[3]=[0]
	var missing=l.bill(b.id,dish)
	check(missing.pct<100 and missing.dish.score==base and missing.dish.tags.is_empty(),"missing garnish")
	ticket.dish[3]=[]
	g.seasoning.doses[5]=.85
	var salty=l.bill(b.id)
	check(salty.pct<100 and salty.dish.tags.is_empty(),"wrong salt dose")
	g.seasoning.doses[5]=.45
	ticket.dish[2]=true
	var right=l.bill(a.id,dish)
	check(right.pct==100 and right.dish.score>base and not right.dish.tags.is_empty(),"other guest keeps techniques")
	var before=l.cash()
	var practice=l.practice.duplicate()
	l.deliver(b.seat)
	check(l.paid and l.cash()==before+wrong.pay and l.last_bill.dish.score==base,"mismatch pays the preview exactly")
	check(l.show_hits.rows.is_empty() and not l.show_hits.active() and l.show_hits.duration()==0.,"no mismatch hit sequence")
	check(l.practice==practice and l.studied_today.is_empty(),"no technique book progress")
