extends RefCounted
# Equivalent seconds at 218 C. Target, tolerance after target, water released, thermal load.
const FOOD={
	13:[5.,13.,3.,6.],14:[6.,10.,5.,8.],
	1:[6.,18.,3.,16.],2:[6.,18.,3.,16.],3:[5.,8.,10.,13.],8:[8.,7.,4.,11.],
	9:[12.,9.,3.,15.],10:[4.,7.,8.,9.],11:[10.,16.,1.,6.],7:[.4,5.,1.,2.]
}
const BOOK=[
	["黄金包裹","米饭与尚未凝固的蛋液混合，再充分打散"],
	["粒粒分明","熟饭水分低于 40，拌匀且低焦化"],
	["锅铲大师","只用铲，翻炒至少 5 次，锅气 40，低焦化"],
	["凌空飞舞","连续三次高抛完美接锅"],
	["左右开弓","接锅后 0.8 秒内再次用铲翻炒"],
	["肉嫩菜脆","肉或虾和蔬菜都在最佳口感区间"],
	["恰到好处","主食熟度 92 至 100，所有配料保持鲜嫩"],
	["锅边酱香","锅温至少 220 度时淋入酱油"],
	["葱香扑鼻","主食七成熟后撒葱，保留鲜香"],
	["百味归一","三种配菜充分混合，盐和酱油搭配"],
	["银丝不粘","滑锅后炒面，挑面两次，保持低焦化"],
	["炉火纯青","至少两次金心，锅气达到 80，焦化低于 5"]
]
var g
var state={}
var coated=false
var last_catch=-100.
var used_catch=-100.
var pressed_for=0.
var last_scrape=-100.
func stroke(dt):
	if g.phase!="cook" or g.MAIN not in g.entered or g.launch_t>=0 or g.active>=0:
		pressed_for=0.
		return
	if g.held(KEY_K):
		pressed_for+=dt
		if talent(0) and g.power>.78 and last_catch!=used_catch and g.clock-last_catch<.72 and g.press>=.28:
			used_catch=last_catch
			g.heat=minf(285.,g.heat+18.)
			g.service.celebrate("焰心 · 接锅压炒   锅温 +18°C")
			g.play_effect(g.audio.perfect)
		return
	if talent(1) and pressed_for>=.16 and pressed_for<=.58 and g.stir>.05 and g.clock-last_scrape>=2.:
		last_scrape=g.clock
		g.mix+=1.
		g.wet=maxf(0.,g.wet-2.)
		for c in g.chunks:c.contact*=.55
		g.service.celebrate("推散 · 压住再横铲    水分 -2")
		g.play_effect(g.audio.land)
	pressed_for=0.
var together=false
var buffered=0.
var buffer_until=-1.
var splash=-100.
var burst=0
var wrap=false
func _init(game):
	g=game
var checkpoints={}
func reset():
	checkpoints.clear()
	used_catch=-100.
	pressed_for=0.
	last_scrape=-100.
	state.clear()
	coated=false
	together=false
	last_catch=-100.
	buffered=0.
	buffer_until=-1.
	splash=-100.
	burst=0
	wrap=false
func talent(i):
	return g.service.mode=="order" and i in g.service.line.perks
func gear(i):
	return g.service.mode=="order" and i in g.service.line.gear
func enter(id):
	if id in [5,6]:
		checkpoints[id]={"t":g.heat,"p":g.progress if g.MAIN in g.entered else -1.,"gold":g.gold_count,"high":g.seasoning.high,"flips":g.impacts,"hits":g.service.strikes,"lifts":g.service.lifts}
	if id==g.MAIN:
		for egg in [1,2]:
			if egg in state and state[egg].heat<3.5:wrap=true
	if id in FOOD:
		var spec=FOOD[id]
		state[id]={"heat":0.,"water":spec[2],"toast":0.,"oil":g.slick,"mixed":0.}
		g.heat=maxf(100.,g.heat-spec[3]*(.5 if gear(8) and g.is_side(id) else 1.))
		if id in [1,2] and g.MAIN in g.entered and g.progress<45.:wrap=true
func fraction(id):
	if id not in state:return 0.
	return state[id].heat/FOOD[id][0]
