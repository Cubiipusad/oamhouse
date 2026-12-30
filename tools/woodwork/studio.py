"""Build a metre-scale sculpture study for Blender 4.2 or newer, in background.

blender -b --factory-startup --python-exit-code 1 -P tools/woodwork/studio.py -- DIR OUT
DIR contains surface.npz, with the grain atlas at ../group/elm.png.
All geometry is made offline. The finished .blend has no scripts or linked assets.
"""
from pathlib import Path
from math import radians,sin,cos,pi
import numpy as np
import argparse
import sys
import time
import bpy
from mathutils import Vector

TITLE='The Representative of Humanity'
ELM='Elm  /  growth and surface'
COLOUR='Heartwood'
CAMERAS=[
    # position in model coordinates, aim point, vertical field at subject
    ('01   Full group', (1.93,5.22,23.75),(.21,4.89,.0),11.35),
    ('02   Elevation', (0,4.85,25.),(.19,4.85,0),10.77),
    ('03   From the left', (-15.17,4.25,18.66),(-.082,4.833,-.08),11.334),
    ('04   The gesture', (2.54,5.91,10.75),(.683,5.595,.673),4.73),
    ('05   Asymmetry', (1.516,6.47,4.93),(.578,6.485,.745),.753),
    ('06   At the threshold', (-1.774,6.521,1.129),(.543,6.522,.788),.792),
    ('07   The watchful face', (-2.165,7.412,6.431),(-1.382,8.403,.151),2.217),
    ('08   Wing and fall', (5.431,5.721,7.305),(1.842,7.245,.18),3.641),
    ('09   In the rock', (-.193,1.391,8.561),(-.041,1.722,.275),5.38),
    ('10   The left group', (-2.54,5.426,8.281),(-.99,6.39,.232),4.911),
    ('11   Right flank', (17.552,4.996,8.557),(.059,4.892,.134),11.66),
    ('12   The uplifted hand', (.274,6.89,3.715),(1.292,7.267,.868),.712),
]
SECTION_NAMES={
    1:'Core of the elm',2:'Banks of rock',3:'Folded terrace',4:'Arch and sole',
    10:'The Representative  /  gesture and robe',11:'The Representative  /  face',
    21:'Lucifer at the left',22:'Cupped robe',23:'Folding wings',24:'Ahriman at the left',
    25:'Outreach and keel',30:'Overhanging beam',31:'Spirit of World Humour',32:'Watching hands',
    40:'Broken wing',41:'Inverted ribs',42:'The falling Lucifer',43:'The two grasps',
    51:'Fluted wing',52:'Upturned face',53:'Ahriman in the rock',54:'Claws and joints',55:'Veins'
}


def pos(v):
    return Vector((v[0],-v[2],v[1]))


def new(col,name,data):
    o=bpy.data.objects.new(name,data)
    col.objects.link(o)
    return o


def collection(scene,label):
    c=bpy.data.collections.new(label)
    scene.collection.children.link(c)
    return c


