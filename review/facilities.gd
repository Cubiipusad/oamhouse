extends SceneTree
## Physical prompts, local equipment, lock circuits and occupancy transitions.
const P=preload("res://plan.gd")
var h
var u
var s
var f
var checks=0
var failures=0

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func test(value,note):
	checks+=1
	if not value:
		print("FAIL  ",note)
		failures+=1

func visit(id,pt,action):
	var room=s.parts[id]
	h.player.position=room.to_global(pt)
	h.player.rotation.y=room.rotation.y
	h.where=s.plan.location(h.player.position)
	s.cull(h.player.position)
	h._context(h.player.position)
	test(h.where==id,str(id," physical location at ",pt," reported ",h.where))
	test(h.context=="facility" and f.control==action,str(id," ",action," prompt ",h.context," ",f.control))
	h.interact()

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	h.set_physics_process(false)
	s=h.site
	u=h.ui
	f=h.facilities
	for item in P.Estate.MARKERS:
		var front=Vector3(sin(item[2]),0.,cos(item[2]))
		h.player.position=Vector3(item[0],0.,item[1])+1.725*front
		h.player.rotation.y=item[2]
		h.where=s.plan.location(h.player.position)
		s.cull(h.player.position)
		h._context(h.player.position)
		test(h.where=="court" and h.context=="grounds","E for directory "+str(item))
		h.interact()
		test(u.page=="map" and u.view_index==4 and u.plane==1,"3D marker opens the right view")
		u.open("")
	var divide=s.parts.commons.get_meta("partition")
	visit("commons",divide.switchpoint,"partition")
	test(divide.closed,"divider sets target")
	h.player.position=divide.to_global(Vector3(0,0,5))
	divide._process(4.)
	test(divide.alpha==0.,"visitor pauses divider")
	h.player.position=divide.to_global(Vector3(1.56,0,5))
	divide._process(4.)
	test(divide.alpha==1.,"divider clears")
	visit("commons",divide.switchpoint,"partition")
	divide._process(4.)
	test(divide.alpha==0.,"divider opens")
	for i in 2:
		visit("checkroom",s.parts.checkroom.get_meta("locker_point"),"locker")
		f.tick(1.)
		test(is_equal_approx(s.parts.checkroom.get_meta("locker_door").rotation.y,0. if i else -1.47),"locker hinge")
	visit("information",s.parts.information.get_meta("info_point"),"information")
	test(u.page=="welcome","welcome screen")
	h.choose("visit:waiting1")
	test(h.route.target=="waiting1" and u.page=="","welcome to visitor services")
	h.choose("clear")
	visit("coursepacks",s.parts.coursepacks.get_meta("course_pickup"),"packet")
	test(f.packet and u.page=="course","course pickup")
	h.choose("visit:cinema")
	test(h.route.target=="cinema" and u.page=="","course pack link")
	h.choose("clear")
	visit("cinema",s.parts.cinema.get_meta("cinema_console"),"cinema")
	var d=f.projector
	test(u.page=="cinema","operator console")
	h.choose("cinema/next")
	test(d.index==1 and d.title==d.TITLES[1],"next slide")
	h.choose("cinema/prev")
	test(d.index==0,"previous slide")
	h.choose("cinema/dim")
	test(s.power.cinema<.2,"cinema dim")
	h.choose("cinema/dim")
	test(is_equal_approx(d.light,1.),"cinema restore")
	h.choose("cinema/volume+")
	h.choose("cinema/bright-")
	test(is_equal_approx(d.volume,.37) and is_equal_approx(d.brightness,.9),"film levels")
	h.choose("cinema/blank")
	test(d.source=="blank","blank")
	h.choose("cinema/blank")
	test(d.source=="slides","restore")
	h.choose("cinema/live")
	h.services.tick(.1)
	f.tick(.1)
	test(d.wants_live() and s.relay_live and s.parts.keynote.visible,"live stage")
	s.cull(h.player.position)
	test(s.parts.keynote.visible,"stage stays live during culling")
	test(not d.load_file("res://project.godot") and d.source=="live","invalid file preserves cue")
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		test(d.load_file(args[0]) and d.playing and d.source=="film","local Ogg Theora")
		for i in 15:await process_frame
		h.choose("cinema/pause")
		test(d.paused,"pause")
		h.choose("cinema/pause")
		test(d.playing,"resume")
		h.choose("cinema/stop")
		test(not d.playing,"stop")
		h.choose("cinema/live")
	u.open("")
	visit("well",s.parts.well.get_meta("purification_point")+Vector3.BACK*1.61,"water")
	test(s.parts.well.get_meta("well_controller").cycle>6.,"purification well")
	h.services.tick(.1)
	test(not s.relay_live and not s.parts.keynote.visible,"auto sleep on leaving cinema")
	visit("operations",s.parts.operations.get_meta("ops_point"),"security")
	test(u.page=="command","security console")
	for i in f.security.VIEWS.size():
		h.choose("routecam/"+str(i))
		test(f.security.channel==i,"camera "+str(i))
	for i in 4:
		var group=f.security.circuits[i]
		for door in group:
			test(door.mode in ["manual","lock"],"excludes autonomous gates")
			door.target=true
		h.choose("doors/"+str(i)+"/close")
		test(group.all(func(x):return not x.target),"close group")
		h.choose("doors/"+str(i)+"/secure")
		var state=f.security.status(i)
		test(state[2]==state[3],"secure group")
		h.choose("doors/"+str(i)+"/release")
		test(f.security.status(i)[2]==0,"release group")
		for leaf in group:
			if leaf.access:
				leaf.toggle(false)
				test(not leaf.target,"still requires a card")
	u.open("")
	for r in ["international","staffhub"]:
		var room=s.parts[r]
		var controls=room.get_meta("comm_controller")
		visit(r,room.get_meta("comm_button"),"advance")
		test(controls.page==1,"next bulletin")
		for p in room.get_meta("comm_positions",[]):visit(r,p,"advance")
		if r=="international":continue
		visit(r,room.get_meta("staff_forms"),"forms")
		test(controls.phase>0.,"forms printer")
		var points=room.get_meta("staff_points")
		for i in points.size():
			visit(r,points[i],"record")
			test(f.station==i,"correct desk "+str(i))
	for r in ["oio","atlas"]:
		var room=s.parts[r]
		visit(r,room.get_meta("briefing"),"map")
		f.tick(.1)
		var pin=room.get_meta("beacon")
		test(pin.visible and pin.position.distance_to(room.get_meta("targets")[f.marker])<.002,"pin "+r)
	test(h.services.locate("lantern",s.parts.lantern.to_global(s.parts.lantern.get_meta("bar")))=="tea","bar service")
	print("Equipment   ",checks," checks   ",failures," failures")
	quit(1 if failures else 0)
