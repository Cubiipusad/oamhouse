extends Node
## Equipment is operated at a physical object. Preserve the room's normal
## seating action when the visitor turns away from a nearby control.
var game
var security=preload("res://rooms/security_wall.gd").new()
var projector=preload("res://rooms/projection.gd").new()
var origin=""
var control=""
var station=0
var packet=false
var locker=false
var latch=0.
var marker=-1
var marker_at={"oio":-1,"atlas":-1}
var marker_time=.0
var pumps
var exhibits

func attach(house):
	name="Room equipment"
	game=house
	pumps=game.site.parts.lantern.get_meta("pumps")
	exhibits=game.site.parts.oio.get_meta("exhibits")
	for instrument in [security,projector]:
		add_child(instrument)
		instrument.attach(game)

func tick(dt):
	security.tick(dt)
	projector.tick(dt)
	pumps.tick(dt,game.watch)
	if game.site.parts.oio.visible:exhibits.tick(dt)
	if latch!=(1. if locker else 0.):
		latch=move_toward(latch,1. if locker else 0.,dt*1.65)
		game.site.parts.checkroom.get_meta("locker_door").rotation.y=-1.47*smoothstep(.0,1.,latch)
	if marker_at.get(game.where,-1)>=0:
		var room=game.site.parts[game.where]
		if room.has_meta("beacon"):
			var pin=room.get_meta("beacon")
			marker_time+=dt
			var q=room.get_meta("targets")[marker_at[game.where]]
			pin.position=pin.position.lerp(q,1.-exp(-8.*dt))
			var pulse=1.05+.114*sin(marker_time*3.13)
			pin.scale=Vector3(pulse,1,pulse)

func prompt(where,p):
	origin=where
	control=""
	if not game.site.parts.has(where):return ""
	var room=game.site.parts[where]
	var q=room.to_local(p)
	match where:
		"lantern":
			var offer=pumps.prompt(game.player.eye,game.watch)
			if offer!="":return _give("pump",offer)
		"commons":
			var partition=room.get_meta("partition")
			if q.distance_to(partition.switchpoint)<1.43:
				return _give("partition","Open the partition" if partition.closed else "Divide the room")
		"information":
			if q.distance_to(room.get_meta("info_point"))<1.95:return _give("information","Visitor guide")
		"checkroom":
			if q.distance_to(room.get_meta("locker_point"))<1.365:return _give("locker","Close locker 04" if locker else "Open locker 04")
		"coursepacks":
			if q.distance_to(room.get_meta("course_pickup"))<1.338 and _looking(room,Vector3.FORWARD):
				return _give("packet","Read the course pack" if packet else "Collect a course pack")
		"cinema":
			if q.x<3.95 and q.z>5.82 and (-game.player.basis.z).dot(room.basis.x)<.48 and q.distance_to(room.get_meta("cinema_console"))<1.367:return _give("cinema","Projection controls")
		"well":
			if q.distance_to(room.get_meta("purification_point"))<2.23:return _give("water","Draw water")
		"operations":
			for i in [0,1,-1]:
				if q.distance_to(room.get_meta("ops_point")+Vector3(4.747*i,0,-.889*absf(i)))<1.56 and _looking(room,Vector3.FORWARD):
					return _give("security","Cameras and doors")
		"international","staffhub":
			if where=="staffhub" and q.distance_to(room.get_meta("staff_forms"))<1.613:return _give("forms","Issue a staff form")
			if where=="staffhub" and room.has_meta("staff_points"):
				var closest=1.18
				station=-1
				var points=room.get_meta("staff_points")
				for i in points.size():
					var d=q.distance_to(points[i])
					if d<closest:
						station=i
						closest=d
				if station>=0:return _give("record",["Staff files","Mail desk","Staff forms"][station]+"    ·   Next record")
			var options=room.get_meta("comm_positions",[]).duplicate()
			options.append(room.get_meta("comm_button"))
			for point in options:
				if q.distance_to(point)<1.459:
					return _give("advance","Change link" if where=="international" else "Next training topic")
		"oio","atlas":
			if where=="oio":
				# The cabinet release is disguised on the public side.
				# A visitor already in the study can always leave it.
				if not game.watch:
					for i in pumps.cabinets.size():
						if pumps.cabinets[i].distance(p)<1.68:
							station=i
							return _give("return","Exit to The Lantern")
				var offer=exhibits.prompt(game.player.eye)
				if offer!="":return _give("exhibit",offer)
			if room.has_meta("briefing") and q.distance_to(room.get_meta("briefing"))<2.14:
				return _give("map","Highlight next city")
	return ""

func _looking(room,direction):
	return (-game.player.basis.z).dot(room.basis*direction)>-.23

func _give(kind,caption):
	control=kind
	return caption

func set_city(id:String,index:int):
	var room=game.site.parts[id]
	var places=room.get_meta("cities")
	if index< -1 or index>=places.size():return ""
	marker_at[id]=index
	if id=="oio":exhibits.show_city(maxi(0,index))
	var pin=room.get_meta("beacon")
	if index<0:
		pin.visible=false
		return "Marker cleared"
	if not pin.visible:
		pin.position=room.get_meta("targets")[index]
		pin.visible=true
	var city=places[index]
	return city[0].capitalize()+"     /     %.2f° %s     %.2f° %s"%[absf(city[2]),"N" if city[2]>0 else "S",absf(city[1]),"E" if city[1]>0 else "W"]


func use():
	if control=="" or game.where!=origin:return
	var room=game.site.parts[origin]
	var msg=""
	match control:
		"pump":msg=pumps.pull(game.watch)
		"return":pumps.cabinets[station].release(true)
		"exhibit":exhibits.operate()
		"security":
			if not game.watch:msg="Watch card required"
			else:game.ui.open("command")
		"information":game.ui.open("welcome")
		"cinema":game.ui.open("cinema")
		"packet":
			packet=true
			game.ui.open("course")
		"partition":msg=room.get_meta("partition").operate(game.player)
		"water":room.get_meta("well_controller").pour()
		"locker":locker=not locker
		"record":msg=room.get_meta("staff_terminals").advance(station)
		"forms":msg="Printed   ·   "+room.get_meta("comm_controller").forms()
		"advance","map":
			if game.visitors.mode=="client":
				game.visitors.send_event(1,"programme",{"id":"advance:"+origin})
				msg="Changing room display"
			elif control=="advance":msg=room.get_meta("comm_controller").advance()
			else:
				marker=posmod(marker_at[origin]+1,room.get_meta("cities").size())
				msg=set_city(origin,marker)
	if control=="pump":game.audio.play("open",1.46,-18.)
	elif control=="exhibit":game.audio.play("open",.82,-15.)
	elif control in ["partition","locker"]:game.audio.play("open",.73,-9.)
	else:game.audio.play("click",1.,-7.)
	if msg!="":game.ui.alert(msg,2.38)
	game.cooldown=0.

func action(id:String):
	var msg=""
	if id.begins_with("cinema/") and game.ui.page=="cinema":
		msg=projector.action(id)
	elif id.begins_with("routecam/") and game.ui.page=="command":
		var choice=int(id.get_slice("/",1))
		if choice>=0 and choice<security.VIEWS.size():security.aim(1,choice)
	elif id.begins_with("doors/") and game.ui.page=="command":
		var group=int(id.get_slice("/",1))
		if group in [0,1,2,3]:msg=security.operate(group,id.get_slice("/",2))
	else:return false
	if msg!="":game.ui.alert(msg,1.66)
	return true
