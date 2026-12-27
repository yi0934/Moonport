extends RefCounted
const INK="38212b"
const MILK="fff2d2"
const MINT="8ee9c9"
const GOLD="ffce71"
const BACK=Rect2(501,536,278,56)
var slots=[]
var message=""

func read_slot(path):
	var data=ConfigFile.new()
	var info={"record":null,"day":1,"cash":0,"closed":false,"status":"尚无记录","exists":false}
	if not FileAccess.file_exists(path):return info
	info.exists=true
	info.status="存档无法读取"
	if data.load(path)!=OK:return info
	if not data.has_section("shop") and not data.has_section("study") and not data.has_section("v2"):
		if data.has_section_key("counter","order"):
			info.status="尚无记录"
			info.exists=false
		return info
	var day=data.get_value("shop","day",1)
	var cash=data.get_value("shop","cash_cents",0)
	var night=data.get_value("v2","night",{})
	if not day is int or day<1 or not cash is int or not night is Dictionary:return info
	if not night.is_empty():
		if not night.get("day") is int or night.day<1 or not night.get("offers") is Array:return info
		for key in ["served","lost","picked","opening_cash","best_dish","total_quality","start_xp","daily_hits","wins"]:
			if not night.get(key,0) is int:return info
		if not night.get("fresh",[]) is Array:return info
		day=night.day
		info.closed=true
	for field in [["study","stock"],["study","food"],["study","tokens"],["v2","gear"],["v2","perks"],["v2","found"],["counter","order"]]:
		if not data.get_value(field[0],field[1],[]) is Array:return info
	info.record=data
	info.day=day
	info.cash=cash
	info.status="继续收摊" if info.closed else "开摊备菜"
	return info

func refresh(s):
	slots=[read_slot(s.mentor.SPECIAL_SAVE),read_slot(s.SAVE)]
	var previous=read_slot(s.mentor.PREVIOUS_SAVE)
	if previous.record:slots.append(previous)
	message=""

func rect(screen,i):
	if screen=="load" and slots.size()==2:return Rect2(202+446*i,266,430,225)
	return Rect2(105+360*i,272,350,240)

func enter(s,i):
	if s.screen=="home":
		if i==0:
			s.mentor.new_story()
		elif i==1:
			refresh(s)
			s.screen="load"
			s.cursor=0
			for j in slots.size():
				if slots[j].record:
					s.cursor=j
					break
		else:s.start("free")
		return
	var slot=slots[i]
	if not slot.record:
		message="暂时没有这个存档" if not slot.exists else "存档无法读取，已保留原文件"
		return
	s.book=slot.record
	s.mentor.alternate=i!=1
	s.mentor.keep_previous=i==2
	s.mentor.enabled=true
	s.line.restore_progress()
	s.waves.clear()
	s.board(true)

func key(s,k):
	var n=slots.size() if s.screen=="load" else 3
	if k==KEY_ESCAPE:
		s.screen="home";s.cursor=0;message=""
	elif k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
		s.cursor=posmod(s.cursor+(-1 if k in [KEY_A,KEY_LEFT] else 1),n)
		message=""
	elif k in [KEY_ENTER,KEY_SPACE,KEY_E]:enter(s,s.cursor)
	elif k>=KEY_1 and k<KEY_1+n:enter(s,k-KEY_1)
	elif k==KEY_4 and s.screen=="home":enter(s,0)

func click(s,p):
	if s.screen=="load" and BACK.has_point(p):
		key(s,KEY_ESCAPE)
		return
	for i in (slots.size() if s.screen=="load" else 3):
		if rect(s.screen,i).has_point(p):
			s.cursor=i
			enter(s,i)
			return

func draw(s):
	var g=s.g
	var load_view=s.screen=="load"
	g.box(0,0,1280,720,"190f1fee",0)
	g.mascot.show(Vector2(640,151),108.,g.mascot.Pose.SIT,g.clock)
	g.t(0,202,1280,"加载存档" if load_view else "月港夜市",42,MILK)
	g.t(0,238,1280,"选择要继续经营的摊位" if load_view else "2186 年    ·    靠窗那口锅",19,GOLD)
	for i in (slots.size() if load_view else 3):
		var r=rect(s.screen,i)
		var x=r.position.x
		var w=r.size.x
		var active=s.cursor==i
		var text=INK if active else MILK
		var accent="a03921" if active else GOLD
		g.box(x,r.position.y,w,r.size.y,MILK if active else "422d3a",24)
		g.box(x+24,291,57,32,"bc4528" if active else "65414b",14)
		g.t(x+24,314,57,"0%d"%(i+1),18)
		if load_view:
			var info=slots[i]
			g.t(x,357,w,["师徒篇","夜市旧档","上一次师徒篇"][i],29,text)
			g.t(x,407,w,("第 %d 天    ·    %s"%( [info.day,s.line.money(info.cash)] )) if info.record else "—",21,accent)
			g.t(x,453,w,info.status,18,text)
		else:
			g.t(x,368,w,["师徒篇","加载存档","自由炒"][i],32,text)
			g.t(x,420,w,["跟陈师傅一起开摊","接着上次的进度经营","随心搭配，不限时间"][i],20,accent)
			g.t(x,470,w,["重新开始  ·  第 0 天","选择存档继续","炒饭  /  炒面"][i],17,text)
	if load_view:
		g.box(501,536,278,56,"176451",18)
		g.t(501,573,278,"Esc   返回主菜单",19,MILK)
	g.t(0,632 if load_view else 576,1280,message if message!="" else "点击选择     ·     A / D  切换     ·     空格确认",18,GOLD if message!="" else MINT)
