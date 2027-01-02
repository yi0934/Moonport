extends RefCounted
# The stall, cut-scenes and demonstration kitchen have distinct clocks.
const Comic=preload("res://title/chen_comic.gd")
const Kitchen=preload("res://chen_kitchen.gd")
const Stage=preload("res://chen_stage.gd")
const Recipe=preload("res://chen_recipe.gd")
var lesson
var next_hob=1
var observing=false
const SPECIAL_SAVE="user://window_shift.cfg"
const PREVIOUS_SAVE="user://window_shift_previous.cfg"
var keep_previous=false
const TITLES=["","这口锅归你","同样的一碗面","点名","师徒同灶"]
const TEA="8df0cb"
const YELLOW="ffd17a"
const INK="211726"
var g
var l
var s
var enabled=false
var alternate=false
var running=false
var stage
var ai
var play
var movie=""
var lines=[]
var elapsed=0.
var duration=0.
var day=0
var due=0.
var orders=0
var net=0
var quality=0
var notes=""
var note_end=-1.
var invited=false
var pair=false
var plates={}
var last_meal={}
var closed_early=false
var ticket=-1
var slow=false
var target=1
var recap=false
var vip_state=""
var tried=false
var retry_token=-1
var retried=[]
var last_state=""
var preview_after=""
func _init(game,service,line):
	g=game;s=service;l=line
func warm_stage():
	# Build and shade the set before the player presses "Open". The render
	# target goes idle after one frame and remains invisible until a scene.
	if stage or DisplayServer.get_name()=="headless":return
	stage=Stage.new(g)
	stage.cam.position=Vector3(0.,3.9,7.9)
	stage.cam.look_at(Vector3(0.,1.,-.38))
	# Warm the four real dishes without starting audio, orders or clocks.
	var rehearsal=Kitchen.new()
	rehearsal.display("opening")
	for i in 4:
		stage.grains(stage.pots[i],rehearsal.pans[i],rehearsal,0.,0.,0.)
	stage.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
func leave_view():
	observing=false
	if stage:stage.inspect=false
func clear():
	keep_previous=false
	leave_view()
	stop_lesson()
	running=false
	enabled=false
	movie=""
	preview_after=""
	if stage:stage.hide()
	if alternate:
		s.book=ConfigFile.new()
		s.book.load(s.SAVE)
		s.waves.clear()
		alternate=false
func new_story():
	# Day zero is automatic setup. Only the player's counter arrangement carries over.
	var prefs=s.home.slots[0].record
	var arrangement=g.counter.saved()
	if prefs:arrangement=prefs.get_value("counter","order",arrangement)
	s.book=ConfigFile.new()
	s.book.set_value("shop","day",0)
	s.book.set_value("counter","order",arrangement.duplicate())
	day=0
	orders=0;net=0;quality=0
	keep_previous=true
	alternate=true
	enabled=true
	s.streak=0
	l.restore_progress()
	l.served=0;l.lost=0;l.remaining=0.
	l.guests.clear()
	l.career.stock.clear()
	l.career.wins=0
	l.career.picked_name=""
	s.waves.clear()
	s.board(true)
func start():
	running=enabled and l.career.managed and l.day<=4
	if not running:
		if stage:stage.hide()
		return
	day=l.day
	next_hob=1
	warm_stage()
	ai=Kitchen.new()
	orders=0;net=0;quality=0;ticket=-1
	due=5.;target=1 if day==1 else 2
	pair=false;invited=false;tried=false;recap=false
	plates.clear()
	last_meal.clear()
	closed_early=false
	vip_state="";retry_token=-1;retried.clear()
	note_end=-1.;notes="";last_state=""
	if day==1:
		cut("opening",21.6,[
			[0.,"电车司机","陈伯，四份！还有一站就换班了！"],
			[2.65,"陈永和","来，帮个忙。拿好饭盒盖，别盖早了。"],
			[5.1,"",""],
			[9.1,"陈永和","一号起锅！二号收汁，三号点酱。"],
			[12.3,"电车司机","陈四锅，你这双手可比咱们电车还快。"],
			[15.25,"我","师傅，刚才第一锅您颠了几下？"],
			[18.2,"陈永和","先把盖子给我。……还真一直拿着啊？"]])
	elif day==2:
		var memory=s.book.get_value("chen","memory","retry")
		var line="昨天那一碗，今天我想再试试。"
		if memory=="salty":line="今天少点盐！我书包够沉了，不想再背水。"
		if memory=="good":line="我还想吃昨天那个，挖到碗底还有蛋的！"
		cut("return",7.2,[[0.,"小满","昨天那碗是你炒的吧？"],[2.1,"小满",line],[4.85,"陈永和","行。给你留着靠窗的位子。"]])
	elif day==3:
		cut("dinner",4.4,[[0.,"陈永和","昨晚谁说让我吃口热的？可别赖账。"],[2.4,"我","放心，今天我来接单。"]])
	else:
		cut("four",0.,[[0.,"陈永和","再搭档一晚，你还守最右边。还是想自己试试？"]])
