extends SceneTree
## Verify the two public-house passages and the briefing floor at the raised level.
const Campus=preload("res://campus.gd")
const BASE=6.52
const Y=Vector3(0,BASE,0)
const SHOTS=[
	["pub",Vector3(.137,1.66,5.112),Vector3(.03,1.651,16.13),.0],
	["from_pub",Vector3(-9.614,1.66,11.30),Vector3(-12.072,1.4,11.209),1.],
	["newyork",Vector3(.09,2.201,23.19),Vector3(0,2.431,18.71),.0],
	["sao",Vector3(.09,2.201,23.19),Vector3(0,2.431,18.71),.0],
	["singapore",Vector3(.09,2.201,23.19),Vector3(0,2.431,18.71),.0],
	["concealed",Vector3(9.23,1.66,11.30),Vector3(12.,1.56,11.30),0.],
	["channel",Vector3(10.26,1.66,10.14),Vector3(12.,1.56,11.30),.49],
	["panel",Vector3(9.23,1.66,11.30),Vector3(12.,1.56,11.30),1.],
	["latch",Vector3(14.06,1.66,11.30),Vector3(12.,1.78,11.30),0.],
	["foyer",Vector3(-14.777,1.66,12.12),Vector3(-15.23,1.88,8.903),1.],
	["return",Vector3(14.69,1.66,16.55),Vector3(14.18,1.61,11.302),1.],
	["east",Vector3(13.036,1.66,17.1),Vector3(10.86,1.19,22.94),1.],
	["west",Vector3(-12.746,1.66,22.94),Vector3(-6.83,1.59,22.94),1.],
	["underside",Vector3(-9.317,1.66,24.91),Vector3(-7.28,.743,24.08),1.],
	["ceiling",Vector3(11.44,1.66,23.644),Vector3(7.13,2.488,22.94),1.],
	["desks",Vector3(-12.84,1.66,21.169),Vector3(-10.088,1.461,19.462),1.],
	["boards",Vector3(.128,2.204,24.34),Vector3(0,2.42,18.983),1.],
	["brief",Vector3(-2.938,2.204,22.89),Vector3(0,1.701,25.504),1.],
	["exit",Vector3(5.13,2.204,22.94),Vector3(11.87,1.623,22.94),1.]
]
var checks=0
var failures=0
var direct
var capsule=PhysicsShapeQueryParameters3D.new()
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func check(ok,reason):
	checks+=1
	if not ok:
		if failures<9:print("FAIL ",reason)
		failures+=1

func route(points):
	for k in points.size()-1:
		var a=Vector3(points[k].x,0,points[k].y)
		var b=Vector3(points[k+1].x,0,points[k+1].y)
		var n=ceili(a.distance_to(b)/.017)
		for i in n+1:
			var p:Vector3=Y+a.lerp(b,float(i)/n)
			if p.z>21.705 and p.z<24.175:p.y+=.54*clampf((10.94-absf(p.x))/3.94,0.,1.)
			var floor_hit=direct.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.378,p-Vector3.UP*.299))
			check(not floor_hit.is_empty() and absf(floor_hit.position.y-p.y)<.009,"Uneven floor at "+str(p)+"  "+str(floor_hit.get("position","void")))
			capsule.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.926)
			check(direct.intersect_shape(capsule,1).is_empty(),"Blocked at "+str(p))

func run():
	var s=Campus.new()
	root.add_child(s)
	s.environment=s.I.environment(s)
	s.environment.ambient_light_energy=.274
	for id in ["lantern","oio"]:s._room(id)
	var body=CapsuleShape3D.new()
	body.height=1.787
	body.radius=.315
	capsule.shape=body
	for d in s.doors:d.park_open()
	await physics_frame
	await physics_frame
	direct=s.get_world_3d().direct_space_state
	for signum in [-1.,1.]:
		var entry=14.25 if signum>0 else -14.75
		route([Vector2(8.96*signum,11.3),Vector2(entry,11.3),Vector2(entry,22.94)])
		for z in [22.24,22.94,23.64]:
			route([Vector2(entry,z),Vector2(4.*signum,z)])
		route([Vector2(4.*signum,22.94),Vector2(0,22.94)])
	var room=s.parts.oio
	var dot=room.get_meta("beacon")
	var board=room.get_node("City links")
	dot.visible=true
	for i in room.get_meta("targets").size():
		dot.position=room.get_meta("targets")[i]
		board._process(.155)
		check(board.active==i,"Selected city "+str(i))
	dot.visible=false
	if DisplayServer.get_name()!="headless":
		var cam=Camera3D.new()
		s.add_child(cam)
		cam.near=.045
		cam.fov=69.
		for row in SHOTS:
			for d in s.doors:d.move(row[3])
			var selection={"newyork":1,"sao":2,"singapore":6}.get(row[0],0)
			dot.visible=selection!=0
			dot.position=room.get_meta("targets")[selection]
			board._process(.155)
			cam.global_position=row[1]+Y
			cam.look_at(row[2]+Y)
			for i in 3:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(row[0]+".png"))
	print("Briefing centre     ",checks," checks    ",failures," failures")
	quit(1 if failures else 0)
