extends SceneTree
## Run in the rendering engine. Test both cameras with the room translated
## and turned, then check that the offscreen feed stops when looking away.
const Build = preload("res://build.gd")
const Interior = preload("res://interior.gd")
const Viewfinder = preload("res://rooms/collection_viewfinder.gd")
var cameras = []
var failures = 0


func _initialize():
	call_deferred("_test")


func _collect(node):
	if node is Viewfinder:
		cameras.append(node)
	for item in node.get_children():
		_collect(item)


func _check(required, msg):
	if not required:
		printerr(msg)
		failures += 1


func _test():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(688, 387)
	var world = Node3D.new()
	root.add_child(world)
	current_scene = world
	Interior.environment(world)
	var room = Build.new()
	world.add_child(room)
	var size = Interior.size("press")
	room.init(size.x, size.z, size.y)
	room.position = Vector3(51.0, 0.0, -11.24)
	room.rotation.y = PI * 0.5
	Interior.build(room, "press")
	room.finish()
	var viewer = Camera3D.new()
	world.add_child(viewer)
	viewer.current = true
	_collect(room)
	_check(cameras.size() == 2, "Two monitors should be available")
	for unit in cameras:
		viewer.global_position = unit.to_global(Vector3(0.0, 0.19, 0.863))
		viewer.look_at(unit.to_global(Vector3(0.0, 0.018, 0.288)))
		for j in 19: await process_frame
		_check(unit.active and unit.tally.emission_enabled, "Viewfinder failed to wake")
		for other in cameras:
			if unit != other:
				_check(not other.active and not other.tally.emission_enabled, "Both tripods are active")
		if unit.active:
			var target = room.to_global(Vector3(0, 1.647, -5.267))
			var optical_axis = -unit.lens.global_basis.z
			var direction = (target - unit.lens.global_position).normalized()
			_check(optical_axis.dot(direction) > 0.99999, "The camera is off axis")
			var frame = unit.monitor.get_texture().get_image()
			var colours = {}
			for y in range(21, 220, 28):
				for x in range(20, 388, 36):
					colours[frame.get_pixel(x, y).to_rgba32()] = true
			_check(colours.size() > 16, "Blank live monitor")
			print(unit.lens.fov, " degrees | ", colours.size(), " distinct samples | lens aligned ", optical_axis.dot(direction))
	viewer.global_position = room.to_global(Vector3(0, 1.65, 0))
	viewer.look_at(room.to_global(Vector3(0, 1.3, -5.267)))
	for j in 19: await process_frame
	for unit in cameras:
		_check(not unit.active and not unit.tally.emission_enabled, "Camera did not sleep")
		if unit.monitor:
			_check(unit.monitor.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Camera still renders")
	world.queue_free()
	await process_frame
	await process_frame
	print("FAILED CHECKS = ", failures)
	quit(1 if failures else 0)
