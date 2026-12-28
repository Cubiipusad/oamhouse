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
	check(net.assign(id,"Watch","Learning"),"issue watch card")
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
	mark("answer")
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
	await until(func():return net.role()=="Watch" and h.watch,"received watch access")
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
	mark("revoke")
	await until(func():return net.role()=="Visitor" and not h.watch,"role update")
	check(not w.active and h.where=="reception" and not w.last_received,"private view cleared and moved to reception")
	net.leave()
	await _wait(15)
	check(net.join(code),"return on same invitation")
	await until(func():return net.connected,"connected again")
	await use("reception/desk/01")
	var old=await send({"op":"get","ref":"OAM-00003"})
	check(old.ok and old.record.reason=="East wing, level one.","recovered own enquiry after reconnect")
	mark("return")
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