def elm(path):
    """The grain map is a data image. R is tonality, G and B are two
    widths of gouge and A is the short fibre broken by the tool edge."""
    material=bpy.data.materials.new(ELM)
    material.diffuse_color=(.491,.241,.089,1.)
    material.use_nodes=True
    material.roughness=.55
    nt=material.node_tree
    nt.nodes.clear()
    def node(key,name,x,y):
        obj=nt.nodes.new("ShaderNode"+key)
        obj.location=(x,y)
        obj.name=obj.label=name
        obj.width=177
        return obj
    def link(a,b):nt.links.new(a,b)
    def op(name,x,y,kind,u,v):
        n=node('Math',name,x,y)
        n.operation=kind
        for inp,val in zip(n.inputs,(u,v)):
            if isinstance(val,(int,float)):
                inp.default_value=val
            else:link(val,inp)
        return n.outputs[0]
    output=node('OutputMaterial','Surface',1170,570)
    shader=node('BsdfPrincipled','Oil on elm',871,570)
    shader.inputs['Specular IOR Level'].default_value=.278
    shader.inputs['Roughness'].default_value=.564
    shader.inputs['IOR'].default_value=1.48
    link(shader.outputs[0],output.inputs[0])
    pigment=node('VertexColor','Stain and plane',-839,846)
    pigment.layer_name=COLOUR
    image=bpy.data.images.load(str(path))
    image.colorspace_settings.name='Non-Color'
    image.alpha_mode='CHANNEL_PACKED'
    image.name='Elm  /  growth, gouges and torn fibre'
    image.pack()
    # File name is for the optional Unpack operation. No external path is
    # needed on the recipient's machine.
    image.filepath_raw='//elm-cut.png'
    coords=node('TexCoord','Local metres',-1531,153)
    mapnode=node('VectorMath','Width  /  1.53 m',-1306,151)
    mapnode.operation='SCALE'
    mapnode.inputs['Scale'].default_value=1/1.53
    link(coords.outputs['Object'],mapnode.inputs[0])
    tex=node('TexImage','Cut and fibre',-1086,148)
    tex.projection='BOX'
    tex.projection_blend=.422
    tex.extension='REPEAT'
    tex.interpolation='Linear'
    tex.image=image
    link(mapnode.outputs[0],tex.inputs[0])
    channel=node('SeparateColor','Three surfaces',-852,157)
    channel.mode='RGB'
    link(tex.outputs[0],channel.inputs[0])
    r,g,b=channel.outputs
    a=tex.outputs[1]
    rings=op("Growth rings",-575,563,'MULTIPLY',r,.78)
    grain=op("Elongated pores",-575,390,'MULTIPLY',a,.32)
    level=op("Early and late wood",-322,590,'ADD',rings,grain)
    tint=op("Honey ground",-91,625,'ADD',level,.44)
    # Combine the point data with directional fibres. This is independent
    # of all lights and works in another scene after appending the object.
    wood=node('MixRGB','End and long grain',490,670)
    wood.blend_type='MULTIPLY'
    wood.inputs[0].default_value=1.
    link(pigment.outputs[0],wood.inputs[1])
    link(tint,wood.inputs[2])
    link(wood.outputs[0],shader.inputs[0])
    rough=op('Planing',-307,832,'MULTIPLY',pigment.outputs[1],.189)
    link(op('Soft lustre',173,855,'ADD',rough,.403),shader.inputs['Roughness'])
    fine=op('No. 4 sweep',-565,144,'MULTIPLY',g,.61)
    wide=op('No. 7 sweep',-565,-32,'MULTIPLY',b,.41)
    cut=op('Follow the gouge',-335,83,'ADD',fine,wide)
    fibre=op('Fibre',-563,-212,'MULTIPLY',a,.105)
    cut=op('Broken edge',-92,32,'ADD',cut,fibre)
    amt=op('Pressure',-313,310,'MULTIPLY',pigment.outputs[1],.571)
    amt=op('Fine cuts',-93,266,'ADD',amt,.466)
    bump=node('Bump','Relief  /  tool pressure',483,218)
    bump.inputs['Distance'].default_value=.0275
    link(amt,bump.inputs[0])
    link(cut,bump.inputs['Height'])
    link(bump.outputs[0],shader.inputs['Normal'])
    return material


