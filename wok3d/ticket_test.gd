extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	var s=g.service
	s.persist=false
	s.book.clear()
	s.waves=[[6,9,11]]
	var line=s.line
	line.random.seed=832
	s.board()
	var before=line.requests.duplicate(true)
	for i in 20:
		line.tick(.2)
		for a in line.guests:
			line.bill(a.id)
			line.recipe(a.id)
	assert(before==line.requests)
	var last=line.requests[6].style
	line.tick(182.)
	line.pick(0)
	s.waves=[[6,9,11]]
	line.advance()
	assert(line.requests[6].style!=last)
	print("PASS frozen ticket while waiting, guest changes taste next visit")
	g.phase="cook"
	g.entered={1:1.,4:2.,5:3.,6:4.,7:5.}
	g.seasoning.contact={5:33.,6:65.}
	g.seasoning.doses={5:.45,6:.55}
	s.strikes=5
	g.mix=5.
	g.wet=31.
	line.requests[6].style=0
	for n in range(1,6):
		g.progress=96.
		g.elapsed=18.
		g.slick=1.
		g.char_level=0.
		g.aroma=90.
		line.requests[6].task=0
		var base=line.bill(6)
		line.requests[6].task=n
		var good=line.bill(6)
		assert(base.price+4==good.price and good.pct==100)
		match n:
			1:g.char_level=6.
			2:g.progress=85.
			3:g.aroma=30.
			4:g.elapsed=23.
			5:g.slick=.8
		var bad=line.bill(6)
		assert(bad.pct==84 and bad.pay<good.pay and bad.pay>0)
		print(line.EXTRA[n]," ",good.pay," vs ",bad.pay)
	line.gear=[7]
	g.slick=1.
	var lit=line.bill(6)
	line.gear=[]
	assert(lit.pay==line.bill(6).pay+350)
	print("PASS random requirements and price, lit sign tip")
	g.queue_free()
	await process_frame
	quit()
