extends Node3D
const Campus=preload("res://campus.gd")
const P=preload("res://plan.gd")
const Player=preload("res://player.gd")
const Directions=preload("res://guidance.gd")
const Device=preload("res://handset.gd")
const Audio=preload("res://acoustics.gd")
const Displays=preload("res://information.gd")
const Amenities=preload("res://amenities.gd")
var services
var facilities
var benches={}
var information
signal building_ready
var site
var player
var route
var ui
var audio
var where="entrance"
var loaded=false
var watch=true
var quality=true
var focused=true
var context=""
var subject
var action=""
var first_tick=true
var pending_jump=false
var recovery=preload("res://recovery.gd").new()
var cooldown=0.0
var lights_tick=0.0
var old_position=Vector3(0,0,25)
var chosen_seat=Vector3.INF:
	set(value):
		chosen_seat=value
		if site and site.parts.has("keynote") and site.parts.keynote.has_meta("seat_lights"):
			site.parts.keynote.get_meta("seat_lights").mark(value)
var identity
var visitors
var motion=preload("res://shared_motion.gd").new()
var ceremonial=true
var show_device=false
var _solo_pass=[]
var _last_auth=""
var programme
var work
var study
var automated=false

func _ready():
	get_window().title="OAM House    /    Edition 06"
	automated=DisplayServer.get_name()=="headless" or get_tree().root.get_meta("review",false)
	set_meta("temperature",21.0)
	var plane=CanvasLayer.new()
	add_child(plane)
	ui=Device.new()
	plane.add_child(ui)
	ui.attach(self)
	await get_tree().process_frame
	await get_tree().process_frame
	site=Campus.new()
	add_child(site)
	if automated:site.assemble()
	else:await site.load_building(ui)
	information=Displays.new()
	add_child(information)
	information.register(site)
	route=Directions.new()
	add_child(route)
	route.attach(site)
	player=Player.new()
	add_child(player)
	player.install()
	# This is a spawn choice, before a visit or a movement history exists.
	# Aim the walking camera at the model that opens the local study.
	if ui.start_at_goetheanum:
		var hall=site.parts.goetheanum
		player.global_position=hall.to_global(Vector3(-1.43,.002,-2.76))
		var aim=player.eye.global_position.direction_to(hall.to_global(Vector3(-5.,1.1,-6.33)))
		player.rotation.y=atan2(-aim.x,-aim.z)
		player.pitch=asin(aim.y)
		player.eye.rotation.x=player.pitch
		where="goetheanum"
		site.cull(player.position)
	audio=Audio.new()
	add_child(audio)
	services=Amenities.new()
	add_child(services)
	services.attach(self)
	facilities=preload("res://facilities.gd").new()
	add_child(facilities)
	facilities.attach(self)
	if site.parts.wardrobe.has_meta("mirror"):
		identity=site.parts.wardrobe.get_meta("mirror")
		identity.bind(player,automated)
	visitors=preload("res://visitors.gd").new()
	add_child(visitors)
	visitors.bind(self)
	motion.bind(self)
	visitors.message.connect(_on_packet)
	visitors.peer_ready.connect(_peer_joined)
	visitors.peer_left.connect(_peer_departed)
	visitors.session_ending.connect(motion.reset)
	visitors.session_changed.connect(_session_changed)
	visitors.profile_changed.connect(_profile_changed)
	programme=preload("res://programme.gd").new()
	add_child(programme)
	programme.attach(self)
	work=preload("res://workplace.gd").new()
	add_child(work)
	work.attach(self)
	study=preload("res://rooms/goetheanum_study.gd").new()
	add_child(study)
	study.attach(self)
	load_preferences()
	_index_seats()
	player.footfall.connect(_step)
	if not automated:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	ui.ready_to_visit=true
	loaded=true
	building_ready.emit()
	print("OAM House ready | Edition 06 | ",site.plan.rooms.size()," furnished rooms | ",site.doors.size()," room doors | ",information.screens.size()," displays | ",site.parts.gardens.shell.get_child_count()," garden shapes | ",site.parts.keynote.seats.size()," keynote chairs")

func _on_packet(sender,channel,data):
	if channel=="motion":motion.receive(sender,data)

func _peer_joined(id):
	motion.joined(id)
	ui.alert(visitors.display_name(id)+" joined    ·    N    People & permissions")

