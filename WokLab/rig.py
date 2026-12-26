from pathlib import Path
# Reuse modelling functions and original geometry, omit offline-only food masses.
exec(Path(__file__).with_name('build.py').read_text(encoding='utf8').split("rice=group(")[0])
out=root.parent/'wok3d'
b.context.view_layer.update()
static=list(b.data.collections['05 • Hob'].objects)
group('Game props')
dish=mat('Celadon','187787',.21,.24)
saucer=pivot('Dish')
lathe('Dish body',[(0,-.19),(1.5,-.19),(1.93,-.025),(2.22,.17),(2.23,.25),(2.14,.265),(1.8,.11),(1.48,.035),(0,.035)],dish,saucer)
ring(2.19,.264,.022,brass,saucer);ring(1.82,.129,.01,cream,saucer)
# Additional toppings
beef=pivot('Beef')
tube('Beef strip',[(-.24,0,0),(-.12,-.025,.02),(.04,.049,.03),(.2,.04,0)],.066,mat('Beef brown','9a4524',.34),beef,[.58,1,1.22,.65])
bean=pivot('Sprout')
tube('Bean shoot',[(-.24,0,0),(-.1,-.03,.02),(.1,.05,.06),(.2,.1,.06)],.024,cream,bean)
ell('Seed',(.22,.1,.06),(.06,.035,.035),egg,bean)
b.context.view_layer.update()
deps=b.context.evaluated_depsgraph_get()
def combine(n,objects,M):
 vs=[];fs=[];inds=[];mats=[];groups=[]
 for ob in objects:
  if ob.type not in ('MESH','CURVE'):continue
  eo=ob.evaluated_get(deps);me=eo.to_mesh()
  start=len(vs);t=M@ob.matrix_world
  vs.extend(t@v.co for v in me.vertices)
  for a in ob.data.materials:
   if a not in mats:mats.append(a)
  for face in me.polygons:
   fs.append(tuple(start+i for i in face.vertices));inds.append(mats.index(ob.data.materials[face.material_index]))
  groups.append((ob.name,start,len(vs)))
  eo.to_mesh_clear()
 ob=mesh(n,vs,fs,mats[0])
 for a in mats[1:]:ob.data.materials.append(a)
 for f,i in zip(ob.data.polygons,inds):f.material_index=i
 return ob,groups
def export(n,*objs):
 b.ops.object.select_all(action='DESELECT')
 for ob in objs:ob.select_set(True)
 b.context.view_layer.objects.active=objs[0]
 b.ops.export_scene.gltf(filepath=str(out/(n+'.glb')),export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_skins=True,export_leaf_bone=False)
def prop(n,objects,base=None):
 ob,_=combine(n,objects,base.matrix_world.inverted() if base else Matrix.Identity(4))
 export(n,ob)
 b.data.objects.remove(ob,do_unlink=True)
for n,nm in zip(['greens','shrimp','beef','sprouts','sausage','egg','onion','dish'],['Bok choy','Prawn','Beef','Sprout','Sausage','Curd','Scallion','Dish']):
 ob=b.data.objects[nm];prop(n,ob.children_recursive,ob)
exec(root.joinpath('kitchen.py').read_text(encoding='utf8'))
prop('hob',static)
exec(root.joinpath("limbs.py").read_text(encoding="utf8"))
exec(root.joinpath('sculpt.py').read_text(encoding='utf8'))
def rig(g,side):
 label='left' if side<0 else 'right'
 parts=[ob for ob in g.children_recursive if ob.name.split('.')[0] not in ['Turned handle','Shaft'] and not (ob.name.startswith('Ring') and ob.parent.location.y==0)]
 # With +X pointing out along the handle, Blender -Y faces the cook on the right.
 skin_ob,relaxed=anatomy(label,-side)
 data=b.data.armatures.new('Five fingers');arm=obj(label+'Rig',data)
 arm.show_in_front=True;data.display_type='STICK'
 b.context.view_layer.objects.active=arm;arm.select_set(True)
 b.ops.object.mode_set(mode='EDIT')
 def joint(n,a,c,parent=None):
  bn=data.edit_bones.new(n);bn.head=a;bn.tail=c;bn.parent=parent
  return bn
 wrist=joint('Wrist',(.88,0,.31),(.39,0,.23))
 palm=joint('Palm',(.39,0,.23),(-.26,0,.22),wrist)
 chains={}
 for j,finger in enumerate(['Index','Middle','Ring','Little','Thumb']):
  pts=relaxed[j]
  parent=palm
  keys=[]
  for k in range(3):
   name=finger+str(k+1);parent=joint(name,pts[k],pts[k+1],parent);keys.append((name,(V(pts[k])+V(pts[k+1]))*.5))
  chains[j]=keys
 b.ops.object.mode_set(mode='OBJECT')
 vg={bn.name:skin_ob.vertex_groups.new(name=bn.name) for bn in data.bones}
 bind_digits(skin_ob,relaxed,vg)
 manicure(skin_ob,relaxed,-side)
 assert all(1<=len(v.groups)<=4 and abs(sum(q.weight for q in v.groups)-1)<.001 for v in skin_ob.data.vertices)
 print("VERIFIED",label,len(skin_ob.data.vertices),len(data.bones),flush=True)
 skin_ob.parent=arm
 mod=skin_ob.modifiers.new('Skin','ARMATURE');mod.object=arm
 export(label,arm,skin_ob)
 arm.parent=g
 armature_demo(g,side)
 return parts
for par,side,name in [(left,-1,'wok'),(right,1,'spoon')]:
 g=next(c for c in par.children if c.name.startswith('Grip'))
 allparts=list(par.children_recursive)
 parts=rig(g,side)
 base=w if side<0 else right
 if side<0:allparts+=list(w.children)
 prop(name,[c for c in allparts if c not in parts],base)
 for ob in parts:
  if ob.type in ['MESH','CURVE']:ob.hide_viewport=True;ob.hide_render=True
b.context.view_layer.update()
b.ops.wm.save_as_mainfile(filepath=str(root/'Rigged.blend'))





