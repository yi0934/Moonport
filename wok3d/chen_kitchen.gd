extends RefCounted
# Fixed steps keep all catch and seasoning contacts independent of rendering fps.
const Recipe=preload("res://chen_recipe.gd")
const ADD=["oil","egg","side","main","onion","salt","soy"]
const Beat=preload("res://wok_beat.gd")
var pans=[]
var time=0.
var focus=-1
var last=1
var action="rest"
var span=0.
var age=0.
var turns=0
var total_gold=0
var catches=0
var events=[]
var demo=""
var carry=0.
var cuts=[]
var index=0
var finished=[]
var visited=0
var hold=0.
var action_time=0.
static func pan(i):
	return {"slot":i,"job":{},"heat":165.,"flame":0,"p":0.,"wet":60.,"char":0.,"contact":0.,"salt":-1.,"soy":-1.,"soy_t":0.,"hits":0,"gold":0,"qi":0.,"load":0.,"mix":0.,"turn":-1.,"power":0.,"golden":false,"cool":0.,"jolt":-5.,"noodle":false,"side":-1,"egg":true,"score":0,"style":0,"ready":false,"spent":0.}
func _init():
	for i in 4:pans.append(pan(i))
func start(i,ticket,progress=0.):
	# A guest can arrive while the previous serving motion is settling. Do not
	# let the tail of that action serve the replacement order on the next tick.
	if focus==i and pans[i].job.is_empty():
		focus=-1
		action="rest"
		age=span
	var b=pan(i)
	b.job=ticket.duplicate(true)
	b.job.sides=preload("res://dish_visuals.gd").sides(ticket)
	b.noodle=ticket.noodle
	b.side=b.job.sides.front() if not b.job.sides.is_empty() else -1
	b.job.side=b.side
	b.soy_age=0.
	b.egg=ticket.egg
	b.style=ticket.style
	b.doses=[0.,0.]
	b.flame=2
	b.p=progress
	b.heat=194. if progress>0. else 133.
	b.wet=64.-progress*.28
	b.plan=Recipe.plan(b.job)
	b.next=0;b.lifts=0;b.item=-1
	b.added={};b.slide=false;b.fry=false
	b.main=progress>0.
	b.load=1. if b.main else 0.
	if b.main:
		for item in b.plan:
			if item.at>progress:break
			b.added[item.slot]=maxf(item.at,0.)
			b.next+=1
	pans[i]=b
func display(which):
	demo=which
	# Rehearsal starts mid-service. Only the public shift posts money.
	for i in 4:
		start(i,{"noodle":i==1,"side":[-1,3,0,-1][i],"egg":true,"onion":true,"style":0},[62.,54.,25.,57.][i])
		var pan0=pans[i]
		pan0.flame=1
		# Carry earlier contacts from the pre-order mise en place.
		pan0.salt=minf(31.,pan0.p-1.)
		pan0.soy=52. if i!=2 else -1.
		pan0.doses=[.45,.55 if i!=2 else 0.]
		pan0.soy_age=2. if pan0.soy>=0. else 0.
		pan0.added[2]=pan0.p # mid-service shot, scallions already in the pan
		pan0.hits=5
		pan0.qi=34.
	cuts=[[0.,2,"stir",1.5],[1.5,3,"low",1.32],[2.82,1,"lift",2.15],[4.97,0,"chain",3.92],[8.89,0,"serve",1.56],[10.45,2,"soy",1.52],[11.97,3,"stir",1.75],[13.72,1,"serve",1.46],[15.18,2,"serve",1.4],[16.58,3,"serve",1.52],[18.1,1,"rest",4.]]
