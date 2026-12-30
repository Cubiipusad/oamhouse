extends "res://review/desk_reach.gd"
## Integration coverage for application routing, live stage gear, private
## previews and purpose-specific controls on real in-world screens.

func station(id,expected):
	if w.active:w._release()
	var screen=h.information.stations.get(id)
	var near=screen and _approach(id,screen)
	check(near,"Find screen "+id)
	if not near:return false
	if not await enter_station(id):return false
	check(display.purpose==expected,"Purpose "+expected+" at "+id)
	return true

func picture(name):
	for child in display.panel.get_children():
		if child is Button or child is Label:
			var r=child.get_rect()
			if r.end.x>1217. or r.end.y>685.:check(false,"Outside screen "+name+" "+child.text)
			var font=child.get_theme_font("font")
			var px=child.get_theme_font_size("font_size")
			if child is Button and child.text!="" and font.get_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-5:
				check(false,"Button truncated "+name+" "+child.text)
	await snapshot(name)

func writing():
	if not await station("relations/desk/01","publicity"):return
	await picture("news")
	await button("starter/guide/show")
	check(display.page=="guide","Fresh desk has a usable preparation guide")
	await button("go/Start")
	await button("note/Release")
	check(display.page=="editor" and display.text.text.contains("Headline"),"Press template has usable sections")
	await button("back")
	await button("template/Presentation")
	display.title.text="The garden line"
	display.text.text="Five stops\n---\nSculpture gardens\n---\nFirst Goetheanum"
	await button("file")
	await button("go/Start")
	await button("view/slides")
	check(display.rows.size()==1 and display.rows[0].title=="The garden line","Slide collection")
	await picture("filtered")
	await button("row/0")
	await button("edit")
	display.text.text="Unfiled revision"
	display._changed()
	await button("go/Inbox")
	await button("back")
	check(display.page=="editor" and display.dirty and display.text.text=="Unfiled revision","A different action cannot confirm discarding a revision")
	await button("back")
	check(display.desk.view_id=="slides" and display.rows.size()==1,"Back retains filtered desk")
	if not await station("library/desk/01","library"):return
	await picture("library")
	await button("guide/open")
	await picture("guide")
	await button("guide/show")
	await picture("article")
	await button("go/Start")
	await button("view/show")
	check(display.rows.size()==1 and display.rows[0].title=="The garden line","Shared catalogue")
	if not await station("treasury/desk/01","finance"):return
	await button("template/Spending request")
	display.title.text="Meeting material"
	display.text.text="Printed course packs"
	display.cash.text="40.25"
	await button("submit")
	await button("go/Start")
	check(display.rows.size()==1 and display.rows[0].sum=="GBP 40.25","Reviewer sees amount")
	await picture("finance")
	await button("row/0")
	await button("approve")
	await button("go/Start")
	await button("view/answers")
	check(display.rows.size()==1 and display.rows[0].state=="Approved","Decisions view")
	if not await station("board/desk/01","room"):return
	await picture("meeting")
	await button("desk/present")
	check(display.page=="room" and display.buttons.has("stage/desk"),"Table can switch to a presentation")
	await button("stage/desk")
	check(display.desk.active=="list","Back to agenda")
	if not await station("data/desk/01","records"):return
	await picture("records")
	await button("view/answers")
	check(display.rows.size()==1 and display.rows[0].kind=="Spending request","Data Centre decision filter")
	if not await station("files/desk/01","archive"):return
	await picture("archive")
	await button("go/Find")
	await button("row/0")
	check(display.buttons.has("retrieve"),"Can retrieve matching bank")
	await button("retrieve")
	check(not w.active,"Aisle request leaves desk")

