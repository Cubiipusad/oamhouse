extends SceneTree
## Isolated checks for the four pumps, cabinet sweep and mechanical exhibits.
## Optional arguments after -- are an output directory, a filename prefix
## and a list of views. With no view names, capture the complete set.
const Campus=preload("res://campus.gd")
const G=Vector3(0.,6.52,0.)
const STEP=1./60.
var scene
var eye
var pumps
var folder=""
var prefix=""
var views=PackedStringArray()
var checks:=0
var failures:=0

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func check(ok,label):
	checks+=1
	if ok:return
	failures+=1
	print("FAIL    ",label)

func aim(p,q):
	eye.global_position=G+p
	eye.look_at(G+q)

func snap(title,p,q,fov=65.):
	if folder=="" or (not views.is_empty() and not views.has(title)):return
	eye.fov=fov
	aim(p,q)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var result=root.get_texture().get_image().save_png(folder.path_join(prefix+title+".png"))
	check(result==OK,"Review output "+title)

func step(n,at=Vector3.ZERO,watch=true):
	for t in n:
		pumps.tick(STEP,watch)
		for door in pumps.cabinets:door.update(STEP,G+at,watch)

func aim_handle(i,watch):
	var tap=pumps.taps[i]
	var handle=tap.handle.global_position-G
	aim(handle+Vector3(0,.095,-.894),handle)
	check(pumps.prompt(eye,watch)!="" and pumps.selected==i,"Aim at handle %d"%i)

func test_pumps():
	aim(Vector3(0,1.66,11.81),Vector3(.01,1.523,16.533))
	check(pumps.prompt(eye,true).is_empty(),"Counter service remains distinct")
	await snap("public",Vector3(.371,1.653,5.293),Vector3(.06,1.849,16.),62)
	await snap("bar",Vector3(-4.469,1.655,10.523),Vector3(-.368,1.718,14.557))
	for i in pumps.taps.size():
		aim_handle(i,false)
		pumps.pull(false)
	step(111,Vector3.ZERO,false)
	for tap in pumps.taps:
		check(tap.amount>.45 and tap.amount<.64 and tap.jet.visible,"Glass receives a stream")
	for d in pumps.cabinets:check(d.amount==0.,"No access for a guest")
	await snap("flow",Vector3(-2.17,1.656,12.751),Vector3(-2.135,1.494,13.622),53)
	await snap("flow_left",Vector3(1.316,1.601,12.89),Vector3(2.166,1.472,13.613),53)
	aim_handle(1,false)
	pumps.pull(false)
	var paused=pumps.taps[1].amount
	step(148,Vector3.ZERO,false)
	check(pumps.taps[1].amount==paused and not pumps.taps[1].jet.visible,"Pause and retain pour")
	for i in [0,2,3]:check(pumps.taps[i].amount==pumps.FULL and not pumps.taps[i].open,"Automatic shut-off")
	await snap("pints",Vector3(-1.724,1.599,12.72),Vector3(-2.112,1.479,13.603),51)
	aim_handle(1,false)
	pumps.pull(false)
	step(160)
	check(pumps.taps[1].amount==pumps.FULL,"Top up without spilling")
	for i in pumps.taps.size():
		aim_handle(i,false)
		pumps.pull(false)
	step(90)
	for tap in pumps.taps:
		check(tap.amount==0. and not tap.liquid.visible,"Fresh empty glass")

func test_cabinets():
	aim_handle(3,true)
	pumps.pull(true)
	step(56)
	await snap("release",Vector3(-9.662,1.66,10.26),Vector3(-12.227,1.46,11.417),70.)
	step(77)
	for d in pumps.cabinets:
		check(d.amount==1. and d.target,"Both cabinets operate")
		check(d.distance(d.to_global(Vector3.BACK*.62))>1.8,"No public panel prompt")
		check(d.distance(d.to_global(Vector3.FORWARD*.62))<1.,"Exit prompt")
	await snap("passage",Vector3(-9.078,1.662,11.742),Vector3(-13.212,1.398,11.157),61.)
	await snap("mirror",Vector3(14.673,1.662,11.689),Vector3(11.336,1.523,11.122),62.)
	for d in pumps.cabinets:
		var inside=d.to_global(Vector3.FORWARD*.55)-G
		var front=d.to_global(Vector3.BACK*.79)-G
		d.release(false)
		step(90,inside)
		d.toggle(true)
		step(27,inside)
		check(d.finish_closing and d.amount==1.,"Rear sweep interlock")
		step(41,front)
		check(d.amount==1.,"Front sweep interlock")
		step(28)
		check(d.amount<.82,"Cabinet clears after passing")
		step(38,front)
		check(d.amount==1.,"Reverses on obstruction")
		step(118)
		check(d.amount==0. and d.locked,"Re-locks after exit")
		d.release(true)
		step(102,inside,false)
		check(d.amount==1.,"Clear exit after card change")
		step(110,Vector3.ZERO,false)
	await snap("back",Vector3(14.448,1.661,11.917),Vector3(12.,1.552,11.219),65.)
	await snap("case",Vector3(-8.77,1.66,11.15),Vector3(-12.14,1.725,11.30),63.)
	aim_handle(3,true)
	pumps.pull(true)
	step(1308)
	for d in pumps.cabinets:check(d.amount==1.,"Walking time from bar")
	step(308)
	for d in pumps.cabinets:check(d.amount==0. and d.locked,"Timer re-locks both")