func _peer_departed(id):
	motion.departed(id)
	ui.alert(visitors.display_name(id)+" left the visit")

func _session_changed():
	if visitors.mode=="client":
		_solo_pass=[watch,ceremonial]
		_last_auth=""
		_profile_changed()
	elif _solo_pass:
		watch=_solo_pass[0]
		ceremonial=_solo_pass[1]
		_solo_pass.clear()
		_last_auth=""
		if ui.page not in ["","visits"]:ui.open("")
		ui.alert("Visit ended    ·    Back in your own house")
	cooldown=0.

func _profile_changed():
	if visitors.mode!="client":return
	var job=visitors.role()
	var auth=job+visitors.department()
	if auth==_last_auth:return
	var before=_last_auth
	_last_auth=auth
	watch=job in ["Director","Watch"]
	ceremonial=job=="Director"
	if ui.page not in ["","visits"]:ui.open("")
	var loc=site.plan.location(player.position)
	var restricted=P.private(loc) and not (job=="Staff" and loc in motion.STAFF_AREAS)
	if (not watch and (restricted or in_watch_lift() or (loc in ["east","west","stairs"] and P.near_level(player.position.y) in [0,3]))) or (not ceremonial and loc in ["regalia","foundation","reserve"]):
		player.stand()
		player.position=Vector3(0,.04,5.41)
		player.velocity=Vector3.ZERO
		player.rotation=Vector3.ZERO
		route.set_destination("")
		where="reception"
		if ui.start_at_goetheanum:ui.welcome_time=0.
		site.cull(player.position)
	if before!="":ui.alert("Access updated    ·    "+job+"    /    "+visitors.department())
	cooldown=0.

func _step():
	var soft=where in ["ceremony","sanctum","class","meeting1","meeting2","lounge","apartment","training","keynote","board"]
	if where=="library":
		var local=site.parts.library.to_local(player.position)
		soft=absf(absf(local.x)-3.36)<1.964 and absf(local.z)<4.48
	audio.play("carpet" if soft else "step",randf_range(.89,1.05),-31 if player.steady else -15)

func _notification(what):
	if not loaded or automated:return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused=false
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _change_model(step:int):
	if identity and ui.page=="" and focused and identity.can_change():
		identity.cycle(step)
		ui.alert(identity.label(),1.39)
		audio.play("click",.93,-12)
		cooldown=0
		return true
	return false

