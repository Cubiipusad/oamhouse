"""Integrate the two broad timber washes for the game at both viewing distances.

The group sheds light and shadow onto the recess, too. Only the two game
meshes get a light coordinate. Both exchange models remain free to be relit.
"""
from pathlib import Path
import argparse, time, struct
import numpy as np
from scipy.ndimage import gaussian_filter
from study import Bench
from timber import write_mesh
from lamplight import write


def unit(v):
    return v/np.maximum(1.e-9,np.linalg.norm(v,axis=-1,keepdims=True))


def sample(sc,pos,normal,source,span,count):
    direct=np.zeros(len(pos),np.float32)
    origin=np.ascontiguousarray(pos+.00102*normal,dtype=np.float32)
    towards=unit(np.array([0.,4.,.22])-source)
    tangent=unit(np.cross([0.,1.,0.],towards))
    up=np.cross(towards,tangent)
    for j in range(count):
        a=j*2.39996322972865
        p=source+span*((j+.5)/count)**.5*(np.sin(a)*tangent+np.cos(a)*up)
        delta=p.astype(np.float32)-origin
        v=unit(delta)
        lam=np.einsum('ij,ij->i',v,normal)
        lit=lam>0
        rays=v[lit]
        touch=origin[lit]+rays*.00073
        hit=sc.sc.run(touch,rays,query='DISTANCE')
        direct[lit]+=(.16+.84*lam[lit])*(hit>np.linalg.norm(delta[lit],axis=1))
    return direct/count


def key(sc,positions,normals,samples=52,wall=False):
    pair=[]
    for start in range(0,len(positions),160000):
        rows=slice(start,start+160000)
        v=positions[rows]
        n=normals[rows]
        a=sample(sc,v,n,[-4.38,10.633,5.714],1.36 if wall else .938,samples)
        b=sample(sc,v,n,[4.01,7.803,7.65],1.92 if wall else 1.412,samples)
        pair.append(np.stack([a,b],axis=-1))
    return np.vstack(pair)


def wainscot(sc,dst):
    with (dst/'niche.bin').open('rb') as file:
        n=struct.unpack('<I',file.read(4))[0]
        v=np.fromfile(file,'<f4',3*n).reshape(n,3)
        f=np.fromfile(file,'<i4').reshape(-1,3)
    receiving=Bench(v,f,np.zeros_like(v),np.ones_like(v))
    w,h=456,684
    y,x=np.mgrid[:h,:w].reshape(2,-1)
    xy=np.c_[(x+.5)/w*9.5-4.75,(y+.5)/h*14.25-.125]
    origin=np.float32(np.c_[xy,np.full(len(x),6.)])
    d=np.zeros_like(origin)
    d[:,2]=-1
    hit=receiving.sc.run(origin,d,query='DISTANCE')
    selected=hit<8.
    p=origin[selected]+d[selected]*hit[selected,None]
    p+=np.float32([0.,-.107,-1.95])
    n=np.float32([0.,0.,1.])+np.zeros_like(p)
    a,b=key(sc,p,n,79,True).T
    # Diffuse ambient transfer between the large block and the concave shell.
    ambient=sc.visibility(p,n,count=126,lift=.008,reach=5.46,tilt=.48)
    t=np.ones((h,w),np.float32)
    t[y[selected],x[selected]]=np.clip(.14+.375*a+.221*b+.345*ambient**1.18,.21,1.)
    write(dst/'recess.l8',gaussian_filter(t,3.51))


def light(path,dst):
    started=time.perf_counter()
    for name in ['close','distant']:
        file=path/(name+'.meshbin')
        with file.open('rb') as data:
            n,count=struct.unpack('<II',data.read(8))
            v=np.fromfile(data,'<f4',3*n).reshape(-1,3)
            normal=np.fromfile(data,'<f4',3*n).reshape(-1,3)
            uv=np.fromfile(data,'<f4',2*n).reshape(-1,2)
            c=np.fromfile(data,'<f4',4*n).reshape(-1,4)
            f=np.fromfile(data,'<i4',count).reshape(-1,3)[:,::-1].copy()
        bench=Bench(v,f,normal,c)
        illumination=key(bench,v,normal,61)
        assert np.isfinite(illumination).all()
        print(name,len(f),illumination.mean(axis=0),round(time.perf_counter()-started,2))
        write_mesh(path/file.name,v,f,normal,c,illumination)
        if name=='close':
            wainscot(bench,dst)
            print('niche and relief',round(time.perf_counter()-started,2))


if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('models',type=Path)
    p.add_argument('measurements',type=Path)
    op=p.parse_args()
    light(op.models,op.measurements)
