extends RefCounted
const INK="2b1b26"
const GOLD="ffcf75"
const MINT="81efbf"
const CREAM="fff0cf"
const SAVE="user://night_market.cfg"
# First condition is the customer's request. Two optional marks reward mastery.
const ORDERS=[
	["街坊阿婆","青菜蛋炒饭",false,[0],["锅铲炒散，不颠锅","盐和酱油都要少","焦化不超过 5%"]],
	["夜班骑手","腊肠炒饭",false,[4],["32 秒内出餐","焦化不超过 8%","21 秒内出餐"]],
	["老饕","牛肉炒面",true,[2],["酱油入锅时至少 220°C","锅气达到 65","焦化不超过 6%"]],
	["巡逻队长","虾仁炒饭",false,[1],["完美颠锅 2 次","连续完美颠锅 3 次","锅气达到 85"]],
	["面馆师傅","豆芽炒面",true,[3],["挑面并放下 2 次","滑锅覆盖 100%","熟度 92% 至 100%"]],
	["夜市常客","双鲜炒饭",false,[0,1],["熟度 70% 后撒葱","锅气达到 55","焦化不超过 4%"]],
	["放学的小满", "蛋炒饭", false, [], ["今天数学考了满分！", "焦化不超过 8%", "锅气达到 45"]],
	["修表匠周叔", "腊肠蛋炒饭", false, [4], ["刚修好一块老怀表。", "焦化不超过 8%", "锅气达到 45"]],
	["花店小桃", "青菜炒面", true, [0], ["今天的花都卖完啦。", "焦化不超过 8%", "锅气达到 45"]],
	["夜班护士", "虾仁炒面", true, [1], ["忙了一夜，终于坐下了。", "焦化不超过 8%", "锅气达到 45"]],
	["电车司机", "牛肉炒饭", false, [2], ["末班车刚到站。", "焦化不超过 8%", "锅气达到 45"]],
	["报亭爷爷", "豆芽炒饭", false, [3], ["明天还给你留份报纸。", "焦化不超过 8%", "锅气达到 45"]],
	["漫画家阿沐", "腊肠炒面", true, [4], ["今天画到大结局了。", "焦化不超过 8%", "锅气达到 45"]],
	["快递员阿翔", "青菜牛肉炒饭", false, [0, 2], ["最后一件送到了！", "焦化不超过 8%", "锅气达到 45"]],
	["小提琴手", "虾仁豆芽炒饭", false, [1, 3], ["这锅声还挺有节奏。", "焦化不超过 8%", "锅气达到 45"]],
	["雨伞铺老板", "青菜腊肠炒饭", false, [0, 4], ["总算放晴了。", "焦化不超过 8%", "锅气达到 45"]],
	["街头魔术师", "豆芽牛肉炒面", true, [3, 2], ["猜猜硬币在哪只手？", "焦化不超过 8%", "锅气达到 45"]],
	["退休校长", "青菜豆芽炒饭", false, [0, 3], ["老同学们刚聚过。", "焦化不超过 8%", "锅气达到 45"]],
	["面包师阿麦", "牛肉腊肠炒饭", false, [2, 4], ["今晚换个口味。", "焦化不超过 8%", "锅气达到 45"]],
	["见习机师", "虾仁腊肠炒面", true, [1, 4], ["今天第一次单飞！", "焦化不超过 8%", "锅气达到 45"]],
	["月港水手", "青菜虾仁炒面", true, [0, 1], ["好久没吃地球菜了。", "焦化不超过 8%", "锅气达到 45"]],
	["旧书店老板", "豆芽腊肠炒面", true, [3, 4], ["找到你爷爷的旧书了。", "焦化不超过 8%", "锅气达到 45"]],
	["剪纸奶奶", "青菜豆芽炒面", true, [0, 3], ["送你一张小窗花。", "焦化不超过 8%", "锅气达到 45"]],
	["天文台助理", "牛肉虾仁炒饭", false, [2, 1], ["今晚有流星雨呢。", "焦化不超过 8%", "锅气达到 45"]],
	["快板艺人", "豆芽牛肉炒饭", false, [3, 2], ["台下比台上还热闹！", "焦化不超过 8%", "锅气达到 45"]],
	["环城邮差", "青菜牛肉炒面", true, [0, 2], ["有封来自月球的信。", "焦化不超过 8%", "锅气达到 45"]],
	["冰晶旅客", "虾仁豆芽炒面", true, [1, 3], ["这就是地球的烟火呀。", "焦化不超过 8%", "锅气达到 45"]],
	["机械维修师", "三鲜炒饭", false, [0, 1, 2], ["我的机器人也想尝尝。", "焦化不超过 8%", "锅气达到 45"]],
	["火星留学生", "家常炒面", true, [0, 3, 4], ["终于放假啦！", "焦化不超过 8%", "锅气达到 45"]],
	["小摊主阿梨", "腊肠虾仁炒饭", false, [4, 1], ["我也收摊了，一起吃吧。", "焦化不超过 8%", "锅气达到 45"]]
]
# Keep the original six save IDs stable.
const SPECIAL=6
var waves=[]
func refill():
	var regular=range(SPECIAL,ORDERS.size())
	var special=range(SPECIAL)
	regular.shuffle()
	special.shuffle()
	regular.sort_custom(func(a,b):return best(a)<best(b))
	special.sort_custom(func(a,b):return best(a)<best(b))
	for i in 10:
		var group=[]
		if i in [0,2,4,5,7,9]:group.append(special.pop_front())
		while group.size()<3:group.append(regular.pop_front())
		group.shuffle()
		waves.append(group)
	
