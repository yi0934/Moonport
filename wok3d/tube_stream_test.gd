extends SceneTree
# Run with the native extension and a real rendering device. Compare a cold
# surface, a second pose and another dish with Godot's ordinary mesh builder.
var failed=false

func check(ok,label):
	if not ok:
		push_error(label)
		failed=true

func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or not RenderingServer.get_rendering_device():
		print("SKIP tube stream: requires a rendering device")
		quit()
		return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.service.persist=false
	if not g.stream_tubes:
		push_error("Build the current native extension before running this test")
		quit(1)
		return
	var surface
	for step in 3:
		if step!=1:
			g.noodles=true
			g.rebuild_food()
		check(g.strands.size()==57,"physical strand count")
		for i in g.strands.size():
			var pts=PackedVector3Array()
			for k in 24:
				var h=1.25+.2*sin(k*.32+i)+step*.36
				pts.append(Vector3((k-12)*.1,h,(i-28)*.035))
			g.strands[i].pts=pts
		g.render_rods()
		if step==0:surface=g.tube_instance.mesh
		check(g.tube_instance.mesh==surface and g.stream_tubes,"reuse streaming surface")
		await RenderingServer.frame_post_draw
		compare(g,surface)
		if step==1:
			g.noodles=false
			g.rebuild_food()
			check(g.rice.N==7600,"unchanged rice count")
	g.queue_free()
	await process_frame
	print("Tube stream: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func compare(g,surface):
	var p=57*24+1
	var n=57*47*6
	var data=ClassDB.class_call_static("WokSoftRods","build_tubes",g.tube_points)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=data.slice(p,p+n)
	arrays[Mesh.ARRAY_NORMAL]=data.slice(p+n)
	arrays[Mesh.ARRAY_COLOR]=g.tube_color
	arrays[Mesh.ARRAY_INDEX]=g.tube_index
	var ref=ArrayMesh.new()
	ref.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var expected=RenderingServer.mesh_get_surface(ref.get_rid(),0)
	var actual=RenderingServer.mesh_get_surface(surface.get_rid(),0)
	check(expected.index_data==actual.index_data,"topology")
	check(expected.attribute_data==actual.attribute_data,"strand colors")
	var a:PackedByteArray=expected.vertex_data
	var b:PackedByteArray=actual.vertex_data
	if a.size()!=20*n or a.size()!=b.size():
		check(false,"unexpected vertex format")
		return
	check(a.slice(0,12*n)==b.slice(0,12*n),"vertex positions")
	# The reference builder quantizes its octahedral vectors to UNORM16.
	for j in range(12*n,20*n,2):
		if absi(a.decode_u16(j)-b.decode_u16(j))>1:
			check(false,"normal/tangent data at byte %d"%j)
			return