func test_exhibits():
	var room=scene.parts.oio
	var exhibits=room.get_meta("exhibits")
	await snap("east",Vector3(14.482,1.66,16.318),Vector3(11.907,1.739,24.378),66.)
	await snap("west",Vector3(-13.091,1.66,18.266),Vector3(-11.919,1.397,23.216),74.)
	await snap("vestibule",Vector3(14.753,1.66,17.77),Vector3(14.203,1.847,10.313),66.)
	await snap("foyer",Vector3(-13.732,1.66,13.981),Vector3(-16.091,1.896,8.285),74.)
	await snap("ramp",Vector3(-13.427,1.66,23.098),Vector3(-6.944,2.022,22.941),71.)
	await snap("jamb",Vector3(5.524,2.211,23.313),Vector3(7.,3.292,22.986),75.)
	await snap("return",Vector3(2.353,2.203,21.943),Vector3(-9.14,2.399,22.896),69.)
	await snap("desk",Vector3(-13.368,1.66,21.765),Vector3(-10.144,1.717,19.43),64.)
	await snap("matrix",Vector3(12.186,1.66,22.13),Vector3(16.211,2.111,22.516),67.)
	await snap("field",Vector3(-11.618,1.661,22.718),Vector3(-16.33,2.009,22.579),67.)
	aim(Vector3(-14.21,1.661,22.679),exhibits.shelf_switch-G)
	check(exhibits.prompt(eye)!="" and exhibits.command=="case","Field case interaction")
	exhibits.operate()
	aim(Vector3(11.93,1.661,24.386),exhibits.table_switch-G)
	check(exhibits.prompt(eye)!="" and exhibits.command=="orbit","Orbit interaction")
	exhibits.operate()
	for i in 43:exhibits.tick(STEP)
	check(exhibits.rise>.28 and exhibits.rise<.36 and exhibits.instrument.position.y<.38,"Iris slides first")
	await snap("iris",Vector3(11.958,1.668,24.864),Vector3(11.917,.75,26.067),47.)
	await snap("sliding",Vector3(-13.578,1.661,22.454),Vector3(-16.282,2.116,22.583),66.)
	for i in 105:exhibits.tick(STEP)
	check(exhibits.rise==1. and exhibits.slide==1.,"Both exhibits ready")
	await snap("instruments",Vector3(-12.563,1.66,22.542),Vector3(-16.359,2.018,22.677),56.)
	await snap("kit",Vector3(-14.527,1.728,22.774),Vector3(-16.108,2.141,22.628),59.)
	await snap("orbit",Vector3(11.967,1.661,24.257),Vector3(11.917,1.384,26.267),54.)
	await snap("orbital",Vector3(10.379,1.66,24.299),Vector3(12.632,1.49,26.872),58.)
	await snap("planet",Vector3(10.613,1.66,26.513),Vector3(11.934,1.073,26.016),48.)
	for i in [0,2]:
		var target=exhibits.switches[i]-G
		aim(target+Vector3(-1.185,.639,0),target)
		check(exhibits.prompt(eye)!="" and exhibits.command==("incline" if i==0 else "speed"),"Select control "+str(i))
		exhibits.operate()
	for i in 146:exhibits.tick(STEP)
	check(exhibits.orbit==1 and exhibits.rate==1 and absf(exhibits.inclination-PI*.25)<.001,"Speed and inclination")
	await snap("control",Vector3(14.524,1.651,24.626),Vector3(15.917,1.597,22.668),68.)
	await snap("map",Vector3(.151,2.203,20.879),Vector3(0.,2.284,26.898),60.)
	for i in room.get_meta("cities").size():
		exhibits.show_city(i)
		var pin=room.get_meta("beacon")
		pin.visible=true
		pin.position=room.get_meta("targets")[i]
		room.get_node("City links")._process(.107)
		for j in 158:exhibits.tick(STEP)
		check(exhibits.focus.is_equal_approx(exhibits.destination),"Map lens station "+str(i))
		if i==2:await snap("sao",Vector3(.008,2.204,23.204),Vector3(.001,2.402,28.197),54.)
		if i==5:await snap("tokyo",Vector3(2.243,2.204,23.079),Vector3(-1.357,2.145,26.113),63.)
		if i==6:await snap("triptych",Vector3(.063,2.204,23.37),Vector3(.002,2.66,18.615),61.)
		if i==7:await snap("dial",Vector3(.163,2.204,27.298),Vector3(0.,2.49,28.372),68.)
	for key in ["case","orbit"]:
		exhibits.command=key
		exhibits.operate()
	for i in 139:exhibits.tick(STEP)
	check(not exhibits.instrument.visible and exhibits.slide==0.,"Stow and conceal")
	aim(Vector3(-14.21,1.661,22.679),Vector3(-12.244,1.741,22.67))
	check(exhibits.prompt(eye).is_empty(),"Facing away preserves adjacent interactions")
	scene.clock_hour=17.75
	exhibits.tick(STEP)
	for clock in exhibits.clocks:
		check(absf(angle_difference(clock[0].rotation.z,-TAU*(17.75+clock[2])/12.))<.0001,"Clock tracking")
		check(absf(angle_difference(clock[1].rotation.z,.5*PI))<.0001,"Minute hand")

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()>0 and DisplayServer.get_name()!="headless":
		folder=args[0]
		if args.size()>1:prefix=args[1]
		if args.size()>2:views=args.slice(2)
	scene=Campus.new()
	root.add_child(scene)
	scene.environment=scene.I.environment(scene)
	scene.environment.ambient_light_energy=.274
	for id in ["lantern","oio"]:scene._room(id)
	eye=Camera3D.new()
	eye.near=.043
	scene.add_child(eye)
	pumps=scene.parts.lantern.get_meta("pumps")
	await physics_frame
	await physics_frame
	await test_pumps()
	await test_cabinets()
	await test_exhibits()
	print("The Lantern & OIO    ",checks," checks    ",failures," failures")
	quit(1 if failures else 0)
