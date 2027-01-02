extends RefCounted
# Each seat keeps one still image. The ceramic plate, grains, noodles and
# ingredients use the same meshes as service, with no physics or live wok state.
const Dish=preload("res://chen_food.gd")
const Recipe=preload("res://chen_recipe.gd")
const SHOT=Vector2i(336,252)
var frames={}
var bank
var over=-1
var since=0.

static func target(line,guest):
	var ticket=Recipe.from_guest(line,guest)
	var taste=Recipe.Season.TYPES[ticket.style]
	ticket.merge({"onion":true,"eggs":1,"salt":taste[1],"soy":taste[2],"char":0.,"p":96.})
	return ticket

func studio(host,seat):
	var view=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	view.gui_disable_input=true
	view.size=SHOT
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(view)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1da")
	env.ambient_light_energy=.49
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.53
	view.find_world_3d().environment=env
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=4.64
	view.add_child(cam)
	cam.position=Vector3(0,5.9,6.4)
	cam.look_at(Vector3(0,.15,0))
	for cfg in [[Vector3(-4,6,2),"fff3de",1.18],[Vector3(2,3,-5),"ffd485",.87]]:
		var lamp=DirectionalLight3D.new()
		view.add_child(lamp)
		lamp.light_color=Color(cfg[1])
		lamp.light_energy=cfg[2]
		lamp.position=cfg[0]
		lamp.look_at(Vector3.ZERO)
	var plate=host.plate.duplicate()
	view.add_child(plate)
	plate.position=Vector3(0,.05,0)
	plate.visible=true
	plate.find_children("*","MeshInstance3D",true,false)[0].set_surface_override_material(0,host.dining.shade("porcelain"))
	var dish=Dish.new(host,bank,view,seat,1.09)
	return {"view":view,"dish":dish,"guest":null,"texture":view.get_texture()}

# The order card is only 68 px wide. Keep the requested garnish on the
# surface of the sample rather than letting it sink into the rice.
static func garnish(dish):
	var scales={}
	for batch in dish.live:
		scales[batch.mm]=[1.24,1.44,1.38,1.19,1.32,1.12,1.14,1.4,1.4][batch.id]
	for part in dish.pieces:
		var scale=scales[part[0]]
		var p=part[2]+Vector3.UP*(.04 if scale<1.18 else .14)
		part[0].set_instance_transform(part[1],Transform3D(part[3].scaled(Vector3.ONE*scale),p))

func prepare(line):
	if DisplayServer.get_name()=="headless":return
	var host=line.g.burners.host
	# Build at most one photo per frame, while its diner is walking in.
	for a in line.guests:
		if a.time<0.:continue
		var slot=a.seat
		if frames.has(slot) and is_same(frames[slot].guest,a):continue
		if not bank:
			var stage=line.s.mentor.stage
			bank=stage.assets if stage else Dish.prepare(host)
		if not frames.has(slot):frames[slot]=studio(host,slot)
		var frame=frames[slot]
		var ticket=target(line,a)
		frame.dish.setup(ticket,23 if ticket.noodle else 57)
		garnish(frame.dish)
		frame.guest=a
		frame.view.render_target_update_mode=SubViewport.UPDATE_ONCE
		break

func picture(a):
	var frame=frames.get(a.seat)
	if frame and is_same(frame.guest,a):return frame.texture
	return null

func thumb(g,ui,a,x,y):
	var texture=picture(a)
	if not texture:return
	var rect=Rect2(x+2,y+2,68,51)
	g.box(x+5,y+5,62,45,"c97931" if over==a.token else "81442c",20)
	ui.draw_texture_rect(texture,rect,false)

func detail(line,ui):
	var g=line.g
	var pos=g.burners.backdrop.pointer
	var a=null
	if pos.y>=4 and pos.y<59 and g.mouse_cook.dragging<0 and g.seasoning.holding<0 and not line.paid:
		var slot=line.slot_at(pos.x)
		var dx=pos.x-(182+slot*line.stride())
		if dx>=0 and dx<72:a=line.guest_at(slot)
	if not a or a.time<a.walk+.45 or not picture(a):
		over=-1
		return
	if over!=a.token:
		over=a.token
		since=g.clock
	if g.clock-since<.15:return
	var x=clampf(182+a.seat*line.stride()-58.,211.,1107.-423.)
	var y=65
	var id=a.id
	var taste=g.seasoning.profile(id)
	g.box(x,y,423,170,"ffc06b",18)
	g.box(x+2,y+2,419,166,"0c2536",16)
	g.t(x+4,y+25,163,"100% 目标成品",16,"ffda89")
	ui.draw_texture_rect(picture(a),Rect2(x+4,y+34,164,123),false)
	var tx=x+166
	var title=line.recipe(id).replace(" + ","+").replace("  ·  "," · ")
	text(g,ui,tx,y+29,247,title,18,"fff1cc")
	var request=line.note_for(id)
	if request=="":request=taste[7]
	text(g,ui,tx,y+54,247,"%d元  %s · %s"%[line.menu_price(id),taste[0],request],14,"ffce8a")
	for i in 2:
		var w=g.seasoning.limits(id,i)
		var info="%s  %s  %.2f秒  %s"%[g.seasoning.ACTION[i],g.seasoning.range_text(w),taste[i+1],g.seasoning.heat_text(w)]
		text(g,ui,tx,y+83+i*27,247,info.strip_edges(),15,"8debd6")
	ui.draw_line(Vector2(tx+8,y+124),Vector2(tx+238,y+124),Color("ffe1a162"),1.)
	g.t(tx,y+148,247,"看落锅熟度  ·  用量到绿区松开",14,"fff1cc")

# Use actual glyph widths for mixtures of Chinese, digits and Latin keys.
static func text(g,ui,x,y,w,label,size,tint):
	while size>10 and g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
	ui.draw_string(g.font,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_CENTER,w,size,Color(tint))
