extends RefCounted
# Asymmetric cooked grain with a shallow longitudinal furrow and a blunt germ end.
static func build(material):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[[-.064,.003],[-.058,.018],[-.042,.027],[-.013,.031],[.024,.030],[.051,.025],[.061,.016],[.064,.002]]
	for j in profile.size():
		var y=profile[j][0]
		var r=profile[j][1]
		for k in 9:
			var a=k*TAU/9.
			var dip=.84 if k==0 else 1.
			st.add_vertex(Vector3(r*cos(a)*dip+y*y*1.84,y,.89*r*sin(a)))
			if j:
				var i=j*9+k
				var b=j*9+(k+1)%9
				for index in [i-9,b-9,i,i,b-9,b]:st.add_index(index)
	st.generate_normals()
	st.set_material(material)
	return st.commit()

