extends "res://mouse_test.gd"
# Use a private in-memory career. No writes to the player's book.
var failed=0
var checks=0
var s
var l
var c
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		push_error("FAIL "+label)
func start_day(d,gear=[]):
	s.menu()
	s.book.clear()
	s.waves.clear()
	s.book.set_value("shop","day",d)
	s.book.set_value("v2","gear",gear)
	s.board(true)
func press(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	s=g.service
	s.persist=false
	l=s.line
	c=l.career
	l.random.seed=2718
	seed(2186)
	var ok=verify_shifts()
	g.queue_free()
	await process_frame
	print("Onboarding checks ",checks,", failures ",failed)
	quit(0 if ok==true and failed==0 else 1)
func verify_shifts():
	for d in range(1,4):
		start_day(d)
		check(l.gentle() and l.remaining==[130,132,134][d-1],"opening duration")
		check(is_equal_approx(g.seasoning.tolerance(),[.2,.18,.15][d-1]),"dose tolerance")
		if d==1:
			check(l.guests[0].id==6 and l.recipe(6).contains("鸡蛋"),"first dish is egg fried rice")
		l.tick(2.)
		check(l.guests[1].time<0 and l.guests[2].time<0,"staggered arrivals")
		check(g.seasoning.customer()==l.guests[0].id,"first guest suggested")
		l.tick(14.)
		mouse(Vector2(632,40),true)
		l.tick(.1)
		check(g.seasoning.customer()==l.guests[1].id,"player selection preserved")
		var vip=0
		for j in 12:
			var a=l.guests.pop_front()
			var ticket=l.requests[a.id]
			if ticket.kind:
				vip+=1
				check(is_equal_approx(g.seasoning.tolerance(a.id),.106),"VIP unchanged")
			else:
				check(ticket.style in [[0],[0,1],[0,1,4]][d-1] and ticket.dish[3].is_empty(),"ordinary order")
				check(not l.rush(a.id) and not l.critic(a.id) and a.max>=[115,108,100][d-1],"no rush")
			l.street.leave(a,false)
			l.arrive(a.seat)
		check(vip==int(d==3),"one optional VIP only on day 3")
		l.tick(200.)
		check(l.closed and not l.finishing,"empty pan closes")
	start_day(1)
	l.tick(125.)
	g.phase="cook"
	g.add_contact(g.MAIN)
	l.tick(5.)
	check(l.finishing and not l.closed and l.remaining==15.,"last call")
	var left=l.guests[0].left
	l.tick(13.)
	check(l.guests[0].left==left,"last guest protected")
	g.phase="plate"
	var seat=l.guests[0].seat
	l.drawn.append(l.guests[0].token)
	l.deliver(seat)
	l.deliver(seat)
	check(l.paid and l.served==1,"one payment")
	press(KEY_SPACE)
	check(l.closed and s.book.get_value("shop","day")==2,"no second pan")
	start_day(1)
	l.tick(129.)
	g.phase="cook"
	g.add_contact(g.MAIN)
	l.tick(16.1)
	check(l.closed and l.served==0,"strict grace cap")
	start_day(8)
	s.book.set_value("shop","cash_cents",18000) # cover the ninth-night rent
	l.end_shift()
	check(not c.relaxed,"standard by default")
	l.shop_view.open_prop(0)
	mouse(l.shop_view.PACE.get_center(),true)
	press(KEY_ENTER)
	l.advance()
	check(l.day==9 and l.remaining==170. and l.gentle(),"existing career choice")
	check(l.guests[0].max>=108 and not l.rush(9),"relaxed late day")
	var vip_guest=l.guest_at(2)
	check(c.kind(vip_guest.id)>0 and vip_guest.left>=l.remaining,"optional challenge waits until closing")
	l.tick(200.)
	l.pick(0)
	l.shop_view.open_prop(0)
	check(c.relaxed and l.panel==4,"pace saved")
	press(KEY_TAB)
	press(KEY_ENTER)
	l.advance()
	check(not l.gentle() and l.rush(9) and l.day==10 and l.remaining==180.,"standard restored")
	l.tick(179.)
	g.phase="cook"
	g.add_contact(g.MAIN)
	l.tick(1.)
	check(l.closed,"standard closes on time")
	return true
