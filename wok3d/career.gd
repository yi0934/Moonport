extends RefCounted
var l
var s
var g
var managed=false
var relaxed=false
var stock=[]
var known=[]
var draft=[]
var tokens=[]
var wins=0
var scroll=0
var wait_note=""
var tomorrow=1
var picked_name=""
const STUDY_PERIOD=3
const STARTERS=[0,3]
const SLOTS=[3,4,5,6,7,12,13]
const Market=preload("res://market_food.gd")
const COST=Market.COST
var menu_ids=[0,1,2,3,4,5,6]
var models={}
func model(slot):
	var id=menu_ids[slot]
	if not models.has(id):models[id]=Market.build(id)
	return models[id]
func on_menu(id):
	return id in stock and menu_ids[id]==id
func configure(ids):
	# Persist catalog IDs, keep stable bowl/drag IDs during a whole shift.
	var mapping=[0,1,2,3,4,5,6]
	var free=[0,3,2,4,1]
	for k in ids:free.erase(k)
	for k in ids:
		if k<7:continue
		var best=2 if k in Market.EARLY else (0 if k in Market.LATE else 4)
		var slot=best if best in free else free[0]
		mapping[slot]=k
		free.erase(slot)
	stock=[]
	for k in ids:stock.append(mapping.find(k))
	if menu_ids==mapping:return
	menu_ids=mapping
	g.chef.specs=g.chef.FOOD.duplicate()
	for j in 5:
		if mapping[j]>=7:g.chef.specs[g.SIDE_IDS[j]]=Market.PROFILE[mapping[j]-7]
	if s.mentor and s.mentor.stage:
		var supplies=s.mentor.stage.supplies
		for slot in supplies.keys():
			if slot in SLOTS:
				supplies[slot][0].queue_free()
				supplies[slot][1].queue_free()
				supplies.erase(slot)
const LEVEL=["街坊","精品","表演","炒面","猛火"]
const BADGE=["","金筷","星勺","霜花","赤焰"]
const BONUS=[0,12,18,23,26]
const LABEL=["食材研究","手法训练","厨艺研习"]
const SKILLS=[[0,1,2,5],[4,6,7,3]]
func _init(line):
	l=line
	g=l.g
	s=l.s
func restore():
	tokens=s.book.get_value("study","tokens",[]).duplicate()
	tomorrow=maxi(1,s.book.get_value("shop","day",1))
	relaxed=tomorrow>3 and s.book.get_value("study","relaxed",false)
	wait_note=""
	known=[]
	draft=[]
	# The first three services deliberately have no optional ingredients.
	if tomorrow<=3:return
	var saved=s.book.get_value("study","stock",STARTERS)
	for k in STARTERS:
		if tomorrow>=Market.FIRST_DAY[k]:known.append(k)
	for k in s.book.get_value("study","food",[]):
		if k in [1,2,4] and not k in known:known.append(k)
	var gear=s.book.get_value("v2","gear",[])
	if 5 in gear:known.append(5)
	if 6 in gear:known.append(6)
	for k in range(7,Market.NAMES.size()):
		# Preserve an existing later-game basket from the older schedule.
		if tomorrow>=Market.FIRST_DAY[k] or k in saved:known.append(k)
	for k in saved:
		if k in known and k not in draft and draft.size()<capacity():draft.append(k)
	if draft.is_empty():draft=[0]
func capacity():
	return 5 if 4 in s.book.get_value("v2","gear",[]) else 4
func save_plan():
	var old_stock=s.book.get_value("study","stock",stock).duplicate()
	var old_pace=s.book.get_value("study","relaxed",false)
	s.book.set_value("study","stock",draft.duplicate())
	s.book.set_value("study","relaxed",relaxed)
	if not s.save():
		s.book.set_value("study","stock",old_stock)
		s.book.set_value("study","relaxed",old_pace)
		restore()
		wait_note="未保存，请检查磁盘空间"
		return false
	wait_note=""
	return true
