"""Carving bench and occlusion baker for the group. This renders the actual
triangle stock directly, so close profile checks don't require a game launch.
"""
from pathlib import Path
import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
from scipy.spatial.transform import Rotation
from atelier import METRE,CENTER,TAU,xyz,unit,join,clamp
from collections import defaultdict
import argparse
import time
from PIL import Image

class Bench:
    def __init__(self,v,f,n,c):
        self.sc=EmbreeScene()
        self.v=v.astype(np.float32)
        self.n=n.astype(np.float32)
        self.f=f.astype(np.int32)
        self.c=c.astype(np.float32)
        self.tri=TriangleMesh(self.sc,self.v,self.f)

    def visibility(self,positions,normals,count=40,lift=.00082,reach=1.22,tilt=.55):
        # Fibonacci hemisphere gives the same sky to neighbouring surfaces.
        # A short ray along the normal avoids bias on deep ridges.
        p=np.ascontiguousarray(positions+normals*lift,dtype=np.float32)
        base=np.zeros(len(p),np.float32)
        total=np.zeros(len(p),np.float32)
        for j in range(count):
            y=(j+.5)/count*2.-1.
            a=j*2.39996322972865
            r=(1.-y*y)**.5
            ray=np.array([np.sin(a)*r,y,np.cos(a)*r],np.float32)
            lambert=normals@ray
            vis=lambert>.013
            den=lambert[vis]*(1.+tilt*y)
            org=p[vis]
            d=np.empty_like(org)
            d[:]=ray
            hit=self.sc.run(org+lift*.24*ray,d,query='DISTANCE',dists=np.full(len(d),reach,dtype=np.float32))
            atten=np.minimum(hit,reach)/reach
            ambient=(.43*clamp(atten**.55)+.57*clamp((atten*9.)**.54))
            total[vis]+=ambient*den
            base[vis]+=den
        return total/np.maximum(.001,base)

    def ao(self,count=36):
        ambient=np.empty(len(self.v),np.float32)
        for i in range(0,len(self.v),160000):
            sl=slice(i,i+160000)
            ambient[sl]=self.visibility(self.v[sl],self.n[sl],count)
        return ambient

    def shade(self,eye,d,ncol=0):
        hits=self.sc.run(eye,d,output=1)
        ids=hits["primID"]
        pix=np.zeros_like(eye)
        pix[:]=[.019,.015,.012]
        on=ids>=0
        if not np.any(on):return pix
        ix=self.f[ids[on]]
        u,w=hits['u'][on],hits['v'][on]
        wgt=xyz(1-u-w,u,w)
        def mix(arr):
            return np.einsum("ij,ijk->ik",wgt,arr[ix])
        n=unit(mix(self.n))
        pos=mix(self.v)
        info=mix(self.c)
        if info.shape[1]==4:
            vis=info[:,3]
        elif ncol:
            vis=self.visibility(pos,n,ncol)
        else:
            vis=np.ones(len(n))
        lambert=np.zeros_like(n)
        for axis,weight,soft in [
            ((-.59,.77,.52),(.87,.81,.75),.1),
            ((-.32,-.11,.86),(.27,.22,.21),.24),
            ((.91,.22,.48),(.41,.47,.55),.25),
            ((.4,.46,-.82),(.54,.43,.29),.1)]:
            light=unit(np.array(axis,np.float32))
            ndl=clamp(n@light)
            vec=np.empty_like(n)
            vec[:]=light
            oc=self.sc.run(pos+n*.0007+vec*.0006,vec,query="DISTANCE")
            bright=ndl*np.where(oc>15.,1.,soft)
            lambert+=bright[:,None]*weight
        warmth=np.outer(info[:,2],[.05,-.09,-.12])
        albedo=np.array([.59,.328,.146])+warmth
        y=pos[:,1]
        ring=np.sin(35*y*.994+np.sin(pos[:,0]*7.19)+np.sin(pos[:,2]*2.4))
        albedo*=np.expand_dims((.985+.014*ring)*info[:,0],1)
        lit=(.125+.17*clamp(.6+.4*n[:,1]))*vis**1.62
        pix[on]=(albedo*(lit[:,None]+lambert*(.30+.70*vis[:,None])))
        return pix

    def view(self,save,w=940,h=1440,az=0.,el=0.,box=(461.,720.,190.,1440.),rays=0,msaa=1):
        focus=(np.array(box[:3])-CENTER)*[METRE,-METRE,METRE]
        basis=Rotation.from_euler("yx",[az,-el],degrees=True).as_matrix().T
        axes=basis@np.diag([1,-1,1])
        span=box[3]*METRE
        eye=focus+basis[2]*19.
        width,height=w*msaa,h*msaa
        result=np.zeros((height,width,3),np.uint8)
        a=np.arange(width)+.5-width*.5
        for y in range(0,height,72):
            b=np.arange(y,min(y+72,height))+.5-height*.5
            p=np.float32(eye+(a[None,:,None]*basis[0]-b[:,None,None]*basis[1])*span/height)
            p=p.reshape(-1,3)
            d=np.empty_like(p)
            d[:]=-basis[2]
            rgb=self.shade(p,d,rays)
            result[y:y+72]=np.uint8(clamp(rgb.reshape(-1,width,3))**(1/2.22)*255+.5)
        im=Image.fromarray(result)
        if msaa>1:im=im.resize((w,h),Image.Resampling.LANCZOS)
        im.save(save)

def make_set(pieces,count=0):
    outputs={body.name:body.build() for body in pieces}
    n=sum(len(v[0]) for v in outputs.values())
    size=sum(len(v[1]) for v in outputs.values())
    print(len(outputs),'parts,',n,'vertices,',size,'triangles', flush=True)
    if count:
        sc=Bench(*join(list(outputs.values())))
        a=sc.ao(count)
        pos=0
        for k,(v,f,n,c) in outputs.items():
            outputs[k]=(v,f,n,np.c_[c,a[pos:pos+len(v)]])
            pos+=len(v)
    return outputs

def run(pieces,args=None):
    parser=argparse.ArgumentParser()
    parser.add_argument('destination',type=Path)
    parser.add_argument('--box',type=float,nargs=4,default=(461.,720.,190.,1440.))
    parser.add_argument('--az',type=float,nargs='+',default=[0.])
    parser.add_argument('--el',type=float,default=0.)
    parser.add_argument('--size',type=int,nargs=2,default=[940,1440])
    parser.add_argument('--name',default='elm')
    parser.add_argument('--rays',type=int,default=0)
    parser.add_argument('--ao',type=int,default=32)
    parser.add_argument('--ss',type=int,default=1)
    parser.add_argument('--part',nargs='*',default=[])
    parser.add_argument('--noreview',action='store_true')
    parser.add_argument('--save',action='store_true')
    op=parser.parse_args(args)
    t=time.time()
    op.destination.mkdir(exist_ok=True,parents=True)
    group=make_set([p for p in pieces if not op.part or any(f in p.name for f in op.part)],op.ao)
    if op.save:
        for name,(v,f,n,c) in group.items():
            np.savez(op.destination/(name+'.npz'),v=np.float32(v),f=np.int32(f),n=np.float32(n),c=np.float32(c))
    if not op.noreview:
        sc=Bench(*join(list(group.values())))
        for angle in op.az:
            save=op.destination/(op.name+'_%g.png'%angle)
            sc.view(save,*op.size,angle,op.el,op.box,op.rays,op.ss)
            print(save.name, 'in %.2fs'%(time.time()-t),flush=True)
    return group
