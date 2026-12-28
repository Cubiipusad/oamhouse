extends RefCounted
## The host runs the original lift, rail and door controllers. Guests send
## intents (button, card, seat number or power notch), never a car position.
## Cabins carry local players in their own coordinate frame on every copy.
const P=preload("res://plan.gd")
const STAFF_AREAS=["class1","class2","relations","training","meeting1","meeting2","office1","office2","visiting"]
const LIFT=["idle","close","ride","open"]
const RAIL=["idle","close","run","open"]
const SCAN=["idle","enter","seal","scan","open","reset"]
const TRAIN=4
const SERVER=1
const CHANNEL="motion"
const ACTIONS=["close","secure","release"]

var game
var site
var net
var archive
var _seats=[]
var _seat_ids={}
var _owners={}
var _mine=-1
var _driver=0
var _driver_timeout=0.
var _releasing=false
var _demand_sent=99
var _renew=0.
var _riders={}
var _carry_pending={}
var _smooth={}
var _rider_due=0.
var _doors={}
var _barriers={}
var _scan_owner=0
var _nearby={}
var _frame={}
var _baseline={}
var _age=0.
var _number=0
var _last_sent={}
var _due=0.
var _ready=false

func bind(h):
	game=h
	site=h.site
	net=h.visitors
	archive=site.parts.files.get_meta("archive")
	archive.visit=self

func allowed(door,id:int=SERVER) -> bool:
	if not net or net.mode=="offline" or id<=SERVER:return game.watch and (door.rank==0 or game.ceremonial)
	var role=net.role(id)
	return role=="Director" or (door.rank==0 and (role=="Watch" or (role=="Staff" and door.area in STAFF_AREAS)))

func _watch(id:int)->bool:
	return game.watch if id==SERVER else net.role(id) in ["Watch","Director"]

func _client()->bool:
	return net.mode=="client" and not _frame.is_empty()

func _position(id):
	if id==SERVER:return game.player.position
	if id in _riders:
		var aboard=_riders[id]
		return _cabin(aboard[0]).to_global(aboard[1])
	if not net.people.has(id):return Vector3.INF
	var pose=net.people[id].last
	if pose.is_empty():return Vector3.INF
	return Vector3(pose[0],pose[1],pose[2])

func _indices():
	if _ready:return
	# The order of the room and seat tables is the same in headless and
	# interactive assembly. Train seats are resolved against the moving car.
	for batch in game.benches.values():
		for item in batch:
			_seat_ids[item[0]]=_seats.size()
			_seats.append(item)
	_ready=true

func _seat_at(i):
	if i<0:return []
	if i<_seats.size():return _seats[i]
	var car=site.train.car
	var row=i-_seats.size()
	if row>=car.seats.size():return []
	var item=car.seats[row]
	return [car.to_global(item[0]),item[1]]

func _seat_index(at:Vector3):
	_indices()
	if _seat_ids.has(at):return _seat_ids[at]
	var car=site.train.car
	for i in car.seats.size():
		if car.to_global(car.seats[i][0]).distance_squared_to(at)<.025:return _seats.size()+i
	# Already seated when hosting. The eye pivot is 10.3 cm forward.
	for key in _seat_ids:
		if key.distance_squared_to(at)<.025:return _seat_ids[key]
	return -1

func joined(id:int):
	if net.mode!="host":return
	_indices()
	if game.player.seated and _mine<0:
		_mine=_seat_index(game.player.resting)
		if _mine>=0:_owners[_mine]=SERVER
	if site.train.driver:_driver=SERVER
	if site.train.aboard:_board(TRAIN,SERVER)
	for lift in site.lifts:
		if lift.passenger and lift.phase=="ride":_board(lift.idx,SERVER)
	var packet=_state()
	packet["doors"]=_door_rows(true)
	packet["n"]=_number
	net.send_event(id,CHANNEL,packet)

func _clear_seat(id):
	for i in _owners.keys():
		if _owners[i]==id:_owners.erase(i)

func departed(id:int):
	_clear_seat(id)
	_riders.erase(id)
	_smooth.erase(id)
	if _driver==id and net.mode=="host":_release_driver()
	if _scan_owner==id:_scan_owner=0

func _clear_cabins():
	var p=game.player
	var t=site.train
	if p.seated:p.stand()
	if t.driver:t.leave_controls()
	# Never leave someone suspended in a shaft or a tunnel when restoring
	# their private visit. Put them on the nearest real landing.
	if t.inside(p.position):
		var closest=P.STOPS[0]
		for x in P.STOPS:
			if absf(x-t.car.position.x)<absf(closest-t.car.position.x):closest=x
		p.position=Vector3(closest,P.LEVELS[0]+.044,9.05) if game.watch else Vector3(0,.044,5.41)
		p.velocity=Vector3.ZERO
	for lift in site.lifts:
		if lift.inside(p.position):
			p.position=lift.to_global(Vector3(0.,P.LEVELS[lift.live_level]+.044,-1.52))
			p.velocity=Vector3.ZERO
	game.cooldown=0.

