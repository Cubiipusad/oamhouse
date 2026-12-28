extends SceneTree
const C=preload("res://campus.gd")
func _initialize():
	call_deferred("run")
func run():
	var campus=C.new()
	root.add_child(campus)
	current_scene=campus
	var now=Time.get_ticks_msec()
	campus.assemble()
	print("Assembly ms ",Time.get_ticks_msec()-now,"  nodes ",get_node_count())
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.fov=68
	for spec in OS.get_cmdline_user_args():
		var s=spec.split(":")
		var p=Vector3(float(s[1]),float(s[2]),float(s[3]))
		cam.position=p
		cam.look_at(Vector3(float(s[4]),float(s[5]),float(s[6])))
		campus.cull(p-Vector3.UP*1.66)
		campus.update_environment(.55,p-Vector3.UP*1.66)
		now=Time.get_ticks_msec()
		for i in 13:await process_frame
		print(s[0]," 13 frames in ",Time.get_ticks_msec()-now,"ms  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," mem ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6)
		root.get_texture().get_image().save_png("res://review/"+s[0]+".png")
	quit()
