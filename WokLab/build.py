import bpy as b, math,random,sys
from math import sin,cos,pi,sqrt,exp
from mathutils import Vector as V,Euler,Matrix
from pathlib import Path
root=Path(__file__).parent
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
p=b.context.preferences.addons['cycles'].preferences
p.compute_device_type='OPTIX';p.refresh_devices()
for d in p.devices:d.use=d.type=='OPTIX'
s.cycles.device='GPU';s.cycles.samples=32;s.cycles.use_denoising=True
s.render.resolution_x=1600;s.render.resolution_y=1000;s.render.resolution_percentage=100
b.context.preferences.filepaths.save_version=0
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.world=b.data.worlds.new('Midnight');s.world.color=(.14,.17,.23)
R=random.Random(27);r=R.uniform;T=2*pi
def mat(name,h,rough=.34,metal=0,glow=0):
 m=b.data.materials.new(name);m.use_nodes=True
 c=tuple((i/255)**2.2 for i in bytes.fromhex(h))+(1,)
 m.diffuse_color=c
 n=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',c),('Roughness',rough),('Metallic',metal),('Emission Color',c),('Emission Strength',glow)]:n.inputs[k].default_value=v
 return m
iron=mat('Seasoned steel','303848',.29,.71);silver=mat('Steel','a9b6c4',.25,.87)
black=mat('Black enamel','151624',.34,.3);wood=mat('Walnut','82371e');brass=mat('Brass','e99038',.31,.72)
blue=mat('Induction','43fcff',.28,0,4);red=mat('Trim','bc2c1a');cream=mat('Canvas','fff2cd',.65);skin=mat('Honey skin','ffab72',.47);nail=mat('Nail','ffd19f')
exec(root.joinpath('prawn.py').read_text(encoding='utf8'))
def group(n):
 global C
 C=b.data.collections.new(n);s.collection.children.link(C);return C
def obj(name,data,parent=None):
 o=b.data.objects.new(name,data);C.objects.link(o);o.parent=parent;return o
def pivot(n,location=(0,0,0),rot=(0,0,0),par=None):
 o=obj(n,None,par);o.location=location;o.rotation_euler=rot;o.empty_display_size=.18;return o
def mesh(name,verts,faces,m,par=None):
 data=b.data.meshes.new(name);data.from_pydata(verts,[],faces);data.materials.append(m);data.update()
 for f in data.polygons:f.use_smooth=True
 return obj(name,data,par)
def lathe(n,prof,m,par=None,seg=96):
 vs=[(a*cos(i*T/seg),a*sin(i*T/seg),z) for a,z in prof for i in range(seg)]
 fs=[(j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i) for j in range(len(prof)-1) for i in range(seg)]
 return mesh(n,vs,fs,m,par)
def ring(radius,z,t,m,par=None):
 return lathe('Ring',[(radius+t*cos(i*T/12),z+t*sin(i*T/12)) for i in range(13)],m,par)
def tube(n,points,t,m,par=None,radii=None,closed=False):
 data=b.data.curves.new(n,'CURVE');data.dimensions='3D';data.bevel_depth=t;data.bevel_resolution=3;data.resolution_u=5;data.use_fill_caps=True
 a=data.splines.new('BEZIER');a.bezier_points.add(len(points)-1);a.use_cyclic_u=closed
 for i,(point,v) in enumerate(zip(a.bezier_points,points)):
  point.co=v;point.handle_left_type='AUTO';point.handle_right_type='AUTO';point.radius=radii[i] if radii else 1
 o=obj(n,data,par);data.materials.append(m);return o
def ell(n,v,scale,m,par=None,rot=(0,0,0)):
 o=lathe(n,[(cos(i*pi/18),sin(i*pi/18)) for i in range(-9,10)],m,par,28);o.location=v;o.scale=scale;o.rotation_euler=rot;return o
def rod(a,c,t,m,par):
 return tube('Shaft',[a,c],t,m,par)
