extends RefCounted

# Optional requests are drawn during cooking, never when rendering or
# comparing prices. One chance per guest and per pan, including a restart.
enum {HOT, COOL, SPRING, SHOW, LIFT, SWING}
const NAMES=["锅边酱香","清爽收尾","一把鲜葱","空中接力","弹面加挑","先缓后猛"]
const PAY=[400,300,400,500,500,600]
const ASK=["想闻点酱香！","别太烫，马上吃","葱香留到最后","让我看看身手！","面再弹一点！","低温盐，热锅酱"]
var l
var g
var rng=RandomNumberGenerator.new()
var rolls={}
var recent=[]
var skip=false
var token=-1
var code=-1
var born=0.

func _init(line):
	l=line
	g=l.g

func reset():
	rng.seed=l.random.randi()
	rolls.clear()
	recent.clear()
	skip=false
	clear_pan()

func clear_pan():
	token=-1
	code=-1

func choices(id):
	var result=[COOL,SPRING,HOT]
	if l.day>=2:
		if g.noodles:result.append(LIFT)
		else:result.append(SHOW)
	if l.day>=4 and not g.pending(g.SALT):result.append(SWING)
	if g.pending(g.SOY):return []
	if g.pending(g.ONION):result.erase(SPRING)
	# Avoid extra pay for an existing requirement or a conflicting step.
	var style=l.requests[id].style
	if style==2:result.erase(HOT)
	if style==5:result.erase(SPRING)
	if style==9:result.erase(LIFT)
	if style==3:result.erase(SHOW)
	if l.day==1:result.erase(HOT)
	return result

func roll(id):
	var pool=choices(id)
	if pool.is_empty():return -1
	# A missed draw improves the next odds. Leave quiet orders in between.
	if not skip and not recent.is_empty() and rng.randf()<.46:
		skip=true
		return -1
	skip=false
	for i in range(recent.size()-1,-1,-1):
		if pool.size()>1:pool.erase(recent[i])
	var pick=pool[rng.randi_range(0,pool.size()-1)]
	recent.append(pick)
	if recent.size()>3:recent.pop_front()
	return pick

func tick():
	if token>=0 or not l.career.managed or l.closed or l.paid or g.phase!="cook":return
	if g.MAIN not in g.entered or g.progress<11. or g.progress>28.:return
	var id=g.seasoning.customer()
	if id<0 or id<l.s.SPECIAL or l.career.kind(id) or l.critic(id) or l.rush(id):return
	var a=l.encore.diner(id)
	if not a or a.time<a.walk+.26 or a.get("duo",0) or not l.s.mentor.player_slot(a.seat) or l.s.mentor.taken(a):return
	if l.requests[id].get("breather",false) or g.noodles!=l.order_for(id)[2]:return
	if id==6 and l.day<=3 and a.token==0:return
	token=a.token
	if not rolls.has(token):rolls[token]=roll(id)
	code=rolls[token]
	if code<0:return
	born=g.clock
	l.s.celebrate(l.guest_name(id)+"  ·  "+ASK[code]+"  +%d 元"%(PAY[code]/100))

func active(id):
	if code<0 or id<0:return false
	var a=l.encore.diner(id)
	return a!=null and a.token==token and not l.s.mentor.taken(a)

# Re-evaluate from the recorded contact data, including after undo or reheat.
# -1 means missed, 0 still possible, 1 achieved provisionally.
func status():
	var salt=g.chef.checkpoints.get(g.SALT,{})
	var soy=g.chef.checkpoints.get(g.SOY,{})
	match code:
		HOT:
			if not soy.is_empty():return 1 if soy.t>=235. else -1
		COOL:
			return 1 if g.heat<=185. else 0
		SPRING:
			if g.ONION in g.entered:
				var p=g.seasoning.contact.get(g.ONION,-1.)
				return 1 if p>=83. and p<=94. else -1
			if g.progress>94.:return -1
		SHOW:
			if not soy.is_empty():return 1 if not salt.is_empty() and soy.gold>salt.gold and soy.p>salt.p else -1
			if not salt.is_empty() and g.gold_count>salt.gold:return 1
		LIFT:
			if not soy.is_empty() and g.service.lifts>soy.lifts:return 1
		SWING:
			if not salt.is_empty() and salt.t>190.:return -1
			if not soy.is_empty():return 1 if not salt.is_empty() and soy.t>=230. and soy.p>salt.p else -1
	return 0

func bonus(id,pct,dish):
	if code<0 or pct!=100 or dish.raw or dish.score<60 or l.closed or l.paid:return 0
	return PAY[code] if active(id) and status()==1 else 0

func hint():
	var salt=g.SALT in g.entered
	var soy=g.SOY in g.entered
	match code:
		HOT:return "升到 235°C 再淋酱"
		COOL:return "降到 185°C 再出锅"
		SPRING:return "熟度 83–94% 撒葱"
		SHOW:return "接一次金心再淋酱" if salt else "盐和酱之间接金心"
		LIFT:return "上滑挑面再放下" if soy else "淋酱后挑面一次"
		SWING:return "升到 230°C 再淋酱" if salt else "先降至 190°C 放盐"
	return ""

func draw(id):
	if g.phase!="cook" or not active(id):return
	var state=status()
	var t=smoothstep(0.,.26,g.clock-born)
	var y=435+12*(1.-t)
	var accent=["ffd377","83ffce","d3b7b6"][state]
	var title=["临时加赏","已达成","未赶上"][state]
	var action=hint()
	if state==1:action="保持低温出锅" if code==COOL else ("现在可以淋酱" if code==SHOW and not g.pending(g.SOY) else "照原单做好就行")
	if state<0:action="照常出餐，不扣钱"
	g.box(10,y,197,139,"241829f5",16)
	g.box(10,y,197,35,["9b4628","146555","594556"][state],12)
	g.t(12,y+24,193,title+"   +%d 元"%(PAY[code]/100) if state>=0 else title,17,accent)
	g.t(12,y+62,193,NAMES[code],18,"ffedce")
	g.t(12,y+90,193,action,16,accent)
	g.t(12,y+119,193,"可选 · 满配炒熟 ≥60分" if state>=0 else "原单要求不变",14,"e2c8b3")
	g.box(23,y+129,171,4,"785752",2)
	g.box(23,y+129,171*clampf(g.progress*.01,0.,1.),4,accent,2)
