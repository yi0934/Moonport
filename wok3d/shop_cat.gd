extends RefCounted

# Character art is shared by the shop sign, dialogue and service. Coordinates
# are in the 1280-square design space, with each pose anchored at the paws.
const SHEET=preload("res://kitten.png")
enum Pose { SIT, WAVE, PEEK, NAP }
const FRAMES=[
	Rect2(78,7,464,581),Rect2(688,0,480,588),
	Rect2(83,662,476,503),Rect2(710,749,491,405)
]
var g
func _init(game):g=game

func show(pos,width,pose,clock,grounded=false):
	var ui=g.get_node("HUD/Panel")
	var cell=FRAMES[pose]
	var src=Rect2(cell.position*SHEET.get_size()/1280.,cell.size*SHEET.get_size()/1280.)
	var size=Vector2(width,width*cell.size.y/cell.size.x)
	var y=1.3*sin(clock*2.8)
	if pose==Pose.WAVE:y=-absf(sin(clock*5.2))*width*.068
	if pose==Pose.NAP:y=sin(clock*1.8)
	if grounded:
		ui.draw_set_transform(pos+Vector2(0,-4.),0.,Vector2(1.,.168))
		ui.draw_circle(Vector2.ZERO,width*.47,Color("44253445"))
		ui.draw_circle(Vector2.ZERO,width*.34,Color("41213632"))
		ui.draw_set_transform(Vector2.ZERO)
	var dest=Rect2((pos+Vector2(-width*.5,y-size.y)).round(),size)
	# Turn the mascot toward the cook from the right edge.
	var face_left=pos.x>800.
	if face_left:ui.draw_set_transform(Vector2(pos.x*2.,0.),0.,Vector2(-1.,1.))
	ui.draw_texture_rect_region(SHEET,dest,src)
	if pose==Pose.WAVE:
		for i in 2:
			var r=width*(.042+.011*cos(clock*7.+i))
			var p=dest.position+size*Vector2(.93+i*.074,.24+i*.072)
			var points=PackedVector2Array()
			for j in 8:points.append(p+Vector2.UP.rotated(j*PI/4.)*r*(1. if j%2==0 else .36))
			ui.draw_colored_polygon(points,Color("ffdc79"))
	if face_left:ui.draw_set_transform(Vector2.ZERO)

func story(scene,t,has_choices):
	var pose=Pose.SIT
	var foot=Vector2(1197,692 if not has_choices else 608)
	var width=117.
	if scene=="opening":
		if t<14.6:return
		pose=Pose.WAVE if t>18. else Pose.SIT
	elif scene=="first":
		foot=Vector2(1114,611)
		width=158.
		pose=Pose.WAVE if t>=10.3 else Pose.SIT
	elif scene=="signal":
		foot=Vector2(995,583)
		width=150.
		pose=Pose.NAP if t<.65 else Pose.SIT
	elif scene in ["book","promise","table"]:pose=Pose.NAP
	elif scene in ["return","medal","four"]:pose=Pose.WAVE
	elif scene in ["judge","help","pair","retry","early"]:pose=Pose.PEEK
	show(foot,width,pose,t,scene=="first")

func at_stove(clock,mode="play",cook=null):
	var game=g if cook==null else cook
	var excited=game.gold_count>0 and game.clock-game.flare_at<1.35
	var pose=Pose.WAVE if excited or (game.phase=="plate" and game.chef.under()=="") else Pose.PEEK
	if mode=="play":
		if g.counter.moving:return
		if g.phase=="plate" and g.service.line.paid:return
		show(Vector2(944,704),82. if pose==Pose.WAVE else 91.,pose,clock)
	elif mode=="lesson":
		show(Vector2(70,694),98.,pose,clock)
	elif mode=="observe":
		var master=g.service.mentor.ai
		var b=master.pans[master.last]
		show(Vector2(64,694),89.,Pose.WAVE if b.golden and clock-b.jolt<1. else Pose.PEEK,clock)