func choose():
	var best=-INF
	var picked=-1
	var how=""
	var seconds=0.
	for i in 4:
		var b=pans[i]
		if b.job.is_empty():continue
		var urgency=minf(b.contact,7.)*.66+b.char*.15
		var act="stir"
		var duration=1.08
		var priority=0.
		var next=b.plan[b.next] if b.next<b.plan.size() else null
		var lifts=2 if b.style==9 or b.job.get("id")==4 else 1
		var fine=b.job.get("trial",-1)==0
		var goal=Recipe.toss_goal(b.job,b.salt>=0.,b.soy>=0.)
		var split=b.job.get("trial",-1) in [2,3]
		if b.slide:
			act="slide";duration=.82;priority=3.
		elif b.fry:
			priority=3.
		elif b.main and b.noodle and b.lifts<lifts and b.p>6.:
			act="lift";duration=1.33;priority=6.
		elif split and b.main and b.p>=4. and b.gold<goal:
			act="chain";duration=1.92+.947*(goal-b.gold-1);priority=12.
		elif next and b.p>=next.at and not (next.slot==0 and fine and b.hits<3):
			act=Recipe.gesture(next.slot)
			duration=1.4 if next.slot in [0,1] else (1.84 if act in ["egg","main"] else 1.27)
			priority=4. if next.at<0 else 9.+(b.p-next.at)*.28
		elif not next and b.p>=91. and b.turn<0.:
			act="serve";duration=1.56;priority=21.
		elif b.main and b.p>=27. and b.gold<goal and b.p<80.:
			act="chain";duration=1.92+.947*(goal-b.gold-1);priority=4.
		if i!=last:urgency+=.34
		if urgency+priority>best:
			best=urgency+priority
			picked=i;how=act;seconds=duration
	if picked<0:
		action="rest";span=.2;age=0.;focus=-1
		return
	# When sharing burners, shorten reaches, never the dosing or catch window.
	if how not in ["chain","salt","soy","serve"] and pans.filter(func(p):return not p.job.is_empty()).size()>1:
		seconds*=.8
	begin(picked,how,seconds)

func describe():
	if focus<0:return "等客人点餐"
	var b=pans[focus]
	if b.job.is_empty():return "送餐"
	if action in ADD and b.item>=0:
		var label=Recipe.Pantry.ITEMS[b.item]
		if b.item in [0,1]:
			return "%s %s %.2fs"%["Q" if b.item==0 else "E",label,Recipe.Season.TYPES[b.style][b.item+1]]
		return "下"+label
	return {"stir":"翻炒","slide":"滑锅","lift":"挑面","chain":"蓄力颠锅","serve":"出锅"}.get(action,"看火")

func drop(b):
	var slot=b.item
	b.added[slot]=b.p
	b.next+=1
	b.contact=0.
	if slot in [0,1]:
		b[action]=b.p
		b.doses[slot]=snappedf(hold,.01)
		if slot==1:b.soy_t=b.heat;b.soy_age=0.
		b.wet+=2.*b.doses[slot]
	elif slot==10:b.slide=true
	elif slot in [8,9]:
		b.main=true;b.load=0.;b.heat-=36.
		b.hits=0
	else:
		b.fry=slot in [5,7] or (slot==11 and b.style!=10)
		b.heat-=4. if slot==2 else 10.
	events.append(["egg",b.slot])
func begin(i,what,duration):
	focus=i;last=i;age=0.;span=duration;action=what;turns=0;hold=0.
	visited|=1<<i
	var b=pans[i]
	if what=="chain":b.chain=3 if demo!="" else Recipe.toss_goal(b.job,b.salt>=0.,b.soy>=0.)-b.gold
	if what in ADD and demo=="":b.item=b.plan[b.next].slot
	if what=="lift":b.lifts+=1
	if what=="stir":b.fry=false
func contact(b):
	b.hits+=1
	b.mix+=1
	b.contact=0.
	b.qi=minf(100.,b.qi+maxf(1.,(b.heat-140.)*.053))
	events.append(["scrape",b.slot])
func rate(b):
	var points=100.
	points-=absf(b.p-96.)*1.4+b.char*2.
	points-=maxf(0.,4.-b.hits)*4.+maxf(0.,42.-b.qi)*.16
	points-=maxf(0.,absf(b.wet-35.)-5.)*.8
	if b.salt<18 or b.salt>62:points-=7
	points-=maxf(0.,absf(b.heat-(177. if b.style==1 else 205.))-12.)*.044
	points-=absf(b.salt-(47. if b.style==1 else 33.))*.11+absf(b.soy-(69. if b.style==1 else 62.))*.085
	if b.soy<50 or b.soy>90:points-=8
	if b.style==1 and b.heat>220.:points-=10
	if b.style==4 and b.gold>0:points-=10
	if b.job.get("trial",-1)==0 and (b.soy<55 or b.soy>68 or b.p<94 or b.p>98):points-=9
	return clampi(roundi(points),0,100)
func tick(dt):
	carry+=dt
	while carry>=1./120.-.0000001:
		step(1./120.)
		carry-=1./120.
