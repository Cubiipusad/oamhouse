extends SceneTree
## Joined G03 / G04 clearances, active thresholds and operator sightlines.
## Optional captures are written to user:// when invoked with a display.
const Campus=preload("res://campus.gd")
const Doors=preload("res://rooms/coherence_acoustic.gd")
const Projector=preload("res://rooms/projection.gd")
class Session extends Node:
	var site
	var player
	var where="cinema"
	var services={"broadcast":{"output":null}}

const SHOTS=[
	["left","cinema",Vector3(-3.259,1.192,-2.826),Vector3(0,2.523,-7.31),69.],
	["right","cinema",Vector3(3.259,1.192,-2.826),Vector3(0,2.523,-7.31),69.],
	["last","cinema",Vector3(3.259,1.192,3.389),Vector3(0,2.523,-7.31),61.],
	["lecture","cinema",Vector3(3.259,1.192,3.389),Vector3(0,2.523,-7.31),61.],
	["entrance","cinema",Vector3(.12,1.66,6.452),Vector3(.4,1.707,-7.01),70.],
	["back","cinema",Vector3(-4.137,1.66,-2.589),Vector3(1.3,1.759,6.191),66.],
	["door","cinema",Vector3(-4.359,1.66,-4.957),Vector3(-4.60,1.683,-7.99),68.],
	["liaison","coursepacks",Vector3(-4.808,1.66,-1.093),Vector3(-4.76,1.515,2.19),69.],
	["booth","cinema",Vector3(5.219,1.66,4.777),Vector3(4.131,1.63,6.273),75.],
	["control","cinema",Vector3(3.07,1.66,6.438),Vector3(.71,1.566,-5.719),67.],
	["cross","cinema",Vector3(4.743,1.66,4.396),Vector3(-1.289,1.162,4.271),74.],
	["theory","cinema",Vector3(-4.51,1.66,-6.369),Vector3(-4.575,1.429,-8.306),74.,true],
	["port","cinema",Vector3(5.37,1.66,6.408),Vector3(3.09,1.314,6.431),78.,true],
	["pass","coursepacks",Vector3(1.329,1.66,.111),Vector3(3.02,1.62,-2.816),71.]
]
var s
var direct
var capsule:=PhysicsShapeQueryParameters3D.new()
var failures=0
var count=0
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func check(ok,name):
	count+=1
	if not ok:
		print("FAIL ",name)
		failures+=1

func clear(feet):
	capsule.transform=Transform3D(Basis.IDENTITY,feet+Vector3.UP*.94)
	return direct.intersect_shape(capsule,1).is_empty()

func route(id,pts):
	var b=s.parts[id]
	for i in pts.size()-1:
		var a=b.to_global(Vector3(pts[i][0],.01,pts[i][1]))
		var p=b.to_global(Vector3(pts[i+1][0],.01,pts[i+1][1]))
		var n=ceili(a.distance_to(p)/.044)
		for j in n+1:
			var v:Vector3=a.lerp(p,float(j)/n)
			var floor_hit=direct.intersect_ray(PhysicsRayQueryParameters3D.create(v+Vector3.UP*.488,v-Vector3.UP*.163))
			var ok=not floor_hit.is_empty() and absf(floor_hit.position.y-v.y)<.12 and clear(v)
			check(ok,"Walk "+id+" near "+str(b.to_local(v)))
			if not ok:break

func run():
	s=Campus.new()
	root.add_child(s)
	s.environment=s.I.environment(s)
	s.environment.ambient_light_energy=.274
	for id in ["cinema","coursepacks","bookshop"]:s._room(id)
	var body=CapsuleShape3D.new()
	body.height=1.787
	body.radius=.315
	capsule.shape=body
	await physics_frame
	await physics_frame
	direct=s.get_world_3d().direct_space_state
	var leaves=s.doors.filter(func(d):return d is Doors)
	check(leaves.size()==2,"Two acoustic doors")
	for d in leaves:
		check(not clear(d.global_position),"Closed door "+d.title)
		var exterior=d.to_global(Vector3(0,0,.921))
		d.toggle(false)
		d.update(.85,exterior,false)
		check(d.amount>.99,"Full travel "+d.title)
		d.update(.37,d.global_position,false)
		d.update(.387,d.to_global(Vector3(0,0,-.35)),false)
		check(d.target,"Occupancy "+d.title)
		d.update(1.1,d.to_global(Vector3(0,0,-1.312)),false)
		check(d.amount<.01,"Automatic close "+d.title)
	for d in s.doors:d.park_open()
	await physics_frame
	route("cinema",[[0.,7.79],[0.,4.427],[4.87,4.427],[4.87,6.438],[3.07,6.438]])
	route("cinema",[[0.,7.772],[0.,6.44],[-4.6,6.44],[-4.6,-8.015]])
	route("cinema",[[0.,6.44],[0.,-3.075]])
	route("coursepacks",[[-4.85,2.235],[-4.85,0.],[-2.17,0.],[3.021,0.],[3.021,-4.46]])
	route("cinema",[[4.939,6.599],[4.939,-3.701],[1.457,-3.701]])
	for i in 5:
		var z=3.492-(i+.5)*1.243
		route("cinema",[[-4.72,z],[4.72,z]])
	var room=s.parts.cinema
	var h=Session.new()
	s.add_child(h)
	h.site=s
	h.player=Node3D.new()
	h.add_child(h.player)
	h.player.global_position=room.to_global(Vector3(3.07,.0,6.438))
	var displays=preload("res://information.gd").new()
	h.add_child(displays)
	displays.register(s)
	var projection=Projector.new()
	h.add_child(projection)
	projection.attach(h)
	var speaker=projection.stand.global_position
	check(not clear(speaker),"Raised lectern collision")
	projection.action("live")
	projection.tick(.73)
	check(projection.travel>.0 and projection.travel<1.,"Intermediate position")
	projection.tick(.73)
	await physics_frame
	check(not projection.stand.visible and clear(speaker),"Flat stage during relay")
	h.player.global_position=speaker
	projection.action("slides")
	projection.tick(1.6)
	check(not projection.stand.visible and clear(speaker),"Occupation suppresses motor")
	h.player.global_position=room.to_global(Vector3(3.07,.0,6.438))
	projection.tick(1.6)
	await physics_frame
	check(projection.stand.visible and not clear(speaker),"Rises after clearing recess")
	projection._select(Projector.FILM)
	projection.tick(1.6)
	await physics_frame
	check(not projection.stand.visible and clear(speaker),"Flat stage during film")
	for pair in room.seats:
		var eye=room.to_global(pair[0]+pair[1]*.103+Vector3.UP*1.183)
		for x in [-2.84,0.,2.84]:
			for y in [1.0425,2.64,4.2375]:
				var q=room.to_global(Vector3(x,y,-7.305))
				check(direct.intersect_ray(PhysicsRayQueryParameters3D.create(eye,q)).is_empty(),"Seat "+str(pair[0])+" to "+str(Vector2(x,y)))
	if DisplayServer.get_name()!="headless":
		var cam=Camera3D.new()
		s.add_child(cam)
		cam.near=.045
		projection.action("slides")
		for row in SHOTS:
			if row[0]=="lecture":projection.tick(1.6)
			for d in s.doors:d.move(1.0 if row.size()>5 else 0.)
			var b=s.parts[row[1]]
			cam.global_position=b.to_global(row[2])
			cam.look_at(b.to_global(row[3]))
			cam.fov=row[4]
			for i in 4:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(row[0]+".png"))
	print("Screening room    ",count," checks    ",failures," failures")
	quit(1 if failures else 0)
