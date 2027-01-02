extends "res://onboarding_test.gd"
# Exercise real orders and closing transitions with a private, in-memory book.
const Recipe=preload("res://chen_recipe.gd")
func make_dish():
	g.phase="cook"
	for k in [g.OIL,g.EGG1,g.MAIN,g.SALT,g.SOY,g.ONION]:
		g.add_contact(k)
	g.chef.state[1].heat=9.
	g.chef.state[7].heat=1.
	g.seasoning.contact={5:32.,6:62.,7:85.}
	g.seasoning.doses={5:.45,6:.55}
	g.progress=96.
	g.slick=1.
	g.wet=31.
	g.mix=6.
	g.broken[0]=1.
	g.aroma=96.
	s.strikes=12
	g.char_level=0.

func reload_night():
	var saved=s.book.encode_to_text()
	s.book=ConfigFile.new()
	check(s.book.parse(saved)==OK,"parse current night")
	s.board(true)

func verify_shifts():
	start_day(0)
	check(c.stock.is_empty() and s.screen=="" and l.day==1,"new career skips stock")
	start_day(1)
	check(s.mode=="order" and c.stock.is_empty(),"first morning on load")
	l.tick(3.)
	var guest=l.guest_at(0)
	var id=guest.id
	make_dish()
	for noodle in [true,false]:
		g.noodles=noodle
		l.requests[id].dish[2]=noodle
		var plan=Recipe.from_guest(l,guest)
		check(plan.egg and plan.noodle==noodle,"Chen follows the guest")
		var full=l.bill(id)
		check(full.pct==100 and full.dish.score>=85 and l.missing_base(id).is_empty(),"complete staple")
		for k in [g.EGG1,g.MAIN,g.SALT,g.SOY,g.ONION]:
			var t=g.entered[k]
			g.entered.erase(k)
			var partial=l.bill(id)
			check(partial.pct<100 and partial.pay<full.pay and partial.pay>0 and l.missing_base(id).size()==1,"missing ingredient "+str(k))
			if k==g.EGG1:
				g.entered[g.EGG2]=t
				check(l.bill(id).pct==100,"either egg slot counts")
				g.entered.erase(g.EGG2)
			g.entered[k]=t
		g.noodles=not noodle
		check(l.missing_base(id)==PackedStringArray(["面条" if noodle else "米饭"]) and l.bill(id).pct<100,"staple mismatch")
		g.noodles=noodle
	g.serve()
	check(l.practice.is_empty(),"preview never awards progress")
	l.drawn.append(guest.token)
	l.deliver(0)
	check(l.paid and l.practice.get(1)==1 and l.found.is_empty(),"one delivery records training")
	l.learn(l.last_bill.dish,100)
	check(l.practice[1]==1,"once per day")
	l.learn({"raw":true,"tags":[0],"score":90},100)
	check(not l.practice.has(0),"undercooked dishes do not count")
	l.learn({"tags":[0],"score":95},99)
	l.learn({"tags":[0],"score":74},100)
	check(l.practice.get(0)==0,"revealed but unqualified")
	l.learn({"tags":[0],"score":75},100)
	check(l.practice[0]==1,"first practice")
	# This research-only replay does not sell food after its first order.
	s.book.set_value("shop","cash_cents",50000)
	var studies=[]
	for d in range(1,11):
		check(l.day==d and not l.closed,"open "+str(d))
		if d==2:l.learn({"tags":[0],"score":75},100)
		if d==3:
			l.learn({"tags":[0],"score":84},100)
			check(l.practice[0]==2 and 0 not in l.found,"final exam threshold")
			l.learn({"tags":[0],"score":85},100)
			check(0 in l.found and l.fresh==[0],"mastered on different days")
		var today=l.studied_today.size()
		l.end_shift()
		reload_night()
		check(l.training_count==today and l.studied_today.is_empty(),"count unique skills across a closing reload")
		check(l.closed and l.day==d and (0 in l.found)==(d>=3),"journal survives reload")
		if d%3==0:
			check(c.can_study() and l.pending_study(),"research available")
			press(KEY_ENTER)
			check(l.panel==1 and l.closed,"research preview")
			studies.append(d)
			if d!=6:
				l.pick(0)
				reload_night()
				var food=s.book.get_value("study","food").duplicate()
				l.pick(1)
				check(l.picked==0 and not c.can_study() and s.book.get_value("study","food")==food,"no second pick")
			else:
				check(l.picked==-1,"skip research on night six")
		else:
			l.shop_view.open_prop(0)
			l.pick(0)
			press(KEY_ENTER)
			check(l.panel==0 and l.picked==-1 and not c.can_study(),"blocked on "+str(d))
			press(KEY_RIGHT)
			check(l.shop_view.cursor==0,"keyboard focuses ingredient basket")
			press(KEY_BACKSPACE)
		press(KEY_ENTER)
		check(s.screen=="" and not l.closed and l.day==d+1,"next shift starts without stock page")
	check(studies==[3,6,9] and s.book.get_value("study","food")==[1,2],"one choice per three nights")
	return true

