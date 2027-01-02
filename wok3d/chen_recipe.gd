extends RefCounted
# Slots are the same draggable items as pantry.gd, never vessel indices.
const Food=preload("res://dish_visuals.gd")
const Market=preload("res://market_food.gd")
const Pantry=preload("res://pantry.gd")
const Season=preload("res://season.gd")
const SIDE_SLOT=[3,4,5,6,7,12,13]
static func from_guest(line,guest):
	var id=guest.id
	var card=line.order_for(id)
	var sides=card[3].duplicate()
	var price=line.menu_price(id)
	return {"menu":line.career.menu_ids.duplicate(),"token":guest.token,"id":id,"price":price,"noodle":card[2],"sides":sides,
		"side":sides[0] if not sides.is_empty() else -1,"egg":true,"style":line.requests[id].style,
		"trial":line.requests[id].trial,"who":line.guest_name(id),"title":line.recipe(id)}

static func heat(job,p):
	if job.get("trial",-1)==2 and p<40.:return 2
	if job.get("trial",-1)==1 and p<27.:return 2
	# The gold catches advance doneness too. Leave enough heat for both
	# high catches but save the last few percent for the scallion action.
	if job.get("trial",-1)==2 and p>=70.:return 0
	if job.get("trial",-1)==3 and p>=71.5:return 0
	if p>=81:return 1
	if job.get("trial",-1)==0:return 3
	return 3 if job.style in [2,3,8] else 2

static func tosses(job):
	if job.get("trial",-1) in [2,3]:return 3
	if job.get("trial",-1) in [0,1] or job.style in [1,4,9] or job.get("id",-1)==0:return 0
	if job.style==3 or job.get("id",-1)==3:return 3
	if job.style==0 and job.egg and job.sides.is_empty():return 0
	return 1

# The two gold trials split the chain at actual seasoning contacts.
static func toss_goal(job,salted,sauced):
	var trial=job.get("trial",-1)
	if trial==2:return 3 if sauced else (2 if salted else 1)
	if trial==3:return 3 if sauced else 0
	return tosses(job)

static func insert(list,slot,at,reason):
	list.append({"slot":slot,"at":at,"why":reason,"name":Pantry.ITEMS[slot]})

static func needs_sear(job,slot):
	var j=SIDE_SLOT.find(slot)
	return j>=0 and job.get("menu",[0,1,2,3,4,5,6])[j] in Market.EARLY

static func item_name(job,slot):
	var j=SIDE_SLOT.find(slot)
	return Market.NAMES[job.menu[j]] if j>=0 and job.has("menu") else Pantry.ITEMS[slot]

static func plan(job):
	var menu=job.get("menu",[0,1,2,3,4,5,6])
	var list=[]
	var style=job.style
	var sides=Food.sides(job)
	var trial=job.get("trial",-1)
	var taste=Season.TYPES[style]
	insert(list,10,-1,"先让油铺开，食材才不容易粘住。")
	for j in sides:
		if menu[j] in Market.EARLY:insert(list,SIDE_SLOT[j],-1,"肉先下锅，煎出香味再放主食。")
	if job.egg:insert(list,11,-1,"趁蛋液还没凝固就下饭。" if style==10 else "蛋液稍定形，用铲子把蛋推散。")
	insert(list,9 if job.noodle else 8,-1,"先把面铺开，顺着锅底挑松。" if job.noodle else ("让蛋液裹住米饭，再轻轻推散。" if style==10 else "先压散饭团，再从锅底翻起来。"))
	var late=[]
	for j in sides:
		if menu[j] in Market.EARLY:continue
		if menu[j]==1:insert(late,4,20 if style==7 else 5,"虾仁后下，炒到变色再翻匀。")
		elif menu[j] in Market.LATE:insert(late,SIDE_SLOT[j],40 if style==6 else 24,"晚一点下锅，保留口感。")
		else:insert(late,SIDE_SLOT[j],12,"翻进主食里，让小颗粒均匀受热。")
	# On timed sauce challenges the post-salt window is too short for
	# another trip to the counter. Fold the single garnish in earlier.
	if trial in [1,2,3]:
		for part in late:part.at=43 if trial==1 and part.slot in [3,6] else 5
	var salt_at=[26,19,21,15][trial] if trial in [0,1,2,3] else taste[3]+2
	var soy_at=[51,39,42,36][trial] if trial in [0,1,2,3] else taste[5]+1
	insert(late,0,salt_at,"盐要翻匀，留意实际入锅时的熟度。")
	insert(late,1,soy_at,"锅温过 220°C 再淋酱油。" if style==2 else "酱油沿锅边淋下去，翻匀上色。")
	insert(late,2,70,"七成熟后撒葱，留住葱香。")
	late.sort_custom(func(a,b):return a.at<b.at)
	list.append_array(late)
	for part in list:part.name=item_name(job,part.slot)
	return list

static func gesture(slot):
	if slot==10:return "oil"
	if slot==11:return "egg"
	if slot in [8,9]:return "main"
	if slot==0:return "salt"
	if slot==1:return "soy"
	if slot==2:return "onion"
	return "side"