func reset():
	if is_instance_valid(site) and is_instance_valid(game.player):
		if not _baseline.is_empty():
			_clear_cabins()
			_install_frame(_baseline,true)
		elif _driver>SERVER:_release_driver()
		var point=game.player.position
		if absf(point.x)>3.22 or absf(point.y)>3.35 or absf(point.z-13.85)>8.36:
			site.check_phase="idle"
			site.check_time=0.
			site.first.target=false
			site.last.target=false
	for barrier in _barriers.values():
		if is_instance_valid(barrier):barrier.queue_free()
	_barriers.clear()
	_frame={}
	_baseline={}
	_last_sent={}
	_doors.clear()
	_owners.clear()
	_riders.clear()
	_carry_pending.clear()
	_smooth.clear()
	_nearby.clear()
	_releasing=false
	_mine=-1
	_scan_owner=0
	_driver=0
	_driver_timeout=0.
	_demand_sent=99
	_due=0.
	_number=0

func _note(id:int,text:String,ok:bool=true,close:bool=false):
	if id!=net._self_id:
		net.send_event(id,CHANNEL,{"op":"note","text":text,"ok":ok,"close":close})
		return
	if close and game.ui.page in ["rail","lift","catalogue"]:game.ui.open("")
	if not text.is_empty():game.ui.alert(text,1.79)
	game.audio.play("click" if ok else "deny",1.,-7.)
	game.cooldown=0.

func _send(op:String,i:int=0,v:int=0):
	var data={"op":op,"i":i,"v":v}
	if net.mode=="host":receive(SERVER,data)
	else:net.send_event(SERVER,CHANNEL,data)
	return true

func choose(action):
	if not net or not net.connected:return false
	if action.begins_with("elev") and game.ui.menu_lift:
		return _send("level",game.ui.menu_lift.idx,int(action.right(1)))
	if action.begins_with("ride:"):return _send("ride",int(action.get_slice(":",1)))
	if action.begins_with("doors/"):
		return _send("circuit",int(action.get_slice("/",1)),ACTIONS.find(action.get_slice("/",2)))
	return false

func interact(context,subject):
	if not net.connected:return false
	match context:
		"seat":return _send("seat",_seat_index(subject[0]))
		"archive":return _send("wheel")
		"call":return _send("lift",subject.idx)
		"door":return _send("door",site.doors.find(subject))
		"train":return _send("train",subject)
		"drive":return _send("drive",site.train.controls_at(game.player.position))
		"facility":
			var tools=game.facilities
			if tools.control=="return":
				return _send("return",tools.station)
			if tools.control=="pump" and tools.pumps.selected==tools.pumps.SECRET and game.watch and net.mode=="client":
				# Keep the physical pull animation at the bar. The host alone
				# checks who may release the cabinets, and times their return.
				var tap=tools.pumps.taps[tools.pumps.SECRET]
				if tap.amount==0. and tap.unlatch==0.:_send("lantern")
	return false

func lock(door):
	return net.connected and _send("lock",site.doors.find(door))

func other_driver()->String:
	if not net.connected or _driver==0 or _driver==net._self_id:return ""
	return net.display_name(_driver)

func leave_controls():
	if not net.connected:return site.train.leave_controls()
	if net.mode=="host":
		_driver=0
		return site.train.leave_controls()
	_releasing=true
	_send("release")
	return site.train.leave_controls()

func toggle_dock():
	if not net.connected or net.mode=="host":return site.train.toggle_dock()
	_send("dock")
	return "Checking stopping distance"

# All control requests are interpreted against the last accepted position,
# role and physical object list on the host. No remote object paths or calls.
static func _whole(n,lo:int,hi:int)->bool:
	return (typeof(n)==TYPE_INT or typeof(n)==TYPE_FLOAT) and is_finite(n) and n>=lo and n<=hi and n==int(n)

