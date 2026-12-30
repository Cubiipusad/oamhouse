extends Node3D
## Direction lights are world objects attached to an immutable network of real channels.
## 'points' is the remaining walk for the handset; 'trail' is the longer, fixed light
## circuit. Moving one's head or walking across the hall cannot drag the metalwork.
const P=preload("res://plan.gd")
const Aisles=preload("res://aisles.gd")
const Lens=preload("res://inlay.gd")
const Network=preload("res://inlay_network.gd")
const Circuit=preload("res://inlay_light.gd")
var campus
var plan
var network=Network.new()
var graph
var names={}
var labels={}
var target=""
var instruction=""
var distance=0.0
var trail
var goal_marker
var points=PackedVector3Array()
var route=[]
var lit=[]
var reroute=0.0
var cache={}
var active_lift=-1
var active_stop=-1
var prefer_stairs=false:
	set(value):
		if value!=prefer_stairs:
			prefer_stairs=value
			course.clear()
			reroute=0.
var previous=Vector3(0,-10,0)
var paused=false
var course=PackedVector3Array()
var next_leg=""

func attach(site):
	campus=site
	plan=campus.plan
	network.install(plan)
	graph=network.graph
	names=network.names
	labels=network.labels
	trail=Circuit.new()
	add_child(trail)
	trail.install(site)
	goal_marker=trail.finish

# The network carries only the fixed, world-space course. Remote guides
# never become a local destination, map selection, or outbound update.
func share_path(peer:int,points:PackedVector3Array):
	if trail:trail.share_path(peer,points)

func share_batch(changes:Dictionary):
	if trail:trail.share_batch(changes)

func clear_shared():
	if trail:trail.clear_shared()

func _reset():
	instruction=""
	active_lift=-1
	active_stop=-1
	distance=0.
	points.clear()
	route.clear()
	lit.clear()
	course.clear()
	next_leg=""

func set_destination(id):
	reroute=0.
	_reset()
	target=id
	if trail:trail.clear()

func _add(p):
	if points.size()>0 and points[-1].distance_to(p)<.012:return
	points.append(p)

func _both(p):
	_add(p)
	Lens.append(lit,p)

func tick(_dt,p):
	if target=="":return
	var carrying=campus.train.aboard or campus.train.driver
	for lift in campus.lifts:
		if lift.passenger:carrying=true
	if carrying!=paused:
		paused=carrying
		if paused:
			# A shaft and a track have no walking surface. Relight the next
			# fixed circuit once the doors open at the actual arrival floor.
			trail.clear()
			points.clear()
			course.clear()
			reroute=0.
		else:refresh(1.,p)
	if not paused:trail.follow(p)

