extends SceneTree
## Walk the real door-to-door routes with the player's 315 mm capsule. Unlike
## the room close-ups this also builds the adjoining spaces and their curtains,
## furniture, entrance pockets and automatic door bodies.
const Campus=preload("res://campus.gd")
const ROOMS=["foundation","watchhall","regalia","reserve","lounge","winter","music","board","analysis"]
const ROADS=[
	["Foundation via L05",6.52,[[-41.125,3.29],[-41.125,15.03],[-29.875,15.03],[-29.875,29.868]]],
	["The Watch through W07 to W11",11.92,[[-57.,3.32],[-57.,5.52],[-44.1,5.52],[-44.1,26.9],[-45.45,26.9],[-45.45,36.55],[-61.78,36.55]]],
	["West bridge to winter garden",11.92,[[-7.6,20.719],[-14.95,20.719]]],
	["East bridge to listening room",11.92,[[7.6,20.719],[15.38,20.719]]],
	["Board to west research",11.92,[[37.6,-3.32],[37.6,-6.19],[30.88,-6.19],[30.88,-24.35],[37.625,-24.35]]],
	["Board to east research",11.92,[[37.6,-3.32],[37.6,-6.19],[44.32,-6.19],[44.32,-24.35],[37.625,-24.35]]],
]
var failure:=0
var count:=0
var body:=CapsuleShape3D.new()
var live
var direct:PhysicsDirectSpaceState3D

func _initialize():call_deferred("run")

func run():
	live=Campus.new()
	root.add_child(live)
	for key in ROOMS:live._room(key)
	var total:=0
	for key in ["lounge", "winter", "music"]:
		var seats:int=live.parts[key].seats.size()
		print(key, "    ",seats," seats")
		total+=seats
		if seats<6:failure+=1
	if total<81:
		failure+=1
		printerr("Members' lounge incomplete, only ",total," places across three rooms")
	for door in live.doors:door.park_open()
	body.radius=.315
	body.height=1.787
	await physics_frame
	await physics_frame
	direct=live.get_world_3d().direct_space_state
	for path in ROADS:
		var before:=failure
		var old:=count
		for j in path[2].size()-1:
			_check(path[1],path[2][j],path[2][j+1])
		print(path[0],"   ",count-old," points, ",failure-before," problem segments")
	print("Joined wing check: ",count," points, ",failure," problem segments")
	quit(1 if failure else 0)

func _check(level:float,first:Array,last:Array):
	var a:=Vector3(first[0],level,first[1])
	var z:=Vector3(last[0],level,last[1])
	var n:=ceili(a.distance_to(z)/.06)
	var previous:=level
	var shape:=PhysicsShapeQueryParameters3D.new()
	shape.shape=body
	for i in n+1:
		var p:=a.lerp(z,float(i)/n)
		var floor_hit:=direct.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.758,p-Vector3.UP*.167))
		if floor_hit.is_empty():
			print("No floor at ",p)
			failure+=1
			return
		var y:float=floor_hit.position.y
		p.y=y
		shape.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.928)
		var obstacle:=direct.intersect_shape(shape,1)
		if not obstacle.is_empty() or absf(y-previous)>.06:
			var obj=obstacle[0] if not obstacle.is_empty() else floor_hit
			print("Blocked at ",p," by ",obj.collider.get_path()," shape ",obj.shape)
			failure+=1
			return
		previous=y
		count+=1
