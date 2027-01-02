extends RefCounted
var s
var g
var guests=[]
var street
var served=0
var last_bill={}
var lost=0
var focus=0
var preset=-1
var paid=false
var reaction={}
var response=""
var receipt=""
var serial=0
var drawn=[]
var pictures=preload("res://order_pictures.gd").new()
var deck=[]
var requests={}
var career
const Trials=preload("res://trials.gd")
var invitation=0
var history={}
var random=RandomNumberGenerator.new()
var seats=3
# The first three shifts teach recipes, taste, then a single optional challenge.
# Patience converges on the standard late shift over the next week.
const WAIT_FLOOR=[115.,108.,100.,97.,94.,90.,85.,76.,67.,59.,52.,45.,39.,34.]
const RUSH_FLOOR=[87.,78.,70.,61.,48.,41.,35.,30.,26.,23.,21.]
const LAST_CALL=15.
var finishing=false
var last_demanding=-10
func buffer_for(d):
	return LAST_CALL if career.relaxed else clampf(LAST_CALL-3.*(d-3),0.,LAST_CALL)
func closing_buffer():
	return buffer_for(day) if career.managed else 0.
func guided():
	return gentle() or (career.managed and day<=7)
func high_effort(id):
	return id<s.SPECIAL or rush(id) or critic(id)
func can_offer(id):
	if gentle():return id>=s.SPECIAL
	if day<=4 and id<s.SPECIAL:return false
	if day>8 or not high_effort(id):return true
	# Space out demanding regulars. Featured diners have their own arrival slots.
	if day<=5 and serial<2:return false
	if serial-last_demanding < (3 if day==4 else 2):return false
	var busy=0
	for a in guests:
		if high_effort(a.id) or career.kind(a.id):busy+=1
	return busy<seats-1
func gentle():
	return career.managed and (day<=3 or career.relaxed)
func beginner_stage():
	return mini(day,2) if career.relaxed else day
func patience_floor(id):
	if not career.managed:return 0.
	var d=beginner_stage()
	if d>WAIT_FLOOR.size():return 0.
	if rush(id) or id==1:return RUSH_FLOOR[d-4] if d>=4 else WAIT_FLOOR[d-1]
	return WAIT_FLOOR[d-1]
const EXTRA=["","焦化≤5%","熟度92~100%","锅气≥55","22秒内","滑锅铺满"]
func stride():return 930./seats
func slot_at(x):return clampi(int((x-177)/stride()),0,seats-1)
func order_for(id):
	return requests.get(id,{}).get("dish",s.ORDERS[id])
func roll(id,slot=-1,fixed=false,light=false):
	# A guest keeps this ticket until they leave. No rerolls while drawing the HUD.
	var dish=s.ORDERS[id].duplicate(true)
	var sides=dish[3]
	var plain=sides.is_empty()
	var kind=invitation if career.managed else 0
	if career.managed:
		var offered=career.stock
		for k in sides.duplicate():
			if not career.on_menu(k):sides.erase(k)
		if not offered.is_empty() and sides.is_empty() and not plain:sides.append(offered[random.randi_range(0,offered.size()-1)])
		if gentle() or (id>=s.SPECIAL and not critic(id)):sides.resize(mini(1,sides.size()))
		if kind:
			dish[2]=kind==3
			dish[1]="招牌"
			if not offered.is_empty():sides.assign([offered[random.randi_range(0,offered.size()-1)]])
		if slot>=0 and not fixed and id>=s.SPECIAL:
			rotation.plan(slot,dish,kind,light)
		if offered.is_empty():dish[1]="鸡蛋炒面" if dish[2] else "鸡蛋炒饭"
	var specials=[]
	if 5 in gear and career.usable(12) and 5 not in sides:specials.append(5)
	if 6 in gear and career.usable(13) and 6 not in sides:specials.append(6)
	if not kind and (critic(id) or not career.managed) and id>=s.SPECIAL and sides.size()<3 and specials.size() and (not serial or random.randf()<.42):
		sides.append(specials[random.randi_range(0,specials.size()-1)])
	var pool=[0,1,2,3,4,5]
	if dish[2]:pool.append(9)
	if 0 in sides or 3 in sides:pool.append(6)
	if 1 in sides:pool.append(7)
	if 2 in sides or 4 in sides:pool.append(8)
	if not dish[2]:pool.append(10)
	if id==0:pool=[0,1,4,10]+([6] if 0 in sides or 3 in sides else [])
	if id==3:pool=[2,3,7]
	if id==4:pool=[1,2,6,9]
	if id==2:pool=[2,3,8,9]
	if id==5:pool=[0,1,5,6,7]
	if career.managed:
		if id>=s.SPECIAL and not critic(id):pool=[0,1,4]
		if id==2 and not (2 in sides or 4 in sides):pool.erase(8)
		if id==3 and 1 not in sides:pool.erase(7)
		if id==5:
			if 1 not in sides:pool.erase(7)
			if not (0 in sides or 3 in sides):pool.erase(6)
		if id==4 and not (0 in sides or 3 in sides):pool.erase(6)
		if gentle() and not kind:
			if beginner_stage()==1:pool=[0]
			elif beginner_stage()==2:pool=[0,1]
		if not sides.any(func(j):return career.menu_ids[j] in [0,3]):pool.erase(6)
		if not sides.any(func(j):return career.menu_ids[j]==1):pool.erase(7)
		if not sides.any(func(j):return career.menu_ids[j] in [2,4]):pool.erase(8)
		if not dish[2]:pool.erase(9)
		if dish[2]:pool.erase(10)
		if kind:pool=Trials.STYLES.slice(kind*2-2,kind*2)
	var preferred=g.seasoning.PREF[id]
	if preferred in pool:pool.append(preferred)
	if id==1 and 4 in pool:pool.erase(4)
	var last=history.get(id,-1)
	if pool.any(func(v):return v!=last):
		while last in pool:pool.erase(last)
	var style=pool[random.randi_range(0,pool.size()-1)]
	style=encore.contrast(kind,style)
	history[id]=style
	var task=0
	if not kind and not career.managed and id>=s.SPECIAL and not critic(id) and not rush(id) and id!=26 and random.randf()<minf(.55,.22+day*.05):
		task=random.randi_range(1,5)
	var trial=Trials.STYLES.slice(kind*2-2,kind*2).find(style)+kind*2-2 if kind else -1
	requests[id]={"trial":trial,"kind":kind,"dish":dish,"style":style,"task":task}
func task_ok(n):
	match n:
		1:return g.char_level<=5.
		2:return g.progress>=92. and g.progress<=100.
		3:return g.aroma>=55.
		4:return g.elapsed<=22.
		5:return g.slick>=.999
	return true

var encore
var rotation
var extra_tip
var house
var show_hits
func _init(service,game):
	s=service
	g=game
	career=preload("res://career.gd").new(self)
	encore=preload("res://encore.gd").new(self)
	rotation=preload("res://menu_rotation.gd").new(self)
	extra_tip=preload("res://extra_tip.gd").new(self)
	house=preload("res://house.gd").new(self)
	show_hits=preload("res://technique_show.gd").new(self)
	shop_view=preload("res://after_hours.gd").new(self)
	random.randomize()
var gear=[]
var perks=[]
var offers=[]
var found=[]
# No entry = unseen, 0 = performed, positive counts = qualifying days.
# Existing saves use the same numeric tag IDs and retain all mastery.
var practice={}
const STUDY_SCORE=75
const FINAL_SCORE=85
var studied_today=[]
var daily_hits=0
var training_count=0
func pressure():
	return clampi(day-1,0,9)
func needed(tag):
	return [3,4,4,5,5,4,4,3,3,4,3,5][tag]
func target():
	return 65+pressure()*2 if career.managed else 68+pressure()*3
func rush(id):
	return not gentle() and day>=2 and id in [9,10,13,25]
