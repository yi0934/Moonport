extends RefCounted
# Service-only opportunities belong to a ticket token, never a seat or recipe.
const Trials=preload("res://trials.gd")
const BONUS=400
const RETRY=Rect2(104,517,1072,78)
var l
var g
var follow={}
var postponed=0
var attempt=-1
var landed=false
var catch_index=-1
var replay=-1
var previous_request={}
var previous_menu=[]
var had_request=false

func _init(line):
	l=line
	g=line.g

func reset_shift():
	follow.clear()
	postponed=0

func reset_pan():
	attempt=-1
	landed=false
	catch_index=-1

func diner(id):
	for a in l.guests:
		if a.id==id:return a
	return null

func can_risk(id):
	if attempt!=-1 or id<0 or not l.career.managed or l.closed or g.service.mode!="order":return false
	if g.progress<80. or g.progress>96. or g.char_level>5. or g.phase!="cook":return false
	if not l.missing_base(id).is_empty():return false
	for k in l.order_for(id)[3]:
		if not g.selected[k]:return false
	var a=diner(id)
	return a!=null and l.s.mentor.player_slot(a.seat) and not l.s.mentor.taken(a)

func launch():
	var id=g.seasoning.customer()
	if can_risk(id):
		attempt=diner(id).token
		catch_index=g.impacts+1

func catch_bonus(gold):
	if attempt>=0 and not landed and gold and g.impacts==catch_index and g.seasoning.customer()>=0:
		var a=diner(g.seasoning.customer())
		landed=a!=null and a.token==attempt
	# A missed catch cannot be retried on this pan.
	if not landed and attempt>=0:attempt=-2

func undo():
	# Undoing the action that earned the tip cannot bank it for another recipe.
	if attempt>=0 and g.impacts<catch_index:
		landed=false
		attempt=-2

func bonus(id,pct,dish):
	if not landed or l.closed or pct!=100 or dish.raw or dish.score<70:return 0
	if g.progress>100. or g.char_level>5.:return 0
	var a=diner(id)
	return BONUS if a!=null and a.token==attempt else 0

func remember(a,b):
	if not b.kind:return
	var menu=[]
	for slot in l.career.stock:menu.append(l.career.menu_ids[slot])
	var req=l.requests[a.id].duplicate(true)
	var logbook={"day":l.day,"id":a.id,"request":req,"menu":menu,"name":l.recipe(a.id),"result":advice(a.id,b),
		"steps":b.stages.duplicate(),"points":g.chef.checkpoints.duplicate(true),"heat":g.heat,"progress":g.progress,
		"gold":g.gold_count,"lifts":l.s.lifts,"high":g.seasoning.high,"aroma":g.aroma,"wet":g.wet,"score":b.dish.score}
	l.s.book.set_value("study","last_challenge",logbook)
	if not l.finishing and l.remaining>l.closing_buffer() and req.dish[3].size():
		follow={"seat":a.seat}

func last():
	return l.s.book.get_value("study","last_challenge",{}) if l.career.managed else {}

# The next thermal challenge reverses the previous salt/soy heat order.
# Leave story scripts and performance challenges alone.
func contrast(kind,style):
	if kind<3:return style
	var previous=last().get("request",{}).get("trial",-1)
	if previous<4:return style
	return Trials.STYLES[2*kind-2+(1 if previous in [4,7] and kind==3 or previous in [5,6] and kind==4 else 0)]

func regular(slot):
	if follow.get("seat",-1)!=slot:return -1
	for offset in 24:
		var id=6+(l.serial+offset)%24
		if id in [17,12,26,20,9,10,13,25] or l.critic(id) or diner(id)!=null:continue
		return id
	return -1

func make_regular(id):
	var ticket=l.requests[id]
	# Keep the breather but let the menu rotate after the challenge.
	ticket.style=0
	ticket.task=0
	ticket["breather"]=true
	l.history[id]=0
	follow.clear()

