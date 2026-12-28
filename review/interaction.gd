extends "res://review/experience.gd"
## Run with a rendering driver. The outer clicks here are constructed in root
## viewport coordinates from the *visible* controls, independent of hit regions.
func paint():
	# Keep the test deterministic when moving between panels without
	# changing the position code that actually renders them.
	u.age=.55
	if u.phone:u.phone.screen.phase=1.
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw

func point_at(pos):
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=pos
		ev.global_position=pos
		ev.pressed=down
		ev.button_index=MOUSE_BUTTON_LEFT
		root.push_input(ev,true)

func panel(x,y):
	var console=u.page in ["assembly","theatre"]
	var left=u.size.x-u.page_size.x-(28 if u.page=="theatre" else 52) if console else (u.size.x-u.page_size.x)*.5
	var pt=Vector2(left,(u.size.y-u.page_size.y)*.5).round()+Vector2(x,y)
	point_at(pt)
	await paint()

func tap_phone(x,y):
	var phone=u.phone
	var glass_point=phone.glass.to_global(Vector3((x-210.)/100.,(379.-y)/100.,0))
	var camera_point=phone.camera.unproject_position(glass_point)
	var hit=phone.home+camera_point*phone.SIZE/Vector2(phone.viewport.size)
	check(phone.display_point(hit).distance_to(Vector2(x,y))<.37,"finger projection "+str(x)+", "+str(y))
	point_at(hit)
	await paint()

func lookup(text):
	await panel(994,45)
	check(u.typing,"focus search")
	for c in text:
		var ev=InputEventKey.new()
		ev.physical_keycode=c.to_upper().unicode_at(0)
		ev.unicode=c.unicode_at(0)
		ev.keycode=ev.physical_keycode
		ev.pressed=true
		h._input(ev)
	await paint()
	check(u.query==text and u.results.size()>0,"search for "+text)
	await panel(1029,174)