# Reserve a position, not a ticket. A fresh order or a reset pan must never
# expose the apprentice's seat to the automatic scheduler.
func split_shift():
	return running and l.career.managed and not l.closed
func my_seat():
	return l.seats-1
func player_slot(slot):
	return not split_shift() or slot==my_seat()
func sync_seat():
	if not split_shift():return
	l.focus=my_seat()
	var a=l.guest_at(l.focus)
	ticket=a.token if a and not taken(a) else -1
	g.seasoning.marked=ticket
func hold_for_pair(slot):
	# The two diners approach together after Xiao Man leaves. Wait to give
	# them seats until the player has chosen which bowl to cook.
	return split_shift() and l.day==2 and not pair and slot>=my_seat()-1
func opening_id(i):
	if not split_shift():return -1
	if l.day<=3 and i==0:return 6
	if l.day==3 and i==1:return 8
	return -1
func adapt(id,duo):
	if not split_shift():return
	var b=l.requests[id]
	if duo:
		b.dish[1]="鸡蛋炒面";b.dish[2]=true;b.dish[3]=[]
		b.style=1 if duo==1 else 0
	if l.day==3 and id==17 and b.kind==1:
		b.style=0;b.trial=0
func stop_lesson():
	if lesson:
		lesson.close()
		lesson=null

func demonstrate(a,back_to_judge=false):
	if not a:
		hint("先点一位正在等餐的客人。")
		return
	var job=Recipe.from_guest(l,a)
	preview_after="judge" if back_to_judge else ""
	if stage:stage.hide()
	g.keys.clear()
	g.mouse_cook.reset()
	g.audio.fry.volume_db=-80.
	lesson=preload("res://chen_lesson.gd").new(g,job)
	movie="lesson"
	elapsed=0.
	slow=false
	lines=[]

func cut(key,length,script):
	leave_view()
	movie=key;elapsed=0.;duration=length;slow=false;lines=script
	play=Kitchen.new()
	if key=="opening":play.display(key)
	else:
		play.last=1
		play.time=0.
	g.audio.fry.volume_db=-80.
	g.keys.clear();g.mouse_cook.reset()
	if stage:
		stage.hide()
		stage.follow=-.79
		if key=="opening":stage.render(play,0.,true)
func watching():
	return movie!=""
func close_cut():
	var old=movie
	if old=="lesson":stop_lesson()
	movie="";slow=false
	if stage:
		stage.hide()
		stage.current=null
	if old=="opening":
		cut("first",13.85,[[0.,"小满","今天数学一百分！来碗蛋炒饭，我自己付。"],[2.9,"我","我也得炒到一百分？"],[4.65,"陈永和","她考完了，你也放学了。去，炒熟就行。"],
			[7.9,"小满","咦，那只小猫举爪子了。她也要点单吗？"],
			[10.3,"陈永和","她是咱家的吉祥物。举了爪，咱就开张喽！"]])
	elif old in ["first","return","dinner"]:
		if old=="first" and keep_previous and not s.save():
			s.menu()
			s.screen="load"
			s.home.message="无法保存新进度，已返回存档页。请检查磁盘空间。"
			return
		sync_seat()
		hint("你炒最右边那盘。移到菜图上看做法，T 看示范。" if old=="first" else "最右边归你，其他的我来。按 T 看示范。",6.)
	elif old=="lesson" and preview_after=="judge":
		preview_after="";judge();elapsed=4.5
	elif old=="plates":promise()
	elif old=="table":
		cut("signal",8.,[[0.,"收银机","离线状态 · 收到一张未登记订单"],[4.6,"陈永和","这摊号，你爷爷早就不用了……"]])
	elif old in ["book","promise","signal"]:
		running=false
