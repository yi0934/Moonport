extends "res://cycle_test.gd"
# Exercise payment and replay against an isolated in-memory ConfigFile.
func verify_shifts():
	var encore=l.encore
	start_day(1)
	l.tick(3.)
	var a=l.guest_at(0)
	var id=a.id
	make_dish()
	g.seasoning.marked=a.token
	var safe=l.bill(id)
	check(safe.pct==100 and safe.finish_tip==0,"ordinary pan can serve without tossing")
	for p in [79.9,80.,96.,96.1]:
		g.progress=p
		check(encore.can_risk(id)==(p>=80. and p<=96.),"offer boundary "+str(p))
	g.progress=93.
	g.pantry.remember(g.ONION)
	encore.launch()
	g.impacts+=1
	encore.catch_bonus(false)
	check(not encore.can_risk(id) and l.bill(id).finish_tip==0,"miss spends offer only")
	encore.reset_pan()
	encore.launch()
	g.impacts+=1
	encore.catch_bonus(true)
	var result=l.bill(id)
	check(result.finish_tip==400,"gold catch")
	var token=a.token
	a.token=122
	check(l.bill(id).finish_tip==0,"replacement ticket cannot inherit tip")
	a.token=token
	g.char_level=5.1
	check(l.bill(id).finish_tip==0,"char limit")
	g.char_level=0.
	g.progress=100.01
	check(l.bill(id).finish_tip==0,"late finish")
	g.progress=96.
	g.pantry.undo()
	check(not encore.landed and not encore.can_risk(id),"undo does not bank or re-arm a tip")
	l.clear_pan()
	make_dish()
	g.seasoning.marked=a.token
	encore.launch()
	g.impacts+=1
	encore.catch_bonus(true)
	g.serve()
	l.drawn.append(a.token)
	var cash=l.cash()
	l.deliver(0)
	l.deliver(0)
	check(l.cash()==cash+l.last_bill.pay and l.last_bill.finish_tip==400 and l.served==1,"one transaction")
	check(encore.last().is_empty(),"ordinary orders do not replace the last challenge")
	start_day(3)
	s.book.set_value("shop","cash_cents",20000)
	c.configure([9,10])
	l.tick(22.)
	var guest=l.guest_at(2)
	var req=l.requests[guest.id]
	check(req.kind==1,"first quality ticket")
	req.dish[3]=[c.menu_ids.find(10)]
	req.trial=0
	req.style=0
	var waiting=l.guest_at(0)
	var original=l.requests[waiting.id].duplicate(true)
	make_dish()
	g.selected[req.dish[3][0]]=true
	g.chef.checkpoints={5:{"p":32.,"t":218.},6:{"p":62.,"t":218.}}
	g.wet=45.
	g.phase="plate"
	var snapshot=g.chef.evaluate()
	# A fully matched challenge may clear the target with techniques. If
	# it falls short, the receipt and retry hint must use the base score.
	snapshot.foundation=80
	snapshot.score=85
	snapshot.mult=g.chef.quality_multiplier(85)
	check(l.bill(guest.id,snapshot).won,"techniques can clear the final score target")
	snapshot.score=84
	snapshot.mult=g.chef.quality_multiplier(84)
	var miss=l.bill(guest.id,snapshot)
	check(miss.dish.score==80 and miss.dish.tags.is_empty() and encore.advice(guest.id,miss).contains("差 5 分"),"missed challenge uses base score gap")
	snapshot.foundation=84
	snapshot.tags=[]
	var near=l.bill(guest.id,snapshot)
	var tip=encore.advice(guest.id,near)
	check(near.stages==[1,1,-1] and tip.contains("差 1 分") and tip.contains("水多") and tip.contains("转小火"),"explain exact score gap")
	g.impacts=1
	g.gold_count=1
	check(encore.advice(guest.id,near).contains("盐前、酱后"),"small gap names the missing technique")
	g.impacts=0
	g.gold_count=0
	g.chef.checkpoints[5].p=11.
	var bad_salt=l.bill(guest.id,snapshot)
	check(encore.advice(guest.id,bad_salt).contains("盐段"),"first missed action takes precedence")
	g.chef.checkpoints[5].p=32.
	g.chef.checkpoints[6].p=80.
	g.phase="plate"
	l.drawn.append(guest.token)
	l.deliver(guest.seat)
	check(l.paid and not l.last_bill.won and l.last_bill.pay>0,"failed challenge pays partial")
	l.tick(.1)
	var next=l.guest_at(2)
	var again=l.requests[next.id]
	check(again.get("breather",false) and again.style==0 and again.kind==0 and again.task==0,"regular after loss")
	check(next.max>=80. and not l.critic(next.id) and not l.rush(next.id),"unhurried request")
	check(again.dish[3].size()==1 and again.dish[3][0] in c.stock and again.dish[3]!=req.dish[3],"new stocked side after challenge")
	check(l.guest_at(0)==waiting and l.requests[waiting.id]==original,"existing tickets unchanged")
	l.end_shift()
	c.draft=[7,8]
	c.save_plan()
	reload_night()
	var night=s.book.encode_to_text()
	var plan=c.draft.duplicate()
	check(encore.last().points[6].p==80.,"checkpoint survives save and load")
	var view=l.shop_view
	view.open_prop(view.Spot.BOOK)
	view.click(encore.RETRY.get_center())
	check(view.practicing and encore.replay==guest.id and g.seasoning.customer()==guest.id,"open original order from journal")
	check(c.menu_ids.find(10)>=0 and g.seasoning.style(guest.id)==0,"restore old side and style")
	make_dish()
	g.chef.checkpoints={5:{"p":32.,"t":218.},6:{"p":62.,"t":218.}}
	g.selected[req.dish[3][0]]=true
	g.progress=81.
	check(g.burner==1 and not encore.retry_hint().contains("小火"),"no unnecessary hint on default heat")
	g.adjust_fire(1)
	check(encore.retry_hint().contains("小火"),"show heat cutoff while there is time")
	g.progress=96.
	check(encore.retry_hint().contains("Enter"),"ready in the scoring window")
	g.serve()
	check(l.bill(guest.id).won,"original conditions can be met")
	press(KEY_ESCAPE)
	check(l.closed and not view.practicing and encore.replay<0,"return to counter")
	check(night==s.book.encode_to_text() and c.draft==plan,"practice does not mutate the save or tomorrow's basket")
	for previous in [4,5,6,7]:
		encore.last().request.trial=previous
		var cold_first=previous in [4,7]
		check(encore.contrast(3,0)==(1 if cold_first else 4),"alternate noodle temperatures")
		check(encore.contrast(4,0)==(2 if cold_first else 3),"alternate rice temperatures")
	check(encore.contrast(2,3)==3,"respect the scheduled performance challenge")
	return true
