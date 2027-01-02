extends "res://title/menu_art.gd"
const BACK=Rect2(514,572,252,44)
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
	info.cash=cash-int(data.get_value("v2","spent",0))-int(data.get_value("lease","paid",0))
	info.status="已倒闭" if data.get_value("lease","short",0)>0 else ("继续收摊" if info.closed else "直接开摊")
	return info

func refresh(s):
	slots=[read_slot(s.mentor.SPECIAL_SAVE),read_slot(s.SAVE)]
	var previous=read_slot(s.mentor.PREVIOUS_SAVE)
	if previous.record:slots.append(previous)
	message=""

func enter(s,i):
	hover=""
	sound(s,1)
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

const REPLAY=Rect2(36,631,58,58)
const AUDIO=Rect2(102,631,58,58)
const CAT=Rect2(1052,553,182,167)
const INTRO=preload("res://title/prologue.gd")
var film=INTRO.new()
var elapsed=0.
var arrived=2.
var wave_end=0.
var focus=[1.,0.,0.]
var hover=""
var ping

func begin(s):
	film.start(s)
	hover=""
	arrived=0.

func ready_menu(s):
	if film.playing():film.finish(s)
	s.g.keys.clear()
	hover=""
	arrived=2.
	wave_end=0.
	for i in 3:focus[i]=float(i==s.cursor)

func tick(s,dt):
	if film.playing():
		film.advance(s,dt)
		if not film.playing():
			arrived=0.
			wave_end=1.7
			elapsed=0.
		return
	elapsed+=dt
	arrived+=dt
	for i in 3:
		focus[i]=lerpf(focus[i],float(i==s.cursor),1.-exp(-dt*20.))

func sound(s,n):
	if DisplayServer.get_name()=="headless" or s.g.muted:return
	if not ping:
		ping=AudioStreamPlayer.new()
		s.g.add_child(ping)
	ping.stream=s.g.audio.land.stream if n==0 else s.g.audio.serve.stream
	ping.volume_db=-23. if n==0 else -17.
	ping.pitch_scale=1.74 if n==0 else (1.46 if n==2 else 1.13)
	ping.play()

func rect(screen,i):
	if screen=="load":return Rect2(352,(250 if slots.size()==2 else 204)+i*112,576,94)
	var u=smoothstep(.22+i*.07,.58+i*.07,arrived)
	return Rect2(53-410.*(1.-u),292+i*97,326,79)

func select(s,i):
	if s.cursor!=i:
		s.cursor=i
		message=""
		sound(s,0)

func motion(s,p):
	if film.playing():return
	hover=""
	if s.screen=="home":
		if REPLAY.has_point(p):hover="重播开场"
		elif AUDIO.has_point(p):hover="开启声音" if s.g.muted else "静音"
		elif CAT.has_point(p):hover="cat"
	elif BACK.has_point(p):hover="back"
	for i in (slots.size() if s.screen=="load" else 3):
		if rect(s.screen,i).has_point(p):select(s,i)

func toggle_audio(s):
	s.g.muted=not s.g.muted
	AudioServer.set_bus_mute(0,s.g.muted)
	if hover!="":hover="开启声音" if s.g.muted else "静音"

func key(s,k):
	if k==KEY_M:
		toggle_audio(s)
		return
	if film.playing():
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE,KEY_E]:
			ready_menu(s)
			return
		if k<KEY_1 or k>KEY_4:return
		ready_menu(s)
	var n=slots.size() if s.screen=="load" else 3
	hover=""
	if k==KEY_ESCAPE:
		s.cursor=1 if s.screen=="load" else 0
		s.screen="home"
		message=""
	elif k in [KEY_A,KEY_LEFT,KEY_UP,KEY_W,KEY_D,KEY_RIGHT,KEY_DOWN,KEY_S]:
		var back=k in [KEY_A,KEY_LEFT,KEY_UP,KEY_W]
		select(s,posmod(s.cursor+(-1 if back else 1),n))
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:enter(s,s.cursor)
	elif k>=KEY_1 and k<KEY_1+n:enter(s,k-KEY_1)
	elif k==KEY_4 and s.screen=="home":enter(s,0)
	elif k==KEY_R and s.screen=="home":begin(s)

