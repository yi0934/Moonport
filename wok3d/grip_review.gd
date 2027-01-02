extends SceneTree
var g
func _initialize():call_deferred("run")
func shot(name,focus,offset):
	g.cam.position=focus+offset
	g.cam.look_at(focus)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../"+name+".png")
func run():
	g=load("res://main.tscn").instantiate()
	g.sandbox=true
	g.review_grip=true
	root.add_child(g)
	g.set_process(false)
	g.get_node("HUD").visible=false
	for i in 30:g._process(1./60.)
	for i in 2:
		var arm=g.arms[i]
		var sk=arm.sk
		print(i," ",arm.angles," ",arm.anchor.global_transform.affine_inverse()*sk.global_transform)
		for k in [2,3,4,14,15,16]:
			print(k," ",arm.anchor.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_pose(k).origin)
		await shot("hold"+str(i),arm.anchor.global_position,Vector3(.1,1.55,2.52))
	for k in [KEY_O,KEY_P,KEY_P]:g.key_down(k);g.key_down(KEY_E)
	for i in 490:
		g._process(1./60.)
		if g.active==1 and g.motion>1.44 and g.motion<1.52:await shot("cracking",g.vessels[1].position,Vector3(-.57,2.2,2.66))
	await shot("stillEgg",g.pan.position,Vector3(0,5,3.3))
	g.keys[KEY_J]=true
	for i in 104:g._process(1./60.)
	await shot("movingEgg",g.pan.position,Vector3(0,5,3.3))
	g.queue_free()
	await create_timer(.33).timeout
	quit()

