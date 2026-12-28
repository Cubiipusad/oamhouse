extends SceneTree
## Run with --headless --script review/visitors.gd. Only 127.0.0.1 is used.
## Optional -- ui [prefix] tests the actual handset, or -- capacity for eight peers.
## Optional -- timing measures an actual headless House + 7 guest rigs.
## Optional -- <path.png> renders an in-house view through the host's camera.
const Visitors=preload("res://visitors.gd")
const Actor=preload("res://rooms/wardrobe_actor.gd")
const Nav=preload("res://guidance.gd")
const Player=preload("res://player.gd")
const Desk=preload("res://rooms/halls_technical.gd")
const Build=preload("res://build.gd")
const Stock=preload("res://inlay_stock.gd")
const LOCAL="127.0.0.1"
const PORT=52731
class Site extends Node3D:
	var plan=preload("res://plan.gd").new()
	var parts={}
	var clock_hour=8.25
	var paused_clock=false
class House extends Node3D:
	var site
	var player
	var identity
	var route
	var visitors
	var desk
	var automated=true
	var quality=true
	var audio={"muted":false}
	var ui
	func choose(id):ui.select(id)
var copies=[]
var checks=0
var failures=0
var picture=""
var capacity=false
var benchmark=false
var panel=false
var ui_prefix=""

func _initialize():
	root.set_meta("review",true)
	var args=OS.get_cmdline_user_args()
	if args.size() and args[0]=="capacity":capacity=true
	elif args.size() and args[0]=="timing":benchmark=true
	elif args.size() and args[0]=="ui":
		panel=true
		if args.size()>1:ui_prefix=args[1]
	elif args.size():picture=args[0]
	call_deferred("run")

func check(ok,label):
	checks+=1
	if ok:return
	failures+=1
	print("FAILED ",label)

func make_person(index:int):
	var h=House.new()
	root.add_child(h)
	h.visible=index==0
	if index==0 and picture!="":
		h.site=load("res://campus.gd").new()
		h.add_child(h.site)
		h.site.assemble()
		h.desk=h.site.parts.keynote.get_meta("theatre")
	else:
		h.site=Site.new()
		h.add_child(h.site)
		var room=Node3D.new()
		h.site.parts.keynote=room
		h.site.add_child(room)
		room.transform=h.site.plan.rooms.keynote.xf
		h.desk=Desk.new()
		room.add_child(h.desk)
		h.desk.set_process(false)
		h.desk.set_scene(0)
		room.set_meta("theatre",h.desk)
		var floor=Build.new()
		h.site.add_child(floor)
		for side in [-1,1]:Stock.run(floor,Vector3(-66,0,side*1.322),Vector3(-15,0,side*1.322))
	h.route=Nav.new()
	h.add_child(h.route)
	h.route.attach(h.site)
	h.player=Player.new()
	h.add_child(h.player)
	h.player.install()
	h.player.position=Vector3(-26-index*2,0,index*.46-1.)
	h.player.eye.current=false
	var companion=Actor.new()
	h.add_child(companion)
	h.identity={"choice":index%4,"actor":companion}
	companion.fit(h.identity.choice,1<<17)
	companion.visible=false
	h.visitors=Visitors.new()
	h.add_child(h.visitors)
	h.visitors.bind(h)
	copies.append(h)
	return h

func frames(n):
	for i in n:
		for h in copies:h.visitors.tick(1./60.)
		if i%5==0:await process_frame

func path(a,b,s=1):
	return PackedVector3Array([Vector3(a,0,s*1.322),Vector3(b,0,s*1.322)])

func guarding():
	for ip in ["localhost","example.test","192.168.0.255","192.168.04.1","192.168.0.1:8080","172.32.1.2","172.15.1.1","198.51.100.9","::1","0.0.0.0","","10.0.0.1 "]:
		check(not Visitors.local_ip(ip),"private address guard "+ip)
	for ip in [LOCAL,"192.168.1.27","172.31.1.5","172.16.1.3","10.23.14.5"]:
		check(Visitors.local_ip(ip),"valid local address "+ip)
	for pair in [
		[Visitors.Kind.POSE,PackedFloat32Array([0,0,0,0,0,0,0,0,7,0,0,0])],
		[Visitors.Kind.POSE,PackedFloat32Array([0,0,0,NAN,0,0,0,0,1,0,0,0])],
		[Visitors.Kind.HOUSE,PackedInt32Array([23,8])],
		[Visitors.Kind.GUIDE,PackedVector3Array([Vector3.INF,Vector3.ZERO])],
		[Visitors.Kind.GUIDE,{"path":[]}],
		[Visitors.Kind.ROSTER,PackedInt32Array([1])],
		[Visitors.Kind.GOODBYE,"text"]]:
		var bytes=PackedByteArray()
		bytes.resize(Visitors.HEADER)
		bytes.append_array(var_to_bytes(pair[1]))
		check(Visitors._payload(bytes,pair[0])==null,"packet guard "+str(pair[0]))

