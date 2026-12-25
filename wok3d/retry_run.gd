extends "res://night_run.gd"
var cooldown=0
var seen=-1
var done=0
func run_input():
	if line.paid:
		if done==0:print("RETRY ",line.response," ",line.receipt," ",line.last_bill.feedback," char=",g.char_level," lifts=",g.service.lifts," at=",g.seasoning.contact)
		done+=1
		if done>56:
			debug=true
			finishing=true
		return
	if not first and g.MAIN in g.entered and g.phase=="cook":
		var center=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
		if g.burner>2:mouse(center,MOUSE_BUTTON_WHEEL_DOWN)
		if g.active>=0:seen=g.active
		elif seen>=0:
			cooldown=18
			seen=-1
		if cooldown>0 and g.progress<80:
			cooldown-=1
			key(KEY_I,false)
			var x=152*sin(beat*.36)
			move(center+Vector2(x,0),x-152*sin((beat-1)*.36))
			beat+=1
			return
	super()
