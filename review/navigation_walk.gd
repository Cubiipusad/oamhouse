extends SceneTree
## Run with --headless --script review/navigation_walk.gd.
## Re-plan between each pair of virtual footsteps. The separate collision audit
## checks every track. Here we exercise changes of floor, door and journey leg.
const P=preload("res://plan.gd")
const Nav=preload("res://guidance.gd")
const Site=preload("res://campus.gd")
const STEP=.643
var s
var nav
var checks=0
var failed=0
var footsteps=0
var journeys=0
var failures={}

func _initialize():
	root.set_meta("review",true)
	call_deferred("_run")

func verify(ok,why):
	checks+=1
	if ok:return
	failed+=1
	if why in failures:return
	failures[why]=1
	print("FAILED ",why)

func _walk(start,to,use_stairs=false):
	journeys+=1
	nav.prefer_stairs=use_stairs
	nav.set_destination(to)
	var p=start if start is Vector3 else s.plan.goal(start)
	var repeats={}
	var lifts=0
	var rides=0
	var arrived=false
	var observed=false
	for i in 800:
		footsteps+=1
		arrived=nav.refresh(.26,p)
		if arrived:break
		var path=nav.points
		if path.is_empty():break
		var position=Vector3i((p*9.).round())
		repeats[position]=repeats.get(position,0)+1
		if repeats[position]>5:break
		if p.distance_to(path[-1])<.5:
			if nav.active_lift>=0:
				lifts+=1
				p.y=P.LEVELS[s.plan.floor_for(to)]
				p.z=signf(p.z)*2.723
				continue
			if nav.active_stop>=0:
				rides+=1
				p=Vector3(P.STOPS[nav.active_stop],P.LEVELS[0],9.4)
				continue
		if nav.trail.visible and nav.trail.length>.1:observed=true
		var left=STEP
		for q in path:
			var d=p.distance_to(q)
			if d>left:
				p=p.move_toward(q,left)
				break
			p=q
			left-=d
	var label=str(start)+" to "+to+(" on foot" if use_stairs else "")
	if not arrived:
		var place=s.plan.location(p)+" "+str(p.snapped(Vector3.ONE*.05))
		verify(false,"Stalled in "+place+" going to "+to+" from "+str(start)+" | "+nav.instruction+" | "+str(nav.points.slice(0,4)))
		return
	verify(lifts==0 if use_stairs else lifts<=1,label+" took "+str(lifts)+" lifts")
	verify(rides<=1,label+" took "+str(rides)+" trains")
	if start is String and start in P.EXCURSIONS and to not in P.EXCURSIONS:
		verify(rides==1,label+" did not board")
	if start is String and start not in P.EXCURSIONS and to in P.EXCURSIONS:
		verify(rides==1,label+" did not board")
	verify(observed or repeats.size()<3,label+" missing real light")

func _stable():
	nav.prefer_stairs=false
	nav.set_destination("library")
	nav.refresh(1.,Vector3(-17.,0.,-1.322))
	var initial=nav.trail.personal
	var phase=nav.trail.phase
	var end=nav.trail.finish.global_position
	nav.trail._tick(1.6)
	var lamp=nav.trail.pools[0]
	var place=lamp.global_position
	nav.trail._tick(.325)
	verify(absf(nav.trail.phase-phase)>.1 and place.distance_to(lamp.global_position)>.12,"Pulse or pool of light never moved")
	verify(lamp.visible and lamp.light_energy>.0,"Physical light switched off")
	for i in 29:
		nav.refresh(.26,Vector3(-17.-i*.55,0.,-1.322))
		verify(nav.trail.personal==initial and end.is_equal_approx(nav.trail.finish.global_position),"Walking along a channel moved the fixed circuit")
	nav.set_destination("")
	verify(not nav.trail.visible and not nav.trail.finish.visible and not lamp.visible,"Clearing left lights on")

func _arrivals():
	for i in 4:
		var id="stairs/%d"%i
		var goal=s.plan.goal(id)
		nav.set_destination(id)
		var done=nav.refresh(1.,Vector3(-70.,0.,0.))
		verify(not done and nav.active_lift<0 and nav.points.size()>1 and nav.points[-1].distance_to(goal)<.01,"Stair trip from the promenade to "+id)
		verify(nav.refresh(1.,goal),"Immediate arrival on the correct landing "+id)
	nav.set_destination("keynote/seat_22_17")
	verify(not nav.refresh(1.,s.plan.goal("keynote/seat_22_16")),"Early arrival at adjacent chair")
	verify(nav.refresh(1.,s.plan.goal("keynote/seat_22_17")),"Correct chair")
	nav.set_destination("tea")
	verify(not nav.refresh(1.,s.plan.rooms.tea.door),"Early arrival at café entrance")
	verify(nav.refresh(1.,s.plan.goal("tea")),"Correct café counter")

func _run():
	s=Site.new()
	root.add_child(s)
	s.assemble()
	nav=Nav.new()
	root.add_child(nav)
	nav.attach(s)
	for i in 2:await physics_frame
	_stable()
	_arrivals()
	for id in P.TITLES:
		_walk(Vector3(0,0,45.82),id)
		_walk(id,"court")
	for room in P.SUITES:
		for i in P.SUITES[room].size():
			var goal=room+"/"+str(i)
			_walk("reception",goal)
			_walk(goal,"reception")
	for row in [1,17,36,37,42,50,51,52,53,54]:
		for seat in [1,12,70 if row<=50 else 14]:
			var key="keynote/seat_%d_%d"%[row,seat]
			_walk("keynote",key)
			_walk(key,"keynote/2")
	for a in ["train/1","waiting1","office1","office/0"]:
		for b in ["storage","tea","relations/10","treasury/7"]:
			_walk(a,b,true)
	for a in ["gardens","goetheanum"]:
		for b in ["train/0","train/1","train/2","library","atlas","relations/8","tea"]:
			_walk(a,b)
			_walk(b,a)
	_walk("gardens","goetheanum")
	_walk("goetheanum","gardens")
	print("Walked %d journeys, %d footsteps and %d assertions, %d failures."%[journeys,footsteps,checks,failed])
	quit(1 if failed else 0)