var line
var g
var screen="home"
var mode="free"
var cursor=0

var order=0
var device=0
var strikes=0
var perfect=0
var run=0
var longest=0
var lifts=0
var raised=false
var green=false
var marks=[]
var record=false
var streak=0
var book=ConfigFile.new()
var persist=true
var msg=""
var until=0.
func _init(game):
	g=game
	line=preload("res://line.gd").new(self,game)
	book.load(SAVE)
	if book.get_value("shop","learned",false):cursor=1
func new_pan():
	strikes=0
	perfect=0
	run=0
	longest=0
	lifts=0
	raised=false
	green=false
	marks=[]
	msg=""
	record=false
func best(i):
	return book.get_value("stars",str(i),0)
func save():
	if persist and book.save(SAVE)!=OK:push_warning("无法保存夜市记录")
func menu():
	mode="free"
	screen="home"
	cursor=1 if book.get_value("shop","learned",false) else 0
	g.reset()
func board(prepare=false):
	line.career.managed=prepare
	line.career.restore()
	if line.resume_night():return
	if prepare:line.career.prepare()
	else:line.open()
func start(kind):
	mode=kind
	screen=""
	g.noodles=false
	g.selected.fill(false)
	g.reset()
func handle(k):
	if k==KEY_ESCAPE:
		menu()
		return true
	if mode=="order":return line.key(k)
	if screen!="":
		if k in [KEY_A,KEY_LEFT]:cursor=posmod(cursor-1,3)
		elif k in [KEY_D,KEY_RIGHT]:cursor=(cursor+1)%3
		elif k in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_1,KEY_2,KEY_3]:
			if k in [KEY_1,KEY_2,KEY_3]:cursor=k-KEY_1
			if cursor==1:board(true)
			else:start("lesson" if cursor==0 else "free")
		return true
	if mode=="free":return false
	if g.phase=="plate":
		if k in [KEY_SPACE,KEY_ENTER,KEY_E]:board(true)
		elif k==KEY_R:g.reset()
		return true
	if k==KEY_N or k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:return true
	return false
func celebrate(s):
	msg=s
	until=g.clock+1.05
func landed():
	if g.power>.78:
		perfect+=1
		run+=1
		longest=maxi(longest,run)
		if line.career.boost(21):g.aroma+=6.
		if mode=="order" and run>=2:
			g.aroma+=minf(6.,run*2.)
			if g.MAIN in g.entered:g.energy+=.6
		celebrate("完美接锅  × %d"%run)
	else:
		run=0
		celebrate("接住了！下次在绿区松开空格")
func tick(dt):
	if mode=="order":line.tick(dt)
	if g.phase!="cook":return
	if g.noodles and g.active<0 and g.launch_t<0 and g.MAIN in g.entered:
		if g.lift>.65:
			if g.held(KEY_I)>0 or (g.mouse_cook.scoop>0. and g.bundle_count>0 and g.tool.y>.53 and g.blade_load>.08 and g.scoop_age>.32):raised=true
		elif raised and g.lift<.18:
			lifts+=1
			raised=false
			celebrate("挑面落锅  × %d"%lifts)
	else:raised=false
