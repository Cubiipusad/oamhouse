extends SceneTree
## Isolated previews and collision checks for L05, W06 and W07.
## godot --script review/ritual.gd -- <output> foundation|watchhall|regalia [full]
const Build=preload("res://build.gd")
const Interiors=preload("res://interior.gd")
const SIZES={"foundation":Vector3(24.75,4.60,20),"watchhall":Vector3(29.,8.8,25.76),"regalia":Vector3(16.5,4.6,14.)}
const VIEWS={
	"foundation":[
		["hall",Vector3(-8.063,1.628,-.081),Vector3(1.193,1.838,0),56],
		["plinth",Vector3(-1.895,1.957,-1.112),Vector3(1.2,1.335,0),44],
		["copper",Vector3(.116,1.926,-.411),Vector3(1.2,1.688,0),37],
		["dais",Vector3(2.015,1.941,-1.22),Vector3(-4.267,1.844,-2.04),70],
		["foyer",Vector3(-8.026,1.692,.877),Vector3(-9.01,4.182,-4.9),68],
		["arrival",Vector3(-11.25,1.665,-9.382),Vector3(-7.119,2.317,-4.155),69],
		["row",Vector3(-2.964,1.321,5.723),Vector3(1.226,1.545,0.),61],
		["overview",Vector3(-5.33,3.394,-6.814),Vector3(1.042,.944,.21),63]
	],
	"watchhall":[
		["assembly",Vector3(0,1.669,-10.993),Vector3(0,2.429,5.643),63],
		["throne",Vector3(0,1.654,-2.219),Vector3(0,2.625,7.1),68],
		["rapier",Vector3(.767,1.674,-1.423),Vector3(0,1.197,0),47],
		["officer",Vector3(-3.191,1.787,4.575),Vector3(11.435,2.009,2.31),60],
		["east",Vector3(10.87,1.785,4.569),Vector3(-1.,1.761,.7),56],
		["portal",Vector3(0,1.995,10.737),Vector3(.374,2.634,-1.457),65],
		["door",Vector3(8.717,1.71,7.86),Vector3(14.5,1.599,10.78),62],
		["watch",Vector3(7.863,3.784,-7.16),Vector3(0,2.173,3.405),65],
	],
	"regalia":[
		["lounge",Vector3(-7.808,1.68,.154),Vector3(0,1.554,.182),64],
		["table",Vector3(-4.811,1.682,-4.171),Vector3(.28,1.64,2.97),66],
		["honours",Vector3(3.69,1.569,1.432),Vector3(7.625,1.514,.164),59],
		["back",Vector3(6.658,2.031,-5.7),Vector3(-2.1,1.134,.324),66]
	]
}
var failures:=0
var passes:=0

func _initialize():call_deferred("_review")

func _review():
	var args=OS.get_cmdline_user_args()
	var headless:=DisplayServer.get_name()=="headless"
	if not headless:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1920,1080) if "full" in args else Vector2i(1200,720)
	var out=args[0] if args.size() else OS.get_user_data_dir()
	var id=args[1] if args.size()>1 else "foundation"
	DirAccess.make_dir_recursive_absolute(out)
	var b=Build.new()
	root.add_child(b)
	var size:Vector3=SIZES[id]
	b.init(size.x,size.z,size.y)
	Interiors.environment(b)
	var kit=load("res://rooms/"+("foundation" if id=="foundation" else "watch_ritual")+".gd")
	if not kit or not kit.can_instantiate():
		quit(1)
		return
	var clock:=Time.get_ticks_msec()
	kit.new().build(b,id)
	print(id,": ",b.batch.size()," batches, ",b.shell.get_child_count()," colliders, ",b.seats.size()," positions, ",b.fixtures.size()," fixtures")
	b.finish()
	print("Built in ",Time.get_ticks_msec()-clock,"ms")
	var camera=Camera3D.new()
	camera.near=.035
	b.add_child(camera)
	if headless:
		await physics_frame
		await physics_frame
		run_checks(b,id)
		print("Passed ",passes,", failures ",failures)
		quit(1 if failures>0 else 0)
		return
	for frame in VIEWS[id]:
		if args.size()>2 and not frame[0] in args and args[2]!="full":continue
		camera.fov=frame[3]
		camera.position=frame[1]
		camera.look_at(frame[2],Vector3.UP)
		for i in 8:await process_frame
		var shot=root.get_texture().get_image()
		shot.save_png(out.path_join(frame[0]+".png"))
		print(frame[0])
	quit()

func verify(test:bool,info):
	if test:
		passes+=1
	else:
		failures+=1
		push_error(str(info))

func run_checks(b,id):
	verify(b.seats.size()>0,id+" has no seats")
	for pair in b.seats:
		verify(pair[0].is_finite() and pair[1].is_normalized(),pair)
