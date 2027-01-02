extends "res://onboarding_test.gd"

# The guided transition must not silently enable relaxed mode, suppress
# featured diners, or weaken their scoring rules.
func verify_shifts():
	for d in range(3,11):
		start_day(d)
		s.book.set_value("shop","cash_cents",50000) # queue-only simulation
		var extra=maxi(0,15-3*(d-3))
		check(l.closing_buffer()==extra,"closing allowance %d"%d)
		check(l.gentle()==(d==3) and not c.relaxed,"no manual override")
		check(l.guided()==(d<=7),"recommendations expire")
		if d<=7:
			check(c.kind(l.guest_at(2).id)==c.featured(d),"featured third")
			check(is_equal_approx(g.seasoning.tolerance(),[.15,.14,.13,.12,.11][d-3]),"seasoning runway")
			check(is_equal_approx(g.seasoning.tolerance(l.guest_at(2).id),.106),"challenge keeps precision")
		if d in [4,5]:
			for seat in 2:check(not l.high_effort(l.guest_at(seat).id),"ordinary opening")
		if d==4:
			check(l.guest_at(2).left>=l.remaining,"VIP can wait")
			check(not l.critic(11) and l.rush(9),"rush only on fourth day")
			check(not l.can_offer(0) and not l.can_offer(9),"space out hard orders")
		l.tick(20.)
		g.phase="cook"
		g.add_contact(g.MAIN)
		l.tick(l.remaining)
		if extra>0:
			check(l.finishing and is_equal_approx(l.remaining,float(extra)),"buffer honored")
			var count=l.serial
			l.tick(extra-.1)
			check(l.serial==count and not l.closed,"no new arrivals during buffer")
			l.tick(.11)
		check(l.closed and not l.finishing and s.book.get_value("shop","day")==d+1,"close once")
		l.tick(180.)
		check(s.book.get_value("shop","day")==d+1,"no duplicate closing")
	for d in [4,5,6,7,8,12,17]:
		start_day(d,[4])
		check(l.seats==4,"bench")
		for a in l.guests:
			check(a.left>=25.+l.patience_floor(a.id),"time for the fourth seat")
		for i in 25:
			var a=l.guests.pop_front()
			l.street.leave(a,false)
			l.arrive(a.seat)
			var ids=[]
			for guest in l.guests:
				check(guest.id not in ids,"unique simultaneous tickets")
				ids.append(guest.id)
		l.tick(201.)

	return true

