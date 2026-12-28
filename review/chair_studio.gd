extends SceneTree
## Isolate seating from the theatre construction. Pass "full" first to
## also exercise the fitted seats in the live auditorium and technical light.
const B=preload("res://build.gd")
const Chairs=preload("res://rooms/halls_seating.gd")
const P=preload("res://rooms/halls_routes.gd")
const SHOTS={
	"front":[[-.041,1.215,-19.417],[1.74,.512,-18.48],50.],
	"rear":[[.257,1.562,-17.122],[1.83,.659,-18.47],51.],
	"seat":[[1.375,1.197,-18.405],[1.696,.57,-18.515],57.],
	"arms":[[.127,.71,-19.678],[1.5,.533,-18.426],43.],
	"cloth":[[1.351,1.13,-17.775],[1.331,.867,-18.224],36.],
	"fan":[[0.,3.029,-8.551],[2.,.476,-17.856],42.],
	"rows":[[.38,1.728,-22.975],[12.56,2.27,-6.551],48.],
	"rearview":[[0.,11.753,13.943],[0.,1.38,-12.04],46.],
	"number":[[1.365,.913,-18.957],[1.085,.653,-18.552],44.],
	"back":[[-1.412,1.194,-14.326],[3.184,.65,-18.456],32.],
	"seated":[[1.376,1.408,-16.102],[1.191,.659,-33.534],49.],
	"stage":[[5.145,3.12,-30.591],[1.537,4.56,13.4],55.],
}
func _initialize():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_size=Vector2i(1152,678)
		root.size=root.content_scale_size
	call_deferred("run")

func _studio(b):
	# Use the same datum and slopes as the live bowl so the shoe and
	# rolled underside can be inspected even while the shell is changing.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for deck in 3:
		var start=[P.FRONT,P.FIRST,P.SKY_FIRST][deck]
		for i in range(-106,106):
			var corners:=[]
			for j in 4:
				var x:=float(i+(1 if j in [1,2] else 0))*.25
				var z:float=(P.BACK if j>=2 else start)-P.sag(x)
				var y:=P.upper_y(x,z) if deck==2 else P.floor_y(x,z,deck==1)
				corners.append(Vector3(x,y,z))
			for k in [0,1,2,2,3,0]:st.add_vertex(corners[k])
			for end in [0,2]:
				for k in [0,1,2,2,3,0]:
					var q:Vector3=corners[end+(1 if k in [0,3] else 0)]
					if k>=2:
						q.z+=.97 if end==2 else (-7.23 if deck==0 else -.889)
					st.add_vertex(q)
	st.generate_normals()
	var carpet:=MeshInstance3D.new()
	carpet.mesh=st.commit()
	carpet.material_override=b.mat("carpet")
	b.add_child(carpet)
	b.box(Vector3(0,10,34.5),Vector3(68,32,.269),"stone")
	b.box(Vector3(0,10,-26.1),Vector3(68,32,.269),"stone")
	b.box(Vector3(0,28.,0),Vector3(68,.186,70),"ivory")
	for s in [-1.,1.]:
		b.box(Vector3(s*32.1,10,4.),Vector3(.311,32.14,61),"stone")
		b.box(Vector3(s*1.018,.024,-20.76),Vector3(.039,.012,4.65),"goldlight")
		for tier in 3:
			b.box(Vector3(s*25.435,P.ledge(tier)-.226,-11.47),Vector3(3.15,.452,27.65),"stone")
			b.box(Vector3(s*28.911,P.rear_box(tier)-.226,-11.47),Vector3(2.96,.452,27.65),"stone")
	for x in [-17.,-3.1,2.,16.2]:
		for z in [-19.5,-11.,-2.,7.,16.]:
			b.light(Vector3(x,7.8,z),Color(1.,.834,.612),3.2,13.72)
	b.set_meta("hall_optics",[])
	b.set_meta("hall_lamps",[])
	Chairs.new().build(b)

func _test_meshes() -> int:
	var errors:=0
	for mesh in Chairs.frames:
		var arrays:Array=mesh.surface_get_arrays(0)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var triangles:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var edges:={}
		for i in v.size():
			if not v[i].is_finite() or absf(n[i].length()-1.)>.01:errors+=1
		for i in range(0,triangles.size(),3):
			var tri:=[triangles[i],triangles[i+1],triangles[i+2]]
			var a:=v[tri[0]]
			var b:=v[tri[1]]
			var c:=v[tri[2]]
			if (b-a).cross(c-a).length_squared()<.00000000000001:errors+=1
			for j in 3:
				var edge:=Vector2i(tri[j],tri[(j+1)%3])
				if edges.has(edge):errors+=1
				edges[edge]=true
		for edge in edges:
			if not edges.has(Vector2i(edge.y,edge.x)):errors+=1
	print("Invalid chair edges or normals: ",errors)
	return errors