func _grid_exit(id,from:Vector3,to:Vector3):
	# Static plan projection lets the trail turn around desks and seating islands on the way out.
	var b=campus.parts[id]
	var unit=.42 if id=="court" else .32
	if not cache.has(id):
		var grid=AStarGrid2D.new()
		var half=Vector2i(ceili(b.w/(2*unit)),ceili(b.d/(2*unit)))
		var origin=-half
		if id=="gardens":origin.y=-2*half.y
		elif id=="court":origin=Vector2i(floori(P.Estate.WEST/unit),floori(P.Estate.NORTH/unit))
		elif id=="atrium":origin.y=floori(-36.5/unit)
		grid.region=Rect2i(origin,half*2+Vector2i.ONE)
		grid.cell_size=Vector2.ONE*unit
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var obstacles=b.shell.get_children()
		if id=="court":
			obstacles.append_array(campus.parts.grounds.shell.get_children())
			obstacles.append_array(campus.parts.perimeter.shell.get_children())
			# Glazed interiors and the theatre cannot be used as a garden shortcut.
			for bounds in P.Estate.FOOTPRINT:
				var lo=Vector2i(ceili((bounds[0]-.326)/unit),ceili((bounds[1]-.326)/unit))
				var hi=Vector2i(floori((bounds[2]+.326)/unit),floori((bounds[3]+.326)/unit))
				grid.fill_solid_region(Rect2i(lo,hi-lo+Vector2i.ONE),true)
		for c in obstacles:
			var o:Vector3=c.position
			var ext:Vector3=c.shape.get_debug_mesh().get_aabb().size*.5
			if o.y+ext.y<.14 or o.y-ext.y>1.6:continue
			var box=ext+Vector3(.335,0,.335)
			if absf(c.basis.y.y)>.9999 and (absf(c.basis.x.x)>.9999 or absf(c.basis.x.z)>.9999):
				var e=box if absf(c.basis.x.x)>.9999 else Vector3(box.z,box.y,box.x)
				var lo=Vector2i(ceili((o.x-e.x)/unit),ceili((o.z-e.z)/unit))
				var hi=Vector2i(floori((o.x+e.x)/unit),floori((o.z+e.z)/unit))
				grid.fill_solid_region(Rect2i(lo,hi-lo+Vector2i.ONE),true)
				continue
			var bound=Vector2((absf(c.basis.x.x)*box.x+absf(c.basis.z.x)*box.z),(absf(c.basis.x.z)*box.x+absf(c.basis.z.z)*box.z))
			for x in range(floori((o.x-bound.x)/unit),ceili((o.x+bound.x)/unit)+1):
				for z in range(floori((o.z-bound.y)/unit),ceili((o.z+bound.y)/unit)+1):
					var v=c.basis.inverse()*(Vector3(x*unit,o.y,z*unit)-o)
					if absf(v.x)<box.x and absf(v.z)<box.z and grid.is_in_bounds(x,z):grid.set_point_solid(Vector2i(x,z))
		cache[id]=grid
	var a=b.to_local(from)
	var e=b.to_local(to)
	var grid=cache[id]
	var start=Vector2i(roundi(a.x/unit),roundi(a.z/unit))
	var end=Vector2i(roundi(e.x/unit),roundi(e.z/unit))
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(end):return
	var reset=grid.is_point_solid(end)
	grid.set_point_solid(end,false)
	var line=grid.get_point_path(start,end,true)
	grid.set_point_solid(end,reset)
	for j in range(1,line.size()-1):
		if (line[j+1]-line[j]).is_equal_approx(line[j]-line[j-1]):continue
		_add(b.to_global(Vector3(line[j].x,0,line[j].y)))


func _audience(p:Vector3,inside:bool):
	var b=campus.parts.keynote
	var local=b.to_local(p)
	var goal="exit"
	var entry=b.to_local(plan.goal("keynote"))
	# Only the opening itself is already on the way out. Ticketing and the
	# cloakroom return all the way to the same rear wall as the doorway.
	if not inside and local.z>=entry.z and local.y<.3 and absf(local.x)<=2.692:
		_add(p)
		return
	if inside:
		var sub=target.get_slice("/",1)
		goal=sub if sub.begins_with("seat_") else P.SUITES.keynote[int(sub)][4]
	var desk=b.get_meta("theatre") if b.has_meta("theatre") else null
	var cart=desk.travel.point if desk and desk.staging_index==1 else Vector2.INF
	var line=Aisles.auditorium(local,goal,cart)
	if line.is_empty():return
	if not inside and line[-1].distance_to(entry)<.21:line[-1]=entry
	for q in line:_add(b.to_global(q))
	for q in Aisles.Hall.illuminated_path(line):
		Lens.append(lit,b.to_global(q))

func _approach(p:Vector3,where:String,id:String):
	if where=="keynote":
		_audience(p,id=="keynote" and "/" in target)
		return plan.goal("keynote")
	if where in ["ceremony","sanctum"]:
		var b=campus.parts[where]
		var local=b.to_local(p)
		var line=Aisles.ceremonial(local,where=="sanctum")
		for v in line:_add(b.to_global(v))
		return points[-1] if points else p
	if where=="goetheanum" and p.z< -24.28:
		if id==where and p.z>plan.goal(id).z:
			Lens.append(lit,network.point("out4"))
			Lens.append(lit,plan.goal(id))
		var b=campus.parts.goetheanum
		_add(p)
		if b.has_meta("builder"):
			for v in b.get_meta("builder").egress(b.to_local(p),id==where):
				_add(b.to_global(v))
		if id!=where and points[-1].z< -25.:
			_add(b.to_global(Vector3(0.,0.,-2.)))
		return points[-1]
	return p

func _approach_grid(where,p,dock):
	if p.distance_to(dock)<.69:return
	var room=where in plan.rooms and where!="keynote"
	var yard=where in ["court","gardens","atrium"]
	if not room and not yard:return
	if yard and absf(p.y)>.21:return
	var a=Vector3(p.x,plan.rooms[where].xf.origin.y if room else 0.,p.z)
	if absf(dock.y-a.y)>.25:return
	_add(a)
	_grid_exit(where,a,dock)

