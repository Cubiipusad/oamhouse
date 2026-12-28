extends Node3D
## The small monitor looks through the physical lens, into the shared world.
## Its camera only runs while someone is actually looking over the tripod.
const SCREEN_LAYER = 1 << 17
var tally: StandardMaterial3D
var display: StandardMaterial3D
var field: float
var monitor: SubViewport
var lens: Camera3D
var timer := 0.0
var active := false


func mount(unit, angle: float):
	unit.add_child(self)
	field = angle
	tally = unit.mat("ink").duplicate()
	unit.box(Vector3(0, 0.167, -0.138), Vector3(0.089, 0.035, 0.073), tally, 0, false, 0.014)
	unit.box(Vector3(0, 0.137, 0.283), Vector3(0.067, 0.009, 0.013), tally)
	display = StandardMaterial3D.new()
	display.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display.albedo_color = Color("14212a")
	display.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var face = MeshInstance3D.new()
	face.name = "Viewfinder"
	face.layers = SCREEN_LAYER
	face.mesh = QuadMesh.new()
	face.mesh.size = Vector2(0.337, 0.18956)
	face.position = Vector3(0, 0.018, 0.288)
	face.material_override = display
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


func _start():
	if not monitor:
		monitor = SubViewport.new()
		monitor.name = "Stage feed"
		monitor.size = Vector2i(400, 225)
		monitor.render_target_update_mode = SubViewport.UPDATE_DISABLED
		monitor.gui_disable_input = true
		add_child(monitor)
		lens = Camera3D.new()
		lens.fov = field
		lens.near = 0.11
		lens.far = 19.0
		lens.cull_mask = 1
		monitor.add_child(lens)
		lens.current = true
	lens.global_transform = global_transform.translated_local(Vector3(0, 0, -0.556))
	tally.albedo_color = Color("ff6547")
	tally.emission = Color("ff5437")
	tally.emission_enabled = true
	tally.emission_energy_multiplier = 2.209
	display.albedo_texture = monitor.get_texture()
	display.albedo_color = Color.WHITE
	active = true


func _stop():
	tally.albedo_color = Color("42444a")
	tally.emission_enabled = false
	display.albedo_texture = null
	display.albedo_color = Color("14212a")
	monitor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	active = false


func _process(delta: float):
	timer -= delta
	if timer > 0.0:
		return
	var player = get_viewport().get_camera_3d()
	var wanted = false
	if player and is_visible_in_tree():
		var here = to_local(player.global_position)
		wanted = here.z > 0.271 and here.z < 2.741 and absf(here.x) < 1.227 and absf(here.y) < 1.321
		if wanted:
			var direction = (to_global(Vector3(0, 0, 0.288)) - player.global_position).normalized()
			wanted = direction.dot(-player.global_basis.z) > 0.554
	if wanted:
		if not active:
			_start()
		monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
		timer = 1.0 / 16.0
	else:
		if active:
			_stop()
		timer = 0.173
