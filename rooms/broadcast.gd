extends Node
## A single in-world camera is shared by all the small relay monitors.
## It sees local and remote bodies but excludes the TVs and dressing mirror.
const TV_LAYER=16
const NAMES=["Wide","Lectern","Left","Right","Tracking"]
var preview_desk:=false
const KEYS=["wide","lectern","left","right","tracking"]
var room
var deck
var monitor:ShaderMaterial
var output:SubViewport
var eye:Camera3D
var mode=0
var age=0.0
var refresh=0.0
var screens=0
var drawn=0
var current=Vector3(0,7.68,3.24)
var aim=Vector3(0,6.43,-32.97)
var zoom=35.9
var enabled=false

func attach(hall):
	room=hall
	deck=room.get_meta("theatre")
	monitor=deck.monitors
	if not monitor:return
	monitor.set_shader_parameter("display_aspect",16./9.)
	for child in room.find_children("*","GeometryInstance3D",true,false):
		if child.material_override==monitor:
			child.layers=1<<(TV_LAYER-1)
			screens+=child.multimesh.instance_count if child is MultiMeshInstance3D else 1
	# Allocate the target and prime its render pipeline while the house is
	# loading. The first trip along the east corridor used to pay this cost.
	if screens>0 and room.is_inside_tree():
		_make_camera()
		if output:get_tree().process_frame.connect(_prime_stage,CONNECT_ONE_SHOT)

func _prime_stage():
	# The auditorium is normally culled while the front lobby loads. Render
	# one actual stage frame before the first visit, then return ownership
	# of visibility to the house's culler.
	if not is_instance_valid(room) or room.visible or enabled:return
	room.visible=true
	output.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if is_instance_valid(room):room.visible=false

func _make_camera():
	if output or DisplayServer.get_name()=="headless":return
	output=SubViewport.new()
	output.name="Stage relay"
	output.size=Vector2i(736,414)
	output.msaa_3d=Viewport.MSAA_2X
	output.use_occlusion_culling=true
	output.render_target_update_mode=SubViewport.UPDATE_ONCE
	output.world_3d=room.get_world_3d()
	add_child(output)
	eye=Camera3D.new()
	eye.near=.23
	eye.far=69.
	eye.set_cull_mask_value(TV_LAYER,false)
	eye.set_cull_mask_value(2,false) # The audience camera is always inside the bowl.
	eye.set_cull_mask_value(17,false)
	eye.set_cull_mask_value(20,false) # Private desktop surface.
	eye.current=true
	output.add_child(eye)
	eye.global_position=room.to_global(current)
	eye.look_at(room.to_global(aim))
	eye.fov=zoom
	monitor.set_shader_parameter("feed",output.get_texture())
	monitor.set_shader_parameter("show_feed",true)

func _exit_tree():
	if monitor and output:
		monitor.set_shader_parameter("show_feed",false)
		monitor.set_shader_parameter("feed",null)

func select(index:int):
	mode=clampi(index,0,NAMES.size()-1)
	age=0.
	refresh=0.

func tick(dt:float,feet:Vector3,preview:bool):
	preview=preview or preview_desk
	if not monitor:return
	var local=room.to_local(feet)
	var dx=absf(local.x)
	# Screen sight lines end at the auditorium walls. The west and east
	# promenades and mirror beyond the foyer used to run a second full
	# scene indefinitely because they also have local.z > 29.7.
	var within=dx<34.5 and local.z> -50.3 and local.z<50.35 and local.y>-.75 and local.y<35.
	var screen_near=within and (local.z>29.7 or (dx>19.7 and local.z< -24.) or dx>27.3 or (local.z>23.6 and local.y>12. and dx<8.))
	var active=room.is_visible_in_tree() and (preview or screen_near)
	if not active:
		if enabled and output:output.render_target_update_mode=SubViewport.UPDATE_DISABLED
		enabled=false
		return
	_make_camera()
	age+=dt
	refresh-=dt
	var speaker=Vector3(deck.travel.point.x,2.41,deck.travel.point.y)
	var origin=Vector3(0,7.68,3.24)
	var target=Vector3(0,6.43,-32.97)
	var angle=35.9
	match mode:
		1:
			origin=Vector3(speaker.x*.642,4.09,-8.917)
			target=speaker
			angle=12.44-2.8*(1.-deck.apron_position)
		2,3:
			var s=-1. if mode==2 else 1.
			origin=Vector3(s*18.5,6.52,-7.7)
			target=Vector3(-s*1.88,4.74,-31.398)
			angle=32.35
		4:
			var arc=sin(age*.181)
			origin=Vector3(13.2*arc,6.35+cos(age*.181)*1.233,-1.03)
			target=Vector3(0,4.09,-32.) if deck.staging_index!=1 else speaker.lerp(Vector3(0,4.68,-32.),.417)
			angle=22.+cos(age*.128)*2.1
	var weight=(1.-exp(-dt*3.)) if enabled else 1.
	# Keep a continuous dolly path when the director changes cameras.
	current=current.lerp(origin,weight)
	aim=aim.lerp(target,weight)
	zoom=lerpf(zoom,angle,weight)
	if not enabled:refresh=.0
	enabled=true
	if not eye or refresh>.0:return
	refresh=1./(20.0 if preview or mode==4 else 15.)
	eye.global_position=room.to_global(current)
	eye.look_at(room.to_global(aim))
	eye.fov=zoom
	output.render_target_update_mode=SubViewport.UPDATE_ONCE
	drawn+=1