func _input(event):
	if not loaded:
		if ui and event is InputEventKey and event.pressed and not event.echo:
			var key=event.physical_keycode if event.physical_keycode else event.keycode
			if key==KEY_G and not event.is_command_or_control_pressed() and not event.alt_pressed:
				ui.start_at_goetheanum=not ui.start_at_goetheanum
				get_viewport().set_input_as_handled()
		return
	if work and work.active:
		work.handle(event)
		get_viewport().set_input_as_handled()
		return
	if study.active and study.handle(event):
		get_viewport().set_input_as_handled()
		return
	if identity and focused and ui.page=="" and identity.tailor_input(event,ui):return
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		ui.release()
		site.train.release_pad()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		if site.train.driver and focused and ui.page=="":
			site.train.nudge(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			audio.play("click",.842,-12.)
			return
		if _change_model(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1):return
		ui._gui_scroll(2 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -2)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not focused:
			focused=true
			if ui.page=="":Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		elif ui.page!="":choose(ui.click(event.position))
		elif site.train.driver:
			var cmd=site.train.press_pad(player)
			if cmd=="dock":ui.alert(motion.toggle_dock(),1.72)
			elif cmd=="service" or (cmd=="automatic" and site.train.phase=="idle"):ui.open("rail")
			elif cmd=="automatic":interact()
			if cmd!="":audio.play("click",1.08,-6.)
		else:interact(true)
	if event is InputEventMouseMotion and focused and ui.page=="":
		if not site.train.slide_handle(event.relative.y):player.mouse(event.relative)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var k=event.physical_keycode
	if k==0:k=event.keycode
	if k==KEY_F11:
		var win=get_window()
		win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if k==KEY_U and focused and ui.page in ["","help"]:
		choose("recover")
		return
	if ui.page!="" and ui.key(event,k):return
	if k==KEY_ESCAPE:
		if not focused:
			focused=true
			ui.open("")
		elif ui.page=="seats":choose("to:keynote")
		elif ui.page=="department":choose("directory")
		else:ui.open("help" if ui.page=="" else "")
		return
	if not focused:return
	if k==KEY_N:
		ui.open("" if ui.page=="visits" else "visits")
		return
	if k==KEY_Y and ui.page=="":
		visitors.wave()
		ui.alert("You waved",1.2)
		return
	if k in [KEY_M,KEY_TAB]:
		ui.open("" if ui.page=="map" else "map")
		return
	if k==KEY_P:
		ui.open("" if ui.page=="phone" else "phone")
		return
	if k==KEY_R and site.train.inside(player.position) and ui.page in ["","rail"]:
		if ui.page=="rail":ui.open("")
		else:ui.open("rail")
		return
	if ui.page=="rail" and k>=KEY_1 and k<KEY_1+P.STOPS.size():
		choose("ride:"+str(k-KEY_1))
		return
	if ui.page=="" and context=="lift" and k in [KEY_B,KEY_G,KEY_1,KEY_2] and subject.phase=="idle":
		ui.menu_lift=subject
		choose("elev"+str([KEY_B,KEY_G,KEY_1,KEY_2].find(k)))
		return
	if ui.page=="lift":
		if k in [KEY_B,KEY_G,KEY_1,KEY_2]:
			choose("elev"+str([KEY_B,KEY_G,KEY_1,KEY_2].find(k)))
		return
	if ui.page!="":return
	if k in [KEY_Q,KEY_E,KEY_BRACKETLEFT,KEY_BRACKETRIGHT] and _change_model(-1 if k in [KEY_Q,KEY_BRACKETLEFT] else 1):return
	if k==KEY_H:ui.clean=not ui.clean
	if player.seated and player.swivel and k in [KEY_A,KEY_D]:return
	if player.seated and k==KEY_E:
		interact()
		return
	if player.seated and k in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]:
		player.stand()
		return
	if site.train.driver and k in [KEY_X,KEY_SPACE,KEY_0]:
		if k==KEY_X:ui.alert(motion.toggle_dock(),1.72)
		else:site.train.coast()
		audio.play("click",.96,-9)
		return
	if k==KEY_SPACE:pending_jump=true
	elif k==KEY_E:interact()
	elif k==KEY_L and context=="door" and subject.mode=="lock":
		if motion.lock(subject):return
		ui.alert(subject.toggle(_allowed(subject),true))
		audio.play("click")