func photograph():
	var host=copies[0]
	host.player.position=Vector3(-25.4,0,.05)
	for i in range(1,5):
		var h=copies[i]
		h.identity.choice=i-1
		h.player.position=[Vector3(-29.47,0,-2.06),Vector3(-30.07,0,-.616),Vector3(-29.47,0,.79),Vector3(-30.09,0,2.04)][i-1]
		h.player.rotation.y=-PI*.5+(i-2.5)*.143
		h.player.velocity=Vector3.ZERO
		h.player.seated=false
		h.player.pitch=.07
		if i in [1,3]:h.visitors.wave()
	var cam=host.player.eye
	cam.current=true
	cam.fov=62.
	cam.position.y=1.355
	cam.look_at(Vector3(-30.,.755,-.13))
	host.site.cull(host.player.position)
	host.site.clock_hour=12.
	host.site.paused_clock=true
	await frames(39)
	for i in 10:
		host.site.update_environment(.23,host.player.position)
		await process_frame
	check(root.get_texture().get_image().save_png(picture)==OK,"save visitor view")

func panel_view(ui,state):
	ui.queue_redraw()
	await process_frame
	await process_frame
	if ui_prefix!="":check(root.get_texture().get_image().save_png(ui_prefix+"-"+state+".png")==OK,"capture "+state)

func panel_button(ui,id,x,y,press=false):
	var found=ui.click(((ui.size-ui.page_size)*.5).round()+Vector2(x,y))
	check(found==id,"hit "+id+" at "+str(Vector2(x,y))+" saw "+found)
	if press and found==id:ui.game.choose(found)

func panel_key(ui,k,ctrl=false,shift=false):
	var event=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.ctrl_pressed=ctrl
	event.shift_pressed=shift
	event.pressed=true
	return ui.key(event,k)

