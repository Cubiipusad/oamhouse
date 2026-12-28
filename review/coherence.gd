extends SceneTree
## Evaluate access from actual walkable space, using the visitor capsule,
## a connected floor search, and real E prompts. The doorway-to-doorway
## checks in the navigation review only cover the centre of the route.
const P=preload("res://plan.gd")
const BINS=preload("res://district.gd")
var pitch=.185
var h
var s
var direct:PhysicsDirectSpaceState3D
var test_body=PhysicsShapeQueryParameters3D.new()
var beam=PhysicsRayQueryParameters3D.new()
var start
var accessible={}
var failures=0
var checked=0
var points_tested=0
var seats_checked=0
var report=[]

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	h.set_physics_process(false)
	s=h.site
	var body=CapsuleShape3D.new()
	body.height=h.player.HEIGHT
	body.radius=.315
	test_body.shape=body
	test_body.exclude=[h.player.get_rid()]
	beam.exclude=[h.player.get_rid()]
	for d in s.doors:d.park_open()
	for i in 3:await physics_frame
	direct=h.get_world_3d().direct_space_state
	var selected=OS.get_cmdline_user_args()
	var todo=BINS.ROOMS.keys() if selected.size()==0 else Array(selected)
	for id in todo:
		_room(id)
	print("Rooms   ",todo.size(),"   floor samples   ",points_tested,"   seats   ",seats_checked,"   verified approaches   ",checked,"   failures   ",failures)
	var f=FileAccess.open("user://coherence.txt",FileAccess.WRITE)
	for row in report:f.store_line(row)
	f.close()
	quit(0 if failures==0 else 1)

func _check(ok,note):
	checked+=1
	if ok:return
	failures+=1
	print("FAIL ",note)
	report.append(note)

func _ray(a,b):
	beam.from=a
	beam.to=b
	return direct.intersect_ray(beam)

func _mesh(id):
	pitch=.06 if id in ["cinema","chapel"] else .185
	var room=s.plan.rooms[id]
	var cells={}
	var radius=Vector2i(floori(room.size.x*.5/pitch),floori(room.size.z*.5/pitch))
	for z in range(-radius.y,radius.y+1):
		for x in range(-radius.x,radius.x+1):
			var foot:Vector3=room.xf*Vector3(x*pitch,0,z*pitch)
			points_tested+=1
			if not BINS.contains(id,foot):continue
			var hit=_ray(foot+Vector3.UP*1.399,foot-Vector3.UP*.149)
			if hit.is_empty() or hit.normal.y<.78:continue
			foot.y=hit.position.y+.007
			test_body.transform=Transform3D(Basis.IDENTITY,foot+Vector3.UP*.947)
			if direct.intersect_shape(test_body,1).size()>0:continue
			cells[Vector2i(x,z)]=foot
	accessible.clear()
	var best=INF
	start=Vector2i.ZERO
	for key in cells:
		var d=cells[key].distance_squared_to(room.goal)
		if d>=best:continue
		best=d
		start=key
	if cells.is_empty():
		_check(false,id+" empty")
		return
	_check(best<1.,id+" blocked destination "+str(room.goal))
	var queue=[start]
	accessible[start]=cells[start]
	var i=0
	while i<queue.size():
		var p=queue[i]
		i+=1
		for v in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var q=p+v
			if accessible.has(q) or not cells.has(q):continue
			if absf(cells[q].y-cells[p].y)>.195:continue
			accessible[q]=cells[q]
			queue.append(q)
	var stranded=0
	for key in cells:
		if not accessible.has(key) and absf(cells[key].y-room.xf.origin.y)<.08:stranded+=1
	var line="%s   %.1f m2 walked   %.1f m2 isolated   %d seats"%[id,accessible.size()*pitch*pitch,stranded*pitch*pitch,s.parts[id].seats.size()]
	print(line)
	report.append(line)

func _approach(id,p,action="seat",station=-1):
	var best=[]
	var statuses={}
	var loc=s.parts[id].to_local(p)
	var centre=Vector2i(roundi(loc.x/pitch),roundi(loc.z/pitch))
	var reach=ceili(1.84/pitch)
	for z in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var k=centre+Vector2i(x,z)
			if not accessible.has(k):continue
			var a=accessible[k]
			var d=a.distance_squared_to(p)
			if d>3.37 or absf(a.y-p.y)>.69:continue
			best.append([absf(d-.87),a])
	best.sort_custom(func(a,z):return a[0]<z[0])
	for pair in best:
		var a:Vector3=pair[1]
		if action=="seat" and not _ray(a+Vector3.UP*1.661,p+Vector3.UP*1.071).is_empty():
			statuses["occluded"]=true
			continue
		h.player.position=a
		var direction=a.direction_to(p)
		h.player.rotation.y=atan2(-direction.x,-direction.z)
		h._context(a)
		var current=h.context
		if action=="seat" and current=="seat" and h.subject[0].distance_squared_to(p)<.001:return true
		if current=="facility":
			var control=h.facilities.control
			if control==action and (station<0 or h.facilities.station==station):return true
			current=control
		if current==action and current!="seat":return true
		if current=="door":current=h.subject.title
		statuses[current]=true
	_check(false,str(id," ",action," local ",loc.snapped(Vector3.ONE*.01),"  ",best.size()," reachable guesses. Prompts ",statuses.keys()))
	return false

func _room(id):
	h.where=id
	var room=s.parts[id]
	s.cull(s.plan.rooms[id].goal)
	_mesh(id)
	for seat in room.seats:
		seats_checked+=1
		if _approach(id,room.to_global(seat[0])):checked+=1
	for key in ["comm_button","ops_point","locker_point","staff_forms","info_point","bar","briefing","cinema_console","course_pickup","purification_point"]:
		if not room.has_meta(key):continue
		var use={"comm_button":"advance","ops_point":"security","locker_point":"locker","staff_forms":"forms","info_point":"information","bar":"tea","briefing":"map","cinema_console":"cinema","course_pickup":"packet","purification_point":"water"}[key]
		if _approach(id,room.to_global(room.get_meta(key)),use):checked+=1
	if id=="staffhub":
		var list=room.get_meta("staff_points")
		for i in list.size():
			if _approach(id,room.to_global(list[i]),"record",i):checked+=1
	if id=="commons":
		if _approach(id,room.to_global(room.get_meta("partition").switchpoint),"partition"):checked+=1
