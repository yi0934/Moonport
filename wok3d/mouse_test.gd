extends SceneTree
var g
func _initialize():call_deferred("run")
func mouse(p,on):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=on
	g._input(e)
func move(p,dx):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=Vector2(dx,0)
	g._input(e)
func space(on):
	var e=InputEventKey.new()
	e.keycode=KEY_SPACE
	e.pressed=on
	g._input(e)
func step(n):
	for i in n:g._process(1./60.)
func snap(tag):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../Mouse"+tag+".png")
func tile(j):return g.cam.unproject_position(g.storage[g.station_id(g.pantry.ORDER[j])].origin)
func center():return g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
func wheel(direction):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_UP if direction>0 else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed=true
	g._input(e)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	g.service.book.clear()
	g.service.board()
	step(190)
	assert(g.service.mode=="order")
	for j in 12:
		var p=tile(j)
		mouse(p,true)
		mouse(p,false)
		mouse(p,true)
		mouse(Vector2(44,303),false)
		assert(g.jobs.is_empty() and g.phase=="prep")
		mouse(p,true)
		move(center(),-450.)
		if j==7:await snap("Drag")
		mouse(center(),false)
		var k=g.pantry.ORDER[j]
		var id=[5,6,7,3,8,9,10,11,4,4,0,1][k]
		assert(g.jobs==[id])
		if id==4:assert(g.noodles==(k==9))
		step(210)
		assert(g.entered.size()==1 and id in g.entered)
		g.key_down(KEY_BACKSPACE)
		step(2)
		assert(g.phase=="prep")
	print("PASS 12 individual click, cancel, drag, contact, undo")
	g.service.waves=[[13,10,8]]
	g.service.board()
	for j in 6:wheel(1)
	step(190)
	assert(g.heat==285)
	mouse(tile(7),true)
	mouse(center(),false)
	step(150)
	assert(g.heat>220.)
	for j in 6:wheel(-1)
	step(210)
	assert(g.heat==145.)
	for j in 4:wheel(1)
	step(200)
	assert(g.heat==285.)
	print("PASS wheel 285 to 145 to 285")

	var joy=InputEventJoypadButton.new()
	joy.button_index=JOY_BUTTON_A
	joy.pressed=true
	g._input(joy)
	assert(g.jobs.is_empty())
	for i in 14:
		move(center()+Vector2(i*2,0),2.)
		step(1)
	var slow=g.mouse_cook.velocity
	for i in 8:
		move(center()+Vector2(i*12,0),12.)
		step(1)
	assert(g.mouse_cook.velocity>slow*3.)
	print("swipe ",slow," / ",g.mouse_cook.velocity)
	space(true)
	step(21)
	assert(g.launch_t<0)
	await snap("Timing")
	space(false)
	assert(g.launch_t>=0 and g.bullseye)
	step(22)
	await snap("High")
	step(38)
	assert(g.gold_count==1 and g.impacts==1)
	wheel(-1)
	wheel(-1)
	mouse(tile(10),true)
	mouse(center(),false)
	step(190)
	for i in 1080:
		var x=155*sin(i*.135)
		move(center()+Vector2(x,0),x-155*sin((i-1)*.135))
		step(1)
		if g.progress>94:break
	mouse(Vector2(1140,671),true)
	assert(g.phase=="plate")
	step(115)
	var line=g.service.line
	await snap("Offers")
	var balance=line.cash()
	var quote=line.bill(line.guest_at(0).id)
	mouse(Vector2(291,55),true)
	assert(line.paid and 0<line.last_bill.pct and line.last_bill.pct<70 and line.cash()==balance+quote.pay and quote.pay>0)
	await snap("Paid")
	mouse(Vector2(1140,671),true)
	assert(g.phase=="prep")
	print("PASS partial pay with seasoning deductions, quality adjusted, next dish")
	print("PASS release timing, gold, mouse-only stir and serve")
	g.queue_free()
	await create_timer(.35).timeout
	quit()

