extends RefCounted
const ITEMS=["盐","酱油","葱花","青菜","虾仁","牛肉","豆芽","腊肠","米饭","面条","油","鸡蛋","玉米","豌豆"]
const ORDER=[10,11,0,1,2,3,4,5,6,7,8,9]
# Slots are stable even when players rearrange the counter.
const HOTKEYS={KEY_Z:10,KEY_X:11,KEY_C:2,KEY_F:8,KEY_G:9,KEY_Q:0,KEY_E:1}
const METERED=[0,1,10]
const KEY_LABELS={0:"Q",1:"E",2:"C",8:"F",9:"G",10:"Z",11:"X"}
var g
var index=10
var pick=-1
var history=[]
var guard=-1
var until=0.
func _init(game):
	g=game
func reset():
	history.clear()
	pick=-1
	index=10
	guard=-1
func ready():
	return g.service.screen=="" and g.phase!="plate"
func shortcut(key,pressed):
	if not HOTKEYS.has(key):return false
	var k=HOTKEYS[key]
	if g.mouse_cook.dragging>=0:return true
	if not pressed:
		if k in METERED:g.seasoning.finish(k)
		return true
	if g.seasoning.holding>=0:return true
	if g.pending(vessel(k)):
		message("主食已选，退格键可撤回" if k in [8,9] else item_name(k)+"已下料")
	elif k in METERED:g.seasoning.start(k)
	else:
		pick=k
		drop()
	return true
func vessel(k):
	if k>=12:return k+1
	if k<3:return g.SALT+k
	if k<8:return g.SIDE_IDS[k-3]
	if k==10:return g.OIL
	if k==11:return g.EGG2 if g.pending(g.EGG1) else g.EGG1
	return g.MAIN
func message(txt):
	g.say(txt)
	g.service.celebrate(txt)
func select(k):
	index=k
	confirm()
func confirm():
	if g.pending(vessel(index)):
		pick=-1
		message("已经下料，按撤回可取回")
		return
	pick=-1 if pick==index else index
	guard=-1
	g.timeout=0.
	g.service.msg=""
func drop():
	if pick<0:
		message("拖食材入锅，松开下料")
		return
	var k=pick
	if not g.service.line.career.usable(k):pick=-1;message("今天未备这道菜");return
	var id=vessel(k)
	pick=-1
	if g.pending(id):return
	if id==g.MAIN and g.noodles!=(k==9):g.change_main()
	g.phase="cook"
	g.jobs.append(id)
	guard=-1
	g.timeout=0.
	g.service.msg=""
func action():
	return "下"+item_name(pick) if pick>=0 else "下锅"
func item_name(k):
	var slot=g.service.line.career.SLOTS.find(k)
	return g.side_name(slot) if slot>=0 else ITEMS[k]
func protect(k):
	var idle=g.phase=="prep" and not (k==KEY_ESCAPE and g.burners.has_main())
	if idle or (guard==k and g.clock<until):
		guard=-1
		return false
	guard=k
	until=g.clock+2.
	message("再按一次确认重来" if k==KEY_R else "再按一次确认返回菜单")
	return true
# One snapshot per vessel when the hand starts reaching, never per rendered frame.
const STATE=["heat","heating","energy","progress","wet","mix","pairing_type","char_level","aroma","flavor","slick","slid","last_dir","sear","impacts","gold_count"]
const SCORE=["green","strikes","perfect","run","longest","lifts","raised"]
func remember(id):
	var snap={"high":g.seasoning.high,"chef":g.chef.snapshot(),"id":id,"broken":g.broken.duplicate()}
	for key in STATE:snap[key]=g.get(key)
	for key in SCORE:snap[key]=g.service.get(key)
	history.append(snap)
