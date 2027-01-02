extends RefCounted

# A receipt is immutable after delivery. The animation only reads it.
const FIRST=.17
const STEP=.43
const FINISH=.47
var l
var rows=[]
var initial=0
var initial_pay=0
var elapsed=0.
var visible_count=0
var complete=true

func _init(line):l=line

func reset():
	rows=[]
	elapsed=0.
	visible_count=0
	complete=true

func breakdown(id,sale):
	reset()
	if sale.pct!=100:return
	var d=sale.dish
	if d.tags.is_empty():return
	initial=d.foundation
	var previous=initial
	var sample=l.g.chef.without_techniques(d)
	var prior=l.bill(id,sample)
	initial_pay=prior.pay
	# Reprice each cumulative score before posting anything, so grade jumps,
	# tip thresholds and the lucky double appear on the hit that earned them.
	for i in d.tags.size():
		var tag=d.tags[i]
		var value=initial+roundi(float(d.score-initial)*(i+1)/d.tags.size())
		sample.score=value
		sample.mult=l.g.chef.quality_multiplier(value)
		var now=sale if i==d.tags.size()-1 else l.bill(id,sample)
		var award=""
		if now.craft>prior.craft:award="升"+l.house.GRADES[l.house.grade(value)]
		elif now.won and not prior.won:award="挑战成功"
		elif now.tip>prior.tip:award="追加小费"
		if now.double_pay and not prior.double_pay:award+="  招财×2"
		rows.append({"tag":tag,"points":value-previous,"cash":now.pay-prior.pay,"award":award,"score":value,"pay":now.pay})
		previous=value
		prior=now
	complete=false

func at(i):
	return FIRST+i*minf(STEP,3./maxi(1,rows.size()))

func duration():
	return at(rows.size()-1)+FINISH if rows.size() else 0.

func active():
	return l.paid and l.g.phase=="plate" and not complete

func score():
	return initial if visible_count==0 else rows[visible_count-1].score

func money():
	return initial_pay if visible_count==0 else rows[visible_count-1].pay

func tick(dt):
	if not active():return
	elapsed+=dt
	var before=visible_count
	while visible_count<rows.size() and elapsed>=at(visible_count):visible_count+=1
	var g=l.g
	if elapsed>=duration():
		complete=true
		g.play_effect(g.audio.till)
	elif visible_count>before:
		var sound=g.audio.stamp
		sound.pitch_scale=minf(1.47,.88+.086*(visible_count-1))
		g.play_effect(sound)

func kick():
	if not visible_count:return 0.
	var age=elapsed-(duration() if complete else at(visible_count-1))
	return 1.-smoothstep(.02,.23,age)

func progress(tag):
	if tag in l.found:return "已掌握"
	if tag in l.studied_today:return "研习 %d/%d"%[l.practice[tag],l.needed(tag)]
	if l.last_bill.pct<100:return "需满配"
	return "研习需 %d 分"%l.goal_for(tag)

func draw(ui):
	if rows.is_empty():return
	var g=l.g
	var flash=kick()
	var x=967
	var w=298
	var pitch=mini(59,int(300./rows.size()))
	var y=264
	g.box(x,212,w,46,"291a29ed",14)
	g.t(x+3,242,130,"技法  %d / %d"%[visible_count,rows.size()],18,"ffda85")
	g.t(x+128,241,166,"起评 %d分  ¥%.2f"%[initial,initial_pay*.01],15)
	# A single new card punches in, settles and leaves the prior hits readable.
	for i in visible_count:
		var row=rows[i]
		var age=elapsed-at(i)
		var u=clampf(age/.145,0.,1.)
		var thump=1.-smoothstep(.03,.26,age)
		var size=1.+.065*sin(u*PI)
		var p=Vector2(x+w*.5,y+pitch*(i+.5))
		ui.draw_set_transform(p+Vector2(86.*pow(1.-u,3.),-4.*thump),-.025*thump,Vector2.ONE*size)
		var tall=pitch>=44
		var ink=Color("142d40") if row.award=="" else Color("6c321b")
		var tint=Color("7dffe1") if row.award=="" else Color("ffdc76")
		g.box(-149,-pitch*.5,298,pitch-4,"fbc672" if thump>.12 else "3c645e",12)
		g.box(-147,-pitch*.5+2,294,pitch-8,ink.lerp(Color("ae4c16"),roundf(thump*6.)/6.),10)
		var baseline=-2 if tall else 4
		var font_size=17 if pitch>=36 else 14
		g.t(-142,baseline,108,g.chef.BOOK[row.tag][0],font_size,"ffdd8b")
		g.t(-36,baseline,65,"+%d 分"%row.points if row.points else "封顶",font_size)
		g.t(26,baseline,117,"+¥%.2f"%(row.cash*.01),font_size+1,tint)
		if tall:
			g.t(-140,baseline+19,115,progress(row.tag),13,"b3e6e6")
			g.t(-20,baseline+19,159,row.award,13,"ffeb9d")
		ui.draw_set_transform(Vector2.ZERO)
		if age<.33:
			var center=p-Vector2(87,0)
			ui.draw_arc(center,26.+age*130.,0.,TAU,40,Color(tint,thump*.8),3.,true)
			for j in 7:
				var dir=Vector2.LEFT.rotated((j-3)*.41)
				var origin=p-Vector2(127,0)
				var tail=origin+dir*(24.+age*105.)
				ui.draw_line(tail,tail+dir*(.32-age)*64.,Color(tint,thump),2.,true)
				if thump>0.:l.house.star(ui,tail,5.*thump,tint)
	var footer=y+pitch*visible_count
	if complete:
		g.box(x,footer,w,43,"802d18" if flash>.15 else "106050",13)
		g.t(x,footer+29,w,"技法合计  +%d 分   +¥%.2f"%[score()-initial,(money()-initial_pay)*.01],19+roundi(flash*2.),"fff2b6")
	else:
		g.box(x,footer,w,42,"291a29ed",12)
		g.t(x,footer+28,w,"当前  %d 分    ¥%.2f"%[score(),money()*.01],18+roundi(flash*2.),"ffe1a2")