func panel_checks():
	root.disable_3d=true
	var host=make_person(0)
	var a=make_person(1)
	var ui=preload("res://handset.gd").new()
	root.add_child(ui)
	host.ui=ui
	a.ui=ui
	ui.attach(a)
	ui.ready_to_visit=true
	ui.motion=false
	ui.open("help")
	await panel_view(ui,"guide")
	panel_button(ui,"lan:open",449,517,true)
	check(ui.page=="visits" and ui.visit_back,"guide to local visits")
	await panel_view(ui,"offline")
	panel_button(ui,"lan:host",509,312)
	panel_button(ui,"close",570,40)
	panel_button(ui,"lan:share",568,551,true)
	check(not a.visitors.share,"privacy switch off")
	panel_button(ui,"lan:share",551,552,true)
	check(a.visitors.share,"privacy switch on")
	panel_key(ui,KEY_TAB,true,true)
	check(ui.nav==ui.choices[-1],"backward keyboard focus starts at last control")
	panel_button(ui,"lan:address",203,445,true)
	ui._edit_address(LOCAL,LOCAL.length())
	panel_key(ui,KEY_ENTER)
	check(ui.visit_note!="" and a.visitors.mode=="offline","invalid invitation stays offline")
	await panel_view(ui,"invalid")
	panel_button(ui,"lan:erase",315,437,true)
	check(ui.visit_address=="","clear incomplete invitation")
	panel_button(ui,"lan:paste",385,444)
	panel_button(ui,"lan:join",511,444)
	if not host.visitors.host(PORT,LOCAL):
		check(false,"loopback fixture unavailable")
		quit(1)
		return
	ui.game=host
	ui.visit_interfaces=PackedStringArray([LOCAL,"192.168.26.4"])
	await panel_view(ui,"interfaces")
	panel_button(ui,"lan:network",507,288)
	ui.game=a
	ui.visit_name="Rae"
	var invite=host.visitors.invitation
	ui._edit_address(invite,invite.length())
	await panel_view(ui,"typing")
	panel_key(ui,KEY_ENTER)
	check(a.visitors.mode=="client","join from invitation field")
	await panel_view(ui,"joining")
	panel_button(ui,"lan:leave",122,598)
	await frames(70)
	check(host.visitors.count==2 and a.visitors.connected and a.visitors.role()=="Visitor","connected to loopback as visitor")
	await panel_view(ui,"client")
	panel_button(ui,"lan:roster",432,447)
	panel_button(ui,"lan:wave",282,594)
	panel_key(ui,KEY_Y)
	check(a.identity.actor.wave_left>0,"Y while connected")
	ui.game=host
	ui.visit_feedback=""
	await panel_view(ui,"host")
	check("lan:network" not in ui.choices,"cannot change adapters once someone joins")
	panel_button(ui,"lan:copy",501,248)
	panel_button(ui,"lan:roster",481,446,true)
	await panel_view(ui,"roster")
	panel_button(ui,"lan:edit:"+str(a.visitors._self_id),300,249,true)
	await panel_view(ui,"manage")
	panel_button(ui,"lan:role:2",289,245,true)
	panel_button(ui,"lan:dept:1",206,395,true)
	await panel_view(ui,"assign")
	panel_button(ui,"lan:save",483,608,true)
	await frames(32)
	check(a.visitors.role()=="Staff" and a.visitors.department()=="Public Affairs","role and department updated on guest")
	await panel_view(ui,"after")
	panel_button(ui,"lan:back",129,603,true)
	await panel_view(ui,"host2")
	panel_button(ui,"lan:leave",131,601,true)
	await frames(55)
	check(host.visitors.mode=="offline" and a.visitors.mode=="offline","end loopback visit")
	ui.game=a
	await panel_view(ui,"ended")
	panel_key(ui,KEY_ESCAPE)
	check(ui.page=="help","Esc returns to guide")
	print("Visitor panel | ",checks," checks | ",failures," failures")
	quit(1 if failures else 0)

func _trigger(h,k):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=true
	h._input(ev)

func _period(label,times):
	times.sort()
	var mean=times.reduce(func(a,b):return a+b,0.)/times.size()
	print(label," | microseconds mean ",snappedf(mean,.1)," p50 ",times[times.size()/2]," p95 ",times[floori(times.size()*.95)]," max ",times[-1])

