extends Node
## Fixed cameras on the visitor side of the entrance. No recording or network access.
const VIEWS=[
	["Arrival",Vector3(-3.591,5.312,26.923),Vector3(.64,1.743,18.28)],
	["Screening",Vector3(-2.535,3.112,16.671),Vector3(.599,1.295,12.283)],
	["Reception",Vector3(-3.904,4.625,6.632),Vector3(1.197,1.163,-.452)]]
var vp:SubViewport
var lens:Camera3D
var game
var index=0
var count=0.
var caption
func attach(h):
	game=h
	var room=game.site.parts.guard
	if DisplayServer.get_name()=="headless":return
	vp=SubViewport.new()
	vp.size=Vector2i(800,450)
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.world_3d=get_viewport().world_3d
	add_child(vp)
	lens=Camera3D.new()
	vp.add_child(lens)
	lens.fov=74.
	lens.near=.142
	lens.far=39.
	lens.cull_mask=1|2|4
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=vp.get_texture()
	var picture=MeshInstance3D.new()
	room.add_child(picture)
	picture.mesh=QuadMesh.new()
	picture.mesh.size=Vector2(4.095,2.303)
	picture.material_override=m
	picture.layers=8
	picture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.position=room.get_meta("camera_panel")
	caption=Label3D.new()
	caption.position=picture.position+Vector3(0,-1.276,.013)
	caption.font=preload("res://build.gd").sign_face(.104,565)
	caption.font_size=84
	caption.pixel_size=.00154
	caption.modulate=Color("36302b")
	caption.outline_size=0
	room.add_child(caption)
	set_camera(0)

func set_camera(i):
	index=posmod(i,VIEWS.size())
	if lens:
		lens.position=VIEWS[index][1]
		lens.look_at(VIEWS[index][2])
		caption.text=VIEWS[index][0].to_upper()
		count=0.
	return VIEWS[index][0]

func _process(dt):
	if not vp or game.where!="guard":return
	count-=dt
	if count<=0:
		count=.106
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
