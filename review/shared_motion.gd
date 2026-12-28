extends SceneTree
## Full isolated physics worlds using the real localhost visit link.
## godot --headless --fixed-fps 60 --script review/shared_motion.gd
const P=preload("res://plan.gd")
var host
var guest
var id=0
var checks=0
var failures=0

func _initialize():
	root.set_meta("review",true)
	root.disable_3d=true
	call_deferred("run")

func spawn():
	var view=SubViewport.new()
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.size=Vector2i(1280,720)
	root.add_child(view)
	var h=load("res://house.tscn").instantiate()
	view.add_child(h)
	await h.building_ready
	h.audio.muted=true
	return h

func step(n:int):
	for j in n:await physics_frame

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAILED ",label,"   host ",host.player.position," guest ",guest.player.position,"   ",guest.ui.hint)
	else:print("OK ",label)

func move(h,point,yaw=0.):
	var p=h.player
	if p.seated:p.stand()
	p.position=point+Vector3.UP*.04
	p.velocity=Vector3.ZERO
	p.rotation.y=yaw
	h.cooldown=0.
	h.ui.open("")

func allow(role):
	check(host.visitors.assign(id,role,"General"),"assign "+role)
	await step(12)
	check(guest.visitors.role()==role,"receive "+role)

func connect_visit():
	check(guest.visitors.join(host.visitors.invitation),"dial")
	for j in 180:
		if guest.visitors.connected and guest.motion._frame:break
		await physics_frame
	id=guest.visitors._self_id
	check(guest.visitors.connected and guest.motion._frame and host.visitors.count==2 and not guest.watch,"authenticated visitor and world snapshot")
	if not guest.visitors.connected:print("Status ",guest.visitors.status," / ",host.visitors.status)
	await step(14)

func door_named(area,mode):
	for d in host.site.doors:
		if d.area==area and d.mode==mode:return d
	return null

func interlock():
	move(guest,Vector3(0,0,20.))
	await step(72)
	check(host.site.first.amount>.99 and guest.site.first.amount>.99,"guest opens front gate with host elsewhere")
	move(guest,Vector3(0,0,14.))
	await step(102)
	check(host.site.check_phase=="scan" and guest.site.check_phase=="scan" and guest.site.first.amount<.01 and guest.site.last.amount<.01,"synchronized security scan")
	await step(194)
	check(guest.site.last.amount>.99 and host.site.last.amount>.99 and guest.site.first.amount<.01,"entry clear for guest")
	move(guest,Vector3(0,0,4.))
	await step(83)
	check(host.site.check_phase=="idle" and guest.site.check_phase=="idle","interlock resets after entry")

func mixed_scan():
	# Someone ahead of a party lingers near the outside entrance. The
	# visitor already at the centre of the scanner must be able to finish.
	move(host,Vector3(.64,0,20.))
	move(guest,Vector3(-.64,0,20.8))
	await step(68)
	move(guest,Vector3(-.64,0,14.))
	await step(298)
	check(host.site.check_phase=="open" and guest.site.last.amount>.99,"waiting visitor does not stall another scan")
	move(guest,Vector3(0,0,4.35))
	await step(72)
	check(host.site.check_phase=="enter","scan cycles for the waiting person")
	move(host,Vector3(0,0,25.))
	await step(85)

func doors():
	var d=door_named("relations","lock")
	var index=host.site.doors.find(d)
	var other=guest.site.doors[index]
	move(guest,d.to_global(Vector3(0,0,1.44)))
	await step(16)
	guest.motion.interact("door",other)
	await step(60)
	check(d.locked and other.locked and not d.target,"deny visitor at Public Affairs")
	move(host,d.to_global(Vector3(.4,0,1.3)))
	await step(14)
	host.motion.interact("door",d)
	await step(65)
	var crossing=PhysicsRayQueryParameters3D.create(other.to_global(Vector3(0.,1.2,.2)),other.to_global(Vector3(0.,1.2,-.2)))
	var hit=guest.player.get_world_3d().direct_space_state.intersect_ray(crossing)
	check(other.amount>.99 and hit.get("collider")!=null and hit.get("collider")==guest.motion._barriers.get(other),"unapproved visitor sees the door open without inheriting clearance")
	move(host,Vector3(0,0,27.))
	await step(65)
	await allow("Staff")
	guest.motion.interact("door",other)
	await step(60)
	check(d.amount>.99 and other.amount>.99 and not d.locked and guest.player.get_world_3d().direct_space_state.intersect_ray(crossing).is_empty(),"Staff card opens Public Affairs for both visitors")
	guest.motion.lock(other)
	await step(60)
	check(d.amount<.01 and other.amount<.01 and d.locked and other.locked,"Staff card locks both copies")
	var office=door_named("office","lock")
	move(guest,office.to_global(Vector3(0,0,1.4)))
	await step(20)
	guest.motion._send("door",host.site.doors.find(office))
	await step(67)
	check(office.locked and office.amount<.01,"Staff cannot enter WEARD")
	guest.motion._send("door",index)
	await step(10)
	check(d.locked and d.amount<.01,"ignore door command sent across floors")

