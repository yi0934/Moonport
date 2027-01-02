extends "res://title/menu_art.gd"
# Playable view of the very same 1280 × 720 storefront as the prologue.
const BASKET=Rect2(485,76,556,554)
const CATEGORIES=["家常","时蔬","荤素"]
var category=0
func tab_rect(i):
	return Rect2(514+170*i,151,159,44)
func turn_page(i):
	category=posmod(i,3)
	l.career.wait_note=""
	click_sound()
const GIFTS=5
const CAT=Rect2(52,538,178,164)
const PACE=Rect2(514,504,163,51)
const DONE=Rect2(855,504,157,51)
const SIDES=[16,12,13,17,14,5,6]
enum Spot {FOOD, BLADE, WOK, STOVE, RACK, TILL, BOOK, SEAT}
const FIXTURES={Spot.RACK:2,Spot.SEAT:4,Spot.STOVE:8}
const NAMES=["明日菜篮","练习手法","研习厨艺","加装灶具","调料架","夜市商店","传承图鉴","扩建座位"]
# The markers are separate from the hit regions. The whole prop is tappable.
const PINS=[Vector2(256,323),Vector2(421,211),Vector2(680,322),Vector2(704,472),
	Vector2(992,284),Vector2(1212,336),Vector2(971,442),Vector2(500,637)]
const SHAPES=[
	[Vector2(111,318),Vector2(336,301),Vector2(431,382),Vector2(461,472),Vector2(406,534),Vector2(155,531),Vector2(92,407)],
	[Vector2(364,208),Vector2(468,186),Vector2(562,237),Vector2(519,343),Vector2(536,393),Vector2(481,460),Vector2(451,440),Vector2(422,359),Vector2(443,332)],
	[Vector2(517,342),Vector2(619,313),Vector2(793,325),Vector2(914,298),Vector2(924,342),Vector2(810,375),Vector2(753,422),Vector2(590,422)],
	[Vector2(469,513),Vector2(485,450),Vector2(577,413),Vector2(842,411),Vector2(874,463),Vector2(820,537),Vector2(506,530)],
	[Vector2(904,267),Vector2(1115,261),Vector2(1143,319),Vector2(1133,413),Vector2(902,414)],
	[Vector2(1102,539),Vector2(1113,470),Vector2(1160,311),Vector2(1270,314),Vector2(1270,539)],
	[Vector2(841,540),Vector2(923,427),Vector2(1086,439),Vector2(1034,578),Vector2(843,560)],
	[Vector2(383,658),Vector2(474,631),Vector2(646,643),Vector2(639,720),Vector2(383,720)]]
const EXIT=Rect2(1200,19,58,58)
const NEXT=Rect2(1030,631,222,64)
const CLOSE=Rect2(1070,140,54,54)
const GO=Rect2(710,353,215,55)
const WINDOW=Rect2(150,140,980,440)
const NAVY=Color("0c2133f5")
const TEAL=Color("82fff2")
const AMBER=Color("ffcb76")
const TRAIN_ART=[1,9,2,3,12,8,15,7]
const PRACTICE=Rect2(885,450,153,57)
var practicing=false
var from_basket=false
var l
var g
var time=0.
var cursor=-1
var pointer=Vector2(-50,-50)
var chosen=-1
var source=-1
var toast_left=0.
var bounce=0.
var shapes=[]
var face=SystemFont.new()
func _init(line):
	l=line
	g=l.g
	face.font_names=PackedStringArray(["Microsoft YaHei","PingFang SC","Noto Sans CJK SC","WenQuanYi Micro Hei"])
	face.font_weight=700
	face.fallbacks=[g.font]
	for points in SHAPES:shapes.append(PackedVector2Array(points))

var warm_pan=false
var warm_menu=[]
func reset(reload=false):
	warm_pan=false
	warm_menu=[]
	time=2. if reload else 0.
	toast_left=0.
	pointer=Vector2(-50,-50)
	bounce=0.
	back()

func back():
	from_basket=false
	l.panel=0
	chosen=-1
	source=-1
	cursor=-1
	l.notice=""

func tick(dt):
	time+=dt
	# Recycle the old pan under the counter scene and refresh only changed
	# bowls after putting the basket away. Opening itself still validates stock.
	if time>.55 and l.career.managed and not l.insolvent():
		# Bake one newly available ingredient per idle frame, not the entire
		# basket on the "Done" click. Reuse the same meshes for both cooks.
		for id in l.career.known:
			if id>=7 and not l.career.models.has(id):
				l.career.models[id]=l.career.Market.build(id)
				break
	if time>.55 and l.career.managed and not l.insolvent() and not l.panel:
		if not warm_pan:
			warm_pan=true
			if g.phase!="prep" or g.noodles:
				g.noodles=false
				g.reset()
		elif warm_menu!=l.career.draft:
			warm_menu=l.career.draft.duplicate()
			l.career.configure(warm_menu)
			if g.station_menu!=l.career.menu_ids:g.build_station()
	bounce=maxf(0.,bounce-dt)
	toast_left=maxf(0.,toast_left-dt)

func click_sound(ok=false):
	l.s.home.sound(l.s,2 if ok else 1)

