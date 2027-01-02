extends SceneTree
var g
var n=0
var ending=false
func _initialize():
	g=load("res://main.tscn").instantiate()
	g.sandbox=true
	g.review_grip=true
	root.add_child.call_deferred(g)
func snap(i):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../pose%d.png"%i)
func _process(dt):
	if ending or not g.is_node_ready():return false
	n+=1
	if n==1:g.set_process_input(false)
	if n==4:g.key_down(KEY_O);g.key_down(KEY_E)
	if n==147:g.key_down(KEY_P);g.key_down(KEY_E);g.key_down(KEY_P);g.key_down(KEY_E)
	if n==379:g.zoom_egg=true
	if n in [2,41,85,145,200,224,238,244,251,262,275,285,298,317,388,410,434,451,465,480,503,526]:
		if n==2 or n==285:
			var a=g.arms[1]
			print(a.shoulder,a.elbow,a.wrist,a.fore.transform,a.fore.get_child(0).get_aabb(),a.fore.get_child(0).transform)
		print(n," ",g.active," %.2f"%g.motion," contacts ",g.arms[1].contacts," angles ",g.arms[1].angles)
		if DisplayServer.get_name()!="headless":snap(n)
	if n==539:
		ending=true
		g.queue_free()
		create_timer(.36).timeout.connect(quit)
	return false

