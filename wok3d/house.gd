extends RefCounted
# The kitchen quotes dishes continuously. Only an accepted delivery can
# consume a once-per-service gift. Keep that date alongside the till.
const GRADES=["","招牌","绝品","宗师"]
const SCORE=[0,80,92,97]
const PRIZE=[0,300,700,1300]
const TINT=["ffffff","ffce65","6bffed","fface5"]
const GIFTS=["迎客铃","招财金牌","月港星冠"]
const PRICE=[6600,18800,38800]
enum { BELL, MEDAL, CROWN }
const PRAISE={
	6:"比满分还开心！",8:"花店的姐妹都得来尝尝！",11:"明天给你留个头版！",
	17:"这道菜，我给满堂彩！",30:"这锅值得专程来一趟！",31:"好手艺！我还要看一锅！",
	32:"这口面，值得飞越银河！",33:"味觉模块，满载！"
}
var l
var g
var best=0
func _init(line):
	l=line
	g=l.g

func owned():
	return l.s.book.get_value("house","gifts",[]) if l.career.managed else []

func purchase(i):
	if not l.closed or not l.career.managed or l.insolvent() or i<0 or i>=PRICE.size():return false
	var gifts=owned().duplicate()
	if i in gifts:return false
	if l.wallet()<PRICE[i]:
		l.notice="还差 "+l.money(PRICE[i]-l.wallet())
		return false
	var book=l.s.book
	var old=book.get_value("v2","spent",0)
	gifts.append(i)
	book.set_value("house","gifts",gifts)
	book.set_value("v2","spent",old+PRICE[i])
	if not l.s.save():
		gifts.erase(i)
		book.set_value("house","gifts",gifts)
		book.set_value("v2","spent",old)
		l.notice="保存失败，本次未扣款"
		return false
	l.notice=GIFTS[i]+"已戴好，明天一起开工！"
	return true

func grade(score):
	for i in [3,2,1]:
		if score>=SCORE[i]:return i
	return 0

func quote(quality):
	var rank=grade(quality)
	if rank==0:return ""
	return GRADES[rank]+"奖 +¥%d"%(PRIZE[rank]/100)

func ready(key):
	return l.s.book.get_value("house",key,0)!=l.day

func settle(a,b):
	if not b.craft:return
	best=maxi(best,b.dish.score)
	var gifts=owned()
	var notes=PackedStringArray()
	if b.double_pay:
		l.s.book.set_value("house","double_day",l.day)
	if BELL in gifts and not l.finishing:
		var helped=false
		for other in l.guests:
			if other.token==a.token or other.time<other.walk+.26 or other.left>=other.max:continue
			other.left=minf(other.max,other.left+8.)
			helped=true
		if helped:notes.append("耐心 +8秒")
	if CROWN in gifts and b.dish.score>=SCORE[2]:
		b["fireworks"]=true
		if ready("show_day") and not l.finishing:
			l.s.book.set_value("house","show_day",l.day)
			l.remaining+=12.
			notes.append("营业 +12秒")
	b["effects"]="  ".join(notes)

func cheer(r,b):
	if not b.craft:return
	r.start=g.clock
	r.mood=1
	r.text=PRAISE.get(r.art,["太香了，给我再来一份！","这一口，我能记一辈子！","开到几点？我要带朋友来！"][(l.served+r.art)%3])
	if l.show_hits.rows.is_empty():g.play_effect(g.audio.perfect)

func star(ui,p,r,c):
	if r<.8:return
	var points=PackedVector2Array()
	for i in 8:points.append(p+Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2==0 else .27))
	ui.draw_colored_polygon(points,c)

func burst(ui,p,u,color,n=18):
	if u<0. or u>=1.:return
	var c=Color(color,1.-u*u)
	for i in n:
		var dir=Vector2.UP.rotated(i*TAU/n+.13)
		var v=dir*(98. if i%2 else 68.)*(1.-pow(1.-u,3.))+Vector2.DOWN*u*u*34.
		ui.draw_line(p+v*.8,p+v,c,2.,true)
		star(ui,p+v,3.8-2.*u,c)

func sparks(ui,b,t):
	if b.get("fireworks",false):
		for i in 5:
			burst(ui,Vector2(212+206*i,94+50*(i%2)),(t-i*.21)/1.3,Color(TINT[1+i%3]))
	# A short shower of coins curves toward the till, even on a quick restart.
	for i in 8:
		var u=(t-.07*i)/.84
		if u<=0. or u>=1.:continue
		var p=Vector2(306+9*i,452).lerp(Vector2(92,144),u)+Vector2(74.*sin(i*4.),-89.)*sin(PI*u)
		var r=7.+2.*sin(PI*u)
		ui.draw_circle(p,r+1.,Color("bb5b1c"))
		ui.draw_circle(p,r,Color("ffdf69"))
		ui.draw_circle(p,r*.45,Color("dc830e"))
		star(ui,p-Vector2(3,4),4.,Color("fffdd6"))