func receive(id:int,data:Dictionary):
	if not net.connected or not data.get("op") is String:return
	var op=data.op
	if net.mode=="client":
		if id!=SERVER:return
		if op=="state" and _valid_state(data):_install_frame(data)
		elif op=="panel" and _valid_doors(data.get("doors")):_install_doors(data.doors,false)
		elif op=="chair" and _whole(data.get("i"),0,50000):_sit(int(data.i))
		elif op=="note" and data.get("text") is String and data.text.length()<=180 and data.get("ok") is bool and data.get("close") is bool:
			_note(net._self_id,data.text,data.ok,data.close)
		return
	if net.mode!="host" or (id!=SERVER and not net.people.has(id)):return
	if op=="rider":
		_rider_input(id,data.get("q"))
		return
	if not _whole(data.get("i"),-1,50000) or not _whole(data.get("v"),-1,32):return
	var i=int(data.i)
	var v=int(data.v)
	var p:Vector3=_position(id)
	if op=="stand":
		_clear_seat(id)
		return
	if not p.is_finite():return
	match op:
		"seat":_claim(id,p,i)
		"bank","wheel":
			if not _watch(id):
				_note(id,"Watch card required",false)
				return
			var local=archive.to_local(p)
			if op=="wheel":
				var rolled=archive.use(local)
				_note(id,"Archive   /   Moving shelves" if rolled else "Stand clear and wait for the shelves",rolled)
			elif i>=0 and i<14:
				var counter=site.parts.files.get_meta("catalogue")
				if local.distance_to(counter)>1.94 and not game.information.in_reach("files/desk/01",p,.365):return
				if archive.retrieve(i/7,i%7,local):
					_note(id,"Opening aisle   ·   "+game.services.archive_code(i),true,true)
				else:_note(id,"Please wait for the shelves to stop",false)
		"door","lock":
			if i<0 or i>=site.doors.size():return
			var d=site.doors[i]
			if not d.manual or d.distance(p)>2.78:return
			var can=allowed(d,id)
			if (op=="lock" or d.access or d.locked) and not can:
				_note(id,"Ceremonial clearance required" if d.rank>0 else "Watch card required",false)
			elif op=="door" or d.mode=="lock":_note(id,d.toggle(can,op=="lock"))
		"return","lantern":_cabinet(id,p,op,i)
		"circuit":_circuit(id,p,i,v)
		"lift","level":_lift_call(id,p,i,v,op=="level")
		"train","ride","drive","release","dock","power":_rail_call(id,p,op,i)

func _claim(id,p,i):
	if _driver==id or _owners.values().has(id):return
	_indices()
	var entry=_seat_at(i)
	if not entry or p.distance_to(entry[0])>2.35:
		_note(id,"Move closer to the seat",false)
		return
	var area=site.plan.location(entry[0])
	if area in ["foundation","reserve","regalia"] and not (game.ceremonial if id==SERVER else net.role(id)=="Director"):
		_note(id,"Ceremonial clearance required",false)
		return
	if P.private(area) and not _watch(id) and not (net.role(id)=="Staff" and area in STAFF_AREAS):
		_note(id,"Room access required",false)
		return
	if i in _owners:
		_note(id,net.display_name(_owners[i])+" is using this seat",false)
		return
	_owners[i]=id
	if id==SERVER:_sit(i)
	else:net.send_event(id,CHANNEL,{"op":"chair","i":i})

func _sit(i):
	_indices()
	var entry=_seat_at(i)
	if entry and game.player.position.distance_to(entry[0])<=2.4 and not game.player.seated:
		_mine=i
		game.take_seat(entry)
	elif not game.player.seated:_send("stand")

func _cabinet(id,p,op,i):
	var pumps=game.facilities.pumps
	if op=="return":
		if i<0 or i>=pumps.cabinets.size():return
		var door=pumps.cabinets[i]
		if door.distance(p)<2.1:door.release(true)
	elif _watch(id) and p.distance_to(pumps.taps[pumps.SECRET].base.global_position)<2.9:
		for door in pumps.cabinets:door.release(false)

func _circuit(id,p,i,v):
	if i<0 or i>=4 or v<0 or v>=ACTIONS.size() or not _watch(id):return
	var room=site.parts.operations
	var q=room.to_local(p)-room.get_meta("ops_point")
	var close=false
	for k in [-1,0,1]:
		if q.distance_to(Vector3(4.747*k,0,-.889*absf(k)))<2.05:close=true
	if not close:return
	_note(id,game.facilities.security.apply_circuit(i,ACTIONS[v]))

# Commands that move people test clearance for everyone already aboard.
# A closing car reopens when any rider crosses the beam or boards late
# without the card required for that particular stop.
func _blocked(lift,level):
	for id in [SERVER]+net.people.keys():
		var p:Vector3=_position(id)
		if not p.is_finite():continue
		var q=lift.cabin.to_local(p)
		if absf(q.x)<1.56 and absf(q.z)<.78 and absf(q.y)<2.:return "Step clear of the lift doors"
		if level in [0,3] and lift.inside(p) and not _watch(id):return "Everyone aboard needs Watch access"
	return ""

func _lift_call(id,p,i,v,ride):
	if i<0 or i>=site.lifts.size():return
	var lift=site.lifts[i]
	if ride:
		if not lift.inside(p) or v<0 or v>=P.LEVELS.size():return
		if lift.cabin.to_local(p).z<.78:
			_note(id,"Step clear of the doors",false)
			return
	else:
		if not lift.near(p):return
		v=P.near_level(p.y)
	if v in [0,3] and not _watch(id):
		_note(id,"A Watch card is required",false)
		return
	if lift.phase!="idle":
		_note(id,"Lift in motion",false)
		return
	var reason=_blocked(lift,v)
	if not reason.is_empty():
		_note(id,reason,false)
		return
	if not lift.request(v,false):
		_note(id,"Already at "+P.NAMES[v],true,ride)
	else:
		_note(id,"Lift "+lift.code+("    ·    "+P.NAMES[v] if ride else " called"),true,ride)
		_due=0.

