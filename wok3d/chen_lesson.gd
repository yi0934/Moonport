extends RefCounted
# Private player scene. The lesson can only send input events. The player's
# own pan, patience clocks, money, studies and ticket are never rewound.
const Recipe=preload("res://chen_recipe.gd")
const Beat=preload("res://wok_beat.gd")
const DT=1./60.
var view
var game
var ticket
var plan
var cursor=Vector2(-50,-50)
var from=Vector2.ZERO
var drag=-1
var step_id=0
var phase=0
var frames=0
var beat=0
var toss_at=-120
var lift_at=-120
var carry=0.
var label=""
var note=""
var last_input=""
var hold=0.
var plated=-1
var done=false
var history=[]
var failed=""
var egg_wait=0
var meat_wait=0
var real_heat=-1

func _init(host,job):
	ticket=job.duplicate(true)
	plan=Recipe.plan(ticket)
	view=SubViewport.new()
	view.size=Vector2i(1280,720)
	view.own_world_3d=true
	view.gui_disable_input=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	game=load("res://main.tscn").instantiate()
	game.sandbox=true
	game.set_process_input(false)
	view.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.service.persist=false
	game.audio.midnight.stop()
	game.service.book=ConfigFile.new()
	game.service.book.parse(host.service.book.encode_to_text())
	game.service.mode=host.service.mode
	game.service.line.day=host.service.line.day
	game.service.line.career.managed=host.service.line.career.managed
	var menu=host.service.line.career
	game.service.line.career.configure(menu.stock.map(func(slot):return menu.menu_ids[slot]))
	game.service.line.career.restore()
	game.service.line.gear=host.service.line.gear.duplicate()
	game.service.line.perks=host.service.line.perks.duplicate()
	game.seasoning.demo_style=ticket.style
	game.seasoning.demo_trial=ticket.get("trial",-1)
	game.reset()
	var panel=game.get_node("HUD/Panel")
	panel.draw.disconnect(game.hud)
	panel.draw.connect(hud)
	game._process(DT)
	explain("看单","每单都要蛋、主食、盐、酱油和葱，再看客人点的配菜。")

func close():
	if not is_instance_valid(view):return
	game.audio.fry.stop()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.queue_free()

func explain(key,text):
	label=key
	note=text
	if key!=last_input:
		last_input=key
		history.append([frames,key,snappedf(game.progress,.1)])

func key(k,pressed=true):
	var e=InputEventKey.new()
	e.keycode=k;e.pressed=pressed
	game._input(e)

func button(p,pressed=true,which=MOUSE_BUTTON_LEFT):
	cursor=p
	var e=InputEventMouseButton.new()
	e.button_index=which;e.position=p;e.pressed=pressed
	game._input(e)

func move(p,rel):
	cursor=p
	var e=InputEventMouseMotion.new()
	e.position=p;e.relative=rel
	game._input(e)

func tick(dt):
	carry+=dt
	while carry>=DT-.000001 and not done:
		carry-=DT
		step()
		game._process(DT)
		frames+=1
		if frames>=60*60:
			failed="示范中断，请重新选择订单。"
			done=true

func stir(center):
	var x=128.*sin(beat*.121)
	move(center+Vector2(x,0),Vector2(x-128.*sin((beat-1)*.121),0.))
	beat+=1

func drag_ingredient(item,center):
	if drag<0:
		if game.close_cam>.03:return
		var id=game.station_id(item.slot)
		from=game.cam.unproject_position(game.storage[id].origin)
		button(from)
		if game.mouse_cook.dragging!=item.slot:
			button(from,false)
			from=game.station_label(item.slot)
			button(from)
		if game.mouse_cook.dragging!=item.slot:
			button(from,false)
			failed="备菜台缺少"+item.name
			done=true
			return
		drag=0
		explain("拖入"+item.name,item.why)
	drag+=1
	var t=smoothstep(0.,1.,drag/26.)
	move(from.lerp(center,t)+Vector2.UP*41.*sin(t*PI),Vector2.ZERO)
	if drag>=26:
		button(center,false)
		drag=-1
		if not game.jobs.is_empty():
			step_id+=1
			if item.slot==11 and ticket.style!=10:egg_wait=31
			if Recipe.needs_sear(ticket,item.slot):meat_wait=26

