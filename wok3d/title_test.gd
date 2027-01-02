extends "res://onboarding_test.gd"

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	s=g.service
	s.persist=false
	var home=s.home
	var film=home.film
	var previous=s.book.encode_to_text()
	var cash=s.line.cash()
	var remaining=s.line.remaining
	check(film.playing() and s.screen=="home","fresh launch")
	check(ResourceLoader.exists(film.CLIP),"bundled opening soundtrack")
	check(film.Panels.SHEETS.size()==6 and film.Panels.POSES.get_width()>1000,"illustrated opening and portraits")
	for sheet in film.Panels.SHEETS:
		check(sheet.get_width()>1500 and sheet.get_height()>800,"full storyboard spread")
	var graphical=DisplayServer.get_name()!="headless"
	if graphical:
		check(film.player and film.player.is_playing(),"active comic soundtrack")
		check(g.audio.midnight.stream_paused,"no competing music")
		for i in 12:await process_frame
		check(film.player.get_playback_position()>0.,"soundtrack advances")
		# The engine drives playback independently of simulated kitchen ticks.
		film.player.stop()
		step(1)
	else:
		step(450)
		check(film.playing() and not s.mentor.running,"comic doesn't start service")
		step(512)
	check(not film.playing() and film.player==null and not s.mentor.running,"stop comic")
	check(s.book.encode_to_text()==previous and s.line.cash()==cash and s.line.remaining==remaining,"isolated playback")
	check(g.entered.is_empty() and g.impacts==0 and g.jobs.is_empty(),"no cooking state")
	press(KEY_R)
	step(20)
	check(film.playing(),"replay key")
	var muted=g.muted
	press(KEY_M)
	check(g.muted!=muted and film.playing(),"mute while watching")
	press(KEY_M)
	press(KEY_SPACE)
	check(s.screen=="home" and not film.playing(),"skip once, no selection")
	var p=home.REPLAY.get_center()
	mouse(p,true)
	mouse(p,false)
	step(330)
	p=home.rect("home",0).get_center()
	mouse(p,true)
	mouse(p,false)
	check(not film.playing() and s.screen=="home" and film.player==null,"skip during replay")
	if s.mentor.stage:
		var stage=s.mentor.stage
		check(stage.arms.is_empty() and not stage.dining_table,"no archival hand rig or dialogue set in live view")
		check(not g.audio.midnight.stream_paused and not stage.view.transparent_bg and stage.skyline.visible and not stage.sounds.fry.playing,"resume game sound and stage")
	press(KEY_UP)
	check(s.cursor==2,"wrap up")
	press(KEY_DOWN)
	check(s.cursor==0,"wrap down")
	p=home.rect("home",1).get_center()
	move(p,4)
	check(s.cursor==1,"hover order")
	mouse(p,true)
	mouse(p,false)
	check(s.screen=="load","open ledger")
	# Inject empty slot data in memory. Never write or replace a player's save.
	home.slots[0].record=null
	home.slots[0].exists=false
	press(KEY_1)
	check(s.screen=="load" and home.message!="","empty slot")
	p=home.BACK.get_center()
	mouse(p,true)
	mouse(p,false)
	check(s.screen=="home" and s.cursor==1 and not film.playing(),"back to load button")
	press(KEY_R)
	press(KEY_3)
	check(s.screen=="" and s.mode=="free" and not film.playing(),"shortcut to free")
	s.menu()
	check(not film.playing() and s.cursor==0,"no autoplay on return")
	press(KEY_ENTER)
	check(s.screen=="" and s.line.career.stock.is_empty() and s.mode=="order","opening bypasses stock")
	check(s.mentor.movie=="opening" and s.line.day==1,"main story remains intact")
	print("Title checks ",checks,", failures ",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
