extends RefCounted
# A small plate-local height field, sampled at landing and at rest. Each stove owns
# its texture. All 7,600 kernels read it in the existing MultiMesh draw call.
const GRID=64
var heights=PackedFloat32Array()
var relief:ImageTexture
var paints=[]
var fade=-1.
var settling=false
var ready_at=0.

func clear():
	if paints.is_empty():return
	for mat in paints:
		mat.set_shader_parameter("dish",Vector4.ZERO)
		mat.set_shader_parameter("relief",null)
	paints.clear()
	settling=false
	fade=-1.

func mark(at:Vector3,top:float,r:int=0):
	var x=clampi(int(at.x*16.+32.),0,63)
	var z=clampi(int(at.z*16.+32.),0,63)
	if r==0:
		var k=x+GRID*z
		heights[k]=maxf(heights[k],top)
		return
	for row in range(maxi(0,z-r),mini(GRID,z+r+1)):
		for col in range(maxi(0,x-r),mini(GRID,x+r+1)):
			var d=(row-z)*(row-z)+(col-x)*(col-x)
			if d>r*r:continue
			var k=col+GRID*row
			heights[k]=maxf(heights[k],top-.013*d)

func bake(g):
	heights.resize(GRID*GRID)
	heights.fill(.08)
	if g.noodles:
		for path in g.plated_paths:
			var last=path[0]
			for pt in path:
				mark(pt,pt.y+.032,1)
				mark((last+pt)*.5,(last.y+pt.y)*.5+.032,1)
				last=pt
	elif g.rice:
		# The native worker owns the next simulation packet. Read the
		# existing draw buffer, which also covers the portable backend.
		var data:PackedFloat32Array=g.rice.data
		for i in range(0,data.size(),16):
			var y=data[i+7]
			if y<1.18:mark(Vector3(data[i+3],y,data[i+11]),y+.025)
	for data in g.portions:
		var node=data[0]
		if not node.visible:continue
		var p=g.food.to_local(node.global_position)
		if p.y>1.28:continue
		var size=node.mesh.get_aabb().size*node.scale
		mark(p,p.y+size.y*.32,clampi(roundi((size.x+size.z)*2.7),1,3))
	var map=Image.create_from_data(GRID,GRID,false,Image.FORMAT_RF,heights.to_byte_array())
	map.generate_mipmaps()
	if relief:relief.update(map)
	else:relief=ImageTexture.create_from_image(map)
	if not paints.is_empty():return
	paints=[g.strand_mat if g.noodles else g.grain_mat,g.prawn_finish,g.dining.china]
	for pair in g.colors:paints.append(pair[0])
	for mat in paints:mat.set_shader_parameter("relief",relief)
	ready_at=g.clock

func update(g):
	if g.phase!="plate":
		clear()
		return
	if not g.dining.table:return
	if settling and g.rice and g.rice.frozen:
		settling=false
		bake(g)
	if fade>=1.:return
	if paints.is_empty():
		if g.physical_plate():
			if g.clock-g.served_at<1.93:return
			settling=not g.rice.frozen
		elif g.clock-g.served_at<1.2:return
		bake(g)
	fade=smoothstep(0.,.48,g.clock-ready_at)
	var p=g.food.global_position
	for mat in paints:mat.set_shader_parameter("dish",Vector4(p.x,p.y,p.z,fade))
