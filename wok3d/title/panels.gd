extends RefCounted
# Each pair of rows is one hand-painted spread. Keep the artwork intact and
# crop at draw time so the same panel also works in the small reaction shots.
enum {SKY, SHOP, CAT, INVITE, TRAIN, LID, TOSS, LAUGH, COIN, CHEER, PAW, BOOK,
	REVISIT, PAIR, COLD, PLEDGE, JUDGE, TASTE, DINNER, SIGNAL, NOODLE, RICE, JOURNAL, TRACK}
const SHEETS=[
	preload("res://title/chen_arrival.png"), preload("res://title/chen_rush.png"),
	preload("res://title/chen_first.png"), preload("res://title/chen_flavor.png"),
	preload("res://title/chen_promise.png"), preload("res://title/chen_details.png")]
const POSES=preload("res://title/chen_poses.png")
const PAPER=Color("fff2d7")
const INK=Color("101c2b")
const SUN=Color("ffc358")
const RED=Color("a83521")

static func corners(r:Rect2,slant:Vector2):
	return PackedVector2Array([r.position+Vector2(maxf(slant.x,0.),0.),
		Vector2(r.end.x+minf(slant.y,0.),r.position.y),r.end-Vector2(maxf(slant.y,0.),0.),
		Vector2(r.position.x-minf(slant.x,0.),r.end.y)])

# Clip an aspect-filled painting to a comic panel without distorting faces.
static func art(ui,id:int,r:Rect2,slant=Vector2.ZERO,zoom=1.,focus=Vector2(.5,.5),stroke=3.):
	var tex=SHEETS[id>>2]
	var cell=tex.get_size()*.5
	var area=Rect2(Vector2(id&1,(id>>1)&1)*cell,cell).grow(-5)
	var size=r.size*minf(area.size.x/r.size.x,area.size.y/r.size.y)/zoom
	var src=area.position+(area.size-size)*focus
	var outline=corners(r,slant)
	var uvs=PackedVector2Array()
	for p in outline:uvs.append((src+(p-r.position)/r.size*size)/tex.get_size())
	ui.draw_polygon(outline,PackedColorArray([Color.WHITE]),uvs,tex)
	if stroke>0.:
		outline.append(outline[0])
		ui.draw_polyline(outline,PAPER,stroke,true)

static func pose(ui,index:int,r:Rect2):
	var size=POSES.get_size()*.5
	var cell=Rect2(Vector2(index&1,index>>1)*size,size).grow(-2.)
	ui.draw_texture_rect_region(POSES,r,cell)

static func opening(ui,t):
	var frame=Rect2(0,0,1280,720)
	ui.draw_rect(frame,INK)
	if t<3.85:
		art(ui,SKY,frame,Vector2.ZERO,1.02+.046*smoothstep(0.,4.,t),Vector2(.54,.13),0.)
	elif t<7.65:
		art(ui,SKY,Rect2(-6,-6,400,732),Vector2(0,80),1.,Vector2(.21,.5))
		art(ui,SHOP,Rect2(324,-6,962,732),Vector2(80,0),1.+.036*smoothstep(4.,7.7,t),Vector2(.60,.5))
	elif t<10.7:
		art(ui,SHOP,Rect2(-6,-6,463,732),Vector2(0,85),1.09,Vector2(.55,.5))
		art(ui,CAT,Rect2(389,-6,898,732),Vector2(85,0),1.,Vector2(.3,.5))
	elif t<13.75:
		art(ui,INVITE,frame,Vector2.ZERO,1.045-.045*smoothstep(10.7,13.75,t),Vector2(.53,.35),0.)
	else:
		art(ui,INVITE,Rect2(-6,-6,516,732),Vector2(0,85),1.29,Vector2(.49,.16))
		art(ui,RICE,Rect2(436,-6,850,732),Vector2(85,0),1.+.045*smoothstep(13.75,16.,t))
	ui.draw_rect(frame,Color(INK,1.-smoothstep(.0,.46,t)+smoothstep(15.56,16.,t)))
