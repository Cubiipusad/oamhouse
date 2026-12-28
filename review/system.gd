extends SceneTree
var failures=0
var items=0
func verify(value,note):
	items+=1
	if not value:
		print("Failed ",note)
		failures+=1
	else:print("OK ",note)
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")
func run():
	var h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	var site=h.site
	var index=h.information
	var image=Image.create(16,16,false,Image.FORMAT_RGB8)
	image.fill(Color.RED)
	var tex=ImageTexture.create_from_image(image)
	var found=0
	var wide=0
	for key in index.screens:
		var n=index.screens[key]
		if key.contains("panorama"):
			var mat=n.get_meta("surface")
			if index.publish(key,tex) and mat.get_shader_parameter("feed")==tex:
				index.publish(key,null)
				if mat.get_shader_parameter("show_feed")==false:wide+=1
			continue
		if index.publish(key,tex):
			var face=n.get_node("Feed")
			if face.material_override.albedo_texture==tex and face.mesh.size.x>.026:found+=1
			index.publish(key,null)
	verify(found+wide==index.screens.size(),str(found)+" flat displays and "+str(wide)+" panoramic mounts")
	var nav=h.route
	for dest in site.plan.TITLES:
		nav.set_destination(dest)
		nav.refresh(1,Vector3(0,0,45.82))
		verify(nav.points.size()>1,"guide to "+dest)
	for dest in site.plan.Sites.ROOMS:
		var r=site.plan.rooms[dest]
		var label=site.plan.title(dest)
		var level=r.level
		var published=dest in site.plan.level_ids[level]
		verify(published==(r.get("access","")!="hidden"),label+" directory visibility")
		nav.set_destination(dest)
		nav.refresh(1.,Vector3(0,0,45.82))
		verify(nav.points.size()>1 and (nav.active_lift>=0 or nav.points[-1].distance_to(site.plan.goal(dest))<1.57),"up to "+label)
		nav.set_destination("reception")
		nav.refresh(1.,site.plan.goal(dest))
		verify(nav.points.size()>1 and (nav.active_lift>=0 or nav.points[-1].distance_to(site.plan.goal("reception"))<1.74),"out of "+label)
	for id in site.plan.SUITES:
		for j in site.plan.SUITES[id].size():
			var key=id+"/"+str(j)
			nav.set_destination(key)
			nav.refresh(1,Vector3(-70,0,0) if id=="stairs" else site.plan.goal(id))
			verify(nav.points.size()>1 and nav.points[-1].distance_to(site.plan.goal(key))<.01,"guide to "+key)
	nav.set_destination("gardens")
	nav.refresh(1,Vector3(0,-10.8,0))
	verify(nav.active_stop==3 and "Gardens" in nav.instruction and nav.route.has("stop1"),"garden uses a real train")
	for stop in range(3):
		nav.set_destination("gardens")
		nav.refresh(1,Vector3(site.plan.STOPS[stop],-10.8,9.21))
		verify(nav.active_stop==3 and "Gardens" in nav.instruction and nav.route.has("stop%d"%stop),"departure "+str(stop))
	nav.set_destination("gardens")
	nav.refresh(1,Vector3(0,-10.8,12.75))
	verify(nav.points[-1].x>2.5 and nav.points.size()==2,"boarded guide points at actual driving desk")
	nav.set_destination("office")
	nav.refresh(1,Vector3(0,0,3))
	verify(nav.instruction.contains("Lift"),"Watch uses a real lift")
	for action in ["quality","fast","quality","sound","sound","auto","cycle","hour-","hour+","heat+","heat-","local-","power-","watch","guest","bob"]:
		h.choose(action)
	verify(not h.watch and h.quality and not h.player.bob,"controls and credentials")
	var start=site.parts.entrance.fixtures[0][0].light_energy
	site.update_environment(.27,h.player.position)
	verify(site.parts.entrance.fixtures[0][0].light_energy<start,"local and global dimmer")
	h.choose("watch")
	var player=h.player
	player.position=Vector3(0,.023,25)
	for j in 20:await physics_frame
	h.pending_jump=true
	for j in 16:await physics_frame
	verify(player.position.y>.588,"jump")
	for j in 35:await physics_frame
	var chair=site.parts.atrium.seats[0]
	player.sit(chair[0],chair[1])
	for j in 38:await physics_frame
	verify(player.eye.global_position.distance_to(chair[0]+Vector3.UP*1.183)<.26,"seat view")
	var pivot=player.eye.global_position
	player.mouse(Vector2(310,-52))
	verify(player.eye.global_position.distance_to(pivot)<.01,"seated camera pivots in place")
	player.stand()
	verify(not player.seated and player.eye.position.y>1.5,"stand")
	var d=site.doors.filter(func(g):return g.area=="office")[0]
	d.toggle(true,false)
	d.toggle(true,true)
	verify(d.locked and not d.target,"lock office")
	print("Completed ",items," checks with ",failures," failures.")
	quit(1 if failures else 0)
