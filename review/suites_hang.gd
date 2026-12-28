extends SceneTree
## Verify physical support behind framed artwork and the cast house mark.
const Build = preload("res://build.gd")
const Interior = preload("res://interior.gd")
var faults = 0


func _initialize():
	call_deferred("check")


func gap(batch, own, anchor, normal):
	var distance = 1.2
	for pair in batch.values():
		var mesh = pair[0]
		if mesh == own or mesh is TorusMesh or mesh is QuadMesh: continue
		var bounds = mesh.get_aabb()
		for t in pair[2]:
			var enclosure = t * bounds
			var hit = enclosure.intersects_segment(anchor, anchor - normal * distance)
			if hit != null: distance = minf(distance, (anchor - hit).length())
	return distance


func check():
	var pieces = 0
	for id in Interior.CATALOG.suites + ["study","waiting1","waiting2","class","class1","class2","bookshop","press"]:
		var room = Build.new()
		root.add_child(room)
		var size = Interior.size(id)
		room.init(size.x, size.z, size.y)
		Interior.build(room, id)
		var materials = []
		for j in 6:
			materials.append(room.palette.get("res://art/land_%d.jpgfalse" % j))
		for pair in room.batch.values():
			var mark = pair[0] == room.shapes.get("house_logo")
			if not mark and not pair[1] in materials: continue
			for t in pair[2]:
				var n = t.basis.z.normalized()
				var anchor = t.origin - n * 0.0675
				if mark: anchor = t * Vector3(0, 0, pair[0].get_aabb().position.z - 0.001)
				var free_gap = gap(room.batch, pair[0], anchor, n)
				pieces += 1
				if free_gap > 0.018:
					print(id, " ", "mark" if mark else "art", " at ", anchor, " toward ", n.snapped(Vector3.ONE * 0.01), " gap ", snappedf(free_gap, 0.001))
					faults += 1
		for item in room.terminals:
			if item[2] != "wall": continue
			var t = item[0]
			var n = t.basis.z.normalized()
			var anchor = t.origin - n * (0.121 if id in Interior.CATALOG.suites else 0.096)
			var free_gap = gap(room.batch, null, anchor, n)
			pieces += 1
			if free_gap > 0.018:
				print(id, " display at ", anchor, " toward ", n.snapped(Vector3.ONE * 0.01), " gap ", snappedf(free_gap, 0.001))
				faults += 1
		room.free()
	print("Hanging ", pieces, " pieces | unsupported ", faults)
	quit(1 if faults else 0)
