extends "res://review/walkthrough.gd"
## Integrated checks through the player's contextual actions. This deliberately
## covers both transport directions and checks the moving carriage while seated.
const P=preload("res://plan.gd")
var u

func press(k):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=true
	h._input(ev)
	ev.pressed=false
	h._input(ev)

func click(pressed:bool):
	var ev=InputEventMouseButton.new()
	ev.pressed=pressed
	ev.button_index=MOUSE_BUTTON_LEFT
	h._input(ev)

func aim_at(spot:Vector3):
	var dir=p.eye.global_position.direction_to(spot)
	p.rotation.y=atan2(-dir.x,-dir.z)
	p.pitch=asin(dir.y)
	p.eye.rotation.x=p.pitch

func standby(tr,limit=1800):
	for n in limit:
		if tr.phase=="idle":break
		await physics_frame

func arches():
	for room in ["relations","treasury"]:
		var panels=0
		var open_bays=0
		for d in s.doors:
			if d.area==room:
				panels+=1
				if d.parked and d.target and d.amount>.997:open_bays+=1
		check(panels>=8 and open_bays>=5,"%s  %d of %d internal pairs parked"%[room,open_bays,panels])
	var b=s.parts.relations
	var door
	for d in s.doors:
		if d.area=="relations" and d.title=="Public relations":door=d
	await put(b.to_global(Vector3(.617,0,5.05)),b.rotation.y-PI*.5)
	await ticks(411)
	check(door and h.subject==door and door.amount==1. and door.parked,"public arch stays clear before first use")
	press(KEY_E)
	await ticks(49)
	check(not door.target and door.amount==0.,"slide a shared door shut on request")
	press(KEY_E)
	await ticks(49)
	await go(KEY_W,53)
	await ticks(61)
	check(b.to_local(p.position).x>3.46 and door.amount<.02,"close behind a visitor in public relations")
	await put(s.parts.treasury.to_global(Vector3(0,0,7.16)),s.parts.treasury.rotation.y)
	check(h.context=="door" and h.subject.title=="Accounts" and h.subject.parked,"accounts remains open at the intake counter")
	await go(KEY_W,62)
	await ticks(51)
	check(s.parts.treasury.to_local(p.position).z<4.1,"walk through the accounts arch")

func touch_lifts():
	for car in s.lifts:
		await put(car.cabin.to_global(Vector3(-.101,0,2.14)))
		for n in 4:
			aim_at(car.cabin.to_global(Vector3(1.657,1.066+.222*n,.528)))
			check(car.level_at(p.eye)==n,"Lift "+car.code+"  entry switch "+P.CODES[n])
			aim_at(car.cabin.to_global(Vector3(-.627*(n-1.5),1.292,3.881)))
			check(car.level_at(p.eye)==n,"Lift "+car.code+"  rear tile "+P.CODES[n])
		aim_at(car.cabin.to_global(Vector3(.01,2.13,3.882)))
		check(car.level_at(p.eye)==-1,"Lift "+car.code+"  readout has no action")
	var car=s.lifts[3]
	h.watch=false
	aim_at(car.cabin.to_global(Vector3(-.9405,1.292,3.881)))
	click(true)
	click(false)
	check(car.phase=="idle" and car.at==1 and u.page=="","guest click denied")
	h.watch=true
	click(true)
	click(false)
	check(car.phase=="close" and car.at==3 and u.page=="","touch rear tile and ride direct")
	await standby(car)
	check(car.level==3 and car.inside(p.position),"touch arrival with Watch card")
	aim_at(car.cabin.to_global(Vector3(1.657,1.288,.528)))
	click(true)
	click(false)
	await standby(car)
	check(car.level==1 and car.inside(p.position),"touch return on the small switch panel")

