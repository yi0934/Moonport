extends "res://title/panels.gd"

# Shots are indexed by the original script's dialogue beats. Keeping the
# speakers and timing in master_story preserves every order-specific reply.
const PAGES={
	"opening":[[TRAIN,TRACK,SHOP],[LID,TRAIN,INVITE],[TOSS,RICE,NOODLE],[TOSS,NOODLE,RICE],[TOSS,TRAIN,RICE],[LAUGH,TOSS,LID],[LAUGH,TRAIN,TOSS]],
	"first":[[COIN,SHOP,RICE],[COIN,LID,CHEER],[CHEER,COIN,RICE],[PAW,COIN,CAT],[PAW,CHEER,SHOP]],
	"book":[[JOURNAL,SHOP,TRACK],[BOOK,JOURNAL,CAT],[BOOK,JOURNAL,CHEER]],
	"return":[[REVISIT,SHOP,COIN],[REVISIT,RICE,CAT],[CHEER,REVISIT,SHOP]],
	"pair":[[PAIR,NOODLE,SHOP],[PAIR,NOODLE,TRACK],[CHEER,PAIR,NOODLE]],
	"plates":[[PAIR,NOODLE,SHOP],[PAIR,NOODLE,TRACK]],
	"promise":[[COLD,SHOP,TRACK],[PLEDGE,COLD,CAT],[PLEDGE,JUDGE,TRACK]],
	"dinner":[[PLEDGE,COLD,SHOP],[PLEDGE,INVITE,RICE]],
	"judge":[[JUDGE,SHOP,TOSS],[JUDGE,INVITE,NOODLE],[JUDGE,RICE,SHOP]],
	"medal":[[TASTE,JUDGE,RICE],[TASTE,PLEDGE,JOURNAL],[TASTE,CHEER,RICE]],
	"table":[[REVISIT,SHOP,COLD],[DINNER,PLEDGE,CAT],[DINNER,COLD,PAW],[DINNER,PAW,SHOP]],
	"signal":[[SIGNAL,SKY,SHOP],[SIGNAL,SKY,JOURNAL]],
	"four":[[PLEDGE,SHOP,TOSS]], "early":[[INVITE,SHOP,CAT]], "help":[[CHEER,TOSS,NOODLE]],
	"retry":[[REVISIT,RICE,CHEER]]
}
const GOLD="ffce75"
const CREAM="fff2d7"
const DARK="101c2b"
const MINT="80eed4"
const LIVE=Rect2(20,75,896,504)

static func header(g,day,title):
	g.box(0,0,1280,720,DARK,0)
	g.box(19,14,119,43,"ac3721",5)
	g.t(19,44,119,"第 %d 夜"%day,22)
	g.t(151,45,185,title,26,GOLD)
	var ui=g.get_node("HUD/Panel")
	ui.draw_line(Vector2(363,35),Vector2(831,35),Color("b38450"),1.5,true)
	for x in [352,842]:
		var p=Vector2(x,35)
		ui.draw_colored_polygon([p+Vector2.LEFT*6,p+Vector2.UP*6,p+Vector2.RIGHT*6,p+Vector2.DOWN*6],SUN)

static func pick(k):
	if k.action in k.ADD:return 2
	if k.action=="chain" or k.action=="lift":return 1
	if k.action in ["serve","rest","low"] or k.pans[k.last].job.is_empty():return 3
	return 0

static func inset(ui,k,prep):
	var y=455 if prep else 433
	var n=518-y
	var width=72 if prep else 87
	var portrait=Rect2(13,y,width,n)
	art(ui,SHOP,portrait,Vector2.ZERO,1.25,Vector2(.15,.44),0.)
	var i=pick(k)
	pose(ui,i,Rect2(portrait.get_center().x-n*.5,y,n,n))
	ui.draw_rect(Rect2(width+13,y,2,n),SUN)
	return Rect2(15+width,y,188-width,n)