func step(dt):
	time+=dt
	if demo!="":
		if index<cuts.size() and time>=cuts[index][0]:
			var c=cuts[index];index+=1
			begin(c[1],c[2],c[3])
	elif age>=span:choose()
	var prev=age
	age+=dt
	var a=age/maxf(.01,span)
	for b in pans:
		if b.job.is_empty():continue
		var live=b.slot==focus
		b.spent+=dt
		if b.soy>=0.:b.soy_age+=dt
		if b.main:b.load=minf(1.,b.load+dt*1.55)
		if demo=="":
			b.flame=Recipe.heat(b.job,b.p)
			if not live and (b.main or b.contact>2.):b.flame=0 if b.contact>2.5 or b.p>=81. else 1
			if b.p>=94.:b.flame=0
		else:
			b.flame=(3 if action=="chain" else 2) if live else 1
			if b.slot==3 and time>1.82 and time<11.2:b.flame=0
			if b.slot==2 and time<10.45:b.flame=1
		b.heat=move_toward(b.heat,([122.,177.,216.,277.] if demo!="" else [145.,180.,218.,250.,285.])[b.flame],dt*42.)
		var rate_step=dt*maxf(.12,(b.heat-105.)/110.)*(6.45 if b.noodle else 5.95)
		if b.turn>=.11:rate_step*=.38
		if not b.main:rate_step=0.
		if b.p>=94.:rate_step*=.18 if demo=="" else .055
		b.p+=rate_step
		b.wet=maxf(15.,b.wet-rate_step*.29)
		b.contact+=dt
		b.char+=dt*maxf(0.,b.contact-3.7)*maxf(0.,b.heat-182.)*.027
		b.cool=maxf(0.,b.cool-dt)
		if b.turn>=0.:
			b.turn+=dt
			if b.turn>=Beat.flight(b.power):
				b.turn=-1.;b.cool=Beat.RECOVERY;b.jolt=time
				b.contact=0.;b.mix+=2.
				b.qi=minf(100.,b.qi+b.power*11.+(12. if b.golden else 0.))
				if b.golden:
					b.gold+=1;total_gold+=1
				catches+=1
				events.append(["perfect" if b.golden else "land",b.slot])
		if not live:continue
		if action in ADD and demo=="":
			var wait=.0
			if b.item in [0,1]:
				wait=Recipe.Season.TYPES[b.style][b.item+1]
				hold=clampf(age-.12,0.,wait)
			var falling=maxf(.59*span,.12+wait+.095)
			if age>=falling and prev<falling:drop(b)
		elif action=="slide":
			if a>=.82:b.slide=false
		elif action=="chain" and turns<b.chain:
			# Build the next charge while the current arc is still in flight.
			if age>=.48+turns*.947:
				hold+=dt
				if hold+.00001>=[.332,.349,.341][turns] and b.turn<0. and b.cool<=0.:
					b.power=Beat.power(hold)
					b.golden=Beat.gold(hold)
					b.turn=0.;turns+=1;hold=0.
					events.append(["flip",b.slot])
		elif action in ["stir","lift"]:
			var n=4 if action=="stir" else 2
			if a>=.31 and floori((a-.31)*n/.68)>floori((prev/span-.31)*n/.68) and a<.99:contact(b)
		elif action in ["salt","soy"] and a>=.59 and prev/span<.59:
			b[action]=b.p
			var dose=0 if action=="salt" else 1
			b.added[dose]=b.p
			b.doses[dose]=preload("res://season.gd").TYPES[b.style][dose+1]
			if action=="soy":b.soy_t=b.heat;b.soy_age=0.
			b.wet+=2.*b.doses[dose];b.contact=0.
			events.append(["egg",b.slot])
		elif action=="serve":
			if a>.51:b.load=1.-smoothstep(.51,.86,a)
			if a>=.85 and prev/span<.85:
				b.score=rate(b)
				events.append(["serve",b.slot])
			if a>=.985:
				finished.append({"job":b.job,"score":b.score,"gold":b.gold,"time":b.spent,"heat":b.heat,"p":b.p,"salt":b.salt,"soy":b.soy,"hits":b.hits,"doses":b.doses,"char":b.char,"added":b.added,"lifts":b.lifts})
				b.job={};b.flame=0;b.load=0.