func at(pos):
	for i in PINS.size():
		if pos.distance_to(PINS[i]-Vector2(0,12))<=26.:return i
	for i in shapes.size():
		if Geometry2D.is_point_in_polygon(pos,shapes[i]):return i
	return -1

func preview():
	return l.panel==1 and chosen<0

func scene():
	return l.panel==0 or preview()

func motion(pos):
	pointer=pos
	if scene() and time>=1.25:
		var id=at(pos)
		if id!=cursor and id>=0:l.s.home.sound(l.s,0)
		cursor=id

func show_options():
	time=maxf(time,2.)
	back()
	l.panel=1

func open_prop(id):
	from_basket=false
	time=maxf(time,2.)
	cursor=-1
	source=id
	toast_left=0.
	l.notice=""
	click_sound()
	if id==Spot.FOOD and l.career.managed:
		l.career.restore()
		category=0
		l.panel=4
		chosen=-1
		return
	if id==Spot.BLADE and not l.pending_study():
		begin_practice()
		return
	match id:
		Spot.FOOD,Spot.BLADE,Spot.WOK:
			l.panel=1
			chosen=id
		Spot.BOOK:l.panel=3
		_:
			l.panel=2
			chosen=FIXTURES.get(id,0)

func art(index,p,side):
	var sheet=FRESH if index>=16 else WARES
	var n=2 if index>=16 else 4
	var tile=sheet.get_size()/n
	var cell=Vector2(index%n,int((index%16)/float(n)))*tile
	ui.draw_texture_rect_region(sheet,Rect2(p-Vector2.ONE*side*.5,Vector2.ONE*side),Rect2(cell+Vector2.ONE*2.,tile-Vector2.ONE*4.))

func side_rect(i):
	return Rect2(514+127*(i%4),211+125*int(i/4.),116,114)

func study_side(k=-1):
	var c=l.career
	if not c.can_study():
		c.wait_note="第 %d 晚可研究新食材"%c.next_study()
		return
	c.scroll=maxi(0,c.study_foods().find(k))
	l.panel=1
	source=Spot.FOOD
	chosen=Spot.FOOD
	from_basket=true
	click_sound()

func basket_item(k):
	var c=l.career
	if k==7:
		study_side()
		return
	k+=category*7
	if k in c.study_foods() and c.can_study():
		study_side(k)
	elif k not in c.known and k in [5,6]:
		open_prop(Spot.TILL)
		from_basket=true
		chosen=k
	elif c.toggle(k):click_sound()

func close_detail():
	if from_basket:open_prop(Spot.FOOD)
	else:back()

func basket_click(pos):
	for i in 3:
		if tab_rect(i).has_point(pos):
			turn_page(i)
			return
	if not BASKET.has_point(pos):
		var id=at(pos)
		if id>=0 and id!=source:open_prop(id)
		else:back()
	elif DONE.has_point(pos):back()
	elif PACE.has_point(pos):
		if l.career.toggle_pace():click_sound()
	else:
		for i in 8:
			if side_rect(i).has_point(pos):
				basket_item(i)
				return

func shop_rect(i):
	return Rect2(180+i*103,447,94,109)

func change(direction):
	l.notice=""
	if l.panel==2:
		source=Spot.TILL
		chosen=posmod(chosen+direction,l.SHOP.size())
	elif l.panel==1 and l.career.managed and chosen==0:
		l.career.scroll=posmod(l.career.scroll+direction,food_count())
	l.s.home.sound(l.s,0)

func food_count():
	return maxi(1,l.career.study_foods().size())

func begin_practice():
	# Keep the closed shift and its saved research offer intact.
	back()
	practicing=true
	g.keys.clear()
	l.s.start("free")

func end_practice():
	l.encore.stop_retry()
	practicing=false
	g.keys.clear()
	l.s.start("order")
	g.audio.fry.volume_db=-80.
	g.flame.emitting=false
	g.vapor.emitting=false
	reset(true)

func confirm():
	if chosen<0:return
	if l.panel==1:
		if not l.pending_study():back();return
		l.pick(chosen)
		if l.picked<0:return
		var message=l.career.picked_name if l.career.managed else l.TALENTS[l.picked][0]
		var to_basket=from_basket
		back()
		if to_basket:
			open_prop(Spot.FOOD)
			l.career.wait_note=message+" 已研究"+("，点选加入菜篮" if message in g.NAMES else "")
		l.notice="已学会   "+message
		toast_left=2.2
	elif l.panel==2:
		var product=l.offer(chosen)
		if product in l.gear:return
		l.buy(chosen)
		if product not in l.gear:return
		var to_basket=from_basket
		back()
		if to_basket:
			open_prop(Spot.FOOD)
			l.career.wait_note=("已购入"+g.NAMES[product]+"，点选加入菜篮") if product in [5,6] else ("已添置 "+l.goods_for(product)[0])
		l.notice="已添置   "+l.goods_for(product)[0]
		toast_left=2.2
	else:return
	bounce=.55
	click_sound(true)