func controls():
	await allow("Watch")
	var hall=door_named("foundation","lock")
	move(guest,hall.to_global(Vector3(0.,0.,1.34)))
	await step(18)
	guest.motion._send("door",host.site.doors.find(hall))
	await step(60)
	check(hall.locked and not hall.target,"Watch alone does not confer ceremonial access")
	await allow("Director")
	guest.motion._send("door",host.site.doors.find(hall))
	await step(65)
	check(hall.amount>.99,"director opens ceremonial threshold")
	var room=guest.site.parts.operations
	move(guest,room.to_global(room.get_meta("ops_point")))
	await step(14)
	var door=door_named("relations","lock")
	guest.choose("doors/2/release")
	await step(10)
	check(not door.locked and not door.target,"operator at desk releases Gallery circuit")
	guest.choose("doors/2/secure")
	await step(10)
	check(door.locked,"operator secures Gallery circuit")
	var pumps=guest.facilities.pumps
	var tap=pumps.taps[pumps.SECRET].base.global_position
	move(guest,Vector3(tap.x,6.52,tap.z+.91))
	await step(10)
	guest.motion._send("lantern")
	await step(112)
	check(host.facilities.pumps.cabinets[0].amount>.99 and pumps.cabinets[0].amount>.99,"cabinet opens on both sides")
	guest.choose("doors/2/release")
	await step(10)
	check(door.locked,"operations circuits reject off-site action")
	await allow("Staff")

func filing_room():
	var rack=host.motion.archive
	var copy=guest.motion.archive
	var room=host.site.parts.files
	var counter=room.to_global(room.get_meta("catalogue"))
	move(guest,counter)
	await step(16)
	guest.services.request(5)
	await step(15)
	check(not rack.moving() and not copy.moving(),"filing equipment needs a Watch card")
	await allow("Watch")
	move(host,counter)
	move(guest,rack.to_global(Vector3(-2.72,0,2.467)))
	await step(20)
	host.services.request(5)
	await step(32)
	check(rack.banks[0].paused and copy.banks[0].paused,"host and guest see a blocked archive aisle")
	move(guest,counter)
	await step(170)
	check(not rack.moving() and rack.banks[0].gap==5 and copy.banks[0].gap==5,"both copies roll to A06 once clear")
	guest.services.request(10)
	await step(170)
	check(rack.banks[1].gap==3 and copy.banks[1].gap==3 and rack.banks[0].gap==7 and copy.banks[0].gap==7,"guest can fetch B04 and park bank A")
	move(guest,rack.to_global(Vector3(-.78,0,4.97)))
	await step(20)
	guest.motion.interact("archive",copy)
	await step(166)
	check(rack.banks[0].gap==0 and copy.banks[0].gap==0 and not rack.has_meta("ticket"),"hand wheel synchronised after a terminal order")
	await allow("Staff")