func run():
	var opts=OS.get_cmdline_user_args()
	var world=Node3D.new()
	root.add_child(world)
	current_scene=world
	var b=B.new()
	world.add_child(b)
	b.init(68.,100.,35.)
	var start=Time.get_ticks_usec()
	var full=opts.has("full")
	var check=DisplayServer.get_name()=="headless"
	if full:
		load("res://interior.gd").build(b,"keynote")
	else:_studio(b)
	b.finish()
	var elapsed=(Time.get_ticks_usec()-start)*.001
	var layers={}
	for node in b.get_children():
		if node is MultiMeshInstance3D and node.material_override is ShaderMaterial and node.material_override.shader==Chairs.FABRIC:
			var a=node.multimesh
			var n=a.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
			var k=node.visibility_range_begin
			if not layers.has(k):layers[k]=[n,0,0]
			layers[k][1]+=1
			layers[k][2]+=a.instance_count
	print(b.seats.size()," seats, ",b.shell.get_child_count()," colliders, ",snappedf(elapsed,.1)," ms. Triangles, blocks, instances by distance ",layers)
	for i in 3:await physics_frame
	if check:
		var state=b.get_world_3d().direct_space_state
		var query=PhysicsShapeQueryParameters3D.new()
		var capsule=CapsuleShape3D.new()
		capsule.height=1.787
		capsule.radius=.315
		query.shape=capsule
		var labels=b.get_meta("seat_labels")
		var failures=_test_meshes()
		var spans:=0
		var blocked_views:=0
		var marker=b.get_meta("seat_lights")
		var entries=0
		var matching={}
		for i in b.seats.size():matching[labels[i]]=b.seats[i][0]
		for row in range(1,P.ROWS_TOTAL+1):
			for place in range(1,P.seat_count(row)+1):
				var text="Row %02d  ·  Seat %02d"%[row,place]
				var p=P.seat_position(row,place)
				if not matching.has(text) or not p.is_equal_approx(matching[text]):
					failures+=1
					if failures<7:print("Mismatch ",text)
				if place in [1,2,14,18,26,34,54,70]:
					marker.mark(b.to_global(p))
					if marker.highlighted!=Vector2(row,place):failures+=1
				var dest=P.seat_target(row,place)
				query.transform=Transform3D(Basis.IDENTITY,dest+Vector3.UP*.928)
				var blocked=state.intersect_shape(query,1)
				if not blocked.is_empty():
					if failures<7:print("Blocked ",text," at ",dest)
					failures+=1
				if place>1 and (P.is_box(row) or place not in [18,36,54]):
					var last:=P.seat_target(row,place-1)
					for j in [0.25,0.5,0.75]:
						query.transform=Transform3D(Basis.IDENTITY,dest.lerp(last,j)+Vector3.UP*.928)
						if not state.intersect_shape(query,1).is_empty():
							if failures<7:print("Blocked crossing ",text)
							failures+=1
						spans+=1
				if not full:
					var face:Vector3=b.seats[entries][1]
					var ray:=PhysicsRayQueryParameters3D.create(p+face*.103+Vector3.UP*1.18,P.DAIS+Vector3.UP*1.6)
					if not state.intersect_ray(ray).is_empty():
						blocked_views+=1
						if blocked_views<6:print("Obstructed ",text)
				entries+=1
		marker.mark()
		if marker.highlighted!=Vector2.ZERO:failures+=1
		print(spans," passage samples, ",blocked_views," obscured stage views")
		print(entries," destinations, ",failures," failures")
		quit(1 if failures else 0)
		return
	var env=load("res://interior.gd").environment(world)
	var eye=Camera3D.new()
	world.add_child(eye)
	env.ambient_light_energy=.284
	eye.near=.044
	var dir=OS.get_environment("TEMP").path_join("oam-chair-studio")
	DirAccess.make_dir_recursive_absolute(dir)
	var prefix="hall_" if full else "desk_"
	if opts.has("mark"):
		b.get_meta("seat_lights").mark(b.to_global(P.seat_position(1,36)))
		prefix="marked_"+prefix
	if opts.has("dim"):
		b.get_meta("seat_lights").cover.set_shader_parameter("dimmers",Vector4(.05,.78,.26,.06))
		prefix="dim_"+prefix
	for label in SHOTS:
		if not opts.is_empty() and not opts.has(label):continue
		var shot=SHOTS[label]
		eye.position=Vector3(shot[0][0],shot[0][1],shot[0][2])
		eye.look_at(Vector3(shot[1][0],shot[1][1],shot[1][2]))
		eye.fov=shot[2]
		for j in 6:await process_frame
		var file=dir.path_join(prefix+label+".png")
		print(label,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws,  ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," triangles")
		root.get_texture().get_image().save_png(file)
	quit()
