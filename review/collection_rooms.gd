extends SceneTree
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Door=preload("res://door.gd")
func _initialize():
	call_deferred("showcase")

func showcase():
	var base=Node3D.new()
	root.add_child(base)
	current_scene=base
	Interior.environment(base)
	var camera=Camera3D.new()
	base.add_child(camera)
	camera.fov=68
	camera.near=.044
	for spec in OS.get_cmdline_user_args():
		var pieces=spec.split(":")
		var id=pieces[0]
		var size=Interior.size(id)
		var b=Build.new()
		base.add_child(b)
		b.init(size.x,size.z,size.y)
		Interior.build(b,id)
		b.finish()
		for entry in b.get_meta("doors",[]):
			Door.new().install(b,entry[0],entry[1],entry[2],entry[3],"manual",entry[4])
		camera.position=Vector3(.03,1.67,size.z*.5-.22)
		var look=Vector3(0,1.45,-size.z*.18)
		if pieces.size()>6:
			camera.position=Vector3(float(pieces[1]),float(pieces[2]),float(pieces[3]))
			look=Vector3(float(pieces[4]),float(pieces[5]),float(pieces[6]))
		camera.look_at(look)
		for j in 10: await process_frame
		var path="res://review/collection_"+spec.replace(":","_")+".png"
		root.get_texture().get_image().save_png(path)
		print(path,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
		b.queue_free()
		await process_frame
	quit()