func choose(id):
	if id=="":return
	if visitors.mode=="client" and id in ["guest","watch","ceremonial","heat-","heat+","cycle","auto","hour-","hour+","power-","power+","local+","local-"]:
		ui.alert("These settings are managed by the host")
		return
	if programme.route_panel(id) or motion.choose(id):return
	audio.play("click")
	if id=="recover":
		if ui.page!="":ui.open("")
		recovery.request()
		return
	if ui.page=="theatre" and ui.desk_action(id):return
	if facilities.action(id) or services.action(id):return
	if ui.select(id):return
	if id in ["close","help","map","phone","visits"]:
		ui.open("" if id=="close" else id)
	elif id.begins_with("elev"):
		var dest=int(id.right(1))
		if dest in [0,3] and not watch:
			ui.alert("A Watch card is required")
			audio.play("deny")
			return
		var lift=ui.menu_lift
		if not lift or not lift.inside(player.position) or lift.cabin.to_local(player.position).z<.799:
			ui.alert("Step clear of the doors")
			return
		if lift.request(dest,true):
			ui.alert("Lift "+lift.code+"    ·    "+P.NAMES[dest],1.55)
			audio.play("open")
		elif dest==lift.level and lift.phase=="idle":ui.alert("You’re on this level")
		else:ui.alert("Lift in motion")
		ui.open("")
	elif id=="directory":
		var previous=ui.plane
		ui.open("map")
		ui.plane=previous
		if previous!=1:ui.view_index=0
		ui.tab_pos=previous
	elif id.begins_with("to:") or id.begins_with("visit:"):
		var room=id.get_slice(":",1)
		if id.begins_with("to:") and P.SUITES.has(room):
			ui.department=room
			ui.open("department")
			return
		chosen_seat=Vector3.INF
		if room.begins_with("keynote/seat_"):
			chosen_seat=site.parts.keynote.to_global(P.HALL.seat_position(int(room.get_slice("_",1)),int(room.get_slice("_",2))))
		route.set_destination(room)
		ui.open("")
		ui.welcome_time=0
		if P.private(room) and not watch and not (visitors.role()=="Staff" and room.get_slice("/",0) in motion.STAFF_AREAS):
			ui.alert("Ask your host for access" if visitors.mode=="client" else "Watch card required   ·   P   Device")
	elif id=="clear":
		chosen_seat=Vector3.INF
		route.set_destination("")
	elif id=="quit":get_tree().quit()
	elif id=="cycle":site.paused_clock=not site.paused_clock
	elif id=="auto":site.automatic=not site.automatic
	elif id=="bob":player.bob=not player.bob
	elif id=="sound":audio.muted=not audio.muted
	elif id in ["quality","fast"]:
		quality=id=="quality"
		get_viewport().msaa_3d=Viewport.MSAA_4X if quality else Viewport.MSAA_DISABLED
		site.environment.ssil_enabled=quality
		site.show_reflections=quality
		lights_tick=0.
		site.sun.shadow_enabled=quality
		site.skylight.shadow_enabled=quality
		get_viewport().scaling_3d_scale=1.0 if quality else .84
	elif id=="ceremonial":
		if where in ["regalia","reserve","foundation"]:
			ui.alert("Leave the inner rooms before changing clearance")
			return
		ceremonial=not ceremonial
		ui.alert("Ceremonial clearance active" if ceremonial else "Standard Watch access")
	elif id in ["guest","watch"]:
		if id=="guest" and (P.private(where) or where in ["stairs","east","west"] and P.near_level(player.position.y) in [0,3] or in_watch_lift()):
			ui.alert("Return to a public floor before switching cards")
			return
		watch=id=="watch"
		if not watch:
			for door in site.doors:
				if door.access:
					door.target=false
					door.locked=true
	else:
		var dir=1 if id.ends_with("+") else -1
		if id.begins_with("hour"):site.clock_hour=fposmod(site.clock_hour+dir*2,24)
		elif id.begins_with("heat"):set_meta("temperature",clampf(get_meta("temperature")+dir*.5,16,28))
		elif id.begins_with("power"):site.global_power=clampf(site.global_power+dir*.15,.0,1.45)
		elif id.begins_with("local"):
			var key=site.effective(where)
			site.power[key]=clampf(site.power.get(key,1.0)+dir*.15,.0,1.45)
		lights_tick=0

	if id in ["bob","sound"]:save_preferences()

const PREFS="user://preferences.cfg"
func load_preferences():
	if automated:return
	var prefs=ConfigFile.new()
	if prefs.load(PREFS)!=OK:return
	audio.muted=bool(prefs.get_value("sound","muted",false))
	audio.volume=clampf(float(prefs.get_value("sound","volume",audio.volume)),0.,1.)
	audio.machines=clampf(float(prefs.get_value("sound","machinery",audio.machines)),0.,1.)
	player.bob=bool(prefs.get_value("motion","walk",true))
	ui.motion=bool(prefs.get_value("motion","interface",true))
	ui.load_setups(prefs.get_value("theatre","presets",[]))

func save_preferences():
	if automated:return
	var prefs=ConfigFile.new()
	prefs.set_value("sound","muted",audio.muted)
	prefs.set_value("sound","volume",audio.volume)
	prefs.set_value("sound","machinery",audio.machines)
	prefs.set_value("motion","walk",player.bob)
	prefs.set_value("motion","interface",ui.motion)
	prefs.set_value("theatre","presets",ui.presets)
	prefs.save(PREFS)

func in_watch_lift():
	for lift in site.lifts:
		if lift.inside(player.position) and lift.at in [0,3]:return true
	return false