func tick_lift(lift,dt):
	if net.mode=="client" and lift.passenger and not lift.inside(game.player.position):
		lift.passenger=false
	if _client():return _move_lift(lift,_frame.lifts[lift.idx],dt,false)
	if net.mode!="host" or net.people.is_empty():return lift.tick(dt,game.player)
	var prev=lift.phase
	if prev=="close" and _blocked(lift,lift.at)!="":
		lift.phase="open"
		lift.at=lift.level
		lift.passenger=false
		if lift.inside(game.player.position):game.ui.alert("Lift reopened   ·   Check doors and access")
	var arrival=lift.tick(dt,game.player)
	if lift.phase!=prev:
		_due=0.
		if lift.phase=="ride":_board(lift.idx)
		elif prev=="ride":_alight(lift.idx)
	return arrival

func _release_driver():
	_driver=0
	_driver_timeout=0.
	_due=0.
	return site.train.leave_controls()

func _rail_call(id,p,op,i):
	var t=site.train
	if op=="release":
		if _driver==id:_note(id,_release_driver())
		return
	if not _watch(id):
		if op!="power":_note(id,"The Garden Line requires Watch access",false)
		return
	if op=="power":
		if _driver==id and i>=0 and i<=2*t.STEPS:
			t.set_notch(float(i-t.STEPS)/t.STEPS)
			_driver_timeout=0.
		return
	if _driver and _driver!=id:
		_note(id,net.display_name(_driver)+" is driving",false)
		return
	if op=="train":
		if i<0 or i>=P.STOPS.size() or t.near(p)!=i:return
		_note(id,t.call_train(i))
	elif not t.inside(p):return
	elif op=="dock" and _driver==id:
		t.driver=true
		var text=t.toggle_dock()
		t.driver=id==SERVER
		_note(id,text)
	elif op=="ride":
		if i<0 or i>=P.STOPS.size():return
		if t.phase in ["close","open"] or (t.phase=="run" and _driver!=id):
			_note(id,"A trip is already in progress",false)
			return
		var text=t.to_station(i,{"position":p})
		var ok=text.begins_with("Automatic ride")
		if ok:_driver=0
		_note(id,text,ok,ok)
	elif op=="drive" and i in [-1,1] and not _driver:
		if t.controls_at(p)!=i or id in _owners.values():return
		# The driver may be a guest. Never reorient or move the host.
		var person={"position":p,"rotation":Vector3.ZERO,"eye":{"rotation":Vector3.ZERO}}
		var text=t.take_controls(game.player if id==SERVER else person,i)
		if t.driver:
			_driver=id
			_driver_timeout=0.
			if id!=SERVER:
				t.driver=false
				t.settle=0.
		_note(id,text,_driver==id)
	_due=0.

func tick_train(dt,can_move):
	var t=site.train
	if _client():return _move_train(_frame.rail,dt,false,can_move)
	if net.mode!="host":
		# The visitor pass takes effect as the connection begins. A local
		# trip can still be running while the first shared snapshot arrives.
		if net.mode=="client" and not t.inside(game.player.position):
			if t.driver:t.leave_controls()
			t.aboard=false
		return t.tick(dt,game.player,can_move)
	if t.driver:_driver=SERVER
	elif _driver==SERVER:_driver=0
	if _driver>SERVER:
		_driver_timeout+=dt
		if _driver_timeout>3. or not _watch(_driver) or not t.inside(_position(_driver)):_release_driver()
	if t.phase=="close":
		for id in net.people:
			var p:Vector3=_position(id)
			if not p.is_finite():continue
			var q=t.car.to_local(p)
			if absf(q.x)<1.916 and absf(q.z+2.143)<.74 and absf(q.y)<2.6:
				if _driver:_release_driver()
				t.phase="open"
				_note(id,"Train reopened   ·   Step clear of the doors",false)
				break
	var prev=t.phase
	if _driver>SERVER:
		t.set_meta("remote_control",true)
		t.driver=true
	var arrived=t.tick(dt,game.player,can_move)
	if t.has_meta("remote_control"):t.remove_meta("remote_control")
	if not t.driver:_driver=0
	t.driver=_driver==SERVER
	if t.phase!=prev:
		_due=0.
		if t.phase=="run":_board(TRAIN)
		elif prev=="run":_alight(TRAIN)
	return arrived

# Lift and train passengers report their local offset. A network round trip
# can span metres on the line, so displaying raw world poses would pull
# another rider through a seat or even outside the carriage.
func _cabin(index):
	return site.train.car if index==TRAIN else site.lifts[index].cabin

func _board(index,only=0):
	var vehicle=site.train if index==TRAIN else site.lifts[index]
	for id in ([only] if only else [SERVER]+net.people.keys()):
		var p:Vector3=_position(id)
		if p.is_finite() and vehicle.inside(p):
			_riders[id]=[index,_cabin(index).to_local(p)]

func _alight(index):
	for id in _riders.keys():
		if _riders[id][0]==index:
			_riders.erase(id)
			_smooth.erase(id)