func click(pos):
	pointer=pos
	if l.insolvent():
		if HOME.has_point(pos):l.s.menu()
		elif REOPEN.has_point(pos):restart()
		return
	if scene():
		if EXIT.has_point(pos):
			l.s.menu()
			return
		if NEXT.has_point(pos):
			click_sound()
			l.advance()
			return
		if time<1.25:
			time=2.
			return
		var id=at(pos)
		if id>=0:open_prop(id)
		elif CAT.has_point(pos) and l.career.managed:
			back()
			l.panel=GIFTS
			bounce=.85
			click_sound(true)
		elif preview():back()
		elif pos.distance_to(Vector2(144,596))<74.:
			bounce=.85
			click_sound(true)
		return
	if close_rect().has_point(pos):
		close_detail()
		return
	if l.panel==GIFTS:
		if not WINDOW.has_point(pos):back()
		else:
			for i in 3:
				if gift_button(i).has_point(pos):give(i)
		return
	if l.panel==4:
		basket_click(pos)
		return
	if compact():
		if not card().has_point(pos):
			var id=at(pos)
			if id>=0 and id!=source:open_prop(id)
			else:back()
		elif l.panel==1 and chosen==Spot.BLADE and l.pending_study() and PRACTICE.has_point(pos):begin_practice()
		elif confirm_rect().has_point(pos):confirm()
		elif l.panel==1 and chosen==0 and l.career.managed and food_count()>1:
			for dir in [-1,1]:
				if cycle_rect(dir).has_point(pos):change(dir)
		return
	if l.panel!=3 and not WINDOW.has_point(pos):
		close_detail()
		return
	if l.panel==3:
		if l.encore.RETRY.has_point(pos):l.encore.begin_retry()
		elif not Rect2(73,107,1134,528).has_point(pos):back()
		return
	if GO.has_point(pos):
		confirm()
		return
	if l.panel==2:
		for slot in l.SHOP.size():
			if shop_rect(slot).has_point(pos):
				chosen=slot
				l.notice=""
				l.s.home.sound(l.s,0)
				return

func key(k):
	if l.insolvent():
		if k==KEY_ESCAPE:l.s.menu()
		elif k==KEY_R:restart()
		return
	if k==KEY_ESCAPE:
		if l.panel==0:l.s.menu()
		else:close_detail()
		return
	if l.panel==GIFTS:
		if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]:back()
		return
	if l.panel==4:
		if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]:back()
		elif k>=KEY_1 and k<=KEY_7:basket_item(k-KEY_1)
		elif k in [KEY_LEFT,KEY_A]:turn_page(category-1)
		elif k in [KEY_RIGHT,KEY_D]:turn_page(category+1)
		elif k==KEY_R:study_side()
		elif k==KEY_TAB:l.career.toggle_pace()
		return
	if l.panel==3:
		if k==KEY_R:l.encore.begin_retry()
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]:back()
		return
	time=maxf(2.,time)
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if scene():
			if cursor>=0:open_prop(cursor)
			else:l.advance()
		else:confirm()
		return
	if k==KEY_BACKSPACE:close_detail();return
	if k==KEY_P and l.panel==1 and chosen==Spot.BLADE:begin_practice();return
	if k in [KEY_LEFT,KEY_UP,KEY_A,KEY_TAB,KEY_RIGHT,KEY_DOWN,KEY_D]:
		var dir=-1 if k in [KEY_LEFT,KEY_UP,KEY_A] else 1
		if scene():
			var count=3 if preview() else PINS.size()
			cursor=posmod(cursor+dir,count) if cursor>=0 else (0 if dir>0 else count-1)
		elif l.panel==2:change(dir)
		elif l.panel==1:
			var next=posmod(chosen+dir,3)
			if next==Spot.BLADE and not l.pending_study():next+=dir
			open_prop(next)
		return
	if k==KEY_R and l.panel==1 and chosen<=0 and l.career.can_study():
		if chosen<0:study_side()
		change(1)
		return
	if k>=KEY_1 and k<=KEY_9:
		var i=k-KEY_1
		if l.panel==2:source=Spot.TILL;chosen=i;l.notice=""
		elif i<3:open_prop(i)
		return
	if scene():
		if k==KEY_B:open_prop(Spot.BOOK)
		elif k==KEY_S:open_prop(Spot.TILL)

func text_at(txt,x,y,w,size=18,color=MILK,align=HORIZONTAL_ALIGNMENT_CENTER):
	ui.draw_string(face,Vector2(x,y),txt,align,w,size,color)

func chevron(p,d=1,c=MILK,r=7.):
	ui.draw_polyline(PackedVector2Array([p+Vector2(-d*r*.4,-r),p+Vector2(d*r*.6,0.),p+Vector2(-d*r*.4,r)]),c,3.,true)

func cross(r):
	var p=r.get_center()
	ui.draw_circle(p,19.,Color("ac4926") if r.has_point(pointer) else Color("223d50"))
	for i in [-1,1]:
		var d=Vector2(7.,7.*i)
		ui.draw_line(p-d,p+d,MILK,2.6,true)

func coin(p,r):
	ui.draw_circle(p,r,Color("ae5417"))
	ui.draw_circle(p+Vector2.UP,r-1.,Color("ffca4c"))
	ui.draw_circle(p+Vector2.UP,r-3.,Color("ffd975"),false,1.2,true)
	ui.draw_rect(Rect2(p-Vector2(.26,.36)*r,Vector2.ONE*r*.52),Color("ad541f"))
	ui.draw_arc(p+Vector2.UP,r-2.,3.7,5.3,16,Color("fff7c1"),1.7,true)

