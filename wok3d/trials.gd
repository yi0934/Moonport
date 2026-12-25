extends RefCounted
# Each checkpoint uses the actual moment of contact. Re-targeting a guest
# cannot change what happened earlier in the same pan.
const NAMES=["素手细炒","热锅点酱","双段金心","压轴三连","骤冷雪面","寒泉挑面","冷灶起焰","火山复燃"]
const STYLES=[0,2,2,3,4,1,2,3]
const STEPS=[
 ["盐前翻底 ≥3 铲","熟度 55–68% 淋酱","不颠 · 94–98% · 85分"],
 ["盐在 20–34% 下","酱 ≥240°C · 40–58%","降至 ≤210°C · 88分"],
 ["盐前正好 1 次金心","酱前累计金心 ≥2","酱后再金心 · 锅气90"],
 ["盐前不能颠锅","酱在 45–65% 下","酱后 3 金心 · 全锅高抛2"],
 ["盐 ≥230°C · 不颠锅","酱 ≤185°C · 不颠锅","≤170°C · 水分30 · 不颠"],
 ["盐前挑面 · 盐≤185°C","酱 ≥230°C · 60–78%","酱后挑面 · ≤190°C 水30"],
 ["盐 ≤195°C · 18–35%","酱 ≥245°C · 45–65%","酱后2金心 · ≥250°C 气90"],
 ["盐 ≥245°C · 15–32%","酱 ≤205°C · 45–65%","酱后2高抛 · ≥255°C 气95"]
]
static func mid(x,a,b):return x>=a and x<=b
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
	var valid=[false,false,false]
	match v:
		0:valid=[a.get("hits",0)>=3,mid(q,55,68),not g.impacts and mid(g.progress,94,98) and score>=85]
		1:valid=[mid(p,20,34),u>=240 and mid(q,40,58),g.heat<=210 and score>=88]
		2:valid=[early==1,before>=2,late>=1 and g.aroma>=90]
		3:valid=[not a.get("flips",0),mid(q,45,65),late>=3 and g.seasoning.high>=2]
		4:valid=[t>=230 and not a.get("flips",0),u<=185 and not b.get("flips",0),not g.impacts and g.heat<=170 and g.wet>=30]
		5:valid=[a.get("lifts",0)>0 and t<=185,u>=230 and mid(q,60,78),g.service.lifts>b.get("lifts",0) and g.heat<=190 and g.wet>=30]
		6:valid=[t<=195 and mid(p,18,35),u>=245 and mid(q,45,65),late>=2 and g.heat>=250 and g.aroma>=90]
		7:valid=[t>=245 and mid(p,15,32),u<=205 and mid(q,45,65),g.seasoning.high-b.get("high",0)>=2 and g.heat>=255 and g.aroma>=95]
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
	g.box(9,428,210,158,"24182af5",15)
	g.t(9,456,210,NAMES[v]+"   +%d元"%reward,17,"ffcc74")
	for i in 3:
		var status=result.states[i]
		var label=["待","成","失"][status]
		g.t(9,483+25*i,210,label+"  "+STEPS[v][i],14,["fff0ce","71f3c5","ff907f"][status])
	g.t(9,569,210,"依次下盐、酱   ·   满配 ≥70分",13,"ffcf94")

