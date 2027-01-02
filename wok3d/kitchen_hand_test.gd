extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=preload("res://main.tscn").instantiate()
	g.sandbox=true
	g.review_grip=true
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	var seen={}
	var max_error=0.
	var crack=0.
	var edge=10.
	for i in 16:g._process(1./60.)
	for arm in g.arms:
		assert(arm.sk.get_bone_count()==26)
		assert(arm.contacts>=3)
		var closed=arm.rig.angles.duplicate()
		g.grip_test=1.
		for j in 16:g.animate_hands()
		for j in 5:assert(absf(closed[j]-arm.angles[j])>.08)
		g.grip_test=0.
		for j in 16:g.animate_hands()
	for key in [KEY_O,KEY_P,KEY_2,KEY_9,KEY_6,KEY_7]:
		g.key_down(key)
		g.key_down(KEY_E)
		for i in 215:
			g._process(1./60.)
			var shoulder=g.cam.unproject_position(g.arms[1].shoulder)
			var screen=shoulder/g.get_viewport().get_visible_rect().size
			edge=minf(edge,maxf(screen.x,screen.y))
			for arm in g.arms:
				assert(arm.wrist.is_finite())
				assert(bend_degrees(arm.rig,arm.elbow)<8.5)
				max_error=maxf(max_error,arm.last_error)
				seen[arm.rig.active]=maxi(arm.contacts,seen.get(arm.rig.active,0))
			if g.active in [g.EGG1,g.EGG2]:crack=maxf(crack,g.peel)
			if g.active<0 and i>0:break
	print("Player grip contacts ",seen," shell opening ",crack," length error ",max_error)
	print("Lowest shoulder edge ratio ",edge)
	# Shoulder cap is 0.44 units deep. Keep even the pivot near the edge.
	assert(edge>.98)
	assert(max_error<.0001 and crack>.9)
	for pose in ["wok","ladle","tray","egg","bowl","bottle"]:
		assert(seen.get(pose,0)>=2)
	check_player(g)
	var stage=preload("res://chen_stage.gd").new(g)
	var k=preload("res://chen_kitchen.gd").new()
	k.display("opening")
	var offset=0.
	var samples=0
	var last_x=0.
	for tick in 1140:
		k.tick(1./60.)
		stage.render(k,1./60.,true)
		if tick>0:assert(absf(stage.x-last_x)<.25,"Chef snapped back to the previous burner")
		last_x=stage.x
		check_pose(stage,k)
		if k.action=="chain" and k.pans[k.last].turn>0.:
			var pot=stage.pots[k.last]
			var handle=pot.base.position+pot.pan.transform*pot.grip
			offset=maxf(offset,stage.arms[1][2].position.distance_to(handle))
			samples+=1
	print("Chef toss frames ",samples," slip ",offset," gold ",k.total_gold," dishes ",k.finished.size())
	assert(k.finished.size()==4 and k.total_gold==3)
	assert(samples>50 and offset<.01)
	check_fast_render(stage)

	# Include the oil swirl, changing containers and picking up the spoon again.
	k=preload("res://chen_kitchen.gd").new()
	k.start(1,{"job":0,"id":4,"token":1,"style":0,"sides":[0,1],"egg":true,"noodle":true})
	for tick in 1800:
		k.tick(1./60.)
		stage.render(k,1./60.,false)
		check_pose(stage,k)
		if not k.finished.is_empty():break
	assert(k.finished.size()==1)
	stage.show_food=true
	for shot in ["book","first","table","dinner","pair","promise"]:
		stage.story=shot
		for i in 60:
			k.time=i*.2
			stage.render(k,.2,true)
			check_pose(stage,k)
			for j in 2:
				assert(stage.fingers[j].active==(["sticks","cup"][j] if stage.bowl.visible else ["relaxed","rest"][j]))
	print("Chef wrist bend (deg) ",peak_bend," shoulder offset ",shoulder_offset," handle angle ",handle_error)
	assert(shoulder_offset<.065 and peak_bend.max()<8.5 and handle_error<7.)
	assert(strokes.stir>3. and strokes.lift>4. and strokes.chain>4.)
	g.queue_free()
	await process_frame
	print("Kitchen hand checks passed")
	quit()

func check_fast_render(stage):
	# At 144 Hz some frames share the same 120 Hz simulation tick.
	# An unchanged tick during a walk must not reset the shoulder turn.
	var k=preload("res://chen_kitchen.gd").new()
	k.display("opening")
	var repeats=0
	for n in 480:
		var before=k.time
		var yaw=stage.chen.rotation.y
		k.tick(1./144.)
		stage.render(k,1./144.,true)
		if before==k.time and absf(yaw)>.08:
			repeats+=1
			assert(absf(stage.chen.rotation.y-yaw)<.04)
	assert(repeats>0)

var strokes={"stir":0.,"lift":0.,"chain":0.}
var peak_bend=[0.,0.]
var shoulder_offset=0.
var handle_error=0.