func close_night():
	if not running:return
	# Retain the old gross/net slots. New shifts credit the whole receipt.
	s.book.set_value("chen","summary",[l.day,orders,net,net,quality,ai.total_gold,closed_early])
	if day==1:
		cut("book",8.6,[[0.,"旧账本","盐重了，明天少一点。"],[2.34,"我","这是爷爷写的？"],[4.43,"陈永和","我写的。头一天上灶，你爷爷喝了三碗汤。"]])
	elif day==2:
		if plates.size()==2:
			cut("plates",5.5,[[0.,"花店小桃",plates[1].words],[2.68,"报亭爷爷",plates[2].words]])
		else:promise()
	elif day==3:
		var text="陈伯，您先吃吧。我等靠窗这位。"
		if s.book.get_value("chen","memory","")!="good":text="陈伯，今天让我们俩再试一回呗。"
		var end_text="明天多炒两口。今天没吃够。" if l.served else "明天开门前，咱俩先炒给自己吃。"
		cut("table",10.35,[[0.,"小满",text],[3.05,"我","师傅，饭给您留着呢，趁热。"],[5.77,"陈永和","明天……"],[7.3,"陈永和",end_text]])
	else:
		running=false
		if stage:stage.hide()
func promise():
	cut("promise",9.4,[[0.,"我","师傅，您怎么现在才吃？饭都凉了。"],[3.2,"我","明天我多接一张，您趁热吃。"],[5.96,"陈永和","明天有个人来，我可不敢替你答应。"]])
func hint(words,seconds=3.):
	notes=words;note_end=g.clock+seconds
func available(a):
	return a and a.time>=a.walk+.26 and a.left>0. and not taken(a)
func taken(a):
	return running and a and a.get("chen",false)
func mark(a):
	if not a or taken(a) or not player_slot(a.seat):return
	g.seasoning.marked=a.token
	l.focus=a.seat
	ticket=a.token
func lookup(token):
	for a in l.guests:
		if a.token==token:return a
	return null
func assign(a,requested=false):
	if not running or l.closed or not available(a):return false
	if split_shift() and player_slot(a.seat) and not requested:return false
	var slot=-1
	for j in 3:
		var candidate=1+posmod(next_hob-1+j,3)
		if ai.pans[candidate].job.is_empty():
			slot=candidate;break
	if slot<0:return false
	next_hob=slot%3+1
	ai.start(slot,Recipe.from_guest(l,a))
	a["chen"]=true
	a["hob"]=slot
	if ticket==a.token:ticket=-1
	if g.seasoning.marked==a.token:g.seasoning.marked=-1
	due=ai.time+([0.,20.,17.,17.,27.][day])
	if not orders and day!=2 and ai.pans.filter(func(p):return not p.job.is_empty()).size()==1:due=ai.time+8.75
	return true
func collect():
	while not ai.finished.is_empty():
		var dish=ai.finished.pop_front()
		var a=lookup(dish.job.token)
		if not a or not taken(a):continue
		# A served recipe earns the same quality multiplier and tip as a full
		# player order. Chen never borrows the player's streak or trial rewards.
		var pay=roundi(dish.job.price*100*g.chef.quality_multiplier(dish.score))+l.quality_tip(dish.score)
		if a.get("duo",0):
			var meal=dish.job.duplicate(true)
			meal.merge({"soy":dish.doses[1],"char":dish.char,"p":dish.p,"onion":dish.added.has(2),"owner":"师傅","words":"嗯，香得很，还吃得出菜味。" if a.duo==1 else "就这口酱香，给我留一双筷子。"},true)
			plates[a.duo]=meal
		net+=pay;orders+=1;quality+=dish.score
		s.book.set_value("shop","cash_cents",l.cash()+pay)
		l.street.leave(a,true,true)
		l.guests.erase(a)
		l.drawn.erase(a.token)
		s.save()
		hint("师傅送出%s  ·  %d 分   入账 %s"%[dish.job.title,dish.score,l.money(pay)],3.)
