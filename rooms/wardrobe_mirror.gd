extends Node
## Planar dressing mirror. The camera's projection plane stays on the glass.
## Its position follows the eye through reflection, without changing the plane
## when the visitor turns. Only that camera sees the first-person body.

const Actor=preload("res://rooms/wardrobe_actor.gd")
const PREFS="user://identity.cfg"
const SILVER=17
const PERSONAL=18
const WIDTH=4.20
const HEIGHT=2.85
const PLANE=Vector3(0,1.504,-3.094)
const TONES=["e6d5b6","444651","597775","bfaa86"]

var choice=0
var room:Node3D
var actor
var visitor
var automated=false
var glass:MeshInstance3D
var window:SubViewport
var reflected:Camera3D
var nameplate:Label3D
var swatches=[]
var previews=[]
var highlight=0.
signal changed(index:int)

func install(space):
	name="Mirror"
	room=space
	space.add_child(self)
	space.set_meta("mirror",self)
	glass=MeshInstance3D.new()
	glass.name="Silver"
	glass.mesh=QuadMesh.new()
	glass.mesh.size=Vector2(WIDTH,HEIGHT)
	glass.position=PLANE
	glass.layers=1<<(SILVER-1)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(glass)
	if DisplayServer.get_name()=="headless":return
	window=SubViewport.new()
	window.name="Looking glass"
	window.size=Vector2i(1344,912)
	window.world_3d=get_viewport().world_3d
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	window.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	add_child(window)
	reflected=Camera3D.new()
	reflected.name="Reversed eye"
	reflected.set_cull_mask_value(SILVER,false)
	reflected.keep_aspect=Camera3D.KEEP_HEIGHT
	window.add_child(reflected)
	var finish=StandardMaterial3D.new()
	finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.albedo_texture=window.get_texture()
	finish.albedo_color=Color(1.044,1.078,1.115)
	finish.uv1_offset=Vector3(1.,0.,0.)
	finish.uv1_scale=Vector3(-1.,1.,1.)
	finish.texture_repeat=false
	glass.material_override=finish
	# One tone mapping pass, in the player's viewport. Avoid a second expensive
	# screen-space reflection and its recursion artefacts on the room's tile.
	var scene=room.get_world_3d().environment
	if scene:
		var env=scene.duplicate()
		env.ssr_enabled=false
		env.ssil_enabled=false
		env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure=1.
		env.adjustment_enabled=false
		env.glow_enabled=false
		reflected.environment=env

func bind(player,test=false):
	visitor=player
	automated=test
	visitor.eye.set_cull_mask_value(PERSONAL,false)
	if not actor:
		actor=Actor.new()
		actor.name="Local companion"
		room.get_parent().add_child(actor)
	if not automated:
		var settings=ConfigFile.new()
		if settings.load(PREFS)==OK:
			var which=settings.get_value("person","selection",0)
			if which is int:choice=clampi(which,0,Actor.LABELS.size()-1)
	actor.fit(choice,1<<(PERSONAL-1))
	_show_selection()
	tick(0.)
	return self

func label():
	return Actor.LABELS[choice]

func can_change():
	if not is_instance_valid(visitor) or visitor.seated or not room.is_visible_in_tree():return false
	var pos=room.to_local(visitor.global_position)
	if absf(pos.x)>2.941 or pos.z>2.41 or pos.z<PLANE.z or pos.y<-.35 or pos.y>1.8:return false
	if absf(pos.x)>1.81 and pos.z>1.421:return false
	var forward=room.global_basis.inverse()*(-visitor.global_basis.z)
	return forward.z<-.36

func cycle(direction:int):
	if not actor:return label()
	choice=posmod(choice+direction,Actor.LABELS.size())
	actor.fit(choice,1<<(PERSONAL-1))
	_show_selection()
	if not automated:
		var settings=ConfigFile.new()
		settings.set_value("person","selection",choice)
		var result=settings.save(PREFS)
		if result!=OK:push_warning("Could not save the appearance")
	changed.emit(choice)
	return label()

