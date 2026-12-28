extends "res://review/wardrobe_walk.gd"
## In-house fitting, pointer capture and first-person checks. Never writes
## to the normal visitor profile. Pass a screenshot directory to save proofs.
var folder
var f
var studio
var room
var gui=false
var long_run=false

func run():
	var args=OS.get_cmdline_user_args()
	gui=DisplayServer.get_name()!="headless"
	long_run="travel" in args
	var edges="edges" in args
	if gui:
		folder=args[0] if args.size() else OS.get_user_data_dir()
		DirAccess.make_dir_recursive_absolute(folder)
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1920,1080) if "full" in args else Vector2i(1280,800)
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	studio=h.identity
	room=s.parts.wardrobe
	s.clock_hour=11.19
	s.paused_clock=true
	h.ui.welcome_time=0.
	if edges:
		await edge_proof()
		quit(1 if errors else 0)
		return
	await put(room.to_global(Vector3(0,0,-1.163)),room.rotation.y)
	tilt(-.188)
	await ticks(42)
	await picture("mirror")
	press(KEY_F)
	f=studio.fitting
	await ticks(25)
	check(f.visible and f.camera.current,"F opens fitting")
	if gui:check(f.controls.size()==37,"All fitting controls are interactive")
	await picture("tailor")
	var start=f.shown_angle
	mouse_button(Vector2(388,399),true)
	move_pointer(Vector2(301,398),Vector2(-87,-1))
	mouse_button(Vector2(301,398),false)
	move_pointer(Vector2(287,388),Vector2(-14,-10))
	await ticks(3)
	check(not f.dragging and absf(f.shown_angle-start-87*.012)<.011,"Drag turns, release ends the rotation")
	push_button("cut:1")
	push_button("set:1:2")
	push_button("set:6:1")
	push_button("set:3:1")
	push_button("set:4:3")
	await ticks(8)
	check(studio.choice==5 and studio.actor.folded.settings==[1,2,1,1,3,1,1],"Mixed look on the same figure")
	push_button("turn_r")
	await ticks(21)
	await picture("custom")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	await ticks(20)
	check(f.close_up and f.zoom>.86,"Wheel zooms without changing appearance")
	await picture("detail")
	push_button("wave")
	push_button("zoom")
	check(studio.actor.wave_left>1.81 and not f.close_up,"Wave and zoom controls")
	push_button("reset")
	check(studio.actor.folded.settings==studio.actor.Fold.DEFAULTS[1],"Reset just this pattern")
	push_button("set:4:4")
	await ticks(17)
	push_button("save")
	await ticks(8)
	check(p.eye.current and not f.visible and studio.actor.folded.settings[4]==4,"Mouse save returns to first-person view")
	h.ui.clean=true
	tilt(-1.445)
	await ticks(5)
	await picture("standing_wave")
	# Let the preview greeting finish before observing a neutral gait.
	await ticks(125)
	await picture("standing")
	if gui:
		var selected=studio.choice
		for i in 3:
			studio._try_on(4+i)
			await ticks(6)
			await picture("body%d"%i)
		studio._try_on(selected)
	key(KEY_S,true)
	await ticks(16)
	await picture("stride")
	key(KEY_S,false)
	await ticks(16)
	await put(room.to_global(Vector3(2.56,0,1.978)),room.rotation.y+PI)
	h.interact()
	await ticks(39)
	check(p.seated,"Bench sitting")
	tilt(-1.354)
	await ticks(5)
	await picture("sitting")
	if gui:
		var selected=studio.choice
		for i in 3:
			studio._try_on(4+i)
			await ticks(7)
			await picture("chair%d"%i)
		studio._try_on(selected)
	p.mouse(Vector2(536,0.))
	await ticks(18)
	await picture("turned")
	h.interact()
	await ticks(8)
	await put(room.to_global(Vector3(.36,0,-2.57)),room.rotation.y)
	press(KEY_F)
	await ticks(19)
	check(f.visible and f.camera.current,"Fit close to glass")
	await picture("close")
	press(KEY_ESCAPE)
	await ticks(10)
	check(p.eye.current and not f.visible,"Cancel by keyboard")
	for side in [-1.,1.]:
		await put(room.to_global(Vector3(2.873*side,0.,1.192)),room.rotation.y)
		press(KEY_F)
		await ticks(16)
		check(f.visible and f.camera.current,"Fit beside display %d"%int(side))
		await picture("side%d"%int(side))
		press(KEY_ESCAPE)
	if long_run:await travel()
	print("Fitting controls ",checks-errors," / ",checks)
	quit(1 if errors else 0)

func edge_proof():
	var step=0
	for point in [Vector3(-2.873,0.,1.192), Vector3(2.873,0.,1.192), Vector3(-2.79,0.,-.97), Vector3(-2.36,0.,-1.951), Vector3(.33,0.,-2.706), Vector3(0.,0.,-.85)]:
		await put(room.to_global(point),room.rotation.y)
		press(KEY_F)
		f=studio.fitting
		await ticks(17)
		check(f.visible and f.camera.current,"Side preview %d"%step)
		if gui:
			var centre=f.camera.unproject_position(studio.actor.global_position+Vector3.UP*.845)
			check(absf(centre.x-f.turn_point)<1.6,"Full body centered at side %d"%step)
		await picture("edge%d"%step)
		wheel(MOUSE_BUTTON_WHEEL_UP)
		await ticks(23)
		await picture("edge_zoom%d"%step)
		press(KEY_ESCAPE)
		step+=1
	print("Fitting edge checks ",checks-errors," / ",checks)

func travel():
	await put(Vector3(0,-10.8,6.23),PI)
	await go(KEY_W,103)
	check(h.context=="aboard","Board from level B")
	var train=s.train
	await go(KEY_A,44)
	h.interact()
	await ticks(16)
	check(train.driver and train.phase=="idle","Take desk")
	await picture("driver")
	key(KEY_W,true)
	await ticks(133)
	key(KEY_W,false)
	check(train.speed>4.92 and train.phase=="run","Powered carriage")
	check(studio.actor.global_position.distance_to(p.global_position)<.011,"Body rides with train")
	h.interact()
	tilt(-1.439)
	key(KEY_S,true)
	await ticks(31)
	await picture("passenger")
	key(KEY_S,false)
	await ticks(21)
	check(not train.driver and train.speed>2.71 and train.inside(p.position),"Free movement in carriage")
	check(studio.actor.global_position.distance_to(p.global_position)<.011 and studio.actor.amount<.114,"No phantom walking from carriage velocity")

func picture(id):
	if not gui:return
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_png(folder.path_join(id+".png"))!=OK:errors+=1

func tilt(pitch):
	p.pitch=pitch
	p.eye.rotation.x=pitch

func push_button(id):
	for item in f.controls:
		if item[1]==id:
			mouse_button(item[0].get_center(),true)
			mouse_button(item[0].get_center(),false)
			return
	check(false,"Missing control "+id)

func mouse_button(location,pressed):
	var event=InputEventMouseButton.new()
	event.position=location
	event.pressed=pressed
	event.button_index=MOUSE_BUTTON_LEFT
	h._input(event)

func move_pointer(location,delta):
	var event=InputEventMouseMotion.new()
	event.position=location
	event.relative=delta
	h._input(event)
