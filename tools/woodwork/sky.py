"""Directional shelter from the built hall, in a single small texture.

The combined floor and panelling surveys resolve contact between individual
pieces. This pass deals with the larger volumes, including shade below the
great beam and the changing direction of the light between the outer bays.
Store the monopole and the three first moments of the angular distribution
of nearby timber. They integrate against the changing surface normal during
a visit. The 3D lattice is packed slice by slice for desktop and OpenGL.
"""
from pathlib import Path
import argparse, time, struct
import numpy as np
from scipy.ndimage import gaussian_filter
from lamplight import Hall

NX, NZ, NY = 180, 315, 100
SPACING = .20
START = (-18., -3., -75.)


def sky(room, path, n):
    begin = time.monotonic()
    j,i = np.mgrid[0:NZ,0:NX]
    xyz = np.zeros((NZ,NX,3), np.float32)
    xyz[:,:,0] = START[0]+(i+.5)*SPACING
    xyz[:,:,2] = START[2]+(j+.5)*SPACING
    x,z = xyz[:,:,0],xyz[:,:,2]
    active = (x*x+(z+40.5)**2 < 18.14**2) | (x*x+(z+61.5)**2 < 12.84**2)
    active |= ((abs(x)<9.3)&(z>-26.))
    active |= ((abs(x)<11.9)&(abs(z+54.65)<3.5))
    work = xyz[active]
    count = len(work)
    grid = np.zeros((NY,NZ,NX,4),np.float32)
    # Neighbouring probes see slightly different directions within the
    # same spiral. Use fixed, repeatable sample angles, including the edge.
    a = np.arange(n)*2.399963229728653
    y = (np.arange(n)+.5)*2./n-1.
    r = np.sqrt(1.-y*y)
    dirs = np.float32(np.stack([np.sin(a)*r,y,np.cos(a)*r],1))
    assert NY%4==0
    for start in range(0,NY,4):
        p = np.broadcast_to(work,(4,count,3)).copy()
        p[:,:,1] = START[1]+SPACING*(np.arange(start,start+4)[:,None]+.5)
        p = p.reshape(-1,3)
        u = np.arange(len(p))+.24529*start
        angle = (u*.6180339887499%1.)*(np.pi*2)
        s,c = np.sin(angle).astype('f'),np.cos(angle).astype('f')
        rays = np.empty_like(p)
        q = np.zeros((len(p),4),np.float32)
        far = np.full(len(p),14.,np.float32)
        for dx,dy,dz in dirs:
            rays[:,0],rays[:,1],rays[:,2] = c*dx-s*dz,dy,c*dz+s*dx
            hit = room.scene.run(p,rays,query='DISTANCE',dists=far.copy())
            d = np.minimum(hit,14.)
            # Long penumbra and a shorter, steeper fall-off at the joint.
            w = .67*np.exp(-.239*d) + .33*np.exp(-1.35*d)
            q[:,:3] += rays*w[:,None]
            q[:,3] += w
        q /= n
        grid[start:start+4,active] = q.reshape(4,count,4)
        print(f'{start+4:3}/100  {time.monotonic()-begin:.1f}s',flush=True)
    # A little under half a cell of smoothing avoids changing the curvature
    # at the lip of the column heads. Linear sampling completes the filter.
    for k in range(4):
        grid[:,:,:,k] = gaussian_filter(grid[:,:,:,k],.391,mode='nearest')
    print('ranges',grid.min((0,1,2)),grid.max((0,1,2)))
    grid[:,:,:,:3] = grid[:,:,:,:3]*1.88+128./255.
    atlas = np.uint8(np.clip(grid*255.+.5,0.,255.))
    atlas = atlas.reshape(10,10,NZ,NX,4).transpose(0,2,1,3,4)
    with open(path/'sky.rgba','wb') as out:
        out.write(struct.pack('<II',10*NX,10*NZ))
        out.write(atlas.tobytes())
    print('elapsed',time.monotonic()-begin)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('path',type=Path)
    parser.add_argument('--samples',type=int,default=112)
    args=parser.parse_args()
    sky(Hall(args.path),args.path,args.samples)