func amenities():
	var cafe=s.parts.tea
	await put(cafe.to_global(cafe.get_meta("bar")))
	check(h.context=="tea","cafe interaction")
	for i in h.services.DRINKS.size():
		press(KEY_E)
		check(u.page=="tea","order "+h.services.DRINKS[i][0])
		h.choose("serve:"+str(i))
		var expected=[p.pace_multiplier>1.2,p.jump_multiplier>1.,p.fov_bias>5,p.steady,p.pace_multiplier>1.46,p.pace_multiplier==1 and h.services.drink==-1]
		check(expected[i] and u.page=="","drink behaviour %d"%i)
	h.services._serve(4)
	h.services.remaining=.15
	await ticks(14)
	check(h.services.drink<0 and is_equal_approx(p.pace_multiplier,1.),"timed effect ends cleanly")
	var archive=s.parts.files
	await put(archive.to_global(archive.get_meta("catalogue")))
	check(h.context=="catalogue","archive terminal")
	var mechanism=archive.get_meta("archive")
	for i in [13,0,9]:
		press(KEY_E)
		h.choose("request:"+str(i))
		check(u.page=="" and mechanism.moving(),"retrieve "+h.services.archive_code(i))
		await ticks(185)
		check(mechanism.banks[i/7].gap==i%7 and mechanism.banks[1-i/7].gap==7 and not mechanism.moving(),"active aisle and parked secondary bank")
	var assembly=s.parts.assembly
	await put(assembly.to_global(assembly.get_meta("console")))
	press(KEY_E)
	check(u.page=="assembly","assembly panel")
	h.choose("panel:4")
	h.choose("picture:1")
	check(h.services.sheets[3]!=null and h.services.sheets[2]==null,"single panel override")
	h.choose("panel:0")
	h.choose("picture:4")
	check(h.services.sheets.count(null)==0,"all nine walls")
	h.choose("picture:-1")
	check(h.services.sheets.count(null)==9,"all nine house landscapes restored")
	u.open("")

func booth():
	var hall=s.parts.keynote
	var desk=hall.get_meta("theatre")
	for pick in [[1,1],[28,34],[49,39],[51,12],[54,14]]:
		var vid="keynote/seat_%02d_%02d"%[pick[0],pick[1]]
		h.choose("visit:"+vid)
		await put(s.plan.goal(vid),hall.rotation.y)
		await ticks(12)
		check(h.context=="seat" and h.subject[0].distance_to(h.chosen_seat)<.003,"exact seat "+vid)
		press(KEY_E)
		check(p.seated and h.chosen_seat==Vector3.INF,"sit and release selection")
		press(KEY_E)
	await put(hall.to_global(P.HALL.BOOTH),hall.rotation.y)
	press(KEY_E)
	check(u.page=="theatre","technical balcony reached on foot")
	await ticks(85)
	var baseline=s.environment.ambient_light_energy
	press(KEY_2)
	await ticks(434)
	check(desk.current_cue==1 and desk.curtain_position>.997 and desk.levels[1]>1.2,"keynote cue opens drapes and brings up stage")
	h.choose("focus:1")
	check(desk.current_focus==1,"lectern specials")
	h.choose("mix:1")
	press(KEY_LEFT)
	check(desk.customized and is_equal_approx(desk.fader_value(1),1.254),"keyboard trim")
	var paths=PackedStringArray()
	for n in [2,4]:paths.append(ProjectSettings.globalize_path("res://art/land_%d.jpg"%n))
	h.services.import_media(paths)
	if h.services.slides.size()!=2:print("Slide input ",h.services.slides.size())
	check(h.services.slides.size()==2 and desk.stage_image.get_shader_parameter("show_feed"),"presentation feed")
	h.choose("desk:1")
	press(KEY_RIGHT)
	check(h.services.slide==1,"next projected image")
	press(KEY_5)
	await ticks(118)
	check(desk.current_cue==4 and desk.levels.max()<.01,"blackout isolates every circuit")
	check(desk.stage_image.get_shader_parameter("output_level")<.003,"blackout blanks a live picture")
	check(s.theatre_fill.ambient_color_energy<baseline*.075,"house blackout also darkens indirect light")
	check(absf(s.environment.ambient_light_energy-baseline)<.013 and is_equal_approx(s.environment.background_energy_multiplier,1.) and s.environment.ssr_enabled==s.show_reflections,"booth does not filter the whole building")
	press(KEY_5)
	await ticks(96)
	check(desk.current_cue==1 and desk.customized and is_equal_approx(desk.levels[1],1.254),"restore previous mix")
	h.choose("resetshow")
	press(KEY_C)
	press(KEY_1)
	await ticks(432)
	check(desk.curtain_position<.005 and not desk.stage_image.get_shader_parameter("show_feed"),"drapes and display reset")
	u.open("")

