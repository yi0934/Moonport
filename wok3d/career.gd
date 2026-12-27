extends RefCounted
var l
var s
var g
var managed=false
var relaxed=false
const PACE_BUTTON=Rect2(334,553,502,60)
var stock=[]
var known=[]
var draft=[]
var tokens=[]
var wins=0
var scroll=0
var wait_note=""
var tomorrow=1
var picked_name=""
const SLOTS=[3,4,5,6,7,12,13]
const COST=[2,9,10,2,5,6,7]
const LEVEL=["街坊","精品","稀有","冰晶","熔岩"]
const BADGE=["","金筷","星勺","霜花","赤焰"]
const BONUS=[0,12,18,23,26]
const GOALS=["","全程用铲或热酱降温","分段金心或压轴连颠","骤冷或冷热交替挑面","冷灶升温或高低高复燃"]
const LABEL=["食材研究","手法训练","厨艺研习"]
const SKILLS=[[0,1,2,5],[4,6,7,3]]
func _init(line):
	l=line
	g=l.g
	s=l.s
func restore():
	known=[0,3]
	for k in s.book.get_value("study","food",[]):
		if k in [1,2,4] and not k in known:known.append(k)
	var gear=s.book.get_value("v2","gear",[])
	if 5 in gear:known.append(5)
	if 6 in gear:known.append(6)
	tokens=s.book.get_value("study","tokens",[]).duplicate()
func capacity():
	return 5 if 4 in s.book.get_value("v2","gear",[]) else 4
func prepare():
	managed=true
	restore()
	tomorrow=maxi(1,s.book.get_value("shop","day",1))
	relaxed=tomorrow>3 and s.book.get_value("study","relaxed",false)
	draft=[]
	for k in s.book.get_value("study","stock",[0,3]):
		if k in known and k not in draft and draft.size()<capacity():draft.append(k)
	wait_note=""
	l.closed=false
	s.mode="free"
	s.screen="stock"
	if g.noodles or g.phase!="prep" or not g.entered.is_empty():
		g.noodles=false
		g.reset()
	g.get_node("HUD/Panel").queue_redraw()
func toggle(k):
	if k not in known:wait_note="还没解锁 · "+source(k);return
	if k in draft:draft.erase(k)
	elif draft.size()>=capacity():wait_note="备菜位已满，先取消一种";return
	else:draft.append(k)
	wait_note=""
func launch():
	if draft.is_empty():wait_note="至少带一种配菜";return
	stock=draft.duplicate()
	s.book.set_value("study","stock",stock.duplicate())
	s.book.set_value("study","relaxed",relaxed)
	if s.book.get_value("shop","day",1)==0:s.book.set_value("shop","day",1)
	if not s.save():
		if l.day==0:s.book.set_value("shop","day",0)
		wait_note="暂时无法保存，请检查磁盘空间后再试"
		return
	wins=0
	l.open()
func source(k):
	if k in [5,6]:return "夜市商店"
	return "收摊研究"
func usable(k):
	return not managed or s.mode!="order" or k not in SLOTS or SLOTS.find(k) in stock
func rect(k):
	return Rect2(114+267*(k%4),212+124*int(k/4.),250,110)
func input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.keycode
		if k in [KEY_SPACE,KEY_ENTER]:launch()
		elif k==KEY_TAB and tomorrow>3:relaxed=not relaxed
		elif k==KEY_ESCAPE:s.menu()
		elif k>=KEY_1 and k<=KEY_7:toggle(k-KEY_1)
	if e is InputEventMouseButton and e.button_index==1 and e.pressed:
		if tomorrow>3 and PACE_BUTTON.has_point(e.position):relaxed=not relaxed;return
		for k in 7:
			if rect(k).has_point(e.position):toggle(k);return
		if Rect2(858,553,308,60).has_point(e.position):launch()
		elif Rect2(114,553,198,60).has_point(e.position):s.menu()
func featured(d):
	if d<3:return 0
	return 1+(d-3)%4