func interact(point:bool=false):
	if site.train.driver:
		ui.alert(motion.leave_controls(),1.88)
		audio.play("click")
		cooldown=0
		return
	if player.seated:
		var station=information.nearest(where,player.eye)
		if station!="" and work.begin(station):return
		player.stand()
		return
	# Sample the object at key-down. A lift may have just finished opening
	# or the visitor may have turned to a neighbouring seat since the HUD tick.
	_context(player.position)
	if motion.interact(context,subject):return
	match context:
		"study":study.begin(subject)
		"work":work.begin(subject)
		"facility":facilities.use()
		"identity":_change_model(1)
		"door":
			ui.alert(subject.toggle(_allowed(subject)),1.45)
			audio.play("deny" if subject.access and not _allowed(subject) else "click")
		"lift":
			if subject.phase=="idle":
				if subject.cabin.to_local(player.position).z<.799:ui.alert("Step fully inside the lift")
				elif point and subject.pointing>=0:
					ui.menu_lift=subject
					choose("elev"+str(subject.pointing))
				else:ui.open("lift",subject)
		"call":
			if subject.request(P.near_level(player.position.y),false):
				ui.alert("Lift "+subject.code+" called")
				audio.play("click")
		"train":
			ui.alert(site.train.call_train(subject))
			audio.play("click")
		"drive":
			var train=site.train
			var side=train.controls_at(player.position)
			if side:
				ui.alert(train.take_controls(player,side),1.414)
				audio.play("click" if train.driver else "deny")
				cooldown=0
		"aboard":ui.open("rail")
		"camera":
			var service=services.security
			ui.alert("Camera   ·   "+service.set_camera(service.index+1))
			audio.play("click")
		"tickets":
			ui.department="keynote"
			ui.open("seats")
		"tea","assembly","catalogue","theatre":ui.open(context)
		"plant":ui.open("phone")
		"grounds":ui.open("map")
		"archive":
			if subject.use(site.parts.files.to_local(player.position)):
				audio.play("open",.61,-7)
				ui.alert("Archive    /    Moving shelves",1.6)
			else:audio.play("deny")
		"seat":take_seat(subject)

func take_seat(entry):
	player.sit(entry[0],entry[1],entry[2] if entry.size()>2 else null)
	if site.plan.location(entry[0])=="keynote":
		var eye=site.parts.keynote.to_local(player.resting+Vector3.UP*1.183)
		player.pitch=atan2(6.65-eye.y,Vector2(eye.x,eye.z+33.96).length())
	if entry[0].is_equal_approx(chosen_seat):
		chosen_seat=Vector3.INF
		if route.target.begins_with("keynote/seat_"):route.set_destination("")
	cooldown=0

func _allowed(door):
	return motion.allowed(door,visitors._self_id)

