extends SceneTree
## Local architectural views and capsule checks for the adjoining suites.
const B=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Members=preload("res://rooms/members.gd")
const SIZES={"council":Vector3(24.,9.8,26.),"visiting":Vector3(7.75,4.6,17.51),"breakout":Vector3(12.,4.6,7.51),"cinema":Vector3(12,4.6,15.76),"coursepacks":Vector3(11.5,4.6,4.22),"well":Vector3(12,4.6,15.76),"chapel":Vector3(7.75,5.38,17.51),
	"international":Vector3(13,4.6,15.76),"staffhub":Vector3(24,4.6,15.76)}
const SHOTS={
	"council":[[0,1.693,11.475,.03,2.921,-7.522,67.],[-8.725,1.666,4.127,1.09,2.648,-6.622,75.],[4.352,1.816,-5.52,.086,2.409,6.933,75.],[.478,2.024,-3.403,.361,1.982,-9.683,75.],[10.85,1.697,.48,11.13,1.705,-11.433,72.],[10.34,1.765,-15.333,.446,1.734,-15.366,72.],[-1.205,1.641,-15.795,3.237,1.717,-13.601,76.]],
	"visiting":[[-.044,1.682,-8.211,-.544,1.742,-3.141,74.],[0.,1.667,-3.852,.0,1.718,3.616,68.],[2.394,1.661,-1.345,2.556,1.52,3.362,76.],[.006,1.681,3.649,.0,1.582,8.521,75.]],
	"breakout":[[0.,1.665,3.416,0.,1.703,-2.66,77.],[-4.614,1.692,2.563,2.68,1.531,-.647,77.],[3.377,1.644,2.856,-1.366,1.477,-1.836,76.]],
	"cinema":[[.122,1.697,6.942,0,1.939,-7.34,60.],[-3.921,1.716,5.038,.422,1.714,-5.123,67.],[4.283,1.617,-3.392,0,1.742,6.048,78.],[3.07,1.617,6.48,3.,1.321,5.139,75.]],
	"coursepacks":[[-4.794,1.661,1.312,-.671,1.434,-1.315,75.],[4.709,1.721,-.893,-1.138,1.44,.612,74.]],
	"well":[[-3.25,1.642,7.475,-3.25,1.652,3.158,74.],[-2.477,1.689,2.476,.33,1.458,-2.87,72.],[.081,1.619,-.378,0,1.011,-2.557,71.]],
	"chapel":[[0,1.709,-7.967,0,1.786,5.398,65.],[.672,1.702,1.281,-.117,1.921,5.658,73.]],
	"international":[[3.25,1.692,7.248,3.25,1.711,-5.44,67.],[3.07,1.683,2.543,-.891,1.578,-2.41,74.],[-3.971,1.642,-4.992,.656,1.733,-.212,73.],[.01,1.683,.067,0,2.192,-2.473,71.],[-2.706,1.713,-1.257,-3.126,1.734,2.516,73.],[2.058,1.707,-.773,5.943,1.647,-2.47,76.],[-2.781,1.708,-4.773,-4.441,1.112,-2.591,77.]],
	"staffhub":[[-3.25,1.692,7.248,-3.25,1.711,-5.44,67.],[1.218,1.671,-4.088,-5.884,1.683,-5.041,79.],[6.683,1.734,1.847,6.73,1.632,-7.444,76.],[-6.6,1.712,3.945,-6.73,1.467,.13,71.],[5.781,1.194,1.33,6.917,1.673,-5.442,68.],[-6.964-.287,1.196,-5.823,-7.251,1.057,-6.643,68.],[3.587,1.661,5.459,4.894,1.595,5.461,76.],[2.654,1.661,-4.263,7.709,1.464,.911,73.],[-9.313,1.196,-5.823,-9.313,1.057,-6.643,68.],[-4.041,1.196,-5.823,-4.041,1.057,-6.643,68.]]
}
const PATHS={
	"council":[[0,11.75,9.4,10.67],[9.4,10.67,11.12,4.99],[11.12,4.99,11.12,-13.51],[11.12,-13.51,11.12,-15.36],[11.12,-15.36,.34,-15.36],[0,11.75,-9.4,10.67],[-9.4,10.67,-11.12,4.99],[-11.12,4.99,-11.12,-13.51],[-11.12,-13.51,-11.12,-15.36],[-11.12,-15.36,.34,-15.36]],
	"visiting":[[0.,-8.742,0.,4.788],[0.,-6.155,-2.319,-6.155],[0.,.607,-2.483,.607],[0.,.607,2.483,.607],[0.,4.788,-2.421,4.788],[0.,4.788,2.421,4.788]],
	"breakout":[[0.,3.711,0.,-.438],[0.,.345,3.097,.345],[0.,.345,-2.041,.345],[3.097,-1.895,3.097,2.211]],
	"cinema":[[0.,7.8,0.,-3.19],[0.,-3.19,0.,-5.52],[-4.60,6.244,-4.60,-8.04],[0.,6.393,-4.60,6.393],[4.851,6.438,3.07,6.438]],
	"coursepacks":[[-4.85,2.104,-4.85,.166],[-4.85,.166,3.021,.166],[3.021,.166,3.021,-2.093]],
	"well":[[-3.25,7.81,-3.25,.283],[-3.25,.283,0.,-.565]],
	"chapel":[[0.,-8.651,0.,4.417]],
	"international":[[3.25,7.83,3.25,1.14],[3.25,1.14,0.,1.14],[0.,1.14,0.,-.1],[0.,-.1,2.626,-.1],[2.626,-.1,2.626,-5.952],[2.626,-5.952,-5.612,-5.952],[-2.806,-5.952,-2.806,-3.784],[0.,-.1,-1.314,-.1],[-.721,-.1,-.721,1.466],[-1.314,-.1,-3.401,-.293]],
	"staffhub":[[-3.25,7.82,-3.25,2.32],[-3.25,3.62,-6.6,3.62],[-6.6,3.62,-6.6,2.31],[-3.25,2.32,0.,-.1],[0.,-.1,3.34,-.1],[3.34,-.1,3.34,-2.32],[3.34,-2.32,4.11,-2.32],
		[3.34,-2.33,11.078,-2.33],[3.34,-.067,11.078,-.067],[3.34,2.2,11.078,2.2],[3.34,-2.33,3.34,2.2],[7.062,-2.336,7.062,2.2],[11.078,-2.336,11.078,2.2],
		[-3.25,5.516,3.68,5.516],[3.68,4.423,3.68,6.61],[.0,-.1,.0,-4.595],[.0,-4.595,-11.09,-4.595],
		[-9.313,-4.595,-9.313,-4.973],[-7.251,-4.595,-7.251,-4.973],[-4.041,-4.595,-4.041,-4.973]],

}
func _initialize():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_size=Vector2i(1120,675)
	call_deferred("_render")


