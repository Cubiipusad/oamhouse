extends SceneTree
## Audit the generated route centres against the architectural collision bodies.
const P=preload("res://plan.gd")
var obstacles={}
var sources={}
var traces=0
var samples=0
var s
var h
var query
var owners={}
var space

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func audit(start,title,id):
	var nav=h.route
	nav.set_destination(id)
	if nav.refresh(1,start):return
	if nav.points.size()<2:
		print("Empty ",title," -> ",id)
		return
	var line=nav.Lens._soft(nav.points)
	traces+=1
	for j in range(1,line.size()):
		var a=line[j-1]
		var b=line[j]
		var count=maxi(1,ceili(a.distance_to(b)*4))
		for k in range(count):
			var feet=a.lerp(b,float(k)/count)
			var rise=.21 if absf(b.y-a.y)>.072 else 0.0
			query.transform=Transform3D(Basis.IDENTITY,feet+Vector3.UP*(.966+rise))
			samples+=1
			for hit in space.intersect_shape(query,6):
				if not owners.has(hit.collider):continue
				var room=owners[hit.collider]
				var key=room+" #"+str(hit.shape)
				if not obstacles.has(key):
					var blocker=hit.collider.get_child(hit.shape)
					obstacles[key]=[blocker.global_position,feet,title+" -> "+id]
					print(key," centre ",blocker.global_position," route ",feet," on ",title," -> ",id)

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	for i in 3:await physics_frame
	s=h.site
	space=h.get_world_3d().direct_space_state
	query=PhysicsShapeQueryParameters3D.new()
	var body=CapsuleShape3D.new()
	body.height=1.688
	body.radius=.305
	query.shape=body
	for key in s.parts:owners[s.parts[key].shell]=key
	for i in [0,1,2,3]:
		var start=Vector3(15,P.LEVELS[i],2.03)
		for dest in s.plan.level_ids[i]:
			audit(start,"lift C "+str(i),dest)
			audit(Vector3(-68,P.LEVELS[i],-1.09),"lift A "+str(i),dest)
			if i==1:
				audit(Vector3(0,0,45.81),"arrival",dest)
				audit(s.plan.goal(dest),dest,"court")
			if i==3:
				audit(s.plan.goal(dest),dest,"atlas")
				audit(s.plan.goal("atlas"),"atlas",dest)
	for a in ["court","gallery","bookshop","reception","atrium","apartment","office","atlas","gardens"]:
		for q in ["keynote","gallery","atrium","bookshop","reception","court","sanctum","atlas","gardens"]:
			if a!=q:audit(s.plan.goal(a),a,q)
	for r in s.plan.SUITES:
		for i in s.plan.SUITES[r].size():
			var id=r+"/"+str(i)
			audit(s.plan.goal(id),id,"court")
			for j in s.plan.SUITES[r].size():
				if i!=j:audit(s.plan.goal(id),id,r+"/"+str(j))
	for a in [Vector3(0,4.11,10.94),Vector3(-9.76,4.11,1),Vector3(9.76,4.11,2),Vector3(-4.299,.493,-8.374), Vector3(4.299,.493,-8.374), Vector3(-1.83,0,-5.3)]:
		audit(s.parts.ceremony.to_global(a),"ceremony "+str(a),"court")
	for a in [Vector3(0,1.176,-30.8),Vector3(0,3.72,27),Vector3(-12.05,3.72,27),Vector3(-23.34,3.72,27),Vector3(0,0,-22.7),Vector3(6,0,-22.7),Vector3(-10.5,1.176,-30.8),Vector3(-9,3.72,27),preload("res://rooms/halls_routes.gd").BALCONY,preload("res://rooms/halls_routes.gd").BOOTH,Vector3(25.7,3.72,27)]:
		audit(s.parts.keynote.to_global(a),"keynote "+str(a),"court")
	for a in [Vector3(4.2,0,-21.54),Vector3(0,0,-34.36),Vector3(14.04,0,-4.84),Vector3(-14.1,0,-32.339),Vector3(12.92,0,-35.04)]:
		audit(s.parts.gardens.to_global(a),"garden "+str(a),"court")
	for a in [Vector3(21.209,0,41),Vector3(-17.995,0,39.378),Vector3(11.715,0,51.731),Vector3(-8.475,0,47.263),Vector3(-19.93,0,34.074)]:
		audit(a,"court "+str(a),"library")
	for a in [Vector3(-5.726,0,-21.54),Vector3(0,0,-35.59),Vector3(2.9,0,-33.1),Vector3(-2.796,0,-32.52),Vector3(1.872,0,-35.12),Vector3(6.489,0,-30.07),Vector3(11.581,6.52,-17.441),Vector3(-10.578,6.52,-18.216),Vector3(4.619,6.52,-12.223)]:
		audit(a,"atrium "+str(a),"library")
	print("Audited ",traces," walking routes with ",samples," samples and ",obstacles.size()," obstacles.")
	quit(1 if obstacles else 0)