func _rider_input(id,q):
	if not id in _riders or not _row(q,4):return
	var index=_riders[id][0]
	if q[0]!=index:return
	var point=Vector3(q[1],q[2],q[3])*.001
	var vehicle=site.train if index==TRAIN else site.lifts[index]
	if vehicle.inside(_cabin(index).to_global(point)):_riders[id][1]=point

func _rider_tick(dt):
	_rider_due-=dt
	var p=game.player
	for id in _riders:
		var r=_riders[id]
		var cabin=_cabin(r[0])
		if id==net._self_id:
			if not (site.train if r[0]==TRAIN else site.lifts[r[0]]).inside(p.position):continue
			var q=cabin.to_local(p.resting if p.seated else p.position)
			r[1]=q
			if net.mode=="client" and _rider_due<=0.:
				_rider_due=.086
				net.send_event(SERVER,CHANNEL,{"op":"rider","q":[r[0],roundi(q.x*1000),roundi(q.y*1000),roundi(q.z*1000)]},false)
		elif net.people.has(id):
			var body=net.people[id]
			if not is_instance_valid(body.actor):continue
			_smooth[id]=_smooth.get(id,r[1]).lerp(r[1],1.-exp(-19.*dt))
			body.point=cabin.to_global(_smooth[id])
			body.actor.global_position=body.point

# The front interlock belongs to the first visitor to approach it. A party
# passing together keeps the door clear until the last person crosses.
func scan(dt,p):
	if _client():
		var state=_frame.scan
		var old=site.check_phase
		site.check_phase=SCAN[int(state[0])]
		site.check_dir=int(state[1])
		site.check_time=minf(2.58,state[2]*.001+(_age if site.check_phase=="scan" else 0.))
		for d in [site.first,site.last]:
			d.target=bool(int(state[5]) & (1 if d==site.first else 2))
			d.apply_state(dt,true)
		site.scanner.step(site.check_phase,site.check_dir,site.check_time/2.58,game.watch,dt)
		if site.check_phase=="scan":
			for d in [site.first,site.last]:
				d.status.albedo_color=site.scanner.READING
				d.status.emission=site.scanner.READING
		return old=="scan" and site.check_phase=="open" and absf(p.z-13.85)<6. and absf(p.x)<4. and absf(p.y)<3.
	_nearby.clear()
	if net.mode!="host" or (net.people.is_empty() and site.check_phase=="idle"):return site.scan(dt,p,game.watch)
	# Cache the accepted pose once per visitor for all door sensors.
	var nearby={}
	for id in [SERVER]+net.people.keys():
		var point:Vector3=_position(id)
		if id!=SERVER and point.is_finite():_nearby[id]=point
		if absf(point.x)<3.22 and point.y>-.31 and point.y<3.35 and point.z>5.74 and point.z<22.2:
			nearby[id]=point
	if nearby.is_empty():
		# The last participant may have disconnected on the scanner or
		# behind a moving leaf. Never leave an empty interlock waiting.
		site.check_phase="idle"
		site.check_time=0.
	if not nearby.has(_scan_owner) or site.check_phase=="idle":
		_scan_owner=0
		var closest=INF
		for id in nearby:
			var gap=absf(nearby[id].z-13.85)
			if gap<closest:
				_scan_owner=id
				closest=gap
	var primary=nearby.get(_scan_owner,Vector3(0.,0.,35. if site.check_dir<0 else 0.))
	if site.check_phase=="enter":
		# Queueing beyond the first threshold must not stall someone who
		# has already stepped into the scanner.
		for id in nearby:
			var signed_depth=(nearby[id].z-13.85)*site.check_dir
			if signed_depth>-4.3 and signed_depth<2.271:
				primary=nearby[id]
				_scan_owner=id
				break
	if site.check_phase in ["open","reset"]:
		primary=Vector3(0.,0.,13.85-7.*site.check_dir)
	if site.check_phase=="open":
		for q in nearby.values():
			var distance=(q.z-13.85)*site.check_dir
			if distance>-5.64 and distance<4.2 and distance>(primary.z-13.85)*site.check_dir:primary=q
	if site.check_phase in ["seal","reset"]:
		var closing=site.first if (site.check_phase=="seal")== (site.check_dir>0) else site.last
		for q in nearby.values():
			if absf(q.z-closing.position.z)<.69 and absf(q.x)<closing.width*.53:primary=q
	var previous=site.check_phase
	var cleared=site.scan(dt,primary,game.watch)
	if previous!=site.check_phase:_due=0.
	return cleared and nearby.has(SERVER)

# Readers remain local. After an authorised person opens a restricted door,
# the visible leaves move for everyone, but another card is still required to
# pass the threshold. This narrow guard occupies the opening only when needed.
func _guard(d,need):
	if need==_barriers.has(d):return
	if need:
		var barrier=StaticBody3D.new()
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(d.width,d.height,.062)
		shape.position.y=d.height*.5
		barrier.add_child(shape)
		d.add_child(barrier)
		_barriers[d]=barrier
	else:
		_barriers[d].queue_free()
		_barriers.erase(d)