def axis(par,y,z):return pivot('Axis',(0,y,z),(0,pi/2,0),par)
group('01 • Iron')
w=pivot('WOK')
lathe('Spun carbon steel',[(2.38*i/40,1.31*(i/40)**2.25-.065) for i in range(41)]+[(2.34*i/40,1.27*(i/40)**2.25) for i in range(40,-1,-1)],iron,w)
ring(2.36,1.26,.045,silver,w)
for i in range(3):ring(2.3-i*.09,1.27*((2.3-i*.09)/2.34)**2.25,.003,iron,w)
tube('Helper loop',[(1.68,1.57,1.16),(1.99,1.82,1.38),(1.68,2.12,1.46),(1.28,2.31,1.38),(1.12,1.98,1.16)],.087,iron,w)
for a in [3.01,3.24,.78,1.05]:ell('Rivet',(2.21*cos(a),2.21*sin(a),1.12),(.087,.087,.087),silver,w)
group('02 • Left grip')
left=pivot('Lift',(-2.04,0,1.07),(0,-.22,pi+.20),w)
group('03 • Right grip')
right=pivot('Sweep',(.72,-.40,.86),(0,-.47,-.19))
ladle=lathe('Shovel bowl',[(i*.029,.24*(i/20)**2) for i in range(21)]+[(i*.028,.24*(i/20)**2+.028) for i in range(20,-1,-1)],silver,right)
ladle.scale=(1,.88,1);ladle.rotation_euler=(.42,-.22,0)
rod((.47,0,.29),(2.0,0,.29),.065,silver,right)
def hand(par,start,side):
 # local x follows the utensil; four curled digits and an opposing thumb
 g=pivot('Grip',(start,0,.29 if side==1 else 0),par=par)
 if side<0:rod((-start+.2,0,0),(-.45,0,0),.145,iron,g)
 ax=axis(g,0,0)
 lathe('Turned handle',[(0,-.78),(.14,-.78),(.157,-.74),(.144,-.48),(.162,.43),(.185,.64),(.13,.72),(0,.72)],wood,ax)
 for x in [-.74,-.64,.52,.61]:ring(.163,x,.021,brass,ax)
 ell('Palm',(.035,.025,.184),(.505,.338,.28),skin,g)
 for j in range(4):
  x=-.31+j*.21;f=1-.055*abs(1-j)
  pts=[(x,.10*side,.26),(x,-.16*side,.28),(x-.016,-.257*side,.11),(x-.025,-.21*side,-.11),(x-.036,-.06*side,-.178)]
  tube('Finger '+str(j+1),pts,.118*f,skin,g,[1.18,1.04,.99,.93,.81])
  ell('Finger tip',pts[-1],(.092,.097,.088),skin,g)
 pts=[(.31,.14*side,.24),(.12,.29*side,.345),(-.18,.21*side,.416),(-.37,.005*side,.389)]
 tube('Thumb',pts,.135,skin,g,[1.34,1.27,1,.86])
 ell('Thumb tip',pts[-1],(.12,.119,.117),skin,g)
 ell('Thumbnail',(-.361,.005*side,.493),(.079,.061,.018),nail,g,(0,.08,.48*side))
 tube('Wrist',[(.22,0,.25),(.53,.02,.29),(.97,.06,.33)],.259,skin,g,[1.08,.94,1.08])
 cuff=axis(g,.05,.31)
 lathe('Folded cuff',[(.24,.74),(.39,.74),(.43,.79),(.46,1.08),(.43,1.16),(.26,1.16)],cream,cuff)
 for x in [.82,.87]:ring(.434,x,.015,red,cuff)
 lathe('Work jacket',[(.37,1.1),(.44,1.18),(.49,1.3),(.45,1.4),(.54,1.65),(.555,2.6),(.46,2.66),(0,2.67)],cream,cuff)
 if side<0:
  lathe('Thermal sensor',[(.263,.48),(.29,.51),(.29,.69),(.26,.73)],black,cuff)
  ring(.291,.64,.014,blue,cuff)
  ell('Thermometer',(.58,.05,.61),(.157,.171,.048),brass,g)
  ell('Display',(.58,.05,.64),(.125,.135,.026),black,g)
  for j in range(3):ell('LED',(.54+.04*j,.05,.667),(.009,.052,.007),blue,g)