func critic(id):
	if gentle() or (career.managed and day==4):return false
	if career.managed and id in [17,12,26,20]:return false
	return day>=3 and id>=s.SPECIAL and not rush(id) and id!=26 and (id+day)%5<mini(3,1+int((day-3)/2.))
func premium(id):
	return day>=5 and critic(id) and (id+day)%5==0
func note_for(id):
	var n=career.kind(id)
	if n:return Trials.WISH[requests[id].trial]
	if id<s.SPECIAL:return s.ORDERS[id][4][0]
	if id==26:return "水分 34 以上  好评加 3 元"
	if rush(id):return "加急  含加价 6 元"
	if premium(id):return "品质 %d   焦化 ≤ 5%%"%target()
	if critic(id):return "品鉴客   品质 %d 分"%target()
	return ""
func goal_for(tag):
	return FINAL_SCORE if practice.get(tag,0)>=needed(tag)-1 else STUDY_SCORE
func learn(dish,pct):
	if dish.get("raw",false) or dish.tags.is_empty():return ""
	var advances=0
	var mastered=[]
	var observed=0
	var need_final=false
	var eligible=false
	for tag in dish.tags:
		if tag in found or tag in studied_today:continue
		eligible=true
		if not practice.has(tag):
			practice[tag]=0
			observed+=1
		if pct!=100 or dish.score<goal_for(tag):
			if goal_for(tag)==FINAL_SCORE:need_final=true
			continue
		studied_today.append(tag)
		practice[tag]+=1
		advances+=1
		if practice[tag]>=needed(tag):
			found.append(tag)
			fresh.append(tag)
			mastered.append(g.chef.BOOK[tag][0])
	if not eligible:return ""
	if mastered.size():return "掌握 "+"、".join(mastered)
	if advances:return "图鉴 · %d 项研习 +1"%advances
	if pct!=100 or dish.score<STUDY_SCORE:
		var goal="需匹配 100%" if pct!=100 else "需品质 %d 分"%STUDY_SCORE
		return ("发现 %d 项 · "%observed if observed else "图鉴 · ")+goal
	if need_final:return "最后一次研习需 %d 分"%FINAL_SCORE
	return ""
var xp=0
var start_xp=0
var best_dish=0
var panel=0
var shop_view
var notice=""
var picked=-1
var total_quality=0
var fresh=[]
var closed=false
var day=1
var remaining=0.
var opening_cash=0
func duration(d):
	return mini(180,maxi(130+2*(d-1),90+10*(d-1)))
func stamp(seconds):
	var n=ceili(seconds-.00001)
	return "%d:%02d"%[n/60,n%60]
func restore_progress():
	day=maxi(0,int(s.book.get_value("shop","day",1)))
	gear=s.book.get_value("v2","gear",[]).duplicate()
	seats=4 if 4 in gear or hobs()==4 else 3
	requests.clear()
	history=s.book.get_value("v27","history",{}).duplicate()
	perks=s.book.get_value("v2","perks",[]).duplicate()
	found=s.book.get_value("v2","found",[]).duplicate()
	xp=int(s.book.get_value("v2","xp",0))
	practice=s.book.get_value("v2","practice",{}).duplicate()
	studied_today=s.book.get_value("v2","studied",[]).duplicate()
func open():
	encore.reset_shift()
	rotation.reset()
	extra_tip.reset()
	reaction.clear()
	closed=false
	restore_progress()
	day=maxi(1,day)
	daily_hits=0
	house.best=0
	show_hits.reset()
	training_count=0
	start_xp=xp
	best_dish=0
	total_quality=0
	fresh=[]
	offers=[]
	picked=-1
	notice=""
	panel=0
	remaining=float(duration(day))
	finishing=false
	opening_cash=cash()
	focus=0
	response=""
	receipt=""
	last_bill={}
	if not street:street=preload("res://street.gd").new(g)
	street.reset()
	drawn.clear()
	guests.clear()
	deck.clear()
	served=0
	lost=0
	serial=0
	last_demanding=-10
	paid=false
	s.mode="order"
	s.screen=""
	s.streak=0
	if career.managed and day==1:
		# Xiao Man always orders egg fried rice, even with a single stocked side.
		if s.waves.is_empty():s.refill()
		for group in s.waves:group.erase(6)
		deck.append(6)
	# Preparation has already built this clean pan. Only stock visibility changes.
	if career.managed and g.phase=="prep" and not g.noodles and g.entered.is_empty():
		preset=-1
		for k in career.SLOTS:
			var id=g.pantry.vessel(k)
			g.vessels[id].visible=career.usable(k) and (k<12 or k in g.counter.available())
	else:clear_pan()
	s.mentor.start()
	# The day-four choice determines who owns each seat before any arrivals.
	if s.mentor.movie!="four":seat_opening()
	g.burners.open()
func seat_opening():
	# Seat numbering runs left to right. The apprentice's first customer
	# arrives immediately, even after buying the fourth seat.
	for i in seats:
		if s.mentor.split_shift():
			if day==2 and i==seats-1:continue
			arrive(seats-1 if i==0 else i-1)
		else:arrive(i)
	s.mentor.sync_seat()
func clear_pan():
	show_hits.reset()
	preset=-1
	paid=false
	g.selected.fill(false)
	g.noodles=false
	g.reset()
func arrive(slot,duo=0):
	if deck.is_empty():
		if s.waves.is_empty():s.refill()
		deck=s.waves.pop_front()
	var special=false
	for guest in guests:
		if guest.id<s.SPECIAL:special=true
	var index=-1
	for i in deck.size():
		if career.managed:
			if deck[i] in [17,12,26,20]:continue
			if day==2 and s.mentor.split_shift() and (serial<seats or not s.mentor.pair) and deck[i] in [8,11]:continue
			if not can_offer(deck[i]):continue
			if deck[i] in [3,5] and not career.on_menu(1):continue
			if deck[i]==2 and not career.on_menu(2):continue
			if deck[i]==4 and not career.on_menu(3):continue
			if deck[i]==0 and not career.on_menu(0):continue
			if deck[i]==1 and not career.on_menu(4):continue
		if special and deck[i]<s.SPECIAL:continue
		if guests.any(func(a):return a.id==deck[i]):continue
		index=i
		break
	if index<0:
		if s.waves.is_empty():s.refill()
		deck.append_array(s.waves.pop_front())
		return arrive(slot,duo)
	var id=deck.pop_at(index)
	var named=[-1,8,11][duo] if duo else s.mentor.opening_id(serial)
	if named>=0:id=named
	invitation=0
	# On easy shifts leave both front seats for regulars, with one optional VIP later.
	var invite_now=serial==2 if gentle() or day<=7 else serial%5==0
	if not gentle() and day in [6,7] and serial==6 and remaining>35.:
		invite_now=not guests.any(func(a):return career.kind(a.id)>0)
	# The automatic chef skips challenges. During a partnership the featured
	# guest follows the first window order, even with a fourth seat.
	var paired=s.mentor.split_shift()
	if paired:invite_now=serial>=seats and slot==s.mentor.my_seat()
	var regular=encore.regular(slot) if named<0 and not duo else -1
	if regular>=0:
		if invite_now and not paired:encore.postponed=serial+1
		id=regular
		invite_now=false
	elif encore.postponed>0 and serial>=encore.postponed and named<0 and not paired:
		invite_now=true
		encore.postponed=0
	if career.managed and day>=3 and invite_now:
		var n=career.featured(day) if paired or serial in [0,2] else random.randi_range(1,mini(4,day-2))
		if day==7 and serial==6:n=3
		var vip=[-1,17,12,26,20][n]
		if not (paired and requests.has(vip)) and not guests.any(func(a):return a.id==vip):
			id=vip
			invitation=n
	if invitation or high_effort(id):last_demanding=serial
	roll(id,slot,named>=0 or (serial==0 and id==6 and day==1),regular>=0)
	s.mentor.adapt(id,duo)
	if regular>=0:encore.make_regular(id)
	if career.managed:rotation.remember(slot,order_for(id))
	invitation=0
	var patience=float(74+(id*11)%16+slot*3) if day==1 else maxf(29,62+(id*7)%10-pressure()*4)
	if id<s.SPECIAL:patience=82.-pressure()*5.
	if id==1:patience=maxf(25.,48.-pressure()*3.4)
	if rush(id):patience=maxf(21.,36.-pressure()*2.)
	if critic(id):patience+=4.
	if id in [6,7,17]:patience+=8
	patience=maxf(patience,patience_floor(id))
	if 3 in perks:patience*=1.25
	if 3 in gear:patience+=5.
	if seats==4:patience+=25. if career.managed else 10.
	if career.kind(id):
		patience+=24.
		# A featured diner is optional in gentle shifts. Skipping it cannot break a streak.
		if gentle() or day==4:patience=maxf(patience,remaining)
	var entry=-slot*.34 if serial<3 else -1.55
	if guided():
		var ramp=clampf((beginner_stage()-3)/5.,0.,1.)
		var rank=serial if s.mentor.split_shift() and serial<seats else slot
		var early=-[0.,4.,12.,20.][rank] if serial<seats else -5.
		entry=lerpf(early,entry,ramp)
	if duo:entry=0.
	elif s.mentor.split_shift() and s.mentor.player_slot(slot) and serial>0:entry=-1.55
	if regular>=0:
		patience=maxf(patience,80.)
		entry=-.45
	guests.append({"duo":duo,"id":id,"left":patience,"max":patience,"time":entry,"walk":1.59 if slot!=1 else 1.38,"seat":slot,"token":serial})
	if career.managed and entry<0. and serial<seats:street.waiting.append(guests.back())
	else:street.spawn(guests.back())
	serial+=1
