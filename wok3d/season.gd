extends RefCounted
var g
func _init(game):g=game
# Profile: name, salt, soy, target contact windows, technique
const TYPES=[
 ["家常",.45,.55,18,62,50,90,"咸淡适中"],
 ["清鲜",.25,.31,38,77,55,92,"≤220°C 焦<6%"],
 ["浓酱",.35,.84,12,52,32,72,"酱油 ≥220°C"],
 ["干香",.54,.44,12,49,42,79,"230°C 高抛两次"],
 ["滑嫩",.33,.42,29,68,51,88,"焦化不超 5%"],
 ["葱香",.44,.58,16,55,36,74,"七成撒葱"],
 ["脆口",.38,.49,10,45,33,73,"菜在四成后下"],
 ["双鲜",.3,.51,25,63,46,85,"虾在两成后下"],
 ["焦香",.5,.68,15,55,36,74,"先煎肉再下主食"],
 ["弹牙",.36,.6,18,54,42,80,"I 挑面两次"],
 ["金黄",.39,.35,25,62,48,86,"蛋未凝时下饭"]
]
const PREF=[4,0,2,3,9,5,10,8,6,1,8,6,9,2,7,5,3,6,8,7,7,9,4,7,3,2,1,0,5,8]
var holding=-1
var amount=0.
var doses={}
var contact={}
var high=0
var marked=-1
var demo_style=-1
var demo_trial=-1
const OIL_TARGET=.50
const OIL_MARGIN=.15
func target(k):
	return OIL_TARGET if k==10 else profile(customer())[k+1]
func oil_dose():
	return doses.get(g.OIL,OIL_TARGET)
func oil_level():
	var diff=oil_dose()-OIL_TARGET
	return -1 if diff < -OIL_MARGIN-.00001 else (1 if diff>OIL_MARGIN+.00001 else 0)
func oil_issue():
	if not g.OIL in g.entered:return ""
	return ["油太少","","油太多"][oil_level()+1]
func reset():
	cancel()
	doses.clear()
	contact.clear()
	marked=-1
	high=0
func cancel():
	holding=-1
	amount=0.
func customer():
	if g.service.line.encore.replay>=0:return g.service.line.encore.replay
	if g.service.mode=="order":
		for a in g.service.line.guests:
			if a.token==marked:return a.id
	return -1
func style(id):
	if demo_style>=0:return demo_style
	if id<0:return 0
	if g.service.mode=="order" or g.service.line.encore.replay==id:return g.service.line.requests.get(id,{}).get("style",PREF[id])
	return PREF[id]
func profile(id):
	return TYPES[style(id)]
func start(k):
	if holding>=0 or g.pending(g.pantry.vessel(k)):return
	holding=k
	amount=0.
func finish(k):
	if holding!=k:return
	var id=g.pantry.vessel(k)
	if not g.pending(id):
		doses[id]=maxf(.04,amount)
		g.pantry.pick=k
		g.pantry.drop()
		if id==g.OIL:g.pantry.message(["油偏少","油量正好","油偏多"][oil_level()+1]+"  ·  %.2f 秒"%oil_dose())
	cancel()
func tick(dt):
	if holding>=0:amount=minf(1.2,amount+dt)
func record(id):
	contact[id]=g.progress if g.MAIN in g.entered else -1.
	if id==g.OIL:
		g.service.celebrate(["油少了，勤翻底","油量正好","油多了，成菜会偏腻"][oil_level()+1]+"  ·  A / D 滑锅")
	if id in [5,6]:
		var issue=contact_issue(customer(),id)
		var result=issue if issue!="" else ("盐量正好" if id==5 else "上色正好")
		g.service.celebrate(result+("  ·  入锅时熟度 %d%%"%g.progress if contact[id]>=0 else "  ·  主食还没下锅"))
func tolerance(id=-1):
	var normal=.1484 if g.chef.gear(10) else .106
	if g.service.mode!="order" or not g.service.line.guided():return normal
	if g.service.line.career.kind(id):return normal
	return maxf(normal,[.20,.18,.15,.14,.13,.12,.11][g.service.line.beginner_stage()-1])
const Trials=preload("res://trials.gd")
const ACTION=["Q 撒盐","E 淋酱油"]
# Proficiency and a challenge can both grade the same pour. Display the
# intersection, while preserving partial credit for only meeting one rule.
static func window(style_id,i,trial=-1):
	var p=TYPES[style_id]
	var lo=p[3+i*2]
	var hi=p[4+i*2]
	var heat=220 if i==1 and style_id==2 else 0
	if trial>=0:
		var rule=Trials.CONTACT[trial][i]
		lo=maxi(lo,rule[0])
		hi=mini(hi,rule[1])
		if rule[2]!=0:heat=rule[2]
	return Vector3i(lo,hi,heat)

func trial_for(id):
	if demo_style>=0:return demo_trial
	return g.service.line.requests.get(id,{}).get("trial",-1) if id>=0 else -1

