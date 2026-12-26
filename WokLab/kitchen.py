# All coordinates are local to the portion. +Z is the cut face.
group('08 • Tasting board')
def glaze(name,color,rough=.31):
 m=mat(name,color,rough)
 bs=m.node_tree.nodes.get('Principled BSDF')
 bs.inputs['Coat Weight'].default_value=.21
 bs.inputs['Coat Roughness'].default_value=.19
 return m
def part(name,loc):
 return pivot(name,loc)
def bake(key,par):
 b.context.view_layer.update()
 prop(key,par.children_recursive,par)
def sweep(name,par,fn,n,m,materials,shade):
 verts=[fn(i/n,T*j/m) for i in range(n+1) for j in range(m)]
 faces=[];colors=[]
 for i in range(n):
  for j in range(m):
   h=i*m+j;l=i*m+(j+1)%m
   faces.append((h,l,l+m,h+m))
   colors.append(shade((i+.5)/n,T*(j+.5)/m))
 ob=mesh(name,verts,faces,materials[0],par)
 for material in materials[1:]:ob.data.materials.append(material)
 for f,i in zip(ob.data.polygons,colors):f.material_index=i
 return ob
def speck(par,loc,sz,m,a):
 ob=lathe('Cut',[(cos(i*pi/6),sin(i*pi/6)) for i in range(-3,4)],m,par,9)
 ob.location=loc;ob.scale=sz;ob.rotation_euler.z=a
 return ob
# Curved rice kernel, one narrow crease and plump ends.
rice_par=part('Jasmine',(0,4,1))
def grain(t,a):
 q=(t-.5)*pi
 rad=.026*cos(q)**.72*(1+.058*sin(2*q))
 return (rad*cos(a)+.006*sin(q)**2,rad*.84*sin(a)*(1-.17*max(0,sin(a))**12),.068*sin(q))
sweep('Cooked grain',rice_par,grain,8,9,[glaze('Jasmine white','fff4cb')],lambda t,a:0)
bake('jasmine',rice_par)
# Cured Chinese sausage, a bias cut with translucent fat and a dark lacquered rim.
par=part('Lap cheong',(1,4,1))
casing=glaze('Caramel casing','8f2316',.24)
lean=glaze('Wine cured pork','df4822',.28)
fleck=glaze('Rendered fat','ffcd87',.27)
salami=glaze('Dark flecks','a32a17')
ob=lathe('Bias cut',[(0,-.038),(.124,-.038),(.142,-.032),(.146,.021),(.138,.036),(.121,.039),(0,.041)],casing,par,30)
ob.scale.x=1.26
ob.data.materials.append(lean)
for f in ob.data.polygons:
 if f.index//30 in [0,4,5]:f.material_index=1
for j in range(19):
 a=j*2.4;d=.111*sqrt((j+.2)/19)
 speck(par,(1.26*d*cos(a),d*sin(a),.041),(.012+.012*abs(sin(2*a)),.009+.007*abs(cos(a)),.005),fleck if j%3 else salami,a)
bake('sausage',par)
# Glossy folded beef ribbon with lengthwise fibres and seared edges.
par=part('Velvet beef',(2,4,1))
def beef_shape(t,a):
 w=.34+.66*sin(pi*t)**.53
 return ((t-.5)*.51,cos(a)*.091*w+.045*sin(5*t),sin(a)*.042*w+.038*sin(7*t)+.012*sin(4*a+4*t)+.035*cos(a)*sin(t*5))
sweep('Sliced steak',par,beef_shape,22,24,[glaze('Wok beef','ac4623'),glaze('Glazed fibre','cd6834'),glaze('Seared edge','652215')],lambda t,a:2 if abs(sin(a))<.23 or t<.07 else int(sin(9*a+3*t)>.6))
bake('beef',par)
# Open leaf with a ruffled rim, two spines and young pale stem.
par=part('Baby pak choi',(3,4,1))
stem=glaze('Crisp heart','bfdf48')
vein=glaze('Veins','8eca2d')
leaf=glaze('Jade','299521')
edge=glaze('Edges','54b920')
tube('Pale stem',[(-.29,0,0),(-.18,0,-.025),(-.02,0,.01),(.21,0,.066)],.063,stem,par,[.7,1.1,.78,.18])
def blade(t,a):
 x=t*.47-.14
 y=cos(a)*(.03+.155*sin(pi*t)**.65)*(.95+.09*cos(22*t))
 return (x,y,.045*t+.055*sin(t*4)+.042*sin(a)*sin(pi*t)+abs(y)*(.32+.13*cos(18*t+cos(a))))
sweep('Ruffled blade',par,blade,28,20,[leaf,edge],lambda t,a:int(abs(cos(a))>.87))
tube('Midrib',[(-.13,0,.034),(.075,0,.12),(.28,0,.086)],.017,vein,par,[1,.67,.13])
for sign in [-1,1]:
 for j in range(3):
  x=j*.062-.04
  tube('Vein',[(x,0,.095+j*.012),(x+.056,.07*sign,.122),(x+.09,.13*sign,.118)],.006,vein,par,[1,.67,.09])
bake('greens',par)
par=part('Scallion curl',(4,4,1))
ob=lathe('Cut hollow stem',[(.035,-.033),(.054,-.033),(.057,.026),(.052,.032),(.036,.032),(.035,-.033)],leaf,par,16)
ob.data.materials.append(stem)
for f in ob.data.polygons:
 if f.index//16 in [0,3]:f.material_index=1
for v in ob.data.vertices:v.co.z+=v.co.x*.37
bake('onion',par)
par=part('Bean sprout',(5,4,1))
tube('Bent root',[(-.295,-.024,.009),(-.25,.014,-.016),(-.182,.035,.007),(.048,.012,.038),(.174,.097,.074),(.205,.106,.063)],.021,glaze('Ivory','fff3c6'),par,[.06,.49,.86,1,1.17,.68])
for j in [-1,1]:speck(par,(.221,.098+j*.018,.064+j*.006),(.052,.021,.028),glaze('Mung','faba18'),-.36+j*.25)
bake('sprouts',par)
# Fine torn egg curds with browned edges.
for j in range(5):
 par=part('Golden curd '+str(j),(j,5,1))
 def fold(t,a):
  d=.118*sin(pi*t)**.57*(1+.18*cos(3*a+j)+.09*sin(7*a-j))
  x=d*cos(a)*1.29;y=d*sin(a)
  return (x,y,(t-.5)*.105+.036*sin(31*x+j)+.018*sin(58*y-j)+.023*cos(36*(x+y)))
 sweep('Cushion fold',par,fold,12,28,[egg,pale,glaze('Toasted rim','ec8e14')],lambda t,a:2 if t>.35 and t<.56 and cos(3*a+j)>.38 else int(sin(4*a+t*5+j)>.48))
 bake('curd'+str(j),par)
par=part('Noodle nest',(6,5,1))
for j in range(19):
 points=[]
 for k in range(26):
  a=k*T/26+j*1.047
  d=.31-.005*j+.062*cos(3*a+j)+.012*sin(5*a-j)
  points.append((.104*sin(j)+d*cos(a),.098*cos(j)+d*sin(a),.036+j*.012+.046*sin(a*2+j)+.014*sin(5*a+j)))
 ob=tube('Alkaline strand',points,.029,pale if j%3 else egg,par,closed=True)
 ob.data.bevel_resolution=1;ob.data.resolution_u=2
bake('nest',par)