func goals():
	if order>=SPECIAL:return [true,g.chef.evaluate().score>=75,g.aroma>=45. and g.char_level<=8.]
	match order:
		0:return [g.impacts==0 and strikes>=2,g.seasoning.problem(0,5)=="" and g.seasoning.problem(0,6)=="",g.char_level<=5.]
		1:return [g.elapsed<=32.,g.char_level<=8.,g.elapsed<=21.]
		2:return [g.sear,g.aroma>=65,g.char_level<=6.]
		3:return [perfect>=2,longest>=3,g.aroma>=85]
		4:return [lifts>=2,g.slick>=.999,g.progress>=92 and g.progress<=100]
		_:return [green,g.aroma>=55,g.char_level<=4.]
func finish(full=true):
	if mode=="free":return
	if mode=="lesson":
		book.set_value("shop","learned",true)
	else:
		marks=goals() if full else [false,false,false]
		streak=streak+1 if marks[0] else 0
		var stars=marks.count(true) if marks[0] else 0
		record=stars>best(order)
		if record:book.set_value("stars",str(order),stars)
		book.set_value("shop","streak",maxi(streak,book.get_value("shop","streak",0)))
	save()
func action(key,pad,finger):
	return [key,pad,finger][device]
func guide():
	
	var tips=["拖油瓶到锅里，松开下料","交替按 A 和 D，让油铺开","拖一颗鸡蛋入锅","左右慢推，快划翻起鸡蛋","试试虾仁或青菜","选米饭或面条，下锅翻炒","按住 Q 撒盐、E 淋酱油，绿区松开","滑铲翻炒至 85%，也可按住空格在金心松开","按 "+"Enter"+" 出餐"]
	var n=0
	if not g.entered.is_empty():
		if not g.has_food():n=1 if g.slid<3 else 2
		elif g.MAIN in g.entered:n=8 if g.progress>=85 and g.chef.under()=="" else (6 if not g.pending(g.SALT) or not g.pending(g.SOY) else 7)
		elif g.EGG1 in g.entered and g.broken[0]<.8:n=3
		elif not g.selected.has(true):n=4
		else:n=5
	return [n+1,tips[n]]
func draw_menu():
	var ui=g.get_node("HUD/Panel")
	var home=screen=="home"
	g.box(0,0,1280,720,"170f1eda",0)
	var total=0
	for i in ORDERS.size():total+=best(i)
	var width=g.cat.get_width()/3.
	ui.draw_texture_rect_region(g.cat,Rect2(588,43,104,100),Rect2(0,0,width,g.cat.get_height()))
	g.t(0,185,1280,"再炒一锅" if home else "今晚，先给谁炒？",40)
	g.t(0,226,1280,"月港夜市   /   2186   ·   第一次掌勺" if home and cursor==0 else "夜市星级   %d / %d     ·     最长连单   %d"%( [total,ORDERS.size()*3,book.get_value("shop","streak",0)] ),20,GOLD)
	for i in 3:
		var x=105+i*360
		var focus=i==cursor
		var paper=CREAM if focus else "382731"
		var text=INK if focus else CREAM
		var accent="a03d26" if focus else GOLD
		g.box(x,272,350,254,paper,28)
		g.box(x+22,292,52,35,"bf4928" if focus else "61414a",15)
		g.t(x+22,317,52,"0%d"%(i+1),18)
		if home:
			g.t(x,375,350,["第一锅","接客挑战" if book.get_value("v2","night",{}).is_empty() else "继续收摊","自由炒"][i],30,text)
			g.t(x,427,350,["从倒油学到出锅","看配菜下锅，出餐再送","自己配菜，试试手感"][i],21,accent)
			g.t(x,480,350,["不会炒焦   ·   颠锅选学","第 %d 天   ·   营业 %s"%[book.get_value("shop","day",1),line.stamp(line.duration(book.get_value("shop","day",1)))],"炒饭或炒面   ·   不限时"][i],17,text)
	g.t(0,598,1280,"鼠标点击选择     或按 1、2、3",22,MINT)
	g.t(0,646,1280,"Esc"+" 返回主菜单" if not home else "左手控锅   ·   右手掌铲",17)
