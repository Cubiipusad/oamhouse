extends SceneTree
## Check optical continuity while a person drifts between parallel inlays,
## crosses a door or joins an aisle off centre. Includes every seat in the hall.
## godot --headless --fixed-fps 60 --script review/navigation_follow.gd
const Site=preload("res://campus.gd")
const Nav=preload("res://guidance.gd")
const Hall=preload("res://rooms/halls_routes.gd")
const Lane=preload("res://detail.gd").LANE
var site
var nav
var trial=0
var failures=0
var seats=0

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func _check(ok,label):
	trial+=1
	if not ok:
		failures+=1
		if failures<=24:print("FAILED ",label)

func _aisle(row:int,seat:int):
	var goal=Hall.seat_target(row,seat)
	var destination="seat_%d_%d"%[row,seat]
	var start=Vector3(-.71,0,48.621) if seat%2==0 else Vector3(.49,0,43.623)
	var line=Hall.illuminated_path(Hall.auditorium(start,destination))
	_check(line[-1].distance_to(goal)<.064,destination+" lost its seat")
	_check(absf(line.front().x)<.005 and line.front().z>=Hall.FOOT,destination+" left the central floor light in the foyer")
	var foot=Vector3(0.,0.,Hall.FOOT)
	var head=Vector3(0.,Hall.DECK,Hall.DOWN)
	_check(line.size()>2 and line[1].distance_to(foot)<.015 and line[2].distance_to(head)<.015,destination+" did not break across the full stair")
	for i in range(3,line.size()):
		var a=line[i-1]
		var b=line[i]
		if a.z<=Hall.AISLE+.049 or a.y>Hall.DECK+.038:break
		if absf(a.x)+absf(b.x)>0.0001 and absf(a.z-b.z)>.01:
			_check(false,destination+" has a diagonal across the stalls inlays at "+str(a)+" to "+str(b))
			break
	seats+=1

func _connector(p,dest,expected):
	nav.set_destination(dest)
	nav.refresh(1.,p)
	var tag=str(p," to ",dest)
	for v in expected:
		var connected=false
		for strip in nav.trail.lit:
			var offset=v-strip.begin
			var mark=offset.dot(strip.axis)
			if strip.radius>0.:
				if absf(offset.length()-strip.radius)>.004:continue
				mark=fposmod(strip.axis.signed_angle_to(offset,Vector3.UP),TAU)*strip.radius
			elif (offset-strip.axis*mark).length()>.024:continue
			for span in strip.ranges:
				if mark>=span.x-.0001 and mark<=span.y+.0001:
					connected=true
					break
			if connected:break
		_check(connected,tag+" no powered insert at "+str(v))

func _drift():
	# Cross the concourse centre line repeatedly, including two short jumps.
	# A fixed circuit must not disappear and reappear on alternate sides.
	nav.set_destination("keynote/seat_36_17")
	var origin=Vector3(23,.008,.01)
	nav.refresh(1.,origin)
	var revision=nav.trail.changed
	var trail=nav.trail
	var was=trail.phase
	var start=trail.progress
	var total=0.
	var seamless=true
	var recent=true
	for i in 720:
		var height=maxf(0.,.873-13.*pow((i%279-120)/60.,2))
		var p=Vector3(23.+i*.069,height,1.07*sin(i*.031))
		nav.refresh(1./60.,p)
		nav.tick(1./60.,p)
		nav.trail._tick(1./60.)
		var step=fposmod(trail.phase-was,trail.SPACING)
		if step<trail.SPEED/60.-.001 or step>.198:seamless=false
		total+=step
		was=trail.phase
		for lamp in trail.pools:
			if lamp.visible and lamp.position.x<p.x-7.1:recent=false
	_check(nav.trail.changed==revision,"Switching sides through corridor displaced the inlay %d times"%(nav.trail.changed-revision))
	_check(nav.trail.visible and nav.target=="keynote/seat_36_17","Destination lost in the corridor")
	_check(seamless and absf(total-12.*trail.SPEED-(trail.progress-start))<.15,"Broken pulse phase while moving")
	_check(recent and trail.progress-start>49.,"Spent lights left behind a runner")
	for band in trail.lit:
		_check(absf(band.lens.get_shader_parameter("traveller")-(trail.length-trail.progress))<.002,"A section is on a different lighting clock")
	var phase=trail.phase
	for i in 30:
		var p=Vector3(72.6-i*.072,0,Lane)
		nav.refresh(1./60.,p)
		nav.tick(1./60.,p)
		nav.trail._tick(1./60.)
		_check(fposmod(trail.phase-phase,trail.SPACING)>=trail.SPEED/60.-.001,"A pulse changed direction on a backwards step")
		phase=trail.phase
	# A real detour still needs a different aisle.
	var p=site.plan.goal("atrium")
	nav.refresh(1.,p)
	_check(nav.trail.changed>revision and nav.trail.length>60.,"Genuine detour did not reroute")