func _show_selection():
	if nameplate:nameplate.text=label().to_upper()
	highlight=1.
	for i in swatches.size():
		var marker=swatches[i]
		marker.emission_enabled=i==choice
		marker.emission=Color("f8dea6")
		marker.emission_energy_multiplier=1.3 if i==choice else 0.

func tick(dt:float):
	if not is_instance_valid(visitor) or not actor:return
	var base=visitor.resting if visitor.seated else visitor.global_position
	var speed=Vector3.ZERO if visitor.seated else visitor.velocity
	var airborne=not visitor.is_on_floor() and absf(speed.y)>1.1
	actor.pose(dt,base,visitor.global_rotation.y,visitor.pitch,speed,visitor.seated,airborne)
	if highlight>0.:
		highlight=maxf(0.,highlight-dt*1.65)
		if choice<swatches.size():swatches[choice].emission_energy_multiplier=1.24+1.16*highlight
	_reflect(visitor.eye)

func _process(dt):
	if room.is_visible_in_tree() and (not visitor or room.global_position.distance_squared_to(visitor.global_position)<107.):
		for specimen in previews:
			specimen.preview(dt,specimen.selection,specimen.selection==choice)
	# Also work in architectural reviews that supply a standalone camera.
	if not visitor and reflected and is_inside_tree():
		var eye=get_viewport().get_camera_3d()
		if eye:_reflect(eye)

func _reflect(eye:Camera3D):
	if not window:return
	if not room.is_visible_in_tree():
		window.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	var local=room.to_local(eye.global_position)-PLANE
	if local.z<=.09 or local.z>13.2 or absf(local.x)>6.5 or absf(local.y)>3.2:
		window.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	var position=PLANE+Vector3(local.x,local.y,-local.z)
	reflected.global_transform=room.global_transform*Transform3D(Basis(Vector3.UP,PI),position)
	# Crop the virtual eye to the visible polygon. Close to the mirror a face
	# can fill the screen, so drawing the entire wall would waste most pixels.
	var rect=_visible_glass(eye)
	if not rect.has_area():
		window.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	var source=room.get_world_3d().environment
	if source and reflected.environment:
		reflected.environment.ambient_light_energy=source.ambient_light_energy
		reflected.environment.ssao_enabled=source.ssao_enabled
	var centre=rect.get_center()
	var ratio=minf(1.,1.055*maxf(rect.size.x/WIDTH,rect.size.y/HEIGHT))
	ratio=maxf(.065,ratio)
	var offset=Vector2(centre.x,-centre.y)
	var surface=glass.material_override
	surface.uv1_scale=Vector3(-1./ratio,1./ratio,1.)
	surface.uv1_offset=Vector3(.5+(.5+centre.x/WIDTH)/ratio,.5+(-.5+centre.y/HEIGHT)/ratio,0)
	reflected.set_frustum(HEIGHT*ratio,Vector2(local.x,-local.y)-offset,local.z,local.z+34.)
	window.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _visible_glass(eye:Camera3D):
	var poly=[Vector3(-WIDTH,-HEIGHT,0)*.5,Vector3(WIDTH,-HEIGHT,0)*.5,
		Vector3(WIDTH,HEIGHT,0)*.5,Vector3(-WIDTH,HEIGHT,0)*.5]
	var inside=eye.global_position-eye.global_basis.z
	var transform=room.global_transform.translated_local(PLANE)
	for plane in eye.get_frustum():
		var dir=1. if plane.distance_to(inside)>0 else -1.
		var output=[]
		var a=poly.back()
		var da=plane.distance_to(transform*a)*dir
		for q in poly:
			var dq=plane.distance_to(transform*q)*dir
			if (da>0.)!=(dq>0.):output.append(a.lerp(q,da/(da-dq)))
			if dq>=0.:output.append(q)
			a=q
			da=dq
		poly=output
		if poly.size()<3:return Rect2()
	var bounds=Rect2(Vector2(poly[0].x,poly[0].y),Vector2.ZERO)
	for point in poly:bounds=bounds.expand(Vector2(point.x,point.y))
	return bounds