# The lease is charged from spendable funds, never from the gross sales counter.
const RENT_PERIOD=3
func rent_due():
	var d=day+int(closed)
	return d+posmod(-d,RENT_PERIOD)
func rent_cents(d):
	return 9000 if d<=3 else mini(24000,9000+d*1000)
func insolvent():
	return career.managed and s.book.get_value("lease","short",0)>0
func collect_rent():
	if not career.managed or day%RENT_PERIOD!=0 or day<=s.book.get_value("lease","day",0):return
	var amount=rent_cents(day)
	var shortfall=maxi(0,amount-wallet())
	s.book.set_value("lease","day",day)
	s.book.set_value("lease","short",shortfall)
	if shortfall==0:
		s.book.set_value("lease","paid",s.book.get_value("lease","paid",0)+amount)
func end_shift():
	if closed:return
	remaining=0.
	closed=true
	shop_view.reset()
	finishing=false
	s.mentor.close_night()
	collect_rent()
	s.book.set_value("shop","day",day if insolvent() else day+1)
	close_day()
	g.burners.close()

func tick(dt):
	if closed:return
	show_hits.tick(dt)
	remaining-=dt
	if remaining<.00001:
		# Only a started main course gets extra time. Never extend a second time.
		if not finishing and closing_buffer()>0. and ((not paid and g.pending(g.MAIN)) or g.burners.has_main()) and guests.any(func(a):return a.time>=a.walk+.26):
			finishing=true
			remaining+=closing_buffer()
		if remaining<.00001:
			end_shift()
			return
	extra_tip.tick()
	if finishing:
		# No new tickets, and nobody leaves while the last plate is being served.
		if not g.burners.has_main() and (g.phase=="prep" or (paid and g.clock>=reaction.until)):end_shift()
		else:street.update(dt)
		return
	for i in range(guests.size()-1,-1,-1):
		var a=guests[i]
		var wait=a.walk+.26
		a.time+=dt
		a.left-=clampf(a.time-wait,0.,dt)
		if a.left<=0:
			s.celebrate(guest_name(a.id)+" 等不及，离开了")
			street.leave(a,false)
			guests.remove_at(i)
			s.streak=0
			lost+=1
	if remaining>closing_buffer():
		for slot in seats:
			if s.mentor.hold_for_pair(slot):continue
			if not guest_at(slot):arrive(slot)
	if s.mentor.split_shift():s.mentor.sync_seat()
	elif g.burners.multiple():g.burners.assign_available()
	elif guided() and g.phase=="prep" and g.seasoning.customer()<0:
		# Suggest a waiting regular. Clicking another ticket always takes priority.
		var next=null
		for a in guests:
			if a.time<a.walk+.26 or career.kind(a.id) or s.mentor.taken(a):continue
			if not next or rotation.priority(a)<rotation.priority(next):next=a
		if next:
			focus=next.seat
			g.seasoning.marked=next.token
	street.update(dt)
func guest_at(slot):
	for guest in guests:
		if guest.seat==slot:return guest
	return null
func guest_name(id):
	if s.mentor.running and id==17 and day==3:return "退休校长"
	var n=career.kind(id)
	return ["","料理评委","颠锅迷","面馆老板","夜班厨师"][n] if n else s.ORDERS[id][0]
func recipe(id):
	var card=order_for(id)
	var toppings=PackedStringArray()
	for k in card[3]:toppings.append(g.side_name(k))
	var name="鸡蛋炒面" if card[2] else "鸡蛋炒饭"
	return name if toppings.is_empty() else name+"  ·  "+" + ".join(toppings)

# Every ticket has the same five essentials. Only the staple and extras vary.
# Consult actual contacts, never a queued input or the display name.
func has_base(k,id=-1):
	if k==g.EGG1:return g.EGG1 in g.entered or g.EGG2 in g.entered
	if k==g.MAIN and id>=0 and g.noodles!=order_for(id)[2]:return false
	return k in g.entered

func missing_base(id):
	var missing=PackedStringArray()
	for k in [g.EGG1,g.MAIN,g.SALT,g.SOY,g.ONION]:
		if not has_base(k,id):
			missing.append(("面条" if order_for(id)[2] else "米饭") if k==g.MAIN else ("鸡蛋" if k==g.EGG1 else g.pantry.ITEMS[k-5]))
	return missing

func menu_price(id):
	var card=order_for(id)
	var price=(12 if card[2] else 11) if career.managed else (16 if card[2] else 14)
	for side in card[3]:
		price+=career.COST[career.menu_ids[side]] if career.managed else [2,7,6,2,4,6,7][side]
	if id<s.SPECIAL or critic(id):price+=5
	if rush(id):price+=6
	if requests.get(id,{}).get("task",0):price+=4
	return price

func cash():
	return int(s.book.get_value("shop","cash_cents",0))
func money(cents):
	return "%.2f 元"%(cents/100.)
func quality_tip(score):
	if score<85:return 0
	return 200+(250 if 7 in perks else 0)
func pairing(wanted):
	# Allow one complementary side on a requested order, never a substitution.
	if not career.managed or wanted.size() not in [1,2] or g.selected.count(true)!=2:return []
	for j in wanted:
		if not g.selected[j]:return []
	var a=g.selected.find(true)
	var b=g.selected.rfind(true)
	if a not in career.stock or b not in career.stock:return []
	return career.Market.pair(career.menu_ids[a],career.menu_ids[b])

func pairing_hint(id):
	var wanted=order_for(id)[3]
	if not career.managed or wanted.size() not in [1,2]:return ""
	var a=career.menu_ids[wanted[0]]
	var b=career.menu_ids[wanted[1]] if wanted.size()==2 else career.Market.suggestion(a,career.draft)
	var p=career.Market.pair(a,b)
	if p.is_empty():return ""
	var prefix="可加"+career.Market.NAMES[b]+"  ·  " if wanted.size()==1 else ""
	return prefix+p[2]+"  ·  "+career.Market.GOAL[p[3]]+"  +%d 元"%(career.Market.TIP[p[3]]/100)

func bill(id,dish=null):
	if dish==null:dish=g.chef.evaluate()
	var offer=_quote(id,dish)
	if offer.pct==100 or dish.get("tags",[]).is_empty():return offer
	# A technique can complete a critic's score target. If the order still
	# fails, recompute score-sensitive goals and payment from the base only.
	return _quote(id,g.chef.without_techniques(dish))

