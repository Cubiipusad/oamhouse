extends SceneTree
## In-engine test of registered reading seats, temperature controls and gardens.
var home
var campus
var p
var errors = 0
const IDS = ["waiting1","waiting2","library","study","class","class1","class2","press","data","files","plant","storage","bookshop","gardens"]

func _initialize():
	root.set_meta("review", true)
	call_deferred("_test")

func check(ok, msg):
	print("OK " if ok else "FAIL ", msg)
	if not ok:errors += 1

func _wait(n):
	for i in n:
		await physics_frame

func _inspect_seats(b):
	var space = p.get_world_3d().direct_space_state
	var body = PhysicsShapeQueryParameters3D.new()
	var hull = CapsuleShape3D.new()
	hull.radius = 0.316
	hull.height = p.HEIGHT
	body.shape = hull
	body.exclude = [p.get_rid()]
	var bad = []
	var reachable = 0
	for seat in b.seats:
		var accessible = false
		for i in 36:
			var a = i * 2.399962
			var spot = seat[0] + Vector3(sin(a),0,cos(a)) * (0.783 + i * 0.025)
			var pos = b.to_global(spot + Vector3.UP * (p.HEIGHT / 2.0 + 0.065))
			body.transform = Transform3D(Basis.IDENTITY, pos)
			if space.intersect_shape(body, 1).is_empty():
				accessible = true
				break
		if accessible:reachable += 1
		else:bad.append(seat[0])
	return [reachable, bad]

func _put(b, pos, yaw = 0.0, pitch = 0.0):
	p.position = b.to_global(pos + Vector3.UP * 0.05)
	p.basis = b.basis * Basis(Vector3.UP,yaw)
	p.velocity = Vector3.ZERO
	p.pitch = pitch
	p.eye.rotation.x = pitch
	p.seated = false
	home.cooldown = 0
	home.lights_tick = 0
	await _wait(12)

func _key(code, down):
	var ev = InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

func _move(code, count):
	_key(code,true)
	await _wait(count)
	_key(code,false)
	await _wait(12)

func _ray(b, start, end):
	var query = PhysicsRayQueryParameters3D.create(b.to_global(start),b.to_global(end))
	query.exclude = [p.get_rid()]
	var hit = p.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider",null)

func _garden_safety():
	var g = campus.garden
	var holes = []
	for x in range(-20,21):
		for z in range(-42,0):
			if _ray(g,Vector3(x,0.114,z),Vector3(x,-0.5,z)) != g.shell:
				holes.append(Vector2i(x,z))
	check(holes.is_empty(),"Garden slab 1,722 points. Gaps %s" % str(holes.slice(0,6)))
	var perimeter = []
	for height in [0.61,1.722,3.069]:
		for i in range(82):
			var x = (i - 40.5) * 0.501
			var z = -21.5+x
			for s in [-1,1]:
				if not _ray(g,Vector3(s*21.49,height,z),Vector3(s*20.18,height,z)):
					perimeter.append(["side",s,z])
			if not _ray(g,Vector3(x,height,-43.47),Vector3(x,height,-42.42)):
				perimeter.append(["north",x])
			if absf(x)>2.51 and not _ray(g,Vector3(x,height,0.71),Vector3(x,height,-0.67)):
				perimeter.append(["south",x])
	check(perimeter.is_empty(),"Garden boundary sealed. Gaps %s" % str(perimeter.slice(0,8)))
	check(g.seats.size()>=48 and g.get_child_count()>90,"Garden furnishings and landscape loaded")
	for s in [-1,1]:
		await _put(g,Vector3(s*2.055,0,-2.408),PI)
		# Four flights with level landings are slightly longer on foot.
		# Test the flat floor beyond the bottom riser in both lanes.
		await _move(KEY_W,474)
		var q = g.to_local(p.position)
		check(absf(q.y+10.8)<0.07 and q.z>22.24 and p.is_on_floor(),"Down garden stair side %d at %s" % [s,str(q)])
		await _move(KEY_S,488)
		q = g.to_local(p.position)
		check(absf(q.y)<0.07 and q.z< -0.717,"Up garden stair side %d at %s" % [s,str(q)])
		await _put(g,Vector3(s*13.634,0,-1.617))
		await _move(KEY_W,704)
		q = g.to_local(p.position)
		check(absf(q.y)<0.07 and q.z< -36.84,"Walk through both pergolas on side %d at %s" % [s,str(q)])
		await _put(g,Vector3(s*7.519,0,-19.3),-s*PI*0.5)
		await _move(KEY_W,208)
		q = g.to_local(p.position)
		check(absf(q.y)<0.07 and absf(q.x)>16 and absf(q.x)<16.65,"Reach the rill on side %d at %s" % [s,str(q)])
	for sx in [-1,1]:
		for sz in [-1,1]:
			var z = -39.107 if sz<0 else -3.119
			await _put(g,Vector3(sx*18.969,0,z),atan2(-sx,-sz))
			_key(KEY_SHIFT,true)
			_key(KEY_W,true)
			await _wait(20)
			home.pending_jump = true
			await _wait(75)
			_key(KEY_W,false)
			_key(KEY_SHIFT,false)
			await _wait(11)
			var q=g.to_local(p.position)
			check(absf(q.x)<20.5 and q.z>-42.663 and q.z<0 and q.y>-.1,"Garden perimeter sprint jump %s" % str(q))

