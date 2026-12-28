extends SceneTree
## Isolated previews and collision checks for L05, W06–W09 and W13.
## godot --script review/ritual.gd -- <output> foundation|watchhall|regalia|winter|music|analysis [full]
const Build=preload("res://build.gd")
const Interiors=preload("res://interior.gd")
const SIZES={"analysis":Vector3(18.25,4.6,9.25),"winter":Vector3(5,4.6,21.25),"music":Vector3(5.92,4.6,21.25),"foundation":Vector3(24.75,9.68,20),"watchhall":Vector3(29.,8.8,25.76),"regalia":Vector3(16.5,4.6,14.)}
const ROUTES={
	"analysis":[[[-6.745,5.316],[-6.745,2.025],[0.,2.025]],[[6.695,5.316],[6.695,2.025],[0.,2.025]],[[0.,2.025],[0.,-3.39]],
		[[-.025,21.885],[-.025,20.185],[-6.745,20.185],[-6.745,5.22]],[[-.025,21.885],[-.025,20.185],[6.695,20.185],[6.695,5.22]]],
	"foundation":[[[-11.25,-10.23],[-11.25,-8.72],[0.,-8.72],[0.,4.19],[0.,6.118]],[[2.13,-8.72],[2.13,4.07]],[[10.181,-8.72],[10.181,4.07]]],
	"watchhall":[
		[[0.,-13.02],[0.,-10.6],[0.,-2.25]],
		[[0.,-10.6],[12.9,-10.6],[12.9,10.78],[11.55,10.78],[11.55,13.07]],
		[[0.,2.53],[0.,11.741]],[[0.,2.53],[0.,7.504],[6.585,7.504],[6.585,11.617]],
		[[0.,2.53],[0.,7.504],[-6.585,7.504],[-6.585,11.617]],
		[[-1.586,1.921],[-10.582,1.921]],[[1.586,1.921],[10.582,1.921]]
	],
	"regalia":[[[-8.48,.15],[0.,.15],[6.55,.15]],[[5.3,-7.21],[5.3,.15],[0.,.15]]],
	"winter":[[[2.727,2.094],[.05,2.094],[.05,8.122]],[[.05,2.094],[.05,-5.96]]],
	"music":[[[-3.1,2.094],[0.,2.094],[0.,6.378]],[[0.,2.094],[-2.53,2.094],[-2.53,-2.622]]]
}
const VIEWS={
	"analysis":[
		["lab",Vector3(-6.721,1.698,4.608),Vector3(-.086,1.899,-1.793),66],
		["overview_board",Vector3(.16,1.618,3.426),Vector3(-.15,1.673,-2.394),57],
		["atlas",Vector3(6.116,1.788,.821),Vector3(3.897,1.652,-1.156),49],
		["indices",Vector3(.384,1.681,-2.937),Vector3(.092,1.816,2.443),63],
		["north",Vector3(0,2.042,1.653),Vector3(0,2.071,-4.241),38],
		["thresholds",Vector3(-3.863,1.739,1.51),Vector3(-8.365,1.987,-.027),51],
		["gallery_tv",Vector3(-8.427,1.3,16.699),Vector3(-4.835,2.093,16.48),59],
		["gallery_desk",Vector3(7.856,1.705,13.193),Vector3(5.103,1.138,15.003),65],
		["link_left",Vector3(-6.745,1.663,9.882),Vector3(-6.745,1.557,4.713),66],
		["link_right",Vector3(6.695,1.663,9.882),Vector3(6.695,1.557,4.713),66],
	],
	"winter":[
		["winter",Vector3(.233,1.69,-5.942),Vector3(.038,1.76,5.41),68],
		["basin",Vector3(2.382,1.679,2.095),Vector3(-2.114,1.826,2.113),54],
		["reading",Vector3(-.113,1.734,.412),Vector3(.24,1.631,-7.21),63],
		["conservatory",Vector3(-.714,1.551,3.497),Vector3(.049,1.843,8.961),63],
		["study",Vector3(.241,1.661,-5.402),Vector3(.016,1.317,-8.473),62]
	],
	"music":[
		["music",Vector3(-.287,1.712,.432),Vector3(-.126,1.394,-7.674),62],
		["deck",Vector3(-.93,1.398,-8.435),Vector3(.071,.709,-9.763),45],
		["monitors",Vector3(.079,1.344,-5.857),Vector3(0,1.246,-9.703),47],
		["cans",Vector3(.17,1.613,1.697),Vector3(2.679,1.388,2.12),53],
		["audiophile",Vector3(-.756,1.664,4.442),Vector3(.414,1.329,7.713),63]
	],
	"foundation":[
		["hall",Vector3(0,1.69,-6.923),Vector3(0,2.937,6.981),62],
		["plinth",Vector3(-1.684,2.291,4.906),Vector3(.184,1.761,7.172),49],
		["copper",Vector3(-.305,2.343,6.012),Vector3(0.,2.101,7.17),39],
		["dais",Vector3(2.896,2.251,7.689),Vector3(-.541,1.866,-4.946),69],
		["foyer",Vector3(-9.73,1.68,-8.65),Vector3(1.34,1.867,-7.85),66],
		["arrival",Vector3(-11.25,1.665,-9.382),Vector3(-7.119,2.317,-4.155),69],
		["row",Vector3(-5.968,1.821,-3.765),Vector3(.137,2.979,7.194),63],
		["overview",Vector3(-8.925,3.911,-3.756),Vector3(1.584,1.969,3.85),70]
	],
	"watchhall":[
		["assembly",Vector3(0,1.669,-10.993),Vector3(0,2.429,5.643),63],
		["throne",Vector3(0,1.654,-2.219),Vector3(0,2.625,7.1),68],
		["rapier",Vector3(1.16,1.783,-1.767),Vector3(.138,1.234,0),43],
		["officer",Vector3(-3.191,1.787,4.575),Vector3(11.435,2.009,2.31),60],
		["east",Vector3(9.011,1.785,2.509),Vector3(-1.,1.761,.7),56],
		["portal",Vector3(0,1.995,10.737),Vector3(.374,2.634,-1.457),65],
		["door",Vector3(8.717,1.71,7.86),Vector3(11.55,1.599,12.88),62],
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
	var kit=load("res://rooms/"+("research" if id=="analysis" else "clubs" if id in ["music","winter"] else "foundation" if id=="foundation" else "watch_ritual")+".gd")
	if not kit or not kit.can_instantiate():
		quit(1)
		return
	var clock:=Time.get_ticks_msec()
	if id=="analysis":
		var site=load("res://campus.gd").new()
		root.add_child(site)
		site.parts[id]=b
		var consult=Build.new()
		site.add_child(consult)
		consult.init(18.8,18.,4.6)
		consult.position=site.plan.rooms.board.xf.origin-site.plan.rooms.analysis.xf.origin
		site.parts["board"]=consult
		Interiors.build(consult,"board")
		consult.finish()
		kit.new().begin(site,b,id).furnish(b,id)
	elif id in ["music","winter"]:
		var room={"id":id,"xf":Transform3D.IDENTITY}
		var campus={"plan":{"rooms":{id:room}}}
		kit.new().begin(campus,b,id).furnish(b,id)
	else:kit.new().build(b,id)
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

	if id=="foundation":
		var driver=b.get_node("Daylight • glazing")
		for finish in driver.finishes:
			if finish.shader!=preload("res://rooms/ritual_copper.gdshader"):continue
			for level in [.28,1.]:
				b.set_meta("lights",level)
				driver._process(.017)
				verify(is_equal_approx(level,finish.get_shader_parameter("room_power")),"Copper dimmer")
	if id=="analysis":
		var feed=b.get_node("House instruments")
		feed.refresh()
		verify(feed.numbers.rooms==feed.campus.plan.rooms.size(),"Room register")
		verify(feed.numbers.displays==b.terminals.size()+feed.campus.parts.board.terminals.size(),"Connected displays")
		verify(feed.numbers.seats==b.seats.size()+feed.campus.parts.board.seats.size(),"Seating")
		verify(feed.numbers.fixtures==b.fixtures.size()+feed.campus.parts.board.fixtures.size(),"Light fittings")
		feed.campus.clock_hour=18.437
		feed.campus.global_power=.54
		feed.refresh()
		verify(feed.numbers.clock=="18:26" and feed.numbers.dim==54,"Instrument update")
		# The test campus contains just two rooms and no entry leaves. Exercise
		# the real door object's three positions and the display-feed handoff.
		var leaf=preload("res://door.gd").new()
		feed.campus.add_child(leaf)
		feed.campus.doors.append(leaf)
		for test in [[0.,"closed"],[.715,"moving"],[1.,"opened"]]:
			leaf.amount=test[0]
			feed.refresh()
			verify(feed.numbers.doors==1 and feed.numbers[test[1]]==1,"Door state "+test[1])
		var bus=preload("res://information.gd").new()
		feed.campus.add_child(bus)
		bus.register(feed.campus)
		verify(bus.list_screens(id).size()==b.terminals.size(),"Display registry")
		var sample=GradientTexture1D.new()
		var key="analysis/wall/01"
		verify(bus.publish(key,sample) and bus.screens[key].has_node("Feed"),"Publication to live wall")
		verify(bus.publish(key,null) and not bus.screens[key].has_node("Feed"),"Live wall restored")
	var query:=PhysicsShapeQueryParameters3D.new()
	var body:=CapsuleShape3D.new()
	body.radius=.315
	body.height=1.787
	query.shape=body
	var direct:PhysicsDirectSpaceState3D=b.get_world_3d().direct_space_state
	if id in ["watchhall","foundation"]:
		# Sweep the actual standing capsule through the aisle in front of
		# every stall, including the inside radius of the curved back rows.
		for pair in b.seats:
			var face:Vector3=pair[1]
			var tangent:=Vector3.UP.cross(face)
			var approach:Vector3=pair[0]+face*(.721 if id=="foundation" else .742)
			for i in 13:
				var trial:Vector3=approach+tangent*(i-6)*.08
				query.transform=Transform3D(Basis.IDENTITY,trial+Vector3.UP*.927)
				var obstacle:=direct.intersect_shape(query,1)
				verify(obstacle.is_empty(),[id," seat approach blocked ",trial])
	for route in ROUTES[id]:
		var prev_height=0.
		for i in route.size()-1:
			var pa:=Vector3(route[i][0],0,route[i][1])
			var pc:=Vector3(route[i+1][0],0,route[i+1][1])
			var n:=ceili(pa.distance_to(pc)/.08)
			for t in n+1:
				var point:=pa.lerp(pc,float(t)/n)
				var floor_hit:=direct.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.76,point-Vector3.UP*.12))
				var offset:float=floor_hit.position.y if not floor_hit.is_empty() else 0.
				query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*(offset+.929))
				var hit:=direct.intersect_shape(query,1)
				if not hit.is_empty() or absf(offset-prev_height)>.070:
					verify(false,[id,"obstructed at ",point," altitude ",offset," prev ",prev_height])
					break
				prev_height=offset
				passes+=1
