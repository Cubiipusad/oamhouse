extends SceneTree
## Walk the full circuit on the actual player capsule, then make a fresh
## plan for the return journey from each side of the house, including seats
## and paths away from the inlays. Check the southern garden exit separately.
const P=preload("res://plan.gd")
const Plan=P.Estate
const Player=preload("res://player.gd")
const Campus=preload("res://campus.gd")
const Guide=preload("res://guidance.gd")
var site
var guide
var walker
var space
var failed=0
var ticks=0
var metres=0.
var clear=0
var checked=0
var reports={}

func _initialize():
	root.set_meta("review",true)
	call_deferred("_run")

func _check(value,reason:String):
	checked+=1
	if value:return
	failed+=1
	if reports.has(reason) or reports.size()>20:return
	reports[reason]=true
	print("FAILED ",reason," at ",walker.position)

func _walk(point:Vector2):
	var start=walker.position
	var length=Vector2(start.x,start.z).distance_to(point)
	for step in ceili(length*60./7.)+49:
		await physics_frame
		ticks+=1
		var now=walker.position
		var to=Vector3(point.x,now.y,point.y)-now
		if to.length()<.018:
			metres+=length
			return true
		walker.velocity=to.normalized()*minf(to.length()*60.,7.)+Vector3.UP*(walker.velocity.y-16./60.)
		walker.move_and_slide()
		_check(site.plan.location(walker.position)=="court","Grounds resolved to an interior")
		_check(absf(walker.position.y)<.105,"Wrong height on the grounds")
		if ticks%32==0:
			site.cull(walker.position)
			_check(site.parts.grounds.visible and site.parts.perimeter.visible and site.parts.court.visible,"Exterior culling")
			_guide(walker.position,"reception",false)
	for n in walker.get_slide_collision_count():
		var hit=walker.get_slide_collision(n)
		print("Roadblock ",hit.get_collider().get_path()," ",hit.get_position())
	_check(false,"Circuit blocked at "+str(point))
	return false

func _guide(p,goal,full):
	guide.set_destination(goal)
	guide.refresh(1.,p)
	_check(guide.points.size()>1 and guide.trail.visible,"No lit path to "+goal+" from "+str(p))
	if guide.points.is_empty():return
	_check(guide.points[0].distance_to(p)<.74,"Missing first step from "+str(p))
	_check(guide.points[-1].distance_to(site.plan.goal(goal))<1.4,"Wrong destination from "+str(p))
	if not full:return
	var scan=PhysicsShapeQueryParameters3D.new()
	scan.exclude=[walker.get_rid()]
	var body=CapsuleShape3D.new()
	body.radius=.313
	body.height=1.78
	scan.shape=body
	for i in range(1,guide.points.size()):
		var a=guide.points[i-1]
		var c=guide.points[i]
		var n=ceili(a.distance_to(c)*4.5)
		for j in n:
			var q=a.lerp(c,j/float(n))
			if q.z<28.67 and absf(q.x)<3.1:return
			scan.transform=Transform3D(Basis.IDENTITY,q+Vector3.UP*.959)
			var hits=space.intersect_shape(scan,1)
			if not hits.is_empty():
				_check(false,"Blocked way back from "+str(p)+" at "+str(q)+" by "+str(hits[0].collider.get_path()))
				return
			clear+=1

func _boundary():
	# At eye height every direction leaving the land should hit the wall.
	for edge in [[Vector2(Plan.WEST,Plan.NORTH),Vector2(Plan.EAST,Plan.NORTH),Vector2.DOWN],
			[Vector2(Plan.WEST,Plan.SOUTH),Vector2(Plan.EAST,Plan.SOUTH),Vector2.UP],
			[Vector2(Plan.WEST,Plan.NORTH),Vector2(Plan.WEST,Plan.SOUTH),Vector2.RIGHT],
			[Vector2(Plan.EAST,Plan.NORTH),Vector2(Plan.EAST,Plan.SOUTH),Vector2.LEFT]]:
		for i in 193:
			var a=edge[0].lerp(edge[1],(i+.5)/193.)
			var p=Vector3(a.x,1.67,a.y)
			var offset=Vector3(edge[2].x,0,edge[2].y)*2.6
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+offset,p-offset))
			_check(not hit.is_empty(),"Open edge "+str(a))

func _run():
	site=Campus.new()
	root.add_child(site)
	site.assemble()
	walker=Player.new()
	root.add_child(walker)
	walker.install()
	walker.position=Vector3(0.,.011,49.09)
	guide=Guide.new()
	root.add_child(guide)
	guide.attach(site)
	space=walker.get_world_3d().direct_space_state
	for i in 5:await physics_frame
	var tour=Plan.WALK.duplicate()
	tour.append(Vector2(0.,49.09))
	for q in tour:
		if not await _walk(q):break
	_boundary()
	for i in Plan.STATIONS.size():
		_guide(site.plan.goal("court/"+str(i)),"court",true)
		_guide(Vector3(0,0,39.),"court/"+str(i),true)
	for pt in [Vector2(-3.84,-54.32),Vector2(-77.59,22.019),Vector2(42.27,-22.03),Vector2(-63.,-22.22),
			Vector2(20.,32.151),Vector2(-54.,39.651),Vector2(-29.2,35.02),Vector2(89.,-6.),
			Vector2(-94.431,-30.),Vector2(12.741,54.71),Vector2(-46.,73.),Vector2(0,93.)]:
		_guide(Vector3(pt.x,0,pt.y),"reception",true)
	print("Estate   ",snappedf(metres,.01)," metres walked   ",ticks," frames   ",clear," capsule samples   ",checked," checks   ",failed," failures")
	quit(1 if failed else 0)
