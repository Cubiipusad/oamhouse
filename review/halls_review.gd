extends SceneTree
## Launch via --script res://review/halls_review.gd -- keynote:0:5.38:27:0:7:-31
const Build=preload("res://build.gd")
const Interior=preload("res://interior.gd")
const Info=preload("res://information.gd")
var parts={}

func _initialize():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		var dimensions=DisplayServer.window_get_size()
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_size=Vector2i(1920,1080) if OS.get_environment("OAM_HALL_CAPTURE_HD")=="1" else Vector2i(1152,720)
		if dimensions.x>1584:
			root.size=Vector2i(1152,720)
	call_deferred("showcase")

func showcase():
	var base=Node3D.new()
	root.add_child(base)
	current_scene=base
	var env=Interior.environment(base)
	env.ambient_light_energy=0.285
	var camera=Camera3D.new()
	camera.near=0.044
	base.add_child(camera)
	var current_id=""
	var b
	var size
	for spec in OS.get_cmdline_user_args():
		var pieces=spec.split(":")
		var id=pieces[0]
		if current_id!=id:
			if b:
				b.queue_free()
				await process_frame
			current_id=id
			size=Interior.size(id)
			b=Build.new()
			base.add_child(b)
			b.init(size.x,size.z,size.y)
			var begin=Time.get_ticks_usec()
			Interior.build(b,id)
			b.finish()
			var elapsed=(Time.get_ticks_usec()-begin)/1000.0
			print(id," ",b.seats.size()," seats, ",b.terminals.size()," terminals, ",b.shell.get_child_count()," colliders, ",snappedf(elapsed,.1),"ms load")
			if id in ["keynote","assembly"]:
				parts={id:b}
				var info=Info.new()
				b.add_child(info)
				info.register(self)
				var keys=info.list_screens(id)
				for key in keys:
					if "/panorama/" in key or "/wall/" in key:
						assert(info.publish(key,b.texture("res://art/lcd_2.png")))
						assert(info.publish(key,null))
						print("Published, then cleared: ",key)
		camera.position=Vector3(.03,1.67,size.z*.5-.25)
		var look=Vector3(0,1.54,-size.z*.16)
		if pieces.size()>6:
			camera.position=Vector3(float(pieces[1]),float(pieces[2]),float(pieces[3]))
			look=Vector3(float(pieces[4]),float(pieces[5]),float(pieces[6]))
		camera.fov=float(pieces[7]) if pieces.size()>7 else 69.0
		var power=float(pieces[8]) if pieces.size()>8 else 1.0
		env.ambient_light_energy=0.285*clampf(power,.25,1.29)
		b.set_meta("lights",power)
		for v in b.fixtures: v[0].light_energy=v[1]*power
		for v in b.luminaires.values(): v.emission_energy_multiplier=1.69*power
		camera.look_at(look)
		if id=="keynote" and pieces.size()>9:
			var tech=b.get_meta("theatre")
			tech.set_scene(int(pieces[9]))
			if pieces.size()>12:tech.set_staging(int(pieces[12]))
			tech.set_velvet(int(pieces[13]) if pieces.size()>13 else 0)
			if pieces.size()>14:tech.set_gel(int(pieces[14]))
			tech.set_curtain(int(pieces[10])==1 if pieces.size()>10 else false)
			tech.set_main_curtain(pieces.size()<=15 or int(pieces[15])==1)
			tech.set_apron(pieces.size()>16 and int(pieces[16])==1)
			tech._motion(10.)
			tech._curtain_frame(10.)
			if pieces.size()>11:tech.set_focus(int(pieces[11]))
			tech._process(3.0)
			tech._process(3.0)
			env.ambient_light_energy*=tech.ambient_factor
			env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if tech.ambient_factor<.25 else Environment.REFLECTION_SOURCE_BG
			env.background_energy_multiplier=smoothstep(.256,.991,tech.ambient_factor)
			env.ssr_enabled=env.background_energy_multiplier>.0002
		for i in range(11): await process_frame
		if DisplayServer.get_name()=="headless": continue
		var path=OS.get_user_data_dir().path_join("halls_"+spec.replace(":","_")+".png")
		root.get_texture().get_image().save_png(path)
		print(path,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws, ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," triangles")
	quit()
