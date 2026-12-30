"""Prepare the full-size carved surface with per-vertex wood tone and cavity light.
Write only intermediate data in the working directory. No dependency at runtime.
"""
import argparse
from pathlib import Path
import numpy as np
import time,gc
from assembly import vertex_normals,manifold,weld
from atelier import unit,xyz,smooth,bell,clamp
import elm
import study


def shape(v,f,c):
    n=vertex_normals(v,f)
    # If the local triangles are tiny and their neighbours disagree about
    # the surface, preserve the original knife edge over the tool relief.
    a,b,d=f.T
    mid=np.roll(f,-1,1)
    span=np.full(len(v),1.)
    for i in range(3):
        col=f[:,i]
        length=np.linalg.norm(v[col]-v[mid[:,i]],axis=1)
        np.minimum.at(span,col,length)
    weight=smooth(.0002,.0058,span)*.73+.27
    adjacent=unit(np.cross(v[b]-v[a],v[d]-v[a]))
    tight=np.ones(len(v))
    for col in (a,b,d):
        np.minimum.at(tight,col,(adjacent*n[col]).sum(1))
    weight*=smooth(.72,.924,tight)
    for i in range(0,len(v),130000):
        sl=slice(i,i+130000)
        v[sl]+=elm.hew(v[sl],n[sl],c[sl],np.rint(c[sl,3]).astype(int))*weight[sl,None]
    # Prevent reversals even at very shallow oblique contacts.
    return v


def dress(v,c):
    a=np.zeros((len(v),3))
    for i in range(0,len(v),160000):
        sl=slice(i,i+160000)
        light,warm=elm.tint(v[sl])
        a[sl,0]=c[sl,0]*light
        a[sl,1]=c[sl,1]
        a[sl,2]=c[sl,2]+warm
    return a


def colour(a,amt):
    # Keep warm side light on the return. The brightest cuts are nearly
    # blond, the hollows stay chestnut. RGB is linear, not display space.
    light=np.clip(a[:,0],.48,1.47)
    cut=clamp(a[:,1])
    hue=np.clip(a[:,2],-.58,.59)
    base=np.array([.481,.234,.089])
    wood=base+np.outer(hue,[.018,-.083,-.064])
    wood*=light[:,None]**1.59
    occ=clamp(a[:,3])
    return clamp(wood*((1.-amt)+amt*(.22*occ+.78*occ**1.68))[:,None])


def carve(target,samples=90,no_cut=False):
    start=time.perf_counter()
    part=np.load(target/'block.npz')
    v,f,c=part['v'],part['f'],part['c']
    old=v.copy()
    if not no_cut:
        shape(v,f,c)
        # Roll back the relief on any fan whose area would cross zero.
        for passno in range(4):
            a,b,d=f.T
            was=np.cross(old[b]-old[a],old[d]-old[a])
            now=np.cross(v[b]-v[a],v[d]-v[a])
            bad=np.einsum('ij,ij->i',was,now)<=0
            if not bad.any():break
            inds=np.unique(f[bad])
            v[inds]=old[inds]
        print('Tool relief in %.2fs'%(time.perf_counter()-start))
    metrics=np.ptp(v,axis=0)
    assert abs(metrics[1]-9.7)<.00003 and v[:,1].min()>=-1.e-6
    del old
    n=vertex_normals(v,f)
    labels=np.asarray(np.rint(c[:,3]),dtype=np.int16)
    info=dress(v,c)
    print('Grain in %.2fs'%(time.perf_counter()-start),len(f),'faces')
    sc=study.Bench(v,f,n,info)
    vis=sc.ao(samples)
    del sc
    a=np.c_[info,vis]
    print('Occlusion in %.2fs'%(time.perf_counter()-start),'limits',np.min(a,axis=0),np.max(a,axis=0))
    assert np.isfinite(a).all() and np.isfinite(v).all()
    # Preserving double precision here avoids inadvertent contact between
    # vertices of the same fold on the way to Blender.
    np.savez(target/'surface.npz',v=v,f=f,n=np.float32(n),labels=labels,c=np.float32(a),
             names=part['names'],rgb=np.float32(colour(a,.49)))
    print('Finished',target/'surface.npz')


if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('destination',type=Path)
    ap.add_argument('--ao',type=int,default=90)
    ap.add_argument('--no-cut',action='store_true')
    args=ap.parse_args()
    carve(args.destination,args.ao,args.no_cut)