func takings():
	# The till already includes the master's net contribution to this shift.
	var cash=l.incomes()
	var r=Rect2(23,22,224,103)
	badge(r.grow(3),Color("142332cf"),Color("18152399"),19,2)
	badge(r,NAVY,Color("d19a54"),16,2)
	ui.draw_line(Vector2(39,73),Vector2(230,73),Color("dfac6950"),1.)
	for i in 2:
		var y=55+i*50
		coin(Vector2(47,y-7),11.)
		text_at(["陈师傅","你"][i],67,y,64,17,MILK,HORIZONTAL_ALIGNMENT_LEFT)
		var value=cash[i]*smoothstep(.05,1.04,time)
		text_at("¥%.2f"%(roundi(value)*.01),129,y+1,102,21,AMBER if i==0 else TEAL,HORIZONTAL_ALIGNMENT_RIGHT)

func ambient():
	# Faint rain on the open alley, warm motes and a travelling reflection.
	for i in 37:
		var p=Vector2(fposmod(37.2*i-time*14.,191.),fposmod(52.9*i+time*(220.+(i%5)*41.),475.))
		ui.draw_line(p,p+Vector2(-.9,7.+i%8),Color("b1ecff4a"),.9,true)
	for i in 15:
		var t=fposmod(time*.24+i*.371,1.)
		var p=Vector2(672.+sin(i*7.1+t*4.)*(37.+i*3.),351.-149.*t)
		var tint=Color(1.,.81,.4,.59*sin(PI*t))
		halo(p,6.,tint)
		ui.draw_circle(p,1.,tint)
	var pos=Vector2(309,47).lerp(Vector2(853,8),fposmod(time*.16,1.))
	halo(pos,28.,Color("51fff777"))
	star(pos,5.,Color("c3ffffdf"))
	if l.DOUBLE_BURNER in l.gear:
		halo(Vector2(730,493),67.,Color("26ffe683"))
		ui.draw_arc(Vector2(726,490),26.,0.,TAU,42,TEAL,2.,true)
		for j in l.hobs():ui.draw_circle(Vector2(546+26*j,481+j*1.4),4.,TEAL)
	if l.s.mentor.enabled or l.career.managed:
		var hot=CAT.has_point(pointer) and scene()
		var held=l.house.owned()
		var pose=g.mascot.Pose.NAP if held.is_empty() else g.mascot.Pose.PEEK
		g.mascot.show(Vector2(139,651),126.,g.mascot.Pose.WAVE if bounce>0. or hot else pose,time,true,held)
		if l.career.managed and scene() and time>=1.25 and not l.insolvent():
			var caption="给小猫送礼" if held.size()<3 else "招财搭档"
			var next=0
			while next in held:next+=1
			if next<3 and not hot:caption+="  ¥%d"%(l.house.PRICE[next]/100)
			badge(Rect2(48,654,186,39),Color("71461c") if hot else NAVY,AMBER,18,2)
			text_at(caption,48,681,186,17,AMBER)
			star(Vector2(57,656),7.+sin(4.*time),MILK)

func pin(i):
	var selected=i==cursor
	var research=i<=Spot.WOK
	var usable=i!=Spot.WOK or l.pending_study()
	var color=AMBER if research or i==Spot.BOOK else TEAL
	if not usable:color=Color("f6ebc6")
	var p=PINS[i]+Vector2(0,-12.-sin(3.*time+i)*2.)
	if selected:
		halo(PINS[i]+Vector2(0,42),112.,Color(color,.18))
		halo(p,72.,Color(color,.48))
	var r=14. if usable else 12.
	if selected or (research and usable):r+=3.
	halo(p,r*2.5,Color(color,.45 if usable else .18))
	ui.draw_circle(p,r+2.,Color("29180988"))
	ui.draw_circle(p,r,NAVY)
	ui.draw_arc(p,r,0.,TAU,40,color,1.8,true)
	if not usable:
		ui.draw_arc(p,6.6,0.,TAU,24,color,1.4,true)
		ui.draw_polyline(PackedVector2Array([p+Vector2(0,-4.),p,p+Vector2(3.,2.)]),color,1.65,true)
	elif i in FIXTURES and l.offer(FIXTURES[i]) in l.gear:
		ui.draw_polyline(PackedVector2Array([p+Vector2(-7,0),p+Vector2(-2,5),p+Vector2(7,-5)]),color,2.8,true)
	elif i==Spot.FOOD and l.career.managed and not l.pending_study():
		art(18,p,22.)
	elif i==Spot.BLADE and not l.pending_study():
		ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-7),p+Vector2(7,0),p+Vector2(-4,7)]),color)
	elif research or i==Spot.BOOK:
		star(p,r*.72,color)
		if research:star(p+Vector2(r,-r),4.+sin(time*4.),MILK)
	else:
		ui.draw_line(p-Vector2(6,0),p+Vector2(6,0),color,2.6,true)
		ui.draw_line(p-Vector2(0,6),p+Vector2(0,6),color,2.6,true)
	if selected:
		var caption=NAMES[i]
		if not usable:caption+="  ·  第 %d 晚"%l.career.next_study()
		var w=184. if not usable else 110.
		var x=clampf(p.x-w*.5,10.,1270.-w)
		badge(Rect2(x,p.y-62,w,35),NAVY,color,11)
		text_at(caption,x,p.y-38,w,16,color)

