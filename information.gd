extends Node
## Offline display endpoints. The project never opens a data connection.
## A future adapter can publish any Texture2D, including a live SubViewportTexture.
signal room_entered(room_id:String)
signal display_changed(key:String)
var screens:Dictionary={}
var room_id=""

func register(site):
	name="Displays"
	for id in site.parts:
		var room=site.parts[id]
		var n={}
		for item in room.terminals:
			var kind=item[2]
			n[kind]=n.get(kind,0)+1
			var key="%s/%s/%02d"%[id,kind,n[kind]]
			var anchor=Marker3D.new()
			anchor.name=kind+"_%02d"%n[kind]
			anchor.transform=item[0]
			room.add_child(anchor)
			anchor.add_to_group("oam_displays")
			anchor.set_meta("endpoint",key)
			anchor.set_meta("category",kind)
			anchor.set_meta("room_id",id)
			anchor.set_meta("face_size",item[3] if item.size()>=4 else Vector2.ZERO)
			if kind=="panorama":anchor.set_meta("surface",item[4])
			screens[key]=anchor

func enter(id):
	if room_id!=id:
		room_id=id
		room_entered.emit(id)

func list_screens(room=""):
	var result=PackedStringArray()
	for key in screens:
		if room.is_empty() or key.get_slice("/",0)==room:result.append(key)
	return result

func publish(key:String,texture:Texture2D) -> bool:
	if not screens.has(key):return false
	var anchor=screens[key]
	if anchor.has_meta("surface"):
		var surface=anchor.get_meta("surface")
		surface.set_shader_parameter("feed",texture)
		surface.set_shader_parameter("show_feed",texture!=null)
		display_changed.emit(key)
		return true
	var size=anchor.get_meta("face_size")
	if size==Vector2.ZERO:return false
	var plane=anchor.get_node_or_null("Feed")
	if texture==null:
		if plane:
			anchor.remove_child(plane)
			plane.queue_free()
	elif not plane:
		plane=MeshInstance3D.new()
		plane.name="Feed"
		plane.mesh=QuadMesh.new()
		plane.mesh.size=size
		plane.position.z=.003
		var face=StandardMaterial3D.new()
		face.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		face.albedo_texture=texture
		plane.material_override=face
		plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.add_child(plane)
	else:
		plane.material_override.albedo_texture=texture
	display_changed.emit(key)
	return true