func _first_segment(solution):
	var path=solution[0]
	var edge=solution[1]
	var on=solution[2]
	var at=solution[3]
	var forward=path[0]==edge.b
	var line=edge.line
	_add(on)
	if forward:
		for i in range(floori(at)+1,line.size()):_add(line[i])
	else:
		for i in range(ceili(at)-1,-1,-1):_add(line[i])
	# The first lit section begins at a real joint, never at a camera coordinate.
	var d=network.point(path[0]).distance_to(on)
	if d>.105:
		var profile=edge.line
		if not forward:
			profile=profile.duplicate()
			profile.reverse()
		for v in profile:Lens.append(lit,v)
	else:Lens.append(lit,network.point(path[0]))

func _ordinary(edge,forward):
	var line=edge.line
	if not forward:
		line=line.duplicate()
		line.reverse()
	for q in line:_both(q)

func _rail_leg(p,path,index):
	var key=labels[path[index]]
	var station=int(key.right(1))
	var end=index+1
	while end+1<path.size() and labels[path[end+1]].begins_with("stop"):end+=1
	active_stop=int(labels[path[end]].right(1))
	var train=campus.train
	var msg=P.STATIONS[active_stop]
	var direction=signi(active_stop-station)
	instruction="Garden line   ·   "+msg
	if train.station==station and train.phase in ["idle","open"]:
		var door=network.docks[station]
		if train.inside(p):
			points.clear()
			_add(Vector3(p.x,-10.8,p.z))
			_add(Vector3(door.x+direction*2.713,-10.8,12.778))
			instruction="R  then  "+str(active_stop+1)+"   ·   "+msg
		else:
			_both(door)
			if p.distance_to(door)<6.23:instruction="Board for "+msg+"   ·   R inside"
	elif p.distance_to(network.point(key))<4.01:
		instruction="Call train   ·   "+msg if train.phase=="idle" else "Train approaching" if train.target==station else "Train in motion"

func _lift_leg(p,edge,index):
	active_lift=edge.lift
	_lift_prompt(p,network.point(index))

func _lift_prompt(p,q):
	var car=campus.lifts[active_lift]
	var floor_number=plan.floor_for(target)
	var level=P.near_level(q.y)
	var code="Lift "+car.code
	var mark="Level "+P.CODES[floor_number]
	instruction=code+"   ·   "+mark
	if car.inside(p) or (absf(q.x-p.x)<1.47 and car.near(p)):
		if car.inside(p):
			instruction=code+"   ·   Step clear of doors" if car.cabin.to_local(p).z<.799 else code+"   ·   Press "+P.CODES[floor_number]+" for "+P.NAMES[floor_number]
		elif car.phase!="idle":instruction=code+"   ·   Wait for doors"
		elif car.level==level:instruction=code+"   ·   Step inside"
		else:instruction="E   ·   Call "+code

func _distance():
	distance=0.
	for j in range(1,points.size()):distance+=points[j-1].distance_to(points[j])

func _finish():
	course=points.duplicate()
	next_leg=instruction
	_distance()
	trail.render(lit)
	trail.follow(previous)

func _stair_hint(where):
	var ahead=0.
	for j in range(1,points.size()):
		var a=points[j-1]
		var b=points[j]
		if absf(a.y-b.y)>.025 and Lens.stair(a,b,plan.rooms.keynote):
			var direction="Up" if b.y>a.y else "Down"
			if where=="stairs":return "West stair   ·   "+direction+" to "+P.CODES[plan.floor_for(target)]
			if where=="keynote":return direction+" to the next landing"
			if where in ["atrium","gallery"]:return "Atrium stair   ·   "+direction
			if where in ["gardens","goetheanum"]:return direction+" the stairs   ·   "+(P.title(where) if b.y>a.y else "Garden line")
			return direction+" the stairs"
		ahead+=a.distance_to(b)
		if ahead>3.5:break
	return ""

func _orient(where):
	instruction=next_leg
	if active_lift>=0 and not course.is_empty():_lift_prompt(previous,course[-1])
	var way=_stair_hint(where)
	if way:instruction=way
	elif where=="security":
		instruction="Cleared   ·   Continue" if campus.check_phase=="open" else "Wait for green"
	elif where=="goetheanum" and previous.z< -24.28 and target!="goetheanum":
		instruction="Follow the central aisle to the foyer"
	elif where=="keynote" and target.begins_with("keynote/seat_"):
		instruction="Follow the lit aisle to your row"

