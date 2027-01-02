"""Blender 5.x, run with --background --factory-startup --python-exit-code 1 -P chen.py.
Part pivots use the same local axes as the game's analytic arm rig."""
import bpy as b, math, json, sys
from math import pi, sin, cos
from mathutils import Vector
from pathlib import Path
print(b.app.version)
b.ops.wm.read_factory_settings(use_empty=True)
out=Path(sys.argv[sys.argv.index('--')+1]) if '--' in sys.argv else Path(__file__).resolve().parents[1]/'wok3d'/'chen.glb'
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
# New silhouette. Keep the six named pivots, including two separate face controls.
cream='fff0d5'; white='fff7e9';scarlet='c12b2d';gold='ffb332';ink='321b22';slate='152d38';jade='106054'
hair='35272c';ash='76534b';grey='d5b6aa';skin='ffbe88';blush='fa8161'
part='Coat'
bands([(-.55,.56,.39,0),(-.11,.69,.52,.03),(.28,.761,.568,.06),(.49,.76,.576,.045),(.79,.724,.51,.019),(.99,.69,.43,0),(1.10,.55,.365,0),(1.17,.28,.25,0)],cream,48)
bands([(-.49,.69,.47,.03),(-.45,.704,.482,.03),(.14,.785,.61,.055),(.32,.78,.608,.05),(.36,.772,.595,.05)],jade,48)
for y,w,r,col in [(-.453,.71,.49,gold),(.277,.789,.62,'153e3b'),(.322,.781,.617,'267b67')]:
    bands([(y,w,r,.053),(y+.018,w,r,.053)],col)
bands([(1.08,.38,.31,.01),(1.26,.34,.30,0)],scarlet)
line([(.37,1.10,.32),(-.23,.86,.525),(-.29,.69,.53),(-.29,.36,.59)],.025,'ab2f2a')
for j in range(3):
    x=-.29;y=.45+.145*j;z=.59-.031*j
    line([(x-.117,y,z-.045),(x,y+.004,z+.022),(x+.11,y,z+.06)],.025,'a0511f')
    for k in [-1,0,1]:
        ball((x+.098*k,y+.006,z+.034+.045*k),(.04,.034,.028),gold,n=12)
        ball((x+.098*k-.008,y+.017,z+.056+.045*k),(.019,.01,.009),cream,n=10)
for d in [-1,1]:
    line([(d*.49,1.11,.26),(d*.305,1.016,.413),(.055,.933,.522)],.096,'911d29')
    line([(d*.51,1.14,.25),(d*.29,1.027,.448),(.041,.962,.546)],.073,scarlet,[.2,1,.64])
    line([(.04,.916,.562),(d*.118+.04,.81,.589),(d*.208+.04,.615+d*.046,.645)],.086,scarlet,[.6,1,.02])
    line([(.05,.913,.647),(d*.118+.045,.80,.672),(d*.183+.04,.665+d*.046,.676)],.013,'f1533b',[.05,1,.03])
ball((.052,.934,.559),(.115,.088,.109),'a01c28',.26)
line([(-.05,.899,.603),(.015,.969,.66),(.13,.955,.622)],.029,'e43431',[.1,1,.05])
def crescent(p,s):
    x,y,z=p
    line([(x+s*u,y+s*v,z) for u,v in [(-.22,1.),(-.765,.36),(-.52,-.42),(.32,-.66),(1.,.18)]],s*.365,gold,[.02,.74,1,.72,.01])
crescent((0,.105,.674),.115)
for d in [-1,1]:
    line([(d*.1,.032,.662),(d*.275,.08,.635),(d*.404,.04,.575),(d*.52,.09,.505)],.014,gold,[.1,1,1,.04])
    line([(d*.29,.076,.638),(d*.267,.17,.636),(d*.344,.166,.615),(d*.324,.118,.632)],.014,gold,[.68,1,1,.13])

