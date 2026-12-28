extends "res://review/gallery.gd"
func run():
	site=Campus.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	cam=Camera3D.new()
	root.add_child(cam)
	cam.near=.053
	cam.fov=68.2
	for index in OS.get_cmdline_user_args():
		var j=int(index)
		var item=entries[j]
		var xf=Transform3D.IDENTITY if item[1]=="" else site.parts[item[1]].transform
		if item.size()<=2:item.append_array([.047,1.686,site.parts[item[1]].d*.5-.428,0,1.617,-3.071])
		var p=xf*Vector3(item[2],item[3],item[4])
		cam.position=p
		cam.look_at(xf*Vector3(item[5],item[6],item[7]))
		site.clock_hour=item[8] if item.size()>8 else 10.26
		site.cull(p-Vector3.UP*1.65)
		site.update_environment(1.0,p-Vector3.UP*1.65)
		for door in site.doors:door.update(1.0,p-Vector3.UP*1.65,true)
		var env=site.environment
		var ix=0
		for variant in [[1.04,5.5,1.0,1.0,1.0],[.888,6.28,1.158,1.08,.985],[.834,5.6,1.195,1.112,.983],[.958,5.33,1.122,1.16,.954]]:
			env.tonemap_exposure=variant[0]
			env.tonemap_white=variant[1]
			env.adjustment_enabled=true
			env.adjustment_contrast=variant[2]
			env.adjustment_saturation=variant[3]
			env.adjustment_brightness=variant[4]
			for k in (15 if ix==0 else 5):await process_frame
			root.get_texture().get_image().save_png("res://review/light%s-%d.png"%[index,ix])
			ix+=1
		print("Light studies of ",item[0])
	site.queue_free()
	cam.queue_free()
	await process_frame
	await process_frame
	quit()
