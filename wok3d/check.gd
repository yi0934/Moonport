extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	g.sandbox=true
	g.review_grip=true
	root.add_child(g)
	g.set_process(false)
	for hand in g.hands:
		var sk=hand[0]
		assert(sk.get_bone_count()==26)
		var i=hand[1].bones[7]
		g.grip_test=1.
		for frame in 16:g.animate_hands()
		var open=sk.get_bone_pose_rotation(i)
		g.grip_test=0.
		for frame in 16:g.animate_hands()
		assert(open.angle_to(sk.get_bone_pose_rotation(i))>.25)
	assert(g.chunks.size()==19)
	assert(g.rice.mm.instance_count==7600)
	for i in 5:
		g.key_down(KEY_1+i)
		assert(g.pantry.pick==i+3)
	g.key_down(KEY_O)
	g.key_down(KEY_E)
	g.serve()
	assert(g.phase=="cook")
	g.keys[KEY_J]=true
	for k in [KEY_P,KEY_P,KEY_3,KEY_4,KEY_5,KEY_9,KEY_6,KEY_8]:
		g.key_down(k)
		g.key_down(KEY_E)
	assert(g.energy==0 and g.entered.size()==0)
	for i in 2200:
		g._process(1./60.)
		if g.progress>=92 and g.active<0:break
	assert(g.energy>0 and g.entered.size()==6+g.selected.count(true) and g.flavor=="咸鲜")
	g.serve()
	assert(g.phase=="plate" and g.impacts==0)
	var size=g.garnish.size()
	g._process(.016)
	assert(size==g.garnish.size() and g.plate.visible)
	g.keys[KEY_J]=false
	g.reset()
	for k in [KEY_O,KEY_P,KEY_P,KEY_0]:
		g.key_down(k)
		g.key_down(KEY_E)
	assert(g.energy==0 and g.strands.size()==57)
	for i in 2000:
		g._process(1./60.)
		if g.progress>5 and g.active<0:break
	# Physical contact selects the strands. Measure the lift and release of the bundle.
	g.keys[KEY_I]=true
	var highest=0.
	var lifted=0
	for i in 48:
		g._process(1./60.)
		var count=0
		for strand in g.strands:
			for point in strand.pts:
				highest=maxf(highest,point.y)
				if point.y>1.22:count+=1
		lifted=maxi(lifted,count)
	g.keys[KEY_I]=false
	for i in 60:g._process(1./60.)
	var settled=0.
	var remaining=0
	for strand in g.strands:
		for point in strand.pts:
			settled=maxf(settled,point.y)
			if point.y>1.22:remaining+=1
	print("noodle peak ",highest," settled ",settled," elevated points ",lifted," -> ",remaining)
	assert(highest>1.3 and lifted>24 and remaining<lifted*.25)
	print("PASS hands, grain count, choices, early serve, spatula-only, plating, reset, noodle lift & release")
	g.queue_free()
	await create_timer(.4).timeout
	quit()


