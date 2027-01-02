extends RefCounted
# The title shares the game's 1280 x 720 canvas. All colors, hit targets and
# illustration coordinates use this same space, including touch input.
const SCREEN=Rect2(0,0,1280,720)
# Decode the storefront and title illustrations while the kitchen is built.
const ART_PATHS=[
	"res://title/harbor.png",
	"res://title/supper.png",
	"res://title/moonport.png",
	"res://title/icons.png",
	"res://title/after_hours.png",
	"res://title/market_fresh.png",
	"res://title/market_more.png",
	"res://title/wares.png",
]
static var HARBOR:Texture2D
static var SUPPER:Texture2D
static var MARK:Texture2D
static var ICONS:Texture2D
static var COUNTER:Texture2D
static var FRESH:Texture2D
static var MORE:Texture2D
static var WARES:Texture2D

static func begin_art():
	if HARBOR:return
	for path in ART_PATHS:
		ResourceLoader.load_threaded_request(path,"Texture2D")

static func finish_art():
	if HARBOR:return
	HARBOR=ResourceLoader.load_threaded_get(ART_PATHS[0])
	SUPPER=ResourceLoader.load_threaded_get(ART_PATHS[1])
	MARK=ResourceLoader.load_threaded_get(ART_PATHS[2])
	ICONS=ResourceLoader.load_threaded_get(ART_PATHS[3])
	COUNTER=ResourceLoader.load_threaded_get(ART_PATHS[4])
	FRESH=ResourceLoader.load_threaded_get(ART_PATHS[5])
	MORE=ResourceLoader.load_threaded_get(ART_PATHS[6])
	WARES=ResourceLoader.load_threaded_get(ART_PATHS[7])

const MILK=Color("fff1cd")
const GOLD=Color("ffcb77")
const SEA=Color("102439")
var ui
var font
var glow
var shade
var veil

func bind(game):
	ui=game.get_node("HUD/Panel")
	font=preload("res://title/night.ttf")
	if not glow:
		glow=gradient(Vector2(.5,.5),Vector2(.99,.5),true)
		shade=gradient(Vector2(0,1),Vector2(0,0))
		veil=gradient(Vector2.ZERO,Vector2.RIGHT)
		ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func gradient(a,b,radial=false):
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,0.)])
	tex.width=128
	tex.height=128
	tex.fill_from=a
	tex.fill_to=b
	if radial:
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.gradient.add_point(.5,Color(1.,1.,1.,.21))
	return tex

func halo(p,r,c):
	ui.draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)),false,c)

func label(txt,x,y,w,size,c,align=HORIZONTAL_ALIGNMENT_CENTER):
	ui.draw_string(font,Vector2(x,y),txt,align,w,size,c)

func star(p,r,c):
	if r<.85 or c.a<.02:return
	var pts=PackedVector2Array()
	for i in 8:
		pts.append(p+Vector2.UP.rotated(i*PI*.25)*r*(1. if i%2==0 else .24))
	ui.draw_colored_polygon(pts,c)

func ornament(p,half_width,gap,c):
	for d in [-1,1]:
		var v=Vector2(d,0.)
		ui.draw_line(p+v*gap,p+v*half_width,c,1.2,true)
		star(p+v*(gap-6.),4.5,c)

func badge(r,c,edge,radius=11,stroke=1):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_border_width_all(stroke)
	style.border_color=edge
	style.set_corner_radius_all(radius)
	ui.draw_style_box(style,r)

func icon(i,center,size):
	var w=ICONS.get_width()/3.
	ui.draw_texture_rect_region(ICONS,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(w*i,0.,w,ICONS.get_height()))

func scene_lights(t):
	# Short glints travel along the kiosk's recessed lighting.
	for i in 2:
		var u=fposmod(.24*t+i*.5,1.)
		var p=Vector2(601,108).lerp(Vector2(850,61),u)
		halo(p,52.,Color(1.,.7,.36,sin(PI*u)*.27))
	for i in 18:
		var p=Vector2(172.+fmod(52.*i,163.),451.+fmod(27.*i,67.))
		var pulse=maxf(0.,sin(t*2.31+i*7.))
		ui.draw_line(p,p+Vector2(2.+pulse*6.,0.),Color(.51,.86,.99,pulse*.26),1.,true)
	# Hot spots on the rim, between the painted blue flame and the iron.
	for i in 6:
		var p=Vector2(437.+i*92.,621.+40.*sin(i*.71))
		halo(p,87.+24.*sin(t*9.+i),Color(1.,.54,.09,.14+.089*sin(t*7.+i*4.)))
	for i in 51:
		var u=fposmod(t*(.26+.13*sin(i*42.))+i*.617,1.)
		var d=1. if i%3==1 else -1.
		var p=Vector2(687.+d*(170.+101.*sin(i*7.)+u*130.)+15.*sin(i*2.+u*5.),657.-u*(301.+176.*sin(i*13.)))
		var a=(1.-u)*smoothstep(0.,.09,u)
		var r=1.6+sin(i*6.12)
		halo(p,7.*r,Color(1.,.44,.08,.55*a))
		ui.draw_line(p,p+Vector2(d*-1.8,r*1.9),Color(1.,.86,.46,a),r,true)
	for i in 6:
		var p=[Vector2(642,203),Vector2(468,340),Vector2(842,507),Vector2(570,426),Vector2(793,590),Vector2(494,254)][i]
		var flash=pow(maxf(0.,cos(t*2.5+float(i)*4.1)),14.)
		if flash>.01:star(p,10.*flash,Color(1.,1.,.84,flash))

func port(t):
	ui.draw_texture_rect(HARBOR,SCREEN,false)
	# Rain around the eaves and reflections beneath the alley, clear of the shelf.
	for i in 70:
		var u=fposmod(.51*t+i*.637,1.)
		var p=Vector2(89.+fmod(i*123.4,224.)-u*42.,u*691.)
		ui.draw_line(p,p+Vector2(-1,13.),Color(.69,.87,1.,.23*sin(PI*u)),.88,true)
	for i in 24:
		var u=fposmod(t*.62+i*.329,1.)
		var p=Vector2(99.+fmod(i*73.,216.),479.+fmod(i*21.33,184.))
		ui.draw_line(p,p+Vector2(5.+13.*u,0.),Color(.44,.93,1.,.39*sin(PI*u)),1.32,true)
	halo(Vector2(1062,163),63.,Color(1.,.69,.18,.15+.09*sin(2.8*t)))