func toggle(k):
	if not l.closed or not managed or l.insolvent():return false
	if k not in known:
		wait_note="还没解锁 · "+source(k)
		return false
	if k in draft:
		if draft.size()==1:
			wait_note="至少留一种配菜"
			return false
		draft.erase(k)
	elif draft.size()>=capacity():
		wait_note="菜篮已满，先取出一种"
		return false
	else:draft.append(k)
	return save_plan()
func toggle_pace():
	if not l.closed or not managed or tomorrow<=3:return false
	relaxed=not relaxed
	return save_plan()
func prepare():
	# The counter has already saved tomorrow's selection. A morning save,
	# including a pre-counter save, can therefore go straight to service.
	l.closed=false
	s.mode="free"
	s.screen=""
	configure(draft)
	if g.station_menu!=menu_ids or g.previous_slots!=g.counter.places() or g.noodles or g.phase!="prep" or not g.entered.is_empty():
		g.noodles=false
		g.reset()
	s.book.set_value("study","stock",draft.duplicate())
	s.book.set_value("study","relaxed",relaxed)
	var new_story=s.book.get_value("shop","day",1)==0
	if new_story:s.book.set_value("shop","day",1)
	if not (new_story and s.mentor.enabled) and not s.save():
		s.menu()
		s.screen="load"
		s.home.message="暂时无法保存，请检查磁盘空间后再试"
		return
	wins=0
	l.open()
	g.get_node("HUD/Panel").queue_redraw()
func source(k):
	if k in STARTERS or (k>=7 and k<Market.NAMES.size()):return "第 %d 天到货"%Market.FIRST_DAY[k]
	if k in [5,6]:return "夜市商店"
	return "每三晚研究"
func usable(k):
	return not managed or s.mode!="order" or k not in SLOTS or SLOTS.find(k) in stock
func featured(d):
	if d<3:return 0
	return 1+(d-3)%4
func study_foods():
	var ids=[]
	for k in [1,2,4]:
		if k not in known:ids.append(k)
	return ids
func choices():
	var food=[]
	for k in study_foods():food.append([10+k,g.NAMES[k],"可带上摊位，订单加 %d 元"%COST[k]])
	if food.is_empty():food=[[20,"当季直采","明天每份满配订单多收 3 元"]]
	var list=[food[scroll%food.size()]]
	for i in 2:
		var branch=[21+i,["快火练习","名厨品鉴"][i],["明天高抛接锅多 6 锅气","明天挑战成功额外 +8 元"][i]]
		for k in SKILLS[i]:
			if k not in l.perks:
				branch=[k,l.TALENTS[k][0],l.TALENTS[k][1]]
				break
		list.append(branch)
	return list
func study_night():
	return l.closed and l.day>0 and l.day%STUDY_PERIOD==0
func next_study():
	return l.day+STUDY_PERIOD-l.day%STUDY_PERIOD
func can_study():
	return managed and study_night() and l.picked<0 and not l.insolvent()
func pick(i):
	if i not in [0,1,2] or not can_study():return
	var choice=choices()[i]
	var n=choice[0]
	if n<8:l.perks.append(n)
	elif n<20:
		var saved=s.book.get_value("study","food",[]).duplicate()
		saved.append(n-10)
		s.book.set_value("study","food",saved)
		known.append(n-10)
	else:
		s.book.set_value("study","boost",[l.day+1,n])
	l.picked=i
	picked_name=choice[1]
	l.notice="已完成"+LABEL[i]+"   ·   "+picked_name
	l.store()
	l.persist_close()
func boost(n):
	return managed and (s.mode=="order" or l.encore.replay>=0) and s.book.get_value("study","boost",[])==[l.day,n]
func kind(id):
	return l.requests.get(id,{}).get("kind",0)
func award(n):
	wins+=1
	if BADGE[n] not in tokens:
		tokens.append(BADGE[n])
		s.book.set_value("study","tokens",tokens.duplicate())

