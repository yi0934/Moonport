extends SceneTree
func _initialize():call_deferred("run")
func snap(tag):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../Day"+tag+".png")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	g.service.book.clear()
	g.service.board()
	var line=g.service.line
	assert(line.remaining==130.)
	for i in 180:g._process(1./60.)
	await snap("Start")
	for k in 12:
		var pos=g.station_label(k)
		print(k," ",pos," ",g.mouse_cook.source(pos))
		assert(g.mouse_cook.source(pos)==k)
	line.clear_pan()
	assert(abs(line.remaining-127.)<.01)
	line.tick(126.99)
	g._process(.02)
	await snap("End")
	assert(line.closed)
	line.tick(12.)
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=line.shop_view.NEXT.get_center()
	g._input(click)
	assert(line.panel==1)
	click.position=Vector2(302,433)
	g._input(click)
	assert(line.picked<0)
	click.position=line.shop_view.confirm_rect().get_center()
	g._input(click)
	assert(line.picked>=0)
	g.key_down(KEY_SPACE)
	for d in range(2,12):
		assert(line.day==d and line.remaining==[132,134,136,138,140,150,160,170,180,180][d-2])
		g._process(.016)
		line.tick(181.)
		assert(line.closed)
		line.pick(0)
		g.key_down(KEY_SPACE)
	print("PASS days 1-11")
	g.queue_free()
	await create_timer(.3).timeout
	quit()