func lifts():
	var a=host.site.lifts[1]
	var b=guest.site.lifts[1]
	move(host,a.cabin.to_global(Vector3(-.75,0,1.922)))
	move(guest,b.cabin.to_global(Vector3(.75,0,1.922)))
	await step(20)
	guest.ui.menu_lift=b
	guest.choose("elev3")
	await step(10)
	check(a.phase=="idle","Staff cannot request a Watch landing")
	host.ui.menu_lift=a
	host.choose("elev0")
	await step(16)
	check(a.phase=="idle","no restricted mixed-card departures")
	guest.ui.menu_lift=b
	guest.choose("elev2")
	await step(115)
	check(a.phase=="ride" and b.phase=="ride" and a.passenger and b.passenger,"guest starts shared lift")
	var error=0.
	for j in 230:
		if a.phase=="ride" and b.phase=="ride":
			error=maxf(error,absf(a.cabin.position.y-b.cabin.position.y))
		await physics_frame
	check(error<.65,"lift positions track   "+str(error))
	check(a.phase=="idle" and b.phase=="idle" and a.level==2 and b.level==2 and b.inside(guest.player.position) and a.inside(host.player.position),"both arrive at Gallery")
	# Simulate a guest that missed an entire trip while a game window was
	# busy. All movement updates arrive together when their window resumes.
	guest.set_physics_process(false)
	host.ui.menu_lift=a
	host.choose("elev1")
	await step(364)
	guest.set_physics_process(true)
	await step(42)
	check(a.level==1 and b.level==1 and b.inside(guest.player.position),"a paused visitor resumes inside the arriving cabin")
	move(guest,b.to_global(Vector3(0,0,-1.5)))
	move(host,a.to_global(Vector3(0,0,-1.5)))
	await step(10)
	var destination=P.LEVELS[2]
	move(guest,b.to_global(Vector3(0,destination,-1.5)))
	await step(17)
	guest.motion.interact("call",b)
	await step(365)
	move(guest,b.to_global(Vector3(0,P.LEVELS[1],-1.5)))
	await step(16)
	guest.motion.interact("call",b)
	await step(398)
	check(a.phase=="idle" and a.level==1 and b.level==1,"remote call and return")
	move(host,a.cabin.to_global(Vector3(-.72,0,1.77)))
	await step(13)
	host.ui.menu_lift=a
	host.choose("elev2")
	await step(9)
	move(guest,b.cabin.to_global(Vector3(0,0,.22)))
	await step(65)
	check(a.phase=="idle" and b.phase=="idle" and a.gates[1].amount>.99,"guest at closing doorway reopens lift")
	move(guest,b.cabin.to_global(Vector3(.72,0,1.77)))
	await step(16)
	await allow("Watch")
	host.ui.menu_lift=a
	host.choose("elev3")
	await step(102)
	await allow("Member")
	await step(90)
	check(not b.passenger and guest.where=="reception","revoking clearance in motion returns guest to reception")
	await step(210)
	move(host,Vector3(0,0,25.1))

func chairs():
	var room=host.site.parts.keynote
	var point=room.to_global(room.seats[440][0])
	var slot=host.motion._seat_index(point)
	move(host,point+Vector3.RIGHT*.52)
	move(guest,point+Vector3.LEFT*.52)
	await step(16)
	guest.motion.interact("seat",guest.motion._seat_at(slot))
	await step(12)
	check(guest.player.seated and host.motion._owners.get(slot)==id,"guest takes assigned seat")
	host.motion.interact("seat",host.motion._seat_at(slot))
	check(not host.player.seated,"duplicate seat claim refused")
	guest.player.stand()
	await step(12)
	host.motion.interact("seat",host.motion._seat_at(slot))
	check(host.player.seated,"stand releases seat")
	host.player.stand()
	await step(10)

