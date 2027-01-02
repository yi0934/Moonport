extends SceneTree
var g
var n=0
var pressed=[]
var finished=-1
var gap=0.
var previous=Vector3.ZERO
var stopping=false
var market=OS.get_cmdline_user_args().has("market")
var pasta=false
var stats={}
var peak=0.
var contact_frames={}
func _initialize():
	pasta=OS.get_cmdline_user_args().has("noodles")
	g=load("res://main.tscn").instantiate()
	g.sandbox=not market
	g.set_process_input(false)
	g.review_grip=true
	root.add_child.call_deferred(g)
func hit(k,on):
	if pressed.has(k)==on:return
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=on
	g._input(e)
	if on:pressed.append(k)
	else:pressed.erase(k)
func snap(i):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../pour%d.png"%i)
func _process(_dt):
	if stopping or not g.is_node_ready():return false
	n+=1
	var frame=n-190 if market else n
	var i=frame if frame<396 else maxi(396,frame-115)
	if n==1:
		g.set_process_input(false)
		if market:
			g.service.persist=false
			g.service.waves=[[8,5,6]]
			g.key_down(KEY_2)
	if market:
		hit(KEY_1,n==finished+105 and finished>0)
		hit(KEY_2,n==finished+170 and finished>0)
		if n in [21,54,90,123,152,191,203,638,645,683,695,707,711,712,723,691,1038,1050,1108,1122,1139,1149,1156,1168,1178,1190,1260,1680]:snap(n)
		if finished>0 and n==finished+136:snap(3999)
		if finished>0 and n==finished+205:
			print(g.service.msg,g.service.green,g.selected,"GOLD ",g.gold_count," delivered ",g.service.line.served)
			assert(g.gold_count>=1 and g.service.line.paid)
			snap(4000)
		if finished>0 and n==finished+435:snap(4001)
	if n==1 and OS.get_cmdline_user_args().has("close"):g.zoom_egg=true
	for arm in g.arms:peak=maxf(peak,arm.last_error)
	if g.arms[1].contacts>0:contact_frames[g.active]=contact_frames.get(g.active,0)+1
	var pos=g.hands[1][2].global_position
	if n>3 and g.phase=="cook":gap=maxf(gap,previous.distance_to(pos))
	previous=pos
	
	hit(KEY_ENTER,(g.progress>95 and g.active<0 and g.launch_t<0 and g.phase=="cook"))
	var script_keys={24:KEY_O,192:KEY_P,200:KEY_P,586:KEY_2,600:KEY_1,825:KEY_9,1120:KEY_7,1460:KEY_8}
	if pasta:script_keys[600]=KEY_4;script_keys[825]=KEY_0;script_keys[1120]=KEY_6
	if script_keys.has(i):
		g.key_down(script_keys[i])
		g.key_down(KEY_E)
	hit(KEY_D,i in range(111,134) or i in range(164,188))
	hit(KEY_A,i>=137 and i<163)
	var load=[506,753,1003,1295,1545]
	var toss=false
	var pull=false
	for start in load:
		if i>=start and i<start+17:toss=true
		if i==start+17:pull=true
	if toss and not g.mouse_cook.charging:g.mouse_cook.space(true)
	if pull:g.mouse_cook.space(false)
	hit(KEY_J,i>410 and i%214<148 and not toss)
	hit(KEY_L,i>410 and i%214>=148 and not toss)
	hit(KEY_K,i>994 and i<1014)
	hit(KEY_I,pasta and ((i>1074 and i<1110) or (i>1360 and i<1413)))
	hit(KEY_SHIFT,i>428 and g.heat<247 and g.progress<93)
	
	if g.active>=0:
		for mark in [.66,1.54,1.7]:
			var key=10*g.active+int(mark*10)
			if g.motion>mark and not stats.has(key):
				stats[key]=n
				snap(key)
	if n in [154,482,547,920,1095,1740,1760,1773,1810,1865,1990]:snap(n)
	if g.phase=="plate" and finished<0:
		finished=n
		print("IK peak ",peak," contact frames ",contact_frames)
		assert(peak<.0001 and contact_frames.has(1) and contact_frames.has(2))
		print("plate ",n," ",g.entered," slick ",g.slick," toss ",g.impacts," gap ",gap," flavor ",g.flavor)
		assert(g.entered.size()==6+g.selected.count(true) and g.slick==1. and g.impacts>=3)
	if (n==605 and OS.get_cmdline_user_args().has("close")) or n>2650 or (finished>=0 and n>finished+(470 if market else 260)):
		print("captures ",stats)
		stopping=true
		g.queue_free()
		create_timer(.55).timeout.connect(quit)
	return false



