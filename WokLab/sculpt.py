# Build in palm space, with relaxed fingers. Bind by projected arc length.
from mathutils.geometry import intersect_point_line
def anatomy(label,side):
 def pt(x,y,z):return V((x,y*side,z))
 solids=[]
 def pad(p,r):
  solids.append(ell('Pad',p,r,skin))
 # Rounded transverse arch, metacarpal pads and tapered carpal tunnel.
 # A single arched dorsal shell, narrowing towards the carpus.
 sections=[(-.394,.014,.035,.274,-.043),(-.354,.124,.092,.296,-.034),(-.28,.192,.116,.299,-.024),(-.13,.211,.125,.299,-.015),(.025,.209,.139,.294,.002),(.175,.201,.142,.285,.026),(.326,.179,.126,.288,.023),(.455,.188,.153,.279,.006),(.54,.19,.16,.28,0),(.62,.11,.09,.28,0),(.65,.01,.01,.28,0)]
 vs=[];fs=[]
 for i,(x,w,h,z,y) in enumerate(sections):
  for k in range(32):
   t=k*T/32
   vs.append(pt(x,y+w*cos(t),z+h*sin(t)-.012*cos(t)))
   if i:
    u=i*32+k;v=i*32+(k+1)%32
    face=(u-32,v-32,v,u)
    fs.append(face if side>0 else face[::-1])
 fs.extend([tuple(reversed(range(32))),tuple(range(len(vs)-32,len(vs)))])
 shell=mesh('Metacarpal vault',vs,fs,skin)
 solids.append(shell)
 pad(pt(.095,.132,.224),(.217,.118,.101))
 pad(pt(-.214,.082,.237),(.146,.102,.083))
 chains=[]
 for j,x in enumerate([-.297,-.093,.101,.276]):
  scale=[.968,1.04,.956,.796][j]
  root=pt(x,[-.09,-.101,-.079,-.042][j],.288+[.006,.019,.004,-.015][j])
  points=[root]
  for k,(length,ang) in enumerate(zip([.26,.213,.167],[.145,.56,1.04])):
   d=length*scale
   points.append(points[-1]+pt((j-1.48)*.008,-d*cos(ang),-d*sin(ang)))
  chains.append(points)
  pad(root,(.105-j*.005,.114,.104-j*.004))
  pad(root.lerp(pt(.35,.016,.286),.36),(.132,.109,.105))
  pad(root+pt(.001,-.038,.04),(.082,.089,.066))
  ridge=root.lerp(pt(.32,.042,.298),.33)
  pad(ridge+pt(0,.042,.084),(.131,.053,.048))
 # Opposition begins at the saddle joint, with a distinct folded tip.
 chains.append([pt(.195,.102,.283),pt(-.012,.217,.24),pt(-.189,.263,.152),pt(-.379,.247,.051)])
 for j,pts in enumerate(chains):
  r=[.089,.093,.086,.074,.104][j]
  a,b1,c,d=pts
  path=[a,a.lerp(b1,.42),a.lerp(b1,.85),b1,b1.lerp(c,.24),b1.lerp(c,.66),c,c.lerp(d,.35),c.lerp(d,.76),d]
  solids.append(tube("Digit",path,r,skin,None,[1.17,1,.949,1.03,.962,.929,.948,.84,.85,.744]))
  pad(d,(r*.756,r*.744,r*.768))
  if j==4:
   pad(a.lerp(b1,.44),(.152,.119,.124))
   pad(b1,(.104,.102,.102))
 b.context.view_layer.update()
 ob,_=combine(label+'Hand',solids,Matrix.Identity(4))
 for o in solids:b.data.objects.remove(o,do_unlink=True)
 b.ops.object.select_all(action='DESELECT')
 ob.select_set(True);b.context.view_layer.objects.active=ob
 ob.data.remesh_voxel_size=.0076
 b.ops.object.voxel_remesh()
 for kind in ['SMOOTH','DECIMATE']:
  mod=ob.modifiers.new(kind,kind)
  if kind=='SMOOTH':mod.factor=.65;mod.iterations=12
  else:mod.ratio=.19
  b.ops.object.modifier_apply(modifier=mod.name)
 for f in ob.data.polygons:f.use_smooth=True
 # Light crease at interphalangeal joints and a rounded distal pad.
 for v in ob.data.vertices:
  for pts in chains:
   for k in (1,2):
    axis=(pts[k+1]-pts[k-1]).normalized()
    rel=v.co-pts[k]
    along=rel.dot(axis)
    if abs(along)<.026 and rel.length<.119:
     v.co-=(rel-axis*along)*(.029*exp(-(along/.01)**2))
 ob.data.update()
 return ob,chains