func stock_view():
	g.box(0,0,1280,720,"170e1df5",0)
	g.box(75,67,1130,580,"332031",32)
	var new_story=s.book.get_value("shop","day",1)==0
	g.t(107,126,485,"第 0 天    /    跟师傅备货" if new_story else "第 %d 天    /    开摊备货"%tomorrow,29,s.GOLD)
	g.t(620,125,540,"配菜位   %d / %d     ·     营业 %s"%[draft.size(),capacity(),l.stamp(l.duration(tomorrow))],22,s.MINT)
	g.t(100,174,1080,"米饭、面条、鸡蛋和调料常备   ·   点击或按 1–7 选配菜，客人只点今天备的菜",18)
	for k in 7:
		var r=rect(k)
		var x=r.position.x
		var y=r.position.y
		var active=k in draft
		g.box(x,y,250,110,"136457" if active else ("65404c" if k in known else "281d2b"),18)
		g.pantry.icon(g.get_node("HUD/Panel"),SLOTS[k],Vector2(x+38,y+39))
		g.t(x+54,y+46,174,"%d    %s"%( [k+1,g.NAMES[k]]),23,s.CREAM if k in known else "ad95a1")
		var txt=("已备" if active else "可选")+"   ·   +%d 元"%COST[k] if k in known else "待解锁   ·   "+source(k)
		g.t(x,y+87,250,txt,16,s.MINT if active else s.GOLD)
	g.box(915,336,250,110,"492d43",18)
	g.t(915,376,250,"名厨徽章   %d / 4"%tokens.size(),19,s.GOLD)
	g.t(915,416,250,"  ".join(tokens) if tokens.size() else "第三天起开放",16,s.MINT)
	var n=featured(tomorrow)
	var desc=LEVEL[n]+"来访    /    "+GOALS[n] if n else "夜市试营业    /    先学会把饭炒熟、调味，再挑战精品单"
	if tomorrow==1:desc="首单蛋炒饭   ·   今天只接家常单，翻匀三铲，不必颠锅"
	elif tomorrow==2:desc="新增清鲜口味   ·   点客人看盐和酱油用量，清鲜单出锅时别超过 220°C"
	elif tomorrow==3 or relaxed:desc="街坊无急单   ·   "+LEVEL[n]+"客人会等到打烊，想挑战再接单"
	elif tomorrow<=7:
		var changes=["急单初登场，挑战客等到打烊","新增品鉴和手法单","留意第二位挑战客","挑战客可能接力到店"]
		desc="%s来访   ·   %s   ·   最后一锅可延长 %d 秒"%[LEVEL[n],changes[tomorrow-4],int(l.buffer_for(tomorrow))]
	g.t(100,507,1080,wait_note if wait_note!="" else desc,21,"ff926f" if wait_note else s.GOLD)
	g.box(114,553,198,60,"5c3b49",18)
	g.t(114,592,198,"Esc   返回",20)
	if tomorrow<=3:
		g.t(320,591,510,"轻松营业   ·   主食已下锅，打烊后可再炒 %d 秒"%int(l.LAST_CALL),17,s.MINT)
	else:
		g.box(334,553,502,60,"136457" if relaxed else "523245",18)
		g.t(334,591,502,"Tab   轻松营业中   ·   点击恢复标准" if relaxed else "Tab   切换轻松营业   ·   单配菜、无急单",18,s.CREAM)
	g.box(858,553,308,60,"be4c29",18)
	g.t(858,592,308,"Enter    开始第一夜" if new_story else "Enter    开摊",23)
func choices():
	var food=[]
	for k in [1,2,4]:
		if k not in known:food.append([10+k,g.NAMES[k],"可带上摊位，订单加 %d 元"%COST[k]])
	if food.is_empty():food=[[20,"当季直采","明天每份满配订单多收 3 元"]]
	var list=[food[scroll%food.size()]]
	for i in 2:
		var branch=[21+i,["快火练习","名厨品鉴"][i],["明天高抛接锅多 6 锅气","明天挑战成功额外 +8 元"][i]]
		for k in SKILLS[i]:
			if k not in l.perks:
				branch=[k,l.TALENTS[k][0],l.TALENTS[k][1]]
				break
		list.append(branch)
	return list
func pick(i):
	if i not in [0,1,2] or l.picked>=0:return
	var choice=choices()[i]
	var n=choice[0]
	if n<8:l.perks.append(n)
	elif n<20:
		var saved=s.book.get_value("study","food",[]).duplicate()
		saved.append(n-10)
		s.book.set_value("study","food",saved)
		known.append(n-10)
	else:
		s.book.set_value("study","boost",[l.day+1,n])
	l.picked=i
	picked_name=choice[1]
	l.notice="已完成"+LABEL[i]+"   ·   "+picked_name
	l.store()
	l.persist_close()
func boost(n):
	return managed and s.mode=="order" and s.book.get_value("study","boost",[])==[l.day,n]
func study():
	var list=choices()
	for i in 3:
		var x=112+354*i
		var chosen=l.picked==i
		var opt=list[i]
		g.box(x,231,335,240,"136457" if chosen else "543346",22)
		g.t(x,274,335,"%d    /    "%(i+1)+LABEL[i],19,s.MINT)
		g.t(x,333,335,picked_name if chosen else opt[1],27,s.GOLD)
		g.t(x,379,335,"本晚已完成" if chosen else opt[2],16)
		if i==0 and l.picked<0 and known.filter(func(k):return k in [1,2,4]).size()<2:
			g.box(x+52,403,231,46,"82483b",14)
			g.t(x+52,433,231,"R   换一种食材",17)
		else:g.t(x,432,335,"已选定" if chosen else ("永久解锁" if opt[0]<20 else "仅次日生效"),15,s.MINT)
	g.t(100,517,1080,"每晚研究一项    ·    新食材需在次日开摊前勾选    ·    已学手艺跨周保留",17)
func kind(id):
	return l.requests.get(id,{}).get("kind",0)
func award(n):
	wins+=1
	if BADGE[n] not in tokens:
		tokens.append(BADGE[n])
		s.book.set_value("study","tokens",tokens.duplicate())