group('04 • Hands')
hand(left,1.04,-1);hand(right,2.47,1)
group('05 • Hob')
lathe('Induction',[(0,-.95),(2.11,-.95),(2.16,-.84),(2.13,-.66),(1.93,-.58),(1.82,-.28),(1.75,.13),(1.58,.29),(1.43,.25),(1.22,-.22),(0,-.22)],black)
for radius,z,m in [(2.14,-.76,brass),(1.87,-.41,blue),(1.75,.09,blue),(1.66,.2,brass)]:ring(radius,z,.025,m)
counter=mat('Teal tile','183342',.49)
lathe('Counter',[(22,-1.01),(22,-.96),(0,-.96)],counter)
for i in range(-6,7):
 for direction in [-1,1]:rod((i*2.9-10,direction*10,-.967),(i*2.9+10,-direction*10,-.967),.011,black,None)

group('06 • Garnishes')
egg=mat('Egg','ffbd19',.3);pale=mat('Silky egg','ffdf63');o=mat('Glaze','ff6a27',.24);pink=mat('Shrimp','ffac76',.27)
green=mat('Chive','47a626');jade=mat('Choy','83d531');rust=mat('Lap cheong','ad2613',.28);fat=mat('Diced fat','ffbd79')
def floor(x,y):return 1.27*((x*x+y*y)**.5/2.34)**2.25
def h(x,y):return .79+.30*exp(-((x+.43)**2+(y-.25)**2)*.9)-.031*(x*x+y*y)+.03*sin(5*x+y)*cos(y*7)
def spot(rad=1.65):
 a=r(0,T);d=sqrt(r(0,1))*rad;return d*cos(a),d*sin(a)
for i in range(41):
 x,y=spot()
 if (x-.8)**2+(y+.38)**2<.42:continue
 a=r(0,T)
 g=pivot('Curd',(x,y,h(x,y)),(r(-.35,.35),r(-.3,.3),a),w)
 for j in range(4):
  ell('Egg fold',(r(-.109,.109),r(-.066,.066),r(-.02,.052)),(r(.075,.145),.067,.062),R.choice([egg,egg,pale]),g,(r(-1,1),r(-1,1),j))
for i,(x,y) in enumerate([(-1.26,.44),(-.66,-.59),(.02,.65),(.93,.71),(-.47,1.25),(-.09,-1.23)]):
 g=pivot('Prawn',(x,y,h(x,y)+.115),(r(-.22,.22),r(-.45,.45),r(-pi,pi)),w)
 prawn(g)
for i in range(18):
 x,y=spot()
 g=pivot('Sausage',(x,y,h(x,y)+.033),(r(-.6,.6),r(-.6,.6),r(-pi,pi)),w)
 lathe('Slice',[(0,-.05),(.13,-.05),(.14,0),(.12,.05),(0,.05)],rust,g,20)
 for j in range(5):ell('Fat',(*spot(.102),.05),(.021,.013,.008),fat,g)
for i in range(83):
 x,y=spot(1.64)
 a=r(0,T);g=pivot('Scallion',(x,y,h(x,y)+r(.016,.11)),(r(-1.1,1.1),r(-1,1),a),w)
 lathe('Green',[(.038,-.05),(.049,-.05),(.049,.05),(.038,.05),(.038,-.05)],green if i%2 else jade,g,12)
for i in range(8):
 a=i*T/8+r(-.33,.33)
 g=pivot('Bok choy',(1.32*cos(a),1.32*sin(a),.76),(0,-.12,a+r(-1.3,1.3)),w)
 tube('Stem',[(-.22,0,0),(.06,0,.01),(.26,0,.06)],.066,jade,g,[.44,1.2,.6])
 for j in [-1,1]:ell('Leaf',(.24,j*.082,.06),(.23,.116,.062),green,g,(j*.42,-.19,.33*j))
