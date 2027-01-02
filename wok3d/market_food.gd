extends RefCounted
# Persistent ids are independent of the seven physical serving bowls.
const NAMES=["青菜","虾仁","牛肉","豆芽","腊肠","玉米","豌豆",
	"胡萝卜","香菇","甜椒","洋葱","西兰花","木耳","番茄",
	"鸡丁","叉烧","培根","鱿鱼","蟹柳","豆干","腰果"]
const COST=[2,9,10,2,5,6,7, 2,4,3,2,4,3,3, 6,7,6,8,5,4,6]
const FIRST_DAY=[4,0,0,5,0,0,0, 5,5,6,6,7,7,7, 6,7,7,8,6,6,8]
# Target, tenderness window, released moisture and cooling at contact.
const PROFILE=[
	[7.,12.,4.,7.],[7.,10.,6.,10.],[4.,8.,7.,9.],[6.,11.,6.,7.],
	[6.,8.,9.,12.],[4.,14.,4.,6.],[5.,8.,14.,15.],
	[11.,8.,4.,14.],[8.,12.,2.,9.],[9.,14.,1.,6.],[6.,6.,6.,12.],
	[4.,9.,4.,7.],[7.,13.,3.,8.],[3.,15.,0.,3.]]
const EARLY=[2,4,14,15,16]
const MEAT=[1,2,4,14,15,16,17,18]
const LATE=[0,3,9,11,12,13,17,18,20]
# A requested side plus one complementary side. No stacking.
const PAIRS=[
	[0,3,"双蔬脆口",0],[1,5,"金玉鲜虾",1],[2,10,"葱香牛柳",2],[3,19,"豆香双脆",0],
	[4,8,"腊味双香",2],[5,6,"金银满碗",1],[6,18,"青豆蟹柳",3],
	[7,9,"彩椒脆丁",0],[7,5,"金黄甜粒",1],[8,0,"香菇菜心",0],[8,14,"香菇鸡丁",2],
	[9,2,"彩椒牛柳",2],[10,16,"洋葱培根",2],[11,1,"翠绿鲜虾",3],[11,7,"田园双色",0],
	[12,19,"木耳豆干",0],[12,3,"爽口双丝",0],[13,10,"番茄洋葱",3],[13,2,"番茄牛肉",3],
	[14,20,"腰果鸡丁",1],[15,6,"蜜汁叉烧",1],[15,8,"叉烧双香",2],[16,4,"双腊飘香",2],
	[17,9,"彩椒鱿鱼",2],[17,18,"海味双鲜",3],[18,1,"双鲜虾仁",3],[20,7,"金果脆丁",1]]
const GOAL=["焦化≤5%","熟度92–100%","热锅淋酱≥220°C","水分≥30"]
const EFFECT=["焦化慢 20%","翻炒打散快 25%","热锅淋酱多 8 锅气","水分流失慢 15%"]
const TIP=[400,500,800,600]
static func pair(a,b):
	for p in PAIRS:
		if (a==p[0] and b==p[1]) or (b==p[0] and a==p[1]):return p
	return []
static func suggestion(id,items):
	for other in items:
		var p=pair(id,other)
		if not p.is_empty():return other
	return -1
static func timing(id):
	if id in EARLY:return "主食前先煎"
	if id in LATE:return "主食后再下"
	return "主食入锅后就放"
static func tip(p,g):
	if p.is_empty():return 0
	var ok=[g.char_level<=5.,g.progress>=92. and g.progress<=100.,g.sear,g.wet>=30.]
	return TIP[p[3]] if ok[p[3]] else 0