func _quote(id,dish):
	var card=order_for(id)
	var problems=PackedStringArray()
	var matched=0
	var total=0
	var price=menu_price(id)
	var pair=pairing(card[3])
	for k in 7:
		var wants=card[3].has(k)
		var got=g.selected[k]
		if wants or got:total+=1
		if got and (wants or not pair.is_empty()):matched+=1
		elif wants!=got:problems.append(("少" if wants else "多")+g.side_name(k))
	var main=has_base(g.MAIN,id)
	if not main:problems.insert(0,"主食不符" if g.MAIN in g.entered else "少主食")
	# Salt and soy are already graded by seasoning.factor (presence, dose, timing).
	# With no extras, redistribute the side points among the three base items.
	var base=(60. if total==0 else 40.) if main else 0.
	for k in [g.EGG1,g.ONION]:
		if has_base(k):base+=20. if total==0 else 10.
		else:problems.append("少鸡蛋" if k==g.EGG1 else "少葱花")
	if total>0:base+=40.*matched/total
	var special=1.
	if id<s.SPECIAL:
		match id:
			0:special=float(g.char_level<=5.)
			1:special=clampf(1.-maxf(0.,g.elapsed-32.)/32.,0.,1.)
			2:special=float(g.sear)
			3:special=minf(1.,s.perfect/2.)
			4:special=minf(1.,s.lifts/2.)
			5:special=float(s.green)
		if special<1.:problems.append("未达标 "+card[4][0])
	if critic(id):
		var rating=dish.score
		special=minf(1.,float(rating)/target())
		if rating<target():problems.append("品质还差 %d 分"%(target()-rating))
		if premium(id) and g.char_level>5:
			special*=.72
			problems.append("焦化超过 5%")
	var task=requests.get(id,{}).get("task",0)
	if task:
		if not task_ok(task):
			special*=.36
			problems.append("未达标 "+EXTRA[task])
	var fit=g.seasoning.factor(id,problems)
	var kind=career.kind(id)
	var stages=Trials.check(g,requests[id].trial,dish.score) if kind else {"states":[],"reason":""}
	var missed=stages.reason
	if missed!="":
		problems.append(missed)
		fit*=.55+.15*stages.states.count(1)
	var pct=roundi(base*(.75+.25*special)*fit)
	if special<1.:pct=mini(pct,99)
	var streak_bonus=1.+minf(.25,s.streak*.05) if pct==100 and dish.score>=60 else 1.
	var tip=quality_tip(dish.score) if pct==100 else 0
	if id==26 and not kind and dish.score>=70 and g.wet>=34 and pct==100:tip+=300
	if id==3 and g.gold_count>=2 and pct==100 and dish.score>=75:tip+=300
	if 7 in gear and pct==100 and dish.score>=80:tip+=350
	if fit<1. or dish.raw or dish.score<60:tip=0
	var success=kind>0 and pct==100 and not dish.raw and dish.score>=70
	if kind and dish.score<70:
		problems.append("品质不足 70")
		pct=mini(95,pct)
		tip=0
	if success:tip+=(career.BONUS[kind]+(8 if career.boost(22) else 0))*100
	if career.boost(20) and pct==100 and not dish.raw:tip+=300
	var extra=career.Market.tip(pair,g) if pct==100 and fit>=1. and not dish.raw and dish.score>=60 else 0
	var finish_tip=encore.bonus(id,pct,dish)
	var surprise=extra_tip.bonus(id,pct,dish)
	var craft=house.PRIZE[house.grade(dish.score)] if career.managed and pct==100 and fit>=1. and not dish.raw else 0
	tip+=extra+finish_tip+surprise+craft
	var pay=roundi(price*pct*dish.mult*streak_bonus)+tip
	var double_pay=craft>0 and house.MEDAL in house.owned() and house.ready("double_day")
	if double_pay:pay*=2
	return {"craft":craft,"double_pay":double_pay,"surprise":surprise,"finish_tip":finish_tip,"combo":pair[2] if extra else "","extra":extra,"stages":stages.states,"kind":kind,"won":success,"pct":pct,"price":price,"pay":pay,"why":"、".join(problems),"dish":dish,"tip":tip,"chain":streak_bonus}
func deliver(slot):
	if closed or paid or g.phase!="plate":return
	if not s.mentor.player_slot(slot):
		s.celebrate("这桌归师傅，按 Enter 送给最右边")
		return
	var a=guest_at(slot)
	if not a or a.left<=0 or (DisplayServer.get_name()!="headless" and a.token not in drawn):
		s.celebrate("这位已经走了，请重新选")
		return
	if g.burners.owner(a.token)>=0:
		s.celebrate("客人已在 %d 号灶下单"%(g.burners.owner(a.token)+1))
		return
	if s.mentor.taken(a):
		s.celebrate("师傅已接手，请等右边的下一位客人")
		return
	if a.time<a.walk+.26:
		s.celebrate("等顾客点完餐再送")
		return
	var id=a.id
	var card=order_for(id)
	last_bill=bill(id)
	if s.mentor.offer_retry(a,last_bill):return
	show_hits.breakdown(id,last_bill)
	encore.remember(a,last_bill)
	if career.managed:rotation.served(card)
	s.order=id
	house.settle(a,last_bill)
	s.book.set_value("shop","cash_cents",cash()+last_bill.pay)
	var dish=last_bill.dish
	var previous_level=level()
	var gain=order_xp(last_bill.pct,dish.score)
	if last_bill.pct==100 and dish.score>=target():daily_hits+=1
	if last_bill.pct==100 and not dish.raw and career.managed:
		var record=maxi(dish.score,s.book.get_value("study","best",0))
		s.book.set_value("study","best",record)
	if last_bill.won:
		career.award(last_bill.kind)
		gain+=4
	xp+=gain
	total_quality+=dish.score
	best_dish=maxi(best_dish,dish.score)
	var before=found.size()
	var discovery=learn(dish,last_bill.pct)
	var bonus=2*(found.size()-before)
	xp+=bonus
	gain+=bonus
	store()
	s.finish(last_bill.pct==100 and dish.score>=60)
	paid=true
	served+=1
	response="%s  ·  匹配 %d%%   %s %d 分   实收 %s   经验 +%d"%[guest_name(id),last_bill.pct,dish.rank,dish.score,money(last_bill.pay),gain]
	last_bill["promoted"]=level()>previous_level
	if last_bill.promoted:response+="   升至 Lv.%d"%level()
	reaction=taste(id,last_bill)
	reaction.art=g.burners.backdrop.identity(self,id)
	reaction.seat=slot
	reaction.name=guest_name(id)
	house.cheer(reaction,last_bill)
	reaction.until=g.clock+1.66+show_hits.duration()
	last_bill["feedback"]=reaction.text
	var comment=last_bill.combo+" +"+money(last_bill.extra) if last_bill.extra else reaction.tip
	receipt=comment+"   ·   "+(discovery if discovery!="" else "%d 星   小费 %s"%[s.marks.count(true),money(last_bill.tip)])
	if last_bill.kind:receipt=encore.last().result
	if last_bill.finish_tip:receipt+="  ·  金心 +4 元"
	if last_bill.surprise:
		receipt=extra_tip.NAMES[extra_tip.code]+" +"+money(last_bill.surprise)+("  ·  金心 +4 元" if last_bill.finish_tip else "")+"  ·  "+(discovery if discovery!="" else comment)
	s.mentor.on_plate(a,last_bill)
	street.leave(a,reaction.mood>=0,true)
	guests.erase(a)
