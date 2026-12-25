extends SceneTree
var g
func _initialize():
	call_deferred("run")
func run():
	g=load("res://main.tscn").instantiate()
	g.sandbox=true
	g.set_process_input(false)
	root.add_child(g)
	g.set_process(false);g.set_process_input(false)
	g.zoom_egg=true
	for i in 2000:
		if i==1:g.key_down(KEY_O);g.key_down(KEY_E)
		if i==150:g.key_down(KEY_P);g.key_down(KEY_E);g.key_down(KEY_P);g.key_down(KEY_E)
		if i==566:
			for k in [KEY_2,KEY_1,KEY_9,KEY_7,KEY_8]:g.key_down(k);g.key_down(KEY_E)
		g.keys[KEY_J]=i>560 and i<1520
		g._process(1./60.)
		if i in [435,1140]:
			await snap(i)
		if g.progress>95 and g.active<0 and g.phase=="cook":
			g.serve()
			for j in 155:g._process(1./60.)
			await snap(3)
			break
	g.queue_free()
	await create_timer(.5).timeout
	quit()
func snap(i):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../look%d.png"%i)


