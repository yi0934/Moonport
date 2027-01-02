extends RefCounted
# Each checkpoint uses the actual moment of contact. Re-targeting a guest
# cannot change what happened earlier in the same pan.
const NAMES=["嫩蛋炒饭","热锅酱香饭","金心炒饭","三连炒饭","清爽滑面","酱香弹面","猛火酱香饭","干香炒饭"]
const WISH=["蛋要嫩，别炒老","酱香足，别太烫","想看三次金心","淋酱后连颠三次","面要润，别太烫","面要弹，酱要香","酱香足，锅气旺","干香，要有锅气"]
const GUIDE=["先加盐，半熟后淋酱","先开大火，淋酱后降火","盐前、酱前、酱后各一颠","先盐后酱，留足三颠时间","4 档放盐 → 1 档淋酱","2 档盐 → 4 档酱 → 1 档","2 档盐 → 4 档酱 → 两颠","4 档盐 → 2 档酱 → 4 档"]
const STYLES=[0,2,2,3,4,1,2,3]
const STEPS=[
 ["熟度 18–55% 放盐","熟度 55–68% 淋酱","熟度 94–98% · 85分"],
 ["盐在 20–34% 下","酱 ≥240°C · 40–58%","降至 ≤210°C · 88分"],
 ["盐前至少 1 次金心","酱前累计金心 ≥2","酱后再金心 · 锅气90"],
 ["熟度 12–45% 放盐","酱在 45–65% 下","酱后 3 金心 · 全锅高抛2"],
 ["锅温 ≥230°C 放盐","锅温 ≤195°C 淋酱","≤180°C · 水分≥30"],
 ["盐前挑面 · 盐≤185°C","酱 ≥230°C · 60–78%","酱后挑面 · ≤190°C 水30"],
 ["盐 ≤195°C · 18–42%","酱 ≥235°C · 40–68%","酱后2金心 · ≥240°C 气90"],
 ["盐 ≥235°C · 15–36%","酱 ≤205°C · 42–68%","酱后2高抛 · ≥240°C 气95"]
]
# [min doneness, max doneness, heat] for salt and soy. Positive means
# at least this temperature, negative means at most. Share with the live guide.
const CONTACT=[
	[[18,55,0],[55,68,0]],
	[[20,34,0],[40,58,240]],
	[[0,100,0],[0,100,0]],
	[[12,45,0],[45,65,0]],
	[[0,100,230],[0,100,-195]],
	[[0,100,-185],[60,78,230]],
	[[18,42,-195],[40,68,235]],
	[[15,36,235],[42,68,-205]]
]
static func mid(x,a,b):return x>=a and x<=b
static func heat_ok(temp,limit):
	return temp>=limit if limit>=0 else temp<=-limit
static func contact_ok(v,i,p,t):
	var rule=CONTACT[v][i]
	return (rule[0]==0 or mid(p,rule[0],rule[1])) and heat_ok(t,rule[2])
static func check(g,v,score):
	var a=g.chef.checkpoints.get(5,{})
	var b=g.chef.checkpoints.get(6,{})
	var p=a.get("p",-1.)
	var q=b.get("p",-1.)
	var t=a.get("t",0.)
	var u=b.get("t",0.)
	var early=a.get("gold",0)
	var before=b.get("gold",0)
	var late=g.gold_count-before
	var valid=[contact_ok(v,0,p,t),contact_ok(v,1,q,u),false]
	match v:
		0:valid[2]=mid(g.progress,94,98) and score>=85
		1:valid[2]=g.heat<=210 and score>=88
		2:valid=[early>=1,before>=2,late>=1 and g.aroma>=90]
		3:valid[2]=late>=3 and g.seasoning.high>=2
		4:valid[2]=g.heat<=180 and g.wet>=30
		5:
			valid[0]=valid[0] and a.get("lifts",0)>0
			valid[2]=g.service.lifts>b.get("lifts",0) and g.heat<=190 and g.wet>=30
		6:valid[2]=late>=2 and g.heat>=240 and g.aroma>=90
		7:valid[2]=g.seasoning.high-b.get("high",0)>=2 and g.heat>=240 and g.aroma>=95
	var states=[]
	var reason=""
	for i in 3:
		var seen=[not a.is_empty() or not b.is_empty(),not b.is_empty(),g.phase=="plate"][i]
		var ok=valid[i] and [p>=0,p>=0 and q>p,p>=0 and q>p][i]
		states.append(1 if ok else (-1 if seen else 0))
		if reason=="" and not ok:reason=["盐段","酱段","收尾"][i]+" · "+STEPS[v][i]
	return {"states":states,"reason":reason}
static func draw(g,v,score,reward):
	var result=check(g,v,score)
	g.box(9,428,210,181,"24182af5",15)
	g.t(9,456,210,NAMES[v]+("   +%d元"%reward if reward else "  ·  练习"),17,"ffcc74")
	for i in 3:
		var status=result.states[i]
		var label=["待","成","失"][status]
		g.t(9,483+25*i,210,label+"  "+STEPS[v][i],14,["fff0ce","71f3c5","ff907f"][status])
	var tip="趁熟度 95% 左右出锅" if g.progress>=80 else GUIDE[v]
	g.t(9,569,210,tip,13,"ffcf94")
	var target=85 if v==0 else (88 if v==1 else 70)
	g.t(9,596,210,"满配 ≥%d分 · 当前 %d分"%[target,score],14,"87efc3" if score>=target else "ffcf94")

