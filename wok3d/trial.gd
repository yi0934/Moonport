extends SceneTree
var g
var s
func _initialize():call_deferred("play")
func step(n):
	for i in n:g._process(1./60.)
func key(k):g.key_down(k)
func hold(k,n):
	g.keys[k]=true
	step(n)
	g.keys[k]=false
func shot(label):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../Night"+label+".png")
func play():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	s=g.service
	s.persist=false
	s.book.clear()
	s.cursor=0
	step(3)
	await shot("Home")
	key(KEY_1)
	key(KEY_O)
	key(KEY_E)
	step(160)
	key(KEY_E)
	assert(not g.pending(g.EGG1))
	await shot("Oil")
	hold(KEY_A,25)
	hold(KEY_D,25)
	hold(KEY_A,25)
	assert(g.slid>=3)
	for j in 2:key(KEY_P);key(KEY_E)
	step(405)
	key(KEY_E)
	assert(not g.pending(g.SIDE))
	hold(KEY_J,130)
	print("egg hits ",s.strikes," ",s.guide())
	assert(s.strikes>=2)
	hold(KEY_W,17)
	await shot("Toss")
	key(KEY_S)
	step(60)
	for k in [KEY_2,KEY_1,KEY_9]:key(k);key(KEY_E)
	step(400)
	await shot("Salt")
	key(KEY_6)
	key(KEY_E)
	hold(KEY_J,420)
	step(720)
	key(KEY_ENTER)
	print("result ",g.phase," ",g.progress," ",g.char_level)
	assert(g.phase=="plate" and g.char_level==0 and s.book.get_value("shop","learned"))
	step(150)
	await shot("First")
	s.waves=[[6,7,8]]
	key(KEY_SPACE)
	step(4)
	await shot("Orders")
	key(KEY_O)
	key(KEY_E)
	step(115)
	hold(KEY_A,24)
	hold(KEY_D,24)
	hold(KEY_A,24)
	for k in [KEY_P,KEY_P,KEY_5,KEY_9,KEY_6]:key(k);key(KEY_E)
	g.keys[KEY_J]=true
	for i in 2400:
		step(1)
		if g.progress>92:break
	g.keys[KEY_J]=false
	await shot("Play")
	key(KEY_ENTER)
	await shot("Plate")
	key(KEY_2)
	print("order ",s.marks," ",g.phase," hits ",s.strikes)
	assert(g.phase=="plate" and s.marks[0] and s.marks[1])
	step(140)
	await shot("Won")
	key(KEY_SPACE)
	assert(g.phase=="prep" and s.line.served==1)
	key(KEY_ESCAPE)
	key(KEY_3)
	assert(s.mode=="free")
	key(KEY_ESCAPE)
	key(KEY_2)
	assert(s.mode=="order")
	print("PASS lesson, order, free play")
	g.queue_free()
	await create_timer(.3).timeout
	quit()