func key(k):
	if g.phase=="plate":
		if k==KEY_R or paid and k in [KEY_SPACE,KEY_E,KEY_ENTER]:
			if finishing and not g.burners.has_main():end_shift()
			else:clear_pan()
		elif k in [KEY_1,KEY_2,KEY_3,KEY_4] and k-KEY_1<seats:deliver(k-KEY_1)
		elif k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
			if not s.mentor.split_shift():focus=posmod(focus+(-1 if k in [KEY_A,KEY_LEFT] else 1),seats)
		elif k in [KEY_SPACE,KEY_ENTER,KEY_E]:deliver(focus)
		return true
	if k==KEY_R:
		if finishing and not g.burners.has_main():end_shift()
		else:clear_pan()
		return true
	if k==KEY_N and g.phase!="prep":return true
	return false
func tap(p):
	if p.y<199 and (p.x>=176 or p.y<190):
		if g.phase=="plate" and p.x>=177 and p.x<1107:deliver(slot_at(p.x))
		return true
	if p.y>=613:
		if p.x<225:g.key_down(KEY_R if paid else KEY_BACKSPACE)
		elif p.x>993:g.key_down(KEY_SPACE)
		elif g.phase=="prep":return true
		else:return false
		return true
	return false
const DARK="281b29"
const CREAM="fff2d6"
func draw():
	var ui=g.get_node("HUD/Panel")
	var prep=g.phase=="prep"
	var choose=g.phase=="plate" and not paid
	# Evaluate this plate once, then compare the same dish against each ticket.
	var shown=g.chef.evaluate() if choose else null
	var bills={}
	g.burners.backdrop.queue_line(self,ui)
	if career.managed and day<=3 and g.phase in ["prep","cook"]:house.awards(ui)
	for edge in [10,1112]:g.box(edge,10,158,169,"201521e6",20)
	g.t(10,36,158,"Esc  菜单",16)
	var shift="最后一锅" if finishing else ("轻松营业" if gentle() else "打烊倒计时")
	g.t(10,63,158,"第 %d 天 · %s"%[day,shift],14,s.GOLD)
	g.t(10,102,158,stamp(remaining),33,"ff8364" if remaining<=15. else s.MINT)
	g.t(10,132,158,"已送 %d   离开 %d"%[served,lost],15)
	if career.managed:
		var due=rent_due()
		var price=rent_cents(due)
		var danger=wallet()<price
		var displayed=wallet()-last_bill.pay+show_hits.money() if show_hits.active() else wallet()
		g.t(10,153,158,"余额 ¥%.2f"%(displayed*.01),15,s.GOLD)
		var when="今晚" if day==due else "第%d天"%due
		g.t(10,172,158,when+"房租 ¥%d"%(price/100),14,"ff9570" if danger else s.MINT)
	else:g.t(10,160,158,money(cash()-opening_cash),17,s.GOLD)
	g.t(1112,39,158,"%.1f 秒"%g.elapsed,21,s.GOLD)
	g.t(1112,68,158,"%d°C"%g.heat,22)
	g.t(1112,92,158,g.fire_text(),15,s.GOLD)
	g.t(1112,117,158,"连单 %d"%s.streak,15)
	var lv=level()
	var base=xp_floor(lv)
	var ratio=float(xp-base)/(xp_floor(lv+1)-base)
	var promoted=paid and last_bill.get("promoted",false)
	var tint=s.GOLD if promoted else s.MINT
	g.t(1112,144,158,level_progress(),16,tint)
	g.box(1130,154,122,6,"335062",3)
	if ratio>0:g.box(1130,154,maxf(5.,122.*ratio),6,tint,3)
	drawn.clear()
	for i in seats:
		var a=guest_at(i)
		if not a:continue
		var at=a.time-a.walk-.26
		if at<0:continue
		drawn.append(a.token)
		var id=a.id
		var card=order_for(id)
		var w=stride()-10
		var x=182+i*stride()
		var f=a.left/a.max
		var y=4-65*(1.-smoothstep(0.,.19,at))
		if (not choose and g.seasoning.marked==a.token) or (choose and i==focus):g.box(x-3,y-3,w+6,61,"ff9f39",17)
		g.box(x,y,w,55,["fff2d6","ffdda1","f8cefa","b4f5ff","ffbd9a"][career.kind(id)],15)
		var cx=x+w*.5
		ui.draw_colored_polygon(PackedVector2Array([Vector2(cx-13,y+53),Vector2(cx,y+63),Vector2(cx+13,y+53)]),Color(CREAM))
		pictures.thumb(g,ui,a,x,y)
		var tx=x+71
		var tw=w-77
		var title=recipe(id).replace(" + ","+").replace("  ·  "," · ")
		if seats==4 and card[3].size()>1:title=title.replace("鸡蛋炒","蛋炒").replace(" · ","·")
		pictures.text(g,ui,tx,y+22,tw,title,16 if seats==4 else 18,DARK)
		var assigned=g.burners.owner(a.token)
		if assigned>=0 and choose:
			g.t(tx,y+45,tw,"%d 号灶正在炒"%(assigned+1),15,"116451")
		elif s.mentor.taken(a):
			g.t(tx,y+45,tw,"陈师傅正在掌勺",15,"116451")
		elif choose and not s.mentor.player_slot(i):
			g.t(tx,y+45,tw,"陈师傅负责",15,"116451")
		elif choose:
			var b=bill(id,shown)
			bills[id]=b
			var offer=("完成度 %d%%  ¥%.2f"%[b.pct,b.pay*.01]) if seats==4 else ("完成度 %d%%   预计 %s"%[b.pct,money(b.pay)])
			pictures.text(g,ui,tx,y+45,tw,offer,14 if seats==4 else 16,"116451" if b.pct==100 else "b62f21")
		else:
			var p=g.seasoning.profile(id)
			var task=requests[id].task
			var request=note_for(id)
			if task:request=EXTRA[task]
			if request=="":request=p[7]
			var n=career.kind(id)
			var txt="%d元  %s · %s"%[menu_price(id),p[0],request]
			if n:txt=career.LEVEL[n]+" · "+request
			elif requests[id].get("breather",false):txt="歇口气  ·  家常就好"
			elif extra_tip.active(id):txt=p[0]+"  ·  "+extra_tip.ASK[extra_tip.code]
			if seats==4:
				txt=txt.replace(" · ","·").replace("  "," ").replace("含加价 ","+").replace("焦化 ≤ ","焦≤").replace("品质 ","品质")
				if g.font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>tw:
					txt=txt.trim_prefix("%d元 "%menu_price(id))
			pictures.text(g,ui,tx,y+45,tw,txt,14,"b62f21" if task or critic(id) or id<s.SPECIAL else "876344")
		var width=76 if seats==4 else 99
		if assigned>=0 and not choose:
			g.box(x,111,54,27,"17585bed",11)
			g.t(x,130,54,"%d 号灶"%(assigned+1),14,"aeffeb")
		g.box(x,145,width,31,"24182aea",11)
		g.t(x,166,width,str(i+1)+" "+guest_name(id),11 if seats==4 else 14)
		g.box(x+w-68,132,68,48,"24182aea",12)
		g.t(x+w-68,156,68,"%d 秒"%ceili(a.left),16,"ff8364" if f<.22 else CREAM)
		g.box(x+w-61,164,54,7,"503541",3)
		g.box(x+w-61,164,54*f,7,"fb6645" if f<.22 else "6fe4b1",3)
	draw_reaction()
	ui.draw_line(Vector2(0,196),Vector2(1280,196),Color("ffc86e"),2.)
	if g.phase=="cook":s.meter()
	var tracked=g.seasoning.customer()
	var challenge=career.kind(tracked)
	if challenge and not choose and not paid:
		Trials.draw(g,requests[tracked].trial,g.chef.evaluate().score,career.BONUS[challenge]+(8 if career.boost(22) else 0))
	if not g.burners.arranged:encore.draw_pan(tracked)
	extra_tip.draw(tracked)
	if g.phase=="plate" and (paid or g.clock-g.served_at>.85):
		var guest=guest_at(focus) if not paid else null
		var current=last_bill if paid else (bills.get(guest.id,{}) if guest else {})
		var result=current.get("dish",shown)
		var mismatch=current.get("pct",100)<100
		if not (paid and last_bill.get("craft",0)):
			g.box(26,229,218,126,"281928ed",22)
			var tally=show_hits.active()
			g.t(26,265,218,"评分中  %d 分"%show_hits.score() if tally else "%s  %d 分"%[result.rank,result.score],24,s.GOLD)
			g.t(26,299,218,"当前 ¥%.2f"%(show_hits.money()*.01) if tally else "品质 × %.2f"%result.mult,18,s.MINT)
			g.t(26,330,218,"锅气 %d   焦化 %d%%"%[g.aroma,minf(g.char_level,100.)],16)
			if paid:
				g.box(26,363,218,69,"281928ed",16)
				g.t(26,390,218,reaction.name+" · "+["不满意","还不错","好评"][reaction.mood+1],16,s.GOLD)
				g.t(26,417,218,reaction.text,mini(15,int(202./maxi(1,reaction.text.length()))),CREAM)
			elif not current.is_empty():
				g.box(26,363,218,77,"281928ed",17)
				g.t(26,393,218,"%d 号   连单 × %.2f"%[focus+1,current.chain],16,s.MINT)
				var reward=house.quote(result.score) if current.craft else "小费 + "+money(current.tip)
				if current.double_pay:reward+="  ·  实收×2"
				g.t(26,421,218,reward,16,s.GOLD)
			if career.managed and not paid and current.get("kind",0):
				g.box(26,451,218,80,"281928ed",16)
				g.t(26,480,218,"挑战成功" if current.won else "挑战还差一步",16,s.GOLD)
				g.t(26,510,218,"可以交餐" if current.won else current.why.split("、")[0],13,s.MINT)
			elif guest and extra_tip.active(guest.id):
				var add=current.get("surprise",0)
				g.box(26,451,218,80,"18584bed" if add else "281928ed",16)
				g.t(26,481,218,extra_tip.NAMES[extra_tip.code],17,s.GOLD)
				g.t(26,511,218,"加赏 +"+money(add) if add else "无加赏，可正常交餐",16,s.MINT)
			elif career.managed and not paid and not mismatch:
				g.box(26,451,218,80,"281928ed",16)
				var goal=house.grade(result.score)+1
				var next_prize="满配 · "+house.quote(house.SCORE[goal])+" (%d分)"%house.SCORE[goal] if goal<4 else "宗师火候"
				g.t(26,481,218,next_prize,15,s.GOLD)
				g.t(26,511,218,g.chef.advice(result),14,s.MINT)
		if mismatch:
			g.box(1020,215,240,41,"291a29ed",12)
			g.t(1020,242,240,"订单不符  ·  技法不加分",16,"ffb487")
		elif paid:show_hits.draw(ui)
		elif not current.is_empty() and result.tags.size():
			g.box(1020,215,240,41,"291a29ed",12)
			g.t(1020,242,240,"本锅技法 %d 项  ·  交餐打分"%result.tags.size(),16,s.GOLD)
	g.box(0,613,1280,107,"0c2131",0)
	ui.draw_line(Vector2(0,614),Vector2(1280,614),Color("69e6df"),2.)
	if g.phase=="plate":
		g.box(18,639,188,55,"66333b")
		g.t(18,675,188,"退格键  回锅" if not paid else "已交餐",18)
		g.box(1007,639,253,55,"b74123")
		g.t(1007,675,253,"空格"+" "+(("收摊" if finishing and not g.burners.has_main() else "下一锅") if paid else "送给 %d 号"%(focus+1)),20)
	else:g.draw_actions()
	if g.burners.arranged:encore.draw_pan(tracked)
	var line="熟度 %d%%    水分 %d    锅气 %d    焦化 %d%%    金心 %d"%[g.progress,g.wet,g.aroma,minf(100.,g.char_level),g.gold_count]
	var hint="点客人看要求   ·   按住 Q 撒盐 / E 淋酱油   ·   绿区松开"
	if g.seasoning.customer()>=0:
		hint="盐和酱油按落锅时的熟度算   ·   按住 Q / E，用量到绿区松开"
	if prep:
		line="月港夜市   ·   今日目标 %d 分    图鉴 %d / 12"%[target(),found.size()]
		
	elif g.phase=="plate":
		if paid:
			if show_hits.active():
				line="技术打分   ·   第 %d / %d 项"%[maxi(1,show_hits.visible_count),show_hits.rows.size()]
				hint="看这锅的拿手绝活"
				if show_hits.visible_count:
					var tag=show_hits.rows[show_hits.visible_count-1].tag
					hint=g.chef.BOOK[tag][0]+"   ·   "+g.chef.BOOK[tag][1]
			else:
				line=response
				hint=receipt if last_bill.kind or g.clock<reaction.get("until",0.) else last_bill.get("feedback","")+"  ·  "+receipt
		else:
			line=("炒面" if g.noodles else "炒饭")+("  ·  鸡蛋" if has_base(g.EGG1) else "")
			for i in 7:
				if g.selected[i]:line+=" + "+g.side_name(i)
			hint="点击顾客或按 1 / 2 / 3 / 4 交餐" if seats==4 else "点击顾客或按 1 / 2 / 3 交餐"
			if s.mentor.split_shift():hint="点击最右边的顾客或按 Enter 交餐"
			var focused=guest_at(focus)
			if focused:
				var missing=missing_base(focused.id)
				for side in order_for(focused.id)[3]:
					if not g.selected[side]:missing.append(g.side_name(side))
				if not missing.is_empty():hint="这单还缺"+"、".join(missing)+"   ·   退格回锅或按完成度交餐"
				elif g.physical_plate() and g.clock-g.served_at<1.1:hint="按住鼠标左右拖动，调整落盘位置"
	elif g.timeout>0:hint=g.note
	if challenge and g.phase!="plate":hint="左侧看三段要求 · 盐酱看实际入锅温度 · "+g.seasoning.profile(tracked)[7]
	if g.phase=="cook" and 0 in perks and g.power>.78 and g.chef.last_catch!=g.chef.used_catch and g.clock-g.chef.last_catch<.72:
		hint="焰心   ·   现在按 K 压炒，锅温 +18°C"
	if g.wind>.01 and not prep and g.phase=="cook":hint="金心松开 +12 锅气   ·   空中可蓄下一颠"
	if prep and guided() and tracked>=0:
		var who="最右边 · 你掌勺" if s.mentor.split_shift() else "%d 号客人"%(focus+1)
		line="%s   ·   %s   ·   %s"%[who,recipe(tracked),g.seasoning.profile(tracked)[0]]
	if prep and challenge and s.mentor.split_shift():hint="T 看示范   ·   H 请师傅接手   ·   "+g.seasoning.profile(tracked)[7]
	if prep and not challenge:
		hint="按住 Z 倒油，绿区松开   ·   X 蛋   C 葱   F 饭   G 面"
		hint+="   ·   Q 盐   E 酱油" if career.managed and day<=3 else "   ·   拖配菜入锅"
		if tracked>=0 and day>=2:
			var bonus=pairing_hint(tracked)
			if bonus!="":hint=bonus
		if g.mouse_cook.dragging>=0:hint="拖进锅里下料   ·   原地长按可换位   ·   右键取消"
	if g.burners.multiple() and g.phase!="plate" and not challenge and g.wind<=.01 and g.timeout<=0:
		hint="点锅或按 1–%d 选灶   ·   拖入任一锅   ·   滚轮调火   V 保温"%g.burners.pans.size()
	if g.phase=="cook" and g.MAIN in g.entered and g.wind<=.01 and g.seasoning.next_pour(tracked)>=0 and (not challenge or g.seasoning.holding in [0,1]):
		hint=g.seasoning.schedule(tracked)+"   ·   按住 Q / E，绿区松开"
	if g.clock<s.until and s.msg!="" and not paid and not hint.begins_with("焰心"):hint=s.msg
	if finishing and not paid:
		hint="最后一锅   ·   客人会等你，倒计时结束前记得交餐"
	elif closing_buffer()>0. and remaining<=LAST_CALL and not paid and g.phase!="plate":
		hint="打烊前下好主食，最后一锅可多用 %d 秒"%int(closing_buffer())
	elif remaining<=12. and not paid and g.phase!="plate":
		hint="还有 %d 秒打烊，交到客人手里才算收入"%ceili(remaining)
	if not g.burners.arranged or g.seasoning.holding<0:
		if not g.burners.arranged or not challenge or g.phase!="cook":
			g.t(212,656,785 if g.phase=="plate" else 635,line,19,s.GOLD)
		if encore.table_tip!="":hint=encore.table_tip
		g.t(212,697,785 if g.phase=="plate" else 635,hint,17,s.MINT)


