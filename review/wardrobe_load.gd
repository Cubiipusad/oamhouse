extends "res://review/wardrobe_door.gd"
## Follow the east hall, change looks opposite the auditorium and then visit its
## video wall. Count scene draws separately from eye and stage-camera refreshes.
## Timings are diagnostic, not pass/fail values dependent on the host's GPU.
var relay
var drawn=false
var output=""

func run():
	var args=OS.get_cmdline_user_args()
	drawn=DisplayServer.get_name()!="headless"
	output=args[0] if drawn and args.size() else ""
	h=load("res://house.tscn").instantiate()
	root.add_child(h)
	current_scene=h
	while not h.loaded:await process_frame
	p=h.player
	s=h.site
	s.paused_clock=true
	s.clock_hour=11.
	studio=h.identity
	relay=h.services.broadcast
	room=s.parts.wardrobe
	h.ui.welcome_time=0.
	await put(Vector3(7.,0.,0.),-PI*.5)
	await time_frames("reception",8)
	for x in [9.,34.,59.,73.,78.]:
		p.position=Vector3(x,.021,0.)
		p.velocity=Vector3.ZERO
		await time_frames("approach "+str(x),7)
	p.rotation.y=room.rotation.y
	await time_frames("glance",8)
	for z in [4.33,2.1,-.42]:
		p.position=room.to_global(Vector3(0,.012,z))
		p.velocity=Vector3.ZERO
		await time_frames("glass "+str(z),12)
	await time_frames("changing",28,true)
	check(studio.can_change(),"Mirror is active")
	check(not relay.enabled,"Fitting room does not run an invisible stage camera")
	if drawn:
		check(studio.window.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"Mirror reflects visitor")
		check(not studio.reflected.get_cull_mask_value(20) and not relay.eye.get_cull_mask_value(20),"Private terminals cannot be recorded")
		if output!="":root.get_texture().get_image().save_png(output.path_join("glass.png"))
	var event=InputEventKey.new()
	event.keycode=KEY_F
	event.physical_keycode=KEY_F
	event.pressed=true
	h._input(event)
	await time_frames("fitting",9)
	check(studio.tailoring(),"Tailoring active")
	if drawn:check(studio.window.render_target_update_mode==SubViewport.UPDATE_DISABLED,"No offscreen mirror while fitting")
	if studio.tailoring():studio.fitting.finish(false)
	await time_frames("restore",7)
	p.position=s.parts.keynote.to_global(Vector3(0,.012,44.))
	p.rotation.y=PI
	await time_frames("foyer",14)
	check(relay.enabled,"Live feed at the foyer")
	if drawn:check(studio.window.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Opposite glass asleep")
	relay.tick(.14,room.global_position,true)
	check(relay.enabled,"Requested relay remains available away from the stage")
	if drawn and "door" in args:
		h.ui.visible=false
		target=output
		await sweep()
		check(bad==0 and samples==96,"Stable doorway with stage opposite")
	print("Mirror load checks ",checks-errors," / ",checks)
	quit(1 if errors else 0)

func time_frames(label:String,n:int,cycle=false):
	var start=Time.get_ticks_usec()
	var draws=relay.drawn
	var rooms=[]
	var switch_us=0
	var calls=0
	var triangles=0
	for i in n:
		if cycle and i%2==0:
			var begin=Time.get_ticks_usec()
			studio.cycle(1)
			switch_us=maxi(switch_us,Time.get_ticks_usec()-begin)
		await process_frame
		var end=Time.get_ticks_usec()
		rooms.append((end-start)*.001)
		start=end
		calls+=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		triangles+=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	rooms.sort()
	print("%-16s ms %6.1f peak %6.1f, %5d draws, %9d primitives, %2d relay, switch %4d us" % [label,rooms[floori(n*.5)],rooms[-1],roundi(float(calls)/n),roundi(float(triangles)/n),relay.drawn-draws,switch_us])