func _presence_timing():
	root.disable_3d=true
	var start=Time.get_ticks_usec()
	var h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	await h.building_ready
	h.set_physics_process(false)
	copies.append(h)
	print("Assembled ",h.site.plan.rooms.size()," rooms in ",(Time.get_ticks_usec()-start)*.000001," s. ",h.route.trail.stock.size()," inlays.")
	check(h.identity and h.identity.actor,"real wardrobe bound")
	_trigger(h,KEY_N)
	check(h.ui.page=="visits","N opens visit")
	_trigger(h,KEY_N)
	check(h.ui.page=="","N closes visit")
	_trigger(h,KEY_ESCAPE)
	h.choose("lan:open")
	check(h.ui.page=="visits" and h.ui.visit_back,"guide opens visit")
	_trigger(h,KEY_ESCAPE)
	check(h.ui.page=="help","Esc visits to guide")
	_trigger(h,KEY_ESCAPE)
	_trigger(h,KEY_Y)
	check(h.ui.page=="" and h.identity.actor.wave_left>0,"in-house wave")
	start=Time.get_ticks_usec()
	for i in 10000:h.visitors.tick(1./60.)
	print("Average offline tick µs ",(Time.get_ticks_usec()-start)*.0001)
	h.player.position=Vector3(-26,0,0)
	if not h.visitors.host(PORT,LOCAL):
		check(false,"loopback bind")
		quit(1)
		return
	var trails=[]
	for i in range(1,Visitors.CAPACITY):
		var other=make_person(i)
		check(other.visitors.join(h.visitors.invitation),"join "+str(i))
		h.route.set_destination(["coursepacks","library","visiting","guard","keynote/seat_54_12","chapel","tea"][i-1])
		h.route.refresh(.26,h.player.position)
		var line=h.route.trail.polyline
		trails.append(line)
		check(line.size()>1,"actual route "+str(i))
		other.route.trail.render(line)
	h.route.set_destination("")
	await frames(70)
	check(h.visitors.count==Visitors.CAPACITY,"full session")
	for other in copies:check(other.route.trail.shared.size()==(7 if other==h else 6),"shared paths on full session")
	var active=[]
	for i in 180:
		for k in range(1,copies.size()):
			var visitor=copies[k]
			visitor.player.position=Vector3(-28.-2.*k-.014*i,0,sin(i*.032+k))
			visitor.player.velocity=Vector3(-.84,0,cos(i*.032+k)*1.92)
			visitor.visitors.tick(1./60.)
		start=Time.get_ticks_usec()
		h.visitors.tick(1./60.)
		active.append(Time.get_ticks_usec()-start)
		if i%10==0:await process_frame
	_period("Host tick, 7 moving visitors",active)
	var trail_cost=[]
	for i in 70:
		var index=i%7
		var id=copies[1+index].visitors._self_id
		start=Time.get_ticks_usec()
		h.route.share_path(id,trails[(index+1+floori(i/7.))%7])
		trail_cost.append(Time.get_ticks_usec()-start)
	_period("Change one guest route among 7",trail_cost)
	var parallel=[]
	for i in 21:
		var updates={}
		for j in 7:updates[copies[j+1].visitors._self_id]=trails[(i+j)%7]
		start=Time.get_ticks_usec()
		h.route.share_batch(updates)
		parallel.append(Time.get_ticks_usec()-start)
	_period("Change all seven guest routes at once",parallel)
	var pulse=[]
	for i in 120:
		start=Time.get_ticks_usec()
		h.route.trail._tick(1./60.)
		pulse.append(Time.get_ticks_usec()-start)
	_period("Animate 7 shared routes",pulse)
	h.visitors.leave()
	await frames(35)
	for participant in copies:check(participant.visitors.mode=="offline" and participant.route.trail.shared.is_empty(),"leave session")
	print("Whole house presence | ",checks," checks | ",failures," failures")
	quit(1 if failures else 0)