func _render():
	var base:=Node3D.new()
	root.add_child(base)
	current_scene=base
	var env=Interior.environment(base)
	env.ambient_light_energy=.291
	var camera:=Camera3D.new()
	camera.near=.044
	base.add_child(camera)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.32
	capsule.height=1.787
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	var count:=0
	var failed:=0
	for id in OS.get_cmdline_user_args():
		if not id in SIZES:continue
		var x:Vector3=SIZES[id]
		var b=B.new()
		base.add_child(b)
		b.init(x.x,x.z,x.y)
		if id in ["international","staffhub"]:load("res://rooms/communications.gd").new().build(b,id)
		elif id=="council":
			Interior.build(b,"council")
			if FileAccess.file_exists("res://rooms/council_annex.gd"):
				var extension=B.new()
				b.add_child(extension)
				extension.init(24.14,4.,4.6)
				extension.position=Vector3(.34,0,-15.51)
				extension.rotation.y=PI
				load("res://rooms/council_annex.gd").new().furnish(extension,"retiring")
				extension.finish()
				print("Gallery: ",extension.seats.size()," seats, ",extension.terminals.size()," terminals")
		elif id in ["visiting","breakout"]:load("res://rooms/civic.gd").new().furnish(b,id)
		else:Members.new().build(b,id)
		b.finish()
		if b.has_meta("comm_controller"):
			var board=b.get_meta("comm_controller")
			for i in 3:print("Mode ",board.advance())
			if b.has_meta("staff_forms"):
				for j in 3:
					for k in 4:print("Office ",b.get_meta("staff_terminals").advance(j))
				for i in 3:print("Issue ",board.forms())
		if b.has_meta("well_controller"):b.get_meta("well_controller").pour()
		print(id,": ",b.seats.size()," seats, ",b.terminals.size()," terminals, ",b.fixtures.size()," lamps")
		for i in 3:await physics_frame
		if id=="staffhub":
			var visible=0
			var approaches=0
			var space=b.get_world_3d().direct_space_state
			for pair in b.seats:
				var origin:Vector3=pair[0]
				var forward:Vector3=pair[1]
				var found=false
				for step in 24:
					var q=origin+Vector3.UP*.916+forward.rotated(Vector3.UP,TAU*step/24.)*.822
					query.transform=Transform3D(Basis.IDENTITY,q)
					if space.intersect_shape(query).is_empty():
						found=true
						approaches+=1
						break
				if not found:
					print("No seat approach ",origin)
					failed+=1
				if origin.x<3.:continue
				var eyes=origin+Vector3.UP*1.183+forward*.103
				for goal in [Vector3(6.982,3.582,-5.386),Vector3(4.878,1.688,-5.386),Vector3(9.102,1.688,-5.386)]:
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes,goal)).is_empty():visible+=1
					else:
						print("No clear view from ",eyes," → ",goal)
						failed+=1
			print("Clear staff seats ",approaches," / ",b.seats.size(),", training sightlines ",visible," / 24")
		for v in PATHS.get(id,[]):
			var a:=Vector3(v[0],.916,v[1])
			var q:=Vector3(v[2],.916,v[3])
			var total:=ceili(a.distance_to(q)/.12)
			for i in total+1:
				var p:=a.lerp(q,float(i)/total)
				if id=="chapel" and p.z>3.12:p.y+=.041+.232*clampf((p.z-3.353)/.601,.0,1.)
				if id=="cinema" and absf(p.x)<.955:p.y+=.407*clampf((-p.z-3.261)/.916,.0,1.)
				query.transform=Transform3D(Basis.IDENTITY,p)
				var hits=b.get_world_3d().direct_space_state.intersect_shape(query)
				count+=1
				if hits.size():
					print(id," blocked ",p)
					failed+=1
					break
		if DisplayServer.get_name()!="headless":
			var index:=0
			for v in SHOTS[id]:
				camera.position=Vector3(v[0],v[1],v[2])
				camera.look_at(Vector3(v[3],v[4],v[5]))
				camera.fov=v[6]
				for i in 6:await process_frame
				var path:=OS.get_user_data_dir().path_join("members_%s_%s.png"%[id,index])
				root.get_texture().get_image().save_png(path)
				index+=1
		b.queue_free()
		await process_frame
	print(count," capsule checks • ",failed," obstructions")
	quit(failed)
