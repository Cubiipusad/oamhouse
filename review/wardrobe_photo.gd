extends SceneTree
## Optional visual pass in the fully assembled House. The pair is a second
## avatar instance in the same 3D viewport, suitable for testing shared sightlines.
const Actor=preload("res://rooms/wardrobe_actor.gd")
var h
var s
var p
var studio
var room
var output
var guest
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var args=OS.get_cmdline_user_args()
	output=args[0] if not args.is_empty() else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(output)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1920,1080)
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	s.paused_clock=true
	s.clock_hour=10.58
	studio=h.identity
	room=s.parts.wardrobe
	h.ui.welcome_time=0.
	h.ui.visible=false
	guest=Actor.new()
	s.add_child(guest)
	guest.fit(5)
	guest.visible=false
	await shot("door",Vector3(0,0,2.692),Vector3(0,1.927,-3.192),58.,77)
	await shot("mirror",Vector3(0,0,-1.892),Vector3(0,1.354,-3.102),49.)
	studio.cycle(1)
	await shot("profile",Vector3(-.872,0,-1.691),Vector3(-.669,1.328,-3.102),47.)
	studio.cycle(1)
	await shot("near",Vector3(.113,0,-2.197),Vector3(.131,1.489,-3.102),47.)
	studio.cycle(-2)
	guest.visible=true
	await shot("greeting",Vector3(-.473,0,-1.787),Vector3(-.208,1.357,-3.102),46.,32,true)
	guest.visible=false
	await shot("studio",Vector3(.572,0,-1.119),Vector3(-3.875,1.986,-.011),51.)
	studio.cycle(2)
	h.ui.visible=true
	await shot("prompt",Vector3(0,0,-1.804),Vector3(0,1.457,-3.102),68.,48)
	quit()

func shot(id,position,aim,fov,frames=17,waving=false):
	p.global_position=room.to_global(position)+Vector3.UP*.011
	p.velocity=Vector3.ZERO
	s.cull(p.position)
	s.update_environment(0,p.position)
	var dir=p.eye.global_position.direction_to(room.to_global(aim))
	p.rotation.y=atan2(-dir.x,-dir.z)
	p.pitch=asin(dir.y)
	p.eye.rotation.x=p.pitch
	studio.actor.clock=.43
	guest.clock=1.213
	if waving:studio.actor.wave()
	for i in frames:
		p.eye.fov=fov
		if guest.visible:guest.pose(1./60.,room.to_global(Vector3(.607,.013,-1.61)),room.rotation.y+.21,-.074,Vector3.ZERO,false)
		await process_frame
	var result=root.get_texture().get_image().save_png(output.path_join("house_"+id+".png"))
	print("house_",id,"  ",result,"  ",h.where,"   ",h.context)
	if result!=OK:quit(1)