func train():
	await allow("Watch")
	var a=host.site.train
	var b=guest.site.train
	move(host,a.car.to_global(Vector3(-1.8,0,.0)))
	move(guest,b.car.to_global(Vector3(2.36,0,.0)),-PI*.5)
	await step(22)
	guest.interact()
	await step(43)
	check(b.driver and not a.driver and host.motion._driver==id,"driver granted to guest only")
	check(host.motion.other_driver()==host.visitors.display_name(id) and guest.motion.other_driver()=="","passengers can identify the current driver")
	host.choose("ride:0")
	await step(10)
	check(host.motion._driver==id and a.station==1 and a.phase=="idle","other passenger cannot override driver")
	guest.motion.toggle_dock()
	await step(12)
	check(b.passing and a.passing and a.target==4 and b.target==4,"express control")
	for i in 5:b.nudge(1)
	await step(146)
	check(a.phase=="run" and b.phase=="run" and b.driver and not a.driver and b.speed>1. and a.aboard and b.aboard,"throttle moves both copies with two passengers")
	var error=.0
	var cabin_error=.0
	for j in 415:
		if a.station==2:break
		error=maxf(error,absf(a.car.position.x-b.car.position.x))
		cabin_error=maxf(cabin_error,absf(a.car.to_local(host.visitors.people[id].actor.global_position).x-2.331))
		await physics_frame
	check(error<1.6 and cabin_error<.23,"car and fellow passenger track relative to frame  "+str(error)+"  "+str(cabin_error))
	check(a.station==2 and a.speed>14 and b.driver and a.gate.amount<.001,"pass East without docking")
	guest.motion.toggle_dock()
	await step(17)
	check(a.target==3 and b.target==3 and not a.passing,"resume station stops")
	for j in 800:
		if b.phase=="idle":break
		await physics_frame
	check(a.station==3 and b.station==3 and b.phase=="idle" and not b.driver and a.inside(host.player.position) and b.inside(guest.player.position),"both alight at Gardens")
	var carriage_seat=a.car.seats[0]
	var chair_position=a.car.to_global(carriage_seat[0])
	move(host,chair_position-Vector3.BACK*.72)
	await step(14)
	host.motion.interact("seat",[chair_position,carriage_seat[1]])
	guest.choose("ride:1")
	await step(180)
	check(host.player.seated and a.inside(host.player.resting) and a.inside(host.player.position),"both seated view and standing origin travel with carriage")
	host.player.stand()
	check(a.phase=="run" and b.phase=="run" and a.target==1 and b.target==1,"automatic passenger destination to Assembly")
	guest.visitors.leave()
	await step(16)
	check(host.visitors.count==1 and guest.visitors.mode=="offline" and b.phase=="idle" and b.station==1 and b.near(guest.player.position)>=0 and not b.driver,"restore local train and safe platform on leave")
	await connect_visit()
	check(guest.site.train.phase=="run" and guest.site.train.target==1 and not guest.site.train.aboard,"late join sees moving train")
	for j in 1080:
		if a.phase=="idle" and b.phase=="idle":break
		await physics_frame
	check(a.station==1 and b.station==1 and absf(a.car.position.x-b.car.position.x)<.01,"rejoined service reaches terminal")

func uncoupled():
	var a=host.site.train
	var b=guest.site.train
	move(host,Vector3(0.,0.,25.1))
	await allow("Watch")
	move(guest,b.car.to_global(Vector3(2.36,0,0)),-PI*.5)
	await step(15)
	guest.interact()
	await step(42)
	for i in 5:b.nudge(1)
	await step(134)
	check(a.phase=="run" and b.phase=="run" and b.driver and a.speed>3. and not a.aboard and host.player.position.z>22.,"guest drives from afar while host stays put")
	guest.choose("recover")
	await step(25)
	check(not b.driver and host.motion._driver==0 and b.phase=="run" and a.phase=="run","recovery gives controls to automatic")
	await allow("Visitor")
	await step(45)
	check(not b.aboard and guest.where=="reception","revoked card cancels carriage carry")
	for j in 480:
		if b.phase=="idle":break
		await physics_frame
	await allow("Watch")
	move(guest,b.car.to_global(Vector3(-2.36,0,.0)),PI*.5)
	await step(18)
	guest.interact()
	await step(42)
	for i in 5:b.nudge(1)
	await step(131)
	check(a.phase=="run" and b.driver and a.direction==-1,"opposite desk takes control")
	guest.visitors.leave()
	await step(34)
	check(host.motion._driver==0 and a.phase=="run" and not a.driver,"disconnection releases driver and keeps trip")
	for j in 616:
		if a.phase=="idle":break
		await physics_frame
	check(a.phase=="idle" and a.station==1 and a.gate.amount>.99,"service completes with no owner")
	await connect_visit()