func navigation():
	var p=EXIT.get_center()
	ui.draw_circle(p,22.,Color("814236") if EXIT.has_point(pointer) else NAVY)
	ui.draw_arc(p,22.,0.,TAU,48,AMBER,1.5,true)
	chevron(p-Vector2(5.,0),-1,MILK,6.5)
	ui.draw_polyline(PackedVector2Array([p+Vector2(-7,0),p+Vector2(8,0),p+Vector2(8,7)]),MILK,2.5,true)
	if EXIT.has_point(pointer):
		badge(Rect2(1093,31,104,35),NAVY,AMBER,12)
		text_at("返回菜单",1093,55,104,16)
	var hot=NEXT.has_point(pointer)
	var r=NEXT.grow(2. if hot else 0.)
	badge(Rect2(r.position+Vector2(0,5),r.size),Color("351626cc"),Color("351626cc"),25)
	badge(r,Color("e4682e") if hot else Color("b93b1b"),AMBER,24,2)
	badge(r.grow(-5.),Color.TRANSPARENT,Color("ffda8e6b"),20)
	text_at("跳过研究" if preview() else "第 %d 天"%(l.day+1),r.position.x+17,671,153,24)
	chevron(Vector2(1202,663),1,MILK,9.)
	chevron(Vector2(1214,663),1,AMBER,9.)

const HOME=Rect2(399,411,218,55)
const REOPEN=Rect2(662,411,218,55)
func restart():
	l.s.menu()
	l.s.mentor.new_story()
func rent_badge():
	var due=l.rent_due()
	var rent=l.rent_cents(due)
	var missing=maxi(0,rent-l.wallet())
	var paid=l.s.book.get_value("lease","day",0)==l.day
	var title="已交房租 ¥%d"%(l.rent_cents(l.day)/100) if paid else "余额 ¥%.2f"%(l.wallet()*.01)
	badge(Rect2(807,23,355,75),NAVY,AMBER if missing else TEAL,17)
	text_at(title,817,52,335,19,MILK)
	var status="差 ¥%.2f"%(missing*.01) if missing else "已备齐"
	text_at("第 %d 天房租 ¥%d   ·   %s"%[due,rent/100,status],817,81,335,16,AMBER if missing else TEAL)
func failure():
	ui.draw_rect(SCREEN,Color("07131fc9"))
	badge(Rect2(351,197,578,324),NAVY,AMBER,27,2)
	text_at("房租不足，店铺倒闭",365,270,550,31,AMBER)
	text_at("第 %d 天   ·   应交 ¥%d   ·   余额 ¥%.2f"%[l.day,l.rent_cents(l.day)/100,l.wallet()*.01],365,325,550,20,MILK)
	text_at("还差 "+l.money(l.s.book.get_value("lease","short",0)),365,367,550,22,Color("ffa57c"))
	action_button("Esc  主菜单",true,false,HOME)
	action_button("R  重新开摊",true,false,REOPEN)
func draw():
	if not ui:bind(g)
	ui.draw_texture_rect(COUNTER,SCREEN,false)
	ambient()
	if time<1.25:
		var u=smoothstep(.25,1.25,time)
		var size=SCREEN.size*(1.+.21*u)
		ui.draw_texture_rect(HARBOR,Rect2((SCREEN.size-size)*Vector2(.56,.62),size),false,Color(1.,1.,1.,1.-smoothstep(.56,1.25,time)))
	takings()
	if l.insolvent():
		failure()
		return
	if l.career.managed and l.panel!=4:rent_badge()
	if scene():
		if time>=1.25:
			for i in PINS.size():
				if i!=cursor:pin(i)
			if cursor>=0:pin(cursor)
		navigation()
		if preview() or toast_left>0. or (l.pending_study() and time>1.25):
			var txt=l.notice if toast_left>0. else ("选一项，或跳过本次研究" if preview() else "今晚可研究一项")
			var w=304. if toast_left>0. or preview() else 228.
			badge(Rect2(640-w*.5,631,w,43),NAVY,AMBER,22)
			text_at(txt,640-w*.5,660,w,18,AMBER)
		return
	if l.panel==4:
		ui.draw_rect(SCREEN,Color("04102233"))
		basket()
	elif compact():
		ui.draw_rect(SCREEN,Color("04102233"))
		for i in PINS.size():
			if not card().grow(14.).has_point(PINS[i]):pin(i)
		detail()
	else:
		ui.draw_rect(SCREEN,Color("04102298"))
		if l.panel==3:journal()
		elif l.panel==GIFTS:gift_shop()
		else:shop()
	cross(close_rect())

func frame():
	badge(Rect2(150,148,980,440),Color("1e0f16a9"),Color("23182d"),30)
	badge(WINDOW,NAVY,AMBER,30,2)
	badge(WINDOW.grow(-7.),Color.TRANSPARENT,Color("cca06659"),24)
	ui.draw_texture_rect(shade,Rect2(164,354,952,209),false,Color("143d4acc"))

