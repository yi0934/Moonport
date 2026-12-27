"""Offline proportions and grip fitting. Uses the CC0 Godot XR Tools hands."""
import json,base64
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.sparse.csgraph import connected_components
from scipy.sparse import coo_matrix
source=Path(__file__).resolve().parent/'source'
bank=json.loads((source/'rot.json').read_text())
out=Path(__file__).resolve().parents[2]/'wok3d'/'kitchen_hands'
out.mkdir(exist_ok=True)
def fk(mats,vec,parents):
    glob=np.zeros((26,4,4))
    glob[:,:3,:3]=mats
    glob[:,:3,3]=vec
    glob[:,3,3]=1
    for i in range(1,26):glob[i]=glob[parents[i]] @ glob[i]
    return glob
def build(side):
    d=json.loads((source/('Hand_Nails_'+side+'.gltf')).read_text())
    buf=bytearray(base64.b64decode(d['buffers'][0]['uri'].split(',')[1]))
    def chunk(idx,typ,dim):
        return np.frombuffer(buf,dtype=typ,count=d['accessors'][idx]['count']*dim,offset=d['bufferViews'][idx]['byteOffset']).reshape(-1,dim)
    vs=chunk(0,'f',3)
    nor=chunk(1,'f',3)
    wt=chunk(4,'f',4)
    joints=chunk(3,'B',4)
    triangles=chunk(5,'H',1).reshape(-1,3)
    inv=chunk(6,'f',16).reshape(-1,4,4).transpose(0,2,1)
    ids=d['skins'][0]['joints']
    objs=[d['nodes'][j] for j in ids]
    names=[j['name'] for j in objs]
    parent=[-1]*26
    for k,obj in enumerate(objs):
        for c in obj.get('children',[]):parent[ids.index(c)]=k
    vec=np.array([x.get('translation',[0,0,0]) for x in objs])
    rest=Rot.from_quat([x.get('rotation',[0,0,0,1]) for x in objs]).as_matrix()
    glob=fk(rest,vec,parent)
    assert abs(glob@inv-np.eye(4)).max()<1e-4
    # Shorter phalanges and wider joints for a softer silhouette. Update bind matrices and all skin weights' origins together.
    scaled=vec.copy()
    for j,n in enumerate(names):
        if j and not n.startswith('Palm'):
            scaled[j]*=.915 if 'Metacarpal' not in n and 'Proximal' not in n else .965
        objs[j]['translation']=scaled[j].tolist()
    bind=fk(rest,scaled,parent)
    vs+=((bind[:,:3,3]-glob[:,:3,3])[joints]*wt[:,:,None]).sum(axis=1)
    inv[:]=np.linalg.inv(bind)
    digit=np.clip(wt*(joints>0)*(joints<25),0,1).sum(1)
    _,weld=np.unique((vs*1e5).round().astype(int),axis=0,return_inverse=True)
    weld=weld.ravel()
    f=weld[triangles]
    count,labels=connected_components(coo_matrix((np.ones(f.size),(f.ravel(),np.roll(f,1,axis=1).ravel())),shape=(weld.max()+1,)*2),directed=False)
    length=np.bincount(labels[weld])
    _,islands=connected_components(coo_matrix((np.ones(triangles.size),(triangles.ravel(),np.roll(triangles,1,axis=1).ravel())),shape=(len(vs),)*2),directed=False)
    sizes=np.bincount(islands)[islands]
    nails=(sizes>20)&(sizes<100)
    print(side,length[:12],nails.sum())
    smooth=np.zeros((weld.max()+1,3))
    np.add.at(smooth,weld,nor)
    norm=smooth[weld]
    norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-7)
    vs+=norm*(.0005+.00046*digit+.00017*nails)[:,None]
    # Per-vertex masks stay attached when the palm bends.
    end=np.array(['Distal' in n or 'Tip' in n for n in names])
    tint=(wt*end[joints]).sum(1)
    colors=np.stack([np.clip(tint+.08,0,1),nails,digit,np.ones(len(vs))],axis=1)
    packed=(colors*255).astype('uint8').tobytes()
    off=len(buf)
    d['bufferViews'].append({'buffer':0,'byteLength':len(packed),'byteOffset':off})
    d['accessors'].append({'bufferView':7,'type':'VEC4','componentType':5121,'normalized':True,'count':len(vs)})
    d['meshes'][0]['primitives'][0]['attributes']['COLOR_0']=7
    d['accessors'][0].update(min=vs.min(0).tolist(),max=vs.max(0).tolist())
    d['buffers'][0].update(byteLength=off+len(packed),uri='data:application/octet-stream;base64,'+base64.b64encode(bytes(buf)+packed).decode())
    d['asset']['generator']='Moonport chef hands / Godot XR Tools CC0 base'
    (out/('cook_'+side.lower()+'.gltf')).write_text(json.dumps(d,separators=(',',':')))
    points=np.column_stack([vs,np.ones(len(vs))])
    local=(inv[joints] @ points[:,None,:,None]).squeeze(-1)*wt[:,:,None]
    mass=wt.argmax(axis=1)
    group=joints[np.arange(len(wt)),mass]
    poses={n:Rot.from_quat([v[j] for j in names]).as_matrix() for n,v in bank[side].items()}
    return names,poses,scaled,parent,local,joints,group
if __name__=='__main__':
    build('L')
    build('R')
