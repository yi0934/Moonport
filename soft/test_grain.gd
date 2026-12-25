extends SceneTree
const CAP=7840
const HEAD=12
func _initialize():
	if not ClassDB.class_exists("WokSoftRods"):GDExtensionManager.load_extension("res://rope.gdextension")
	var p=PackedVector3Array()
	p.resize(HEAD+7*CAP)
	p[0]=Vector3(1./100.,-1,0)
	p[5]=Vector3(1,0,0)
	var j=HEAD+7600
	p[HEAD]=Vector3(0,1,0)
	p[HEAD+CAP]=Vector3(2,0,0)
	p[HEAD+2*CAP]=Vector3(.033,1,.033)
	for m in [Vector3(.186,.071,.312),Vector3(.089,.34,.124),Vector3(.126,.29,.236)]:
		p[j]=Vector3(m.x+.032,1,0)
		p[j+2*CAP]=m
		var q=ClassDB.class_call_static("WokSoftRods","mix_food",p)
		print("collision ",m," after ",q[HEAD+CAP].x," / ",q[j+CAP].x)
		assert(q[j+CAP].x>0 and q[HEAD+CAP].x<2 and q[7].y>0)
		assert(p[j+CAP].x==0)
	p[j+2*CAP]=Vector3.ZERO
	p[HEAD+1]=Vector3(.066,1,0)
	p[HEAD+CAP]=Vector3.ZERO
	p[HEAD+2*CAP+1]=Vector3(.033,1,.033)
	p[HEAD+4*CAP+3]=Vector3(0,.066,.35)
	p[3].z=1
	for k in 10:p=ClassDB.class_call_static("WokSoftRods","mix_food",p)
	assert(p[7].x==1)
	p[3].x=1
	for k in 20:
		p[1]=p[2]
		p[2]=p[HEAD+1]+Vector3(.02,0,0)
		p=ClassDB.class_call_static("WokSoftRods","mix_food",p)
	assert(p[7].x==0)
	print("PASS rest holds, scoop breaks, momentum transferred in all three contacts")
	quit()