def sculpture(scene,source):
    col=collection(scene,'01    Elm')
    data=np.load(source/'surface.npz')
    p=data['v']
    f=np.ascontiguousarray(data['f'],np.int32)
    vertices=np.ascontiguousarray(p[:,[0,2,1]]*[1.,-1.,1.],np.float32)
    assert len(vertices)>1000000 and np.isfinite(vertices).all()
    mesh=bpy.data.meshes.new('Elm  /  continuous carving')
    mesh.vertices.add(len(vertices))
    mesh.vertices.foreach_set('co',vertices.ravel())
    mesh.loops.add(f.size)
    mesh.loops.foreach_set('vertex_index',f.ravel())
    mesh.polygons.add(len(f))
    mesh.polygons.foreach_set('loop_start',np.arange(len(f),dtype=np.int32)*3)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=np.bool_))
    mesh.update(calc_edges=True)
    assert not mesh.validate(verbose=False,clean_customdata=False)
    mesh.set_sharp_from_angle(angle=radians(30.))
    obj=new(col,TITLE,mesh)
    rgba=np.ascontiguousarray(np.c_[data['rgb'],data['c'][:,1]],np.float32)
    col_layer=mesh.color_attributes.new(name=COLOUR,type='FLOAT_COLOR',domain='POINT')
    col_layer.data.foreach_set("color",rgba.ravel())
    mesh.color_attributes.active_color=col_layer
    labels=data['labels']
    assert set(np.unique(labels))==set(SECTION_NAMES)
    for i,label in SECTION_NAMES.items():
        group=obj.vertex_groups.new(name='%02d    %s'%(i,label))
        group.add(np.flatnonzero(labels==i).tolist(),1.,'REPLACE')
    obj.vertex_groups.active_index=4
    obj.data.materials.append(elm(source.parent/'group'/'elm.png'))
    obj['Original']='Rudolf Steiner and Edith Maryon  /  carved elm'
    obj['Study']='OAM House  /  photographic reconstruction, with inferred depths and back'
    obj['Units']='1 Blender unit = 1 metre. Origin on the bearing plane.'
    obj['Surface']='Heartwood point colour carries hue and broad tone. Alpha controls tool pressure.'
    obj['Selection']='23 vertex groups within a single connected surface'
    print('Carved sculpture',len(vertices),'vertices,',len(f),'triangles',flush=True)
    return obj

def environment(scene):
    stage=collection(scene,'02    Sweep')
    lights=collection(scene,'03    Studio lighting')
    camset=collection(scene,'04    Studies')
    coords=[(-21.,0.),(1.6,0.)]+[(1.6+2.5*sin(k*pi/40.),2.5*(1.-cos(k*pi/40.))) for k in range(1,21)]
    coords+=[(4.1,24.)]
    outline=[(x,y,z-.0025) for y,z in coords for x in (-46.,46.)]
    sweep=bpy.data.meshes.new("Seamless surround")
    sweep.from_pydata(outline,[],[(i,i+1,i+3,i+2) for i in range(0,len(outline)-2,2)])
    for f in sweep.polygons:f.use_smooth=True
    brow=new(stage,'Graphite backdrop',sweep)
    brow.hide_select=True
    mat=bpy.data.materials.new('Slate')
    mat.diffuse_color=(.034,.030,.026,1.)
    mat.use_nodes=True
    surface=mat.node_tree.nodes.get('Principled BSDF')
    surface.inputs[0].default_value=mat.diffuse_color
    surface.inputs['Roughness'].default_value=.778
    surface.inputs['Specular IOR Level'].default_value=.154
    brow.data.materials.append(mat)
    def area(name,origin,target,size,power,rgb,second=0):
        lamp=bpy.data.lights.new(name,'AREA')
        lamp.energy=power
        lamp.shape='DISK'
        lamp.size=size
        lamp.color=rgb
        if second:
            lamp.shape='RECTANGLE'
            lamp.size_y=second
        o=new(lights,name,lamp)
        o.location=pos(origin)
        o.rotation_euler=(pos(target)-o.location).to_track_quat('-Z','Y').to_euler()
    area('Left window',(-5.71,10.838,3.76),(.11,4.49,.347),2.631,1431,(1.,.91,.81),3.681)
    area('Right return',(6.946,7.064,5.785),(.2,4.164,.51),3.16,546,(.81,.88,1.),5.23)
    area('Top light',(2.51,12.61,1.009),(-.14,6.79,.14),2.79,921,(1.,.86,.73))
    area('Cave',(-2.91,2.319,4.361),(-.109,.95,-.311),2.19,232,(.945,.91,.846),1.645)
    area('Rock raking light',(1.18,2.476,2.12),(-.59,1.863,-.327),1.033,59,(1.,.916,.839),.973)
    area('Rim',(4.255,7.161,-2.419),(.381,6.157,-.114),1.62,641,(.97,.89,.79),6.20)
    area('Left edge',(-3.93,5.176,-2.663),(-.817,4.06,.37),1.46,492,(.84,.893,1.),7.07)
    area('Backdrop',(-.211,5.923,-2.213),(.091,4.793,-4.08),8.21,73,(.97,.85,.68),6.401)
    scene.world=bpy.data.worlds.new('Soft reflections')
    scene.world.use_nodes=True
    bk=scene.world.node_tree.nodes.get('Background')
    bk.inputs[0].default_value=(.217,.211,.206,1.)
    bk.inputs[1].default_value=.197
    for i,(name,eye,goal,span) in enumerate(CAMERAS):
        lens=bpy.data.cameras.new(name)
        lens.sensor_fit='VERTICAL'
        lens.sensor_height=36.
        lens.display_size=.25
        obj=new(camset,name,lens)
        obj.location=pos(eye)
        vec=pos(goal)-obj.location
        obj.rotation_euler=vec.to_track_quat('-Z','Y').to_euler()
        lens.dof.focus_distance=vec.length
        lens.lens=36.*vec.length/span
        if i==1:
            lens.type='ORTHO'
            lens.ortho_scale=span
        key=scene.timeline_markers.new(name,frame=i+1)
        key.camera=obj
        if i==0:scene.camera=obj
    scene.frame_start=1
    scene.frame_end=len(CAMERAS)
    scene.frame_set(1)
    scene.unit_settings.system='METRIC'
    scene.unit_settings.length_unit='METERS'
    scene.render.engine='CYCLES'
    scene.cycles.samples=64
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=4
    scene.cycles.diffuse_bounces=2
    scene.cycles.glossy_bounces=2
    scene.cycles.use_adaptive_sampling=True
    scene.cycles.adaptive_threshold=.02
    scene.cycles.sample_clamp_indirect=3.7
    scene.render.resolution_x=1600
    scene.render.resolution_y=2340
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.view_settings.exposure=-.933
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGB'
    scene.render.filepath='//Studies/Elm '
    for ob in [brow,*lights.objects,*camset.objects]:
        ob.hide_set(True)


