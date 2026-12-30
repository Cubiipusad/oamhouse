"""Generate the close and auditorium meshes and a coloured interchange file.
Godot and Blender share metric coordinates, the same cuts, and the same timber.
"""
import argparse
from pathlib import Path
import time
import numpy as np
import trimesh
import study
from assembly import manifold,weld
from finish import dress,colour,shape as hew
from timber import split_normals,write_mesh


def exchange(path,positions,tri,n,channels):
    # glTF vertex COLOR_0 is linear. The broad grain, shadows and plank colour
    # are baked into the model and travel with it, even on a simple viewer.
    from trimesh.visual import texture, material
    mat=material.PBRMaterial(name='Carved elm',baseColorFactor=[255,255,255,255],
                             metallicFactor=0.,roughnessFactor=.58)
    vis=texture.TextureVisuals(material=mat)
    vis.vertex_attributes['color']=np.uint8(255*np.c_[colour(channels,.84),np.ones(len(channels))]+.5)
    obj=trimesh.Trimesh(vertices=positions,faces=tri,vertex_normals=n,visual=vis,process=False)
    scene=trimesh.Scene()
    scene.add_geometry(obj,geom_name="The Representative of Humanity",node_name="Elm")
    data=trimesh.exchange.gltf.export_glb(scene,include_normals=True)
    path.write_bytes(data)
    print(path,len(data),'bytes')
    assert b'COLOR_0' in data[:10000] and b'NORMAL' in data[:10000]


def present(shape,target,stem,tolerance,ao,glb=False):
    t=time.perf_counter()
    reduced=max(shape.simplify(tolerance).decompose(),key=lambda a:a.volume())
    assert not reduced.is_empty() and reduced.volume()>.999*shape.volume()
    v,f,c,_=weld(reduced)
    print(stem,len(f),'faces, volume',round(reduced.volume(),4),'m3')
    idx,tri,n=split_normals(v,f,25.8)
    info=dress(v,c)[idx]
    pos=v[idx]
    sc=study.Bench(pos,tri,n,info)
    vis=sc.ao(ao)
    packed=np.c_[vis,info[:,0]-.5,.5+.5*info[:,2],info[:,1]]
    write_mesh(target/(stem+'.meshbin'),pos,tri,n,np.clip(packed,0.,1.))
    print(len(n),'cut vertices, span',np.ptp(pos,axis=0),'%.1fs'%(time.perf_counter()-t))
    if glb:
        exchange(target/'Representative.glb',pos,tri,n,np.c_[info,vis])
    return reduced


if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('destination',type=Path)
    ap.add_argument('--stock',type=Path)
    op=ap.parse_args()
    dest=op.destination
    dest.mkdir(exist_ok=True,parents=True)
    source=np.load(op.stock or dest.parent/'bodygame'/'block.npz')
    v,f,c=source['v'],source['f'],source['c']
    hew(v,f,c)
    group=manifold(v,f,c)
    print(group.status(),group.volume())
    close=present(group,dest,'close',.001471,195,True)
    present(close,dest,'distant',.0135,182)