func equipment():
	if not await station("operations/desk/08","security"):return
	await button("camera/5")
	check(h.facilities.security.channel==5,"Camera switches in Security control")
	await _wait(14)
	await picture("security")
	await button("circuit/1")
	await picture("doors")
	var locks=h.facilities.security.status(1)
	await button("doors/1/secure")
	check(h.facilities.security.status(1)==locks,"Locks require confirmation")
	await button("doors/1/secure")
	var next=h.facilities.security.status(1)
	check(next[2]==next[3] and next[3]>0,"Console actually operates security locks")
	await button("doors/1/release")
	await button("doors/1/release")
	check(h.facilities.security.status(1)[2]==0,"Console releases security locks")
	if not await station("guard/desk/01","security"):return
	await button("camera/1")
	check(h.services.security.index==1,"Reception preview follows local selection")
	await picture("guard")
	if not await station("international/desk/01","relay"):return
	await button("topic/2")
	await picture("relay")
	check(s.parts.international.get_meta("comm_controller").page==2,"Select globe channel")
	var bad=w._request(1,{"key":w.key,"packet":{"op":"control","command":"topic","number":3}})
	check(not bad.ok,"Unknown shared channel rejected")
	if not await station("staffhub/desk/06","personnel"):return
	check(display.desk.view_id=="team","Staff files opens on department papers")
	if not await station("staffhub/desk/07","mail"):return
	check(display.tab=="Inbox","Mail desk opens on review")
	if not await station("staffhub/desk/08","forms"):return
	await button("desk/print/2")
	check(s.parts.staffhub.get_meta("comm_controller").copy==2,"Forms terminal selects the correct printout")
	await picture("forms")
	if not await station("atlas/desk/02","world"):return
	await button("pin/3")
	check(h.facilities.marker_at.atlas==3 and display.desk.live[3].visible,"Map pin moved world table")
	await picture("world")
	await button("desk/brief")
	check(display.text.text.contains("Vancouver") and display.text.text.contains("49.28"),"Brief starts with the chosen point")
	if not await station("oio/desk/03","field"):return
	await button("city/5")
	check(h.facilities.exhibits.active_marker==5 and h.facilities.marker_at.atlas==3,"Separate map markers per room")
	await picture("field")
	await button("city/-1")
	check(not s.parts.oio.get_meta("beacon").visible,"Clear map marker")
	if not await station("staffhub/tablet/04","learning"):return
	await button("topic/1")
	await button("desk/print")
	await picture("lesson")
	check(s.parts.staffhub.get_meta("comm_controller").copy==1,"Print selected form")
	await button("desk/form")
	check(display.title.text=="Transfer note","Fill selected form")
	if not await station("tea/desk/01","refreshments"):return
	await picture("tea")
	await button("serve/0")
	check(not w.active and h.services.drink==0,"Direct tea order")
	if not await station("cinema/desk/02","projection"):return
	await button("cinema/live")
	await picture("film")
	check(h.facilities.projector.source=="live","Stage relay on in member theatre")
	await button("cinema/slides")
	check(h.facilities.projector.source=="slides","Training slides on")
	await button("go/Room")
	await picture("training")

