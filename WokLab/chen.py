"""Blender 5.x, run with --background --factory-startup --python-exit-code 1 -P chen.py.
Part pivots use the same local axes as the game's analytic arm rig."""
import bpy as b, math, json
from math import pi, sin, cos
from mathutils import Vector
from pathlib import Path
print(b.app.version)
b.ops.wm.read_factory_settings(use_empty=True)
out=Path(__file__).resolve().parents[1]/'wok3d'/'chen.glb'
mats={}
parts={}
def mat(c):
    if c in mats:return mats[c]
    m=b.data.materials.new('silk_'+c)
    clr=[int(c[i:i+2],16)/255 for i in [0,2,4]]
    m.diffuse_color=(*[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in clr],1)
    m.roughness=.46
    if c==gold:m.metallic=.48
    m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value=m.diffuse_color
    node.inputs['Metallic'].default_value=m.metallic
    node.inputs['Roughness'].default_value=.58
    mats[c]=m
    return m
def xyz(v):return (v[0],-v[2],v[1])
def add(o,c):
    o.data.materials.append(mat(c))
    for p in o.data.polygons:p.use_smooth=True
    parts.setdefault(part,[]).append(o)
    return o
def ball(p,s,c,tilt=0,n=20):
    b.ops.mesh.primitive_uv_sphere_add(segments=n,ring_count=n//2,location=xyz(p))
    o=b.context.object
    o.scale=(s[0],s[2],s[1]);o.rotation_euler[1]=-tilt
    return add(o,c)
def bands(rows,c,n=32):
    verts=[];faces=[]
    for y,xr,zr,z in rows:
        for i in range(n):
            a=i*2*pi/n
            verts.append(xyz((xr*sin(a),y,z+zr*cos(a))))
    for j in range(len(rows)-1):
        for i in range(n):
            a=j*n+i;d=j*n+(i+1)%n
            faces.append((a,d,d+n,a+n))
    faces+=[tuple(range(n-1,-1,-1)),tuple(range(len(verts)-n,len(verts)))]
    mesh=b.data.meshes.new('turned');mesh.from_pydata(verts,[],faces);mesh.update()
    ob=b.data.objects.new('turned',mesh);b.context.scene.collection.objects.link(ob);add(ob,c)
    return ob
def line(points,r,c,radii=None):
    curve=b.data.curves.new('piping','CURVE')
    curve.dimensions='3D';curve.resolution_u=4;curve.bevel_depth=r;curve.bevel_resolution=2
    path=curve.splines.new('BEZIER');path.bezier_points.add(len(points)-1)
    for i,(v,p) in enumerate(zip(path.bezier_points,points)):
        v.co=xyz(p);v.handle_left_type='AUTO';v.handle_right_type='AUTO'
        if radii:v.radius=radii[i]
    ob=b.data.objects.new('piping',curve);b.context.scene.collection.objects.link(ob)
    b.context.view_layer.objects.active=ob;ob.select_set(True)
    b.ops.object.convert(target='MESH')
    add(b.context.object,c)
cream='fff0cf'; white='fffbeb';scarlet='b9342c';gold='f4ad43';ink='382434';slate='33405a';jade='126461'
hair='554352';ash='bda8a0';grey='f4dfc1';skin='f4ac75';blush='ef795a'
part='Coat'
bands([(-.53,.58,.39,0),(-.1,.68,.50,.03),(.3,.735,.562,.06),(.58,.72,.55,.03),(.92,.69,.437,0),(1.07,.59,.385,0),(1.16,.28,.25,0)],cream)
bands([(-.46,.68,.47,.03),(.14,.76,.59,.055),(.32,.76,.599,.05),(.36,.741,.58,.05)],jade)
bands([(.28,.768,.606,.05),(.35,.749,.588,.05)],slate)
bands([(.332,.758,.6,.05),(.348,.755,.595,.05)],gold)
bands([(1.08,.38,.31,.01),(1.26,.34,.30,0)],scarlet)
line([(-.43,1.11,.27),(-.18,.94,.43),(.3,.78,.472),(.33,.36,.57)],.029,scarlet)
for j in range(3):
    x=.32-j*.014;y=.45+.14*j;z=.57-.045*j
    line([(x-.115,y,z+.045),(x+.115,y,z-.043)],.017,scarlet)
    ball((x,y,z+.018),(.049,.046,.039),gold,n=12)
for d in [-1,1]:
    line([(d*.43,1.09,.25),(d*.25,1.,.406),(0,.94,.467)],.083,scarlet)
    ball((d*.081,.854,.52),(.068,.143,.055),scarlet,d*.47)
ball((0,.95,.49),(.11,.096,.084),gold)
# Head profile, cheeks and layered silver temples
part='Head'
bands([(-.676,.20,.27,.06),(-.63,.418,.43,.055),(-.55,.60,.54,.04),(-.404,.742,.634,.042),(-.23,.796,.68,.02),(-.04,.77,.693,.015),(.19,.733,.66,.0),(.40,.65,.59,-.03),(.58,.48,.46,-.035),(.69,.19,.28,-.04)],skin,48)
ball((0,.033,-.179),(.804,.73,.629),hair,n=32)
for d in [-1,1]:
    ball((d*.773,-.163,0),(.171,.206,.128),skin,d*-.15)
    ball((d*.83,-.149,.096),(.068,.108,.035),blush)
    ball((d*.714,.096,.175),(.096,.293,.189),hair,d*.09)
    for j in range(4):
        ball((d*(.73-.037*j),.035+j*.083,.22+.05*j),(.074,.136,.149),ash if j%2==0 else grey,d*.42,16)
    ball((d*.464,-.226,.591),(.159,.072,.024),blush,d*-.07)
    for j in [-1,0,1]:
        line([(d*.467+j*.052,-.201,.619),(d*.45+j*.052,-.24,.62)],.008,'ffb382')
    # Swept eyebrows and smile lines
    line([(d*.105,.068,.691),(d*.27,.164,.674),(d*.415,.171,.59),(d*.55,.118,.48)],.067,grey,[.49,1,.93,.14])
    line([(d*.147,.103,.726),(d*.30,.184,.692),(d*.477,.157,.562)],.013,white,[.1,1,.1])
    line([(d*.413,-.10,.625),(d*.46,-.089,.578)],.014,'a9503b',[1,.1])
    line([(d*.071,-.299,.727),(d*.253,-.325,.705),(d*.369,-.298,.626),(d*.465,-.256,.59)],.086,hair,[.83,1,.58,.05])
    line([(d*.08,-.274,.777),(d*.23,-.303,.776),(d*.365,-.293,.665)],.019,ash,[.3,.95,.04])
ball((0,-.197,.709),(.163,.124,.129),'ec8758',n=26)
ball((-.031,-.155,.824),(.051,.019,.011),'ffcf9b')
ball((0,-.496,.567),(.13,.097,.091),hair)
ball((.028,-.536,.599),(.052,.115,.049),ash,.14)
for j in range(-2,3):
    ball((.113*j,.365-.017*abs(j),.558),(.112,.139,.105),hair,.57,14)
# pleated cotton cap and brass medallion
bands([(.272,.768,.688,-.014),(.30,.782,.70,-.014),(.51,.756,.684,-.05),(.56,.699,.65,-.054)],jade)
for y,r in [(.301,.786),(.492,.771)]:
    bands([(y,r,r-.077,-.026),(y+.018,r,r-.077,-.026)],gold)
for j in range(12):
    a=2*pi*j/12
    ball((.554*sin(a),.683+.03*cos(3*a),.466*cos(a)-.067),(.32,.303+.06*sin(a),.306),white if j%3 else cream,.15,18)
ball((0,.782,-.05),(.694,.272,.609),white)
ball((0,.403,.676),(.148,.148,.036),gold)
ball((0,.403,.701),(.114,.114,.021),scarlet)
line([(-.047,.377,.73),(-.006,.468,.73),(.037,.374,.73)],.023,cream)
part='Eyes'
for d in [-1,1]:
    ball((d*.291,0,-.064),(.057,.088,.044),ink)
    ball((d*.286-.01,.037,-.024),(.018,.022,.011),white,0,12)
part='Smile'
line([(-.125,.027,-.03),(0,-.01,.01),(.125,.027,-.03)],.025,ink,[.3,1,.3])
ball((0,-.026,.003),(.067,.026,.021),'b94733')
# Local +Y follows the bone axis. The overlapping cuff hides the hinge.
part='Sleeve'
bands([(-.12,.108,.108,0),(-.05,.19,.19,0),(.04,.234,.234,0),(.20,.228,.228,0),(.29,.207,.206,.008),(.34,.229,.225,.007),(.43,.188,.188,.0),(.49,.2,.2,0),(.56,.184,.184,0)],cream)
bands([(.428,.198,.198,0),(.447,.218,.218,0),(.565,.211,.211,0),(.574,.182,.182,0)],white)
for y in [.46,.515]:bands([(y,.221,.221,0),(y+.022,.219,.219,0)],scarlet)
part='Forearm'
# The imported hand starts around y=.56. Run the jade cuff across the
# wrist joint, then turn the lip inward underneath the skinned hand.
profile=[
    (-.075,.093,skin),(.04,.157,skin),(.14,.161,skin),(.245,.143,skin),
    (.361,.12,skin),(.411,.115,jade),(.414,.129,jade),(.422,.133,jade),
    (.429,.133,gold),(.432,.136,gold),(.444,.135,gold),(.447,.132,jade),
    (.494,.131,jade),(.549,.129,gold),(.552,.132,gold),(.564,.132,gold),
    (.567,.129,jade),(.578,.128,jade),(.588,.123,jade),(.591,.111,jade),
    (.591,.065,jade)]
segments=32
arm=bands([(y,r,r,0) for y,r,_ in profile],skin,segments)
for tone in [jade,gold]:arm.data.materials.append(mat(tone))
for face in arm.data.polygons:
    row=face.index//segments
    if row<len(profile)-1:face.material_index=(skin,jade,gold).index(profile[row][2])
arm.data.polygons[-1].material_index=1
b.context.scene.cursor.location=(0,0,0)
for key,items in parts.items():
    b.ops.object.select_all(action='DESELECT')
    for o in items:o.select_set(True)
    b.context.view_layer.objects.active=items[0]
    if len(items)>1:b.ops.object.join()
    ob=b.context.object;ob.name=key
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    ob.data.validate();ob.data.update()
    ob.data.calc_loop_triangles()
    print(key,len(ob.data.loop_triangles))
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False,export_yup=True)
print(json.dumps(dict(meshes=len(parts),bytes=out.stat().st_size)))
