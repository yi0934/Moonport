extends SceneTree
var g
func _initialize():call_deferred("run")
func snap(tag):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../Arm"+tag+".png")
func step(n):
	for i in n:
		g._process(1./60.)
		assert(g.arms[1].last_error<.001)
func run():
	g=load("res://main.tscn").instantiate()
	g.review_grip=true
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	g.service.book.clear()
	g.service.board()
	step(200)
	for k in [11,0,8]:
		g.pantry.pick=k
		g.pantry.drop()
		step(1)
		for t in [.42,.73,1.54]:
			while g.active>=0 and g.motion<t:step(1)
			if t==.73 or k==0:await snap(str(k)+"_"+str(roundi(t*100)))
		step(160)
	for i in 50:
		var swipe=InputEventMouseMotion.new()
		swipe.position=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))+Vector2(147.*sin(i*.15),0)
		swipe.relative=Vector2(147.*(sin(i*.15)-sin((i-1)*.15)),0)
		g._input(swipe)
		step(1)
		if i in [9,30]:await snap("Sweep"+str(i))
	g.mouse_cook.space(true)
	step(21)
	g.mouse_cook.space(false)
	step(23)
	await snap("Lift")
	print("PASS wrist/elbow reach, stir and lift")
	g.queue_free()
	await create_timer(.3).timeout
	quit()

