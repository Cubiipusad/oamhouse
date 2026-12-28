extends SceneTree
## Diagnostic comparison of finish and frame time with and without room probes.
const C=preload("res://campus.gd")
func _initialize():
	call_deferred("run")
func run():
	var s=C.new()
	root.add_child(s)
	current_scene=s
	s.assemble()
	var args=OS.get_cmdline_user_args()
	var path=OS.get_environment("TEMP").path_join("oam-godot47/oam-03-work")
	if args.size()>1:path=args[1]
	DirAccess.make_dir_recursive_absolute(path)
	var full=args.has("full")
	if not full:
		for room in [s.parts.reception,s.parts.atrium]:
			for item in room.get_children():
				if item is ReflectionProbe:item.free()
	var eye=Camera3D.new()
	root.add_child(eye)
	eye.fov=68
	var quality="probe_" if full else "sky_"
	for pose in [["reception",Vector3(0,1.663,7.045),Vector3(0,2.46,-.57)],["atrium",Vector3(0,1.68,-15.179),Vector3(0,3.663,-35)],["keynote",s.parts.keynote.to_global(Vector3(0,13.71,10.6)),s.parts.keynote.to_global(Vector3(0,6.76,-32.2))],["entry",Vector3(0,1.68,45.82),Vector3(0,4.61,27)],["office",s.parts.office.to_global(Vector3(2.119,1.672,3.144)),s.parts.office.to_global(Vector3(1.004,1.948,-7.841))],["stairs",Vector3(-69.8,1.66,.1),Vector3(-76,2,-.4)]]:
		var p=pose[1]-Vector3.UP*1.66
		eye.position=pose[1]
		eye.look_at(pose[2])
		s.cull(p)
		s.update_environment(1.0,p)
		for i in 13:await process_frame
		var t=Time.get_ticks_msec()
		for i in 14:await process_frame
		print(quality,pose[0]," time ",snappedf((Time.get_ticks_msec()-t)/14.0,.1)," ms  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		root.get_texture().get_image().save_png(path.path_join(quality+pose[0]+".png"))
	eye.queue_free()
	s.queue_free()
	for i in 11:await process_frame
	quit()