func run():
	root.disable_3d=true
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	s=h.site
	p=h.player
	u=h.ui
	var window=get_root()
	print("Window ",window.size,"    Interface ",u.size)
	await put(Vector3(0,0,7.54))
	press(KEY_M)
	await paint()
	check(u.page=="map" and u.plane==1 and u.controls.size()>=14,"open the mapped ground floor")
	for j in [0,1,3,2]:
		await panel(36+315*j+130,113)
		check(u.plane==j,"floor selector "+str(j))
	await panel(912,779)
	check(h.route.prefer_stairs,"prefer stairs")
	await panel(791,777)
	check(not h.route.prefer_stairs,"prefer lifts")
	await lookup("keynote")
	check(u.page=="department" and u.department=="keynote","open theatre seating directory")
	await panel(414,767)
	check(u.page=="seats","open seats")
	await panel(325,197)
	check(u.seat_row==55,"select upper circle")
	var sel=u.chart_points[8][55]
	await panel(sel.x,sel.y)
	check(u.seat_row==63 and u.seat_number==56,"pick an upper circle seat")
	await panel(568,192)
	check(u.seat_row==71,"select lower right gallery")
	await panel(472,190)
	check(u.seat_row==69,"select lower left gallery")
	await panel(165,569)
	press(KEY_5)
	press(KEY_1)
	press(KEY_TAB)
	press(KEY_2)
	press(KEY_8)
	check(u.seat_row==51 and u.seat_number==28,"type the last seat of a dress gallery row")
	await panel(286,636)
	check(u.seat_number==12,"select twelfth seat")
	await panel(318,737)
	check(h.route.target=="keynote/seat_51_12" and u.page=="","set exact seat route")
	press(KEY_M)
	await paint()
	await panel(412,779)
	check(h.route.target=="","clear route")
	await lookup("cafe")
	check(h.route.target=="tea","the cafe maps to the counter")
	press(KEY_M)
	await paint()
	await panel(1152,784)
	check(u.page=="phone" and u.phone.shown,"raise device")
	if u.phone:
		await tap_phone(259,679)
		check(u.phone.screen.tab=="Access","access screen")
		await tap_phone(94,385)
		check(not h.watch,"select guest")
		await tap_phone(287,389)
		check(h.watch,"select Watch")
		await tap_phone(165,687)
		var temperature=h.get_meta("temperature")
		await tap_phone(358,296)
		check(h.get_meta("temperature")>temperature,"thermostat increase")
		await tap_phone(351,689)
		await tap_phone(126,245)
		check(absf(h.audio.volume-.25)<.016,"turn sound down")
		await tap_phone(186,424)
		check(h.audio.muted,"mute")
		await tap_phone(66,686)
		await tap_phone(169,591)
		check(u.page=="map","return from phone")
		await panel(1273,47)
		check(u.page=="","close the directory")
	# A map search from reception, then an actual pointer choice inside a lift.
	if u.page!="":u.open("")
	press(KEY_M)
	await paint()
	await lookup("weard")
	if u.page=="department":await panel(199,200)
	check(h.route.target=="office","office route")
	var cabin=s.lifts[2]
	await put(cabin.cabin.to_global(Vector3(0,0,1.89)))
	press(KEY_E)
	await paint()
	check(u.page=="lift" and u.menu_lift==cabin,"open level choices inside cabin")
	await panel(254,218)
	check(u.page=="" and cabin.phase!="idle" and cabin.at==3,"select top floor by pointer")
	for i in 670:
		if cabin.phase=="idle":break
		await physics_frame
	check(cabin.level==3 and cabin.cabin_gate.amount>.99,"reach top floor")
	press(KEY_E)
	await paint()
	check(u.page=="lift","lift responds the instant the landing opens")
	await panel(291,481)
	for i in 832:
		if cabin.phase=="idle":break
		await physics_frame
	check(cabin.level==0 and cabin.cabin_gate.amount>.99,"pointer from Watch to basement")
	u.open("")
	var tr=s.train
	await put(tr.car.to_global(Vector3(0,0,.05)))
	press(KEY_R)
	await paint()
	check(u.page=="rail","open the station board by key")
	await panel(264,549)
	check(tr.target==4 and tr.phase=="close","start museum service by pointer")
	await ticks(112)
	press(KEY_R)
	await paint()
	await panel(248,221)
	check(u.page=="rail" and tr.target==4,"ignore unavailable stop")
	await panel(246,467)
	check(tr.target==3 and u.page=="","redirect to the gardens")
	await standby(tr)
	var ctrl=s.parts.keynote.get_meta("theatre")
	await put(s.parts.keynote.to_global(P.HALL.BOOTH))
	press(KEY_E)
	await paint()
	await panel(332,197)
	await panel(182,362)
	check(ctrl.current_cue==1 and ctrl.current_focus==1,"recall keynote and aim at lectern")
	await panel(274,465)
	check(absf(ctrl.fader_value(0)-.66)<.02 and ctrl.customized,"drag an individual channel")
	await panel(217,742)
	check(ctrl.current_cue==4,"blackout control")
	await panel(209,739)
	check(ctrl.current_cue==1 and ctrl.customized,"restore mix")
	await panel(299,98)
	check(u.show_tab==2,"show stage settings")
	await panel(306,254)
	await panel(148,347)
	await panel(356,444)
	check(ctrl.staging_index==3 and ctrl.velvet_index==1 and ctrl.gel_index==4,"interview with claret curtain and azure light")
	await panel(274,560)
	await panel(75,190)
	check(ctrl.staging_index==0 and not u.presets[0].is_empty(),"store setup and clear the stage")
	press(KEY_F1)
	check(ctrl.staging_index==3 and ctrl.current_focus==1,"recall complete setup")
	await panel(181,99)
	check(u.show_tab==1 and u.screen_check!=null,"preview physical display")
	await panel(330,668)
	check(not ctrl.curtain_open and ctrl.main_curtain_open,"close backdrop independently")
	await panel(107,662)
	check(not ctrl.main_curtain_open,"bring down main curtain")
	await panel(329,665)
	check(ctrl.curtain_open and not ctrl.main_curtain_open,"reset backdrop behind the main curtain")
	await panel(407,99)
	await panel(102,463)
	check(u.show_tab==3 and h.services.broadcast.drawn>0,"live camera relay")
	await panel(373,518)
	check(h.services.broadcast.mode==4,"tracking camera")
	await panel(322,598)
	check(ctrl.apron_forward and ctrl.staging_index==1,"advance lectern")
	press(KEY_C)
	check(ctrl.main_curtain_open,"raise main curtain")
	press(KEY_F1)
	check(not ctrl.apron_forward and ctrl.staging_index==3 and h.services.broadcast.mode==0,"restore camera, carriage and staging")
	await panel(440,33)
	check(u.page=="","put down booth controls")
	await put(s.plan.goal("keynote/seat_04_23"))
	press(KEY_P)
	await paint()
	await tap_phone(262,591)
	check(u.page=="theatre","Watch stage remote from the stalls")
	u.open("")
	print("Pointer interaction    ",checks," checks    ",errors," failures")
	quit(1 if errors else 0)
