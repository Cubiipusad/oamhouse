extends "res://review/workstations.gd"
## Two independent Godot processes, disposable profiles and loopback only.
## Only rendezvous markers, including one local invitation, use the temporary
## directory. Messages, permissions and document data use the real protocol.
var dir:String
var side:String
var net
var shows
var done=false
var run_port:int

func mark(name:String,value="ok"):
	var file=FileAccess.open(dir.path_join(name),FileAccess.WRITE)
	file.store_string(value)
	file.close()

func exists(name):
	return FileAccess.file_exists(dir.path_join(name))

func until(test:Callable,message:String,seconds=14.):
	var stop=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<stop and not test.call():
		await process_frame
	check(test.call(),side+" "+message)
	if not test.call():
		print("No response. ",net.status," role ",net.role()," page ",display.page if display else "n/a"," last ",w.last_received.get("error","-"))
		done=true
		net.leave()
		quit(1)
		await process_frame

func ready_ui():
	if display.pending!="":await until(func():return display.pending=="","screen replied")

func use(key_name):
	if w.active:await exit_desk()
	await approach(key_name)
	await _wait(9)
	await enter_station(key_name)
	await ready_ui()

func act(key_name):
	await button(key_name)
	await ready_ui()

func send(packet):
	w.last_received={}
	check(w.request(packet),"terminal request "+packet.op)
	await until(func():return not w.last_received.is_empty(),"terminal reply "+packet.op)
	return w.last_received

func hosting():
	await use(screen_key)
	var plan=await send({"op":"file","kind":"Document","department":"Public Affairs","title":"Desk procedures","body":"Read at the department","access":"Department"})
	check(plan.ok and plan.record.ref=="OAM-00001","Host creates an on-site file")
	var private_file=await send({"op":"save","kind":"Document","department":"General","title":"Draft paper","body":"Restricted"})
	check(private_file.ok and private_file.record.ref=="OAM-00002","Host creates a private draft")
	await exit_desk()
	check(net.host(run_port,"127.0.0.1"),"host loopback")
	mark("invite",net.invitation)
	await until(func():return net.count==2,"guest connected",80.)
	var id=net.people.keys()[0]
	check(net.role(id)=="Visitor" and net.display_name(id)=="Rae","new arrival has no inherited permissions")
	await until(func():return w.store.index.size()==3,"one guest enquiry arrived")
	check(w.inbox_pending,"Host gets a private inbox update")
	await use("treasury/desk/01")
	check(display.tab=="Inbox" and display.rows.size()==1 and display.rows[0].title=="Where is training?","Visitor was routed to inbox")
	await act("row/0")
	display.review_entry.text="East wing, level one."
	await act("resolve")
	check(w.store.index["OAM-00003"].state=="Resolved","persist answer")
	await until(func():return exists("answer"),"reply delivered")
	check(net.assign(id,"Member","Learning"),"grant personal writing only")
	await until(func():return exists("member"),"member checked personal writing and speaker access")
	check(net.assign(id,"Staff","Learning"),"Grant staff access")
	await until(func():return w.store.index.size()>=4,"staff submitted request")
	await act("go/Inbox")
	check(display.rows.size()==1 and display.rows[0].kind=="Spending request","Treasury sees the submitted request")
	await act("row/0")
	check(display.record.amount=="48.25" and display.record.decide,"decision tied to revision and amount")
	await act("approve")
	check(display.record.state=="Approved","approval recorded")
	await until(func():return exists("approved"),"request returned to submitter")
	await exit_desk()
	await until(func():return shows.shows.get("class1",{}).get("body")=="Open workshop","guest controls projection")
	await until(func():return absf(s.power.get("class1",1.)-.18)<.005,"guest controls room lighting")
	var carriage=shows.desk.travel
	await until(func():return carriage.state==carriage.State.OCCUPIED,"remote speaker holds moving lectern",24.)
	check(carriage.target_x==carriage.HOME_X-500,"staff sent a half-metre move")
	mark("held")
	await until(func():return carriage.state==carriage.State.DOCKED and absf(carriage.point.x-6.742)<.003,"stage travels with only guest in room")
	await until(func():return exists("moved"),"client reached same lectern mark")
	check(net.assign(id,"Watch","Learning"),"issue watch card")
	await until(func():return s.parts.international.get_meta("comm_controller").page==2,"Watch changed the shared globe channel")
	await until(func():return h.facilities.marker_at.atlas==4,"Watch moved the shared world table marker")
	await until(func():return shows.notice.get("urgent",false),"emergency received from Watch desk")
	check(shows._label.visible and shows.notice.body=="Exercise in progress","emergency banner displayed")
	await until(func():return not shows.notice,"emergency cleared across house")
	await until(func():return exists("watch_read"),"watch accessed Data Centre")
	u.open("theatre")
	h.services.import_media(PackedStringArray([ProjectSettings.globalize_path("res://art/land_2.jpg")]))
	check(shows.shows.get("keynote",{}).get("photo",false),"import image from control desk")
	u.open("")
	await until(func():return exists("image"),"stage image received")
	shows._command("resetshow")
	await until(func():return exists("revoke"),"guest at computer during demotion")
	check(net.assign(id,"Visitor","General"),"revoke visit privileges")
	await until(func():return net.count==1,"guest left")
	await until(func():return net.count==2,"guest returned")
	var second=net.people.keys()[0]
	check(id!=second and net.role(second)=="Visitor","new connection ID and no stale role")
	await until(func():return exists("return"),"stable author identity across rejoin")
	check(net.assign(second,"Watch","Learning"),"restore the original desk card")
	await until(func():return exists("recovered"),"interrupted draft available to the same card")
	var old=net.invitation
	net.dismiss(second)
	check(net.invitation!=old,"removal rotates invitation")
	await until(func():return exists("done"),"client verified removal")
	net.leave()
	var restored=preload("res://filing.gd").new()
	restored.open(root.get_meta("filing_path"))
	check(restored.index.size()==5 and restored.index["OAM-00004"].state=="Approved","host restart retains all files and spending decision")

