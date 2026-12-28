extends "res://review/suites_audit.gd"
## Rooms are built in isolation, then sampled on the same 100 mm walking
## grid as review/suites_audit. Doors are in their pocket-open positions.
const ROOMS = ["library", "study", "bookshop", "waiting1", "waiting2", "class", "class1", "class2", "press"]
const Classroom = preload("res://rooms/collection.gd")
const Private = preload("res://rooms/suites.gd")


func _windows(id, b):
	# A safety collider must be present at each opening. The rendered face must
	# be one sheet of clear glass with no solid fill through the centre.
	var cuts = Classroom.windows(id) + Private.windows(id)
	if not cuts:
		return
	for cut in cuts:
		var normal = Vector3.BACK
		var at = Vector3(cut[1], cut[2], -b.d * 0.5 - 0.105)
		if cut[0] != "rear":
			var sign_ = -1.0 if cut[0] == "left" else 1.0
			at = Vector3(sign_ * (b.w * 0.5 + 0.105), cut[2], cut[1])
			normal = Vector3.LEFT * sign_
		var guarded = false
		for n in b.shell.get_children():
			if not (n.shape is BoxShape3D):
				continue
			var p = n.transform.inverse() * at
			var size = n.shape.size
			if p.abs().x < 0.004 and p.abs().z < 0.004 and p.abs().y < 0.004 and size.z < 0.075:
				guarded = true
				break
		var clear = 0
		var check = at + Vector3.UP * 0.138 + normal.cross(Vector3.UP) * 0.28
		for pair in b.batch.values():
			var m = pair[1]
			var mesh = pair[0]
			var bounds = mesh.get_aabb()
			for t in pair[2]:
				if t.origin.distance_to(at) > 10.0:
					continue
				if pair[1] == b.mat("glass") and mesh is QuadMesh and (t.origin - at).length() < 0.005:
					clear += 1
				if m is StandardMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if mesh is CylinderMesh or mesh is TorusMesh:
						continue
					var shape_bounds = t * bounds
					if shape_bounds.size.length() > 20.0:
						continue
					# Analytical box and quad members are sufficient to find an
					# uncut wall, filled pane, back panel or ordinary artwork.
					if not ((mesh == b._cube()) or (mesh is QuadMesh)):
						continue
					if shape_bounds.intersects_segment(check - normal * 0.063, check + normal * 0.43) != null:
						printerr(id, " opaque face at window ", cut, " bounds ", shape_bounds)
						failures += 1
		if not guarded or clear != 1:
			printerr(id, " glazing at ", cut, " guard = ", guarded, " sheets = ", clear)
			failures += 1


func _devices(id, b):
	var adapter = preload("res://information.gd").new()
	root.add_child(adapter)
	var rooms = {}
	rooms[id] = b
	adapter.register({"parts":rooms})
	if adapter.screens.size() != b.terminals.size():
		failures += 1
		printerr(id, " unregistered information endpoints")
	var feed = GradientTexture1D.new()
	feed.gradient = Gradient.new()
	for key_ in adapter.screens:
		if not adapter.publish(key_, feed) or not adapter.publish(key_, null):
			failures += 1
			printerr("Cannot route test data to ", key_)
		var anchor = adapter.screens[key_]
		var fwd = anchor.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var side = fwd.cross(Vector3.UP)
		var readable = false
		var max_distance = 3.75 if anchor.get_meta("category") == "wall" else 1.791
		for k in range(3, ceili(max_distance * 10)):
			for t in [0, -1, 1, -2, 2, -3, 3]:
				var p = anchor.position + fwd * (0.1 * k) + side * (t * 0.176)
				if reach.has(key(p.x, p.z)):
					readable = true
					break
			if readable: break
		if not readable:
			printerr(key_, " cannot approach display at ", anchor.position, " along ", fwd)
			failures += 1
	adapter.free()


func check():
	var argv = OS.get_cmdline_user_args()
	if not argv.is_empty():
		radius = float(argv[0])
	var seats = 0
	var devices = 0
	var sample_count = 0
	var cuts = 0
	for id in ROOMS + Interior.CATALOG.suites:
		var size = Interior.size(id)
		var b = Build.new()
		root.add_child(b)
		b.init(size.x, size.z, size.y)
		Interior.build(b, id)
		_windows(id, b)
		cuts += Classroom.windows(id).size() + Private.windows(id).size()
		if not id in ROOMS:
			b.free()
			continue
		blocked.clear()
		reach.clear()
		for col in b.shell.get_children():
			if id == "press" and col.position.y < 0.111 and col.position.z < -3.44:
				continue # Shallow stage and ramp are walkable.
			mark(col)
		walk(size)
		check_guidance(id, b)
		_devices(id, b)
		var swivel_count = 0
		for seat in b.seats:
			if nearest(seat[0], ACTION) > ACTION or not selectable(seat[0], b.seats):
				printerr(id, " unreachable seat ", seat[0])
				failures += 1
			if seat.size() >= 3 and seat[-1] is Node3D and seat[-1].name == "Swivel":
				swivel_count += 1
		if id == "study" and swivel_count != 8:
			failures += 1
			printerr("Missing swivel seats ", swivel_count)
		for leaf in b.get_meta("doors", []):
			for s in [-1, 0, 1]:
				var p = leaf[0] + Vector3.BACK * s * 0.74
				if nearest(p, 0.125) > 0.125:
					failures += 1
					printerr(id, " door blocked at ", p)
		for item in Plan.SUITES.get(id, []):
			if nearest(Vector3(item[1], 0, item[2]), 0.125) > 0.125:
				printerr(id, " destination blocked ", item)
				failures += 1
		for pair in {
			"library":[[0,7.26,0,-3.96],[-5.771,0,5.771,0]],
			"class":[[0,7.42,0,-4.167]],
			"class1":[[0,7.42,0,-4.017],[-2.258,-3.354,2.258,-3.354]],
			"class2":[[0,7.42,0,-2.442]],
			"bookshop":[[0,5.419,0,-4.047],[-4.713,-3.998,4.887,-3.998]],
			"press":[[0,7.391,0,-4.461],[-3.044,6.832,3.044,6.832],[-2.303,-6.317,2.303,-6.317]],
			"waiting1":[[-4.7,2.349,-4.7,-3.818],[4.7,2.349,4.7,-3.818]],
			"waiting2":[[-4.7,2.349,-4.7,-3.818],[4.7,2.349,4.7,-3.818]]
		}.get(id, []):
			route(id, pair)
		for point in {
			"study":[[-1.63,-5.81],[1.63,-5.81]],
			"press":[[-2.654,6.638],[2.654,6.638],[0,-6.11],[-2.621,-5.373],[2.621,-5.373]],
			"bookshop":[[3.967,1.087],[2.474,2.651],[-2.878,2.466],[-2.866,0.248]],
			"class1":[[0,-6.043],[5.959,0],[-5.959,0]]
		}.get(id, []):
			if nearest(Vector3(point[0], 0, point[1]), 0.125) > 0.125:
				printerr(id, " target obstructed ", point)
				failures += 1
		print(id, " | ", b.seats.size(), " seats | ", b.terminals.size(), " devices | ", reach.size(), " points")
		seats += b.seats.size()
		devices += b.terminals.size()
		sample_count += reach.size()
		b.free()
	print("Checked ", cuts, " windows, ", sample_count, " floor samples, ", seats, " seats and ", devices, " devices")
	print("FAILED CHECKS = ", failures)
	quit(1 if failures else 0)
