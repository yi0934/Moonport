extends "res://night_run.gd"
# One scripted customer wave. All scoring, countdown and pan contacts run normally.
var n=0
var sent=0
var was=false
var touches=0
func _initialize():
	steps=60
	super()
func key(k,on=true):
	if k==KEY_2:g.service.waves=[[3,8,11]]
	super(k,on)
func pick_guest():
	super()
	requests=[10,11,8]
	delayed=[]
func run_input():
	if line.paid:
		if n==0:print("PAIR ",g.impacts," ",g.gold_count," ",line.last_bill," ",line.response)
		n+=1
		if n>=138:
			debug=true
			finishing=true
		return
	if g.phase=="plate":
		if g.clock-g.served_at>=2.7:mouse(Vector2(312,55))
		return
	if first or not requests.is_empty() or g.MAIN not in g.entered:
		super()
		return
	var center=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
	if g.progress>=92 and g.chef.under()=="" and g.launch_t<0 and g.impacts>=3:
		key(KEY_ENTER)
		return
	if g.progress>=80 and g.burner>1:mouse(center,MOUSE_BUTTON_WHEEL_DOWN)
	if g.launch_t<0 and g.active<0:
		var x=140*sin(beat*.134)
		move(center+Vector2(x,0),x-140*sin((beat-1)*.134))
		beat+=1
	if g.active>=0 or g.jobs.size():return
	if not g.pending(8):
		requests=[4]
		drag_t=0
		return
	if not g.pending(5) or not g.pending(6):
		var first_dose=not g.pending(5)
		if g.progress<(19 if first_dose else 40):return
		var k=KEY_Q if first_dose else KEY_E
		if g.seasoning.holding<0:key(k)
		elif g.seasoning.amount>=(.53 if first_dose else .43):key(k,false)
		return
	if sent<3 and not g.tossed_pending and (g.launch_t<0 or g.launch_t>.28):
		if not g.mouse_cook.charging:key(KEY_SPACE)
		elif g.wind>=.32:
			print("RELEASE ",frame," phase ",g.launch_t," progress ",g.progress)
			key(KEY_SPACE,false)
			sent+=1