func _archive_check():
	var f=campus.parts.files
	var archive=f.get_meta("archive")
	check(archive.hint(Vector3.ZERO)=="","No centre aisle key conflict")
	await _put(f,Vector3(-0.819,0,3.881))
	check(home.context=="archive" and "A02" in home.ui.hint,"A02 control in reach %s" % home.ui.hint)
	var car=archive.banks[0].rows[1].car
	check(_ray(f,Vector3(0,1.33,3.881),Vector3(-7.03,1.33,3.881))==car,"A02 collision is in its initial position")
	home.interact()
	await _wait(8)
	check(archive.banks[0].gap!=archive.banks[0].destination,"E starts archive motor")
	await _put(f,Vector3(-3.31,0,2.27))
	var saved=car.position.z
	await _wait(31)
	check(archive.banks[0].paused and absf(saved-car.position.z)<.001,"Walking into a moving aisle stops the motor")
	await _put(f,Vector3(-0.821,0,3.881))
	await _wait(151)
	check(absf(car.position.z-2.145)<0.005,"A02 travels along its track to %.3f" % car.position.z)
	check(_ray(f,Vector3(0,1.33,2.145),Vector3(-7.03,1.33,2.145))==car,"Collision follows the moving carriage")
	check(_ray(f,Vector3(0,1.33,3.881),Vector3(-7.03,1.33,3.881))==null,"A02 aisle is now clear")
	await _move(KEY_A,62)
	check(f.to_local(p.position).x<-3.98,"Walk into newly open aisle")
	await _put(f,Vector3(-0.832,0,2.145))
	home.interact()
	await _wait(147)
	check(absf(car.position.z-3.881)<0.005,"Same wheel reverses the movement")
	await _put(f,Vector3(0.839,0,4.972))
	home.interact()
	await _wait(147)
	check(archive.banks[1].gap==0,"B01 rolls adjacent carriages to compact the second bank")

func _waiting_suites():
	for id in ["waiting1","waiting2"]:
		var room=campus.parts[id]
		var queue=room.get_node("Reception call")
		for s in [-1,1]:
			var k=0 if s<0 else 1
			var title=queue.names[k]
			await _put(room,Vector3(s*3.683,0,3.564),-s*PI/2)
			check(home.context=="seat","Seat near %s, got %s"%[title,home.context])
			home.interact()
			await _wait(204)
			check(queue.called==k,"Seated visitor called for %s"%title)
			home.interact()
			await _put(room,Vector3(s*4.7,0,-1.239))
			check(home.context=="door" and home.subject.title==title,"Called door %s is reachable"%title)
			home.interact()
			await _wait(52)
			await _move(KEY_W,46)
			var q=room.to_local(p.position)
			check(q.z< -3.618 and queue.called==-1,"Walk through %s, reset call at %s"%[title,str(q)])