static func kitchen(m,k,ui):
	var g=m.g
	ui.draw_texture_rect(m.stage.view.get_texture(),LIVE,false)
	m.stage.overlay(ui,k,LIVE)
	ui.draw_rect(LIVE,PAPER,false,3.)
	# A separate inked portrait panel leaves the ingredients and four hobs clear.
	var panel=Rect2(930,75,330,504)
	art(ui,SHOP,panel,Vector2.ZERO,1.13,Vector2(.16,.4))
	ui.draw_rect(panel.grow(-2),Color("0c172a77"))
	var i=pick(k)
	var y=132.
	var t=clampf(k.age/maxf(.01,k.span),0.,1.)
	if i==1:y-=6.*sin(PI*t)
	if i==0:y+=4.*sin(k.time*9.)
	if i==2:y+=7.*sin(PI*t)
	pose(ui,i,Rect2(931,y,328,328))
	g.box(931,451,328,126,DARK,0)
	g.box(931,451,328,3,GOLD,0)
	ui.draw_rect(panel,PAPER,false,3.)
	var pan=k.pans[k.last]
	var action=k.describe()
	if k.action=="chain":
		g.t(934,495,322,"金心连颠   × %d"%k.total_gold,23,GOLD)
		g.box(970,515,250,10,"613638",5)
		g.box(1073,512,45,16,"35bd94",6)
		g.box(1088,512,12,16,"ffcb62",4)
		g.box(964+minf(1.,k.hold/.68)*250.,509,12,22,CREAM,5)
		g.t(934,560,322,"空格  ·  按住蓄力" if k.hold>.01 else "松开  ·  接住落锅",18,MINT)
	else:
		g.t(934,502,322,"陈伯  /  %d 号灶"%(k.last+1),24,GOLD)
		g.t(934,550,322,action if not pan.job.is_empty() else "等下一张单",21,MINT)

static func observe(m,ui):
	var g=m.g
	var k=m.ai
	header(g,m.day,"陈伯掌勺")
	g.t(864,42,170,"%d:%02d"%[floori(m.l.remaining/60.),int(m.l.remaining)%60],23,MINT)
	g.t(1040,42,215,"Y    返回我的灶台",20)
	kitchen(m,k,ui)
	var pan=k.pans[k.last]
	if pan.job.is_empty():
		g.t(20,653,1240,"陈伯正在等下一张单",24,GOLD)
		return
	g.t(20,631,1240,"%s    /    %s    ·    %s"%[pan.job.who,pan.job.title,m.Recipe.Season.TYPES[pan.style][0]],25)
	g.t(20,679,1240,"火力 %d 档    %d°C     ·     熟度 %d%%     ·     完美颠锅 %d 次"%[pan.flame+1,pan.heat,pan.p,pan.gold],20,MINT)

static func print_order(m):
	var g=m.g
	var x=934
	g.box(x,77,326,497,CREAM,3)
	for j in 16:
		for y in [77,575]:g.get_node("HUD/Panel").draw_circle(Vector2(x+13+j*20.,y),5.,INK)
	g.t(x,142,326,"月 港 夜 市",27,DARK)
	g.t(x,181,326,"近地轨道   /   未登记泊位",18,"8d402e")
	g.box(x+21,210,284,2,"b3825a",0)
	g.t(x,290,326,"蛋炒饭   ×   2",35,DARK)
	g.t(x,359,326,"请由同一个人制作。",21,DARK)
	g.t(x,405,326,"两份，请做得不一样。",22,"a43220")
	g.box(x+21,464,284,2,"b3825a",0)
	g.t(x,522,326,"旧摊号  02186   ·   离线收件",18,"855743")

