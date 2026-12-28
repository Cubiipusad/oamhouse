extends SceneTree
## Contact proofs for the four wardrobe rigs. Run with -- <out> [cast|portrait|detail|pose].
const Actor=preload("res://rooms/wardrobe_actor.gd")
const Builder=preload("res://build.gd")
const Interiors=preload("res://interior.gd")
var b
var camera
var out
var cast=[]
func _initialize():call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1920,1080) if "full" in args else Vector2i(1024,672)
	out=args[0] if args.size() else OS.get_user_data_dir()
	var what=args[1] if args.size()>1 else "cast"
	DirAccess.make_dir_recursive_absolute(out)
	b=Builder.new()
	root.add_child(b)
	b.init(10.,10.,4.6)
	Interiors.environment(b)
	b.box(Vector3(0,-.05,0),Vector3(20,.1,20),"tile")
	b.box(Vector3(0,1.9,2.6),Vector3(15,5,.25),"stone")
	b.box(Vector3(0,.1,2.47),Vector3(15,.2,.07),"bronze")
	b.light(Vector3(-1.1,2.66,-1.55),Color("fff3df"),3.2,5.73)
	b.light(Vector3(1.87,1.676,-1.021),Color("d9efff"),1.88,5.3)
	b.light(Vector3(.384,2.52,1.21),Color("ffe1bd"),4.231,5.531)
	for i in 4:
		var actor=Actor.new()
		b.add_child(actor)
		actor.fit(i)
		actor.clock=1.02+i*.118
		actor.pose(.01,Vector3((1.5-i)*1.003,0,0),.076*(1.5-i),.015,Vector3.ZERO,false)
		cast.append(actor)
	b.finish()
	camera=Camera3D.new()
	b.add_child(camera)
	camera.near=.024
	if DisplayServer.get_name()=="headless":
		for i in 4:
			var model=cast[i]
			for action in 4:
				for frame in 45:
					model.pose(.016,Vector3.ZERO,0.,.4,Vector3.FORWARD*3.5*action,action==2,action==3)
				model.rig.force_update_all_bone_transforms()
				for id in model.rig.get_bone_count():
					assert(model.rig.get_bone_global_pose(id).is_finite())
			model.fit((i+1)%4)
			assert(model.rig.get_bone_count()==16 and model.selection==(i+1)%4)
		print("Wardrobe cast passed")
		quit()
		return
	if what=="cast" or what=="all":
		await shot("cast",Vector3(0,1.477,-5.03),Vector3(0,1.014,0),31.1)
		await shot("profiles",Vector3(0,1.112,-5.18),Vector3(0,.965,0),30.8,1.44)
		await shot("reverse",Vector3(0,1.146,-5.18),Vector3(0,.965,0),30.8,PI)
	if what in ["pose","all"]:
		for a in 3:
			for i in 4:
				var person=cast[i]
				person.clock=1.102
				person.wave_left=0.
				person.attentive=0.
				for j in 38+i*7:
					if a==0 and j==0:person.wave()
					person.pose(.016,Vector3((1.5-i)*1.147,0,0),i*.45-.415,.03,Vector3.FORWARD*(0. if a==0 else 3.4),a==2)
			await shot("action_%d"%a,Vector3(0,1.554,-5.346),Vector3(0,1.087,0),34.)
	if what in ["portrait","detail","all"]:
		for i in 4:
			var actor=cast[i]
			for item in cast:item.visible=actor==item
			actor.clock=.74
			actor.pose(.828,Vector3.ZERO,.105 if i%2==0 else -.24,.01,Vector3.ZERO,false)
			if what in ["portrait","all"]:await shot("portrait_%d"%i,Vector3(0,1.53,-1.951),Vector3(0,1.239,0),42.)
			if what in ["detail","all"]:await shot("detail_%d"%i,Vector3(.13,1.475,-1.019),Vector3(0,1.336,0),44.)
	quit()

func shot(id,pos,aim,fov,angle=0.):
	if angle!=0.:
		for actor in cast:actor.rotation.y=angle
	camera.fov=fov
	camera.position=pos
	camera.look_at(aim)
	for j in 5:await process_frame
	var result=root.get_texture().get_image().save_png(out.path_join(id+".png"))
	print(id,"  ",result)
