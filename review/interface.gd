extends SceneTree
var h
var p
var u
var out=""
var args
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")
func want(ids):
	if args.size()<=1:return true
	for i in ids:
		if i in args:return true
	return false

func pose(id,pos,at):
	var room=h.site.parts.get(id)
	if id=="car":room=h.site.train.car
	if id=="lift":room=h.site.lifts[0].cabin
	if room:
		pos=room.to_global(pos)
		at=room.to_global(at)
	p.position=pos-Vector3.UP*1.661
	p.pitch=asin(pos.direction_to(at).y)
	p.rotation.y=atan2(pos.x-at.x,pos.z-at.z)
	p.eye.rotation.x=p.pitch
	h.where=h.site.plan.location(p.position)
	h.site.cull(p.position)
	h._context(p.position)
	for i in 8:
		h.site.update_environment(.25,p.position)
		await process_frame
func shot(id,kind=""):
	if args.size()>1 and not id in args:return
	u.open(kind,h.site.lifts[0] if kind=="lift" else null)
	if kind=="map":
		if id=="find":
			u.typing=true
			u.query="pres"
			u._find()
		elif id.begins_with("map"):
			u.plane=int(id.right(1))
			u.view_index=0
			u.tab_pos=u.plane
	if kind=="department":u.department="keynote" if id=="wings" else "relations"
	if kind=="phone":
		if id!="phone":u.phone.screen.tab=id.capitalize()
		u.phone.screen.phase=1.0
	if kind=="theatre":
		u.show_tab=1 if id=="projection" else (2 if id=="settings" else (3 if id=="cameras" else 0))
		h.services.action("cue:4" if id=="blackout" else "cue:1")
		var desk=h.site.parts.keynote.get_meta("theatre")
		desk.set_focus(1)
		if id=="cameras":
			h.services.broadcast.select(4)
			desk.set_staging(1)
			desk.set_apron(true)
			desk._motion(8.)
		if id=="settings":
			desk.set_velvet(1)
			desk.set_staging(3)
			desk.set_gel(1)
			u._record(0)
		desk._curtain_frame(8.)
		desk._process(2.)
		for i in 11:
			h.services.broadcast.tick(.14,p.position,u.show_tab==3)
			h.site.update_environment(.14,p.position)
			await process_frame
	if id=="wing":
		for i in 15:
			h.services.broadcast.tick(.127,p.position,false)
			await process_frame
		print("Live screens ",h.services.broadcast.screens,"   frames ",h.services.broadcast.drawn)
	if id=="walls":h.services.action("picture:2")
	u.life=0
	u.age=.9
	u.hint_age=1.
	u.closing=""
	if kind=="phone":
		for i in 5:await process_frame
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	assert(pic.save_png(out.path_join("ui_"+id+".png"))==OK)
	print("Captured ",id," | ",u.page," | ",u.controls.size()," controls")
