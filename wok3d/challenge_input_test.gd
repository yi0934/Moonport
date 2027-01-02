extends "res://night_run.gd"
# Select the featured day and the previous visitor variant, then replay
# input events on a real ticket. No changes to temperatures, scores or clocks.
func start():
	seed(2186)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	line=g.service.line
	line.random.seed=27186
	for j in 30:g._process(1./steps)
	var wins=0
	for variant in [4,5,6,7]:
		g.service.menu()
		g.service.book.clear()
		g.service.waves.clear()
		var id=26 if variant<6 else 20
		g.service.book.set_value("shop","day",5 if variant<6 else 6)
		g.service.book.set_value("study","stock",[0])
		g.service.book.set_value("v27","history",{id:line.Trials.STYLES[variant^1]})
		g.service.board(true)
		first=true;last_mode="";phase_time=0.;requests.clear();trial=-1
		for n in 1650:
			frame+=1
			if g.phase=="plate":
				if g.clock-g.served_at>1.:mouse(Vector2(177+line.stride()*(focus_slot+.5),65))
			elif n>=steps*15:run_input()
			g._process(1./steps)
			if n%90==0:await process_frame
			if line.paid:
				var b=line.last_bill
				var salt=g.chef.checkpoints.get(5,{})
				var soy=g.chef.checkpoints.get(6,{})
				print("RESULT ",variant," / ",trial," ",line.Trials.NAMES[variant]," salt %.1fC %.1f%% soy %.1fC %.1f%% plate %.1fC %.1f%% moisture %.1f aroma %.1f toss %d gold %d lifts %d quality %d match %d%%"%[salt.t,salt.p,soy.t,soy.p,g.heat,g.progress,g.wet,g.aroma,g.impacts,g.gold_count,g.service.lifts,b.dish.score,b.pct]," stages=",b.stages," won=",b.won," ",b.why)
				if g.service.order==id and variant==trial and b.won and b.stages==[1,1,1] and b.pct==100:wins+=1
				break
		if not line.paid:print("TIMEOUT ",variant," ",g.phase," ",trial)
	print("Completed ",wins,"/4")
	g.queue_free()
	await process_frame
	quit(0 if wins==4 else 1)