func offer_retry(a,b):
	# Defer the transaction itself, not just the reaction. A replacement plate
	# must not grant a second sale, discovery, streak or achievement.
	if not running or l.finishing or l.remaining<25. or a.left<25. or a.token in retried:return false
	var first=day==1 and a.id==6 and a.token==0
	var exam=day==3 and a.id==17 and b.kind==1
	if first and (b.dish.raw or g.progress<85. or g.char_level>=18.):
		cut("retry",0.,[[0.,"小满","这几粒咬着硬。再炒一会儿行吗？" if b.dish.raw or g.progress<85. else "咦，这边有点苦。"]])
	elif exam and not b.won:
		var line=l.encore.advice(a.id,b) if b.has("dish") else b.why.left(21)
		if g.seasoning.contact.get(6,-1.)>68.:line="饭是饭，酱是酱。下一锅早点淋酱。"
		elif g.progress<94.:line="我坐得住，再给它两铲的工夫。"
		elif g.progress>98.:line="刚才我闻到香味那会儿，起锅正好。"
		cut("retry",0.,[[0.,"退休校长",line]])
	else:return false
	retry_token=a.token
	return true
func on_plate(a,b):
	if not running:return
	last_meal=preload("res://dish_visuals.gd").player(g)
	var msg=""
	if a.get("duo",0) and g.noodles:
		var review=b.feedback
		if b.why.contains("酱油过量"):review="今天酱香盖过菜味啦。"
		elif b.pct==100 and b.dish.score>=70 and a.id==8:review="下回我还点清鲜的，吃完还能闻出花香。"
		plates[a.duo]=last_meal.duplicate(true)
		plates[a.duo].merge({"owner":"你","words":review})
	if a.id==6:
		var salt=b.why.contains("盐过量")
		var good=not b.dish.raw and b.pct==100 and l.missing_base(a.id).is_empty() and b.dish.score>=60 and g.char_level<12.
		if salt:msg="陈伯，给我一杯水。大杯的。"
		elif good:
			msg="咦，这勺底下也有蛋！" if a.token==0 else "还想再来一勺！"
			if b.get("craft",0):msg="比考满分还开心，再来一勺！"
			if s.book.get_value("chen","memory","")=="salty":msg="这杯水今天归您了，陈伯！"
		if day<=2:
			s.book.set_value("chen","memory","salty" if salt else ("good" if good else "retry"))
			s.save()
	if b.kind==1 and day==3:
		vip_state="won" if b.won else "tried"
		if b.won:msg="改什么？我都吃第二口了。"
		else:hint("校长  ·  "+l.receipt,3.4)
	if msg!="" and not b.dish.raw:
		l.reaction.text=msg
		b.feedback=msg
	if day==3 and b.kind==1 and b.won:
		recap=true
	ticket=-1
func judge():
	cut("judge",0.,[[0.,"退休校长","永和，还颠四口锅给我看？"],[2.45,"陈永和","您一来我就手抖。"],[4.42,"退休校长","我想吃靠窗那口锅炒的。蛋嫩一点，别炒老了。"]])
func decide(which):
	var old=movie
	if old=="retry":
		var guest=lookup(retry_token)
		close_cut()
		if not guest:return
		if which==2 and not assign(guest,true):
			hint("师傅正忙，可以先送餐或再炒一次。")
			return
		retried.append(retry_token)
		if which==0:
			l.deliver(guest.seat)
		else:
			l.clear_pan()
			if which==1:mark(guest)
			elif guest.id==17:vip_state="teacher"
	elif old=="judge":
		var a=l.guest_at(my_seat())
		if which==1:
			demonstrate(a,true)
			return
		close_cut()
		if which==0:
			mark(a);vip_state="mine";hint("先放盐，55–68% 淋酱油，九成半出锅。")
		elif assign(a,true):
			vip_state="teacher";hint("永和，你这铲子还是喜欢往左拐。")
		else:
			vip_state="mine";mark(a);hint("我的灶还没空，这张先给你留着。")
	elif old=="pair":
		close_cut()
		l.arrive(my_seat(),1+which)
		l.arrive(my_seat()-1,2-which)
		sync_seat()
		hint("你做右边的%s面，旁边这盘我来。"%["清鲜","家常"][which],4.)
	elif old=="four":
		close_cut()
		if which==1:
			running=false
			if stage:stage.hide()
		else:
			hint("最右边归你，其他的我来。按 T 看示范。",6.)
		l.seat_opening()
	elif old=="help":
		close_cut()
		if which==0 and assign(lookup(ticket),true):hint("这张我来。你接下一张吧。")
		elif which==0:hint("我的灶还没空，先等一会。")
	elif old=="early":
		close_cut()
		if which==0:fast_close()