func run():
	args=OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	h.set_physics_process(false)
	u=h.ui
	p=h.player
	u.title_age=1.
	await pose("",Vector3(0,1.661,7.49),Vector3(0,2.271,-8))
	await shot("start")
	u.welcome_time=0
	for i in 4:await shot("map"+str(i),"map")
	if want(["grounds"]):
		await pose("court",Vector3(5.46,1.67,49.09),Vector3(0.,5.44,28.31))
		h.route.set_destination("court/2")
		h.route.refresh(1.,p.position)
		await shot("grounds","map")
		h.route.set_destination("")
	await shot("find","map")
	u.department="relations"
	await shot("suites","department")
	u.department="keynote"
	await shot("wings","department")
	await shot("seats","seats")
	u._update_seat(62,33)
	await shot("circle","seats")
	u._update_seat(52,19)
	await shot("gallery","seats")
	for page in ["phone","climate","access","sound"]:await shot(page,"phone")
	await shot("guide","help")
	if want(["command","matrix","officelinks","cameras_live"]):
		await pose("operations",Vector3(0,1.71,1.497),Vector3(0,2.261,-7.))
		for i in 12:
			h.facilities.tick(.12)
			await process_frame
		await shot("matrix")
		await shot("command","command")
		for i in 8:
			if not want(["cameras_live"]):break
			h.facilities.security.aim(1,i)
			for j in 3:
				h.facilities.tick(.161)
				await process_frame
			await shot("cameras_live","command")
			DirAccess.rename_absolute(out.path_join("ui_cameras_live.png"),out.path_join("cam_%d.png"%i))
		await pose("operations",Vector3(6.45,1.81,5.187),Vector3(.0,1.605,-3.92))
		await shot("officelinks")
	if want(["cinema","training_course","screen_live","relay_course","screen_seats"]):
		await pose("cinema",Vector3(3.07,1.674,6.438),Vector3(0,2.361,-7.))
		for i in 12:
			h.facilities.tick(.12)
			await process_frame
		await shot("training_course")
		await shot("cinema","cinema")
		h.facilities.projector.action("live")
		h.facilities.projector.action("dim")
		for i in 19:
			h.services.tick(.12)
			h.facilities.tick(.12)
			h.site.update_environment(.25,p.position)
			await process_frame
		await shot("screen_live","cinema")
		await shot("relay_course")
		var seat=h.site.parts.cinema.seats[6]
		await pose("cinema",seat[0]+Vector3.UP*1.19,Vector3(0,2.361,-7.))
		# A seated player's body remains on the floor, below the eye.
		p.position.y=h.site.parts.cinema.to_global(seat[0]).y
		p.eye.global_position=h.site.parts.cinema.to_global(seat[0]+Vector3.UP*1.19)
		h.where=h.site.plan.location(p.position)
		h.site.cull(p.position)
		for j in 4:
			h.services.tick(.12)
			h.facilities.tick(.12)
			await process_frame
		await shot("screen_seats")
		p.eye.position.y=1.661
		h.facilities.projector.action("slides")
		h.facilities.projector.action("dim")
	if want(["welcome"]):
		await pose("information",Vector3(-1.336,1.662,-.2),Vector3(-2.14,1.56,-2.645))
		await shot("welcome","welcome")
	if want(["course"]):
		await pose("coursepacks",Vector3(-2.11,1.662,.1),Vector3(-2.14,1.563,-1.6))
		await shot("course","course")
	if want(["tea","tea-room"]):
		await pose("tea",Vector3(0,1.67,4.45),Vector3(.548,1.49,-2.31))
		await shot("tea-room")
		await shot("tea","tea")
	if want(["security"]):
		await pose("guard",Vector3(0,1.67,3.27),Vector3(.543,1.676,-3.124))
		await shot("security")
	if want(["files"]):
		await pose("files",Vector3(-1.85,1.676,6.75),Vector3(-2.139,1.39,1.253))
		await shot("files","catalogue")
	if want(["walls"]):
		await pose("assembly",Vector3(1.88,1.664,10.28),Vector3(0,2,0))
		await shot("walls","assembly")
	if want(["deck","blackout","projection","focus","settings","cameras","wing"]):
		var booth=preload("res://rooms/halls_routes.gd").BOOTH
		await pose("keynote",booth+Vector3(0,1.71,.89),booth+Vector3(0,.31,-2.65))
		await shot("deck","theatre")
		await shot("blackout","theatre")
		await shot("projection","theatre")
		await shot("focus","theatre")
		await shot("settings","theatre")
		await shot("cameras","theatre")
		if want(["wing"]):
			await pose("keynote",Vector3(25.216,2.847,-40.81),Vector3(25.216,2.858,-42.95))
			await shot("wing")
	if want(["lift"]):
		await pose("lift",Vector3(0,1.68,1.36),Vector3(0,1.67,3.8))
		await shot("lift","lift")
	if not want(["board","desk","line","driving","running","auto"]):
		quit()
		return
	await pose("car",Vector3(0,1.68,-1.09),Vector3(0,1.77,1.81))
	h.route.set_destination("goetheanum")
	h.route.refresh(.5,p.position)
	await shot("board")
	await shot("line","rail")
	await pose("car",Vector3(2.726,1.646,-.118),Vector3(4.62,1.41,-.115))
	var tr=h.site.train
	tr.take_controls(p,1)
	for i in 30:tr.tick(1./60.,p,false)
	h._context(p.position)
	await shot("desk")
	tr.depart(1,true)
	tr.phase="run"
	tr.aboard=true
	tr.next=tr.target
	tr.speed=13.22
	tr.powering=false
	for i in 60:tr.tick(1./60.,p,false)
	await shot("driving")
	await shot("running","rail")
	tr.leave_controls()
	h._context(p.position)
	await shot("auto")
	quit()