func meter():
	if not g.has_food():return
	if g.wind<=.01:return
	g.box(429,165,422,56,"231621ee",18)
	var info="按住空格蓄力，金色中心松开 +12 锅气"
	if g.launch_t>=0:info="空中蓄力，松开后自动接颠"
	elif g.wind>.49:info="蓄力过久，松开仍能颠锅"
	g.t(429,187,422,info,17)
	g.box(461,194,358,8,"805967",4)
	g.box(561,194,158,8,"48cc9b",4)
	g.box(617,191,46,14,"ffad10",5)
	g.box(456+minf(.68,g.wind)*526.47,188,10,20,"ffffff",5)
func draw_game():
	if mode=="order":line.draw();return
	var lesson=mode=="lesson"
	if g.phase=="plate":
		g.box(283,15,714,74,"271923f5",27)
		if lesson:
			g.t(283,47,714,"第一锅完成   ·   自由下料",24,GOLD)
			g.t(283,75,714,"接下来看看摊前的客人，出锅后再选送给谁",17)
		else:
			var msg2="新纪录！" if record else "连单 %d"%streak
			var title=("%d / 3 星   ·   "%marks.count(true)+msg2) if marks[0] else "没满足必做要求"
			g.t(283,46,714,ORDERS[order][0]+"   ·   "+title,24,GOLD)
			var missing=marks.find(false)
			g.t(283,74,714,"三颗星！换一位顾客试试" if missing<0 else ("下次加星   ·   " if marks[0] else "再试一次   ·   ")+ORDERS[order][4][missing],17)
		g.box(30,634,210,60,INK)
		g.t(30,672,210,"R"+"   重炒",20)
		g.box(999,634,250,60,"b84128")
		g.t(999,672,250,"空格"+"   选下一单",20)
		g.box(303,634,674,60,INK)
		g.t(303,672,674,"%.1f 秒    熟度 %d%%    焦化 %.1f%%    锅气 %d    完美 %d 次"%[g.elapsed,g.progress,g.char_level,g.aroma,perfect],19)
	else:
		var stage=guide() if lesson else []
		var prep=g.phase=="prep"
		g.box(212,17,856,65,INK,21)
		if lesson:
			g.t(212,57,856,"第一锅    %d / 9     ·     "%stage[0]+stage[1],22,GOLD)
			for i in 9:g.box(232+i*91,73,85,4,"80e6b8" if i<stage[0] else "654651",2)
		else:
			var flags=goals()
			var request="特殊要求   "+ORDERS[order][4][0] if order<SPECIAL else "家常单   ·   炒熟即可"
			g.t(212,44,856,ORDERS[order][0]+"  ·  "+ORDERS[order][1]+"     "+request,20,MINT if flags[0] else GOLD)
			for i in [1,2]:g.t(212+(i-1)*428,70,428,"加星   "+ORDERS[order][4][i],17,MINT if flags[i] else CREAM)
		var tip="练习保护   ·   不会炒焦，颠锅选学" if lesson else g.hint_prep()
		if not lesson and prep:tip="拖动食材入锅"
		if g.timeout>0:tip=g.note
		if not lesson and not prep and order==1 and g.elapsed<32:tip="骑手还等 %.1f 秒   ·   "%(32.-g.elapsed)+tip
		if not lesson and order==2 and g.MAIN in g.entered and not g.SOY in g.entered:tip="按住 E 淋酱油，绿区松开，保持猛火到入锅"
		if prep or g.pantry.pick>=0 or (lesson and g.progress>=85 and g.chef.under()!=""):tip=g.hint_prep()
		if g.clock<until and msg!="":tip=msg
		if not lesson and g.active<0 and order==4 and g.MAIN in g.entered and lifts<2:tip="上滑挑面，下滑放回   %d / 2"%lifts
		g.box(338,96,604,44,"211522eb")
		g.t(338,125,604,tip,18,MINT)
		meter()
		g.box(1084,18,173,62,INK)
		g.t(1084,42,173,"%.1f 秒  %d°C"%[g.elapsed,g.heat],17,GOLD)
		g.t(1084,65,173,g.fire_text(),15)
		g.box(0,613,1280,107,INK,0)
		g.t(219,655,625,"熟度 %d%%    焦化 %.1f%%    锅气 %d    滑锅 %d%%"%[g.progress,g.char_level,g.aroma,g.slick*100],18)
		g.t(219,692,625,"鼠标滑动翻炒   空格松开颠锅   滚轮调火",17,GOLD)
		g.draw_actions()
	g.box(22,21,161,50,INK)
	g.t(22,54,161,"Esc"+" 菜单",18)