func action_button(txt,enabled,priced=false,button=Rect2()):
	var color=Color("147367") if enabled else Color("253849")
	if not button.has_area():button=confirm_rect()
	var training=button==PRACTICE
	if training:color=Color("284050")
	if enabled and button.has_point(pointer):color=Color("366076") if training else Color("218978")
	badge(button,color,TEAL if enabled else Color("516370"),17,2)
	var center=button.get_center()
	if priced:coin(center-Vector2(68,0),13.)
	text_at(txt,button.position.x+(13 if priced else 0),center.y+8,button.size.x,20,MILK if enabled else Color("bfd3de"))

func shop():
	frame()
	var slot=maxi(0,chosen)
	var id=l.offer(slot)
	var item=l.goods_for(id)
	var owned=id in l.gear
	var early=l.career.managed and l.day<3 and id in [5,6]
	var ready=not early and not owned and l.level()>=item[3] and l.wallet()>=item[2]*100
	var heading="夜市商店"
	text_at(heading,193,194,238,24,AMBER,HORIZONTAL_ALIGNMENT_LEFT)
	text_at("亲手交餐升级    "+l.level_progress(),458,193,310,17,TEAL)
	coin(Vector2(809,185),13.)
	text_at("%.2f"%(l.wallet()*.01),831,193,181,21,MILK,HORIZONTAL_ALIGNMENT_LEFT)
	halo(Vector2(401,314),157.,Color("35d1dc63"))
	art(mini(id,l.DOUBLE_BURNER),Vector2(401,312+3.*sin(2.*time)),188.)
	text_at(item[0],546,268,540,29,AMBER,HORIZONTAL_ALIGNMENT_LEFT)
	text_at(item[1],546,307,540,18,MILK,HORIZONTAL_ALIGNMENT_LEFT)
	if owned:action_button("已拥有",false)
	elif early:action_button("第 3 晚开放",false)
	elif l.level()<item[3]:action_button("需 Lv.%d"%item[3],false)
	else:action_button("购入  %d"%item[2] if ready else "还差 "+l.money(item[2]*100-l.wallet()),ready,ready)
	if not owned and not ready:text_at("¥%d"%item[2],535,388,143,21,AMBER)
	for i in l.SHOP.size():
		var r=shop_rect(i)
		var center=r.get_center()
		var product=l.offer(i)
		var goods=l.goods_for(product)
		var done=product in l.gear
		var locked=l.level()<goods[3]
		var hot=r.has_point(pointer) or i==slot
		badge(r,Color("6c3923") if i==slot else Color("192c3d"),AMBER if hot else Color("436073"),14,2 if hot else 1)
		art(mini(product,l.DOUBLE_BURNER),center-Vector2(0,12),74. if hot else 65.)
		var value="已拥有" if done else ("Lv.%d"%goods[3] if locked else "¥%d"%goods[2])
		text_at(value,r.position.x,545,r.size.x,15,TEAL if done else (Color("abb9c1") if locked else AMBER))

func compact():
	return (l.panel==1 and chosen>=0) or (l.panel==2 and source in [Spot.STOVE,Spot.RACK,Spot.SEAT])

func card():
	return Rect2(35 if source in [Spot.STOVE,Spot.RACK] else 853,151,392,386)

func confirm_rect():
	if l.panel==1 and chosen==Spot.BLADE and l.pending_study():return Rect2(1060,450,153,57)
	if compact():return Rect2(card().position.x+78,450,236,57)
	return GO

func close_rect():
	if l.panel==4:return Rect2(973,87,53,53)
	return Rect2(card().end.x-61,157,54,54) if compact() else CLOSE

func cycle_rect(dir):
	return Rect2(card().position.x+(42 if dir<0 else 292),246,58,62)