def display(obj):
    for sc in bpy.data.screens:
        for area in sc.areas:
            if area.type!='VIEW_3D':continue
            space=area.spaces.active
            space.shading.type='SOLID'
            space.shading.light='STUDIO'
            space.shading.color_type='VERTEX'
            space.shading.show_cavity=True
            space.shading.cavity_type='BOTH'
            space.shading.cavity_ridge_factor=.73
            space.shading.cavity_valley_factor=1.28
            space.shading.show_specular_highlight=False
            space.shading.background_type='VIEWPORT'
            space.shading.background_color=(.033,.028,.027)
            space.overlay.show_overlays=False
            space.lens=67.
            region=space.region_3d
            region.view_location=(.16,0,4.82)
            region.view_rotation=(pos((.14,4.72,.0))-pos((3.455,5.365,24.47))).to_track_quat('-Z','Y')
            region.view_distance=23.09
            region.view_perspective='PERSP'
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    notes=bpy.data.texts.new("About this study")
    notes.write("""THE REPRESENTATIVE OF HUMANITY
Rudolf Steiner and Edith Maryon · Elm · Dornach

OAM House · First Goetheanum · study from photographs
A reconstruction of the surviving carving in the position intended for it.
The full group was never installed in the first building.

Orbit the selected object to examine the timber. All 23 named selections
belong to one mesh. The growth, tool and fibre map is packed in this file.
All 12 cameras are on the timeline. Change frame and press F12 for a study.
The backdrop, cameras and softboxes are hidden in the modelling viewport.
To inspect them use Alt H in Object Mode.

The origin is at floor level. The height of 9.70 m includes the wooden sole.
Views were compared to historical plates, present-day photographs, and
conservation details. Depth, the reverse, hidden areas, and the paths of
individual tools are interpretations. See the accompanying notes for sources.
""")


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('source',type=Path)
    ap.add_argument('out',type=Path)
    op=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    start=time.perf_counter()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name='The Representative of Humanity'
    obj=sculpture(scene,op.source.resolve())
    environment(scene)
    display(obj)
    bpy.context.preferences.filepaths.save_version=0
    op.out.parent.mkdir(parents=True,exist_ok=True)
    assert bpy.ops.wm.save_as_mainfile(filepath=str(op.out.resolve()),compress=True,
        relative_remap=False)=={'FINISHED'}
    print('Saved',op.out,'in %.2fs'%(time.perf_counter()-start))


if __name__=='__main__':main()