func _aisles():
	var classroom = campus.parts["class"]
	for i in 3:
		var z = -2.827 + 2.471 * i + 1.56
		await _put(classroom, Vector3(-6.511,0,z))
		_key(KEY_D, true)
		await _wait(217)
		_key(KEY_D, false)
		await _wait(13)
		check(classroom.to_local(p.position).x > 6.09, "Walk across public classroom row %d" % (i+1))

func _displays():
	var invalid = []
	var total = 0
	var texture = load("res://art/collection_press.png")
	for id in IDS:
		for key in home.information.list_screens(id):
			var marker = home.information.screens[key]
			var ok = home.information.publish(key, texture)
			ok = ok and marker.has_node("Feed") and marker.get_node("Feed").mesh.size == marker.get_meta("face_size")
			ok = ok and home.information.publish(key, null) and not marker.has_node("Feed")
			if not ok: invalid.append(key)
			total += 1
	check(invalid.is_empty(), "Publish and clear %d display feeds. Invalid %s" % [total, str(invalid)])

func _capture(id):
	if DisplayServer.get_name() == "headless": return
	for i in 14: await process_frame
	root.get_texture().get_image().save_png("res://review/collection_game_" + id + ".png")
	var now = Time.get_ticks_msec()
	for i in 36: await process_frame
	print(id, " mean frame time ", (Time.get_ticks_msec() - now) / 36.0, " ms  ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " primitives")

func _test():
	home = load("res://house.tscn").instantiate()
	root.add_child(home)
	current_scene = home
	while not home.loaded: await process_frame
	campus = home.site
	p = home.player
	campus.paused_clock = true
	home.ui.clean = true
	home.ui.welcome_time = 0
	await _wait(10)
	for id in IDS:
		var b = campus.parts[id]
		var result = _inspect_seats(b)
		check(result[1].is_empty(), "%s  seats %d / %d, terminals %d  blocked %s" % [id, result[0], b.seats.size(), b.terminals.size(), str(result[1])])
	_displays()
	if DisplayServer.get_name() == "headless":
		await _aisles()
		await _waiting_suites()
		await _archive_check()
		await _garden_safety()
	var plant = campus.parts.plant
	await _put(plant, Vector3(0,0,-4.587),0,-0.128)
	check(home.context=="plant","Physical controls in reach")
	home.interact()
	check(home.ui.page=="phone","Climate panel opens")
	var dial = plant.find_child("RoomThermostat", true, false)
	var angle = dial.needle.rotation.z
	for i in 7: home.choose("heat+")
	home.choose("close")
	await _wait(37)
	check(absf(dial.needle.rotation.z-angle)>0.41 and "24.5" in dial.value.text, "Physical needle follows digital temperature")
	await _capture("dial")
	var garden = campus.garden
	campus.clock_hour = 13.58
	await _put(garden, Vector3(0,0,-1.573))
	check(home.where=="gardens" and p.is_on_floor(),"Landing enters garden")
	await _capture("entry")
	await _put(garden, Vector3(13.739,0,-7.682),-PI/2)
	check(home.context=="seat","Bench selectable from the promenade")
	home.interact()
	await _wait(29)
	check(p.seated,"Sit on a garden bench")
	await _capture("bench")
	p.stand()
	await _put(garden,Vector3(1.23,0,-12.93),0.103,0.011)
	await _capture("fountain")
	campus.clock_hour = 21.4
	await _wait(35)
	await _capture("afterdark")
	if DisplayServer.get_name() != "headless":
		home.choose("fast")
		await _capture("fast")
	print("Failures ", errors)
	quit(1 if errors > 0 else 0)