func _beside_pair(a:Vector3,b:Vector3,p:Vector3,where:String):
	# Each pair belongs to one clear aisle. Walking between them or to
	# the opposite edge does not constitute a detour. Preserve the selected
	# side right up to the junction, but never extend it past a doorway.
	if absf(p.y-a.y)>.99 or absf(a.y-b.y)>.014:return false
	if absf(a.z-b.z)<.001 and absf(absf(a.z)-Network.L)<.001:
		return where in ["east","west","stairs"] and absf(p.z)<=3.01 and p.x>=minf(a.x,b.x)-.24 and p.x<=maxf(a.x,b.x)+.24
	if absf(a.x-b.x)>.001 or absf(a.x)>1.33 or p.z<minf(a.z,b.z)-.24 or p.z>maxf(a.z,b.z)+.24:return false
	if absf(absf(a.x)-Network.L)<.001 and p.z<0.:
		return where in ["east","west","atrium","gallery","reception"] and absf(p.x)<2.74
	return absf(absf(a.x)-Network.A)<.001 and where in ["entrance","security","reception"] and absf(p.x)<2.11

func _follow(p,where):
	# A moving visitor chooses a new circuit only on a genuine detour. In a
	# doorway, the zone label may change metres before the next junction.
	# Keep the selected route there, and project progress onto its exact shape.
	if course.size()<2:return false
	if active_stop>=0 and course[-1].distance_to(p)<6.85:return false
	var best=INF
	var index=-1
	var near=Vector3.ZERO
	for i in range(1,course.size()):
		var a=course[i-1]
		var b=course[i]
		var q=Geometry3D.get_closest_point_to_segment(p,a,b)
		# Keep a short jump on the same storey, with a stronger vertical
		# preference once above the apex of an ordinary stride.
		var delta=p-q
		delta.y+=signf(delta.y)*1.7*maxf(0.,absf(delta.y)-.82)
		var rank=delta.length_squared()
		if rank>best+.0001:continue
		if rank>2.87 and not _beside_pair(a,b,p,where):continue
		if rank<best+.0001:
			best=rank
			near=q
			index=i
	if index<0:return false
	points.clear()
	_add(near)
	for i in range(index,course.size()):_add(course[i])
	_distance()
	_orient(where)
	return true

func refresh(dt,p):
	if not target:return false
	reroute-=dt
	if reroute>0 and previous.distance_squared_to(p)<1.92:return false
	previous=p
	if target=="stairs":target="stairs/"+str(P.near_level(p.y))
	var where=plan.location(p)
	var id=target.get_slice("/",0)
	var detail=id!=target
	var goal=plan.goal(target)
	var service=id in ["guard","tea"] or (id in plan.rooms and plan.rooms[id].get("precise_goal",false))
	var seat=target.begins_with("keynote/seat_")
	# Neighbouring seat centres are only 63.4 cm apart. Use a smaller
	# arrival zone and check it more often during the last couple of metres.
	var threshold=.303 if seat else (.915 if detail or service else 1.74)
	var allowed=where==id or id not in plan.rooms
	var in_room=where==target and where in plan.rooms and not service
	var on_platform=target=="train" and where=="train" and p.z>8.
	var in_garden=where=="gardens" and target=="gardens" and p.z< -23.
	if in_room or on_platform or in_garden or (allowed and p.distance_to(goal)<threshold):
		set_destination("")
		return true
	reroute=.049 if seat and p.distance_squared_to(goal)<7.84 else .21
	if _follow(p,where):return false
	_reset()
	var position_on_floor=_approach(p,where,id)
	if where==id and (id=="keynote" or (id=="goetheanum" and p.z< -24.28)):
		_add(goal)
		_finish()
		_orient(where)
		return false
	var solution=network.solve(position_on_floor,where,target,prefer_stairs)
	if not solution:
		trail.clear()
		instruction="Return to a marked aisle"
		return false
	var path=solution[0]
	_approach_grid(where,position_on_floor,solution[2])
	_first_segment(solution)
	var reached=true
	for j in path.size():
		var a=path[j]
		route.append(labels[a])
		_add(network.point(a))
		if j+1==path.size():break
		var edge=network.lookup[network.joint(a,path[j+1])]
		if edge.zone=="lift":
			_lift_leg(p,edge,a)
			reached=false
			break
		if edge.zone=="train":
			_rail_leg(p,path,j)
			reached=false
			break
		_ordinary(edge,a==edge.a)
	if reached and id=="keynote" and detail:
		_audience(network.point(path[-1]),true)
		_add(goal)
	_finish()
	_orient(where)
	return false
