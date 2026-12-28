extends SceneTree
const Build=preload("res://build.gd")
const I=preload("res://interior.gd")
const Door=preload("res://door.gd")
const Rotunda=preload("res://rooms/rotunda.gd")
func _initialize():
	call_deferred("showcase")

func showcase():
	var base=Node3D.new()
	root.add_child(base)
	current_scene=base
	I.environment(base)
	var camera=Camera3D.new()
	camera.fov=68
	camera.near=.05
	base.add_child(camera)
	var r=Rotunda.new()
	for key in ["atrium","reception","entry"]:
		var b=Build.new()
		base.add_child(b)
		b.init(28,26,10.24 if key=="atrium" else 5.13)
		r.call(key,b)
		b.finish()
	Door.new().install(base,Vector3(0,0,18),0,4.08,4.09,"sensor","Entry")
	Door.new().install(base,Vector3(0,0,9.79),0,3.5,3.32,"sensor","Check")
	Door.new().install(base,Vector3(0,0,-9.818),0,5.693,3.532,"auto","Atrium")
	for item in [["circle",0,1.64,25,0,2.348,18],["lock",0,1.66,16.6,0,1.63,10],["desk",0,1.66,9.05,0,1.86,0],["atrium",0,1.66,-13,0,2.67,-32],["gallery",5,7,-13.4,-6,1.7,-37]]:
		camera.position=Vector3(item[1],item[2],item[3])
		camera.look_at(Vector3(item[4],item[5],item[6]))
		for j in 9:await process_frame
		root.get_texture().get_image().save_png("res://review/axis_"+item[0]+".png")
		print(item[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
	quit()