func visiting():
	await until(func():return exists("invite"),"found host",55.)
	var code=FileAccess.get_file_as_string(dir.path_join("invite"))
	net.rename_person("Rae")
	check(net.join(code),"join invitation")
	await until(func():return net.connected,"TLS, invitation and role accepted")
	await use("reception/desk/02")
	check(display.page=="welcome" and display.buttons.has("route/library"),"Second counter offers directions")
	await act("guide/open")
	await act("guide/show")
	var staff_note=false
	for element in display.panel.get_children():
		if element is Label and element.text.contains("Staff card"):staff_note=true
	check(staff_note,"visitor guide explains presentation access")
	await act("go/Start")
	await act("route/library")
	check(not w.active and h.route.target=="library","Floor guide starts from reception screen")
	h.route.set_destination("")
	await use("reception/desk/01")
	check(display.job=="Visitor" and display.page=="editor" and display.record.kind=="Enquiry","Visitor reception form")
	var refused=await send({"op":"control","command":"emergency","text":"Testing"})
	check(not refused.ok,"Host refused a visitor broadcast")
	var denied=await send({"op":"get","ref":"OAM-00002"})
	check(not denied.ok and not denied.has("record"),"no private payload returned")
	display.title.text="Where is training?"
	display.text.text="Please send directions."
	await act("submit")
	check(display.record.ref=="OAM-00003" and display.record.state=="Submitted","sent enquiry from guest")
	await until(func():return exists("invite"),"session live")
	await act("go/Inbox")
	await until(func():return display.rows.size()==1,"answer appears without reopening inbox")
	await act("row/0")
	check(display.record.reason=="East wing, level one.","guest received answer")
	await act("back")
	check(display.page=="list" and display.tab=="Inbox" and display.rows.size()==1,"Back at reception returns to the inbox")
	mark("answer")
	await until(func():return net.role()=="Member","received member card")
	await use("reception/desk/02")
	await act("go/Write")
	check(display.buttons.has("template/Document") and not display.buttons.has("template/Presentation") and not display.buttons.has("template/Spending request"),"member writing uses personal templates")
	await act("template/Document")
	check(display.record.access=="Personal" and not display.buttons.has("access"),"member document remains personal")
	await exit_desk()
	var lectern="keynote/lectern/01"
	var height=h.information.stations[lectern].global_position.y-s.parts.keynote.global_position.y-1.13
	await approach(lectern,.62,height)
	await _wait(12)
	await enter_station(lectern)
	check(display.page=="audience" and display.feedback.contains("staff card") and not display.buttons.has("cmd/next"),"member gets seating and an explanation of staff access")
	var lights=await send({"op":"control","command":"cue:4"})
	check(not lights.ok,"member cannot run a lighting scene")
	mark("member")
	await until(func():return net.role()=="Staff","received new role")
	check(not w.active and not h.watch,"old interface closed on role change")
	await use("reception/desk/01")
	denied=await send({"op":"get","ref":"OAM-00001"})
	check(not denied.ok,"cannot read another department remotely")
	await use(screen_key)
	var right=await send({"op":"get","ref":"OAM-00001"})
	check(right.ok and not right.record.editable,"read same file at Public Affairs, no edit rights")
	await act("go/Write")
	await act("template/Spending request")
	display.title.text="Print course notes"
	display.cash.text="48.25"
	display.text.text="Print 25 copies for the first meeting."
	await act("submit")
	check(display.record.ref=="OAM-00004" and display.record.state=="Submitted","spending form submitted")
	await act("go/Inbox")
	await until(func():return display.rows.size()>1,"approval appears without reopening inbox")
	await act("row/0")
	check(display.record.state=="Approved","guest received approval")
	mark("approved")
	await use("class1/desk/03")
	await act("go/Write")
	await act("template/Presentation")
	display.title.text="Open day"
	display.text.text="Meeting\n---\nOpen workshop"
	await act("file")
	check(display.record.can_show,"guest filed a House presentation")
	await act("present")
	await act("present")
	await act("cmd/next")
	await until(func():return shows.shows.get("class1",{}).get("body")=="Open workshop","guest sees same page as host")
	await act("cmd/low")
	await exit_desk()
	var stand="keynote/lectern/01"
	var desk=h.information.stations[stand]
	await approach(stand,.62,desk.global_position.y-s.parts.keynote.global_position.y-1.13)
	await _wait(12)
	await enter_station(stand)
	check(display.stage.active and not display.buttons.has("go/Inbox"),"speaker has only equipment and presentation functions")
	var locked=await send({"op":"find","tab":"Find"})
	check(not locked.ok and not locked.has("list"),"host rejects office list at lectern")
	locked=await send({"op":"get","ref":"OAM-00004"})
	check(not locked.ok and not locked.has("record"),"lectern cannot retrieve even presenter's own expense claim")
	await act("go/Present")
	await act("row/0")
	check(display.page=="preview" and display.record.title=="Open day" and not display.record.has("history"),"private preview of filed presentation only")
	await act("stage/next")
	await act("present")
	await act("present")
	await until(func():return shows.shows.get("keynote",{}).get("body")=="Open workshop","guest starts from the previewed slide")
	await act("stage/position")
	await act("stage/left")
	await act("stage/move")
	await until(func():return exists("held") and not w.active and shows.desk.travel.state==shows.desk.Track.State.OCCUPIED,"clearance stop mirrored on guest")
	await put(s.parts.keynote.to_global(Vector3(9.8,1.196,-34.)))
	await until(func():return shows.desk.travel.state==shows.desk.Track.State.DOCKED and absf(shows.desk.travel.point.x-6.742)<.003,"guest sees completed move")
	mark("moved")
	await until(func():return net.role()=="Watch" and h.watch,"received watch access")
	await use("international/desk/01")
	await act("topic/2")
	await until(func():return s.parts.international.get_meta("comm_controller").page==2,"Watch sees chosen globe display")
	await use("atlas/desk/02")
	await act("city/4")
	await until(func():return h.facilities.marker_at.atlas==4,"Watch sees the world table marker")
	await use("data/desk/01")
	var full=await send({"op":"get","ref":"OAM-00002"})
	check(full.ok and full.record.body=="Restricted","Watch accesses a draft in Data Centre")
	await act("go/Notices")
	display.text.text="Exercise in progress"
	await act("emergency")
	await act("emergency")
	await until(func():return shows._label.visible,"on-screen emergency")
	await _wait(10)
	await act("cmd/dismiss")
	await until(func():return not shows._label.visible,"banner cleared")
	mark("watch_read")
	await until(func():return shows._external!=null,"received uploaded JPEG through link")
	check(shows._external.get_size()==Vector2(1536,517),"shared actual image dimensions")
	mark("image")
	await until(func():return not shows.shows.has("keynote"),"host stops image")
	await act("go/Write")
	await act("template/Document")
	display.title.text="Interrupted desk work"
	display.text.text="Not sent to the host."
	display._changed()
	display.auto_in=-1.
	mark("revoke")
	await until(func():return net.role()=="Visitor" and not h.watch,"role update")
	check(not w.active and h.where=="reception" and not w.last_received,"private view cleared and moved to reception")
	check(not w.dirty_copy.is_empty() and not w.can_restore(),"downgraded card cannot open the interrupted copy")
	net.leave()
	check(net.filing_house=="" and not w.can_restore(),"local house cannot reopen a visit draft")
	await _wait(15)
	check(net.join(code),"return on same invitation")
	await until(func():return net.connected,"connected again")
	await use("reception/desk/01")
	check(display.page=="editor" and display.text.text=="" and not w.can_restore(),"no previous session text on arrival")
	var old=await send({"op":"get","ref":"OAM-00003"})
	check(old.ok and old.record.reason=="East wing, level one.","recovered own enquiry after reconnect")
	mark("return")
	await until(func():return net.role()=="Watch","received original card")
	check(w.can_restore(),"original house and access can recover interrupted work")
	var home=w.dirty_copy.host
	w.dirty_copy.host="another house on the same address"
	check(not w.can_restore(),"an address alone is insufficient to recover work")
	w.dirty_copy.host=home
	await use("reception/desk/01")
	check(display.page=="restore","recovery offered on rejoining with the same access")
	await act("recover")
	check(display.page=="editor" and display.text.text=="Not sent to the host." and display.record.ref=="","reopens only as a new draft")
	display.auto_in=-1.
	mark("recovered")
	await until(func():return net.mode=="offline","host ended access")
	check(w.store.index.is_empty() and not w.active,"no host files copied to guest storage")
	net.join(code)
	await until(func():return net.mode=="offline","old invitation no longer works")
	mark("done")

func run():
	var args=OS.get_cmdline_user_args()
	dir=args[0]
	side=args[1]
	run_port=int(args[2])
	root.set_meta("filing_path","user://shared-work-"+dir.get_file()+"-"+side)
	await start_house()
	net=h.visitors
	shows=h.programme
	if side=="host":await hosting()
	else:await visiting()
	if done:return
	print("Shared work ",side,"  checks ",checks,"  failures ",errors)
	quit(1 if errors else 0)