func _context(p):
	context=""
	subject=null
	ui.hint=""
	if (work and work.active) or (study and study.active):return
	var station_key=information.nearest(where,player.eye)
	if station_key!="":
		context="work"
		subject=station_key
		ui.hint="E    "+work.prompt(station_key)+("     /     Space    Stand" if player.seated else "")
		return
	if player.seated:
		ui.hint="A / D    Swivel      E    Stand" if player.swivel else "E    Stand"
		return
	for lift in site.lifts:
		if lift.inside(p):
			if lift.phase=="idle":
				context="lift"
				subject=lift
				lift.highlight(lift.level_at(player.eye) if ui.page=="" else -1)
				if lift.pointing>=0:
					var destination=P.NAMES[lift.pointing]
					var notice="Click    "+destination
					if lift.pointing==lift.level:notice="Current level   ·   "+destination
					elif lift.pointing in [0,3] and not watch:notice=destination+"   ·   Watch card required"
					ui.hint=notice+"     /     E    Levels"
				else:
					ui.hint="E    Select level     ·     B   G   1   2" if route.target=="" else "E    Select level     ·     Route to "+P.CODES[site.plan.floor_for(route.target)]
			else:ui.hint=lift.travel_hint()
			return
		if lift.near(p):
			if lift.phase!="idle":ui.hint="Lift "+lift.code+"   ·   "+lift.travel_hint()
			elif P.near_level(p.y)!=lift.level:
				context="call"
				subject=lift
				ui.hint="E    Call lift "+lift.code+"   ·   Car at "+P.CODES[lift.level]
			else:ui.hint="Step into lift "+lift.code
			return
	if site.train.inside(p):
		var t=site.train
		var q=t.car.to_local(p)
		if t.driver:
			ui.hint="E    Leave controls" if t.phase=="idle" else "E    Hand over to automatic drive"
			return
		if q.z< -1.326:
			ui.hint="Step into the carriage" if t.phase=="idle" else "Train in motion"
			return
		# At the two outer seats the desk and the upholstery are both
		# within reach. Looking toward a cushion must still let you sit.
		var candidate=[]
		var relevance=1.36
		var facing=-player.basis.z
		if q.z>.21 and facing.z>.17:
			for seat in t.car.seats:
				var delta=seat[0]-q
				var weight=delta.length()+.32*(1.-delta.normalized().dot(facing))
				if weight<relevance:
					relevance=weight
					candidate=seat
		if candidate:
			context="seat"
			subject=[t.car.to_global(candidate[0]),candidate[1]]
			ui.hint="E    Sit"
			return
		var side=t.controls_at(p)
		if side and motion.other_driver()!="":
			ui.hint=motion.other_driver()+" is driving"
			return
		if side and t.phase in ["idle","run"]:
			var index=t.station+side
			if index>=0 and index<P.STATIONS.size() and (t.phase=="idle" or side==t.direction):
				context="drive"
				ui.hint="E    Drive "+("east" if side>0 else "west")+"    /    "+P.STATIONS[index]
			else:ui.hint="Drive from the opposite desk"
			return
		if q.z>.414:
			for seat in t.car.seats:
				if seat[0].distance_to(q)<1.293:
					context="seat"
					subject=[t.car.to_global(seat[0]),seat[1]]
					ui.hint="E    Sit"
					return
		if t.phase=="idle":
			context="aboard"
			ui.hint="E    Choose a destination"
		elif t.phase=="run":ui.hint=""
		return
	var station=site.train.near(p)
	if station>=0:
		if site.train.phase!="idle":ui.hint="Garden line   ·   In motion"
		elif station==site.train.station:ui.hint="Step aboard"
		else:
			ui.hint="E    Call the train"
			context="train"
			subject=station
		return
	if identity and identity.can_change():
		context="identity"
		ui.hint=identity.hint()
		return
	if where in ["entrance","reception"] and site.check_phase=="enter" and absf(p.x)<2.92:
		ui.hint="Security   ·   Walk into the circle"
		return
	if where=="security":
		match site.check_phase:
			"enter":ui.hint="Stand in the circle"
			"seal":ui.hint="Doors closing"
			"scan":ui.hint="Security scan    /    "+str(mini(99,int(site.check_time/2.58*100)))+"%"
			"open":ui.hint="Exit cleared" if site.check_dir<0 else "Scan complete   ·   Proceed"
		return
	var local_action=facilities.prompt(where,p)
	if local_action!="":
		context="facility"
		ui.hint="E    "+local_action
		return
	if where=="court":
		for mark in P.Estate.MARKERS:
			var delta=Vector3(mark[0],p.y,mark[1])-p
			if delta.length_squared()<5.44 and (-player.basis.z).dot(delta.normalized())>.59:
				context="grounds"
				ui.hint="E    Grounds directory"
				return
	var service=services.locate(where,p)
	if service!="":
		context=service
		ui.hint="E    "+{"tickets":"Choose a seat","camera":"Switch security camera","tea":"Order a drink","catalogue":"Find files","assembly":"Wall displays","theatre":"Production controls"}[service]
		return
	var closest_door=INF
	for door in site.doors:
		if door.mode=="gate" and door.distance(p)<3.25:
			ui.hint="Watch card verified" if watch else "Watch card required    ·    P    Device"
			return
		if door.mode=="hidden" and (not _allowed(door) or door.distance(p)>1.681):continue
		if door.manual and door.distance(p)<2.33:
			# Opposite arches can both be reachable. Prefer the one we
			# are looking at, and let someone pass a parked pair quietly.
			var facing=(-player.basis.z).dot(p.direction_to(door.global_position))
			if door.parked and facing<.41:continue
			var weight=door.distance(p)-facing*.67
			if weight<closest_door:
				closest_door=weight
				subject=door
	if subject:
		context="door"
		ui.hint=subject.hint(_allowed(subject))
		return
	if where=="files" and site.parts.files.has_meta("archive"):
		var archive=site.parts.files.get_meta("archive")
		var title=archive.hint(site.parts.files.to_local(p))
		if title!="":
			ui.hint=title
			subject=archive
			context="archive"
			return
	if where=="plant" and site.parts.plant.to_local(p).distance_to(Vector3(0,0,-6.36))<2.915:
		ui.hint="E    Climate and lighting"
		context="plant"
		return
	var forward=-player.basis.z
	var closest=1.84
	var cell=Vector3i((p/3.0).floor())
	for offset in _nearby:
		for pair in benches.get(cell+offset,[]):
			if not pair[3].visible:continue
			var dv=pair[0]-p
			if dv.length_squared()>3.37 or absf(dv.y)>.69:continue
			# On arrival the inlay fades before the visitor turns round.
			# Hold their exact seat as the action while they are beside it.
			if chosen_seat!=Vector3.INF and dv.length_squared()<1.035 and pair[0].is_equal_approx(chosen_seat):
				subject=pair
				context="seat"
				ui.hint="E    Sit"+pair[4]
				return
			var dot=dv.normalized().dot(forward)
			if dot<.33:continue
			var score=dv.length()+(1-dot)*.52
			if score<closest:
				closest=score
				subject=pair
				context="seat"
				ui.hint="E    Sit"+pair[4]

	if context=="" and where=="goetheanum":
		var exhibit=study.target()
		if exhibit!="":
			context="study"
			subject=exhibit
			ui.hint="E    "+("Study the elm sculpture" if exhibit=="group" else "Explore the First Goetheanum")