func _doors():
	for id in ["library","waiting1","class1","office1","sanctum","board"]:
		var r=site.plan.rooms[id]
		var p=r.door-Vector3(0.,0.,r.side*1.783)+Vector3(5.,0.,0.)
		nav.set_destination(id)
		nav.refresh(1.,p)
		# The installed corridor strip stops at the turn. Bare door sills
		# continue to appear in the walk directions, without a floating spur.
		var end=r.door+Vector3(0.,0.,r.side*Lane-r.door.z)
		var nearest=INF
		for part in nav.trail.personal.pieces:
			var strip=part.channel
			var a=strip.begin+strip.axis*part.s
			var b=strip.begin+strip.axis*part.t
			nearest=minf(nearest,end.distance_to(Geometry3D.get_closest_point_to_segment(end,a,b)))
		_check(nearest<.02,"Corridor not lit up to the door turn at "+id)
		_check(nav.trail.personal.spans[-1].y<nav.trail.length-1.,"Route over bare sill at "+id)

func _foyer(xf,side):
	# The side salons run all the way back to the wall with the main doors.
	# Leaving from there must lead around the wall and into the cross aisle.
	for destination in ["library","keynote/seat_28_11"]:
		var p=xf*Vector3(side*18.89,.014,49.03)
		var z=47.65 if destination=="library" else 41.31
		_connector(p,destination,[xf*Vector3(0.,0.,z)])
		var link=false
		for q in nav.trail.polyline:
			var local=xf.inverse()*q
			if absf(local.x)<.01 and absf(local.z-Hall.FOYER_LINK)<.01 and local.y>.013:link=true
		_check(link,"Floor guide buried under the side salon at "+str(p)+" for "+destination)
	_connector(xf*Vector3(side*4.62,0.,46.32),"keynote/seat_27_7",[xf*Vector3(0,0,42.26)])
	# Call for guidance midway up a side flight as well as in the centre.
	# A cut across the rounded ends of the handrail would trap the player.
	for z in [Hall.DOWN-.45,Hall.DOWN+1.,Hall.FOOT-.35,Hall.FOOT+.298,Hall.FOOT+2.]:
		var x=side*4.367
		var start=Vector3(x,Hall.floor_y(x,z),z)
		for dest in ["exit","seat_28_11","seat_42_13"]:
			var path=Hall.auditorium(start,dest)
			for rail in [Vector2(side*2.192,Hall.DOWN-.052),Vector2(side*2.192,Hall.FOOT-.022)]:
				var offset=INF
				for k in range(1,path.size()):
					var a=Vector2(path[k-1].x,path[k-1].z)
					var b=Vector2(path[k].x,path[k].z)
					if a.distance_squared_to(b)<.00001:continue
					offset=minf(offset,rail.distance_to(Geometry2D.get_closest_point_to_segment(rail,a,b)))
				_check(offset>.426,"Handrail clearance "+str(offset)+" on "+str(start)+" → "+dest)

func run():
	site=Site.new()
	root.add_child(site)
	site.assemble()
	nav=Nav.new()
	root.add_child(nav)
	nav.attach(site)
	await process_frame
	var b=site.parts.keynote
	var xf=b.global_transform
	var insert=[]
	for z in [41.2,46.,49.,49.861,50.119,51.21]:
		insert.append(xf*Vector3(0,0,z))
	_connector(Vector3(59,0,Lane),"keynote/seat_2_36",insert)
	_connector(xf*Vector3(.654,0,42.51),"library",insert.slice(1))
	_connector(xf*Vector3(-.76,0,49.638),"keynote/seat_56_15",insert.slice(0,3))
	for s in [-1.,1.]:
		_foyer(xf,s)
		var list=[]
		for z in [-10.331,-7.,-3.145,-3.08,-2.45,-1.55]:
			list.append(Vector3(Lane*s,6.52,z))
		_connector(Vector3(Lane*s,6.52,-12.),"office1" if s>0. else "class1",list)
		var curve=nav.network.GALLERY_TURN
		var center=Vector3(s*(nav.network.GALLERY_X-curve),6.52,nav.network.GALLERY_Z-curve)
		var turn=[center+Vector3(s,0,1).normalized()*curve,Vector3(7.*s,6.52,-12.)]
		_connector(Vector3(s*10.998,6.52,-19.),"lantern",turn)
	# The long metal pairs and office ring carry light, with the bare
	# path onward to desks and doors left untouched.
	for side in [-1.,1.]:
		var offset=.823*side
		for room in ["treasury","relations"]:
			var at=site.plan.rooms[room].xf
			var dest="treasury/3" if room=="treasury" else "relations/2"
			if side>0.:dest="treasury/4" if room=="treasury" else "relations/3"
			_connector(at*Vector3(offset,0,12.1),dest,[at*Vector3(offset,0,11.8),at*Vector3(offset,0,6.1),at*Vector3(offset,0,5.)])
		var office=site.plan.rooms.office.xf
		var point=Vector3(0,0,1.712)+Vector3(side,0,1.).normalized()*1.9915
		_connector(office*Vector3(0,0,7.1),"atlas" if side>0 else "apartment",[office*point])
	_doors()
	_drift()
	for row in range(1,Hall.ROWS_TOTAL+1):
		for seat in range(1,Hall.seat_count(row)+1):_aisle(row,seat)
	print("Checked ",seats," seat connections, ",trial," optical assertions, ",failures," failures.")
	quit(1 if failures else 0)