func limits(id,i):
	var w=window(style(id),i,trial_for(id))
	# The gourmet always wants hot soy, even with another taste profile.
	if i==1 and w.z==0 and id==2:w.z=220
	return w

static func range_text(w):
	return "%d–%d%%"%[w.x,w.y]

static func heat_text(w):
	if w.z==0:return ""
	return ("≥" if w.z>0 else "≤")+"%d°C"%absi(w.z)

# Keep the workmanship bonus attainable inside the same window we teach.
func sweet_spot(id,i):
	var w=limits(id,i)
	var margin=minf(5.,(w.y-w.x)*.25)
	return clampf(32. if i==0 else 62.,w.x+margin,w.y-margin)

func schedule(id):
	return "主食熟度 "+range_text(limits(id,0))+" 撒盐，"+range_text(limits(id,1))+" 淋酱油"

func next_pour(id):
	# When salt was missed, keep the remaining sauce window visible.
	if not g.pending(g.SALT) and (g.pending(g.SOY) or g.progress<=limits(id,0).y):return 0
	return -1 if g.pending(g.SOY) else 1

func prerequisite(id,i,w):
	var v=trial_for(id)
	if v>=0 and i==1 and not g.pending(g.SALT):return "挑战先放盐"
	if v==2 and g.gold_count<i+1:return "先颠出%d次金心"%(i+1)
	if v==5 and i==0 and g.service.lifts<1:return "先挑面一次"
	if not Trials.heat_ok(g.heat,w.z):return ("升温至" if w.z>0 else "降温至")+"%d°C"%absi(w.z)
	return ""

func cue(id):
	var i=next_pour(id)
	if i<0:return ""
	var w=limits(id,i)
	var name=ACTION[i]
	if not g.MAIN in g.entered:return "主食下锅后看熟度"
	if g.progress>w.y:return ("盐" if i==0 else "酱油")+"晚了，还能补放"
	var need=prerequisite(id,i,w)
	if need!="":return need
	if g.progress<w.x:return "等到 %d%% 再按 %s"%[w.x,name]
	# Allow for the dose and the short travel after release. Only contact
	# is scored. Warn near the end instead of claiming a guaranteed hit.
	var rate=maxf(0.,g.heat-100.)/118.*(7. if g.noodles else 6.2)
	var lead=rate*(maxf(0.,profile(id)[i+1]-(amount if holding==i else 0.))+.68)
	if g.progress+lead>=w.y:return name+" · 快到上限"
	if holding==i:return "看用量条，绿区松开"
	return "现在按住 "+name

func problem(id,k):
	var p=profile(id)
	var name="盐" if k==5 else "酱油"
	if k not in g.entered:return "没放"+name
	var diff=doses.get(k,0.)-p[k-4]
	if diff>tolerance(id):return name+"过量"
	if diff<-tolerance(id):return name+"太少"
	var offset=3+(k-5)*2
	if contact.get(k,-1)<p[offset]:return name+"下早了"
	if contact[k]>p[offset+1]:return name+"下晚了"
	return ""
func contact_issue(id,k):
	var issue=problem(id,k)
	if issue!="":return issue
	var i=k-g.SALT
	var w=limits(id,i)
	var name="盐" if i==0 else "酱油"
	if contact[k]<w.x:return name+"下早了"
	if contact[k]>w.y:return name+"下晚了"
	if not Trials.heat_ok(g.chef.checkpoints.get(k,{}).get("t",g.heat),w.z):return "锅温不符"
	var v=trial_for(id)
	if v>=0 and Trials.check(g,v,0).states[i]<0:return "挑战未达标"
	return ""

func technique(id):
	match style(id):
		0:return true # Seasoning alone decides this profile.
		1:return g.heat<=220 and g.char_level<6
		2:return g.sear
		3:return high>=2
		4:return g.char_level<=5.
		5:return g.service.green
		6:return maxf(contact.get(3,-1),contact.get(10,-1))>=40
		7:return contact.get(8,-1)>=20
		8:return minf(g.entered.get(9,INF),g.entered.get(11,INF))<g.entered.get(4,-INF)
		9:return g.service.lifts>=2
		10:return g.chef.coated
	return false
func factor(id,issues):
	var value=1.
	if oil_issue()!="":
		issues.append(oil_issue())
		value-=.06
	for k in [5,6]:
		var issue=problem(id,k)
		if issue!="":
			issues.append(issue)
			value-=.17 if k not in g.entered else (.12 if absf(doses.get(k,0.)-profile(id)[k-4])>tolerance(id) else .08)
	if not technique(id):
		issues.append(profile(id)[7])
		value-=.20
	return value