func check_pose(stage,k):
	for i in 2:
		var arm=stage.arms[i]
		var sk=stage.fingers[i].sk
		var suffix="_R" if i==0 else "_L"
		# Test actual imported joints in world space, independently of the IK math.
		var wrist=sk.to_global(sk.get_bone_global_pose(sk.find_bone("Wrist"+suffix)).origin)
		var elbow=arm[1].global_position
		assert(wrist.is_finite())
		assert(arm[0].to_global(Vector3.UP*.56).distance_to(elbow)<.0001)
		assert(arm[1].to_global(Vector3.UP*.56).distance_to(wrist)<.0001)
		var bend=bend_degrees(stage.fingers[i],elbow)
		if stage.dining_table.visible:assert(bend<.5)
		elif k.action in strokes and (i==1)==(k.action=="chain"):
			strokes[k.action]=maxf(strokes[k.action],bend)
		peak_bend[i]=maxf(peak_bend[i],bend)
		var pivot=stage.chen.to_global(Vector3(.544*stage.sides[i],.925,0.))
		shoulder_offset=maxf(shoulder_offset,pivot.distance_to(arm[0].global_position))
	if stage.dining_table.visible:return
	var pot=stage.pots[k.last]
	var left=stage.arms[1][2]
	if left.position.distance_to(pot.base.position+pot.pan.transform*pot.grip)<.001:
		handle_error=maxf(handle_error,rad_to_deg(left.basis.x.angle_to(pot.pan.basis*pot.shaft)))
	if stage.spoon.visible and not k.action in k.ADD:
		var right=stage.arms[0][2]
		assert(right.position.distance_to(stage.spoon.transform*(Vector3.UP*stage.SPOON_GRIP))<.001)
		handle_error=maxf(handle_error,rad_to_deg(right.basis.x.angle_to(stage.spoon.basis.y)))

# Measure rendered joints, not the requested input angle. Keep back-bending
# noticeably tighter than the inward stroke on both mirrored rigs.
func bend_degrees(rig,elbow):
	var sk=rig.sk
	var suffix="_R" if rig.sign_x>0. else "_L"
	var wrist=sk.to_global(sk.get_bone_global_pose(sk.find_bone("Wrist"+suffix)).origin)
	var knuckle=sk.to_global(sk.get_bone_global_pose(sk.find_bone("Middle_Proximal"+suffix)).origin)
	var back=(elbow-wrist).normalized()
	var axis=(wrist-knuckle).normalized()
	var palm=(-rig.sign_x*rig.root.global_basis.x).slide(axis).normalized()
	assert(back.dot(palm)>-sin(deg_to_rad(3.1)),"Wrist bent back too far")
	assert(absf(back.dot(axis.cross(palm)))<sin(deg_to_rad(2.6)),"Wrist deviated sideways")
	return rad_to_deg(back.angle_to(axis))

func check_player(g):
	var peak={"stir":0.,"lift":0.,"toss":0.}
	var catches=0
	var last_turn=-1.
	var pulse=0.
	g.service.start("free")
	# Exercise the one-strand edge case independently of the noodle solver.
	g.soft_state.resize(12+57*24)
	g.soft_state.fill(Vector3(3.,3.,3.))
	g.soft_state[23]=Vector3(0.,.2,0.)
	g.catch_noodles(Vector3.ZERO)
	assert(g.bundle_count==1 and g.soft_state[8].x==12.)
	g.soft_state.clear()
	g.pantry.shortcut(KEY_G,true)
	g.pantry.shortcut(KEY_G,false)
	for n in 485:
		if n>=130 and n<195:
			var event=InputEventMouseMotion.new()
			var center=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
			var dx=100.*sin(.16*n)
			event.position=center+Vector2(dx,20.)
			event.relative=Vector2(dx-100.*sin(.16*(n-1)),0.)
			g._input(event)
		if n>=196 and n<210:
			var event=InputEventMouseMotion.new()
			event.position=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))+Vector2(0,68-10*(n-196))
			event.relative=Vector2(0,-10)
			g._input(event)
		if n in [260,306,352]:g.mouse_cook.space(true)
		if n in [281,327,373]:g.mouse_cook.space(false)
		g._process(1./60.)
		for arm in g.arms:
			assert(arm.last_error<.0001)
			assert(arm.fore.to_global(Vector3.FORWARD*arm.FORE).distance_to(arm.elbow)<.0001)
			var bend=bend_degrees(arm.rig,arm.elbow)
			assert(bend<8.5)
			if arm.side>0 and g.active<0:
				assert(arm.anchor.global_position.distance_to(g.spoon_grip().origin)<.001)
				if n>=130 and n<195:peak.stir=maxf(peak.stir,bend)
				if g.scoop_age>0.:peak.lift=maxf(peak.lift,bend)
			elif arm.side<0 and g.launch_t>=0.:
				if last_turn<0.:pulse=0.
				pulse=maxf(pulse,bend)
				peak.toss=maxf(peak.toss,bend)
		if g.launch_t<0. and last_turn>=0.:
			assert(pulse>4.)
			catches+=1
		last_turn=g.launch_t
	print("Player wrist peaks (deg) ",peak," buffered catches ",catches)
	assert(g.impacts==3 and catches==3 and g.gold_count==3)
	assert(peak.stir>2. and peak.toss>4.)
	if ClassDB.class_exists("WokSoftRods"):assert(peak.lift>4.)
	for arm in g.arms:assert(bend_degrees(arm.rig,arm.elbow)<.5)