var _nearby=[]
func _index_seats():
	for i in [-1,0,1]:
		for j in [-1,0,1]:
			for k in [-1,0,1]:_nearby.append(Vector3i(i,j,k))
	for b in site.parts.values():
		if b.seats.is_empty():continue
		var labels=b.get_meta("seat_labels",[])
		for i in b.seats.size():
			var pair=b.seats[i]
			var world=b.to_global(pair[0])
			var key=Vector3i((world/3.0).floor())
			if not benches.has(key):benches[key]=[]
			var swivel=pair[2] if pair.size()>2 and pair[2] is Node3D else null
			var title="   ·   "+labels[i] if i<labels.size() else ("   ·   Swivel chair" if swivel else "")
			benches[key].append([world,b.basis*pair[1],swivel,b,title])

func _physics_process(dt):
	if not loaded:return
	services.tick(dt)
	facilities.tick(dt)
	recovery.tick(self,dt)
	var p=player.position
	var can_move=focused and ui.page=="" and not work.active and not study.active and not (identity and identity.tailoring())
	var carry=false
	var motor=0.0
	for lift in site.lifts:
		var last_phase=lift.phase
		if motion.tick_lift(lift,dt) and lift.position.distance_to(Vector3(p.x,0,p.z))<7:audio.play("lift")
		if lift.phase!=last_phase:cooldown=0.
		if lift.passenger:
			carry=true
			motor=absf(lift.speed)*.138
	if motion.tick_train(dt,can_move) and site.train.car.global_position.distance_to(p)<10:
		audio.play("lift",.81)
		ui.alert(P.STATIONS[site.train.station]+"   ·   Doors opening",1.74)
		cooldown=0
	if site.train.driver or site.train.aboard:
		carry=true
		motor=site.train.speed/16
	audio.motion(motor,dt)
	audio.atmosphere(dt,site,p)
	player.walk(dt,can_move and not site.train.driver,pending_jump,carry)
	pending_jump=false
	if identity:identity.tick(dt)
	if visitors:visitors.tick(dt)
	p=player.position
	var gate_state=site.check_phase
	if motion.scan(dt,p):audio.play("verify")
	if gate_state!="scan" and site.check_phase=="scan":audio.play("sweep",1.0,-11.)
	for door in site.doors:
		if not motion.tick_door(door,dt,p):continue
		if door.target!=door.sound_open:
			door.sound_open=door.target
			if door.distance(p)<5:audio.play("open",1.12 if door.target else .97)
	for door in [site.first,site.last]:
		if door.target!=door.sound_open:
			door.sound_open=door.target
			if door.distance(p)<7:audio.play("open")
	motion.tick(dt)
	programme.tick(dt)
	cooldown-=dt
	lights_tick-=dt
	if cooldown<=0 or p.distance_to(old_position)>.839:
		old_position=p
		cooldown=.094
		where=site.plan.location(p)
		information.enter(where)
		site.cull(p)
		_context(p)
	if lights_tick<=0:
		site.update_environment(maxf(dt,.098-lights_tick),p,dt)
		lights_tick=.098
	else:site.fade_lights(dt)
	if chosen_seat!=Vector3.INF and route.target=="" and p.distance_squared_to(chosen_seat)>7.:chosen_seat=Vector3.INF
	if not carry and route.refresh(dt,p):
		ui.alert("Destination reached")
		audio.play("verify")
	if route.has_method("tick"):route.tick(dt,p)
	elif carry:
		route.trail.visible=false
		route.goal_marker.visible=false