func safety():
	var t=guest.site.train
	var a=host.site.train
	var initial=host.site.doors[0].target
	# Untrusted action data must never dispatch beyond known controls.
	for value in [[],{},"-1",false,null,10000000000,-99,NAN,INF,1.3]:
		host.motion.receive(id,{"op":"door","i":value,"v":0})
		host.motion.receive(id,{"op":"level","i":2,"v":value})
	check(host.site.doors[0].target==initial and host.site.lifts[2].phase=="idle","invalid input does not change the house")
	guest.visitors.leave()
	await step(18)
	move(guest,t.car.to_global(Vector3(.558,0,0)))
	await step(18)
	guest.choose("ride:2")
	await step(102)
	check(t.aboard,"local train in motion before joining")
	await connect_visit()
	check(not guest.watch and guest.where=="reception" and not t.aboard,"joining from a private transit area restores a public position")
	check(a.station==t.station and t.phase=="idle","local trip cannot replace host timetable")
	guest.visitors.leave()
	await step(18)
	var car=guest.site.lifts[2]
	move(guest,car.cabin.to_global(Vector3(0.,0.,1.55)))
	await step(18)
	guest.ui.menu_lift=car
	guest.choose("elev3")
	await step(109)
	check(car.passenger,"local restricted lift in motion before joining")
	await connect_visit()
	check(not car.passenger and guest.where=="reception" and guest.player.position.z<6.,"private cabin cannot pull a joined visitor into the shaft")
	move(guest,Vector3(0.,0.,20.))
	await step(68)
	move(guest,Vector3(0.,0.,14.))
	await step(290)
	check(host.site.last.amount>.99,"guest holds interlock open")
	guest.visitors.leave()
	await step(100)
	check(host.site.check_phase=="idle" and host.site.last.amount<.01,"empty scanner secures after a disconnect")

func simultaneous_guests():
	var friend=await spawn()
	await connect_visit()
	check(friend.visitors.join(host.visitors.invitation),"second guest connects")
	for i in 150:
		if friend.visitors.connected and friend.motion._frame:break
		await physics_frame
	await step(20)
	check(host.visitors.count==3 and guest.visitors.count==3 and friend.visitors.count==3,"host plus two guests")
	if not friend.visitors.connected:return
	var hall=host.site.parts.keynote
	var point=hall.to_global(hall.seats[800][0])
	var slot=host.motion._seat_index(point)
	move(guest,point+Vector3.RIGHT*.47)
	move(friend,point+Vector3.LEFT*.47)
	await step(18)
	for h in [guest,friend]:
		h.motion.interact("seat",h.motion._seat_at(slot))
	await step(20)
	check(guest.player.seated!=friend.player.seated and host.motion._owners.has(slot),"simultaneous requests grant one seat")
	var visitor=guest if guest.player.seated else friend
	var other=friend if visitor==guest else guest
	visitor.visitors.leave()
	await step(16)
	other.motion.interact("seat",other.motion._seat_at(slot))
	await step(16)
	check(other.player.seated and host.motion._owners.get(slot)==other.visitors._self_id,"disconnect frees the seat for another guest")
	other.player.stand()
	check(visitor.visitors.join(host.visitors.invitation),"return to same visit")
	await step(60)
	for h in [guest,friend]:
		host.visitors.assign(h.visitors._self_id,"Watch","Watch")
	await step(20)
	move(guest,guest.site.train.car.to_global(Vector3(2.3,0,.12)),-PI*.5)
	move(friend,friend.site.train.car.to_global(Vector3(-2.3,0,.12)),PI*.5)
	await step(16)
	guest.interact()
	friend.interact()
	await step(50)
	check(guest.site.train.driver!=friend.site.train.driver,"opposite cabs share one exclusive control grant")
	var driver=guest if guest.site.train.driver else friend
	var passenger=friend if driver==guest else guest
	for i in 5:driver.site.train.nudge(1)
	await step(165)
	var pilot=passenger.visitors.people[driver.visitors._self_id]
	var x=passenger.site.train.car.to_local(pilot.actor.global_position).x
	check(passenger.site.train.aboard and absf(absf(x)-2.331)<.17,"passenger sees guest driver through host relay")
	host.visitors.leave()
	await step(32)
	for h in [guest,friend]:
		check(h.visitors.mode=="offline" and not h.site.train.driver and not h.site.train.aboard and h.site.train.near(h.player.position)>=0,"stopping host restores passenger at platform")

func run():
	host=await spawn()
	guest=await spawn()
	await step(10)
	check(host.visitors.host(52683,"127.0.0.1"),"host loopback")
	await connect_visit()
	if guest.visitors.connected:
		await interlock()
		await mixed_scan()
		await doors()
		await controls()
		await filing_room()
		await lifts()
		await chairs()
		await train()
		await uncoupled()
		await safety()
		await simultaneous_guests()
	host.visitors.leave()
	await step(10)
	print("Shared transit   ",checks," checks   ",failures," failures")
	quit(1 if failures else 0)