func draw_base(id):
	var line=g.service.line
	var main=("面" if g.noodles else "饭") if g.pending(g.MAIN) else "主食"
	if id>=0:main="面" if line.order_for(id)[2] else "饭"
	var names=["蛋",main,"盐","酱油","葱"]
	var keys=["X","F/G" if main=="主食" else ("G" if main=="面" else "F"),"Q","E","C"]
	var count=0
	var items=[g.EGG1,g.MAIN,g.SALT,g.SOY,g.ONION]
	g.box(10,299,197,83,"261927f0",15)
	for i in items.size():
		var k=items[i]
		var x=16+i*37
		var done=line.has_base(k,id)
		var wrong=k==g.MAIN and k in g.entered and not done
		if done:count+=1
		var color="156353" if done else ("a33923" if wrong else ("88532e" if g.pending(k) else "4c3242"))
		g.box(x,326,34,48,color,9)
		g.t(x,345,34,names[i],14)
		g.t(x,365,34,"已放" if done else ("不符" if wrong else keys[i]),12,"96ffe0" if done else "ffd681")
	g.t(10,318,197,"每单必备     %d / 5"%count,15,"87efc3" if count==5 else "ffda90")

func draw():
	if not g.pantry.ready():return
	var id=customer()
	var p=profile(id)
	var title="家常 · 点客人看口味" if id<0 and g.service.mode=="order" and demo_style<0 else p[0]+" · "+p[7]
	# Clear the left wrist and pan handle, even at the top of a toss.
	var serving=g.service.mode=="order"
	var top=196 if serving else 98
	g.box(10,top,197,96 if serving else 126,"261927ef",16)
	g.t(10,top+20,197,title,15,"7cf5c2" if (id>=0 or demo_style>=0) and technique(id) else "ffd483")
	if g.service.mode=="order":
		draw_base(id)
		var sub=cue(id)
		var alert=false
		if g.MAIN in g.entered:
			var still=0
			for c in g.chunks:
				if c.contact>3.2+1.3*g.slick:still+=1
			if still>=3 and g.launch_t<0 and holding<0 and (sub=="" or sub.begins_with("等到")):
				alert=true
				sub="快翻底！忙时滚轮降火"
			elif sub=="":
				if not g.SOY in g.entered or not g.SALT in g.entered:sub="等调料落锅再看结果"
				elif not g.pending(g.ONION):sub="按 C 撒葱花，翻匀收尾" if g.progress>=70 else "七成熟时按 C 撒葱"
				else:sub="留意火候，翻匀收尾"
			else:alert=sub.contains("晚了") or sub.contains("上限")
		g.box(10,389,197,33,"a33923f5" if alert else "261927ed",13)
		g.t(10,411,197,sub,15,"fff1ce" if alert else "8ceeca")
	for i in 2:
		var k=i+5
		var y=top+(39+i*32 if serving else 47+i*45)
		var w=limits(id,i)
		var done=k in g.entered
		var at=contact.get(k,-1.) if done else g.progress
		var valid=g.MAIN in g.entered and at>=w.x and at<=w.y
		var tint="fff0cf"
		var detail=range_text(w)+"  %.2fs"%p[i+1]
		if done:
			var issue=contact_issue(id,k)
			tint="ff9875" if issue!="" else "7cf5c2"
			detail=(("%d%%  "%at) if at>=0 else "")+(issue if issue!="" else "正好")
		elif g.pending(k):detail="等待入锅"
		elif at>w.y:tint="ff9875"
		elif valid and prerequisite(id,i,w)=="":tint="7cf5c2"
		g.t(11,y,62,"Q 盐" if i==0 else "E 酱油",15,tint)
		g.t(71,y,134,detail,14,tint)
		# This strip follows staple doneness. Held duration has its own meter.
		g.box(23,y+7,170,7,"704354",3)
		g.box(23+1.7*w.x,y+7,1.7*(w.y-w.x),7,"39bd93",3)
		if g.MAIN in g.entered and at>=0:g.box(21+1.7*clampf(at,0.,100.),y+4,4,13,"fff4ce",2)
	if holding>=0:
		var target_pan=g
		var board=g.burners
		var multi=board.arranged
		if multi and board.pouring>=0:target_pan=board.pans[board.pouring]
		var dose=target_pan.seasoning
		var goal=dose.target(holding)
		var margin=OIL_MARGIN if holding==10 else dose.tolerance(dose.customer())
		var x=364 if multi else 290
		var y=635 if multi else 478
		g.box(x,y,320,65,"251726f5",19)
		var msg="偏少" if amount<goal-margin-.00001 else ("过量" if amount>goal+margin+.00001 else "现在松开")
		var label="整排倒油" if board.batch>=0 else g.pantry.ITEMS[holding]+"量"
		if holding in [0,1] and msg=="现在松开":
			var w=dose.limits(dose.customer(),holding)
			if not target_pan.MAIN in target_pan.entered or target_pan.progress<w.x:msg="量够 · 熟度低"
			elif target_pan.progress>w.y:msg="量够 · 已偏晚"
			elif not Trials.heat_ok(target_pan.heat,w.z):msg="量够 · 看锅温"
		g.t(x,y+26,320,"%s   %.2f 秒   ·   %s"%[label,amount,msg],19,"ffe09b")
		g.box(x+15,y+40,288,10,"814251",5)
		g.box(x+15+240*(goal-margin),y+38,480*margin,14,"40c793",5)
		g.box(x+15+240*amount,y+35,5,20,"ffffff",2)

