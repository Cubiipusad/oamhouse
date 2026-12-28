extends "res://review/experience.gd"
## Drive in both directions via the actual cab. Check interlocks, control
## detents, non-stopping runs and braking distance at a late stop request.
func wheel(step:int):
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_WHEEL_UP if step>0 else MOUSE_BUTTON_WHEEL_DOWN
	event.pressed=true
	h._input(event)

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	var tr=s.train
	await put(tr.car.to_global(Vector3(2.36,0,0)),-PI*.5)
	press(KEY_E)
	await ticks(40)
	aim_at(tr.car.to_global(Vector3(3.389,1.065,-.044)))
	check(tr.aim_at_desk(p)=="dock","cab dock pad is physically selectable")
	click(true)
	click(false)
	check(tr.driver and tr.will_pass() and tr.target==4,"set pass before departure")
	wheel(1)
	await ticks(3)
	check(is_equal_approx(tr.demand,.2) and tr.phase=="close","one detent starts departure")
	for j in 7:wheel(1)
	check(tr.demand==1.,"end stop on power")
	await ticks(122)
	press(KEY_R)
	await ticks(12)
	check(tr.demand==1. and h.ui.page=="rail","automatic selector preserves the manual lever")
	press(KEY_R)
	await ticks(3)
	var speed=tr.speed
	press(KEY_SPACE)
	await ticks(24)
	check(tr.demand==0. and tr.speed<speed and tr.speed>speed-.22,"neutral coasts without jumping")
	for j in 6:wheel(1)
	var interlocked=true
	var cruise=INF
	for j in 400:
		if tr.station==2:break
		if tr.phase=="run":
			interlocked=interlocked and tr.gate.amount<.001 and tr.doors[2].amount<.001
			if absf(tr.car.position.x-55)<6:cruise=minf(cruise,tr.speed)
		await physics_frame
	check(tr.station==2 and tr.next==3 and tr.phase=="run" and tr.driver,"pass East wing and retain manual control")
	check(cruise>14 and tr.speed>14 and interlocked,"line speed with platform and car doors shut")
	var onward=tr.metres_to(tr.next)
	await ticks(21)
	check(tr.traction>.99 and not tr.assist and tr.demand==1.,"speed governor never moves handle into the docking brake")
	check(tr.metres_to(tr.next)<onward and tr.metres_to(tr.target)>tr.metres_to(tr.next),"next and final distances independent while skipping stops")
	press(KEY_X)
	check(tr.target==3 and not tr.will_pass(),"dock at next station with a single key")
	await standby(tr)
	check(tr.station==3 and tr.phase=="idle" and tr.gate.amount>.99,"open at Gardens")
	await put(tr.car.to_global(Vector3(-2.41,0,0)),PI*.5)
	press(KEY_E)
	await ticks(36)
	press(KEY_X)
	aim_at(tr.car.to_global(Vector3(-3.526,1.037,1.026)))
	click(true)
	click(false)
	for j in 612:
		if tr.car.position.x<65.:break
		await physics_frame
	check(tr.driver and tr.direction==-1 and tr.speed>14 and tr.passing,"westbound through run")
	check(not tr.assist and tr.traction>.99 and tr.metres_to(tr.next)==ceili(tr.car.position.x-55.),"westbound cab shows real distance and held power")
	press(KEY_X)
	check(tr.target==1 and tr.will_pass() and not tr.passing,"late request goes to the first reachable platform")
	await standby(tr)
	check(tr.station==1 and tr.phase=="idle" and tr.inside(p.position),"westbound through service arrival")
	await put(tr.car.to_global(Vector3(-2.41,0,0)),PI*.5)
	press(KEY_E)
	press(KEY_X)
	check(tr.target==0 and tr.dock_locked() and not tr.will_pass(),"terminal protection")
	for j in 5:wheel(1)
	await ticks(68)
	await standby(tr)
	check(tr.station==0 and tr.phase=="idle" and tr.gate.amount>.99,"automatic dock at west terminus")
	await put(tr.car.to_global(Vector3(2.41,0,0)),-PI*.5)
	press(KEY_E)
	press(KEY_X)
	for j in 5:wheel(1)
	await ticks(134)
	press(KEY_E)
	check(not tr.driver and tr.target==4,"pass setting preserved at automatic handover")
	await standby(tr,2127)
	check(tr.station==4 and tr.gate.amount>.99,"full line express ride to museum")
	print("Express service   ",checks," checks   ",errors," failures")
	quit(1 if errors else 0)