func step():
	var g=game
	var center=g.cam.unproject_position(g.pan.transform*Vector3(0,1.27,0))
	if frames<43:return
	if g.phase=="plate":
		if plated<0:
			plated=frames
			explain("出锅","这盘示范已完成。回到你的灶台，这张订单还在等你。")
		if frames-plated>=198:done=true
		return
	var heat=Recipe.heat(ticket,g.progress)
	if g.burner!=heat and not g.mouse_cook.charging and drag<0 and g.seasoning.holding<0:
		button(center,true,MOUSE_BUTTON_WHEEL_UP if g.burner<heat else MOUSE_BUTTON_WHEEL_DOWN)
		real_heat=frames
	if frames-real_heat<26 and real_heat>=0:
		explain("滚轮调火","调到 %d 档，%s"%[heat+1,"快出锅时收小火。" if heat==1 else "让锅温升起来。"])
		return
	if g.mouse_cook.charging and g.wind>=Beat.CENTER-.008:
		key(KEY_SPACE,false)
		toss_at=frames
		explain("松开空格","落锅再接下一颠，手腕顺势收回来。")
	if g.seasoning.holding>=0:
		var k=g.seasoning.holding
		var target=g.seasoning.target(k)
		hold=g.seasoning.amount
		if hold>=target-.008:
			key(g.pantry.HOTKEYS.find_key(k),false)
			step_id+=1
			hold=0.
			explain("松开 "+g.pantry.KEY_LABELS[k],"油量正好，接下来晃锅铺油。" if k==10 else "松手后还要等调料落锅，别等到绿区尽头才按。")
		else:stir(center)
		return
	if g.active>=0 or not g.jobs.is_empty():return
	if g.launch_t>=0. or g.tossed_pending:return
	if g.OIL in g.entered and g.slid<3 and not g.has_food():
		var left=int((frames/13))%2==0
		key(KEY_A,left);key(KEY_D,not left)
		explain("A / D 滑锅","交替左右晃锅，让油铺到锅壁。")
		return
	key(KEY_A,false);key(KEY_D,false)
	if egg_wait>0 or meat_wait>0:
		explain("左右翻炒","把蛋推散成大块。" if egg_wait>0 else "先让肉贴锅煎香，再翻面。")
		stir(center)
		if egg_wait>0:egg_wait-=1
		else:meat_wait-=1
		return
	var item=plan[step_id] if step_id<plan.size() else null
	var trial=ticket.get("trial",-1)
	var fine=trial in [0,1]
	if item and drag>=0:
		drag_ingredient(item,center)
		return
	if g.mouse_cook.charging:
		stir(center)
		return
	if frames-lift_at<42:
		if frames-lift_at>=24:key(KEY_I,false)
		return
	var goal=Recipe.toss_goal(ticket,g.SALT in g.entered,g.SOY in g.entered)
	var needed=goal>g.gold_count and (trial==2 or trial==3)
	# Fold scallions in between the two hot catches and the final toss.
	# A full reach after the third catch would overcook the rice.
	if trial==3 and g.gold_count==2 and item and item.slot==2 and g.progress>=item.at:
		key(KEY_C);key(KEY_C,false)
		if g.pending(g.ONION):step_id+=1
		explain("C 撒葱","收火撒葱，最后一颠让葱花散开。")
		return
	if needed and g.progress>=4. and g.MAIN in g.entered:
		if frames-toss_at>54 and g.rebound<=0.:
			key(KEY_SPACE)
			explain("按住空格","酱油落下再接三颠，瞄准金心。" if trial==3 else "盐前一颠、酱前一颠、酱后再一颠。")
		return
	if item and g.progress>=item.at and (item.at<0 or g.MAIN in g.entered):
		if item.slot==0 and fine and g.service.strikes<3:
			stir(center)
			return
		if item.slot in g.pantry.METERED:
			var dose=g.seasoning.target(item.slot)
			var help="按住 Z，进入绿区松开，太早油少，太晚油多。"
			if item.slot!=10:
				var w=g.seasoning.limits(-1,item.slot)
				help="目标入锅熟度 "+g.seasoning.range_text(w)+"  "+g.seasoning.heat_text(w)+"  ·  用量进绿区就松开"
			explain("%s %s  %.2f 秒"%[g.pantry.KEY_LABELS[item.slot],g.pantry.item_name(item.slot),dose],help)
			key(g.pantry.HOTKEYS.find_key(item.slot))
		else:drag_ingredient(item,center)
		return
	if not item and g.progress>=(96. if trial==1 else 95.) and g.chef.under()=="":
		explain("Enter 出锅","检查主食和所有配菜，趁热装盘。")
		key(KEY_ENTER);key(KEY_ENTER,false)
		return
	if g.noodles and g.progress>=8. and g.service.lifts<(2 if ticket.style==9 or ticket.get("id")==4 else 1) and frames-lift_at>=58:
		lift_at=frames
		key(KEY_I)
		explain("I 挑面","挑起一小束，松开让面条滑回锅里。")
		return
	if g.impacts<goal and g.progress>=27. and g.progress<82. and frames-toss_at>54 and g.rebound<=0.:
		key(KEY_SPACE)
		explain("按住空格","蓄力到金色中心再松开，别一直按住。")
		return
	if frames-toss_at>54:
		explain("鼠标左右滑",("蛋炒嫩一点，熟度 55–68% 时让酱油落锅。" if trial==0 else "猛火点酱，出锅前收火。") if fine else "滑过锅底，快推翻起，慢推摊开。")
	stir(center)

func hud():
	var g=game
	var ui=g.get_node("HUD/Panel")
	if g.phase!="plate":
		g.draw_sides()
		g.gold_fx()
		g.service.meter()
		g.seasoning.draw()
		g.mouse_cook.draw()
		if cursor.x>=0.:
			ui.draw_circle(cursor,11,Color("422312aa"))
			ui.draw_arc(cursor,10.,0.,TAU,28,Color("ffeeb5"),2.4,true)
			ui.draw_circle(cursor,3.6,Color("ffd675"))
