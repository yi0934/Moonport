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

func show(pos,width,pose,clock,grounded=false,gifts=[]):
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
	if not gifts.is_empty():accessories(ui,dest,pose,gifts,clock)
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
		var gifts=g.service.line.house.owned()
		show(Vector2(944,704),82. if pose==Pose.WAVE else 91.,pose,clock,false,gifts)
	elif mode=="lesson":
		show(Vector2(70,694),98.,pose,clock)
	elif mode=="observe":
		var master=g.service.mentor.ai
		var b=master.pans[master.last]
		show(Vector2(64,694),89.,Pose.WAVE if b.golden and clock-b.jolt<1. else Pose.PEEK,clock)

# Pose-dependent anchors on the existing kitten illustration.
func accessories(ui,dest,pose,gifts,t):
	var size=dest.size
	var unit=size.x/120.
	var gold=Color("ffcd53")
	var brown=Color("994522")
	var shine=Color("fff1a2")
	var mint=Color("0ac9ba")
	var neck=dest.position+size*[Vector2(.51,.68),Vector2(.48,.67),Vector2(.50,.88),Vector2(.54,.88)][pose]
	var head=dest.position+size*[Vector2(.54,.14),Vector2(.5,.16),Vector2(.53,.15),Vector2(.47,.14)][pose]
	if 2 in gifts:
		ui.draw_set_transform(head,-.12,Vector2.ONE*unit)
		var crown=PackedVector2Array([Vector2(-19,-17),Vector2(-8,-10),Vector2(0,-25),Vector2(8,-10),Vector2(19,-17),Vector2(14,1),Vector2(-14,1)])
		ui.draw_colored_polygon(crown,gold)
		ui.draw_polyline(crown,brown,1.6,true)
		ui.draw_line(Vector2(-14,-3),Vector2(14,-3),brown,2.4,true)
		for i in [0,2,4]:ui.draw_circle(crown[i],2.7,shine)
		ui.draw_circle(Vector2(0,-10),4.,mint)
		ui.draw_circle(Vector2(-1,-11),1.5,shine)
	if 0 in gifts:
		ui.draw_set_transform(neck+Vector2(-14 if 1 in gifts else 0,4)*unit,.16*sin(t*5.),Vector2.ONE*unit)
		ui.draw_circle(Vector2(0,9),3.5,brown)
		ui.draw_circle(Vector2.ZERO,9.,brown)
		ui.draw_circle(Vector2.ZERO,7.7,gold)
		ui.draw_line(Vector2(-10,6),Vector2(10,6),brown,4.,true)
		ui.draw_line(Vector2(-9,5),Vector2(9,5),shine,2.,true)
		ui.draw_circle(Vector2(-3,-3),2.4,shine)
	if 1 in gifts:
		ui.draw_set_transform(neck+Vector2(10 if 0 in gifts else 0,4)*unit,.09,Vector2.ONE*unit)
		ui.draw_circle(Vector2.ZERO,12.,brown)
		ui.draw_circle(Vector2.ZERO,10.5,gold)
		ui.draw_circle(Vector2.ZERO,8.,Color("046965"))
		ui.draw_circle(Vector2.ZERO,6.,shine)
		ui.draw_circle(Vector2(2,-2),5.,Color("046965"))
	ui.draw_set_transform(Vector2.ZERO)
