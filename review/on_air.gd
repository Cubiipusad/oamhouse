extends "res://review/workstations.gd"
## View real presentations from the audience side. Verify that a building
## alert interrupts a page and that dismissal restores the same page.
var show
var audience
var labels={"class1":"Seminar room I","cinema":"Member cinema","keynote":"Keynote Hall","assembly":"Circular assembly","foundation":"Foundation Stone Hall"}

func shot(key_name,id,distance,offset,height):
	if folder=="" or DisplayServer.get_name()=="headless":return
	var a=h.information.screens[key_name]
	var pos=a.global_position+a.global_basis.z*distance+a.global_basis.x*offset
	var base=s.parts[key_name.get_slice("/",0)].global_position.y
	pos.y=base+height
	s.cull(Vector3(pos.x,base+.02,pos.z))
	audience.global_position=pos
	audience.look_at(a.global_position,Vector3.UP)
	await _wait(12)
	await snapshot(id)

func run():
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	await start_house()
	show=h.programme
	h.set_physics_process(false)
	u.hide()
	audience=Camera3D.new()
	audience.fov=55
	root.add_child(audience)
	audience.make_current()
	show.desk.set_main_curtain(true)
	show.desk.set_curtain(true)
	var screens=0
	for room in show.PRESENTERS:
		var keys=show._targets(room)
		check(keys.size()>0,room+" presentation output")
		var card={"title":"Regional open day","label":labels.get(room,"House briefing"),"body":"Welcome to OAM House.\n\nThe first session starts in the atrium at 10.30.\nMeet the visiting team at reception.","page":"01   /   02","count":2,"index":0}
		show._publish(room,card)
		for endpoint in keys:
			screens+=1
			check(show._users.has(endpoint),"joined "+endpoint)
			var size=h.information.screens[endpoint].get_meta("face_size")
			var frame=Vector2(show._resolution(size))
			check(absf(frame.aspect()-size.aspect())<.045,"slide shape "+endpoint)
	await shot("class1/wall/01","briefing",4.8,-1.46,1.64)
	await shot("cinema/cinema/01","training",5.76,1.6,1.75)
	await shot("foundation/projection/01","forum",10.,2.,1.8)
	await shot("assembly/wall/04","tall",7.,.2,1.8)
	await shot("keynote/panorama/01","event",33.,-9.,3.8)
	show._announce({"title":"Today in the gardens","label":"House notice","urgent":false,"body":"The sculpture walk leaves from reception at four. Please arrive five minutes early."})
	check(not show._label.visible and show._users.has("reception/wall/01"),"public notice posted")
	await shot("reception/wall/01","notice",2.6,-.75,1.7)
	show._announce({"title":"Attention","label":"Emergency","urgent":true,"body":"Exercise in progress. Please follow the instructions of your host."})
	check(show._label.visible and show.shows.class1.index==0,"emergency preserves current page")
	await shot("class1/wall/01","emergency",4.8,-1.46,1.64)
	show._announce({})
	check(not show._label.visible and not show._users.has("reception/wall/01"),"normal signage restored")
	check(show._users.has("class1/wall/01") and show.shows.class1.index==0,"interrupted slide restored")
	for room in show.PRESENTERS:show._publish(room,{})
	check(not show._users and not show.desk.stage_image.get_shader_parameter("show_feed") and not h.facilities.projector.override_texture,"all screens return to normal")
	print("Presentations   ",show.PRESENTERS.size()," rooms   ",screens," outputs    ",checks," checks    ",errors," failures")
	quit(1 if errors else 0)
