extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	for order in 6:
		g.keys.clear()
		s.waves=[[order,6,8]]
		s.board()
		s.line.requests[order].style=g.seasoning.PREF[order]
		g.key_down(KEY_O)
		g.key_down(KEY_E)
		var queued=false
		var n=0
		for frame in 2450:
			g.keys[KEY_A]=frame>=110 and frame<136 or frame>=165 and frame<190
			g.keys[KEY_D]=frame>=137 and frame<162
			if frame==175:
				for k in [KEY_P,KEY_P]:
					g.key_down(k)
					g.key_down(KEY_E)
				for id in s.ORDERS[order][3]:
					g.key_down(KEY_1+id)
					g.key_down(KEY_E)
				g.key_down(KEY_0 if s.ORDERS[order][2] else KEY_9)
				g.key_down(KEY_E)
				
				
			g.keys[KEY_SHIFT]=order in [1,2,3] and frame>230
			var swipe=InputEventMouseMotion.new()
			swipe.position=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))+Vector2(160.*sin(frame*.15),0)
			swipe.relative=Vector2(160.*(sin(frame*.15)-sin((frame-1)*.15)),0)
			g._input(swipe)
			if g.MAIN in g.entered and g.active<0:
				n+=1
				if order in [3,5]:
					if n%100==1 and s.perfect<4 and g.progress<65:g.mouse_cook.space(true)
					if n%100==21:g.mouse_cook.space(false)
				if order==4:
					g.keys[KEY_I]=n in range(55,85) or n in range(202,232)
					if g.keys[KEY_I]:g.mouse_cook.travel=0.
				if order==5 and g.progress>70 and not queued:
					g.key_down(KEY_8);g.key_down(KEY_E)
					queued=true
			g._process(1./60.)
			# The gourmet needs a longer sear after adding beef.
			if order==2 and (g.aroma<65. or g.chef.under()!=""):continue
			if g.progress>=93 and g.active<0 and g.launch_t<0:
				g.serve()
				if g.phase=="plate":break
		# Isolate the six original cooking challenges. Input timing has its own taste_test.
		var p=g.seasoning.profile(order)
		g.seasoning.doses={5:p[1],6:p[2]}
		g.entered[5]=1.
		g.entered[6]=2.
		g.seasoning.contact[5]=40.
		g.seasoning.contact[6]=60.
		if order==2:g.sear=g.heat>=220.
		s.line.deliver(0)
		print(order," ",s.marks," seconds %.1f aroma %.1f burn %.2f toss %d"%[g.elapsed,g.aroma,g.char_level,s.perfect])
		assert(g.phase=="plate" and s.marks.count(true)==3)
		await process_frame
	print("Test complete")
	g.queue_free()
	await create_timer(.18).timeout
	quit()

