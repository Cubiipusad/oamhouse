extends SceneTree
## Survey all physically reachable seat prompts, per-seat routing and the
## shared occupancy envelope. No path is allowed to end outside the bowl.
const A=preload("res://rooms/halls_routes.gd")
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")

func _initialize():
	call_deferred("_test")

func _test():
	var size=Interior.size("keynote")
	var b=Build.new()
	root.add_child(b)
	b.init(size.x,size.z,size.y)
	Interior.build(b,"keynote")
	b.finish()
	for i in 3:await physics_frame
	var space=b.get_world_3d().direct_space_state
	var query=PhysicsShapeQueryParameters3D.new()
	var col=CapsuleShape3D.new()
	col.height=1.79
	col.radius=.331
	query.shape=col
	var count:=0
	var failures:=0
	for row in range(1,55):
		for number in range(1,15 if row>50 else 71):
			var target:=A.seat_target(row,number)
			var route:=A.auditorium(A.OUT,"seat_%d_%d"%[row,number])
			var ribbon:=A.illuminated_path(route)
			if ribbon[-1].distance_to(target)>.058:
				print("Wrong route target ",row," ",number)
				failures+=1
			var turn:=A.auditorium(target,"exit")
			if turn[-1].distance_to(A.OUT)>.058:
				print("Wrong return ",row," ",number)
				failures+=1
			query.transform=Transform3D(Basis.IDENTITY,target+Vector3.UP*.925)
			var obstacle=space.intersect_shape(query,1)
			if not obstacle.is_empty():
				if failures<6:
					print("Obstacle at ",row," ",number," ",target," ",obstacle[0].shape)
				failures+=1
			count+=1
	print(count," positions, ",failures," failures")
	quit(1 if failures>0 else 0)