const TALENTS=[
	["焰心","完美接锅 +8 锅气，接着按 K 升温"],
	["铲上功夫","铲炒加速增香，短按 K 横铲推散"],
	["快手备菜","拿料和倾倒速度提高 25%"],
	["熟客满堂","顾客耐心增加 25%"],
	["锁鲜","食材最佳口感时间延长 35%"],
	["火中取栗","每次完美接锅减少 4 点焦化"],
	["融会贯通","每项组合加 2.4 分，合计上限 10"],
	["回头客","满配好评单多收 2.50 元小费"]
]
const SHOP=[
	["养锅油石","少降温，焦化减慢 25%",125,1],
	["薄刃锅铲","翻炒时加快主食成熟",285,3],
	["旋转料架","拿料速度提高 15%",465,5],
	["候餐茶水","顾客多等 5 秒",390,4],
	["扩建 · 双人长凳","接客位和备菜位各 +1，耐心 +25秒",245,2],
	["食材 · 甜玉米","新增玉米订单，每份 +6元",105,1],
	["食材 · 青豌豆","新增豌豆订单，每份 +7元",165,2],
	["扩建 · 招牌灯箱","满配 80 分起，小费 +3.5元",360,4],
	["双头灶","回温快 50% · 第 5 天起双锅同炒",180,2]
]
# Slots 0..2 keep their original IDs in older saves. After the first week
# each purchased tool has a second tier in the same shop position.
const MASTER=[
	["二阶 · 蓄热铁锅","配菜入锅降温减半",490,5],
	["二阶 · 弧口锅铲","每次有效铲炒多 2 点锅气",565,6],
	["二阶 · 定量料架","调味绿区拓宽 40%",680,7]
]
# Slot 8 follows the original three second-tier IDs in the save and atlas.
const DOUBLE_BURNER=11
const TRIPLE_BURNER=12
const QUAD_BURNER=13
const STOVES=[
	["三头灶","第三口锅 · 独立火力和保温",320,3],
	["四头灶","四锅同炒 · 可同时接四桌",460,4]
]
func hobs():
	if DOUBLE_BURNER not in gear:return 1
	if TRIPLE_BURNER not in gear:return 2
	return 4 if QUAD_BURNER in gear else 3
