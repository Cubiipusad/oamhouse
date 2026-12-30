"""Bake a metre-scale irradiance mask against the assembled performance room.
Geometry comes from the same Godot builder as the visitor sees. Doors that move,
curtains, glass light and the second elm LOD are excluded from the survey.
"""
from pathlib import Path
import argparse, struct, time
import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
from scipy.ndimage import gaussian_filter


class Hall:
    def __init__(self, path):
        p, f, start = [], [], 0
        with (path/'survey.bin').open('rb') as file:
            def read(count):
                return np.fromfile(file, '<f4', count)
            self.first, self.last, self.stage, self.cross = read(4)
            while True:
                placements = struct.unpack('<I', file.read(4))[0]
                if placements == 0:
                    break
                nv, nf = struct.unpack('<II', file.read(8))
                pose = read(placements*12).reshape(placements,4,3)
                v = read(nv*3).reshape(nv,3)
                face = np.fromfile(file, '<i4', nf*3).reshape(nf,3)
                p.append((v[None,:,:] @ pose[:,:3] + pose[:,3:4,:]).reshape(-1,3))
                f.append(((start + np.arange(placements, dtype=np.int32)*nv)[:,None,None] + face[None]).reshape(-1,3))
                start += nv*placements
        self.xyz = np.vstack(p)
        self.tris = np.vstack(f)
        self.scene = EmbreeScene()
        self.obj = TriangleMesh(self.scene, self.xyz, self.tris)
        print(len(self.tris), 'survey triangles')

    def cast(self, rays, points, radius, axis, over):
        # Cosine-weighted hemispheres and an interleaved rotation. The
        # deterministic sample pattern suppresses coherent shadow noise and
        # follows each board up the slope, including the very last butt joint.
        npts = len(points)
        first, second = np.zeros(npts, np.float32), np.zeros(npts, np.float32)
        u = np.arange(npts,dtype=np.float32)
        delta = np.pi*2*np.remainder(u*(.618034 if npts<320000 else .3459),1)
        x0 = np.sin(delta)
        z0 = np.cos(delta)
        ray = np.empty_like(points)
        for k in range(rays):
            a = k*2.399963229728653
            r = ((k+.5)/rays)**.5
            x, z = np.sin(a)*r, np.cos(a)*r
            h = (1.-r*r)**.5
            t = x*x0-z*z0
            v = x*z0+z*x0
            if axis is None:
                ray[:,0] = t
                ray[:,1] = h*over[:,1]-v*over[:,2]
                ray[:,2] = v*over[:,1]+h*over[:,2]
            else:
                ray[:,0] = h*axis[:,0]+t*axis[:,2]
                ray[:,2] = h*axis[:,2]-t*axis[:,0]
                ray[:,1] = v
            hit = self.scene.run(points,ray,query='DISTANCE',dists=np.full(npts,radius,np.float32))
            # Account for a broad skylight, local interreflection, and the
            # extra contact attenuation in the small gap below the furniture.
            d = np.minimum(hit,radius)
            first += np.exp(-d*(3.8/radius))
            second += np.exp(-d*11.)
        return (first/rays,second/rays)


