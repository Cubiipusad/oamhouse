"""Prepare one continuous, editable exterior from the carving studies.

At the working scale one unit is just under 7 mm. Keep the real openings in
the broken wing, the lower rock, the curls at the left and the raised hand.
All edges are evaluated in object space. No photographic relief is projected.
"""
import argparse
import gc
from pathlib import Path
import time
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from manifold3d import Manifold, Mesh64, OpType
from atelier import unit,xyz,smooth,clamp,bell,CENTER,METRE
from group import carving


def fused(pieces):
    shapes=[]
    for b in pieces:
        number=int(b.name.split('_')[0])
        for v,f,c,crease in b.items:
            colour=np.c_[c,np.full(len(c),number)]
            m=Manifold(Mesh64(np.array(np.c_[v,colour],float,order='C'),
                             np.array(f,np.uint64,order='C')))
            assert not m.is_empty(),b.name
            shapes.append(m)
    whole=Manifold.batch_boolean(shapes,OpType.Add)
    # Slivers smaller than a chisel mark can be trapped inside the bulk of
    # the stock after subtracting the sloping inclined faces of two pieces.
    parts=sorted(whole.decompose(),key=lambda a:-a.volume())
    assert len(parts)>0 and all(abs(a.volume())<8. for a in parts[1:]),[(a.volume(),a.bounding_box()) for a in parts[:3]]
    return parts[0]


def weld(m):
    mesh=m.to_mesh64()
    props=mesh.vert_properties
    ids=np.arange(len(props),dtype=np.int32)
    src=np.array(mesh.merge_from_vert,np.int32)
    to=np.array(mesh.merge_to_vert,np.int32)
    ids[src]=to
    face=ids[mesh.tri_verts]
    keep,inv=np.unique(face,return_inverse=True)
    v=props[keep,:3].copy()
    c=props[keep,3:].copy()
    rail=props[to,:3].copy()
    return v,inv.reshape(face.shape).astype(np.int32),c,rail


def manifold(v,f,c):
    return Manifold(Mesh64(np.array(np.c_[v,c],float,order='C'),
                           np.array(f,np.uint64,order='C')))


def vertex_normals(v,f):
    n=np.zeros_like(v)
    a,b,c=(v[f[:,i]] for i in range(3))
    normal=np.cross(b-a,c-a)
    # Weight by incident angle so long skinny triangles do not induce
    # ridges when a terminating edge passes through a plane.
    m=unit(normal)
    for i in range(3):
        e0=v[f[:,(i+1)%3]]-v[f[:,i]]
        e1=v[f[:,(i+2)%3]]-v[f[:,i]]
        a=np.arccos(np.clip(np.einsum('ij,ij->i',unit(e0),unit(e1)),-1.,1.))
        np.add.at(n,f[:,i],m*a[:,None])
    return unit(n)


def fair(v,f,c,seam):
    # A broadened junction under the shoulders and on the great swathes
    # of wing. A tighter cut around every face, both hands and the terrace.
    x,y,z=v.T
    idx=np.rint(c[:,3]).astype(int)
    radius=np.full(len(c),2.5)
    for number,width in [(2,2.9),(3,.23),(10,1.55),(11,.53),(21,.54),
        (23,3.3),(24,.73),(31,.68),(40,3.4),(42,.62),(43,1.1),(52,.72),
        (54,1.2),(55,1.3)]:
        radius[idx==number]=width
    dist=cKDTree(seam).query(v,distance_upper_bound=12.)[0]
    edge=smooth(2.7*radius,.13*radius,dist)
    edge*=smooth(1410.,1390.,y)
    neck=smooth(29.,15.,abs(x-511.))*smooth(523.,502.,y)*smooth(483.,498.,y)
    edge=np.maximum(edge,neck)
    i=f.ravel()
    j=f[:,[1,2,0]].ravel()
    d=np.linalg.norm(v[i]-v[j],axis=1)
    a=np.power(np.maximum(.21,d),-.83)*np.exp(-.087*d)
    denom=np.bincount(i,weights=a,minlength=len(v))
    a/=np.maximum(1.e-9,denom[i])
    G=coo_matrix((a,(i,j)),shape=(len(v),len(v))).tocsr()
    v0=v.copy()
    edge[denom<1.e-7]=0.
    edge=edge[:,None]
    for _ in range(10):
        v+=.60*edge*(G@v-v)
        shift=v-v0
        v=v0+shift/np.maximum(1.,np.linalg.norm(shift,axis=1)/radius)[:,None]
        c[:,:3]+=.59*edge*((G@c[:,:3])-c[:,:3])
    return v,c


def prepare(target,segment=0.,clean=.012):
    t=time.perf_counter()
    target.mkdir(exist_ok=True,parents=True)
    pieces=carving()
    names=[b.name for b in pieces]
    whole=fused(pieces)
    del pieces
    print('Joined',whole.num_tri(),'faces, %.1fs'%(time.perf_counter()-t))
    v,f,c,seam=weld(whole)
    del whole
    v,c=fair(v,f,c,seam)
    original_points=v.copy()
    original_sections=np.rint(c[:,3])
    joined=manifold(v,f,c)
    assert not joined.is_empty(),joined.status()
    print("Joins",len(seam),"v",len(v),"area",round(joined.surface_area()*METRE**2,2),"square metres")
    del seam,v,f,c
    if clean:
        joined=joined.simplify(clean)
        joined=max(joined.decompose(),key=lambda m:m.volume())
        print("Cleaned",joined.num_tri(),joined.status())
    if segment:
        joined=joined.refine_to_length(segment)
        print("Refined",joined.num_tri(),joined.status())
    v,f,c,_=weld(joined)
    del joined
    # Index nearest original hand section, independent of interpolation of
    # floating point attributes at a joint during the simplification step.
    labeltree=cKDTree(original_points)
    c[:,3]=original_sections[labeltree.query(v,workers=3)[1]]
    # Canonical units. The plank under the sole is included in the height.
    v=(v-CENTER)*np.array([METRE,-9.70/np.ptp(v[:,1]),METRE])
    v[:,1]-=v[:,1].min()
    f=f[:,::-1].copy()
    print("Labels",np.unique(np.rint(c[:,3]).astype(int)),np.ptp(v,axis=0))
    print("Max",v.max(axis=0),"Min",v.min(axis=0))
    assert np.isfinite(v).all() and np.isfinite(c).all()
    np.savez(target/'block.npz',v=v,f=f,c=c,names=np.array(names))
    print("Carved in %.1fs"%(time.perf_counter()-t))


if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('destination',type=Path)
    ap.add_argument('--segment',type=float,default=0.)
    ap.add_argument('--clean',type=float,default=.015)
    op=ap.parse_args()
    prepare(op.destination,op.segment,op.clean)