# Match the weights in Cuisine.evaluate. Only name a fault that occurred.
func best_change(gap):
	var costs=[]
	var tender=true
	for id in g.chef.state:
		if id==g.ONION:continue
		var q=g.chef.texture(id)
		if q>=.98:continue
		tender=false
		var name="鸡蛋" if id in [1,2] else g.label_for(id)
		costs.append([(1.-q)*12.,name+"偏老，晚点下锅"])
	costs.append([g.char_level*1.12,"有点焦，火小一档再翻"])
	costs.append([15.-g.aroma*.16,"锅气不足，淋酱前加大火"])
	costs.append([9.-g.mix*1.55,"没翻匀，沿锅底多推两铲"])
	costs.append([(1.-g.slick)*5.+(5. if g.noodles and g.slick<.3 else 0.),"油没铺匀，下蛋前转一圈锅"])
	var diff=g.progress-96.
	costs.append([minf(10.,absf(diff)*1.55)+maxf(0.,g.progress-102.)*.94,("早" if diff>0 else "晚")+"半拍，熟度 96% 出锅"])
	var water=g.wet-(39. if g.noodles else 31.)
	costs.append([minf(5.,absf(water)*.48)+maxf(0.,g.wet-47.)*.44,"水多，收尾开大火" if water>0 else "偏干，收尾降一档火"])
	if tender and g.char_level<=8. and absf(diff)<=2. and g.gold_count<2:
		if g.impacts==0 and g.service.strikes<10:costs.append([4.,"只用锅铲，翻够 10 铲再出锅"])
		elif g.impacts>0:
			# An attainable technique bonus is more useful than chasing a
			# perfect water score. Catch before the last few percent.
			if g.gold_count==1 and gap<=4:return "已接 1 次金心，试试盐前、酱后各接一次"
			costs.append([4.,"试试接满 2 次金心"])
	for k in [5,6]:
		var goal=32. if k==5 else 62.
		costs.append([minf(2.,absf(g.seasoning.contact.get(k,goal)-goal)*.15),"熟度 32% 时放盐" if k==5 else "熟度 62% 时淋酱"])
	var best=[0.,"试试把蛋液裹匀再炒散"]
	for cost in costs:
		if cost[0]>best[0]:best=cost
	return best[1]

func advice(id,b):
	var score=b.dish.score
	if not b.kind:return ""
	var v=l.requests[id].trial
	var target=[85,88,70,70,70,70,70,70][v]
	var gap=target-score
	if b.won:return "%d 分过关  ·  %s"%[score,Trials.NAMES[v]]+("  ·  图鉴可重炒" if replay<0 else "  ·  练习成功")
	if b.dish.raw:return b.dish.why+"，先炒熟再出锅"
	for i in 2:
		if b.stages[i]!=1:
			if i==0 and g.SOY in g.chef.checkpoints and g.chef.checkpoints.get(5,{}).get("p",INF)>=g.chef.checkpoints[6].p:return "顺序反了，先撒盐再淋酱"
			return ("盐段" if i==0 else "酱段")+"没过  ·  "+Trials.STEPS[v][i]
	if b.stages[2]!=1:
		if v==0 and (g.progress<94. or g.progress>98.):return "熟度 %.1f%%  ·  下次在 94–98%% 出锅"%g.progress
		if v==1 and g.heat>210.:return "出锅 %.0f°C  ·  淋酱后降至 210°C 以下"%g.heat
		if v>=2:return "收尾还差一步  ·  "+Trials.STEPS[v][2]
	if gap>0:
		var tip=best_change(gap)
		for issue in b.why.split("、"):
			if issue.begins_with("少") or issue.begins_with("多") or "过量" in issue or "不足量" in issue:
				tip=issue+"，下次留意用量"
				break
		if tip=="水多，收尾开大火":
			if v==0:tip="水多，酱后大火，八成转小火"
			elif v==1:tip="淋酱前大火收水，酱后降火"
		return "%d / %d  差 %d 分  ·  %s"%[score,target,gap,tip]
	return "匹配 %d%%  ·  %s"%[b.pct,b.why.split("、")[0]]

func begin_retry():
	var record=last()
	if record.is_empty() or not l.closed or l.insolvent() or replay>=0:return
	previous_menu=[]
	for k in l.career.stock:previous_menu.append(l.career.menu_ids[k])
	replay=record.id
	had_request=l.requests.has(replay)
	previous_request=l.requests.get(replay,{})
	l.requests[replay]=record.request.duplicate(true)
	l.career.configure(record.menu)
	l.shop_view.begin_practice()

func stop_retry():
	if replay<0:return
	if had_request:l.requests[replay]=previous_request
	else:l.requests.erase(replay)
	l.career.configure(previous_menu)
	replay=-1

