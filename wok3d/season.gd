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
		var issue=problem(customer(),id)
		g.service.celebrate(issue if issue!="" else ("盐量正好" if id==5 else "上色正好"))
func tolerance(id=-1):
	var normal=.1484 if g.chef.gear(10) else .106
	if g.service.mode!="order" or not g.service.line.guided():return normal
	if g.service.line.career.kind(id):return normal
	return maxf(normal,[.20,.18,.15,.14,.13,.12,.11][g.service.line.beginner_stage()-1])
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
		var sub="熟度区间按实际入锅算"
		var alert=false
		if g.MAIN in g.entered:
			var still=0
			for c in g.chunks:
				if c.contact>3.2+1.3*g.slick:still+=1
			if still>=3 and g.launch_t<0:
				alert=true
				sub="快翻底！忙时滚轮降火"
			elif g.tossed_pending:sub="接颠已就绪"
			elif g.launch_t>=0:sub="可按空格蓄下次颠锅"
			elif g.progress>76. and (not g.pending(5) or not g.pending(6)):
				sub="还缺盐，注意用量" if not g.pending(5) else "缺酱油，颜色会浅"
				alert=true
			elif g.progress>=70. and not g.pending(g.ONION):
				sub="按 C 撒葱花，翻匀收尾"
			elif (id>=0 or demo_style>=0) and style(id)!=0 and technique(id):sub="口味手法达标 · 看三段" if g.service.line.career.kind(id) else "手法达标 · 留意火候"
		g.box(10,389,197,33,"a33923f5" if alert else "261927ed",13)
		g.t(10,411,197,sub,15,"fff1ce" if alert else "8ceeca")
	for i in 2:
		var k=i+5
		var y=top+(39+i*32 if serving else 47+i*45)
		var goal=p[i+1]
		var h=holding==i
		var actual=amount if h else doses.get(k,0.)
		var done=k in g.entered
		var problem_text=problem(id,k) if done else ""
		var a=p[3+i*2]
		var b=p[4+i*2]
		var tint="7cf5c2" if (problem_text=="" if done else (g.progress>=a and g.progress<=b)) else ("ff8a64" if done or g.progress>b else "fff0cf")
		var label=("Q 盐" if i==0 else "E 酱油")
		var detail="%d~%d%%  %.2fs"%[a,b,goal]
		if h:detail="%.2f / %.2f 秒"%[actual,goal]
		elif done:detail=problem_text if problem_text!="" else "正好"
		elif g.pending(k):detail="等待入锅"
		g.t(11,y,62,label,15)
		g.t(72,y,133,detail,14,tint)
		g.box(23,y+8,170,7,"704354",3)
		g.box(23+142*(goal-tolerance(id)),y+7,284*tolerance(id),9,"39bd93",3)
		g.box(23+142*actual,y+4,4,15,"fff4ce",2)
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
		var label="整排倒油" if board.batch>=0 else g.pantry.ITEMS[holding]
		g.t(x,y+26,320,"%s   %.2f 秒   ·   %s"%[label,amount,msg],19,"ffe09b")
		g.box(x+15,y+40,288,10,"814251",5)
		g.box(x+15+240*(goal-margin),y+38,480*margin,14,"40c793",5)
		g.box(x+15+240*amount,y+35,5,20,"ffffff",2)

