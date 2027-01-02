extends Control

# The service window faces out onto the same rainy street as the shop exterior.
const SCENE=preload("res://title/night_counter.png")
const PEOPLE=[preload("res://title/guests_0.png"),preload("res://title/guests_1.png"),preload("res://title/guests_2.png")]
const GREETING={
	0:"这把葱，刚从楼顶摘的。",
	1:"再跑两单，我就收工啦！",
	2:"锅气好不好，一闻便知。",
	3:"巡完这条街就来你这儿。",
	4:"我听听你这面弹不弹。",
	5:"今天也给我留老位子吧。",
	30:"香气这项，我可打得严。",
	31:"来个三连颠，我接着数！",
	32:"让我看看地球的挑面法。",
	33:"嗅觉模块已启动。"
}
var burners
var count=-1
var hovered=-1
var pointer=Vector2(-1,-1)
var since=0.

func _init(manager):
	burners=manager
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)

func display(on):
	visible=on
	var n=burners.pans.size()
	if n!=count:
		count=n
		queue_redraw()

func shadow(ui,p,rx,ry):
	ui.draw_set_transform(p,0.,Vector2(rx,ry))
	for i in range(4):ui.draw_circle(Vector2.ZERO,1.-i*.072,Color(0.018,0.012,0.023,.18),true,-1.,true)
	ui.draw_set_transform(Vector2.ZERO)

func _draw():
	# Keep the floor line at the guests' feet independent of aspect ratio.
	draw_texture_rect_region(SCENE,Rect2(0,0,1280,197),Rect2(0,0,1672,383))
	draw_texture_rect_region(SCENE,Rect2(0,197,1280,430),Rect2(0,383,1672,558))
	if count<2:
		shadow(self,Vector2(407,477),194,134)
		shadow(self,Vector2(953,478),304,108)
		return
	for i in count:
		var p=burners.center(i)
		var r=burners.ppu()*2.51
		shadow(self,p+Vector2(0,r*.32),r,r*.79)
	for row in 3:
		var y=212.+row*111.
		var shelf=StyleBoxFlat.new()
		shelf.bg_color=Color("421f19d9")
		shelf.set_corner_radius_all(11)
		shelf.set_border_width_all(2)
		shelf.border_color=Color("c58143")
		draw_style_box(shelf,Rect2(862,y,405,105))
		draw_line(Vector2(875,y+99),Vector2(1254,y+99),Color("ffbf69"),2.)
		draw_line(Vector2(883,y+103),Vector2(1246,y+103),Color("462c28"),2.)

# Indices 0–29 are permanent identities. Visiting judges have their own art,
# even when their challenge happens to reuse an ordinary recipe.
func identity(line,id):
	if id==17 and line.s.mentor.running and line.day==3:return id
	var kind=line.career.kind(id)
	return 29+kind if kind else id

func portrait(ui,key,pos,height,turn=0.,bust=false):
	var col=key%4
	var row=int(key/4.)%3
	var offset=14 if key in [4,8] else 0
	var src=Rect2(362*col+2,362*row+1,358+offset,358)
	if key in [5,9]:
		src.position.x+=18
		src.size.x-=18
	if bust:src.size.y=236.
	var size2=src.size*(height/src.size.y)
	ui.draw_set_transform(pos,turn)
	ui.draw_texture_rect_region(PEOPLE[int(key/12.)],Rect2(Vector2(-size2.x*.5,-height),size2),src)
	ui.draw_set_transform(Vector2.ZERO)

func queue_line(line,ui):
	var g=line.g
	if g.phase=="plate":
		ui.draw_texture_rect_region(SCENE,Rect2(0,0,1280,197),Rect2(0,0,1672,383))
	ui.draw_rect(Rect2(0,59,1280,135),Color("03152c35"))
	var over=-1
	for actor in line.street.actors:
		var b=actor.guest
		if not actor.node.visible:continue
		var seat=177.+line.stride()*(b.seat+.5)
		var walk=clampf(-actor.node.position.z/5.7,0.,1.)
		var arrived=actor.exit<0. and b.time>b.walk
		var impatient=arrived and b.left<b.max*.22
		var picked=arrived and pointer.y>65 and pointer.y<190 and absf(pointer.x-seat)<53
		if picked:over=b.token
		var x=seat+walk*(-1. if b.seat<line.seats*.5 else 1.)*line.stride()*.54
		var y=194.-walk*34.
		var h=(133. if picked else 128.)-walk*54.
		var t=b.time if actor.exit<0 else actor.exit
		var lift=5.*absf(sin(t*13.5))*minf(1.,walk*6.)+1.2*sin(t*3.)
		if actor.exit>=0 and actor.happy:lift+=10.*sin(PI*minf(1.,t/.42))
		elif impatient:lift+=3.*absf(sin(t*7.))
		shadow(ui,Vector2(x,y-3),h*.32,6)
		var lean=actor.body.rotation.z+(.065*sin(t*12.) if impatient else 0.)
		portrait(ui,identity(line,b.id),Vector2(x,y-lift),h,lean)
	if hovered!=over:
		hovered=over
		since=g.clock

func close_up(line,ui):
	var g=line.g
	if line.house.reveal(ui,self):return
	if line.paid and g.phase=="plate" and line.reaction.has("art"):
		portrait(ui,line.reaction.art,Vector2(138,612),167,0.,true)
		return
	if hovered<0 or g.clock-since<.48 or g.phase=="plate" or g.mouse_cook.dragging>=0 or g.seasoning.holding>=0:return
	for guest in line.guests:
		if guest.token!=hovered:continue
		var x=10
		g.box(x,426,197,180,"092332",18)
		portrait(ui,identity(line,guest.id),Vector2(x+98,555),125)
		g.t(x,575,197,line.guest_name(guest.id),17,"ffd58b")
		var text=GREETING.get(identity(line,guest.id),line.s.ORDERS[guest.id][4][0])
		g.t(x,596,197,text,14,"99f4dd")