func detail():
	var r=card()
	var x=r.position.x
	var study=l.panel==1
	var managed=l.career.managed
	var opt
	var id
	var title
	if study:
		if managed:opt=l.career.choices()[chosen]
		else:
			var talent=l.offers[chosen]
			opt=[talent,l.TALENTS[talent][0],l.TALENTS[talent][1]]
		id={11:12,12:13,14:14,20:5,21:8,22:15}.get(opt[0],TRAIN_ART[clampi(opt[0],0,7)])
		title="研究食材" if chosen==Spot.FOOD else NAMES[chosen]
	else:
		id=l.offer(chosen)
		opt=l.goods_for(id)
		title=NAMES[source]
	badge(Rect2(r.position+Vector2(0,7),r.size),Color("140d17a8"),Color("341a12"),25)
	badge(r,NAVY,AMBER,25,2)
	badge(r.grow(-7.),Color.TRANSPARENT,Color("e2a86e54"),20)
	text_at(title,x+53,193,286,22,AMBER)
	halo(Vector2(x+196,276),115.,Color("ffb45359" if study else "28ffe556"))
	art(id if study else mini(id,l.DOUBLE_BURNER),Vector2(x+196,274+sin(time*2.8)*3.),135.)
	if study and chosen==0 and managed and food_count()>1:
		for dir in [-1,1]:
			var b=cycle_rect(dir)
			ui.draw_circle(b.get_center(),21.,Color("396273") if b.has_point(pointer) else Color("264051"))
			chevron(b.get_center(),dir)
	var name=opt[1] if study else opt[0]
	var effect=opt[2] if study else opt[1]
	text_at(name,x+20,373,352,26,MILK)
	text_at(effect,x+15,401,362,16,AMBER)
	if study:
		var enabled=l.pending_study()
		var note=("永久" if opt[0]<20 else "仅次日") if enabled else "第 %d 晚可研究"%l.career.next_study()
		text_at(note,x+10,431,372,15,TEAL)
		if chosen==Spot.BLADE:
			action_button("上灶练习  P",true,false,PRACTICE)
			action_button("领悟手法",true)
		elif enabled:action_button("研习" if chosen==Spot.WOK else "研究",true)
		else:action_button("返回柜台",true)
	else:
		text_at("经验  %s      余额 ¥%.2f"%[l.level_progress(),l.wallet()*.01],x+14,431,364,15,TEAL)
		var ready=id not in l.gear and l.level()>=opt[3] and l.wallet()>=opt[2]*100
		var label="购入  %d"%opt[2]
		if id in l.gear:
			label="已拥有"
			if id==l.DOUBLE_BURNER:label="已拥有 · 第 5 晚可扩灶"
			if id==l.TRIPLE_BURNER:label="已拥有 · 第 7 晚可扩灶"
		elif l.level()<opt[3]:label="需 Lv.%d  ·  ¥%d"%[opt[3],opt[2]]
		elif not ready:label="还差 "+l.money(opt[2]*100-l.wallet())
		action_button(label,ready,ready)

func basket():
	var c=l.career
	var research=c.can_study()
	badge(Rect2(BASKET.position+Vector2(0,7),BASKET.size),Color("190c19aa"),Color("341a12"),26)
	badge(BASKET,NAVY,AMBER,26,2)
	badge(BASKET.grow(-7.),Color.TRANSPARENT,Color("e2a86e54"),20)
	art(18,Vector2(546,113),53.)
	text_at("第 %d 天 · 菜篮"%c.tomorrow,588,125,243,24,MILK,HORIZONTAL_ALIGNMENT_LEFT)
	text_at("练基础" if c.tomorrow<=3 else "%d / %d"%[c.draft.size(),c.capacity()],850,124,101,21,TEAL)
	for j in 3:
		var tab=tab_rect(j)
		var active=j==category
		badge(tab,AMBER if active else Color("263c4a"),AMBER if active or tab.has_point(pointer) else Color("476176"),14)
		text_at(CATEGORIES[j],tab.position.x,181,tab.size.x,18,NAVY if active else MILK)
	var note=c.wait_note
	for cell in 8:
		var r=side_rect(cell)
		var i=cell+category*7
		var p=r.get_center()
		var hot=r.has_point(pointer)
		if cell==7:
			badge(r,Color("784019") if research else Color("312d35"),AMBER if hot or research else Color("66523e"),17,2)
			art(15,p-Vector2(0,12),63.)
			if research:star(p+Vector2(31,-29),9.+sin(3.*time),AMBER)
			text_at("研究食材" if research else "第 %d 晚研究"%c.next_study(),r.position.x,p.y+40,116,16,AMBER)
			continue
		var picked=i in c.draft
		var known=i in c.known
		var fill=Color("105850") if picked else Color("263c4a" if known else "182b38")
		var edge=TEAL if picked else Color("476176" if known else "304454")
		badge(r,fill,AMBER if hot else edge,17,2)
		if i<7:art(SIDES[i],p-Vector2(0,13),76. if hot else 68.)
		else:
			var size=85 if hot else 76
			var src=Rect2(200*cell,200*(category-1),200,200)
			ui.draw_texture_rect_region(MORE,Rect2(p-Vector2(0,13)-Vector2.ONE*size*.5,Vector2.ONE*size),src)
		if not known:badge(r.grow(-2),Color("07192c66"),Color.TRANSPARENT,16)
		text_at(c.Market.NAMES[i],r.position.x,p.y+43,116,17,MILK if known else Color("a9c1ce"))
		var a=r.position+Vector2(97,18)
		if picked:
			ui.draw_circle(a,11.,TEAL)
			ui.draw_polyline(PackedVector2Array([a+Vector2(-6,0),a+Vector2(-1,5),a+Vector2(6,-5)]),NAVY,2.6,true)
		elif not known:
			if research and i in [1,2,4]:star(a,9.,AMBER)
			else:
				ui.draw_arc(a,5.,PI,TAU,12,MILK,2.,true)
				badge(Rect2(a-Vector2(7,1),Vector2(14,11)),MILK,MILK,3)
		if hot and note=="":
			if known:
				note=c.Market.timing(i)+"   +%d 元"%c.COST[i]
				var other=c.Market.suggestion(i,c.draft)
				if other<0:other=c.Market.suggestion(i,c.known)
				if other>=0:
					var match_pair=c.Market.pair(i,other)
					note+="   ·   配"+c.Market.NAMES[other]+"  "+c.Market.GOAL[match_pair[3]]+" +%d 元"%(c.Market.TIP[match_pair[3]]/100)
			elif i in c.STARTERS or i>=7:note=c.Market.NAMES[i]+"   ·   "+c.source(i)
			elif i in [5,6]:note="去夜市商店选购"+g.NAMES[i]
			elif research:note="查看"+g.NAMES[i]+"研究"
			else:note="第 %d 晚可研究"%c.next_study()
	if note=="" and c.tomorrow<=3:note="前三天专练蛋炒饭和炒面   ·   第 4 天青菜，第 5 天豆芽"
	if note=="":note="客人只点勾选的配菜" if not research else "点带星号的食材可查看研究"
	text_at(note,505,484,516,17,AMBER if c.wait_note!="" else MILK)
	var easy=c.relaxed or c.tomorrow<=3
	badge(PACE,Color("13554d") if easy else Color("253d50"),TEAL if PACE.has_point(pointer) and c.tomorrow>3 else Color("486675"),16)
	text_at(("轻松营业" if easy else "标准营业")+("  ⇄" if c.tomorrow>3 else ""),514,537,163,17,TEAL if easy else MILK)
	text_at(l.stamp(l.duration(c.tomorrow)),683,537,164,18,AMBER)
	action_button("完成",true,false,DONE)
	var names=PackedStringArray()
	for k in c.draft:names.append(c.Market.NAMES[k])
	text_at("鸡蛋炒饭   ·   鸡蛋炒面" if names.is_empty() else "已选   "+"  ·  ".join(names),502,602,521,18,TEAL)