def plank(room, density):
    width,height = 36*density,64*density
    for start in range(0,height,max(8,280000//width)):
        end = min(height,start+max(8,280000//width))
        j,i = np.mgrid[start:end,0:width].reshape(2,-1)
        x = ((i+.5)/density-18).astype(np.float32)
        z = (-(j+.5)/density-11.5).astype(np.float32)
        slope = (z<=-27.) & (z>room.first)
        step = (room.first-room.last)/6.
        n = np.minimum(6,np.maximum(0,np.ceil((room.first-z)/step)))
        y = np.where(z<room.first,((room.first+27.)*.1)*(1.-n/6.)+room.stage*(n/6.), np.minimum(0.,(z+27.)*.1))
        mask = ((abs(x)<8.2)&(z>=-25.)) | ((x*x+(z+40.5)**2)<17.2**2) | ((x*x+(z+61.5)**2)<12.15**2)
        up = np.stack([np.zeros_like(x), np.where(slope,.9950372,1.), np.where(slope,-.09950372,0.)],axis=-1).astype(np.float32)
        points = np.stack([x,y,z],axis=-1).astype(np.float32) + up*.0021
        yield j[mask],i[mask],points[mask],None,up[mask]


def material_occlusion(room, path, level, spp):
    start = time.time()
    image = np.zeros((64*level,36*level,2),np.float32)
    for block,(j,i,pts,axis,up) in enumerate(plank(room,level)):
        if not len(i):
            continue
        a,b = room.cast(spp,pts,4.75,axis,up)
        image[j,i,0] = a
        image[j,i,1] = b
        if block%4==0:print(f'{int(100*(1+max(j))/image.shape[0])}% {time.time()-start:.1f}s')
    # Retain the sharply registered shadows at each leg, diffuse the longer
    # components. Do not blur world coordinates across the edges of the risers.
    broad = gaussian_filter(image[:,:,0],.034*level)
    line = gaussian_filter(image[:,:,1],.011*level)
    attn = np.maximum(.088,1.008-.85*broad-.435*line)
    write(path/'deck.l8',attn)
    print(f'deck {image.shape} {time.time()-start:.1f}s')


def write(path,a):
    with path.open('wb') as file:
        file.write(struct.pack('<II',a.shape[1],a.shape[0]))
        np.rint(255.*np.clip(a,0.,1.)).astype(np.uint8).tofile(file)


def walls(room,path,level,spp):
    # The receiving surfaces are the actual chords of the two polygons,
    # including both curved runs of side windows. The right and left
    # lighting are sampled into separate halves of a cylindrical atlas.
    start=time.time()
    w,h=84*level,18*level
    def sample(rad,center,bays,begin,end):
        attn=np.zeros((h,w,2),np.float32)
        for y0 in range(0,h,80):
            j,i=np.mgrid[y0:min(h,y0+80),0:w].reshape(2,-1)
            az=np.pi*2*((i+.5)/w-.5)
            y=14.8-(j+.5)/level
            s=np.abs(az)
            index=np.searchsorted(bays,s,side='right')
            keep=(index>0)&(index<len(bays))&(y<end+.077)&(y>begin-.077)
            j,i,az,y,index=(g[keep] for g in (j,i,az,y,index))
            if len(y)==0:continue
            a=bays[index-1]
            b=bays[index]
            normal=(a+b)*.5*np.sign(az)
            u=rad*np.cos((b-a)*.5)/np.cos(az-normal)-.0015
            p=np.stack([u*np.sin(az),y,center+u*np.cos(az)],axis=-1).astype(np.float32)
            inward=np.stack([-np.sin(normal),0.*az,-np.cos(normal)],axis=-1).astype(np.float32)
            a,b=room.cast(spp,p,5.2,inward,None)
            attn[j,i,0]=a
            attn[j,i,1]=b
        broad=gaussian_filter(attn[:,:,0],.039*level,mode='wrap')
        line=gaussian_filter(attn[:,:,1],.013*level,mode='wrap')
        print(f'wall {rad} m, {time.time()-start:.1f}s')
        return np.maximum(.147,1.039-.852*broad-.309*line)
    a=sample(16.75,-40.5,np.r_[np.radians([11.45,35.2,56.95,78.5,100.2,122.95]),np.arccos(-room.cross/16.75)],-3.2,14.72)
    b=sample(11.32,-61.5,np.linspace(np.arccos((21.-room.cross)/11.32),np.pi,8),-3.2,13.09)
    write(path/'panelling.l8',np.vstack([a,b]))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('path',type=Path)
    parser.add_argument('--density',type=int,default=64)
    parser.add_argument('--samples',type=int,default=64)
    parser.add_argument('--walls',action='store_true')
    opts=parser.parse_args()
    hall=Hall(opts.path)
    (walls if opts.walls else material_occlusion)(hall,opts.path,opts.density,opts.samples)