func offer(slot):
	if slot==8:
		if day<5 or hobs()==1:return DOUBLE_BURNER
		if day<7 or hobs()==2:return TRIPLE_BURNER
		return QUAD_BURNER
	if day>=8 and slot in [0,1,2] and slot in gear:return slot+8
	return slot
func goods_for(id):
	if id==DOUBLE_BURNER:return SHOP[8]
	if id in [TRIPLE_BURNER,QUAD_BURNER]:return STOVES[id-TRIPLE_BURNER]
	return MASTER[id-8] if id>=8 else SHOP[id]
# Cumulative XP is the save format. Existing cooks keep all points.
const FIRST_PROMOTION=24
const SECOND_PROMOTION=72
const LEVEL_STEP=60
func order_xp(match_pct,quality):
	return roundi(clampf(match_pct*.01,0.,1.)*(3.+clampf(quality,0.,100.)*.07))
func level():
	if xp<FIRST_PROMOTION:return 1
	if xp<SECOND_PROMOTION:return 2
	return 3+int((xp-SECOND_PROMOTION)/float(LEVEL_STEP))
func xp_floor(lv):
	if lv<2:return 0
	if lv==2:return FIRST_PROMOTION
	return SECOND_PROMOTION+(lv-3)*LEVEL_STEP
func level_progress():
	var lv=level()
	var base=xp_floor(lv)
	return "Lv.%d   %d/%d"%[lv,xp-base,xp_floor(lv+1)-base]
func wallet():
	return cash()-int(s.book.get_value("v2","spent",0))-int(s.book.get_value("lease","paid",0))
func store():
	s.book.set_value("v27","history",history.duplicate())
	s.book.set_value("v2","studied",studied_today)
	for key in ["gear","perks","xp","found","practice"]:
		s.book.set_value("v2",key,get(key))
func close_day():
	training_count=studied_today.size()
	studied_today=[]
	if career.managed:
		career.restore()
		career.scroll=0
		career.picked_name=""
		store()
		persist_close()
		return
	if day%7==0:perks.clear()
	var pool=range(TALENTS.size())
	for i in perks:pool.erase(i)
	pool.shuffle()
	offers=pool.slice(0,3)
	store()
	persist_close()
func persist_close():
	var data={"training_count":training_count}
	for key in ["day","served","lost","offers","picked","opening_cash","best_dish","total_quality","start_xp","fresh","daily_hits"]:
		data[key]=get(key)
	if career.managed:
		data["study"]=career.picked_name
		data["wins"]=career.wins
	s.book.set_value("v2","night",data)
	s.save()
func resume_night():
	var data=s.book.get_value("v2","night",{})
	if data.is_empty():return false
	for key in ["day","served","lost","offers","picked","opening_cash","best_dish","total_quality","start_xp","fresh","daily_hits"]:
		if data.has(key):set(key,data[key])
	training_count=data.get("training_count",-1)
	career.picked_name=data.get("study","旧版已领悟")
	career.wins=data.get("wins",0)
	career.scroll=0
	for key in ["gear","perks","found"]:set(key,s.book.get_value("v2",key,[]).duplicate())
	xp=int(s.book.get_value("v2","xp",0))
	practice=s.book.get_value("v2","practice",{}).duplicate()
	studied_today=[]
	s.mode="order"
	s.screen=""
	closed=true
	shop_view.reset(true)
	remaining=0.
	panel=0
	notice=""
	g.reset()
	g.get_node("HUD/Panel").queue_redraw()
	return true
func pick(i):
	if career.managed:career.pick(i);return
	if picked>=0 or i<0 or i>=offers.size():return
	picked=offers[i]
	perks.append(picked)
	notice="已学会「"+TALENTS[picked][0]+"」   ·   下次开摊生效"
	store()
	persist_close()
func buy(slot):
	if insolvent():return
	if not closed or slot<0 or slot>=SHOP.size():return
	var i=offer(slot)
	if i in gear:return
	if career.managed and day<3 and i in [5,6]:
		notice="第 3 晚开放选购"
		return
	var goods=goods_for(i)
	if level()<goods[3]:notice="厨师等级不足";return
	if wallet()<goods[2]*100:notice="余额不足，还差 "+money(goods[2]*100-wallet());return
	gear.append(i)
	s.book.set_value("v2","spent",int(s.book.get_value("v2","spent",0))+goods[2]*100)
	store()
	if career.managed:career.restore()
	s.save()
	notice=goods[0]+" 已永久升级"
func pending_study():
	return career.can_study() if career.managed else picked<0
func incomes():
	# A purchase changes spent, not cash. Never subtract gross receipts.
	var tonight=maxi(0,cash()-opening_cash)
	var data=s.book.get_value("chen","summary",[])
	var share=clampi(data[3],0,tonight) if data.size()>=4 and data[0]==day else 0
	return [share,tonight-share]