func journal():
	badge(Rect2(73,107,1134,502),NAVY,AMBER,28,2)
	art(15,Vector2(148,156),54.)
	text_at("传承图鉴",193,165,216,26,AMBER,HORIZONTAL_ALIGNMENT_LEFT)
	var seen=l.found.size()
	for tag in l.practice:
		if tag not in l.found:seen+=1
	text_at("已发现 %d / 12     ·     已掌握 %d / 12"%[seen,l.found.size()],542,165,497,20,TEAL)
	l.draw_book()
	if not l.encore.last().is_empty():
		l.encore.recap()
		return
	text_at("匹配 100%% 且品质 ≥%d 分，每项每天记一次   ·   最后一次需 ≥%d 分"%[l.STUDY_SCORE,l.FINAL_SCORE],92,578,1096,17,TEAL)


func gift_button(i):
	return Rect2(217+i*312,452,222,51)

func give(i):
	if l.house.purchase(i):
		bounce=1.
		click_sound(true)

func gift_shop():
	frame()
	var h=l.house
	var owned=h.owned()
	text_at("给小猫的礼物",190,193,263,25,AMBER,HORIZONTAL_ALIGNMENT_LEFT)
	coin(Vector2(755,184),13.)
	text_at("余额 ¥%.2f"%(l.wallet()*.01),778,192,243,20,MILK,HORIZONTAL_ALIGNMENT_LEFT)
	var colors=[AMBER,TEAL,Color("ffb2de")]
	var captions=["每份招牌及以上","每天首份招牌及以上","每天首份绝品及以上"]
	var effects=["其余客人耐心恢复 8 秒","整单实收翻倍","放烟花，延长营业 12 秒"]
	for i in 3:
		var button=gift_button(i)
		var hot=button.has_point(pointer)
		var x=button.get_center().x
		var c=colors[i]
		var need=h.PRICE[i]-l.wallet()
		var active=i not in owned and need<=0
		var tile=Rect2(x-145,215,290,305)
		badge(tile,Color("132f40"),c if hot or i in owned else Color("456276"),20)
		halo(Vector2(x,298),108.,Color(c,.46))
		var p=Vector2(x,347)
		for j in 6:
			var a=Vector2.RIGHT.rotated(j*TAU/6.+time*.15)
			star(p+Vector2(0,-55)+a*Vector2(97,53),4.+sin(4*time+j)*1.5,c)
		if i==h.CROWN:h.burst(ui,Vector2(x+54,260),fposmod(time*.72,1.),c,11)
		g.mascot.show(p,101.,[g.mascot.Pose.PEEK,g.mascot.Pose.WAVE,g.mascot.Pose.SIT][i],time,true,[i])
		text_at(h.GIFTS[i],x-145,374,290,22,c)
		text_at(captions[i],x-145,402,290,16)
		text_at(effects[i],x-145,429,290,18,c)
		var label="送给她   ¥%d"%(h.PRICE[i]/100)
		if i in owned:label="已佩戴"
		elif not active:label="¥%d    还差 ¥%d"%[h.PRICE[i]/100,ceili(need*.01)]
		badge(button,c if active else Color("213e4e"),MILK if hot else c,16,2)
		text_at(label,button.position.x,485,button.size.x,18,NAVY if active else c)
	var note="永久生效   ·   亲手交餐，满配 80 分为招牌，92 分为绝品"
	for i in 3:
		if gift_button(i).has_point(pointer) and i not in owned and l.wallet()>=h.PRICE[i]:
			var due=l.rent_due()
			var rest=l.wallet()-h.PRICE[i]
			note="送礼后剩 ¥%.2f    ·    第 %d 天房租 ¥%d"%[rest*.01,due,l.rent_cents(due)/100]
			if rest<l.rent_cents(due):note+="，记得留钱交租"
	text_at(l.notice if l.notice!="" else note,176,556,928,17,TEAL if l.notice!="" else AMBER)