# The hat is a single continuous fluted surface, swept round a soft crown.
part='Head'
def toque():
    rows=[(.456,.674,.0),(.53,.79,.018),(.607,.887,.051),(.75,.955,.074),(.865,.957,.079),
          (.977,.896,.064),(1.076,.778,.047),(1.134,.589,.032),(1.175,.391,.018),(1.195,.19,.005),(1.201,.001,.0)]
    v=[];f=[];n=144
    for j,(y,r,a) in enumerate(rows):
        for i in range(n):
            t=2*pi*i/n
            q=cos(12*t-2.5*y+.36*sin(3*t))
            w=r+a*(1.-(1.-q)**2*.48)
            h=y+.043*w*sin(t+.62)+a*.31*q
            v.append(xyz((w*sin(t)+.087*(y-.49),h,w*.886*cos(t)-.085)))
            if j:
                k=(j-1)*n+i;l=(j-1)*n+(i+1)%n
                f.append((k,l,l+n,k+n))
    f.append(tuple(range(len(v)-n,len(v))))
    mesh=b.data.meshes.new('flutes');mesh.from_pydata(v,[],f);mesh.update()
    ob=b.data.objects.new('flutes',mesh);b.context.scene.collection.objects.link(ob);add(ob,white)
toque()
face=[(-.679,.16,.30,.066),(-.641,.397,.472,.055),(-.575,.601,.584,.04),(-.469,.758,.656,.035),(-.334,.821,.697,.031),(-.226,.83,.716,.02),(-.108,.785,.702,.025),(.021,.767,.692,.017),(.206,.748,.685,.0),(.4,.676,.615,-.03),(.58,.48,.46,-.035),(.69,.19,.28,-.04)]
bands(face,skin,64)
ball((0,.035,-.174),(.838,.72,.677),hair,n=32)
for d in [-1,1]:
    # Turned locks with a warm reflected edge and a silver streak.
    for j in range(4):
        y=.212-.171*j
        ext=1.028-.052*j
        line([(d*.59,y+.012,.237),(d*.77,y-.097,.112),(d*(ext-.09),y-.12,.051),(d*ext,y+.042,.06)],.137,hair,[.94,1,.63,.019])
        line([(d*.68,y+.04,.233),(d*.822,y-.092,.236),(d*(ext-.081),y-.082,.154),(d*ext,y+.042,.066)],.025,ash,[.1,1,.41,.02])
    ball((d*.795,-.215,.104),(.173,.187,.146),skin,d*-.15)
    ball((d*.844,-.215,.219),(.078,.116,.036),'db694d',-d*.36)
    ball((d*.822,-.243,.246),(.042,.062,.017),'f99566',-d*.32)
    line([(d*.575,.249,.426),(d*.685,.128,.364),(d*.739,-.011,.294),(d*.72,-.191,.311)],.104,hair,[.38,1,.98,.02])
    for j,(color,r) in enumerate([(hair,.127),(grey,.077),(white,.023)]):
        z=.025*j
        line([(d*.538,.21,.478+z),(d*.668,.152,.451+z*2),(d*.79,.081,.396+z*3),(d*.908,.101,.33+z*2),(d*.972,.196,.316)],r,color,[.03,.78,1,.66,.01])
    # dark tapering brows, tiny slashes of reflected sky
    line([(d*.105,.127,.699),(d*.232,.194,.673),(d*.35,.202,.613),(d*.533,.098,.467)],.062,hair,[.32,1,.89,.015])
    line([(d*.136,.165,.719),(d*.26,.235,.674),(d*.411,.202,.571)],.012,ash,[.08,1,.02])
    line([(d*.476,-.102,.59),(d*.525,-.09,.55),(d*.568,-.10,.52)],.012,'d46748',[.06,1,.05])
    # lifted moustache tips
    line([(d*.008,-.218,.792),(d*.124,-.229,.809),(d*.348,-.311,.735),(d*.509,-.30,.625),(d*.535,-.222,.602)],.087,hair,[.5,1,1,.69,.02])
    line([(d*.084,-.215,.887),(d*.186,-.225,.884),(d*.344,-.284,.815),(d*.493,-.293,.69)],.015,ash,[.02,1,.62,.02])
    line([(d*.221,-.282,.862),(d*.35,-.313,.819),(d*.459,-.325,.742)],.009,'624243',[.1,1,.05])
    for j in range(3):
        x=.489+j*.042
        z=.02+.716*math.sqrt(1-(x/.83)**2)
        line([(d*x,-.158,z-.004),(d*(x-.019),-.206,z+.023)],.009,'e37556',[.8,.33])
    ball((d*.456,-.174,.618),(.022,.01,.009),'ffe7b6',n=12)
ball((0,-.164,.746),(.128,.083,.103),'ff9163',n=28)
ball((-.033,-.133,.84),(.033,.015,.008),'ffeed0',n=12)
for d in [-1,1]:
    line([(d*.117,-.553,.64),(d*.043,-.589,.627),(.018,-.722,.548)],.054,hair,[.015,1,.026])
