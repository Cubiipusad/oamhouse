extends "res://review/workstations.gd"
## Audit physical access separately from the click/type checks in workstations.gd.
## Test the same player capsule, floor, pitch limits, culling, E prompt and remote
## distance check used during play. Never force the room ID or the selected desk.
const Work=preload("res://workplace.gd")
# A missing registration has no marker to walk towards. Keep a minimum inventory
# independent of the registry, excluding passive monitors and CCTV feeds.
const MINIMUM={
	"reception":2,"assembly":1,"data":2,"files":1,"storage":1,"waiting1":3,"library":21,
	"study":2,"ceremony":3,"waiting2":7,"class":1,"press":5,"keynote":58,"class1":3,"class2":3,
	"training":1,"meeting1":1,"meeting2":1,"relations":15,"office1":1,"office2":2,"office":2,
	"lounge":2,"board":1,"treasury":20,"sanctum":3,"council":18,"guard":4,"tea":1,"bookshop":2,
	"apartment":1,"atlas":4,"commons":3,"cinema":3,"coursepacks":5,"breakout":2,"visiting":3,
	"information":2,"readyroom":1,"operations":15,"foundation":1,"oio":7,"estates":1,
	"international":16,"westdesk":6,"staffhub":19,"regalia":2,"music":2,
	"analysis":6
}
const START_PAGES={
	"keynote/console/01":"cameras","keynote/tablet/02":"cameras","keynote/console/03":"placement",
	"cinema/desk/02":"projector","board/desk/01":"list","meeting1/desk/01":"list",
	"meeting2/desk/01":"list","assembly/tablet/01":"list"
}
const PRESENTERS=[
	"keynote/lectern/01","keynote/console/01","keynote/console/02","keynote/console/03","keynote/tablet/02","keynote/tablet/07",
	"cinema/tablet/01","cinema/desk/01","cinema/desk/02","staffhub/tablet/03","training/desk/01",
	"class/desk/01","class1/desk/03","class2/desk/03","press/desk/01","assembly/tablet/01",
	"meeting1/desk/01","meeting2/desk/01","foundation/tablet/01","sanctum/tablet/03",
	"council/tablet/14","ceremony/tablet/03","board/desk/01"
]
var space
var capsule=PhysicsShapeQueryParameters3D.new()
var failed=[]
var why=""
var reached=0

func _floor_near(point):
	var ray=PhysicsRayQueryParameters3D.create(point-Vector3.UP*.35,point-Vector3.UP*2.08)
	ray.exclude=capsule.exclude
	var hit=space.intersect_ray(ray)
	if not hit or hit.normal.y<.75 or point.y-hit.position.y<.45:return Vector3.INF
	var feet=hit.position+Vector3.UP*.012
	capsule.transform=Transform3D(Basis.IDENTITY,feet+p.get_child(0).position)
	if not space.intersect_shape(capsule,1).is_empty():return Vector3.INF
	# A candidate should be approachable from at least one short stride away.
	for i in 8:
		var step=Vector3.FORWARD.rotated(Vector3.UP,i*PI*.25)*.46
		if p.test_move(Transform3D(Basis.IDENTITY,feet),step):continue
		ray.from=feet+step+Vector3.UP*.09
		ray.to=feet+step-Vector3.UP*.21
		if space.intersect_ray(ray):return feet
	return Vector3.INF

func _try_position(key,a,feet):
	if feet==Vector3.INF:return false
	var id=key.get_slice("/",0)
	var local=s.parts[id].to_local(feet)
	# Keep feet on walkable floors and daises. A chair seat can pass a downward floor ray.
	if local.y>.241 and id not in ["keynote","cinema","foundation"]:
		if not (id=="council" and local.z< -7. and absf(local.y-.648)<.045):return false
	if not h.information.in_reach(key,feet):return false
	var face=a.global_basis.z
	var eye=feet+Vector3.UP*p.EYE
	if face.dot(a.global_position.direction_to(eye))<.15:return false
	if absf(eye.direction_to(a.global_position).y)>sin(1.435):return false
	var ray=PhysicsRayQueryParameters3D.create(eye,a.global_position+face*.025)
	ray.exclude=capsule.exclude
	if space.intersect_ray(ray):
		why="obstructed sightline"
		return false
	p.position=feet
	aim_at(a.global_position)
	h.where=s.plan.location(feet)
	s.cull(feet)
	h._context(feet)
	if h.context!="work" or h.subject!=key:
		why="got "+h.context+" "+str(h.subject)+" in "+h.where
		return false
	return true

