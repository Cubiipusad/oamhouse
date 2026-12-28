extends SceneTree
## A first-row fit check against the same armchairs, stage aim and seat gap
## as the hall. Skinning is evaluated here even with no GPU.
const Actor=preload("res://rooms/wardrobe_actor.gd")
const Bank=preload("res://rooms/halls_seating.gd")
const Plan=preload("res://rooms/halls_routes.gd")
const B=preload("res://build.gd")
const I=preload("res://interior.gd")
var subjects=[]
var room
var camera
var output
var pivot
var failures=[]
var checks=0
var gui=false
var seat_info=[]

func _initialize():call_deferred("run")

func verify(ok,message):
	checks+=1
	if not ok:failures.append(message)

func bounds(actor,stride:int=1):
	var body=skin_bounds(actor.figure.mesh,actor.rig,stride)
	if actor.selection>=Actor.FIRST:body=body.merge(skin_bounds(actor.folded.jewel.mesh,actor.rig,stride))
	return body

func skin_bounds(mesh,skeleton,stride):
	var a=mesh.surface_get_arrays(0)
	var points=a[Mesh.ARRAY_VERTEX]
	var bones=a[Mesh.ARRAY_BONES]
	var w=a[Mesh.ARRAY_WEIGHTS]
	skeleton.force_update_all_bone_transforms()
	var tx=[]
	for i in skeleton.get_bone_count():
		tx.append(skeleton.get_bone_global_pose(i)*skeleton.get_bone_global_rest(i).affine_inverse())
	var result=AABB()
	for i in range(0,points.size(),stride):
		var world=(tx[bones[i*4]]*points[i])*w[i*4]
		for slot in range(1,4):
			if w[i*4+slot]>0.:
				world+=(tx[bones[i*4+slot]]*points[i])*w[i*4+slot]
		result=AABB(world,Vector3.ZERO) if i==0 else result.expand(world)
	return result

func animate(dt,perched:bool,velocity:Vector3=Vector3.ZERO,jump:bool=false):
	for i in subjects.size():
		var destination=seat_info[i][0]+seat_info[i][1]*.103
		var face=seat_info[i][1]
		var yaw=atan2(-face.x,-face.z)
		if not perched:destination=pivot+Vector3((i-1.5)*.974,0.,-1.421)
		subjects[i].pose(dt,destination,yaw,0.,velocity,perched,jump)

func run():
	gui=DisplayServer.get_name()!="headless"
	var args=OS.get_cmdline_user_args()
	var folds="folds" in args
	output=args[0] if args.size() else OS.get_user_data_dir()
	if gui:
		DirAccess.make_dir_recursive_absolute(output)
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1920,1080) if "full" in args else Vector2i(1200,736)
	room=B.new()
	root.add_child(room)
	room.init(68,100,35)
	I.environment(room)
	room.set_meta("hall_optics",[])
	Bank.new().build(room)
	pivot=(Plan.seat_position(1,37)+Plan.seat_position(1,40))*.5
	room.box(pivot+Vector3(0,-.084,0),Vector3(24,.159,27),"carpet")
	room.box(pivot+Vector3(0,2.671,5.311),Vector3(20,5.6,.256),"stone")
	room.light(pivot+Vector3(-.348,3.012,-1.817),Color("ffebd7"),3.38,7.53)
	room.light(pivot+Vector3(2.613,1.349,-2.023),Color("dceffe"),2.043,5.664)
	room.light(pivot+Vector3(-1.323,2.798,1.448),Color("ffdbac"),3.55,6.938)
	room.finish()
	for i in 4:
		var body=Actor.new()
		room.add_child(body)
		body.fit(4+i%3 if folds else i)
		body.clock=.644+i*.272
		subjects.append(body)
		seat_info.append(room.seats[36+i])
	camera=Camera3D.new()
	room.add_child(camera)
	animate(.01,false)
	for i in 4:
		var box=bounds(subjects[i])
		var label=Actor.LABELS[subjects[i].selection]
		print("Standing  ",label,"  ",box)
		verify(box.size.y>.768 and box.end.y<1.978,"Standing "+label)
		if folds:verify(box.position.y>-.018 and box.position.y<.02,"Boots grounded "+label)
	if gui:await photo("upright",Vector3(0,1.625,-5.644),Vector3(0,1.02,-1.421),34.)
	for j in 39:animate(.016,false,Vector3(-1,0,-4.1))
	if gui:await photo("moving",Vector3(-.625,1.524,-5.927),Vector3(0,1.04,-1.421),33.)
	for j in 32:animate(.016,false,Vector3(0,4.62,-1.579),true)
	for i in 4:
		var box=bounds(subjects[i],17)
		verify(box.is_finite() and box.size.y>.732,"Airborne "+Actor.LABELS[subjects[i].selection])
	for j in 59:animate(.016,true)
	for i in 4:
		var box=bounds(subjects[i])
		var label=Actor.LABELS[subjects[i].selection]
		print("Seated  ",label,"  ",box)
		verify(box.size.x<Plan.SEAT_SPACE-.015,"Width "+label)
		if folds:
			verify(box.position.y>-.018 and box.position.y<.022,"Seated soles "+label)
			verify(box.position.z>-.561 and box.end.z<.289,"Chair pitch "+label)
		else:
			verify(box.position.y>.435,"Above cushion "+label)
			verify(box.position.z>-.293 and box.end.z<.289,"Depth "+label)
		verify(box.end.y<1.521,"Sight line "+label)
	if gui:
		await photo("perched",Vector3(0,1.128,-3.808),Vector3(0,.943,0),31.)
		await photo("perched_side",Vector3(-1.794,1.553,-2.151),Vector3(.21,.949,.017),43.)
		await photo("perched_top",Vector3(0,3.867,-.278),Vector3(0,.932,.044),40.)
	for body in subjects:body.wave()
	for j in 80:
		animate(.016,true)
		if j%12!=7:continue
		for i in 4:
			var box=bounds(subjects[i],11)
			verify(box.size.x<Plan.SEAT_SPACE,"Greeting "+Actor.LABELS[subjects[i].selection])
			verify(box.position.y>(-.021 if folds else .422) and box.end.y<1.571,"Greeting height "+Actor.LABELS[subjects[i].selection])
	if gui:await photo("waving",Vector3(0,1.333,-3.713),Vector3(0,.955,0),32.)
	print("COMPANION SEATING   ",checks-failures.size(),"/",checks,"   ",failures)
	quit(1 if failures else 0)

func photo(id,position,aim,fov):
	camera.position=pivot+position
	camera.look_at(pivot+aim)
	camera.fov=fov
	for j in 6:await process_frame
	var result=root.get_texture().get_image().save_png(output.path_join(id+".png"))
	print(id,"  ",result)