func difficulty():
	return g.service.line.pressure() if g.service.mode=="order" else 0
func texture(id):
	if id not in state:return 0.
	var item=state[id]
	var window=FOOD[id][1]*(1.-.039*difficulty())*(1.35 if talent(4) else 1.)
	return clampf(1.-maxf(0.,item.heat-FOOD[id][0]-window)/window-item.toast*.007,0.,1.)
func tick(dt,delta):
	stroke(dt)
	for id in state:
		var item=state[id]
		var water=minf(item.water,delta*FOOD[id][2]*.31)
		g.wet+=water
		item.water-=water
		item.heat+=delta*(1.+.06*item.oil)
		item.oil=move_toward(item.oil,g.slick,dt*(.1+item.mixed))
		item.mixed=maxf(item.mixed,minf(1.,g.mix*.35))
		if fraction(id)>1. and g.heat>235.:
			item.toast+=dt*(g.heat-235.)*.06*(1.-item.oil*.5)*(1.-item.mixed*.6)
	if g.service.strikes>0 and g.clock-last_catch<.8 and g.stir>.05:together=true
	if wrap and g.mix>2. and maxf(g.broken[0],g.broken[1])>.55:coated=true
	if g.MAIN in g.entered and g.stir>.08 and g.active<0 and g.launch_t<0 and g.progress<95.:
		g.energy+=dt*(.13+(.09 if gear(1) else 0.)+(.18 if talent(1) else 0.))
func raw_item():
	for id in state:
		if id!=g.ONION and fraction(id)<1.:
			return "鸡蛋" if id in [1,2] else g.label_for(id)
	return ""
func under():
	for id in state:
		if id!=g.ONION and fraction(id)<1.:
			return ("鸡蛋" if id in [1,2] else g.label_for(id))+" 还差 %d%%"%ceili(100.-fraction(id)*100.)
	return ""
func catch_wok():
	last_catch=g.clock
	if g.power>.78:
		splash=g.clock
		burst=mini(5,g.service.run)
		if talent(0):g.aroma+=8.
		if talent(5):g.char_level=maxf(0.,g.char_level-4.)
		if g.bullseye and g.heat>=210 and g.MAIN in g.entered and g.wet<70.:
			g.aroma+=6.
			if g.progress<90:g.energy+=.38
			burst+=2
