extends SceneTree
## Walk a continuous real collision-body trip with the Watch credential.
## Use --headless --fixed-fps 60 --script review/navigation_connections.gd.
## The accelerated clock applies only when waiting for the doors or a vehicle.
const Nav=preload("res://guidance.gd")
const Site=preload("res://campus.gd")
const P=preload("res://plan.gd")
const Player=preload("res://player.gd")
const T=1.0/60.
var site
var nav
var p
var tram
var rides=0
var elevators=0
var hidden=true

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func path_aim(line):
	var near=INF
	var at=-1
	var foot=p.position
	# Skip marker points just passed between two instruction updates.
	for i in range(1,line.size()):
		var q=Geometry3D.get_closest_point_to_segment(p.position,line[i-1],line[i])
		var rank=q.distance_squared_to(p.position)
		if rank<near:
			near=rank
			at=i
			foot=q
	if at<0:return line[-1] if not line.is_empty() else p.position
	if foot.distance_to(p.position)>.6:return foot
	for i in range(at,line.size()):
		if ((line[i]-p.position)*Vector3(1,0,1)).length()>.146:return line[i]
	return line[-1]

func next_step():
	var q=path_aim(nav.points)
	if nav.active_lift>=0:
		var lift=site.lifts[nav.active_lift]
		if (lift.near(p.position) and absf(lift.to_local(p.position).x)<.24) or lift.inside(p.position):
			if lift.phase!="idle":return Vector3.ZERO
			var level=P.near_level(p.position.y)
			if lift.level!=level:
				lift.request(level,false)
				return Vector3.ZERO
			if lift.cabin.to_local(p.position).z>1.114:
				if lift.request(site.plan.floor_for(nav.target),true):elevators+=1
				return Vector3.ZERO
			q=lift.cabin.to_global(Vector3(0,0,1.52))
	if nav.active_stop>=0:
		var i=tram.near(p.position)
		if (i>=0 and absf(P.STOPS[i]-p.position.x)<.23) or tram.inside(p.position):
			if tram.phase!="idle":return Vector3.ZERO
			if i>=0 and tram.station!=i:
				tram.call_train(i)
				return Vector3.ZERO
			if tram.inside(p.position) and tram.car.to_local(p.position).z> -1.05:
				tram.to_station(nav.active_stop,p)
				rides+=1
				return Vector3.ZERO
			q=tram.car.to_global(Vector3.ZERO)
	return (q-p.position)*Vector3(1,0,1)

func walk(goal,stairs=false):
	nav.prefer_stairs=stairs
	nav.set_destination(goal)
	var last_moved=p.position
	var stuck=0.
	for i in 6200:
		await physics_frame
		var carry=tram.aboard
		for lift in site.lifts:carry=carry or lift.passenger
		if not carry and nav.refresh(T,p.position):
			print("Reached ",goal," at ",p.position.snapped(Vector3.ONE*.01)," in ",i," frames.")
			return true
		nav.tick(T,p.position)
		if carry and nav.trail.visible:hidden=false
		var dx=Vector3.ZERO if carry else next_step()
		var t=.078 if dx.length()<.001 else T
		for lift in site.lifts:
			if lift.phase!="idle":lift.tick(t,p)
		if tram.phase!="idle":tram.tick(t,p,false)
		for door in site.doors:
			if door.position.distance_to(p.position)>7 and door.amount==0:continue
			if door.manual and door.distance(p.position)<2.4 and not door.target and door.amount<.02:door.toggle(true)
			door.update(T,p.position,true)
		site.scan(T,p.position)
		var velocity=dx.normalized()*minf(dx.length()*60.,5.51)
		p.velocity=Vector3(velocity.x,p.velocity.y-15.67*T,velocity.z)
		p.move_and_slide()
		if p.position.distance_to(last_moved)>.157:
			last_moved=p.position
			stuck=0.
		stuck+=T
		if stuck>10.:break
	print("STOPPED on the way to ",goal," at ",p.position," in ",site.plan.location(p.position)," reading ",nav.instruction," remaining ",nav.points.slice(0,6))
	for i in p.get_slide_collision_count():
		var c=p.get_slide_collision(i)
		print("Contact ",c.get_collider().get_path()," at ",c.get_position()," normal ",c.get_normal())
	return false

func run():
	site=Site.new()
	root.add_child(site)
	site.assemble()
	tram=site.train
	p=Player.new()
	root.add_child(p)
	p.install()
	nav=Nav.new()
	root.add_child(nav)
	nav.attach(site)
	for i in 3:await physics_frame
	for goal in ["tea","office/0","treasury/9","train/0","goetheanum","gardens","waiting1/0","keynote/seat_51_12","keynote/2","keynote/seat_50_70","keynote/8","keynote/10","keynote/9"]:
		if not await walk(goal,goal=="train/0"):
			quit(1)
			return
	print("Continuous trip: ",rides," train rides and ",elevators," lifts. Inlays paused during motion: ",hidden)
	quit(0 if rides==3 and elevators==2 and hidden else 1)