static func speech(m,ui,y,who,words):
	var g=m.g
	g.box(19,y,1242,85,CREAM,18)
	var x=238 if who!="我" else 725
	ui.draw_colored_polygon([Vector2(x,y+1),Vector2(x+35,y+1),Vector2(x+6,y-18)],PAPER)
	g.box(37,y+16,165,53,"a13724",11)
	g.t(37,y+51,165,who,22)
	var size=27
	while size>17 and g.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>1006:size-=1
	ui.draw_string(g.font,Vector2(230,y+42+size*.36),words,HORIZONTAL_ALIGNMENT_LEFT,1014,size,INK)

static func page(m,ui):
	var g=m.g
	var t=m.elapsed
	var key=m.movie
	var opts=m.options()
	var cue=0
	for j in m.lines.size():
		if t>=m.lines[j][0]:cue=j
	var line=m.lines[cue]
	var age=t-line[0]
	var shots=PAGES[key][cue]
	if key=="retry" and m.day==3:shots=[JUDGE,RICE,SHOP]
	if key=="table" and not m.l.served and cue>0:shots=[PLEDGE,SHOP,CAT]
	header(g,m.day,m.TITLES[m.day])
	if key=="opening":
		g.t(872,43,192,"Tab  恢复原速" if m.slow else "Tab  慢动作",17,MINT)
	if opts.is_empty():
		g.t(1074,43,184,"空格  跳过",18)
		ui.draw_rect(Rect2(0,715,1280*clampf(t/m.duration,0.,1.),5.),SUN)
	else:
		g.t(946,43,312,"点击或按数字键选择",18,MINT)
	var h=504. if opts.is_empty() else 430.
	if key=="opening" and t>=5.1 and t<12.3:
		kitchen(m,m.play,ui)
	else:
		var zoom=1.+.035*smoothstep(.0,3.5,age)
		var focus=Vector2(.5,.47)
		if key in ["pair","plates"] and cue<2:
			zoom+=.32
			focus.x=.08 if not cue else .92
		if key=="judge" and cue==1:
			zoom+=.45
			focus.x=.99
		if key=="opening" and cue==5:
			zoom+=.22
			focus.x=.99
		var tilt=0. if key=="signal" else 33.
		art(ui,shots[0],Rect2(20,75,896,h),Vector2(0,tilt),zoom,focus)
		if key=="signal":print_order(m)
		else:
			var a=(h-14.)*.5
			art(ui,shots[1],Rect2(930.-tilt*.49,75,330.+tilt*.49,a),Vector2(.49*tilt,0.),1.03)
			art(ui,shots[2],Rect2(930.-tilt,75+a+14.,330.+tilt,a),Vector2(.49*tilt,0.))
		if key=="medal":
			g.box(920,518,336,54,"8f2819",5)
			g.t(920,553,336,"金筷  ·  嫩蛋炒饭   +12 元",20,GOLD)
		if key=="opening" and cue==1:
			g.box(926,518,328,54,DARK,4)
			g.t(926,553,328,"陈永和   /   爷爷的大徒弟",19,GOLD)
		if key=="opening" and cue==6 and m.play.finished.size()==4:
			g.box(920,516,336,55,DARK,4)
			var scores=m.play.finished.map(func(item):return str(item.score))
			g.t(920,552,336,"四锅齐出    "+" · ".join(scores),18,GOLD)
		if key=="plates":
			for i in 2:
				var y=257+259*i
				g.box(928,y,327,50,DARK,4)
				g.t(928,y+33,327,("小桃  ·  清鲜" if not i else "报亭爷爷  ·  家常")+"    /    "+m.plates[i+1].owner+"掌勺",18,GOLD)
	if line[1]!="":speech(m,ui,75+h+26,line[1],line[2])
	elif key=="opening":
		g.t(20,661,1240,"陈四锅   /   三连颠",27,GOLD)
	for i in opts.size():
		var r=m.option_rect(i,opts.size())
		g.box(r.position.x,r.position.y,r.size.x,r.size.y,"10665d" if not i else "273f52",13)
		g.t(r.position.x,669,r.size.x,"%d    %s"%[i+1,opts[i]],20)
