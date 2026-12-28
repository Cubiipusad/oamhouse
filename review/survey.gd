extends SceneTree
## Review a list of named metric camera poses in the actual campus.
## -- <outdir> "name;room;x y z;targetX targetY targetZ;hour;fov;optional route;cue;focus;curtain;velvet;gel;layout"
const Campus=preload("res://campus.gd")
const Guide=preload("res://guidance.gd")
func _initialize():
	call_deferred("run")
func coords(raw):
	var v=raw.split_floats(" ",false)
	return Vector3(v[0],v[1],v[2])
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2:
		quit(2)
		return
	var out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var site=Campus.new()
	root.add_child(site)
	current_scene=site
	site.assemble()
	var guide=Guide.new()
	root.add_child(guide)
	guide.attach(site)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.near=.049
	cam.far=237.0
	site.paused_clock=true
	for i in range(1,args.size()):
		var row=args[i].split(";")
		var tr=Transform3D.IDENTITY
		if row[1]!="":
			if row[1].begins_with("lift"):tr=site.lifts[int(row[1].right(1))].cabin.global_transform
			elif row[1].begins_with("stop"):tr=site.train.platform[int(row[1].right(1))].global_transform
			elif row[1]=="car":tr=site.train.car.global_transform
			else:tr=site.parts[row[1]].global_transform
		cam.fov=float(row[5])
		cam.position=tr*coords(row[2])
		cam.look_at(tr*coords(row[3]))
		site.clock_hour=float(row[4])
		var feet=cam.position-Vector3.UP*1.661
		# A lowered camera may be below standing eye height. Keep streaming
		# on its actual floor even while framing small details.
		if site.plan.rooms.has(row[1]):
			feet.y=maxf(feet.y,tr.origin.y)
		site.cull(feet)
		if row[1]=="entrance" and row.size()>7:
			site.check_phase=row[7]
			site.check_dir=int(row[8])
			site.check_time=float(row[9])*2.58
			site.scan(0.0,feet)
			for d in [site.first,site.last]:d.move(1. if d.target else .0)
		if row[1]=="keynote":
			var deck=site.parts.keynote.get_meta("theatre")
			var cue=int(row[7]) if row.size()>7 else 0
			deck.set_scene(cue)
			deck.set_focus(int(row[8]) if row.size()>8 else 0)
			deck.set_curtain(bool(int(row[9])) if row.size()>9 else true)
			if row.size()>10:deck.set_velvet(int(row[10]))
			if row.size()>11:deck.set_gel(int(row[11]))
			if row.size()>12:deck.set_staging(int(row[12]))
			deck._curtain_frame(8.)
			deck._process(2.)
		for d in site.doors:
			if row.size()>7 and row[1] in ["treasury","relations"] and d.satin_glass:
				d.parked=false
				d.locked=row[7]=="lock" and d.mode=="lock"
				d.target=row[7]=="open"
				d.move(1. if d.target else 0.)
			d.update(1.2,feet,true)
		guide.set_destination(row[6] if row.size()>6 else "")
		guide.refresh(.5,feet)
		guide.tick(.5,feet)
		for j in (21 if i<3 else 10):
			site.update_environment(.3,feet)
			await process_frame
		var result=root.get_texture().get_image().save_png(out.path_join(row[0]+".png"))
		print(row[0],"   ",site.plan.location(feet),"   ",result)
		if result!=OK:
			quit(1)
			return
	quit()
