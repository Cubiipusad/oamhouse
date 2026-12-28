extends SceneTree
## Offline visual comparison of all 20 unique reliefs. Pass output dir after --.
const Capital=preload("res://rooms/goetheanum_capitals.gd")
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
func _initialize():
	call_deferred("check")

func check():
	var b=Build.new()
	root.add_child(b)
	current_scene=b
	b.init(32.,18.,9.)
	var env=Interior.environment(b)
	env.ambient_light_energy=.45
	var t=Time.get_ticks_msec()
	for j in 7:
		var x=(j-3)*2.8
		Capital.apply(b,Vector3(x,.02,0.),Vector3(.982,1.84,.982),.06,j,"foot","oak")
		Capital.apply(b,Vector3(x,2.,0.),Vector3(.98,2.46,.98),.06,j,"head","oak")
		if j!=6:Capital.apply(b,Vector3(x,4.61,0.),Vector3(.985,2.49,.985),.06,j,"east","oak")
	for side in [-1,1]:
		var x=side*1.61
		b.cyl(Vector3(x,1.21,4),.51,2.42,"stone")
		Capital.modern(b,Vector3(x,2.42,4),.51,1.38,side==1)
	b.box(Vector3(0,3.57,-1.711),Vector3(50,12,.27),"#443c34")
	b.box(Vector3(0,-.092,0),Vector3(55,.184,18),"carpet")
	b.finish()
	print("Carvings ready in ",Time.get_ticks_msec()-t," ms")
	for j in [-1,1]:
		b.light(Vector3(j*7,7.63,5.01),Color("fff3db"),4.79,20.46)
	b.light(Vector3(-4.12,3.56,7.57),Color("fffaed"),1.8,9.2)
	var cam=Camera3D.new()
	cam.far=80
	b.add_child(cam)
	var dir=OS.get_cmdline_user_args()[0]
	for shot in [["modern",Vector3(0,2.1,7.4),Vector3(0,3.07,4),10.,false],["carvings",Vector3(0.,3.6,2.4),Vector3(0.,3.6,0),20.1,true]]:
		cam.position=shot[1]
		cam.look_at(shot[2])
		cam.fov=54
		if shot[4]:cam.set_orthogonal(shot[3]/root.size.aspect(),.01,30.)
		for i in 10:await process_frame
		var im=root.get_texture().get_image()
		if im:im.save_png(dir.path_join(shot[0]+".png"))
	quit()