func run():
	if benchmark:
		await _presence_timing()
		return
	if panel:
		await panel_checks()
		return
	guarding()
	var host=make_person(0)
	var a=make_person(1)
	var b=make_person(2)
	check(host.visitors.mode=="offline" and host.visitors.count==1 and host.visitors._wire==null,"opt-in startup")
	host.desk.set_scene(2)
	host.desk.set_focus(2)
	host.desk.set_fader(0,.321)
	host.desk.set_gel(3)
	host.desk.set_velvet(1)
	host.desk.set_staging(3)
	host.desk.set_curtain(false)
	host.desk.set_main_curtain(false)
	host.desk.set_apron(true)
	host.site.clock_hour=18.25
	host.site.paused_clock=true
	host.route.trail.render(path(-49,-18))
	check(host.visitors.host(PORT,LOCAL),"loopback host")
	check(host.visitors.connected and host.visitors.address==LOCAL,"host endpoint")
	check(a.visitors.join(host.visitors.invitation),"first join")
	await frames(45)
	print("Connection ",host.visitors.status," ",host.visitors.count," / ",a.visitors.status," ",a.visitors.count)
	check(a.visitors.connected and a.visitors.count==2 and host.visitors.count==2,"two participants")
	if not a.visitors.connected:
		quit(1)
		return
	var aid=a.visitors._self_id
	var remote=host.visitors.people[aid]
	check(remote.actor!=null and remote.actor.selection==1,"fitted remote actor")
	check(a.visitors.people[1].actor!=null and a.visitors.people[1].actor.selection==0,"host actor on client")
	a.player.position=host.site.plan.goal("keynote")
	host.site.parts.keynote.visible=false
	await frames(13)
	check(not remote.actor.visible,"remote in culled room is hidden")
	host.site.parts.keynote.visible=true
	await frames(3)
	check(remote.actor.visible,"remote reappears with room")
	a.player.position=host.player.global_position
	await frames(13)
	check(not remote.actor.visible,"coincident bodies do not block view")
	check(a.route.trail.shared.has(1) and a.route.trail.polyline.is_empty(),"host guide reaches newcomer")
	check(a.site.paused_clock and absf(a.site.clock_hour-host.site.clock_hour)<.001,"host clock")
	check(a.desk.current_cue==2 and a.desk.current_focus==2 and is_equal_approx(a.desk.fader_value(0),.321),"technical desk levels")
	check(not a.desk.curtain_open and not a.desk.main_curtain_open and a.desk.gel_index==3 and a.desk.velvet_index==1,"curtains and gels")
	check(a.desk.staging_index==3 and a.desk.apron_forward,"stage set")
	a.player.position=Vector3(-31,0,.01)
	a.player.velocity=Vector3(4.,1.42,0)
	a.player.rotation.y=.92
	a.player.pitch=.53
	a.identity.choice=3
	a.visitors.wave()
	a.route.trail.render(path(-18,-49))
	await frames(30)
	check(remote.actor.selection==3 and remote.actor.global_position.distance_to(a.player.position)<.02,"moving and changing appearance")
	check(absf(remote.actor.rotation.y-.92)<.03 and absf(remote.actor.lean-.53)<.05 and remote.actor.spring>.9,"head and airborne pose")
	check(remote.actor.wave_left>0. and a.identity.actor.wave_left>0.,"remote and local gesture")
	check(host.route.trail.shared.has(aid) and host.route.trail.shared[aid].spans.is_empty() and host.route.trail.lit.size()==1,"opposite routes share the metal insert")
	check(b.visitors.join(host.visitors.invitation),"second join")
	await frames(53)
	var bid=b.visitors._self_id
	for h in copies:check(h.visitors.count==3 and h.visitors.connected,"late join roster")
	check(b.route.trail.shared.has(1) and b.route.trail.shared.has(aid),"late join receives existing paths")
	check(b.visitors.people[aid].actor.selection==3,"client-to-client appearance")
	b.player.seated=true
	b.player.resting=Vector3(-38.,0,-1.84)
	b.route.trail.render(path(-51,-22,-1))
	a.visitors.share=false
	await frames(35)
	check(a.visitors.people[bid].actor.sit>.94 and a.visitors.people[bid].actor.global_position.distance_to(b.player.resting)<.02,"chair origin and seated pose")
	check(not host.route.trail.shared.has(aid) and not b.route.trail.shared.has(aid) and a.route.trail.polyline.size()==2,"sharing off preserves local path")
	check(host.route.trail.shared.has(bid) and a.route.trail.shared.has(bid),"separate path on both copies")
	a.visitors.share=true
	host.desk.set_scene(3)
	host.site.clock_hour=11.75
	await frames(25)
	check(host.route.trail.shared.has(aid) and b.route.trail.shared.has(aid),"sharing back on")
	check(b.desk.current_cue==3 and absf(a.site.clock_hour-11.75)<.001,"live stage and clock update")
	if picture!="" or capacity:
		for idx in range(3,Visitors.CAPACITY if capacity else 5):
			var other=make_person(idx)
			check(other.visitors.join(host.visitors.invitation),"portrait join "+str(idx))
		await frames(40)
		for h in copies:
			check(h.visitors.count==copies.size(),"full roster")
			var actors=0
			for person in h.visitors.people.values():
				if is_instance_valid(person.actor):actors+=1
			check(actors==copies.size()-1,"copy %d has %d remote bodies, expected %d"%[copies.find(h),actors,copies.size()-1])
		if picture!="":await photograph()
	a.visitors.leave()
	await frames(25)
	check(not host.visitors.people.has(aid) and not b.visitors.people.has(aid),"client departure removes actors")
	check(not host.route.trail.shared.has(aid) and not b.route.trail.shared.has(aid),"client departure extinguishes only its path")
	check(a.route.trail.shared.is_empty() and not a.route.trail.polyline.is_empty() and a.visitors.count==1,"departing visitor keeps own directions")
	check(a.desk.current_cue==0 and absf(a.site.clock_hour-8.25)<.001 and not a.site.paused_clock,"restore prior local controls")
	host.visitors.leave()
	await frames(25)
	for h in copies:
		check(h.visitors.mode=="offline" and h.visitors.count==1 and h.visitors._wire==null,"offline after end")
		check(h.route.trail.shared.is_empty() and h.visitors.get_child_count()==0,"no ghost actor or path")
	print("Pinned TLS visitors | ",copies.size()," copies | ",checks," checks | ",failures," failures")
	quit(1 if failures else 0)