func fast_close():
	# Only complete tickets already accepted. No synthetic sales or new arrivals.
	closed_early=true
	while l.remaining>.02 and ai.pans.any(func(p):return not p.job.is_empty()):
		var dt=minf(.25,l.remaining)
		ai.tick(dt);l.remaining-=dt
		collect()
		ai.events.clear()
	l.end_shift()
func options():
	match movie:
		"retry":return ["按成品结算","我重做一次","请师傅补一份"]
		"judge":return ["我来炒","请师傅示范","师傅来做"]
		"pair":return ["我做清鲜","我做家常"]
		"four":return ["师徒继续搭档","我想独立试试"]
		"help":return ["交给师傅","还是我做"]
		"early":return ["结清在做的单，收摊","继续营业"]
	return []
func tick(dt):
	if not running:return
	if watching():
		var speed=.44 if slow else 1.
		elapsed+=dt*speed
		if lesson:
			lesson.tick(dt*speed)
			if lesson.done:
				var problem=lesson.failed
				close_cut()
				if problem!="":hint(problem)
			return
		if movie=="opening":play.tick(dt*speed)
		if movie=="opening" and stage:
			if elapsed<12.3:stage.render(play,dt*speed,true,slow)
			else:
				stage.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
				stage.play_audio(play,true)
		if duration>0. and elapsed>=duration:close_cut()
		return
	if l.closed:return
	ai.tick(dt)
	collect()
	if l.finishing:
		leave_view()
		return
	var free=g.phase=="prep" and g.active<0 and g.jobs.is_empty() and g.mouse_cook.dragging<0 and g.entered.is_empty()
	if free and recap:
		recap=false
		cut("medal",8.85,[[0.,"退休校长","你爷爷炒这碗，爱把蛋留得大一点。"],[3.05,"我","那我下次改。"],[5.03,"退休校长","改什么？我都吃第二口了。"]])
		return
	if split_shift():sync_seat()
	elif not lookup(ticket) and g.seasoning.customer()>=0:ticket=g.seasoning.marked
	var mine=l.guest_at(my_seat())
	if day==2 and not pair and not mine and not l.paid and l.remaining>l.closing_buffer():
		pair=true
		cut("pair",0.,[[0.,"花店小桃","炒面清爽点，吃完还得闻得出花香。"],[2.54,"报亭爷爷","我也来一盘，照老样子。"],[4.56,"陈永和","挑个口味吧，最右边那盘你来。"]])
		return
	if day==3 and not invited and free and available(mine) and mine.id==17:
		invited=true
		judge()
		return
	if l.remaining>=23.:
		var best=null
		for a in l.guests:
			if split_shift() and player_slot(a.seat):continue
			if not available(a) or a.token==g.seasoning.marked or a.token==ticket or l.career.kind(a.id):continue
			if a.get("duo",0):
				best=a
				break
			if ai.time>=due and (not best or a.left<best.left):best=a
		if best:assign(best)
	# Plating and challenge instructions completely cover the small view.
	# Keep simulation, tickets, payouts and sound running while the GPU rests.
	if not stage:ai.events.clear()
	elif g.phase=="plate" or (not observing and l.career.kind(g.seasoning.customer())):
		stage.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		stage.play_audio(ai,false)
	else:stage.render(ai,dt,false)
	if g.phase=="cook":
		var text=""
		if g.char_level>6.:text="快翻底，再把火往下收一档。"
		elif g.MAIN in g.entered and not g.pending(g.EGG1) and not g.pending(g.EGG2):text="别忘了鸡蛋，按 X 打一颗。"
		elif g.MAIN in g.entered and s.strikes<2 and g.progress>8. and g.progress<15.:text="铲子往底下钻。对，掀起来。"
		elif g.MAIN in g.entered and g.seasoning.next_pour(g.seasoning.customer())>=0:
			var id=g.seasoning.customer()
			var i=g.seasoning.next_pour(id)
			var w=g.seasoning.limits(id,i)
			if g.progress<w.x and g.seasoning.prerequisite(id,i,w)=="":
				if i==0:text="看熟度条，盐和酱油落锅时要在绿区。"
				else:text="酱油等到 %d%%，沿锅边淋。"%w.x
			else:
				text=g.seasoning.cue(id)
				if text.begins_with("现在按住"):text+="，用量到绿区就松开。"
		elif g.progress>=72 and not g.pending(g.ONION):text="收尾撒葱，按 C，翻匀就起锅。"
		elif g.gold_count>0 and not tried:
			text="哟，有点你爷爷的意思了。";tried=true
		if text!="" and text!=last_state and note_end<=g.clock:
			hint(text,2.45);last_state=text
