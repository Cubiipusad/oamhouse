extends SceneTree
## Walk the two new public thresholds and both concealed staff passages.
## Uses the regular interaction resolver and manual closers without parking any door.
const STEP=1./60.
var h
var s
var p
var failures=0
var count=0
var metres=0.

func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func check(ok,what):
	count+=1
	if ok:return
	failures+=1
	print("FAIL ",what," at ",p.global_position," in ",h.where,"   ",h.ui.hint)

func face(direction):
	p.rotation.y=atan2(-direction.x,-direction.z)
	h.where=s.plan.location(p.position)
	s.cull(p.position)
	h._context(p.position)

func tick(direction=Vector3.ZERO):
	h.facilities.pumps.tick(STEP,h.watch)
	h.facilities.exhibits.tick(STEP)
	p.velocity=direction*3.56+Vector3.DOWN*.43
	var old=p.global_position
	p.move_and_slide()
	metres+=old.distance_to(p.global_position)
	for d in s.doors:
		if d.amount==0 and not d.target and d.position.distance_squared_to(p.position)>77:continue
		d.update(STEP,p.position,h._allowed(d))

func walk(waypoints):
	for pt in waypoints:
		var q=Vector3(pt[0],0,pt[1])
		var stuck=0
		for i in 500:
			var dir=(q-p.position)*Vector3(1,0,1)
			if dir.length()<.038:break
			var previous=p.global_position
			tick(dir.normalized())
			stuck=stuck+1 if previous.distance_to(p.global_position)<.004 else 0
			if stuck>10:break
		var ok=((q-p.position)*Vector3(1,0,1)).length()<.05
		check(ok,"Walk to "+str(pt))
		if not ok:
			for i in p.get_slide_collision_count():print("  ",p.get_slide_collision(i).get_collider().get_path())
			return false
	return true

func door(direction,title):
	face(direction)
	var ok=h.context=="door" and h.subject.title==title
	check(ok,"Offer "+title)
	if not ok:return false
	var d=h.subject
	if not d.target:h.interact()
	for i in 99:tick()
	await physics_frame
	check(d.amount>.99,"Open "+title)
	return d.amount>.99

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	h.set_physics_process(false)
	p=h.player
	s=h.site
	h.watch=true
	for i in 3:await physics_frame
	await _cinema()
	await _lantern()
	print("Thresholds    ",snappedf(metres,.01)," m walked    ",count," checks    ",failures," failures")
	quit(1 if failures else 0)

func _cinema():
	p.position=Vector3(-20.5,.029,-2.07)
	if not await door(Vector3.FORWARD,"Member cinema"):return
	if not walk([[-20.5,-6.69],[-15.44,-6.69],[-15.44,-4.682]]):return
	if not await door(Vector3.LEFT,"Projection booth"):return
	if not walk([[-17.43,-4.682]]):return
	face(Vector3.FORWARD)
	check(h.context=="facility" and h.facilities.control=="cinema","Operator controls")
	for i in 450:tick()
	await physics_frame
	face(Vector3.RIGHT)
	check(h.context=="door" and h.subject.amount<.01,"Booth door closes")
	if not await door(Vector3.RIGHT,"Projection booth"):return
	if not walk([[-15.44,-4.682],[-15.44,-6.69],[-25.1,-6.69],[-25.1,-17.77]]):return
	if not await door(Vector3.FORWARD,"Course library"):return
	check(s.parts.coursepacks.visible and s.parts.cinema.visible,"Open sight across threshold")
	if not walk([[-25.1,-21.31],[-22.42,-21.31]]):return
	face(Vector3.FORWARD)
	check(h.context=="facility" and h.facilities.control=="packet","Course materials")
	if not walk([[-17.229,-21.31],[-17.229,-25.26]]):return
	face(Vector3.FORWARD)
	check(h.where=="bookshop" and s.parts.coursepacks.visible,"Arrive at bookshop")
	if not walk([[-17.229,-21.31],[-25.1,-21.31],[-25.1,-20.47]]):return
	if not await door(Vector3.BACK,"Course library"):return
	check("Member cinema" in h.ui.hint,"Reverse door label")
	if not walk([[-25.1,-4.68],[-20.5,-4.68]]):return
	if await door(Vector3.BACK,"Member cinema"):walk([[-20.5,-1.82]])

func _lantern():
	p.position=Vector3(-8.8,6.53,7.54)
	if not walk([[-8.8,11.3],[-10.72,11.3]]):return
	h.watch=false
	face(Vector3.LEFT)
	check(h.context!="door","Hidden from guests")
	h.watch=true
	face(Vector3.LEFT)
	check(h.context!="door","No direct release on the public side")
	if not walk([[-8.8,11.3],[-8.8,11.95],[0.,11.95]]):return
	face(Vector3.BACK)
	check(h.context=="tea","Centre of the bar retains the drinks menu")
	if not walk([[-2.47,11.95],[-2.47,12.4]]):return
	h.watch=false
	face(Vector3.BACK)
	check(h.context=="facility" and h.facilities.control=="pump" and h.facilities.pumps.selected==3,"Visitor can pour Reserve")
	h.interact()
	for i in 241:tick()
	face(Vector3.BACK)
	check("Take pint" in h.ui.hint,"Glass is full")
	for panel in h.facilities.pumps.cabinets:check(panel.amount==0.,"No opening for a guest pour")
	h.interact()
	for i in 74:tick()
	h.watch=true
	face(Vector3.BACK)
	check(h.context=="facility" and h.facilities.control=="pump" and h.facilities.pumps.selected==3,"Reserve handle")
	h.interact()
	for i in 117:tick()
	for panel in h.facilities.pumps.cabinets:check(panel.amount>.99,"Cabinet open")
	await physics_frame
	if not walk([[-2.47,11.95],[-8.8,11.95],[-8.8,11.3],[-10.72,11.3]]):return
	if not walk([[-14.86,11.3],[-14.86,22.94]]):return
	face(Vector3.LEFT)
	check(h.context=="facility" and h.facilities.control=="exhibit","Field instrument button")
	h.interact()
	for i in 101:tick()
	check(h.facilities.exhibits.slide==1.,"Reveal display")
	if not walk([[0.,22.94]]):return
	face(Vector3.BACK)
	check(absf(p.position.y-7.06)<.031,"Ramp to map")
	check(h.context=="facility" and h.facilities.control=="map","Map focus")
	h.interact()
	var room=s.parts.oio
	var dot=room.get_meta("beacon")
	check(dot.visible and dot.global_position.distance_to(Vector3(0,7.98,25.252))<3.3,"Beacon on map")
	if not walk([[11.91,22.94],[11.91,24.417]]):return
	face(Vector3.BACK)
	check(h.context=="facility" and h.facilities.control=="exhibit","Orbital model button")
	h.interact()
	for i in 129:tick()
	check(h.facilities.exhibits.rise==1.,"Raise model")
	if not walk([[11.91,22.94],[14.25,22.94]]):return
	face(Vector3.RIGHT)
	check(h.facilities.exhibits.command=="orbit","Control from side station")
	if not walk([[14.25,11.3],[13.21,11.3]]):return
	check(absf(p.position.y-6.52)<.031,"Ramp to lower floor")
	h.watch=false
	face(Vector3.LEFT)
	check(h.context=="facility" and h.facilities.control=="return","Always allow exit after card change")
	h.watch=true
	if await door(Vector3.LEFT,"Private study"):walk([[8.8,11.3],[8.8,7.54]])