func tick_door(d,dt,p):
	var distance=d.position.distance_squared_to(p)
	if net.mode=="offline":
		if d.amount==0 and not d.target and distance>77:return false
		d.update(dt,p,game._allowed(d))
		return true
	var access=allowed(d,net._self_id)
	if d.access:_guard(d,not access and distance<52. and (d.target or d.amount>.02))
	if _client():
		if d.amount==0 and not d.target and distance>77:return false
		if d.mode=="hidden" and d.area=="lantern":
			d.move(move_toward(d.amount,1. if d.target else 0.,dt*(.693 if d.target else .621)))
		else:d.apply_state(dt,access or not d.access)
		return true
	var actor=p
	var authorised=access
	var best=INF
	if distance<77. and (access or not d.access):best=_sensor_distance(d,p)
	for id in _nearby:
		var q:Vector3=_nearby[id]
		var dd=d.position.distance_squared_to(q)
		if dd>77. or (d.access and not allowed(d,id)):continue
		dd=_sensor_distance(d,q)
		if dd>=best:continue
		actor=q
		authorised=true
		best=dd
	if d.amount==0. and not d.target and minf(best,distance)>77.:return false
	d.update(dt,actor,authorised or (d.target and d.area=="lantern" and d.mode=="hidden"))
	if d.access and authorised!=access:d.apply_state(0.,access)
	return true

# Compare distance to the opening, not its centre. A person passing the
# edge of a wide leaf must take priority over someone waiting farther back.
func _sensor_distance(door,p:Vector3):
	var q=door.to_local(p)
	var x=maxf(0.,absf(q.x)-door.width*.50)
	return x*x+q.z*q.z+q.y*q.y

func _door_rows(full:bool):
	var updates=[]
	for i in site.doors.size():
		var d=site.doors[i]
		var flags=int(d.target)+2*int(d.locked)+4*int(d.parked)+8*int(d.finish_closing)
		if not full and _doors.get(i,-1)==flags:continue
		if not full:_doors[i]=flags
		updates.append([i,flags,roundi(d.amount*1000)])
	return updates

func _valid_doors(rows):
	if not rows is Array or rows.size()>site.doors.size():return false
	for r in rows:
		if not _row(r,3) or not _whole(r[0],0,site.doors.size()-1) or not _whole(r[1],0,15) or not _whole(r[2],0,1000):return false
	return true

func _install_doors(rows,snap:bool):
	for row in rows:
		var d=site.doors[int(row[0])]
		var flags=int(row[1])
		d.target=bool(flags & 1)
		d.locked=bool(flags & 2)
		d.parked=bool(flags & 4)
		d.finish_closing=bool(flags & 8)
		if d.mode=="hidden" and d.area=="lantern":d._lamp(d.target)
		if snap:
			d.move(row[2]*.001)
			d.sound_open=d.target
			d.crossed=false
			d.open_age=0.

func _state():
	var lifts=[]
	for lift in site.lifts:
		lifts.append([LIFT.find(lift.phase),lift.level,lift.at,roundi(lift.timer*1000),roundi(lift.duration*1000),roundi(lift.gates[lift.level].amount*1000)])
	var t=site.train
	var flags=int(t.assist)+2*int(t.passing)+4*int(t.powering)+8*int(t.braking)
	var rail=[RAIL.find(t.phase),t.station,t.next,t.target,t.direction,t.departure,roundi(t.car.position.x*1000),roundi(t.speed*1000),roundi(t.gate.amount*1000),_driver,flags,roundi(t.demand*1000),roundi(t.traction*1000)]
	var scan_state=[SCAN.find(site.check_phase),site.check_dir,roundi(site.check_time*1000),roundi(site.first.amount*1000),roundi(site.last.amount*1000),int(site.first.target)+2*int(site.last.target)]
	var people=[]
	for id in _riders:
		var q=_riders[id][1]
		people.append([id,_riders[id][0],roundi(q.x*1000),roundi(q.y*1000),roundi(q.z*1000)])
	return {"op":"state","archive":archive.snapshot(),"lifts":lifts,"rail":rail,"scan":scan_state,"riders":people}

static func _row(data,n:int)->bool:
	if not data is Array or data.size()!=n:return false
	for value in data:
		if not _whole(value,-2147483647,2147483647):return false
	return true