func reveal(ui,backdrop):
	var b=l.last_bill
	var r=l.reaction
	if not b.get("craft",0) or not r.has("start"):return false
	var t=g.clock-r.start
	var tally=l.show_hits.active()
	var final_time=t-l.show_hits.duration()
	if final_time>=0. and final_time<2.2:sparks(ui,b,final_time)
	if not l.paid or g.phase!="plate":return false
	var rank=grade(b.dish.score)
	var c=Color("f6c686") if tally else Color(TINT[rank])
	var x=16.-300.*pow(1.-clampf(t/.23,0.,1.),3.)
	var p=Vector2(x+134,335)
	g.box(x,212,268,394,c,25)
	g.box(x+2,214,264,390,"0b2132fa",23)
	ui.draw_circle(p,103.,Color(c,.13))
	ui.draw_arc(p,96,0,TAU,72,Color(c,.7),2.,true)
	for i in 24:
		var dir=Vector2.UP.rotated(i*TAU/24.+t*.17)
		ui.draw_line(p+dir*58.,p+dir*92.,Color(c,.13),6.)
	for i in 11:
		var at=p+Vector2.UP.rotated(i*TAU/11.+.2)*110.
		star(ui,at,5.+2.*sin(t*5.+i),c)
	var bounce=sin(t*16.)*exp(-4.*t)+l.show_hits.kick()*.25
	backdrop.portrait(ui,r.art,p+Vector2(0,83),178+24*bounce,.09*bounce,true)
	g.box(x+15,411,238,47,c,14)
	var header="技法  ·  %d 分"%l.show_hits.score() if tally else "%s  ·  %d 分"%[GRADES[rank],b.dish.score]
	g.t(x+15,444,238,header,25+roundi(3*l.show_hits.kick()),"14202b")
	g.t(x+4,485,260,r.text,17)
	if tally:
		g.t(x,527,268,"当前  ¥%.2f"%(l.show_hits.money()*.01),27,c)
		for i in l.show_hits.rows.size():
			var n=l.show_hits.rows.size()
			var pos=Vector2(x+134+(i-(n-1)*.5)*minf(27.,218./n),564.)
			star(ui,pos,10. if i<l.show_hits.visible_count else 6.,c if i<l.show_hits.visible_count else Color("617781"))
		return true
	g.t(x,527,268,"实收  ¥%.2f"%(b.pay*.01),28,c)
	var extra="手艺奖 +¥%d"%(b.craft/100)
	if b.double_pay:extra+="    招财翻倍"
	g.t(x,556,268,extra,17,"ffda89")
	var goal="宗师手艺，满堂喝彩！" if rank==3 else "再提 %d 分 · %s奖 ¥%d"%[SCORE[rank+1]-b.dish.score,GRADES[rank+1],PRIZE[rank+1]/100]
	g.t(x,584,268,b.effects if b.effects!="" and final_time<2.6 else goal,16,"81f1db")
	return true

# Use the vacant front board only while it is genuinely empty. The player
# can still move any staple there, including an egg from the back row.
func awards(ui):
	if g.burners.arranged or g.counter.moving or g.close_cam>.035 or g.grip_test>.01:return
	var order=g.counter.saved()
	for j in [8,9,10,11,13]:
		if j<order.size() and l.career.usable(order[j]):return
	var y=470.
	g.box(730,y-30,492,57,"321c18ec",19)
	g.t(734,y-5,84,"满配奖",16,"ffd995")
	g.t(734,y+15,84,"今日 %d"%best if best else "品质",13,"ffdbac")
	for i in range(1,4):
		var x=816.+(i-1)*133.
		var p=Vector2(x+26.,y-1)
		var tint=Color(TINT[i])
		var lit=best>=SCORE[i]
		ui.draw_line(Vector2(x,y-18),Vector2(x,y+16),Color("fabe785d"),1.)
		ui.draw_circle(p,16.,tint if lit else Color(tint,.16))
		ui.draw_arc(p,16.,0.,TAU,32,tint,1.5,true)
		var points=PackedVector2Array()
		for j in 10:points.append(p+Vector2.UP.rotated(j*TAU/10.)*(11. if j%2==0 else 5.5))
		ui.draw_colored_polygon(points,Color("572709") if lit else tint)
		if lit:star(ui,p+Vector2(11,-11),5.+sin(g.clock*4.),Color("fffbe1"))
		g.t(x+42,y-4,83,"%s %d"%[GRADES[i],SCORE[i]],15,tint)
		g.t(x+42,y+16,83,"+¥%d"%(PRIZE[i]/100),17)