func input(e):
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var click=e is InputEventMouseButton and e.pressed and e.button_index==1
	var p=e.position if click else Vector2(-99,-99)
	if not running:return false
	if watching():
		var opts=options()
		if not opts.is_empty():
			var n=key-KEY_1
			if key in [KEY_SPACE,KEY_ENTER]:n=0
			if key==KEY_ESCAPE and movie=="retry":
				close_cut()
				return true
			if key==KEY_ESCAPE:n=1 if movie in ["help","early"] else 0
			for i in opts.size():
				if option_rect(i,opts.size()).has_point(p):n=i
			if n>=0 and n<opts.size():decide(n)
		elif movie in ["lesson","opening"] and (key==KEY_TAB or (click and p.y<80 and p.x>845 and p.x<1094)):slow=not slow
		elif key in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE] or click:close_cut()
		return true
	if l.closed or l.finishing or g.phase=="plate":return false
	if observing:
		if key in [KEY_Y,KEY_ESCAPE,KEY_SPACE,KEY_ENTER] or click:leave_view()
		return true
	if g.phase=="prep" and g.active<0 and g.jobs.is_empty() and g.mouse_cook.dragging<0 and (key==KEY_Y or Rect2(106,427,104,32).has_point(p)):
		observing=true
		g.keys.clear()
		g.mouse_cook.reset()
		if stage:
			stage.inspect=true
			stage.render(ai,0.,false)
		return true
	if p.y<195 and p.x>177 and p.x<1107:
		var a=l.guest_at(l.slot_at(p.x))
		if a and not player_slot(a.seat) and not taken(a):
			hint("这桌我来，你看最右边那位。")
			return true
		if taken(a):
			if g.phase=="prep" and g.active<0 and g.jobs.is_empty() and g.mouse_cook.dragging<0:demonstrate(a)
			else:hint("师傅正在炒这份。空锅时点这位客人可看全程。")
			return true
		if not available(a):return true
		if a.id==17 and day==3 and not invited:
			if g.phase=="prep":
				invited=true;judge()
			else:hint("校长等你空锅再来。")
			return true
		mark(a)
	if g.phase!="prep" or g.mouse_cook.dragging>=0 or g.active>=0 or not g.jobs.is_empty():return false
	if key==KEY_T or Rect2(9,427,200,125).has_point(p):
		var selected=lookup(g.seasoning.marked)
		if not selected:selected=lookup(ticket)
		if not selected:selected=l.guest_at(l.focus)
		if not selected and not split_shift() and l.guests.size():selected=l.guests[0]
		demonstrate(selected)
		return true
	if key==KEY_H or Rect2(9,555,97,46).has_point(p):
		if available(lookup(ticket)):
			cut("help",0.,[[0.,"陈永和","手上忙？这张单要我来吗？"]])
		else:hint("先选一张你想交给我的单。")
		return true
	if key==KEY_B or Rect2(110,555,97,46).has_point(p):
		if l.served>=target:cut("early",0.,[[0.,"陈永和","手上的单我来收尾，还想再炒一锅吗？"]])
		else:hint("今天试着自己完成 %d 单，慢慢来。"%target)
		return true
	return false
