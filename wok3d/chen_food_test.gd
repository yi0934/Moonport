extends SceneTree
const Kitchen=preload("res://chen_kitchen.gd")
const Food=preload("res://dish_visuals.gd")
func _initialize():call_deferred("run")

func counts(dish):
	var active={}
	for batch in dish.live:
		if batch.draw.visible:
			active[batch.id]=active.get(batch.id,0)+batch.mm.visible_instance_count
	return active

func run():
	var g=load("res://main.tscn").instantiate()
	g.sandbox=true
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.service.persist=false
	var m=g.service.mentor
	var l=g.service.line
	var k=Kitchen.new()
	# Fullscreen with a blank demo key is a dialogue shot, not the stoves.
	k.demo="test"
	m.ai=k
	m.running=true
	m.day=2
	var guest={"id":2,"time":10.,"walk":.3,"left":50.,"token":1}
	l.requests[2]={"dish":["","虾仁蛋炒饭",false,[1,0,5]],"style":0,"trial":-1}
	assert(m.assign(guest))
	l.requests[2].dish[3].clear()
	assert(k.pans[1].job.sides==[1,0,5])
	var s=preload("res://chen_stage.gd").new(g)
	for i in [0,2,3]:
		var sides={0:[2,3],2:[4,6],3:[]}
		k.start(i,{"noodle":i==0,"sides":sides[i],"egg":i==3,"style":5 if i==2 else 0},62.)
	s.render(k,.016,false)
	var food=s.pots[1].dish
	assert(s.view.size==Vector2i(352,198))
	assert(food.main[0].multimesh.mesh==g.serving_seed)
	assert(food.main[0].multimesh.instance_count==g.rice.mm.instance_count)
	assert(counts(food)=={0:14,1:6,5:26,7:26})
	assert(food.groups[10].mm.mesh==g.food_meshes.shrimp)
	assert(s.pots[0].dish.main[1].mesh==g.bed_mesh)
	assert(s.pots[0].dish.main[2].mesh.surface_get_array_len(0)==57*47*7)
	assert(counts(s.pots[0].dish)=={2:16,3:25})
	assert(counts(s.pots[2].dish)=={4:16,8:26})
	assert(counts(s.pots[3].dish)=={5:26})
	k.pans[2].p=73.
	k.pans[1].p=88.
	k.pans[1].doses[1]=.55
	k.pans[1].soy_age=2.
	s.render(k,.016,true)
	assert(counts(s.pots[2].dish)[6]==54)
	assert(counts(food)=={0:14,1:6,5:26,7:26})
	var shade=Food.staple_color(false,88.,0.,true,false,.55,2.)
	assert(food.shader.get_shader_parameter("tint").is_equal_approx(shade))
	assert(g.grain_mat.albedo_color==Color.WHITE)
	assert(food.groups[10].draw.material_override!=g.prawn_finish)
	k.begin(1,"serve",1.)
	k.age=.92
	s.render(k,.016,true)
	assert(s.pots[1].plate==1.)
	k.pans[1].job={}
	s.render(k,.016,false)
	assert(food.root.visible and counts(food)[1]==6)
	k.start(1,{"noodle":true,"side":2,"egg":false,"style":0},71.)
	s.render(k,.016,false)
	assert(counts(food)=={2:16} and not food.groups[10].draw.visible)
	assert(not food.main[0].visible and food.main[2].visible)
	assert(s.pots[1].plate==0.)
	s.plate_pair({1:{"noodle":true,"sides":[2,3],"soy":.31},2:{"noodle":true,"sides":[2,3],"soy":.65}})
	assert(s.paired.get_child_count()==2)
	var served={1:{"noodle":true,"sides":[2]},2:{"noodle":false,"sides":[3]}}
	var plate=s.plate_displays[0]
	s.prep_pair(served)
	assert(is_same(s.plate_sources[0],served[1]) and not is_same(s.plate_sources[1],served[2]))
	s.plate_pair(served)
	assert(s.paired.get_child_count()==2 and plate==s.plate_displays[0])
	assert(counts(plate)=={2:16} and not s.plate_displays[1].noodle)
	s.fill_supper({"noodle":false,"sides":[5,6],"egg":true,"eggs":2})
	assert(counts(s.supper_dish)=={5:52,7:26,8:26})
	# Shared immutable geometry must not make two burners share cooked colours.
	l.career.configure([7])
	var side=l.career.stock[0]
	var one=s.pots[0].dish.batch(side,0)
	var two=s.pots[1].dish.batch(side,0)
	assert(one.mm.mesh==l.career.model(side) and one.mm.mesh==two.mm.mesh)
	assert(one.draw.material_override!=two.draw.material_override)
	assert(one.draw.material_override==one.colors[0][0])
	print("PASS ticket, shared grains and tubes, seven sides, egg, scallion, colour, two views, service and reuse")
	g.queue_free()
	await process_frame
	quit()
