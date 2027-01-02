"""Rebuild the close-up ingredients with Blender in background mode.
blender --background --factory-startup --python-exit-code 1 -P WokLab/supper.py
Pass -- <output-directory> to stage the GLBs elsewhere. Local Z points up.
"""
import sys
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
import bmesh

dest = Path(sys.argv[sys.argv.index("--")+1]) if "--" in sys.argv else Path(__file__).resolve().parents[1]/"wok3d"
dest.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def emit(name, vertices, faces, colors, labels):
    geo = bpy.data.meshes.new(name)
    geo.from_pydata(vertices, [], faces)
    for title, hexcolor in colors:
        paint = bpy.data.materials.new(title)
        paint.diffuse_color = tuple((n/255)**2.2 for n in bytes.fromhex(hexcolor))+(1.,)
        if not paint.use_nodes:
            paint.use_nodes = True
        bsdf = next(n for n in paint.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs['Base Color'].default_value = paint.diffuse_color
        bsdf.inputs['Roughness'].default_value = .32
        paint.use_backface_culling = True
        geo.materials.append(paint)
    for f, tone in zip(geo.polygons, labels, strict=True):
        f.use_smooth = True
        f.material_index = tone
    bm = bmesh.new()
    bm.from_mesh(geo)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges)
    bm.to_mesh(geo)
    bm.free()
    geo.update()
    obj = bpy.data.objects.new(name, geo)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    assert not geo.validate()
    bpy.ops.export_scene.gltf(filepath=str(dest/(name+".glb")), export_format='GLB',
        use_selection=True, export_normals=True, export_texcoords=False, export_yup=True,
        export_animations=False, export_cameras=False, export_lights=False)
    print("OK", name, len(geo.vertices), len(geo.polygons))
    bpy.data.objects.remove(obj, do_unlink=True)

def latitudes(name, m, n, shape, palette, stroke):
    pts=[shape(-1,0)]
    for i in range(1,n):
        pts.extend(shape(-cos(pi*i/n),tau*j/m) for j in range(m))
    pts.append(shape(1,0))
    def at(i,j):
        if i == 0: return 0
        if i == n: return len(pts)-1
        return (i-1)*m+1+j%m
    faces=[]
    labels=[]
    for i in range(n):
        for j in range(m):
            faces.append(tuple(dict.fromkeys((at(i,j),at(i,j+1),at(i+1,j+1),at(i+1,j)))))
            labels.append(stroke(-cos(pi*(i+.5)/n),tau*(j+.5)/m))
    emit(name,pts,faces,palette,labels)

def jasmine(u,a):
    # Starchy round ends, a curved back and a shallow crease at the germ.
    r=.0284*(1-u*u)**.41*(1+.07*u)
    return r*cos(a)+.005*u*u, r*.87*sin(a)*(1-.15*max(0,sin(a))**9), .063*u
latitudes("jasmine",10,9,jasmine,[("New crop","fff6dc")],lambda u,a:0)

def sirloin(u,a):
    # Bias-cut, rolled across the grain. Each long edge browns and curls separately.
    v=cos(a)
    w=(1-u*u)**.29
    width=.136*w*(.93+.155*sin(u*5+.42)+.056*cos(13*u+v))
    y=width*v
    x=.268*u+.037*v*w+.009*sin(7*v+u)*w
    t=sin(a)
    crisp=.012*sin(13*u+4*v)+.006*cos(24*u-v)
    z=.044*sin(4.7*u+.24)+.018*cos(2.9*u)
    z+=w*(.041*v*v+.041*v*sin(3.9*u)+crisp*(.25+.75*v*v))
    z+=.037*w*(abs(t)**.73)*(1 if t>0 else -1)*(1+.09*sin(20*v+3*u)+.12*sin(11*u+6*v))
    return x,y+.05*sin(3*u),z
def stria(u,a):
    v=cos(a)
    if abs(v)>.96 or abs(u)>.977:return 2
    if abs(v-.5+.10*sin(4*u))<.062 or abs(v+.67+.053*cos(8*u))<.054:return 1
    return 0
latitudes("beef",34,24,sirloin,[("Soy lacquer","aa4522"),("Marbling","d1753e"),("Caramel","712216")],stria)

for i in range(5):
    k=2.39996*i
    def egg(u,a):
        # Soft pleats, small blisters and a rolled, slightly crisp lip.
        extent=(1-u*u)**.38
        v=cos(a)*extent
        r=1+.11*cos(11*v+3*u+k)+.074*sin(12*u-4*v+k)
        x=.163*u+.021*sin(5*v+2*u+k)
        y=(.127*v*r+.023*sin(5*u+k))*(.94+.08*cos(k))
        fold=sin(6*u+3*v+k+sin(5*v))+.63*cos(7*v-3*u+k)+.28*sin(13*u-9*v)
        z=.035*fold+.025*v*v+.052*sin(a)*extent*(1+.20*sin(11*u+6*v+k))
        return x,y,z
    def edge(u,a):
        if abs(u)>.975 or abs(cos(a))>.965:return 2
        return int(.5*sin(5*u+2*cos(a)+k)+.45*cos(7*cos(a)-3*u+k)>.38)
    latitudes("curd"+str(i),22,20,egg,[("Curd","ffbf21"),("Silk","ffe479"),("Lace","f58811")],edge)

# A scallion cut on the bias. Each lip rolls back over a paler inner leaf.
rings=[(1,-.84),(1,.83),(.94,.99),(.69,1),(.58,.83),(.57,-.8),(.64,-1),(.94,-1)]
points=[]
faces=[]
tones=[]
for i,(r,h) in enumerate(rings):
    for j in range(18):
        a=j*tau/18
        x=.064*r*cos(a)
        y=.048*r*sin(a)*(1+.12*sin(2*a-.6))
        points.append((x+.006*r*sin(2*a),y,.041*h+x*.31+.035*y))
        b=(i+1)%len(rings)
        o=(j+1)%18
        faces.append((i*18+j,i*18+o,b*18+o,b*18+j))
        tones.append(int(i in (1,2,3,5,6,7)))
emit("onion",points,faces,[("Scallion","399827"),("Cut face","aee535")],tones)