func click(s,p):
	if film.playing():
		ready_menu(s)
		return
	if s.screen=="load" and BACK.has_point(p):
		key(s,KEY_ESCAPE)
		return
	if s.screen=="home":
		if REPLAY.has_point(p):
			begin(s)
			return
		if AUDIO.has_point(p):
			toggle_audio(s)
			return
		if CAT.has_point(p):
			wave_end=elapsed+1.5
			sound(s,2)
			return
	for i in (slots.size() if s.screen=="load" else 3):
		if rect(s.screen,i).has_point(p):
			s.cursor=i
			enter(s,i)
			return

func draw(s):
	if not ui:bind(s.g)
	if film.playing():
		film.draw(self,s)
		return
	if s.screen=="load":
		draw_slots(s)
		return
	ui.draw_texture_rect(SUPPER,SCREEN,false)
	scene_lights(elapsed)
	ui.draw_texture_rect(veil,Rect2(0,0,541,720),false,Color("05132878"))
	draw_title()
	for i in 3:draw_entry(s,i)
	draw_controls(s)
	var up=elapsed<wave_end
	var pose=s.g.mascot.Pose.WAVE if up else s.g.mascot.Pose.PEEK
	var foot=Vector2(1143,713.+161.*(1.-smoothstep(.15,.81,arrived)))
	s.g.mascot.show(foot,139.,pose,elapsed)
	if up:
		for i in 3:
			var v=fposmod((wave_end-elapsed)*.93+i*.38,1.)
			star(Vector2(1070.+39.*i,480.+73.*v),8.*sin(v*PI),Color(1.,.89,.52,.91*sin(v*PI)))

	# Match the night blue at the end of the prologue. A skip still opens instantly.
	if arrived<.36:
		ui.draw_rect(SCREEN,Color(Color("03111e"),1.-smoothstep(0.,.36,arrived)))

func draw_title():
	var u=smoothstep(0.,.48,arrived)
	var dest=Rect2(21.,67.-23.*(1.-u),416.,166.)
	ui.draw_texture_rect(MARK,dest,false,Color(1.,1.,1.,u))
	for p in [Vector2(123,86),Vector2(416,194)]:
		var flash=pow(maxf(0.,cos(elapsed*2.21+p.x)),10.)
		halo(p,28.,Color(1.,.7,.22,flash*.6*u))
		star(p,11.*flash,Color(1.,1.,.8,flash*u))
	var alpha=smoothstep(.14,.54,arrived)
	ornament(Vector2(221,249),149.,87.,Color(GOLD,alpha*.8))
	label("靠 窗 那 口 锅",0,256,442,21,Color(MILK,alpha))

func draw_entry(s,i):
	var k=focus[i]
	var r=rect("home",i)
	if r.end.x<0.:return
	var x=r.position.x
	var y=r.position.y
	var center=r.get_center()
	# Brass edge and lacquer inset with clipped corners.
	var plate=r.grow(1.5*k)
	var border=Color("c59458").lerp(Color("fff1af"),k)
	var face=Color("102d42ed").lerp(Color("b82b16"),k)
	var edge=Color("416275").lerp(Color("f98e2c"),k)
	badge(Rect2(plate.position+Vector2(0,5),plate.size),Color("191425ab"),Color("180e19bb"),13,2)
	badge(plate,face,border,13,2)
	badge(plate.grow(-5.),Color.TRANSPARENT,edge,9)
	if k>.05:
		ui.draw_texture_rect(shade,Rect2(x+9,y+37,r.size.x-18,36),false,Color(1.,.48,.04,.45*k))
		halo(Vector2(x+48,center.y),53.,Color(1.,.76,.31,.45*k))
		var p=Vector2(x-13.+3.*sin(elapsed*4.),center.y)
		star(p,8.5*k,Color(GOLD,k))
		halo(p,15.,Color(1.,.68,.15,.48*k))
	var name_tag=["师徒篇","加载存档","自由炒"][i]
	var line=["从第一夜重新开始","继续上次的进度","随心搭配，不限时"][i]
	var ink=Color("fff3d6")
	var notice=Color("a7d0cf").lerp(Color("ffe6a7"),k)
	icon(i,Vector2(x+48,center.y-3.*k-1.6*sin(elapsed*3.)*k),62.+10.*k)
	label(name_tag,x+95,y+37,186,26,ink,HORIZONTAL_ALIGNMENT_LEFT)
	label(line,x+96,y+61,202,16,notice,HORIZONTAL_ALIGNMENT_LEFT)
	var key=Rect2(x+269,y+25,35,29)
	badge(key,Color("0b203783").lerp(Color("822314"),k),border,7)
	label("0%d"%(i+1),key.position.x,y+46,35,16,Color(GOLD).lerp(MILK,k))

