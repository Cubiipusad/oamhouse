extends SceneTree
## Survey from each side of the level 1 bridge, facing the public house,
## through the shop, up the west stair, and at the window in Office II.
const Campus=preload("res://campus.gd")
const POSES=[
	["Upper walk",Vector3(-2.17,8.188,-12.86),Vector3(1,8.73,-5.9)],
	["Approach",Vector3(.08,8.174,-8.88),Vector3(0,8.2,10.22)],
	["Crossing",Vector3(.1,8.18,-2.29),Vector3(0,8.2,10.22)],
	["Return",Vector3(0,8.178,9.34),Vector3(0,8.55,-12.7)],
	["First floor",Vector3(-61.,8.18,.3),Vector3(-74,8.18,0)],
	["West stair",Vector3(-75.21,1.64,1.28),Vector3(-85,1.77,-.4)],
	["Reception",Vector3(1.36,1.655,8.574),Vector3(.3,2.21,-3.6)],
	["Office window",Vector3(31.51,8.19,-16.),Vector3(31.61,8.62,-23.46)],
	["Arrival",Vector3(8.21,1.67,51.82),Vector3(0,6.31,27.56)],
	["Aisle",Vector3(58.818,1.661,-.23),Vector3(-23.42,1.71,.02)]
]
func _initialize():call_deferred("survey")
func survey():
	var out=OS.get_cmdline_user_args()[0]
	var site=Campus.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	site.paused_clock=true
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.near=.049
	cam.far=237.
	cam.fov=68.5
	var start=Time.get_ticks_msec()
	print("Occlusion ",root.use_occlusion_culling)
	for item in POSES:
		cam.position=item[1]
		cam.look_at(item[2])
		var feet=cam.position-Vector3.UP*1.66
		site.cull(feet)
		for d in site.doors:d.update(2.,feet,true)
		site.update_environment(1.,feet)
		for i in (16 if item==POSES[0] else 6):await process_frame
		var now=Time.get_ticks_usec()
		for i in 11:await process_frame
		print(item[0],"  ",snappedf((Time.get_ticks_usec()-now)/11000.,.1)," ms  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws  ",snappedf(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)*.000001,.01)," M tris  ",snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)*.000001,.1)," MB")
		root.get_texture().get_image().save_png(out.path_join("sight_"+str(POSES.find(item))+".png"))
	print("Total ",Time.get_ticks_msec()-start)
	# Hold the same lens at the join. Only the lights beyond the threshold change.
	cam.position=Vector3(.07,8.178,-6.91)
	cam.look_at(Vector3(0,8.69,8.55))
	site.clock_hour=22.
	var floor_pos=cam.position-Vector3.UP*1.66
	site.cull(floor_pos)
	for level in [1.,.34,0.]:
		site.power.lantern=level
		site.update_environment(0.,floor_pos)
		for j in 18:
			site.fade_lights(.063)
			await process_frame
		root.get_texture().get_image().save_png(out.path_join("circuit_"+str(roundi(level*100.))+".png"))
	quit()
