"""Rebuild the Moonport hands and local utensil poses. Requires numpy and scipy."""
import json
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from shape import build, fk, out
from scipy.spatial.distance import cdist
names,poses,scaled,parent,local,joints,group=build("R")
build("L")
# Fit the actual weighted skin in millimetres to the local prop shapes.
ids=[1,2,3,6,7,8,11,12,13,16,17,18,21,22,23]
pads=[np.flatnonzero(group==i) for i in ids]
anchors=[np.flatnonzero(np.isin(group,[0,5,10,15,20]))]
names=[x[:-2] for x in names]
def normalize(v):return v/np.linalg.norm(v)
def evaluate(pose,u):
    c=u[:3]
    axis=normalize(np.array([u[3],1.,u[4]]))
    cross=normalize(np.cross([1.,0.,0.],axis))
    up=np.cross(axis,cross)
    basis=np.array([-axis,up,cross])
    mat=pose.copy()
    mat[ids]=Rot.from_rotvec(u[5:].reshape(-1,3)).as_matrix() @ pose[ids]
    G=fk(mat,scaled,parent)
    pts=(np.einsum('nkij,nkj->ni',G[joints,:,:],local)[:,:3]*1000.-c)@basis.T
    return pts,mat,basis
def fingerprint(pose,basis,origin):
    return dict(rot=np.round(Rot.from_matrix(pose).as_quat(),7).tolist(),frame=np.round(basis,7).tolist(),center=np.round(origin,5).tolist())
def prepare(name,init,radius,seed,egg=False,split=False,endpoint=False):
    pose=poses[init].copy()
    if not egg:
        pose[1:4]=poses["Grip 1"][1:4]
    else:
        pose[1:4]=poses["Cup"][1:4]
    if name=='egg_split':pose[20:24]=poses['Grip 1'][20:24]
    start=np.array([*seed,0.,(-.68 if name=="wok" else (-.71 if name=="ladle" else -.27))]+[0.]*45)
    def dist(pts):
        x,y,z=pts.T
        if egg:
            sep=19 if split else 0
            cy=np.where(x>=0,-4.,4.) if split else 0
            height=abs(x)-sep
            if split:
                # local shell axis angles around z (~0.7 rad)
                yy=y-cy
                along=height*.755+yy*.656
                yy=yy*.755-height*.656
            else:along=height;yy=y
            return np.sqrt((np.maximum(0,along)*.734)**2+yy*yy+z*z+np.minimum(0,along)**2)-radius
        excess=np.maximum(0,x-21.) if endpoint else 0.
        return np.sqrt(y*y+z*z+excess**2)-radius
    c0=np.array([4.,7.,6.,.12,.022 if name in ["wok","ladle"] else .1])
    stiffness=np.tile([12.,17.,8.],15)
    stiffness[:9]=[8.,8.,7.]*3
    def objective(u):
        pts,*_=evaluate(pose,u)
        dist0=dist(pts)
        pad=np.array([np.min(dist0[k]) for k in pads+anchors])
        pinch=np.minimum(0,dist0+.34)
        # Penalise crossing digit pads; maintain the thumb on the opposing side of the grip.
        centers=np.array([pts[k].mean(axis=0) for k in pads])
        pair=cdist(centers,centers)
        bound=np.where((np.arange(15)[:,None]//3)==(np.arange(15)[None,:]//3),0.,17.)
        bound[:3,3:]=19.
        if egg:bound[:3,3:]=21.
        sep=np.minimum(0,pair-bound)
        front=centers[2,2]
        target=13 if egg else 5
        pull=np.array([1.6*min(0,front-target),.56*max(0,-centers[2,0]-35.)])
        return np.r_[(u[:5]-start[:5])/c0*2.8,u[5:]*stiffness,pinch*1.45,
            np.maximum(0,pad-.26)*np.array([.07,.35,1.35,.32,.37,1.25,.32,.37,1.35,.32,.37,1.1,.24,.28,.85,.49]),sep.ravel()*.82,pull]
    best=least_squares(objective,start,max_nfev=16,ftol=.0005,diff_step=.00002)
    pts,mat,basis=evaluate(pose,best.x)
    d=dist(pts)
    print(name,'palm=',best.x[:5].round(2),'pads',np.array([d[k].min() for k in pads+anchors]).round(1),'min',d.min().round(1),flush=True)
    return fingerprint(mat,basis,best.x[:3])
options=[
    ('wok','Grip 2',19.8,[-23,-7,-76]),
    ('ladle','Grip 1',19.7,[-25,-7,-72]),
    ('bottle','Grip 1',15.5,[-21,-7,-71]),
    ('tray','Grip 1',12.8,[-18,-7,-68],False,False,True),
    ('bowl','Grip 1',15.5,[-21,-7,-69],False,False,True),
    ('egg','Grip 3',30.,[-34,-7,-77],True),
    ('egg_split','Grip 4',30.,[-36,-7,-79],True,True),
    ('sticks','Grip 1',10.4,[-19,-7,-65]),
]
grips={}
for entry in options:grips[entry[0]]=prepare(*entry)
for key,src in [('open','Straight'),('relaxed','Default pose'),('cup','Cup'),('rest','Rounded'),('pinch','Pinch Tight')]:
    grips[key]=fingerprint(poses[src],np.array(grips['wok']['frame']),np.array(grips['wok']['center']))
gd='extends RefCounted\n# Fitted to both mirrored CC0 hands. Rotations are absolute parent-space xyzw.\n'
gd+='const NAMES='+json.dumps(names)+'\nconst SET={\n'
for k,v in grips.items():
    gd+='\t"'+k+'":'+json.dumps(v,separators=(',',':'))+',\n'
(out/'kitchen_poses.gd').write_text(gd+'}\n',encoding='utf-8',newline='\n')
