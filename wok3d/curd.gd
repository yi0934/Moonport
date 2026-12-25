extends RefCounted
static func build(seed):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	st.set_material(m)
	for i in 13:
		var a=PI*(i/12.-.5)
		for j in 28:
			var b=TAU*j/28.
			var edge=1.+.093*sin((3+int(seed*.6))*b+seed)+.144*cos(3*b-seed)+.047*sin(9*b+seed*5.)
			var x=cos(b)*cos(a)*edge
			var z=sin(b)*cos(a)*edge
			var wave=sin(x*(3.8+seed*.65)+z*3.+seed)+.48*sin(7.*z-x*4.)+.18*cos(13.*x+2.*z)
			st.set_color(Color("ed9828").lerp(Color("fff8b8"),clampf(.66+.31*wave,0.,1.)))
			st.add_vertex(Vector3(.165*x,.055*sin(a)+.024*wave+.017*z*z,.119*z))
			if i:
				var k=i*28+j
				var e=i*28+(j+1)%28
				for idx in [k-28,e-28,k,k,e-28,e]:st.add_index(idx)
	st.generate_normals()
	return st.commit()