func _check_screen(key,a):
	var ray=PhysicsRayQueryParameters3D.new()
	ray.exclude=capsule.exclude
	press(KEY_E)
	w=h.work
	if not w.active or w.key!=key:
		failed.append("Cannot open "+key)
		w._release()
		return
	w._process(.02)
	if not w._ready_for_input or not w.lens.current:failed.append("Did not focus "+key)
	if key in PRESENTERS and w.screen.page!=START_PAGES.get(key,"room"):failed.append("Wrong presenter page "+key)
	if w.screen.purpose in ["lectern","production","projection"]:
		if not w.screen.stage.active:failed.append("No speaker console "+key)
		for control in ["go/Inbox","go/Write","go/Find","go/Archive","go/Notices"]:
			if w.screen.buttons.has(control):failed.append("Office control on stage "+key)
	if w.screen.purpose=="room" and not w.screen.buttons.has("go/Room"):failed.append("No room controls "+key)
	for pixel in [Vector2(.04,.04),Vector2(.96,.04),Vector2(.04,.96),Vector2(.96,.96)]:
		var q=(pixel-Vector2(.5,.5))*w.plane.mesh.size
		var point=w.plane.global_transform*Vector3(q.x,-q.y,0)
		var screen=w.lens.unproject_position(point)
		if w.pixel_at(screen).distance_to(pixel*Vector2(w.SIZE))>1.:
			failed.append("Pointer mismatch "+key)
			break
		ray.from=w.lens.global_position
		ray.to=point+a.global_basis.z*.005
		if space.intersect_ray(ray):
			failed.append("Close-up view blocked "+key)
			break
	w._release()

func _approach(key,a):
	var front=a.global_basis.z.slide(Vector3.UP)
	if front.length_squared()<.001:front=-a.global_basis.y.slide(Vector3.UP)
	front=front.normalized()
	why="no standing space"
	for angle in [0.,.41,-.41,.82,-.82,1.19,-1.19,1.56,-1.56,2.15,-2.15,PI]:
		var out=front.rotated(Vector3.UP,angle)
		for radius in [1.09,.83,1.37,.63,1.63,1.92,2.14]:
			var feet=_floor_near(a.global_position+out*radius)
			if _try_position(key,a,feet):return true
	return false

func _projection_booth():
	var booth=s.parts.cinema
	var feet=_floor_near(booth.to_global(Vector3(3.07,1.12,6.88)))
	if feet==Vector3.INF:
		failed.append("Booth floor blocked")
		return
	p.position=feet
	aim_at(feet+Vector3.UP*p.EYE-booth.global_basis.z)
	h.where=s.plan.location(feet)
	s.cull(feet)
	h._context(feet)
	if h.context!="facility" or h.facilities.control!="cinema":
		failed.append("Projection controls blocked by "+h.context+" "+str(h.subject))

	press(KEY_E)
	if u.page!="cinema":failed.append("Keyboard action under booth tower")
	press(KEY_ESCAPE)
	if u.page!="":failed.append("Cannot leave projection controls")
	for k in ["cinema/desk/01","cinema/desk/02"]:
		if not h.information.stations.has(k):
			failed.append("Missing booth screen "+k)
			continue
		aim_at(h.information.stations[k].global_position)
		press(KEY_E)
		if not h.work.active or h.work.key!=k:failed.append("Press E directly from projection booth "+k)
		h.work._release()

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	await h.building_ready
	u=h.ui
	u.motion=false
	u.open("")
	h.focused=true
	s=h.site
	p=h.player
	await ticks(4)
	h.set_physics_process(false)
	space=p.get_world_3d().direct_space_state
	capsule.shape=p.get_child(0).shape
	capsule.exclude=[p.get_rid()]
	var info=h.information
	var seen={}
	for id in MINIMUM:
		if info.by_room.get(id,[]).size()<MINIMUM[id]:failed.append("Missing stations in "+id)
	for key in PRESENTERS:
		if not info.stations.has(key) or not Work.presenter(key):failed.append("Missing presenter "+key)
		if h.programme._targets(key.get_slice("/",0)).is_empty():failed.append("No display for "+key)
	for key in info.stations:
		var a=info.stations[key]
		var at=Vector3i((a.global_position*100).round())
		if seen.has(at):failed.append("Coincident "+key+" and "+seen[at])
		seen[at]=key
		var size=a.get_meta("face_size")
		if minf(size.x,size.y)<=0 or a.global_basis.determinant()<=0 or a.global_basis.z.y<-.03 or a.global_basis.y.y<-.03:
			failed.append("Check screen axes "+key)
		if _approach(key,a):
			reached+=1
			_check_screen(key,a)
		else:failed.append(key+" "+why)
	_projection_booth()
	for detail in failed:print("FAILED ",detail)
	print("Desk reach: %d/%d stations in %d rooms, %d presenter checks, %d issues"%[reached,info.stations.size(),info.by_room.size(),PRESENTERS.size(),failed.size()])
	quit(0 if failed.is_empty() else 1)