func recap():
	var r=last()
	if r.is_empty():return
	var hover=RETRY.has_point(l.shop_view.pointer)
	g.box(104,517,1072,78,"225451" if hover else "182d3d",16)
	g.t(110,545,272,"第 %d 天 · "%r.day+r.name,17,l.s.GOLD)
	g.t(110,574,272,Trials.NAMES[r.request.trial]+"  %d 分"%r.score,16,l.s.MINT)
	for i in 3:
		var p=r.points.get(5+i,{}) if i<2 else {"t":r.heat,"p":r.progress}
		var x=382+191*i
		var col=l.s.MINT if r.steps[i]==1 else "ff997d"
		g.t(x,545,191,["盐","酱","出锅"][i]+("  ✓" if r.steps[i]==1 else "  ×"),17,col)
		g.t(x,574,191,"%.1f%%  ·  %.0f°C"%[p.p,p.t] if not p.is_empty() else "未下锅",16)
	g.box(965,529,196,53,"e99b50" if hover else "ffcf79",16)
	g.t(965,562,196,"R  重炒这单",18,"39202b")

func draw_retry():
	if replay<0:return
	var req=l.requests[replay]
	if g.phase=="plate":
		# Replace free-play feedback. Keep the frame meter and toss window clear.
		var b=l.bill(replay)
		var change=b.dish.score-last().score
		var comparison="持平" if change==0 else "%+d 分"%change
		g.box(318,17,644,68,"281922ed",28)
		g.t(318,60,644,"%s   ·   %d 分   ·   比原单%s"%[Trials.NAMES[req.trial],b.dish.score,comparison],23,l.s.GOLD)
		g.box(287,91,706,49,"281922ed",20)
		g.t(287,123,706,"三段过关，练习成功！" if b.won else advice(replay,b),18,l.s.MINT if b.won else l.s.GOLD)
		return
	g.box(420,15,553,68,"24182af5",18)
	g.t(420,43,553,"练习  ·  "+l.recipe(replay)+"  ·  不计收支",18,l.s.GOLD)
	g.t(420,69,553,"上次   "+last().result,15,l.s.MINT)
	Trials.draw(g,req.trial,g.chef.evaluate().score,0)

func retry_hint():
	if replay<0 or l.requests[replay].trial!=0 or g.phase!="cook":return ""
	if not g.chef.checkpoints.has(g.SOY):return ""
	if g.progress>98.:return "错过嫩蛋火候，先出锅看看结果"
	if g.progress>=94. and g.chef.under()=="":return "嫩蛋正好，按 Enter 出锅"
	if g.progress>=79. and g.burner>1:return "八成熟，滚轮向下转小火，94–98% 出锅"
	return ""

var table_tip=""
func draw_pan(id):
	table_tip=""
	if g.burners.arranged and g.seasoning.holding>=0:return
	if id<0 or g.phase!="cook" or l.paid or not l.career.managed:return
	if g.progress<78. and not l.career.kind(id):return
	var b=l.bill(id)
	var x=340 if g.burners.arranged else 231
	var y=629 if g.burners.arranged else 551
	if b.kind:
		for i in 3:
			var status=b.stages[i]
			var col=["ffe3b6","ffce69","ff8c7b"][status]
			g.box(x+72*i,y,68,38,["352a35eb","77502aef","67252af0"][status],16)
			g.t(x+72*i,y+25,68,["盐","酱","锅"][i]+[" ·"," ★"," ×"][status],18,col)
		var reward=l.career.BONUS[b.kind]+(8 if l.career.boost(22) else 0)
		g.box(x+218,y,166,38,"1a3736f5" if b.won else "281d2cef",16)
		g.t(x+218,y+25,166,("达标" if b.won else "过关")+" +%d 元"%reward,17,l.s.MINT if b.won else l.s.GOLD)
		y-=45
	var prompt=""
	var col=l.s.MINT
	if b.finish_tip:prompt="金心 +4 元   ·   现在出锅"
	elif attempt==-2:prompt="没接中金心  ·  仍可照常出锅"
	elif landed:prompt="金心已接  ·  满配 70 分，熟度 ≤100%"
	elif can_risk(id) and not b.dish.raw and b.pct==100 and b.dish.score>=70:
		prompt="现在出锅 %s   ·   再接金心 +4 元"%l.money(b.pay)
		col=l.s.GOLD
	elif can_risk(id) and g.progress<=94.:
		prompt="收尾金心 +4 元  ·  满配 70 分，焦化 ≤5%"
	elif g.progress>=94. and not b.dish.raw:prompt="熟度 %.1f%%  ·  Enter 出锅"%g.progress
	if prompt=="" or g.launch_t>=0:return
	if g.progress>96. or g.char_level>4.:
		col="ff9c76"
		if g.progress>100. or g.char_level>5.:prompt="过火了，尽快出锅"
	if g.burners.arranged:
		table_tip=prompt
		return
	g.box(x,y,384,38,"381f2aee",17)
	g.t(x,y+25,384,prompt,17,col)
	g.box(x+18,y+33,348*clampf((100.-g.progress)/20.,0.,1.),4,col,2)
