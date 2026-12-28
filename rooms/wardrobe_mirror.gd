extends Node
## Planar dressing mirror. The camera's projection plane stays on the glass.
## Its position follows the eye through reflection, without changing the plane
## when the visitor turns. The crystal is excluded from the owner's eye alone.

const Actor=preload("res://rooms/wardrobe_actor.gd")
const PREFS="user://identity.cfg"
const SILVER=17
const PERSONAL=18
const WIDTH=4.20
const HEIGHT=2.85
const PLANE=Vector3(0,1.504,-3.094)
const TONES=["f4e2cb","216164","8f313f","756e64"]
const BAYS=[4,5,6,0]
const BAY_NAMES=["Cascade","Mantle","Sash","Archive"]

var choice=Actor.FIRST
var looks=Actor.Fold.DEFAULTS.duplicate(true)
var fitting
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
var prime_glass=false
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
	# Keep the exact glass aspect and avoid supersampling the entire mirror
	# on smaller displays. A fixed allocation survives door and look changes.
	var units=clampi(roundi(float(get_window().size.y)/19.),32,48)
	window.size=Vector2i(28,19)*units
	window.use_occlusion_culling=true
	window.world_3d=get_viewport().world_3d
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	# The House uses an MSAA viewport. Give the reflected eye multisample
	# buffers too. A single-sample target was blacking out the main image
	# on the intervening frames between the opposite theatre camera's updates.
	window.msaa_3d=Viewport.MSAA_2X
	window.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	add_child(window)
	reflected=Camera3D.new()
	reflected.name="Reversed eye"
	reflected.set_cull_mask_value(SILVER,false)
	reflected.set_cull_mask_value(20,false) # A private desktop never reflects.
	reflected.keep_aspect=Camera3D.KEEP_HEIGHT
	window.add_child(reflected)
	prime_glass=true
	var finish=StandardMaterial3D.new()
	finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.albedo_texture=window.get_texture()
	finish.albedo_color=Color(1.044,1.078,1.115)
	finish.uv1_offset=Vector3(1.,0.,0.)
	finish.uv1_scale=Vector3(-1.,1.,1.)
	finish.texture_repeat=false
	glass.material_override=finish
	# Tone mapping and screen-space reflection happen in the primary viewport.
	var scene=room.get_world_3d().environment
	if scene:
		var env=scene.duplicate()
		env.ssr_enabled=false
		env.ssil_enabled=false
		env.ssao_enabled=false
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
		actor.name="Local figure"
		room.get_parent().add_child(actor)
	if not automated:
		var settings=ConfigFile.new()
		if settings.load(PREFS)==OK:
			var which=settings.get_value("person","selection",Actor.FIRST)
			if which is int and which>=0 and which<Actor.LABELS.size():choice=which
			for i in looks.size():
				looks[i]=Actor.Fold.validate(i,settings.get_value("patterns",str(i),Actor.Fold.DEFAULTS[i]))
	_try_on(choice)
	_restore_previews()
	tick(0.)
	return self

func label():
	return Actor.LABELS[choice]

func hint():
	return label()+"       ·       Q / E    Change look       ·       F    Tailor"

func tailoring():
	return is_instance_valid(fitting) and fitting.visible

func tailor_input(event,ui):
	if tailoring():return fitting.handle(event)
	if event is InputEventKey and event.pressed and not event.echo:
		var k=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_F and can_change():
			if not fitting:
				fitting=preload("res://rooms/wardrobe_panel.gd").new()
				ui.add_child(fitting)
				fitting.attach(ui.game)
			fitting.begin(self,ui)
			return true
	return false

func can_change():
	if not is_instance_valid(visitor) or visitor.seated or not room.is_visible_in_tree():return false
	var pos=room.to_local(visitor.global_position)
	if absf(pos.x)>2.941 or pos.z>2.41 or pos.z<PLANE.z or pos.y<-.35 or pos.y>1.8:return false
	if absf(pos.x)>1.81 and pos.z>1.421:return false
	var forward=room.global_basis.inverse()*(-visitor.global_basis.z)
	return forward.z<-.36

func cycle(direction:int):
	if not actor:return label()
	_try_on(posmod(choice+direction,Actor.LABELS.size()))
	_remember()
	return label()

func _try_on(index):
	choice=index
	actor.fit(choice,1<<(PERSONAL-1))
	if choice>=Actor.FIRST:actor.folded.dress(looks[choice-Actor.FIRST])
	_show_selection()

func _restore_previews():
	for i in mini(looks.size(),previews.size()):previews[i].folded.dress(looks[i])

func _remember():
	if not automated:
		var settings=ConfigFile.new()
		settings.set_value("person","selection",choice)
		for i in looks.size():settings.set_value("patterns",str(i),looks[i])
		var result=settings.save(PREFS)
		if result!=OK:
			push_warning("Could not save the appearance")
			return false
	changed.emit(choice)
	return true

func bay():
	return choice-Actor.FIRST if choice>=Actor.FIRST else 3

func _show_selection():
	if nameplate:nameplate.text=label().to_upper()
	highlight=1.
	if not previews.is_empty() and choice<Actor.FIRST:
		previews.back().preview(0.,choice,true)
	if previews.size()>bay() and choice>=Actor.FIRST:
		previews[bay()].folded.dress(looks[bay()])
	for i in swatches.size():
		var marker=swatches[i]
		marker.emission_enabled=i==bay()
		marker.emission=Color("f8dea6")
		marker.emission_energy_multiplier=1.3 if i==bay() else 0.

func tick(dt:float):
	if not is_instance_valid(visitor) or not actor:return
	var base=visitor.resting if visitor.seated else visitor.global_position
	var speed=Vector3.ZERO if visitor.seated else visitor.velocity
	var airborne=not visitor.is_on_floor() and absf(speed.y)>1.1
	if tailoring():
		if window:window.render_target_update_mode=SubViewport.UPDATE_DISABLED
		fitting.show_pose(dt)
	else:
		var yaw=visitor.resting_yaw if visitor.seated else visitor.global_rotation.y
		var glance=angle_difference(yaw,visitor.global_rotation.y)
		actor.pose(dt,base,yaw,visitor.pitch,speed,visitor.seated,airborne,glance)
	if highlight>0.:
		highlight=maxf(0.,highlight-dt*1.65)
		if bay()<swatches.size():swatches[bay()].emission_energy_multiplier=1.24+1.16*highlight
	if not tailoring():_reflect(visitor.eye)

func _process(dt):
	if prime_glass:
		# The glass needs its own MSAA target and shader pipelines. Warm
		# them once during construction, away from the first fitting.
		prime_glass=false
		if window.render_target_update_mode==SubViewport.UPDATE_DISABLED:
			reflected.global_transform=room.global_transform*Transform3D(Basis(Vector3.UP,PI),PLANE-Vector3.BACK*4.)
			reflected.set_frustum(HEIGHT,Vector2.ZERO,4.,35.)
			window.render_target_update_mode=SubViewport.UPDATE_ONCE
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
	# Outside the room the reflection is bounded by the doorway.
	# Project both outer edges of the glass through the opposite jamb.
	var doorway=3.5-PLANE.z
	var blocked=local.z>doorway and absf(local.x)>1.72+(WIDTH*.5+1.72)*(local.z/doorway-1.)
	if blocked or local.z<=.09 or local.z>13.2 or absf(local.x)>6.5 or absf(local.y)>3.2:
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
