# Sculpt in a local frame: +Z runs wrist to elbow or elbow to shoulder.
def tailor(name,rows,m,parent,fold=0.,phase=0.):
 verts=[];faces=[];N=40
 for j,row in enumerate(rows):
  z,rx,ry=row[:3]
  for i in range(N):
   a=i*T/N
   rip=fold*(.043*sin(5*a+2*z)+.020*sin(9*a-5*z)+.015*sin(3*a+z))
   bias=phase*sin(a+.6)*sin(2.7*z)
   verts.append((rx*(1+rip)*cos(a),ry*(1+rip)*sin(a),z+bias))
   if j:
    h=j*N;u=(i+1)%N
    faces.append((h-N+i,h-N+u,h+u,h+i))
 return mesh(name,verts,faces,m,parent)
group("Arm IK • garment")
cloth=mat('Rice canvas','fae6c3',.71)
seam=mat('Rolled linen','fff1ce',.69)
piping=mat('Vermilion stitch','ab271e',.55)
inner=mat('Ochre fold','c68448',.74)
def profiles(parent,rows,m,f=.0,p=.0):
 return tailor(m.name,[(z,r,r*.94) for z,r in rows],m,parent,f,p)
def create_arm_parts():
 fore=pivot('Forearm')
 profiles(fore,[(-.18,.001),(-.155,.136),(-.08,.21),(0,.228),(.16,.222),(.34,.227),(.64,.261),(.92,.307),(1.22,.339),(1.5,.355),(1.68,.335),(1.73,.01)],skin)
 profiles(fore,[(1.08,.293),(1.078,.377),(1.1,.421),(1.16,.444),(1.24,.44),(1.30,.436),(1.44,.476),(1.51,.474),(1.6,.429)],seam,.6,.048)
 for z,t in [(1.163,.445),(1.269,.443)]:
  profiles(fore,[(z,t),(z+.01,t+.005),(z+.046,t+.005),(z+.051,t)],piping,.6,.048)
 profiles(fore,[(1.39,.348),(1.51,.432),(1.58,.482),(1.68,.484),(1.75,.416),(1.8,.451),(1.96,.54),(2.18,.56),(2.37,.542),(2.51,.528),(2.67,.49),(2.84,.37),(2.96,.15),(2.99,.001)],cloth,1.,.069)
 profiles(fore,[(1.489,.464),(1.517,.472),(1.53,.46)],inner,.5,.048)
 upper=pivot('Upper')
 profiles(upper,[(-.44,.001),(-.38,.24),(-.21,.448),(-.055,.524),(.12,.526),(.36,.51),(.47,.533),(.65,.576),(1.17,.60),(1.68,.579),(2.28,.602),(2.82,.56),(3.03,.47),(3.2,.30),(3.33,.001)],cloth,.96,.05)
 for n,ob in [('upper',upper),('forearm',fore)]:prop(n,ob.children_recursive,ob)
 return fore,upper
fore,upper=create_arm_parts()
def armature_demo(g,side):
 # Blender preview uses the same two links, plus a pole to keep the elbow outward.
 b.context.view_layer.update()
 anchor=V((.49,0,.28))
 wrist=g.matrix_world@anchor
 origin=V((side*4.5,-4.6,2.55))
 delta=wrist-origin
 if delta.length>5.37:origin+=delta.normalized()*(delta.length-5.37)
 tip=origin+V((0,0,-3.0))
 end=tip+V((0,.35,-sqrt(2.51**2-.35**2)))
 target=pivot("Wrist target",anchor,par=g)
 pole=pivot("Elbow guide",origin+V((side*4,1,-2)))
 data=b.data.armatures.new("Two link IK")
 arm=obj("Arm.L" if side<0 else "Arm.R",data);arm.show_in_front=True;data.display_type='STICK'
 b.ops.object.select_all(action='DESELECT')
 arm.select_set(True);b.context.view_layer.objects.active=arm
 b.ops.object.mode_set(mode='EDIT')
 for n,a,c in [('Shoulder',origin,tip),('Elbow',tip,end)]:
  j=data.edit_bones.new(n);j.head=a;j.tail=c
  if n=='Elbow':j.parent=data.edit_bones['Shoulder'];j.use_connect=True
 b.ops.object.mode_set(mode='OBJECT')
 for name,src,joint,vector in [('Shoulder',upper,origin,tip-origin),('Elbow',fore,end,tip-end)]:
  o,_=combine(name+' sleeve',src.children_recursive,Matrix.Identity(4))
  o.location=joint;o.rotation_euler=vector.to_track_quat('Z','Y').to_euler()
  b.context.view_layer.update()
  world=o.matrix_world.copy()
  o.parent=arm;o.parent_type='BONE';o.parent_bone=name
  o.matrix_world=world
 con=arm.pose.bones['Elbow'].constraints.new('IK')
 con.chain_count=2;con.target=target;con.pole_target=pole;con.use_stretch=False
 con.pole_angle=-side*pi/2
for src in [fore,upper]:
 for child in src.children_recursive:child.hide_render=True;child.hide_viewport=True