func draw_controls(s):
	if arrived<.48:return
	for target in [REPLAY,AUDIO]:
		var p=target.get_center()
		var selected=(hover=="重播开场" if target==REPLAY else hover in ["开启声音","静音"])
		var color=MILK if selected else Color("ffe2ab")
		ui.draw_circle(p,24.,Color("b45025") if selected else Color("102639ed"),true,-1,true)
		ui.draw_arc(p,23.,0,TAU,42,color,1.5,true)
		if target==REPLAY:
			ui.draw_arc(p,10.5,-1.52,3.97,32,color,2.6,true)
			ui.draw_colored_polygon(PackedVector2Array([p+Vector2(1,-16),p+Vector2(-6,-11),p+Vector2(1,-6)]),color)
			ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-3,-5),p+Vector2(5,0),p+Vector2(-3,5)]),color)
		else:
			ui.draw_rect(Rect2(p+Vector2(-12,-4),Vector2(6,8)),color)
			ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-4),p+Vector2(0,-10),p+Vector2(0,10),p+Vector2(-7,4)]),color)
			if s.g.muted:
				for d in [-1,1]:
					ui.draw_line(p+Vector2(4,-4*d),p+Vector2(12,4*d),color,2.2,true)
			else:
				for j in [6.,11.]:ui.draw_arc(p,j,-.78,.78,18,color,2.,true)
	var hint="↑ ↓  选择     空格  确认" if hover in ["","cat"] else hover+("   R" if hover=="重播开场" else "   M")
	label(hint,167,667,229,17,Color("ffebc9"),HORIZONTAL_ALIGNMENT_LEFT)

func draw_slots(s):
	port(elapsed)
	ui.draw_rect(SCREEN,Color("03101eb8"))
	badge(Rect2(312,81,656,552),Color("0b2135f2"),Color("e1af6e"),23,2)
	badge(Rect2(320,89,640,536),Color.TRANSPARENT,Color("345262"),17)
	ornament(Vector2(640,150),211.,112.,GOLD)
	label("加载存档",0,162,1280,37,MILK)
	for i in slots.size():
		var r=rect("load",i)
		var c=r.get_center()
		var info=slots[i]
		var on=s.cursor==i
		var ink=Color("412431") if on else MILK
		var detail=Color("963c24") if on else Color("aed2d2")
		badge(r,MILK if on else Color("1a374a"),GOLD if on else Color("46626a"),12,2)
		icon([1,0,2][i],Vector2(403,c.y),64 if on else 55)
		label(["师徒篇","夜市旧档","上一次师徒篇"][i],464,c.y-3,237,24,ink,HORIZONTAL_ALIGNMENT_LEFT)
		label(info.status,465,c.y+25,206,17,detail,HORIZONTAL_ALIGNMENT_LEFT)
		if info.record:
			label("第 %d 天"%info.day,689,c.y-4,202,23,ink,HORIZONTAL_ALIGNMENT_RIGHT)
			label(s.line.money(info.cash),689,c.y+25,202,18,detail,HORIZONTAL_ALIGNMENT_RIGHT)
		else:label("—",798,c.y+7,90,20,detail,HORIZONTAL_ALIGNMENT_RIGHT)
	if message!="":label(message,0,553,1280,17,GOLD)
	elif not slots.any(func(slot):return slot.exists):
		label("首次开摊，请从「师徒篇」开始",0,520,1280,19,GOLD)
	badge(BACK,Color("b64523") if hover=="back" else Color("1b4555"),GOLD,10)
	label("Esc   返回主菜单",BACK.position.x,BACK.position.y+31,BACK.size.x,19,MILK)
	s.g.mascot.show(Vector2(1039,666),164.,s.g.mascot.Pose.SIT,elapsed,true)
