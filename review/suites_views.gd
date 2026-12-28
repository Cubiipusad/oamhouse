extends SceneTree
## Offline views to check ceiling seams, signed portals and working desk clearances.
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Door=preload("res://door.gd")
func _initialize():
	call_deferred("showcase")

func showcase():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1104,621)
	var base=Node3D.new()
	root.add_child(base)
	current_scene=base
	Interior.environment(base)
	var camera=Camera3D.new()
	camera.near=.049
	base.add_child(camera)
	var args=OS.get_cmdline_user_args()
	var directory=OS.get_user_data_dir().path_join("interiors")
	if args.size():directory=args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	var room
	var current=""
	for spec in args.slice(1):
		var details=spec.split(":")
		var id=details[0]
		var size=Interior.size(id)
		if current!=id:
			if room:
				room.queue_free()
				await process_frame
			current=id
			room=Build.new()
			base.add_child(room)
			room.init(size.x,size.z,size.y)
			Interior.build(room,id)
			var doors=room.get_meta("doors",[]).duplicate()
			if room.has_meta("privacy_door"):
				var pp=room.get_meta("privacy_door")
				doors.append([pp[0],pp[1],pp[2],pp[3],"Private office",true])
			if id not in ["bookshop","tea"]:
				doors.append([Vector3(0,0,room.d/2+.1),0,3.56,3.35,"Entrance"])
			if id=="office":
				for s in [-1,1]:doors.append([Vector3(s*10.585,0,-2),-s*PI/2,3.57,3.343,"Suite"])
			for d in doors:
				Door.new().install(room,d[0],d[1],d[2],d[3],"lock" if d.size()>5 and d[5] else "manual",d[4],false)
			room.finish()
		camera.fov=68
		camera.position=Vector3(.039,1.67,size.z*.5-.33)
		var look=Vector3(0,1.568,-size.z*.18)
		if details.size()>7:
			camera.position=Vector3(float(details[2]),float(details[3]),float(details[4]))
			look=Vector3(float(details[5]),float(details[6]),float(details[7]))
		if details.size()>8:camera.fov=float(details[8])
		camera.look_at(look)
		for j in 11:await process_frame
		var filename=directory.path_join((details[1] if details.size()>1 else id)+".png")
		var status=root.get_texture().get_image().save_png(filename)
		if status!=OK:
			printerr("Failed to render "+filename)
			quit(1);return
		print(filename,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
	base.queue_free()
	await process_frame
	await process_frame
	quit()
