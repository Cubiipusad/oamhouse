extends RefCounted
## A short, local step back. Only actual footsteps are remembered. Cast
## against the current world again before using one, since a door, bank of
## files or partition may have moved since the visitor passed.
const MARK_SPACING=.42
const MAX_STEP=2.84
var trail:Array[Vector3]=[]
var queued=false
var delay=0.
var space:PhysicsDirectSpaceState3D
var omit:Array[RID]=[]
var shape=CapsuleShape3D.new()

func request():
	queued=true

func tick(game,dt:float):
	var p=game.player
	var train=game.site.train
	var cabin=null
	if train.driver or train.aboard or train.inside(p.position):
		cabin=train.car
	else:
		for lift in game.site.lifts:
			if lift.passenger or lift.inside(p.position):
				cabin=lift.cabin
				break
	delay=maxf(delay-dt,0.)
	if cabin or not trail.is_empty() and trail.back().distance_to(p.position)>MAX_STEP:
		trail.clear()
	if queued:
		queued=false
		if delay>0.:return
		if p.seated:p.stand()
		if train.driver:train.leave_controls()
		omit.assign([p.get_rid()])
		space=p.get_world_3d().direct_space_state
		shape.radius=.344
		shape.height=p.HEIGHT
		var goal=_resolve(p,cabin,train.car)
		space=null
		if goal==Vector3.INF:
			game.ui.alert("No clear space nearby. Try facing another way.")
			return
		p.position=goal
		p.velocity=Vector3.ZERO
		p.jump_queued=0.
		p.floor_delay=0.
		p.ease=0.
		p.stride=0.
		game.pending_jump=false
		game.cooldown=0.
		game.ui.alert("Moved to clear floor",1.5)
		delay=.65
		trail.clear()
		return
	if not cabin and not p.seated and p.is_on_floor() and (trail.is_empty() or trail.back().distance_to(p.position)>MARK_SPACING):
		trail.append(p.position)
		if trail.size()>9:trail.pop_front()

func _resolve(p,cabin,car)->Vector3:
	if cabin:
		# World coordinates age as soon as the doors close. Stay in the
		# current car, using a clear, level point in its own coordinate frame.
		var center=Vector3.ZERO if cabin==car else Vector3(0,0,2.08)
		for x in [0.,.69,-.69]:
			var goal=cabin.to_global(center+Vector3.RIGHT*x)+Vector3.UP*.059
			if _fits(goal):return goal
		return Vector3.INF
	var origin=p.position
	for i in range(trail.size()-1,-1,-1):
		var prior=trail[i]
		if prior.distance_to(origin)<.763 or prior.distance_to(origin)>MAX_STEP:continue
		var goal=_check(origin,prior)
		if goal!=Vector3.INF:return goal
	# If a session has just loaded, or the trail is obstructed, start
	# immediately behind the visitor and fan out, staying on this landing.
	for r in [.81,1.22,1.71]:
		for j in 16:
			var dir=p.basis.z.rotated(Vector3.UP,TAU*j/16.)
			var goal=_check(origin,origin+dir*r)
			if goal!=Vector3.INF:return goal
	return Vector3.INF

func _fits(goal:Vector3):
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.exclude=omit
	q.transform=Transform3D(Basis.IDENTITY,goal+Vector3.UP*shape.height*.5)
	return space.intersect_shape(q,1).is_empty()

func _check(origin:Vector3,at:Vector3)->Vector3:
	var ground=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.38,at-Vector3.UP*.61,1,omit))
	if not ground or ground.normal.y<.705:return Vector3.INF
	var goal=ground.position+Vector3.UP*.073
	if absf(goal.y-origin.y)>1.51 or not _fits(goal):return Vector3.INF
	var across=(goal-origin).cross(Vector3.UP).normalized()
	for offset in [Vector3.UP*.48,Vector3.UP*1.21,Vector3.UP*1.594,Vector3.UP*.92+across*.245,Vector3.UP*.92-across*.245]:
		var line=PhysicsRayQueryParameters3D.create(origin+offset,goal+offset,1,omit)
		if not space.intersect_ray(line).is_empty():return Vector3.INF
	return goal