func show():
	if not await station("keynote/lectern/01","lectern"):return
	var production=h.programme
	var deck=production.desk
	var motor=deck.travel
	check(not deck.travel.linked,"Local motor")
	check(display.stage.active and not display.buttons.has("go/Inbox"),"No office functions at the lectern")
	check(h.identity.actor.visible and h.identity.actor.figure.layers==1<<(h.identity.PERSONAL-1) and not w.lens.get_cull_mask_value(h.identity.PERSONAL),"Speaker visible to stage camera only")
	w._touch=301.
	await _wait(1)
	check(w.active,"Talk stays open after five minutes without input")
	await button("stage/timer")
	await button("go/Present")
	await button("row/0")
	await button("stage/next")
	check(not production.shows.has("keynote") and display.stage.index==1,"Preview kept private")
	await button("present")
	await button("present")
	check(production.shows.keynote.body=="Sculpture gardens","Starts on selected page")
	await button("cmd/cue:1")
	await _wait(8)
	check(display.stage.clock>0 and display.stage.nodes.plate.texture!=null,"Timer and live confidence display persist")
	check(display.feedback.contains("Slides"),"Cue leaves speaker shortcuts on screen")
	await picture("speaker")
	await button("stage/cameras")
	await button("cmd/camera:1")
	await button("cmd/focus:1")
	await _wait(68)
	check(h.services.broadcast.mode==1 and deck.current_focus==1,"Follow camera and spotlight")
	await picture("cameras")
	await button("stage/position")
	check(not h.services.broadcast.preview_desk,"Preview stops after leaving camera controls")
	await button("stage/mark/7")
	press(KEY_RIGHT)
	check(display.stage.selected_x==500 and motor.target_x==motor.HOME_X,"Position arrow nudges preview only")
	press(KEY_LEFT)
	await button("stage/left")
	await picture("position")
	check(motor.state==motor.State.DOCKED,"Destination preview does not move cart")
	await button("stage/move")
	check(not w.active and motor.target_x==-500 and motor.depth==2,"Queue precise mark and release speaker")
	check(h.identity.actor.figure.layers==(1 if h.identity.actor.selection>=h.identity.actor.FIRST else 1<<17),"Restore body when leaving lectern")
	if not await station("keynote/console/03","production"):return
	await _wait(9)
	await button("cmd/hold")
	var stopped=motor.point
	await _wait(14)
	check(stopped==motor.point and motor.state==motor.State.HOLD,"Production desk suspends travel")
	await button("cmd/resume")
	check(motor.state==motor.State.MOVING,"Resume travel")
	for i in 200:deck._motion(.05)
	check(motor.point.distance_to(Vector2(-.5,motor.DEPTHS[2]))<.002,"Reaches chosen point")
	var itinerary=preload("res://aisles.gd")
	for row in 3:
		for x in [-9.5,0.,3.5,9.5]:
			var cart=Vector2(x,motor.DEPTHS[row])
			var start=Vector3(x,1.2,cart.y+(.95 if row==2 else -.95))
			var line=itinerary.auditorium(start,"exit",cart)
			check(line.size()>1 and absf(line[1].x-cart.x)>1.3 and is_equal_approx(line[1].z,start.z),"Exit path clears stand %s"%[cart])
	if deck.readouts:
		check(deck.readouts[0].get_shader_parameter("lectern_pos").distance_to(motor.point)<.002,"Monitor tracks actual position")
	await picture("booth")
	motor.aim(2000,0)
	display.stage.tick(1.)
	check(display.stage.selected_x==2000 and display.stage.selected_depth==0,"Open desk follows a move commanded elsewhere")
	await button("stage/home")
	motor.aim(-500,2)
	display.stage.tick(1.)
	check(display.stage.selected_x==motor.HOME_X and display.stage.selected_depth==1,"Operator's uncommitted selection survives another console's move")
	for i in 200:deck._motion(.05)
	await button("stage/full")
	check(u.page=="theatre" and not w.active,"Full desk opens from Technical balcony")
	h.choose("desk:4")
	await _wait(8)
	check(u.show_tab==4,"Full desk position tab")
	await snapshot("production")
	h.choose("store")
	h.choose("mark:1000:1")
	h.choose("hold")
	check(motor.target_x==1000 and motor.state==motor.State.HOLD,"Full desk can hold a move")
	h.choose("resume")
	h.choose("recall")
	for i in 200:deck._motion(.05)
	check(motor.target_x==-500 and motor.depth==2 and motor.state==motor.State.DOCKED,"Saved mark and depth recall")
	u.open("")
	if not await station("keynote/lectern/01","lectern"):return
	var refused=w._request(1,{"key":w.key,"packet":{"op":"control","command":"mark:10500:2"}})
	check(not refused.ok,"Out-of-bounds mark refused")
	check(not w._request(1,{"key":w.key,"packet":{"op":"find","tab":"Find"}}).ok,"No general filing even for host at lectern")
	check(not w._request(1,{"key":w.key,"packet":{"op":"get","ref":"OAM-00002"}}).ok,"No claim exposed at lectern")
	if not await station("keynote/desk/01","auditorium"):return
	await picture("programme")
	check(not display.buttons.has("cmd/clear"),"No show control at audience kiosk")
	await button("equipment/tickets")
	check(u.page=="seats","Opens seating selection")
	u.open("")

func run():
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	root.set_meta("filing_path","user://profile-check-"+str(Time.get_ticks_usec()))
	await start_house()
	space=p.get_world_3d().direct_space_state
	capsule.shape=p.get_child(0).shape
	capsule.exclude=[p.get_rid()]
	await writing()
	await equipment()
	await show()
	if w.active:w._release()
	print("Station profiles ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