line([(-.021,-.543,.64),(.001,-.61,.672),(.018,-.722,.548)],.032,'513439',[.05,1,.012])
bands([(.252,.755,.684,-.023),(.273,.784,.71,-.018),(.505,.796,.721,-.027),(.555,.763,.705,-.038)],jade,64)
bands([(.507,.807,.74,-.03),(.568,.815,.742,-.04),(.62,.853,.767,-.052)],cream,64)
for y,r in [(.263,.789),(.484,.812)]:
    bands([(y,r,r-.07,-.021),(y+.025,r,r-.07,-.021)],gold,64)
ball((0,.38,.708),(.164,.164,.044),ink,n=32)
ball((0,.38,.729),(.153,.153,.043),gold,n=32)
ball((0,.38,.754),(.123,.123,.032),'b92125',n=32)
crescent((0,.38,.79),.077)
for d in [-1,1]:
    ball((d*.357,.38,.629),(.052,.055,.048),gold)
    ball((d*.35-.01,.396,.669),(.021,.018,.012),cream,n=12)
# Separate controls so blinks do not squash the brows or the cheeks.
part='Eyes'
for d in [-1,1]:
    # Eye roots are at y=-.058, z=.731, following cheek curvature in X.
    def lens(c,x,y,z,w,h,thick):
        if x<.28: x,z=x+.027,z-.012
        ob=ball((d*x,y,z),(w,h,thick),c,n=24)
        ob.rotation_euler[2]=d*.375
    lens('562e28',.289,0,-.067,.171,.128,.04)
    lens('ffefd9',.289,-.006,-.056,.162,.117,.046)
    lens('391f1b',.257,-.004,-.012,.104,.114,.035)
    lens('ac551b',.256,-.033,.003,.089,.08,.028)
    lens('f49c28',.257,-.066,.022,.062,.041,.016)
    lens('201622',.251,.012,.019,.063,.076,.023)
    lens('fffbe8',.255-d*.034,.051,.047-d*.013,.033,.032,.014)
    lens('ffeeb7',.262+d*.04,-.054,.042-d*.016,.012,.013,.007)
    line([(d*.13,.011,-.012),(d*.19,.093,-.027),(d*.294,.124,-.047),(d*.42,.081,-.092),(d*.485,-.028,-.145)],.023,'28161d',[.08,.65,1,.95,.026])
part='Smile'
# Slightly curved lip, pearl teeth and a tongue. Local origin near upper lip.
ball((0,-.052,.008),(.202,.135,.062),'471920',n=32)
ball((0,-.092,.045),(.136,.071,.034),'e65b5a',n=24)
ball((-.031,-.072,.074),(.049,.01,.006),'ff9c80',n=12)
line([(-.177,.037,.049),(0,.026,.087),(.177,.037,.049)],.025,'fff5df',[.3,1,.3])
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
    # Bake all painted features to one vertex palette per moving part.
    # The blush is painted on the underlying face, without extra cheek geometry.
    mesh=ob.data
    attr=mesh.color_attributes.new(name='Gouache',type='FLOAT_COLOR',domain='POINT')
    lids=[None]*len(mesh.vertices)
    for poly in mesh.polygons:
        tone=mesh.materials[poly.material_index]
        for v in poly.vertices:lids[v]=tone
    for v,m in zip(mesh.vertices,lids):
        x,z,y=v.co;z=-z
        rgb=list(m.diffuse_color[:3])
        if key=='Head' and m==mats[skin] and z>.28:
            amount=math.exp(-((abs(x)-.504)/.15)**2-((y+.21)/.103)**2)
            rgb=[p+(q-p)*amount for p,q in zip(rgb,(1.,.208,.126))]
        if key=='Head' and m==mats[white] and y>.55:
            w=.5+.5*math.cos(12*math.atan2(x-.087*(y-.49),z+.085)-2.5*y)
            rgb=[p*(1.-q*(1.-w)**4) for p,q in zip(rgb,(.16,.29,.32))]
        attr.data[v.index].color=(*rgb,1.)
    mesh.materials.clear()
    mesh.materials.append(mat('ffffff'))
    for p in mesh.polygons:p.material_index=0
    mesh.update()
    mesh.calc_loop_triangles()
    print(key,len(mesh.loop_triangles))
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False,export_yup=True,
                        export_vertex_color='ACTIVE',export_all_vertex_colors=True)
print(json.dumps(dict(meshes=len(parts),bytes=out.stat().st_size)))