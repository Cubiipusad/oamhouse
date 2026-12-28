extends SceneTree
## Integration tests use actual physical input, collision, doors and timesteps.
var h
var s
var p
var errors=0
var checks=0
func _initialize():
	root.set_meta("review",true)
	call_deferred("run")

func ticks(n:int):
	for j in n:await physics_frame

func put(v,yaw=0.0):
	p.position=v+Vector3.UP*.033
	p.velocity=Vector3.ZERO
	p.rotation.y=yaw
	p.pitch=0
	p.eye.rotation.x=0
	p.seated=false
	h.cooldown=0
	await ticks(9)

func key(k,down):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)

func go(k,n):
	key(k,true)
	await ticks(n)
	key(k,false)
	await ticks(13)

func check(ok,msg):
	checks+=1
	if not ok:
		print("FAILED ",msg," position ",p.position, "  zone ",h.where,"  hint ",h.ui.hint)
		errors+=1
	else:print("OK ",msg)

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	await ticks(8)
	print("start ",p.position)
	h.route.set_destination("library")
	await ticks(16)
	print(h.route.route)
	key(KEY_W,true)
	await ticks(535)
	check(s.check_phase in ["seal","scan"],"security entered and outer closing")
	await ticks(107)
	check(s.first.amount<.01 and s.last.amount<.01,"interlock holds for scan")
	await ticks(315)
	key(KEY_W,false)
	await ticks(15)
	check(p.position.z<6 and p.position.z>2,"reach front of reception")
	check(s.check_phase=="idle","interlock resets")
	h.route.set_destination("")
	await go(KEY_D,67)
	await go(KEY_W,114)
	await go(KEY_A,64)
	await go(KEY_W,182)
	check(p.position.z< -10,"walk beside desk into atrium")
	await put(Vector3(10.99,0,-32.83),PI)
	await go(KEY_W,292)
	check(p.position.y>6.41 and p.position.z> -19,"climb east flight")
	await put(Vector3(-10.99,6.52,-18.96))
	await go(KEY_W,297)
	check(absf(p.position.y)<.17 and p.position.z< -31,"descend west flight")
	await put(Vector3(-14.93,0,.2),PI)
	await go(KEY_W,86)
	var lift=s.lifts[1]
	check(lift.inside(p.position),"walk into lift B")
	h.interact()
	check(h.ui.page=="lift","cabin panel opens")
	h.choose("elev3")
	await ticks(395)
	check(lift.level==3 and absf(p.position.y-11.92)<.1 and lift.inside(p.position),"ride to Watch")
	await go(KEY_S,93)
	check(p.position.z<2.4 and h.where in ["west","east"],"exit lift")
	await put(Vector3(0,11.92,-2.411))
	check(h.context=="door","private office reader")
	h.watch=false
	h.interact()
	await ticks(51)
	check(h.subject.amount==0,"deny guest")
	h.watch=true
	h.interact()
	await ticks(55)
	check(h.subject.amount>.99,"Watch unlocks WEARD office")
	await go(KEY_W,67)
	check(h.where=="office","walk into office")
	await put(Vector3(-8.286,11.92,-16.637),PI/2)
	await go(KEY_W,31)
	h.interact()
	await ticks(60)
	await go(KEY_W,59)
	check(h.where=="apartment","access attached apartment")
	await put(Vector3(15,0,5.862),0)
	h.interact()
	h.choose("elev0")
	await ticks(410)
	check(s.lifts[2].level==0 and absf(p.position.y+10.8)<.07,"ride to basement")
	await put(Vector3(0,-10.8,6.23),PI)
	await go(KEY_W,103)
	check(h.context=="aboard","walk through both platform doors")
	for i in [2,3,4,3,2,1,0]:
		s.train.depart(signi(i-s.train.station))
		await ticks(809)
		check(s.train.station==i and s.train.inside(p.position) and s.train.phase=="idle","train stop "+str(i))
		if i==3 or i==4:
			await go(KEY_S,230)
			check(p.position.z<2,"alight at "+s.plan.STATIONS[i])
			await go(KEY_S,448)
			check(p.position.y>-.12 and p.position.z< -22.55,"walk to "+s.plan.STATIONS[i])
			await put(Vector3(s.plan.STOPS[i],-10.8,12.8),PI)
	await go(KEY_S,108)
	check(not s.train.inside(p.position),"leave west platform train")
	var failed=[]
	for key_name in s.plan.rooms:
		var r=s.plan.rooms[key_name]
		await put(r.goal)
		if h.where!=key_name:failed.append([key_name,h.where,p.position])
		h.route.set_destination("reception")
		await ticks(7)
		if h.route.points.size()<2:failed.append([key_name,"path"])
		h.route.set_destination("")
	check(failed.size()==0,"room landings and exit paths "+str(failed))
	await put(Vector3(0,0,25))
	for id in s.plan.TITLES:
		h.route.set_destination(id)
		h.route.refresh(1,p.position)
		if id!="entrance" and not h.route.points.size():failed.append(["origin",id])
	check(failed.size()==0,"all directory destinations connected "+str(failed))
	await put(Vector3(0,0,5.9),PI)
	key(KEY_W,true)
	await ticks(113)
	check(s.check_dir==-1 and s.check_phase in ["seal","scan"],"exit security starts in the reverse direction")
	await ticks(200)
	check(s.check_phase=="open" and s.outbound_display.text=="CLEARED","return sign and release")
	await ticks(277)
	key(KEY_W,false)
	check(p.position.z>28.3 and s.check_phase=="idle","walk back outside through the main doors")
	print("Walkthrough checks ",checks,"  failures ",errors)
	quit(1 if errors else 0)