# Rounded, bite-sized meshes. One cached ArrayMesh per ingredient for both cooks.
static func build(id):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		7:
			part(mesh,"e65e15",Vector3(.176,.115,.145))
			part(mesh,"ffa637",Vector3(.11,.119,.081))
		8:
			part(mesh,"ffe2ac",Vector3(.105,.134,.097),Vector3(0,-.034,0),1)
			part(mesh,"ffe9bd",Vector3(.266,.055,.195),Vector3(0,.014,0),1)
			part(mesh,"824326",Vector3(.284,.123,.202),Vector3(0,.048,0),1)
			for angle in [.72,-.72]:part(mesh,"ffdda9",Vector3(.162,.013,.023),Vector3(0,.105,0),1,angle)
		9:
			for i in 3:
				var p=Vector3((i-1)*.106,0,abs(i-1)*.035)
				part(mesh,"dc3215",Vector3(.147,.078,.086),p,1,(1-i)*.53)
				part(mesh,"ff802a",Vector3(.145,.054,.079),p+Vector3(0,.003,.024),1,(1-i)*.53)
		10:
			for i in 3:
				var p=Vector3((i-1)*.092,0,abs(i-1)*.038)
				part(mesh,"b85497",Vector3(.152,.058,.098),p,1,(1-i)*.63)
				part(mesh,"fff0e1",Vector3(.151,.061,.077),p+Vector3(0,0,.019),1,(1-i)*.63)
		11:
			part(mesh,"9dc844",Vector3(.13,.181,.113),Vector3(0,-.035,0),1)
			for i in 7:
				var a=i*2.4
				part(mesh,["43841d","80b622","508f13"][i%3],Vector3(.146,.12,.134),Vector3(.081*cos(a),.052+.036*sin(a*2.),.068*sin(a)),1)
		12:
			for i in 4:
				part(mesh,"44232a" if i%2 else "683827",Vector3(.205,.053,.112),Vector3(.047*sin(i*2.),.026*i-.028,.052*cos(i*2.)),1,i*1.4,.25*i)
		13:
			part(mesh,"e52b14",Vector3(.245,.14,.202),Vector3.ZERO,1)
			part(mesh,"ff6c36",Vector3(.192,.047,.136),Vector3(0,.044,0),1)
			for i in 3:part(mesh,"ffd460",Vector3(.032,.013,.019),Vector3(-.05+i*.05,.067,0),1)
		14:
			part(mesh,"c46a24",Vector3(.213,.15,.16))
			part(mesh,"ffce80",Vector3(.197,.148,.165),Vector3(.007,.009,.007),1)
			part(mesh,"f7b450",Vector3(.103,.022,.11),Vector3(.008,.075,0),1)
		15:
			part(mesh,"a62b14",Vector3(.254,.117,.168))
			part(mesh,"fd9564",Vector3(.212,.12,.126))
			part(mesh,"ffdda1",Vector3(.158,.124,.031),Vector3(0,0,.017))
		16:
			for i in 4:part(mesh,"ce492e" if i%2 else "ffe1ad",Vector3(.305,.059,.037),Vector3(0,.007*sin(i),.034*(i-1.5)))
		17:
			var rim=TorusMesh.new()
			rim.inner_radius=.056;rim.outer_radius=.133;rim.rings=16;rim.ring_segments=8
			append(mesh,rim,Transform3D.IDENTITY,"ffe5c4")
		18:
			part(mesh,"ed441c",Vector3(.255,.105,.109))
			for i in 3:part(mesh,"fff3d5",Vector3(.264,.08,.032),Vector3(0,-.016,.033*(i-1)))
		19:
			part(mesh,"92401e",Vector3(.25,.082,.13))
			part(mesh,"ffd387",Vector3(.253,.047,.134))
		20:
			for i in 5:
				var a=i*.67
				part(mesh,"f4b953" if i<4 else "ffd682",Vector3(.115,.087,.09),Vector3(.085*cos(a),0,.085*sin(a)),1,PI*.5-a)
	mesh.set_material(preload("res://food_paint.gd").new(Color.WHITE,true))
	var result=mesh.commit()
	result.set_meta("market_id",id)
	return result
static func part(dst,color,size,pos=Vector3.ZERO,rounded=0,yaw=0.,pitch=0.):
	var src
	if rounded:
		src=SphereMesh.new()
		src.radial_segments=10;src.rings=5
	else:
		src=BoxMesh.new()
	append(dst,src,Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)).scaled_local(size),pos),color)
static func append(dst,src,xform,color):
	# Bake the accents into vertex colours so each batch uses one draw call.
	var arrays=src.get_mesh_arrays()
	var pos=arrays[Mesh.ARRAY_VERTEX]
	var normal=arrays[Mesh.ARRAY_NORMAL]
	var inverse=xform.basis.inverse().transposed()
	var tone=Color(color).srgb_to_linear()
	for i in arrays[Mesh.ARRAY_INDEX]:
		dst.set_color(tone)
		dst.set_normal((inverse*normal[i]).normalized())
		dst.add_vertex(xform*pos[i])