def bind_digits(ob,chains,vg):
 segments=[(j,k,a,d-a,(d-a).length_squared) for j,chain in enumerate(chains) for k,(a,d) in enumerate(zip(chain,chain[1:]))]
 def bone(j,k):return ['Index','Middle','Ring','Little','Thumb'][j]+str(k+1)
 for vert in ob.data.vertices:
  v=vert.co
  best=1e6
  for j,k,a,axis,l2 in segments:
   t=max(0.,min(1.,(v-a).dot(axis)/l2))
   dist=(v-a-axis*t).length_squared
   if dist<best:best=dist;idx=j;u=k+t
  if idx==4 and u<1.1:
   u*=max(0,min(1,(v.y*chains[4][1].y/.238-.09)/.135))
  if u<.01 or best>.017:
   w=max(0,min(1,(v.x-.26)/.258))
   weights=[('Palm',1-w),('Wrist',w)]
  else:
   k=min(2,int(u+.5))
   w=max(0,min(1,(u-k+.39)/.78)) if k else min(1,u/.65)
   w=w*w*(3-2*w)
   weights=[('Palm' if k==0 else bone(idx,k-1),1-w),(bone(idx,k),w)]
  for name,w in weights:
   if w>0:vg[name].add([vert.index],w,'REPLACE')


 # Diffuse the bind over adjacent vertices, preserving the four-bone export limit.
 adj=[[] for _ in ob.data.vertices]
 for e in ob.data.edges:
  a,d=e.vertices
  adj[a].append(d);adj[d].append(a)
 ws=[{q.group:q.weight for q in v.groups} for v in ob.data.vertices]
 for cycle in range(4):
  out=[]
  for i,nb in enumerate(adj):
   mix={n:w*.48 for n,w in ws[i].items()}
   for x in nb:
    for n,w in ws[x].items():mix[n]=mix.get(n,0)+.52*w/len(nb)
   out.append(dict(sorted(mix.items(),key=lambda p:-p[1])[:4]))
  ws=out
 for group in ob.vertex_groups:group.remove(list(range(len(ws))))
 for i,bag in enumerate(ws):
  total=sum(bag.values())
  assert total>.999-0.05
  for n,w in bag.items():ob.vertex_groups[n].add([i],w/total,'REPLACE')
def manicure(ob,chains,side):
 # Dorsal nail plates follow the distal joint.
 nails=[]
 for j,chain in enumerate(chains):
  axis=(chain[3]-chain[2]).normalized()
  normal=axis.cross(V((side,0,0))).normalized() if j!=4 else V((-.24,side,.43)).normalized()
  normal=(normal-axis*axis.dot(normal)).normalized()
  center=chain[2].lerp(chain[3],.75)+normal*([.071,.075,.069,.061,.079][j])
  tip=ell('Nail',center,(.049 if j!=3 else .039,.054,.009),nail)
  tip.rotation_euler=Matrix((axis.cross(normal).normalized(),axis,normal)).transposed().to_euler()
  tip.vertex_groups.new(name=['Index','Middle','Ring','Little','Thumb'][j]+'3').add(list(range(len(tip.data.vertices))),1.,'REPLACE')
  nails.append(tip)
 b.ops.object.select_all(action='DESELECT')
 for item in [ob]+nails:item.select_set(True)
 b.context.view_layer.objects.active=ob
 b.ops.object.join()

