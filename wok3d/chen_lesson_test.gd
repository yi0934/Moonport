extends SceneTree
# Headless replay of the same mouse + keyboard events used on the lesson stove.
const Lesson=preload("res://chen_lesson.gd")
const Recipe=preload("res://chen_recipe.gd")
const Kitchen=preload("res://chen_kitchen.gd")
func _initialize():call_deferred("run")

func run():
	var host=load("res://main.tscn").instantiate()
	host.sandbox=true
	root.add_child(host)
	host.set_process(false)
	host.set_process_input(false)
	var s=host.service
	s.persist=false
	s.mode="order"
	s.book=ConfigFile.new()
	s.book.set_value("counter","order",[1,11,0,4,13,8,7,12,9,6,3,5,10,2])
	s.book.set_value("v2","gear",[5,6])
	s.line.career.managed=true
	s.line.career.stock=[0,1,2,3,4,5,6]
	s.line.day=3
	var unchanged=s.book.encode_to_text()
	var done=0
	for row in [[6,false,[],0,-1],[8,true,[0],1,-1],[2,true,[2,0],2,-1],
			[3,false,[1],3,-1],[0,false,[0],4,-1],[5,false,[1,0],5,-1],
			[7,true,[3,4],6,-1],[14,false,[3,1],7,-1],[16,true,[2,3],8,-1],
			[4,true,[3],9,-1],[0,false,[0],10,-1],[25,false,[5,6],0,-1],
			[17,false,[0],0,0],[17,false,[0],2,1],[12,false,[3],2,2],[12,false,[0],3,3]]:
		var job={"id":row[0],"noodle":row[1],"sides":row[2],"style":row[3],"egg":true,"trial":row[4],"who":"测试","title":"示范"}
		var ai=Kitchen.new()
		ai.start(2,job)
		assert(ai.pans[2].added.is_empty() and not ai.pans[2].main)
		ai.tick(1.1)
		assert(ai.pans[2].added.keys()==[10] and ai.pans[2].p==0.)
		ai.tick(40.)
		assert(ai.finished.size()==1)
		var meal=ai.finished[0]
		var plan=Recipe.plan(job)
		assert(meal.added.keys()==plan.map(func(p):return p.slot))
		assert(meal.gold==Recipe.tosses(job))
		var d=Lesson.new(host,job)
		var x=d.game
		assert(x.counter.saved()==host.counter.saved())
		while not d.done:d.tick(1./60.)
		assert(d.failed=="" and x.phase=="plate" and x.chef.under()=="")
		assert(x.seasoning.doses.has(x.OIL) and x.seasoning.oil_level()==0)
		assert(x.noodles==job.noodle and x.slid==3 and x.chef.evaluate().score>=70)
		assert(x.seasoning.technique(-1))
		assert(x.seasoning.problem(-1,5)=="" and x.seasoning.problem(-1,6)=="")
		assert(x.EGG1 in x.entered and x.ONION in x.entered and meal.added.has(11) and meal.added.has(2))
		for i in x.SIDE_IDS.size():assert((x.SIDE_IDS[i] in x.entered)==(i in job.sides))
		if job.trial>=0:
			var grades=preload("res://trials.gd").check(x,job.trial,x.chef.evaluate().score)
			assert(grades.states==[1,1,1],grades.reason)
		assert(s.book.encode_to_text()==unchanged and host.entered.is_empty())
		d.close()
		done+=1
		await process_frame
	print("PASS lessons ",done," / 16, both stoves, reordered counter, all ingredients and all taste profiles")
	host.queue_free()
	await process_frame
	quit()