func evaluate():
	var tender=true
	var veg=false
	var meat=false
	var loss=0.
	var why=""
	for id in state:
		if id==g.ONION:continue
		var q=texture(id)
		if q<.98:tender=false
		veg=veg or id in [3,10,13,14]
		meat=meat or id in [8,9,11]
		if q<.98:
			loss+=(1.-q)*12.
			why=("鸡蛋" if id in [1,2] else g.label_for(id))+("炒软了，晚点下锅" if id in [3,10] else "偏老，晚点下锅")
	var salt=int(g.SALT in g.entered)+int(g.SOY in g.entered)
	var clean=g.char_level<=8.
	var checks=[coated and not g.noodles,not g.noodles and g.wet<40 and g.mix>=3 and clean,
		g.impacts==0 and g.service.strikes>=5 and g.aroma>=40 and clean,g.service.longest>=3,
		together,veg and meat and tender,g.progress>=92 and g.progress<=100 and tender and not state.is_empty(),
		g.sear,g.service.green and texture(7)>.8,g.selected.count(true)>=3 and g.mix>=4 and salt==2,
		g.noodles and g.slick>=.95 and g.service.lifts>=2 and clean,g.gold_count>=2 and g.aroma>=80 and g.char_level<5.]
	var tags=[]
	for i in checks.size():
		if checks[i]:tags.append(i)
	# Basic workmanship 82, remaining points reward precision and distinct techniques.
	var points=32.+minf(15.,g.aroma*.16)+minf(9.,g.mix*1.55)+g.slick*5.
	points+=maxf(0.,10.-absf(g.progress-96.)*1.55)
	points+=maxf(0.,5.-absf(g.wet-(39. if g.noodles else 31.))*.48)+(6 if salt==2 else -5)
	points+=minf(10.,tags.size()*(2.4 if talent(6) else 1.75))
	if salt==2 and g.MAIN in g.entered:
		for k in [5,6]:
			var at=g.seasoning.contact.get(k,-1.)
			var timing=32. if k==5 else 62.
			points+=maxf(0.,2.-absf(at-timing)*.15)
	if tender and clean and g.progress>=94. and g.progress<=98.:
		if g.impacts==0 and g.service.strikes>=10 or g.gold_count>=2:points+=4.
	
	points-=minf(30.,loss)+maxf(0.,g.progress-102.)*.94+g.char_level*1.12+maxf(0.,g.wet-47.)*.44
	var margin=maxf(1.3,5.-.55*difficulty())
	var over=maxf(0.,absf(g.progress-96.)-margin)
	points-=minf(16.,over*.49*difficulty())
	if difficulty()>=3 and over>1.5 and why=="":why="火候偏差，试试 96% 左右出锅"
	if g.noodles and g.slick<.3:points-=5.
	if g.progress>105:why="主食过火，九成熟就准备出锅"
	if g.char_level>10:why="锅底焦了，早点翻面或降火"
	if why=="" and salt<2:why="缺盐或酱油"
	if why=="" and g.mix<2:why="再多翻几铲，受热会更均匀"
	if why=="" and g.progress<92.:why="再炒一瞬，九成五出锅更香"
	if why=="" and g.aroma<40:why="旺火快炒更有锅气"
	if why=="":why="火候正好，明天还来！"
	var quality=clampi(roundi(points),0,100)
	if g.seasoning.oil_issue()!="":
		quality=maxi(0,quality-5)
		why=g.seasoning.oil_issue()+"，绿区松开倒油键"
	var raw=raw_item()
	if salt<2:
		quality=mini(quality,76)
		why="盐和酱油都要放"
	for k in [5,6]:
		if k in g.entered:
			var d=g.seasoning.doses.get(k,.45)
			if d<.13 or d>(.72 if k==5 else .99):
				quality=mini(quality,70)
				why="注意调味用量"
	if g.char_level>10:quality=mini(quality,58)
	if g.progress<85 or raw!="":
		quality=mini(quality,roundi(32.*clampf(g.progress/85.,0.,1.)))
		tags.clear()
		why=raw+"没熟透" if raw!="" else "主食没熟透"
	var mult=.25+.75*minf(1.,quality/65.)+.72*maxf(0.,(quality-65.)/35.)
	return {"raw":raw!="" or g.progress<85,"score":quality,"mult":mult,"tags":tags,"why":why,"rank":"未熟" if g.progress<85 or raw!="" else ("绝品" if quality>=92 else ("招牌" if quality>=80 else ("家常" if quality>=60 else ("欠佳" if quality>=35 else "焦糊"))))}
func snapshot():
	return [state.duplicate(true),coated,last_catch,together,wrap,checkpoints.duplicate(true)]
func restore(data):
	state=data[0]
	coated=data[1]
	last_catch=data[2]
	together=data[3]
	wrap=data[4]
	checkpoints=data[5]
	buffered=0.
	splash=-100.


func advice(result):
	if result.raw:return "先把主食和配菜炒熟"
	if g.seasoning.oil_issue()!="":return g.seasoning.oil_issue()+"，绿区松开 Z"
	if result.score>=97:return "保持火候，挑战另一种口味"
	if g.char_level>2.:return "焦化偏高，早点翻底"
	if absf(g.progress-96.)>1.:return "熟度尽量贴近 96%"
	if not g.SALT in g.entered or not g.SOY in g.entered:return "别忘撒盐和淋酱油"
	if g.aroma<85:return "旺火翻底，锅气冲到 94"
	if g.mix<5:return "多翻几铲，把调料炒匀"
	if g.slick<.8:return "下料前先把锅滑匀"
	var ideal=39 if g.noodles else 31
	if absf(g.wet-ideal)>4:return "收汁时水分尽量贴近 %d"%ideal
	if not g.impacts and g.service.strikes<10:return "纯铲路线，试试翻底 10 次"
	if g.impacts and g.gold_count<2:return "颠锅路线，试试 2 次金心"
	if result.tags.size()<4:return "看看图鉴，叠加更多技法"
	return "兼顾配菜嫩度和调味时机"
