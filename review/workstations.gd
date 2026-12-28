extends "res://review/experience.gd"
## Walk up to the actual instrument, then use physical-screen mouse rays and
## keyboard events. Can save rendered views with -- <folder>.
var w
var display
var folder=""
var screen_key="relations/desk/01"

func _wait(n=3):
	for i in n:await process_frame

func snapshot(id):
	if folder=="" or DisplayServer.get_name()=="headless":return
	await _wait(4)
	await RenderingServer.frame_post_draw
	var dest=folder.path_join("desk_"+id+".png")
	root.get_texture().get_image().save_png(dest)

func start_house():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	u=h.ui
	w=h.work
	h.focused=true
	u.motion=false
	u.open("")
	await ticks(5)

func approach(key_name,distance=.95,dy=.02):
	var a=h.information.stations[key_name]
	var axis=a.global_basis.z
	axis.y=0.
	var place=a.global_position+distance*axis.normalized()
	place.y=s.parts[key_name.get_slice("/",0)].global_position.y+dy
	await put(place)
	aim_at(a.global_position)
	h._context(p.position)
	check(h.context=="work" and h.subject==key_name,"Facing "+key_name+" from "+h.where+" resolves "+str(h.subject))

func enter_station(key_name):
	press(KEY_E)
	await _wait(4)
	check(w.active and w.key==key_name,"E opens "+key_name)
	if not w.active:return false
	display=w.screen
	check(w.lens.current and w._ready_for_input and not u.visible,"desk view active")
	check(w.plane.global_position.distance_to(w.anchor.global_position)<.01,"content on physical screen")
	check(w.lens.get_cull_mask_value(20) and not p.eye.get_cull_mask_value(20),"only workstation lens can see this layer")
	return true

func pointer(local):
	var pos=(local/Vector2(w.SIZE)-Vector2(.5,.5))*w.plane.mesh.size
	var dest=w.plane.global_transform*Vector3(pos.x,-pos.y,0)
	var xy=w.lens.unproject_position(dest)
	if w.pixel_at(xy).distance_to(local)>1.0:check(false,"screen picks to within 1 px")
	var motion=InputEventMouseMotion.new()
	motion.position=xy
	h._input(motion)
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=xy
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		h._input(ev)

func button(id):
	if not display.buttons.has(id):
		check(false,"Button "+id+" on "+display.page+"  "+display.feedback)
		return false
	pointer(display.buttons[id].get_global_rect().get_center())
	await _wait(3)
	return true

func type_text(value):
	for c in value:
		if c=="\n":
			press(KEY_ENTER)
			continue
		var ev=InputEventKey.new()
		ev.pressed=true
		ev.unicode=c.unicode_at(0)
		ev.keycode=c.to_upper().unicode_at(0)
		ev.physical_keycode=ev.keycode
		h._input(ev)
		ev.pressed=false
		h._input(ev)
	await _wait(3)

func exit_desk():
	press(KEY_ESCAPE)
	await _wait(4)
	check(not w.active and p.eye.current and not w.plane.visible and not display.panel,"return to walking view and erase panels")

func desk_checks():
	await approach(screen_key)
	await _wait(40)
	await snapshot("walk")
	if not await enter_station(screen_key):return
	check(display.page=="list" and w.last_received.get("ok",false),"open departmental collection")
	await snapshot("list")
	if not await button("go/Write"):return
	await snapshot("write")
	if not await button("template/Presentation"):return
	var topic="Regional open day"
	var note="Welcome, friends.\n---\nSecond page."
	await type_text(topic)
	check(display.title.text==topic,"keyboard and global shortcuts stay inside title")
	pointer(display.text.get_global_rect().get_center())
	await type_text(note)
	check(display.text.text==note,"keyboard writes a multiline slide deck")
	await snapshot("edit")
	await button("save")
	check(display.record.ref!="" and not display.dirty and display.record.revision==1,"save private draft")
	await button("file")
	check(display.page=="reading" and display.record.get("can_show",false),"file for the House")
	await snapshot("read")
	await button("history")
	await snapshot("history")
	await button("go/Find")
	await snapshot("search")
	check(display.rows.size()==1 and display.rows[0].title==topic,"file and find")
	await button("go/Notices")
	if not display.text:return
	pointer(display.text.get_global_rect().get_center())
	await type_text("The north garden opens at four.")
	await button("notice")
	check(h.programme.notice.is_empty(),"confirm before publishing")
	await button("notice")
	check(h.programme.notice.get("body")=="The north garden opens at four.","normal broadcast")
	await snapshot("broadcast")
	await button("cmd/dismiss")
	check(h.programme.notice.is_empty(),"clear broadcast")
	await exit_desk()

func podium():
	var id="keynote/lectern/01"
	var show=h.programme
	var desk=show.desk
	desk.set_staging(1)
	await ticks(100)
	var a=h.information.stations[id]
	await approach(id,.62,a.global_position.y-s.parts.keynote.global_position.y-1.13)
	await snapshot("stage")
	if not await enter_station(id):return
	check(display.page=="room","lectern opens on room controls")
	await snapshot("lectern")
	await button("go/Present")
	await snapshot("choose")
	if await button("row/0"):
		await snapshot("file")
		await button("present")
		await button("present")
		check(show.shows.get("keynote",{}).get("body","")=="Welcome, friends.","projection uses approved public pages")
	if display.page!="room":display.action("go/Room")
	if not show.shows.has("keynote"):await button("cmd/sample")
	await button("cmd/next")
	check(show.shows.get("keynote",{}).get("index",-1)==1,"advance one slide")
	await snapshot("live")
	press(KEY_LEFT)
	await _wait()
	check(show.shows.get("keynote",{}).get("index",-1)==0,"go back one slide")
	await button("cmd/low")
	check(is_equal_approx(s.power.get("keynote",1.),.18),"room lighting")
	await button("cmd/full")
	var state=desk.main_curtain_open
	press(KEY_C)
	await _wait()
	check(desk.main_curtain_open!=state,"front curtain toggle")
	await button("cmd/front")
	state=desk.curtain_open
	await button("cmd/curtain")
	check(desk.curtain_open!=state,"rear curtain toggle")
	await button("cmd/curtain")
	await button("cmd/clear")
	check(not show.shows.has("keynote") and not desk.stage_image.get_shader_parameter("show_feed"),"lectern stops feed")
	await exit_desk()

func run():
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	await start_house()
	var total=0
	var invalid=[]
	for key_name in h.information.stations:
		var a=h.information.stations[key_name]
		total+=1
		var size=a.get_meta("face_size")
		if size.x<.025 or size.y<.025 or not a.global_transform.is_finite():invalid.append(key_name)
	check(total>100 and invalid.is_empty(),"%d physical screens have valid surface geometry %s"%[total,str(invalid)])
	await desk_checks()
	if w.active:w._release()
	await podium()
	print("Desk checks ",checks,"  failures ",errors)
	quit(1 if errors else 0)
