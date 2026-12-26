"""Run in the Rigged.blend scene with --factory-startup --background."""
import bpy, bmesh, json
summary={}
for side in ["left","right"]:
 rig=bpy.data.objects[side+"Rig"]
 skin=next(c for c in rig.children if c.type=="MESH")
 sums=[sum(w.weight for w in v.groups) for v in skin.data.vertices]
 bm=bmesh.new()
 bm.from_mesh(skin.data)
 edges=sum(not e.is_manifold for e in bm.edges if all(f.material_index==0 for f in e.link_faces))
 bm.free()
 deform={skin.vertex_groups[w.group].name for v in skin.data.vertices for w in v.groups if w.weight>.001}
 missing=set(rig.data.bones.keys())-deform
 summary[side]=dict(bones=len(rig.data.bones),vertices=len(skin.data.vertices),unweighted=sum(x<.001 for x in sums),max_weight_error=max(abs(x-1.) for x in sums),max_influences=max(len(v.groups) for v in skin.data.vertices),unbound_bones=sorted(missing),skin_non_manifold=edges)
 assert not missing and summary[side]['unweighted']==0 and summary[side]['max_influences']<=4
print("RIG_AUDIT",json.dumps(summary))