func garden_line():
	var tr=s.train
	await put(tr.car.to_global(Vector3(1.73,0,.57)),PI)
	check(tr.station==1 and h.context=="seat","board beside carriage seat")
	press(KEY_E)
	await ticks(24)
	check(p.seated,"seated passenger")
	press(KEY_R)
	check(u.page=="rail","choose while seated")
	press(KEY_5)
	await ticks(232)
	var rest=tr.car.to_local(p.resting)
	check(u.page=="" and tr.aboard and tr.phase=="run" and tr.target==4 and tr.speed>6.0,"through service to museum")
	press(KEY_R)
	press(KEY_1)
	check(u.page=="rail" and tr.target==4,"unreachable stop stays disabled")
	press(KEY_4)
	await ticks(271)
	check(tr.target==3 and tr.station==2 and tr.phase=="run" and tr.car.to_local(p.resting).distance_to(rest)<.005,"rebook gardens, stay in the same seat")
	await standby(tr)
	check(tr.station==3 and tr.gate.amount>.99 and tr.inside(p.position) and p.seated,"seated arrival and automatic opening")
	press(KEY_E)
	await put(tr.car.to_global(Vector3(2.412,0,-.13)),-PI*.5)
	press(KEY_E)
	await ticks(39)
	check(tr.driver and absf(tr.car.to_local(p.position).x-2.331)<.009,"driver steps into place")
	for j in 4:
		aim_at(tr.car.to_global(Vector3(3.526,1.037,-1.026+.203*j)))
		check(tr.aim_at_desk(p)==["power","coast","automatic","brake"][j],"ray on pad %d"%j)
	aim_at(tr.car.to_global(Vector3(3.605,1.065,-.044)))
	click(true)
	click(false)
	check(u.page=="rail","real stops button")
	press(KEY_R)
	aim_at(tr.car.to_global(Vector3(3.539,1.203,.874)))
	click(true)
	var drag=InputEventMouseMotion.new()
	drag.relative=Vector2(0,-76.2)
	h._input(drag)
	await ticks(141)
	check(tr.phase=="run" and tr.driver and tr.speed>4.5 and tr.pad_command=="handle","analogue handle drag starts carriage")
	click(false)
	await ticks(7)
	check(tr.powering and tr.pad_command=="" and tr.demand>.8,"release holds the chosen notch")
	aim_at(tr.car.to_global(Vector3(3.526,1.037,-.417)))
	click(true)
	await ticks(76)
	check(tr.braking and tr.speed<.04,"brake pad stops mid-section")
	click(false)
	aim_at(tr.car.to_global(Vector3(3.526,1.037,-.620)))
	click(true)
	click(false)
	check(not tr.driver,"auto pad takes over after a stop")
	await standby(tr)
	check(tr.station==4 and tr.phase=="idle" and tr.inside(p.position),"automatic First Goetheanum arrival")
	press(KEY_R)
	press(KEY_2)
	await standby(tr)
	check(tr.station==1 and tr.phase=="idle" and tr.gate.amount>.99,"automatic return via three intermediate platforms")

func run():
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	u=h.ui
	await arches()
	await touch_lifts()
	await amenities()
	await booth()
	await garden_line()
	print("Experience   ",checks," checks   ",errors," failures")
	quit(1 if errors else 0)
