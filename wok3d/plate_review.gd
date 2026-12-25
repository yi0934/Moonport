extends SceneTree
var g
func _initialize():call_deferred("run")
func run():
	g=load("res://main.tscn").instantiate()
	g.sandbox=true
	root.add_child(g)
	g.set_process(false)
	g.service.persist=false
	g.get_node("HUD").visible=false
	for noodle in [true,false]:
		g.noodles=noodle
		g.selected=[true,true,false,noodle,false]
		g.reset()
		for k in [KEY_O,KEY_P,KEY_P,KEY_2,KEY_1,KEY_4 if noodle else KEY_7,KEY_0 if noodle else KEY_9,KEY_8]:
			g.key_down(k)
			g.key_down(KEY_E)
		g.keys[KEY_J]=true
		for j in 1150:
			g._process(1./30.)
			if g.progress>=95 and g.active<0:break
		print(g.progress," ",g.broken)
		g.serve()
		assert(g.phase=="plate")
		for i in 72:g._process(1./30.)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../"+("NoodleDish" if noodle else "RiceDish")+".png")
	g.queue_free()
	await process_frame
	quit()