func undo():
	guard=-1
	if pick>=0:
		pick=-1
		message("已取消选择")
		return
	if not g.jobs.is_empty():
		var last=g.jobs.pop_back()
		message("取消下料 · "+g.label_for(last))
	elif not history.is_empty():
		var snap=history.pop_back()
		var id=snap.id
		g.active=-1
		g.motion=0.
		g.chain=false
		g.closing=false
		g.tossed_pending=false
		g.peel=0.
		g.opened=0.
		g.launch_t=-1.
		g.wind=0.
		g.tool=g.REST_TOOL
		g.spoon_v=Vector3.ZERO
		g.entered.erase(id)
		g.seasoning.high=snap.high
		g.seasoning.contact.erase(id)
		g.age.erase(id)
		g.vessels[id].transform=g.storage[id]
		g.trays[id].scale=Vector3.ONE
		if g.is_side(id):g.selected[g.SIDE_IDS.find(id)]=false
		if id in [g.EGG1,g.EGG2]:
			for i in 2:
				var half=g.shell[id-1][i]
				half.position=Vector3.ZERO
				half.rotation.z=(2*i-1)*PI*.5
		for key in STATE:g.set(key,snap[key])
		for key in SCORE:g.service.set(key,snap[key])
		g.chef.restore(snap.chef)
		g.service.line.encore.undo()
		g.broken=snap.broken
		if id==g.MAIN:g.rebuild_food()
		message("已撤回 · "+g.label_for(id))
	else:
		message("还没有下料")
		return
	for k in [g.OIL,g.SALT,g.SOY]:
		if not g.pending(k):g.seasoning.doses.erase(k)
	if history.is_empty() and g.jobs.is_empty():
		g.phase="prep"
		g.elapsed=0.
		g.last_hit=-1.
func icon(ui,k,o):
	var c=Color("ffc253")
	var ink=Color("442638")
	ui.draw_circle(o+Vector2(0,3),15,Color("16121c66"),true,-1,true)
	ui.draw_circle(o,15,Color("ffeed0"),true,-1,true)
	ui.draw_circle(o,12,Color("a66c4a") if k==0 or k==8 else Color("24535b"),true,-1,true)
	match k:
		12,13:
			for j in 8:ui.draw_circle(o+Vector2.from_angle(j*2.4)*sqrt(j)*3.2,3.7,Color("ffbd21" if k==12 else "95d653"))
		10:
			ui.draw_rect(Rect2(o+Vector2(-3,-11),Vector2(6,8)),Color("ffbb45"))
			ui.draw_circle(o+Vector2(0,3),7,Color("f7a81b"))
			ui.draw_line(o+Vector2(-3,0),o+Vector2(-3,6),Color("ffea95"),2,true)
		11:
			ui.draw_circle(o,10,Color("fff5da"))
			ui.draw_circle(o,6,Color("ff9922"))
		0:
			ui.draw_rect(Rect2(o+Vector2(-6,-5),Vector2(12,14)),Color("fffdf5"))
			ui.draw_rect(Rect2(o+Vector2(-6,-9),Vector2(12,5)),Color("b7ced5"))
			for dx in [-3,0,3]:ui.draw_circle(o+Vector2(dx,-7),1,ink)
			ui.draw_rect(Rect2(o+Vector2(-6,1),Vector2(12,3)),Color("69bad0"))
		8:
			for j in 32:
				var p=o+Vector2.from_angle(j*2.4)*sqrt(j)*1.8
				ui.draw_line(p,p+Vector2.from_angle(j*1.3)*(2.6 if k else 1.),Color("ffe094" if k and j%4==0 else "fffbee"),2.6,true)
		1:
			ui.draw_circle(o,11,Color("58211b"))
			ui.draw_arc(o,8,3.9,5.28,12,Color("ec9557"),2,true)
		2,7:
			for j in (7 if k==2 else 3):
				var p=o+Vector2.from_angle(j*2.4)*(7. if j else 0.)
				ui.draw_circle(p,4 if k==2 else 6,Color("8adb55" if k==2 else "e94526"),true,-1,true)
				ui.draw_circle(p,2,Color("347435" if k==2 else "ffba76"))
		3:
			for j in 3:
				var p=o+Vector2((j-1)*7,-7+abs(j-1)*4)
				ui.draw_line(o+Vector2(0,10),p,Color("cced7c"),3,true)
				ui.draw_circle(p,5,Color("53b546" if j else "81d351"),true,-1,true)
		4:
			ui.draw_arc(o,7,-.96,3.19,24,Color("ff7951"),8,true)
			for j in 4:ui.draw_arc(o,7,j*.84-.47,j*.84-.18,5,Color("ffdeae"),7,true)
		5,6:
			for j in 4:
				var p=o+Vector2(-8+j*4,6+2*sin(j))
				ui.draw_line(p,p+Vector2(5,-12),Color("d26c49" if k==5 else "fff3b1"),4 if k==5 else 2,true)
				ui.draw_circle(p+Vector2(5,-12),2,c)
		9:
			for j in 4:ui.draw_arc(o+Vector2(-4+j*2,0),7,1.+j,6.+j,19,c,2,true)
