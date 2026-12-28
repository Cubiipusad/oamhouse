extends SceneTree
## Private threshold and motorized ceiling acceptance checks using the same
## shell, contact sensors and pocket leaves as the full building.
const Build = preload("res://build.gd")
const Interior = preload("res://interior.gd")
const Campus = preload("res://campus.gd")
const SOFFIT = {"atlas":4.115, "training":3.988, "board":4.418, "lounge":3.764}
const THRESHOLDS = {"office":1, "treasury":9, "relations":10, "lounge":2}
const ROOMS = ["atlas", "training", "board", "office", "treasury", "relations", "lounge"]
var camera:Camera3D
var errors = 0


func _initialize():
	call_deferred("check")


func render_frame(tag:String, p:Vector3, target:Vector3):
	if DisplayServer.get_name() == "headless": return
	camera.position = p
	camera.look_at(target)
	for i in 5: await process_frame
	root.get_texture().get_image().save_png("res://review/suites_" + tag + ".png")


func expect(hit:bool, message:String):
	if not hit:
		errors += 1
		printerr(message)


func check():
	var sim = Campus.new()
	root.add_child(sim)
	current_scene = sim
	Interior.environment(sim)
	camera = Camera3D.new()
	camera.fov = 67
	sim.add_child(camera)
	for id in ROOMS:
		var size = Interior.size(id)
		var b = sim._space(id, size.x, size.z, size.y)
		Interior.build(b, id)
		sim.cove.clear()
		sim.doors.clear()
		sim._louvers(b)
		var privacy = b.has_meta("privacy_door")
		if privacy: sim._internal(b, b.get_meta("privacy_door"), "Private office", true)
		for leaf in b.get_meta("doors", []): sim._internal(b, leaf, leaf[4], leaf.size() > 5 and leaf[5])
		b.finish()
		var expected = SOFFIT.get(id, b.h)
		var blade = sim.cove[0][0]
		expect(sim.cove.size() == 17, id + " louver count")
		expect(absf(blade.get_parent().position.y - (expected - 0.125)) < 0.001, id + " soffit height")
		print(id," | ", sim.cove.size(), " blades at ", snappedf(blade.global_position.y,0.001)," | underside ",expected)
		if id in SOFFIT:
			for state in ["open", "closed"]:
				for entry in sim.cove:entry[0].rotation.z = 1.261 if state == "open" else 0.032
				await render_frame(id + "_" + state, Vector3(0, 1.67, size.z / 2 - 2.4), Vector3(0, expected - 0.372, size.z / 2 - 0.724))
		expect(sim.doors.size() == THRESHOLDS.get(id, 0), id + " internal door count")
		var labels = {}
		for d in sim.doors:
			var p = d.global_position
			expect(d.manual, id + " manual access")
			expect(not labels.has(d.title), id + " duplicate door " + d.title)
			labels[d.title] = true
			var lockable = d.title in ["Private office","Finance director","Records","Budget review","Consultation",
					"Payroll","Grants","Communications director","Media studio","Production","Interview room",
					"Private dining","Service kitchen"]
			expect((d.mode == "lock") == lockable, id + " lockable " + d.title)
			var reach = d.to_global(Vector3(0, 0, 1.21))
			# Shared rooms are open for their first visitor. Require that the
			# first crossing engages the closer before testing manual operation.
			var initially_open = id in ["treasury","relations"] and (not lockable or d.title in ["Media studio","Production","Grants","Payroll","Budget review"])
			expect(d.parked==initially_open,id+" initial state "+d.title)
			if initially_open:
				for i in 20:d.update(.06,reach,true)
				expect(d.amount==1. and d.parked,id+" keeps the arrival view clear")
				d.update(.06,p,true)
				for i in 20:d.update(.06,d.to_global(Vector3(0,0,-1.73)),true)
				expect(not d.parked and d.amount==0.,id+" closes after first crossing")
			var tag = id + "_" + d.title.replace(" ", "_")
			await render_frame(tag + "_door_closed", d.to_global(Vector3(-0.34, 1.67, 2.421)), p + Vector3(0, 1.64, 0))
			for i in 20: d.update(0.06, reach, true)
			expect(d.amount == 0.0, id + " manual door remained shut")
			if lockable:
				d.toggle(true, true)
				expect(d.locked, d.title + " lock")
				d.toggle(false)
				expect(not d.target, d.title + " unauthorised entry")
				d.toggle(true, true)
				expect(not d.locked, d.title + " unlock")
			d.toggle(true)
			for i in 20: d.update(0.06, reach, true)
			expect(d.amount == 1.0, id + " opens")
			expect(absf(d.wings[0].position.x) >= d.width * 0.75, id + " first panel hides in pocket")
			expect(absf(d.wings[1].position.x) >= d.width * 0.75, id + " second panel hides in pocket")
			await render_frame(tag + "_door_open", d.to_global(Vector3(0, 1.67, 2.143)), d.to_global(Vector3(0, 1.54, -2.7)))
			d.toggle(true)
			d.update(0.1, p + Vector3.UP * 0.15, true)
			expect(d.amount == 1.0, id + " collision interlock")
			for i in 20: d.update(0.06, reach, true)
			expect(d.amount == 0.0, id + " closes once clear")
			d.toggle(true)
			for i in 20: d.update(0.06, reach, true)
			d.update(0.06, p, true)
			for i in 20: d.update(0.06, d.to_global(Vector3(0,0,-1.71)), true)
			expect(d.amount == 0.0, id + " automatic close behind user")
			print("  ", d.title, " | ", d.mode, " | ", p, " | open, interlock, close complete")
			d.queue_free()
		b.queue_free()
		await process_frame
	print("FAILED CHECKS = ", errors)
	quit(1 if errors > 0 else 0)
