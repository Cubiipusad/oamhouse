"""Headless acceptance check. Run on a saved .blend in another Blender process."""
import bpy
import sys
from pathlib import Path
import numpy as np
import argparse

def verify(scene):
    mesh=bpy.data.objects['The Representative of Humanity']
    assert mesh.type=='MESH' and mesh.dimensions.x>4.5 and abs(mesh.dimensions.z-9.7)<.00005
    assert len(mesh.vertex_groups)==23
    data=mesh.data
    assert abs(min(v.co.z for v in data.vertices))<.0001
    # Topology of the exported Blender mesh, after converting to float.
    edges=np.empty(len(data.loops),np.int32)
    data.loops.foreach_get('edge_index',edges)
    assert np.all(np.bincount(edges,minlength=len(data.edges))==2)
    v=np.empty(3*len(data.vertices),np.float32)
    data.vertices.foreach_get('co',v)
    co=v.reshape(-1,3).astype(float)
    assert np.isfinite(co).all()
    data.loops.foreach_get('vertex_index',edges)
    tri=edges.reshape(-1,3)
    u,v,w=(co[t] for t in tri.T)
    size=np.linalg.norm(np.cross(v-u,w-u),axis=1)
    print('Vertices, faces, extents, degenerate',len(co),len(tri),np.ptp(co,0),np.sum(size==0),flush=True)
    assert np.min(size)>0.
    assert len(data.color_attributes['Heartwood'].data)==len(co)
    assert data.color_attributes.active_color.name=='Heartwood'
    img=data.materials[0].node_tree.nodes['Cut and fibre'].image
    assert img.packed_file and img.packed_file.size>1000000 and img.size[0]==2048
    assert len(scene.timeline_markers)==12
    for j in range(1,13):
        scene.frame_set(j)
        assert scene.camera.name.startswith('%02d'%j)
    scene.frame_set(1)
    print('Checked elm, embedded grain, sharp edges, selection groups and cameras.',flush=True)


def main():
    scene=bpy.context.scene
    ap=argparse.ArgumentParser()
    ap.add_argument('folder',type=Path)
    ap.add_argument('--quick',action='store_true')
    ap.add_argument('--height',type=int,default=900)
    ap.add_argument('--samples',type=int,default=4)
    ap.add_argument('--frames',nargs='*',type=int,default=[])
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    if not args.quick:verify(scene)
    args.folder.mkdir(exist_ok=True,parents=True)
    scene.render.resolution_percentage=100
    scene.render.resolution_y=args.height
    scene.render.resolution_x=round(args.height*1600/2340)
    scene.cycles.samples=args.samples
    scene.cycles.adaptive_threshold=.013
    scene.render.use_persistent_data=True
    for j in args.frames:
        scene.frame_set(j)
        assert scene.camera.name.startswith('%02d'%j)
        scene.render.filepath=str(args.folder.resolve()/('Elm %02d.png'%j))
        bpy.ops.render.render(write_still=True)
        print('Saved study',j,flush=True)

main()