func option_rect(i,n):
	return Rect2(640.-n*148.+i*296.+7.,631.,282.,59.)
func lesson_hud(ui):
	var d=lesson
	var cook=d.game
	var job=d.ticket
	ui.draw_texture_rect(d.view.get_texture(),Rect2(0,0,1280,720),false)
	g.box(16,16,803,88,"251825f3",19)
	Comic.pose(ui,3 if d.plated>=0 else (2 if cook.active>=0 else 0),Rect2(19,18,81,81))
	g.t(103,49,215,"陈伯示范  ·  "+job.who,18,YELLOW)
	g.t(319,50,490,job.title,23)
	g.t(104,83,704,"%s口味    ·    %d 档    %d°C    ·    熟度 %d%%    ·    %s"%[cook.seasoning.profile(-1)[0],cook.level()+1,cook.heat,cook.progress,"装盘" if d.plated>=0 else "%d / %d  下料"%[d.step_id,d.plan.size()]],17,TEA)
	g.box(872,21,192,43,"231828eb",17)
	g.t(872,49,192,"Tab  恢复原速" if slow else "Tab  慢动作",17,TEA)
	g.box(1083,21,172,43,"211423e9",17)
	g.t(1083,49,172,"空格  返回",17)
	g.box(76,615,1128,78,"231823f6",23)
	g.box(91,628,245,50,"a13c29",16)
	g.t(91,661,245,d.label,21)
	g.t(338,661,842,d.note,21)
	g.mascot.at_stove(elapsed,"lesson",cook)
	if cook.seasoning.holding>=0:
		var target=cook.seasoning.target(cook.seasoning.holding)
		g.box(96,679,234*minf(1.,d.hold/target),5,YELLOW,2)

func draw():
	var ui=g.get_node("HUD/Panel")
	if lesson:
		lesson_hud(ui)
		return
	if not running or not stage:return
	if watching():
		Comic.page(self,ui)
		return
	if l.closed:return
	for a in l.guests:
		if a.time<a.walk+.26 or (not split_shift() and not taken(a)):continue
		var mine=not taken(a) and player_slot(a.seat)
		var xx=182+a.seat*l.stride()
		var label="你掌勺" if mine else "陈师傅"
		if taken(a):label="师傅 · %d 灶"%(a.hob+1)
		var w=82 if l.seats==4 else 96
		g.box(xx,67,w,29,"b94720" if mine else "10645c",11)
		g.t(xx,87,w,label,14)
	if g.phase=="plate":
		g.mascot.at_stove(g.clock)
		return
	var pan=ai.pans[ai.last]
	var active=not pan.job.is_empty()
	if observing:
		Comic.observe(self,ui)
		return
	g.mascot.at_stove(g.clock)
	var tracked=g.seasoning.customer()
	if l.career.kind(tracked) or (g.phase=="cook" and l.extra_tip.active(tracked)):return
	g.box(10,430,196,120,"0b1e31",9)
	var window=Comic.inset(ui,ai,g.phase=="prep")
	ui.draw_texture_rect(stage.view.get_texture(),window,false)
	g.box(10,521,196,29,"261927df",9)
	g.t(10,541,196,("%d 灶  %s  ·  %s"%[ai.last+1,"面" if pan.noodle else "饭",ai.describe()]) if active else "陈师傅  %d 单  ·  金心 %d"%[orders,ai.total_gold],14,YELLOW)
	if g.phase=="prep":
		g.box(10,430,91,23,"175b57ea",7)
		g.t(10,446,91,"T 学这单",13)
		g.box(106,430,100,23,"612b2aea",7)
		g.t(106,446,100,"Y 看师傅",13)
		for i in 2:
			g.box(10+i*101,557,95,41,"165e57" if i==0 or l.served>=target else "503440",11)
			g.t(10+i*101,583,95,"H 帮忙" if i==0 else ("B 收摊" if l.served>=target else "掌勺 %d/%d"%[l.served,target]),15)
	if g.clock<note_end and notes!="" and not (g.wind>0. or g.launch_t>=0.):
		g.box(216,209,441,36,"301c27ec",18)
		g.t(216,234,441,"陈师傅    "+notes,15 if notes.length()>21 else 16,YELLOW)
