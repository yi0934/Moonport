extends "res://onboarding_test.gd"
const Dish=preload("res://chen_food.gd")
const Pictures=preload("res://order_pictures.gd")
const Trials=preload("res://trials.gd")

func verify_shifts():
	start_day(1)
	l.tick(3.)
	var a=l.guests[0]
	var f=g.seasoning
	var r=l.requests[a.id]
	check(a.id==6 and f.customer()==6,"Xiao Man is selected")
	check(f.cue(6).contains("主食"),"wait for the staple")
	check(Pictures.target(l,a).sides.is_empty(),"plain egg rice")
	g.phase="cook"
	g.add_contact(g.EGG1)
	g.add_contact(g.MAIN)
	g.progress=17.
	check(f.cue(6).contains("18%"),"salt not open yet")
	g.progress=22.
	check(f.cue(6).contains("现在按住 Q"),"Q opens first")
	f.start(0)
	f.tick(.45)
	f.finish(0)
	check(f.next_pour(6)==1 and not f.contact.has(5),"queued is not in contact")
	g.pantry.undo()
	check(f.next_pour(6)==0 and not f.doses.has(5),"undo reopens salt guide")
	g.progress=63.
	check(f.next_pour(6)==1,"late salt cannot hide soy")
	g.progress=26.
	f.doses[5]=.45
	g.add_contact(5)
	check(f.cue(6).contains("50%"),"wait until soy window")
	g.progress=53.
	check(f.cue(6).contains("现在按住 E"),"E after salt")
	f.doses[6]=.55
	g.add_contact(6)
	g.progress=96.
	g.add_contact(g.ONION)
	check(f.next_pour(6)==-1 and f.contact_issue(6,5)=="" and f.contact_issue(6,6)=="","actual contact remains frozen")
	check(l.bill(6).pct==100,"matching picture and seasoning gives full match")
	for style in f.TYPES.size():
		r.style=style
		var taste=f.profile(6)
		for i in 2:
			var w=f.limits(6,i)
			check(f.sweet_spot(6,i)>w.x and f.sweet_spot(6,i)<w.y,"best timing is inside the green zone")
			f.doses[5+i]=taste[i+1]
			for value in [w.x,w.y]:
				f.contact[5+i]=value
				check(f.problem(6,5+i)=="","inclusive guide boundary")
			f.contact[5+i]=w.x-.1
			check(f.problem(6,5+i).ends_with("早了"),"early")
			f.contact[5+i]=w.y+.1
			check(f.problem(6,5+i).ends_with("晚了"),"late")
	for v in Trials.STYLES.size():
		r.style=Trials.STYLES[v]
		r.trial=v
		for i in 2:
			var w=f.limits(6,i)
			check(w.x<w.y and Trials.contact_ok(v,i,w.x,absi(w.z)) and Trials.contact_ok(v,i,w.y,absi(w.z)),"challenge guide is achievable")
			if w.z!=0:check(not Trials.heat_ok(absi(w.z)-signi(w.z),w.z),"heat boundary")
	r.style=0
	r.trial=0
	g.chef.checkpoints[g.SOY].p=71.
	f.doses[6]=.55
	f.contact[6]=71.
	check(f.problem(6,6)=="" and f.contact_issue(6,6).ends_with("晚了"),"trial deadline takes priority in HUD")
	r.trial=-1
	var sample=Dish.new(g,Dish.prepare(g),g,0,1.09)
	for id in c.Market.NAMES.size():
		c.configure([id])
		var slot=c.stock[0]
		r.dish[3]=[slot]
		for pasta in [true,false]:
			r.dish[2]=pasta
			var before=r.duplicate(true)
			var ticket=Pictures.target(l,a)
			sample.setup(ticket,23)
			Pictures.garnish(sample)
			check(r==before and ticket.noodle==pasta and ticket.egg and ticket.onion and ticket.menu[ticket.sides[0]]==id,"ticket uses today's catalog")
			check(sample.live.any(func(part):return part.id==Dish.Food.SIDE_MODELS[slot]),"garnish drawn")
			check(sample.main[0].visible!=pasta and sample.main[1].visible==pasta,"correct main")
	check(l.served==0 and not l.paid,"no sale during previews")
	print("Order guide and target plates verified")
	return true