func _valid_state(data):
	if not _whole(data.get("n"),_number,2147483647):return false
	var rack= data.get("archive")
	if not _row(rack,9) or rack[8]<-1 or rack[8]>13:return false
	for ix in [0,4]:
		if rack[ix]<0 or rack[ix]>7 or rack[ix+1]<0 or rack[ix+1]>7:return false
		if rack[ix+2]<0 or rack[ix+2]>2190 or rack[ix+3]<0 or rack[ix+3]>1:return false
	if not data.get("lifts") is Array or data.lifts.size()!=site.lifts.size():return false
	for l in data.lifts:
		if not _row(l,6):return false
		for i in 3:
			if l[i]<0 or l[i]>3:return false
		if l[3]<0 or l[3]>15000 or l[4]<0 or l[4]>15000 or l[5]<0 or l[5]>1000:return false
	var r=data.get("rail")
	if not _row(r,13) or r[0]<0 or r[0]>=RAIL.size() or absf(r[4])!=1:return false
	for i in [1,2,3,5]:
		if r[i]<0 or r[i]>=P.STOPS.size():return false
	if r[6]<P.STOPS[0]*1000 or r[6]>P.STOPS[-1]*1000 or r[7]<0 or r[7]>17000 or r[8]<0 or r[8]>1000 or r[9]<0 or r[10]<0 or r[10]>15 or absf(r[11])>1000 or absf(r[12])>1000:return false
	var s=data.get("scan")
	if not _row(s,6) or s[0]<0 or s[0]>=SCAN.size() or absf(s[1])!=1:return false
	if s[2]<0 or s[2]>3000 or s[3]<0 or s[3]>1000 or s[4]<0 or s[4]>1000 or s[5]<0 or s[5]>3:return false
	if not data.get("riders") is Array or data.riders.size()>8:return false
	for a in data.riders:
		if not _row(a,5) or a[0]<1 or a[1]<0 or a[1]>TRAIN or absf(a[2])>4400 or absf(a[3])>3400 or absf(a[4])>4400:return false
	return _valid_doors(data.get("doors")) if data.has("doors") else not _frame.is_empty()

func _install_frame(data,restore=false):
	var snap=restore or _frame.is_empty()
	if snap and not restore:
		_clear_cabins()
		_baseline=_state()
		_baseline["doors"]=_door_rows(true)
		_indices()
	_frame=data
	_number=int(data.get("n",0))
	_age=0.
	if data.has("doors"):_install_doors(data.doors,snap)
	archive.install(data.archive,snap)
	_riders={}
	for r in data.riders:
		_riders[int(r[0])]=[int(r[1]),Vector3(r[2],r[3],r[4])*.001]
		# Several snapshots can arrive in one poll after a slow frame.
		# Remember boarding even when this batch also contains the arrival.
		if not snap and int(r[0])==net._self_id:_carry_pending[int(r[1])]=true
	for id in _smooth.keys():
		if id not in _riders:_smooth.erase(id)
	if snap:
		for l in site.lifts:_move_lift(l,data.lifts[l.idx],0.,true)
		_move_train(data.rail,0.,true,false)
		site.check_phase=SCAN[int(data.scan[0])]
		site.check_dir=int(data.scan[1])
		site.check_time=data.scan[2]*.001
		for d in [site.first,site.last]:
			d.target=bool(int(data.scan[5]) & (1 if d==site.first else 2))
			d.move(data.scan[3 if d==site.first else 4]*.001)
			d.sound_open=d.target

func _opening(amount,phase):
	if phase=="idle":return 1.
	if phase in ["ride","run"]:return 0.
	return clampf(amount*.001+_age*(1.38 if phase=="open" else -1.38),0.,1.)

func _gate(door,at,opening):
	door.target=opening
	if absf(door.amount-at)>.0001:door.move(at)

func _move_lift(l,row,dt,snap):
	var p=game.player
	var old=l.phase
	var floor=l.cabin.position.y
	l.phase=LIFT[int(row[0])]
	l.level=int(row[1])
	l.at=int(row[2])
	l.duration=row[4]*.001
	var rider=not snap and (l.passenger or _carry_pending.has(l.idx)) and l.inside(p.position)
	_carry_pending.erase(l.idx)
	var target=P.LEVELS[l.level]
	if l.phase=="ride" and l.duration>0.:
		var now=minf(row[3]*.001+_age,l.duration)
		if not snap and old==l.phase and absf(now-l.timer)<.15:
			now=lerpf(l.timer+dt,now,minf(1.,dt*11.))
		l.timer=minf(now,l.duration)
		target=lerpf(target,P.LEVELS[l.at],smoothstep(0.,l.duration,l.timer))
	else:l.timer=row[3]*.001
	l.cabin.position.y=target
	l.speed=(target-floor)/dt if dt>0. else 0.
	if rider:
		p.position.y+=target-floor
		var q=l.cabin.to_local(p.position)
		q.z=clampf(q.z,.632,3.61)
		q.x=clampf(q.x,-1.598,1.598)
		p.position=l.cabin.to_global(q)
	l.passenger=rider and l.phase=="ride"
	var opening=l.phase in ["idle","open"]
	var at=_opening(row[5],l.phase)
	for i in l.gates.size():_gate(l.gates[i],at if i==l.level else 0.,opening and i==l.level)
	_gate(l.cabin_gate,at,opening)
	l.pulse+=dt
	if l.pointing!=-1 and (l.phase!="idle" or not l.inside(p.position)):l.highlight(-1)
	if snap or l.phase!="idle" or old!="idle":l._refresh()
	if l.phase!=old:game.cooldown=0.
	return not snap and l.phase=="open" and old=="ride"

