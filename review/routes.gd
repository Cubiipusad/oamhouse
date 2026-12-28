extends SceneTree

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func run():
	var h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	var s=h.site
	var nav=h.route
	var issues=[]
	for room in s.plan.SUITES:
		for i in s.plan.SUITES[room].size():
			var id=room+"/"+str(i)
			var start=Vector3(-70,0,0) if room=="stairs" else s.plan.goal(room)
			var end=s.plan.goal(id)
			nav.set_destination(id)
			nav.refresh(1,start)
			print(id,"  count ",nav.points.size(),"  ",nav.distance,"m   vs   ",start.distance_to(end))
			if nav.points.size()<2:issues.append(id)
			# Sample the ribbon with a foot-sized capsule. Ignore operable doors.
			var space=h.get_world_3d().direct_space_state
			var query=PhysicsShapeQueryParameters3D.new()
			var body=CapsuleShape3D.new()
			body.height=1.66
			body.radius=.3
			query.shape=body
			for j in range(1,nav.points.size()):
				var a=nav.points[j-1]
				var b=nav.points[j]
				var count=ceili(a.distance_to(b)*5)
				for k in range(count+1):
					var sample=a.lerp(b,float(k)/count)
					query.transform=Transform3D(Basis.IDENTITY,sample+Vector3.UP*.962)
					for collision in space.intersect_shape(query,8):
						if s.parts.has(room) and collision.collider==s.parts[room].shell and id not in issues:
							issues.append(id)
							print("  blocked ",s.parts[room].to_local(sample)," by ",collision.collider.get_child(collision.shape).position)
	for start in [Vector3(0,0,43),Vector3(0,0,7.2),Vector3(0,0,3.68),Vector3(0,0,-18),Vector3(14,0,0),Vector3(-30,0,.2),Vector3(-45,0,-.7),Vector3(-32,6.52,0),Vector3(s.plan.STOPS[3],0,-24),Vector3(s.plan.STOPS[4],0,-24)]:
		nav.set_destination("library")
		nav.refresh(1,start)
		print(start,"  ",nav.points.size(),"   ",nav.points.slice(0,3)," ... ",nav.points.slice(-3))
	print("Bad routes ",issues)
	quit(0 if issues.size()==0 else 1)
