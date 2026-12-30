extends Node
## Physical display endpoints, shared publications and local desk screens.
## A publication is public. Private work stays on a separate camera layer.
const Profiles=preload("res://interface/station_profile.gd")
signal room_entered(room_id:String)
signal display_changed(key:String)
var screens:Dictionary={}
var room_id=""
var stations={}
var by_room={}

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
			_index(key,anchor)
		if id=="keynote" and room.has_meta("theatre"):
			var desk=room.get_meta("theatre")
			if desk.scenery and desk.scenery[0].has_meta("speaker_display"):
				var cart=desk.scenery[0]
				var anchor=Marker3D.new()
				cart.add_child(anchor)
				anchor.name="Lectern screen"
				anchor.transform=cart.get_meta("speaker_display")
				anchor.set_meta("room_id",id)
				anchor.set_meta("category","lectern")
				anchor.set_meta("face_size",Vector2(.468,.279))
				anchor.set_meta("endpoint","keynote/lectern/01")
				anchor.add_to_group("oam_displays")
				_index("keynote/lectern/01",anchor)

func _index(key,anchor):
	screens[key]=anchor
	if anchor.get_meta("category") not in ["desk","tablet","monitor","lectern","console"]:return
	anchor.set_meta("purpose",Profiles.mode(key))
	var id=anchor.get_meta("room_id")
	stations[key]=anchor
	if not by_room.has(id):by_room[id]=[]
	by_room[id].append(anchor)

func in_reach(key:String,p:Vector3,slack=0.) -> bool:
	var anchor=stations.get(key)
	if not anchor:return false
	# A host may be on another floor. Its camera culling cannot decide
	# whether a guest can use a desk. Check only the moving carriage itself.
	if key in ["keynote/lectern/01","cinema/tablet/01"] and not anchor.get_parent().visible:return false
	var q=anchor.to_local(p+Vector3.UP*1.42)
	return q.z>-.12-slack and q.length()<=2.34+slack

func nearest(id:String,eye:Camera3D):
	var best=1.0
	var found=""
	var facing=-eye.global_basis.z
	for anchor in by_room.get(id,[]):
		if not anchor.is_visible_in_tree():continue
		var ray=anchor.global_position-eye.global_position
		var dist=ray.length()
		if dist>.01 and dist<=2.335 and -ray.dot(anchor.global_basis.z)>-.03:
			var angle=facing.dot(ray/dist)
			if angle<(.979 if anchor.get_meta("category")=="console" else .939):continue
			var weight=(1.-angle)*4.93+dist*.14
			if weight<best:
				found=anchor.get_meta("endpoint")
				best=weight
	return found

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