func _controls(t,dt,allow):
	if not allow:t.release_pad()
	if t.settle>0.:
		var foot=t.car.to_local(game.player.position)
		var start=smoothstep(0.,.47,t.settle)
		t.settle=maxf(0.,t.settle-dt)
		var weight=1.-smoothstep(0.,.47,t.settle)/maxf(start,.000001)
		game.player.position=t.car.to_global(foot.lerp(Vector3(2.331*t.direction,foot.y,0),weight))
	t._read_handle(dt,allow)
	_renew-=dt
	var demand=roundi(t.demand*t.STEPS)
	if demand!=_demand_sent or _renew<=0.:
		_send("power",t.STEPS+demand)
		_demand_sent=demand
		_renew=.38

func _move_train(r,dt,snap,can_move):
	var t=site.train
	var p=game.player
	var old=t.phase
	var prior=t.car.position.x
	var previous_driver=_driver
	_driver=int(r[9])
	t.phase=RAIL[int(r[0])]
	t.station=int(r[1])
	t.next=int(r[2])
	t.target=int(r[3])
	t.direction=int(r[4])
	t.departure=int(r[5])
	t.speed=r[7]*.001
	t.assist=bool(int(r[10]) & 1)
	t.passing=bool(int(r[10]) & 2)
	t.powering=bool(int(r[10]) & 4)
	t.braking=bool(int(r[10]) & 8)
	var was_driver=t.driver
	# Recovery and a change of card may move a visitor away from a live
	# desk before its next update. Never pull them back into the carriage.
	if _driver!=net._self_id:_releasing=false
	elif not _releasing and (not game.watch or not t.inside(p.position) or (not was_driver and previous_driver==_driver)):
		_releasing=true
		_send("release")
	t.driver=not _releasing and _driver==net._self_id and _driver!=0
	if t.driver:
		if not was_driver:
			t._reset_power()
			_demand_sent=99
			p.rotation.y=-PI*.5*t.direction
			p.pitch=-.23
			p.eye.rotation.x=p.pitch
			p.velocity=Vector3.ZERO
			t.settle=.47
		_controls(t,dt,can_move)
	else:
		if was_driver:t._reset_power()
		t.demand=r[11]*.001
	var aboard=not snap and (t.aboard or _carry_pending.has(TRAIN)) and t.inside(p.position)
	_carry_pending.erase(TRAIN)
	var current=r[6]*.001
	if t.phase=="run":
		# Advance by measured speed between updates. Smooth timestamp jitter
		# without ever reversing a passenger, and stop at the agreed platform.
		var goal=P.STOPS[t.target]
		current=move_toward(current,goal,t.speed*_age)
		if not snap and old=="run" and absf(prior-current)<1.5:
			current=lerpf(move_toward(prior,goal,t.speed*dt),current,minf(1.,dt*12.))
			current=maxf(prior,current) if t.direction>0 else minf(prior,current)
	t.car.position.x=current
	if aboard:
		p.position.x+=current-prior
		if p.seated:p.resting.x+=current-prior
		var q=t.car.to_local(p.position)
		q.x=clampf(q.x,-3.779,3.779)
		q.z=clampf(q.z,-1.592,1.587)
		p.position=t.car.to_global(q)
	t.aboard=aboard and t.phase=="run"
	var at=_opening(r[8],t.phase)
	var opening=t.phase in ["open","idle"]
	_gate(t.gate,at,opening)
	for i in t.doors.size():_gate(t.doors[i],at if i==t.station else 0.,opening and i==t.station)
	if t.phase!=old or _driver!=previous_driver:game.cooldown=0.
	if snap or t.phase!="idle" or t.phase!=old or _driver or _driver!=previous_driver:
		var manual=t.driver
		t.driver=_driver!=0
		t._update_displays()
		t.driver=manual
	t.traction=r[12]*.001
	for lever in t.levers:
		var active=lever[1]==t.direction and (t.phase=="run" or _driver!=0)
		var angle=-.643*t.traction*t.direction if active else 0.
		lever[0].rotation.z=lerpf(lever[0].rotation.z,angle,1.-exp(-dt*18.))
	return not snap and old=="run" and t.phase=="open"

func tick(dt):
	if not net.connected:return
	if _mine>=0 and not game.player.seated:
		_mine=-1
		_send("stand")
	if _riders:
		# Revoking a card while the car is moving also ends its ride frame.
		if net.mode=="host":
			for id in _riders.keys():
				var k=_riders[id][0]
				if (k==TRAIN or site.lifts[k].at in [0,3]) and not _watch(id):
					_riders.erase(id)
					_smooth.erase(id)
					_due=0.
		_rider_tick(dt)
	if net.mode=="client":
		_age=minf(.19,_age+dt)
		return
	if net.people.is_empty():return
	_due-=dt
	if _due>0.:return
	_due=.055
	var changes=_door_rows(false)
	if changes:net.send_event(0,CHANNEL,{"op":"panel","doors":changes})
	var state=_state()
	if state==_last_sent:return
	_last_sent=state
	var packet=state.duplicate()
	_number+=1
	packet["n"]=_number
	net.send_event(0,CHANNEL,packet)