func advance():
	if not closed or insolvent():return
	if pending_study() and (not career.managed or not shop_view.preview()):
		shop_view.show_options()
		return
	var previous=s.book.get_value("v2","night",{})
	s.book.set_value("v2","night",{})
	if not s.save():
		s.book.set_value("v2","night",previous)
		notice="无法保存，请检查磁盘空间"
		shop_view.toast_left=3.
		return
	s.board(career.managed)

func closed_key(k):
	shop_view.key(k)
func closed_click(p):
	shop_view.click(p)
func shop_rect(i):
	return shop_view.shop_rect(i)
func draw_book():
	for i in g.chef.BOOK.size():
		var x=112+531*(i%2)
		var y=196+52*int(i/2.)
		var known=i in found
		var seen=known or i in practice
		var goal=needed(i)
		var n=goal if known else practice.get(i,0)
		var ink=s.MINT if known else (s.GOLD if seen else "b1c9d7")
		var state="待发现"
		if known:state="已掌握"
		elif seen:state=("已发现" if n==0 else "研习中")+"   %d / %d 天"%[n,goal]
		if seen and not known and goal_for(i)==FINAL_SCORE:state="待考核   %d / %d 天"%[n,goal]
		g.box(x,y,514,49,"14524e" if known else ("563b30" if seen else "23394b"),13)
		g.t(x+4,y+21,99,g.chef.BOOK[i][0],17,ink)
		g.t(x+255,y+21,155,state,15,ink)
		for slot in goal:
			g.box(x+411+slot*18,y+12,14,7,ink if slot<n else "291d2b",3)
		g.t(x+6,y+41,501,g.chef.BOOK[i][1] if seen else g.chef.CLUES[i],14,CREAM if seen else "abbfcd")

func summary():
	shop_view.draw()

# Short spoken reactions and a separate cooking tip for the till.
func taste(id,b):
	var dish=b.dish
	var main="面" if g.noodles else "饭"
	var salt=g.SALT in g.entered
	var soy=g.SOY in g.entered
	var variants=(id+served+day)%2
	var text=""
	var tip=""
	var mood=-1
	var raw=g.chef.raw_item()
	if raw!="":
		text=raw+"还没熟，能再炒一会儿吗？"
		tip=raw+"没熟透，先下锅或延长翻炒"
	elif g.progress<85:
		text=main+"没熟，咬着还有硬芯。"
		tip="主食至少炒到 85% 再出锅"
	elif g.char_level>10:
		text=[main+"都焦了，吃着有点苦。","糊味太重，这"+main+"不好吃。"][variants]
		tip="早点翻面，锅温过高时降一档火"
	elif not has_base(g.EGG1):
		text="我这份怎么没吃到鸡蛋呀？"
		tip="按 X 打蛋，至少一颗"
	elif not salt and not soy:
		text="忘放盐和酱油了？颜色也淡。"
		tip=b.why
	elif not salt:
		text="没放盐呀，吃起来太淡了。"
		tip="熟度 "+g.seasoning.range_text(g.seasoning.limits(id,0))+" 放盐，按 Q 到绿区松手"
	elif not soy:
		text="没放酱油？颜色不好看呀。"
		tip="熟度 "+g.seasoning.range_text(g.seasoning.limits(id,1))+" 淋酱油，按 E 到绿区松手"
	elif not has_base(g.ONION):
		text="少了葱花，闻着差点香味。"
		tip="按 C 撒葱，七成熟后更香"
	elif g.seasoning.problem(id,5)!="" or g.seasoning.problem(id,6)!="":
		var k=5 if g.seasoning.problem(id,5)!="" else 6
		var issue=g.seasoning.problem(id,k)
		text=issue+"，香味没出来。"
		if issue.ends_with("过量"):text=issue+"，太咸了！"
		if issue.ends_with("太少"):text=issue+("，味道好淡。" if k==5 else "，颜色太浅。")
		tip=b.why
		if issue.ends_with("早了") or issue.ends_with("晚了"):
			tip=g.seasoning.ACTION[k-g.SALT]+"，落锅熟度要在 "+g.seasoning.range_text(g.seasoning.limits(id,k-g.SALT))
	elif g.seasoning.oil_issue()!="":
		text="油有点少，吃着发干。" if g.seasoning.oil_level()<0 else "油放多了，吃起来有点腻。"
		tip="按住 Z 倒油，绿区松开"
	elif not g.seasoning.technique(id):
		text="我想要"+g.seasoning.profile(id)[0]+"的，下次试试？"
		tip=b.why
	elif b.get("kind",0)>0 and not b.won:
		text=["","离精品还有一点距离。","这锅还差点功夫。","这锅面要润些，口感再弹一点。","还差点锅气！"][b.kind]
		tip=b.why
	elif b.get("won",false):
		text=["","这份配得上金筷！","漂亮！星勺归你了。","面条弹牙，一点儿也不干！","这口锅气，香！"][b.kind]
		mood=1
		tip="挑战成功 · "+career.LEVEL[b.kind]
	elif b.pct<100:
		text="我点的好像不是这份呀。"
		if b.why.contains("主食不符"):text="我点的是"+("炒面" if order_for(id)[2] else "炒饭")+"呀！"
		elif b.why.begins_with("少"):text="我那份还少了"+b.why.split("、")[0].substr(1)+"呀。"
		elif b.why.begins_with("未达标"):text="说好的手艺，没看够呀！"
		elif b.why.begins_with("品质"):text="还差点火候，再练练吧。"
		tip=b.why
	elif g.progress>105:
		text="炒得有点久，"+main+"太干了。"
		tip="熟度接近 95% 就准备出锅"
	elif g.chef.state.has(8) and g.chef.texture(8)<.85:
		text="虾仁有点老，嚼着费劲。"
		tip="虾仁可以晚一点下锅"
	elif dish.score<60:
		text="这口不好吃，味道不对。"
		tip=dish.why
	elif g.mix<2:
		text="这边淡，那边咸，没炒匀吧？"
		tip="多翻几铲，让调味更均匀"
	elif g.aroma<40:
		text="味道不错，再香点就好了。"
		tip="旺火快炒或抓准时机颠锅"
		mood=0
	else:
		mood=1
		if id==3 and g.gold_count>=2:text="%d 次金心！这锅气，够劲！"%g.gold_count
		elif id==1 and g.elapsed<=21:text="来得真快，赶上这趟了！"
		elif g.chef.state.has(8) and g.chef.texture(8)>.92:text="虾仁弹牙，火候刚刚好！"
		elif g.noodles:text="面条滑溜，还有股焦香！"
		elif soy and g.sear:text="这股酱香，隔街都闻到了！"
		elif g.chef.coated:text="饭粒裹着蛋，越嚼越香！"
		else:text=["好吃！明天还来你这儿。","香得很，再来一碗！"][variants]
		tip="顾客喜欢这份"+("炒面" if g.noodles else "炒饭")
	if b.pct<100 and tip!=b.why:tip+=" · "+b.why
	return {"text":text,"tip":tip,"mood":mood}

func draw_reaction():
	if reaction.is_empty() or g.clock>=reaction.until:return
	var x=182+stride()*reaction.seat
	var width=stride()-10
	var mood=reaction.mood
	var accent=["c64728","996011","0a7258"][mood+1]
	var bg=["ffe0ca","fff1c8","c6f7df"][mood+1]
	var y=5-60*smoothstep(reaction.until-.17,reaction.until,g.clock)
	g.box(x,y,width,57,bg,15)
	var ui=g.get_node("HUD/Panel")
	ui.draw_colored_polygon(PackedVector2Array([Vector2(x+width*.5-14,y+56),Vector2(x+width*.5,y+65),Vector2(x+width*.5+14,y+56)]),Color(bg))
	g.t(x,y+21,width,reaction.name+"  ·  "+["不满意","还不错","好评"][mood+1],15,accent)
	g.t(x,y+45,width,reaction.text,13 if seats==4 else 17,DARK)