rice=group('07 • Rice')
# Shared mesh buffers per colour, not a physics body per grain.
for m in [mat('Pearl','fff4bb'),mat('Toasted','efac43'),mat('Golden','ffda72'),mat('Light','ffed9a')]:
 vs=[];fs=[]
 for j in range(840):
  x,y=spot(1.71);z=max(floor(x,y)+.09,h(x,y)-r(.0,.19))
  if j<11:x,y=spot(2.07);z=floor(x,y)+.07
  base=len(vs)
  rot=Euler((r(-.5,.5),r(-.87,.87),r(0,T))).to_matrix()
  length=r(.06,.093)
  for k in range(7):
   a=pi*k/6-pi/2
   for l in range(7):
    u=l*T/7
    vs.append(V((x,y,z))+rot@V((length*sin(a),.036*cos(a)*cos(u),.033*cos(a)*sin(u)+.009*sin(a)**2)))
  for k in range(6):
   for l in range(7):
    q=base+7*k
    fs.append((q+l,q+(l+1)%7,q+7+(l+1)%7,q+7+l))
 mesh(m.name,vs,fs,m,w)
noodles=group('08 • Noodles')
sauces=[mat('Soy noodles','d57422',.22),mat('Wheat','f5a32a',.25),mat('Crisp','b15213',.24)]
for j in range(68):
 a=r(0,T);d=r(.13,1.49);z=r(-.24,.016);freq=r(2,4)
 pts=[]
 for i in range(21):
  u=i*.24;t=a+u;dist=d+.23*sin(freq*u+a)+.08*cos(5*t)
  x=dist*cos(t);y=dist*sin(t);pts.append((x,y,max(floor(x,y)+.084,h(x,y)+z+.042*sin(7*u+a))))
 tube('Egg noodle',pts,.037,R.choice(sauces),w)
group('09 • Studio')
def aim(o,point):o.rotation_euler=(V(point)-o.location).to_track_quat('-Z','Y').to_euler()
def light(pos,energy,col,size):
 d=b.data.lights.new('Softbox','AREA');d.energy=energy;d.color=col;d.shape='DISK';d.size=size
 l=obj('Softbox',d);l.location=pos;aim(l,(0,0,.5))
light((-4,-4,7),810,(1,.79,.54),5)
light((1,4,5),950,(1,.52,.22),3)
light((4,2,4),590,(.3,.76,1),3)
light((0,-5,3),165,(.87,.88,1),4)
cam=obj('Counter view',b.data.cameras.new('Lens'));cam.location=(0,-11,9.3);aim(cam,(0,0,.83));cam.data.lens=55;s.camera=cam
def variant(v):
 rice.hide_render=rice.hide_viewport=v;noodles.hide_render=noodles.hide_viewport=not v
def render(name):
 s.render.filepath=str(root/(name+'.png'));b.ops.render.render(write_still=True)
variant(False)
b.ops.wm.save_as_mainfile(filepath=str(root/'WokLab.blend'))
render('Rice')
variant(True)
b.ops.wm.save_as_mainfile(filepath=str(root/'WokLab-Noodles.blend'))
render('Noodles')


# A separate, editable key pose. Bundled strands stay on the spoon, tails drape back into the wok.
group('10 • Lift study')
right.location=(.26,-.21,1.89)
right.rotation_euler=(0,-.19,-.12)
ladle.rotation_euler=(.10,-.11,0)
for i in range(27):
 x=r(-.29,.26);y=r(-.20,.17);A=r(.36,.68);d=r(.04,.18);l=r(0,T)
 pts=[]
 for j in range(29):
  t=-1+j/14
  drape=abs(t)
  px=.2+x+.14*sin(t*4+l)+t*.25
  py=-.21+y+t*A+.043*cos(9*t+l)
  pz=2.25+.13*cos(l)+.068*sin(8*t+l)-1.42*drape**2.55
  pts.append((px,py,pz))
 tube('Lifted strand',pts,.034,R.choice(sauces))
for i in range(10):
 x=r(-.07,.45);y=r(-.4,-.1)
 ell('Chive',(x,y,r(2.29,2.4)),(.063,.035,.036),green,None,(0,r(-1,1),r(0,6)))
b.ops.wm.save_as_mainfile(filepath=str(root/'WokLab-Lift.blend'))
render('Lift')

